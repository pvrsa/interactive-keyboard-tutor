import Testing
@testable import KeyboardCore

@Suite("ScoringEngineTests")
struct ScoringEngineTests {
    @Test("Attack-only evaluation ignores NoteOff and CC64 sustain pedal events")
    func ignoresNoteOffAndSustain() {
        let baseHost = HostClock.nowHostTime()
        let events = [
            MIDIEvent(kind: .sustainPedal(down: true), hostTime: baseHost),
            MIDIEvent(kind: .noteOn(note: 60, velocity: 90), hostTime: baseHost + HostClock.secondsToHostTicks(0.1)),
            MIDIEvent(kind: .noteOn(note: 60, velocity: 0), hostTime: baseHost + HostClock.secondsToHostTicks(0.2)),
            MIDIEvent(kind: .noteOff(note: 60), hostTime: baseHost + HostClock.secondsToHostTicks(0.3)),
            MIDIEvent(kind: .sustainPedal(down: false), hostTime: baseHost + HostClock.secondsToHostTicks(0.4))
        ]
        let attacks = ScoringEngine.attackSamples(from: events)
        #expect(attacks.count == 1)
        #expect(attacks[0].midiNote == 60)
    }

    @Test("Dynamic tempo-capped timing windows scale with BPM and respect caps")
    func dynamicTimingWindows() {
        // 60 BPM quarter -> 1000ms interval -> capped at 65 / 140 / 210
        let slow = TimingWindows(bpm: 60, durationBeats: 1.0)
        #expect(slow.perfectMs == 65.0)
        #expect(slow.greatMs == 140.0)
        #expect(slow.goodMs == 210.0)

        // 180 BPM quarter -> 333.33ms interval -> uncapped 15%/30%/45%
        let fast = TimingWindows(bpm: 180, durationBeats: 1.0)
        #expect(abs(fast.perfectMs - 50.0) < 0.01)
        #expect(abs(fast.greatMs - 100.0) < 0.01)
        #expect(abs(fast.goodMs - 150.0) < 0.01)
    }

    @Test("Chord grouping window (Standard 95ms / Strict 70ms / Relaxed 120ms) and calibration offset")
    func chordGroupingAndCalibration() {
        let step = DrillStep(
            index: 0,
            beatOffset: 0,
            durationBeats: 1.0,
            expectedSpelledPitches: [
                SpelledPitch(letter: .c, octave: 4),
                SpelledPitch(letter: .e, octave: 4),
                SpelledPitch(letter: .g, octave: 4)
            ],
            expectedMidiNotes: [60, 64, 67],
            expectedPitchClasses: [.c, .e, .g],
            matchingMode: .exactMidi,
            label: "C"
        )
        let seq = DrillSequence(
            lessonId: "m2-l1",
            exerciseId: "ex1",
            title: "C Triad",
            steps: [step],
            totalBeats: 1.0,
            timeSignature: .fourFour,
            recommendedStartBpm: 60,
            targetBpm: 60
        )

        let startHost = HostClock.nowHostTime()
        let clock = MetronomeClock(bpm: 60, timeSignature: .fourFour, countInBars: 0, startHostTime: startHost)
        let beat0Host = clock.beatHostTime(forBeatOffset: 0)

        // Spread notes by 80ms (within Standard 95ms, outside Strict 70ms), plus +30ms latency calibrated out.
        let events = [
            MIDIEvent(kind: .noteOn(note: 60, velocity: 90), hostTime: beat0Host &+ HostClock.secondsToHostTicks(0.010)),
            MIDIEvent(kind: .noteOn(note: 64, velocity: 90), hostTime: beat0Host &+ HostClock.secondsToHostTicks(0.050)),
            MIDIEvent(kind: .noteOn(note: 67, velocity: 90), hostTime: beat0Host &+ HostClock.secondsToHostTicks(0.090))
        ]

        let standardRes = ScoringEngine.evaluateSequence(
            seq,
            events: events,
            clock: clock,
            bpm: 60,
            strictness: .standard,
            timingCalibrationOffsetMs: 30.0
        )
        #expect(standardRes.passed == true)
        #expect(standardRes.pitchScore == 100.0)
        #expect(standardRes.stepResults[0].rating == .perfect)

        let strictRes = ScoringEngine.evaluateSequence(
            seq,
            events: events,
            clock: clock,
            bpm: 60,
            strictness: .strict,
            timingCalibrationOffsetMs: 30.0
        )
        #expect(strictRes.passed == false)
        #expect(strictRes.stepResults[0].rating == .wrongPitch)
    }

    @Test("MatchingMode evaluates voicedChordWithBass and tightRegisterWindow accurately")
    func matchingModes() {
        let bassStep = DrillStep(
            index: 0,
            beatOffset: 0,
            durationBeats: 2.0,
            expectedSpelledPitches: [],
            expectedMidiNotes: [64, 67, 72],
            expectedPitchClasses: [.c, .e, .g],
            requiredBass: .e,
            matchingMode: .voicedChordWithBass,
            label: "C/E"
        )
        #expect(ScoringEngine.matchesPitch(playedNotes: [64, 67, 72], for: bassStep) == true)
        #expect(ScoringEngine.matchesPitch(playedNotes: [52, 67, 72], for: bassStep) == true) // E3 in bass ok
        #expect(ScoringEngine.matchesPitch(playedNotes: [60, 64, 67], for: bassStep) == false) // C in bass fails

        let windowStep = DrillStep(
            index: 1,
            beatOffset: 2.0,
            durationBeats: 2.0,
            expectedSpelledPitches: [],
            expectedMidiNotes: [60, 64, 67],
            expectedPitchClasses: [.c, .e, .g],
            matchingMode: .tightRegisterWindow(centerMidi: 64, maxRadius: 8),
            label: "C"
        )
        #expect(ScoringEngine.matchesPitch(playedNotes: [60, 64, 67], for: windowStep) == true)
        #expect(ScoringEngine.matchesPitch(playedNotes: [48, 64, 67], for: windowStep) == false) // 48 is 16 away
    }

    @Test("Pass gate requires both >= 85% score and bpm >= targetBpm, weighted 60% pitch + 40% timing")
    func passGateAndWeighting() {
        let step = DrillStep(
            index: 0,
            beatOffset: 0,
            durationBeats: 1.0,
            expectedSpelledPitches: [SpelledPitch(letter: .c, octave: 4)],
            expectedMidiNotes: [60],
            expectedPitchClasses: [.c],
            matchingMode: .exactMidi,
            label: "C4"
        )
        let seq = DrillSequence(
            lessonId: "m1-l1",
            exerciseId: "ex1",
            title: "C",
            steps: [step],
            totalBeats: 1.0,
            timeSignature: .fourFour,
            recommendedStartBpm: 60,
            targetBpm: 80
        )

        let resBelowTarget = ScoringEngine.aggregateSession(
            sequence: seq,
            stepResults: [
                StepResult(
                    stepIndex: 0,
                    expectedNotes: [60],
                    playedNotes: [60],
                    timingDeltaMs: 0,
                    pitchMatched: true,
                    pitchAccuracy: 1.0,
                    timingScore: 1.0,
                    rating: .perfect,
                    passed: true
                )
            ],
            bpm: 75
        )
        #expect(resBelowTarget.overallScore == 100.0)
        #expect(resBelowTarget.passed == false)

        let resAtTarget = ScoringEngine.aggregateSession(
            sequence: seq,
            stepResults: [
                StepResult(
                    stepIndex: 0,
                    expectedNotes: [60],
                    playedNotes: [60],
                    timingDeltaMs: 0,
                    pitchMatched: true,
                    pitchAccuracy: 1.0,
                    timingScore: 0.65,
                    rating: .good,
                    passed: true
                )
            ],
            bpm: 80
        )
        // 100 * 0.6 + 65 * 0.4 = 60 + 26 = 86.0 >= 85.0
        #expect(abs(resAtTarget.overallScore - 86.0) < 0.01)
        #expect(resAtTarget.passed == true)
    }

    @Test("Rest steps pass when silent and fail when played")
    func restEvaluation() {
        let restStep = DrillStep(
            index: 0,
            beatOffset: 0,
            durationBeats: 1.0,
            expectedSpelledPitches: [],
            expectedMidiNotes: [],
            expectedPitchClasses: [],
            matchingMode: .exactMidi,
            label: "Rest",
            isRest: true
        )

        let silent = ScoringEngine.evaluateStep(restStep, playedAttacks: [], expectedBeatSeconds: 1.0, bpm: 60)
        #expect(silent.passed == true)
        #expect(silent.rating == .perfect)

        let intruded = ScoringEngine.evaluateStep(
            restStep,
            playedAttacks: [AttackSample(midiNote: 60, velocity: 80, timestampSeconds: 1.0)],
            expectedBeatSeconds: 1.0,
            bpm: 60
        )
        #expect(intruded.passed == false)
        #expect(intruded.rating == .wrongPitch)
    }

    @Test("Partial-credit overlap uses pitch classes for non-exact chord matching modes")
    func pitchClassPartialCredit() {
        let step = DrillStep(
            index: 0,
            beatOffset: 0,
            durationBeats: 2.0,
            expectedSpelledPitches: [
                SpelledPitch(letter: .c, octave: 4),
                SpelledPitch(letter: .e, octave: 4),
                SpelledPitch(letter: .g, octave: 4)
            ],
            expectedMidiNotes: [60, 64, 67],
            expectedPitchClasses: [.c, .e, .g],
            matchingMode: .pitchClassSet,
            label: "C Major"
        )
        // Played one octave lower (C3-E3-G3) plus 1 wrong note (F#3): 3 matching PCs out of 4 union PCs = 0.75.
        let attacks = [48, 52, 55, 54].map { AttackSample(midiNote: $0, velocity: 90, timestampSeconds: 1.0) }
        let result = ScoringEngine.evaluateStep(step, playedAttacks: attacks, expectedBeatSeconds: 1.0, bpm: 60)
        #expect(result.pitchMatched == false)
        #expect(abs(result.pitchAccuracy - 0.75) < 0.001)
    }
}
