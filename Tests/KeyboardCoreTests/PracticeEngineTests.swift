import Foundation
import Testing
@testable import KeyboardCore

@MainActor
private final class MockAudioController: AudioEngineControlling, @unchecked Sendable {
    var synthEnabled: Bool = true
    var synthVolume: Float = 0.8
    var metronomeEnabled: Bool = true
    var metronomeVolume: Float = 0.6
    var lastError: String?

    var receivedEvents: [MIDIEvent] = []
    var startMetronomeCalls: [(bpm: Double, beatsPerBar: Int, secondary: Int?, sub: Int, startHostTime: UInt64)] = []
    var stopMetronomeCount = 0
    var allNotesOffCount = 0

    nonisolated func handleRealtimeEvent(_ event: MIDIEvent) {
        Task { @MainActor in
            self.receivedEvents.append(event)
        }
    }

    func startMetronome(bpm: Double, beatsPerBar: Int, secondaryAccentBeat: Int?, subdivision: Int, startHostTime: UInt64) {
        startMetronomeCalls.append((bpm, beatsPerBar, secondaryAccentBeat, subdivision, startHostTime))
    }

    func updateMetronome(bpm: Double, beatsPerBar: Int, secondaryAccentBeat: Int?, subdivision: Int) {}

    func stopMetronome() {
        stopMetronomeCount += 1
    }

    func allNotesOff() {
        allNotesOffCount += 1
    }
}

@Suite("PracticeEngineTests")
@MainActor
struct PracticeEngineTests {
    @Test("Early Beat-1 count-in acceptance boundary accepts slightly early Step 0 attack")
    func earlyBeatOneCountInAcceptance() {
        let mockAudio = MockAudioController()
        let engine = PracticeEngine(audioEngine: mockAudio)

        let step0 = DrillStep(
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
            title: "Single Step",
            steps: [step0],
            totalBeats: 1.0,
            timeSignature: .fourFour,
            recommendedStartBpm: 60,
            targetBpm: 60
        )

        let startHost = HostClock.secondsToHostTicks(100.0)
        var settings = AppSettings()
        settings.countInBars = 1
        engine.start(sequences: [seq], bpm: 60, mode: .exam, settings: settings, startHostTime: startHost)
        #expect(engine.state == .countingIn)

        // Attack too early (beat 2 of count-in) is ignored.
        let beat2Host = startHost &+ HostClock.secondsToHostTicks(1.0)
        engine.processMIDIEvent(MIDIEvent(kind: .noteOn(note: 60, velocity: 90), hostTime: beat2Host))
        #expect(engine.state == .countingIn)
        #expect(engine.currentStepIndex == 0)

        // Attack 40ms before Beat 1 (active start at +4.0s) IS inside Beat-1 acceptance boundary!
        let earlyBeat1Host = startHost &+ HostClock.secondsToHostTicks(3.960)
        engine.processMIDIEvent(MIDIEvent(kind: .noteOn(note: 60, velocity: 90), hostTime: earlyBeat1Host))
        #expect(engine.state == .completed)
        #expect(engine.lastResult?.passed == true)
        #expect(engine.lastResult?.stepResults.first?.rating == .perfect)
    }

    @Test("Early-complete chord grouping finalizes immediately on final chord note and advances")
    func earlyCompleteChordAndMultiExerciseQueue() {
        let mockAudio = MockAudioController()
        let engine = PracticeEngine(audioEngine: mockAudio)

        let chordStep = DrillStep(
            index: 0,
            beatOffset: 0,
            durationBeats: 1.0,
            expectedSpelledPitches: [],
            expectedMidiNotes: [60, 64, 67],
            expectedPitchClasses: [.c, .e, .g],
            matchingMode: .exactMidi,
            label: "C"
        )
        let seq1 = DrillSequence(
            lessonId: "m2-l1",
            exerciseId: "ex1",
            title: "Ex1",
            steps: [chordStep],
            totalBeats: 1.0,
            timeSignature: .fourFour,
            recommendedStartBpm: 60,
            targetBpm: 60
        )
        let seq2 = DrillSequence(
            lessonId: "m2-l1",
            exerciseId: "ex2",
            title: "Ex2",
            steps: [
                DrillStep(
                    index: 0,
                    beatOffset: 0,
                    durationBeats: 1.0,
                    expectedSpelledPitches: [SpelledPitch(letter: .d, octave: 4)],
                    expectedMidiNotes: [62],
                    expectedPitchClasses: [.d],
                    matchingMode: .exactMidi,
                    label: "D4"
                )
            ],
            totalBeats: 1.0,
            timeSignature: .fourFour,
            recommendedStartBpm: 60,
            targetBpm: 60
        )

        let startHost = HostClock.secondsToHostTicks(100.0)
        var settings = AppSettings()
        settings.countInBars = 0
        engine.start(sequences: [seq1, seq2], bpm: 60, mode: .exam, settings: settings, startHostTime: startHost)
        #expect(engine.state == .active)
        #expect(engine.totalExercisesCount == 2)

        // Spread chord across 20ms -> completes immediately on 3rd note and advances to seq2!
        engine.processMIDIEvent(MIDIEvent(kind: .noteOn(note: 60, velocity: 90), hostTime: startHost))
        engine.processMIDIEvent(MIDIEvent(kind: .noteOn(note: 64, velocity: 90), hostTime: startHost &+ HostClock.secondsToHostTicks(0.010)))
        engine.processMIDIEvent(MIDIEvent(kind: .noteOn(note: 67, velocity: 90), hostTime: startHost &+ HostClock.secondsToHostTicks(0.020)))

        #expect(engine.completedResults.count == 1)
        #expect(engine.currentExerciseIndex == 1)
        #expect(engine.activeSequence?.exerciseId == "ex2")
    }

    @Test("Speed Ladder bumps +5 BPM per clean rep up to targetBpm")
    func speedLadderIncrementsBpm() {
        let engine = PracticeEngine()
        let step0 = DrillStep(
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
            title: "Speed Ladder Test",
            steps: [step0],
            totalBeats: 1.0,
            timeSignature: .fourFour,
            recommendedStartBpm: 60,
            targetBpm: 70
        )

        let startHost = HostClock.secondsToHostTicks(200.0)
        var settings = AppSettings()
        settings.countInBars = 0
        engine.start(
            sequences: [seq],
            bpm: 60,
            mode: .warmup,
            settings: settings,
            speedLadder: true,
            startHostTime: startHost
        )
        engine.processMIDIEvent(MIDIEvent(kind: .noteOn(note: 60, velocity: 90), hostTime: startHost))
        #expect(engine.state == .completed)
        #expect(engine.lastResult?.bpm == 60)
        #expect(engine.currentBpm == 65)
    }

    @Test("Miss deadline expires unplayed step during tick")
    func missDeadlineExpiresStep() {
        let engine = PracticeEngine()
        let step0 = DrillStep(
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
            title: "Miss Test",
            steps: [step0],
            totalBeats: 1.0,
            timeSignature: .fourFour,
            recommendedStartBpm: 60,
            targetBpm: 60
        )

        let startHost = HostClock.secondsToHostTicks(100.0)
        var settings = AppSettings()
        settings.countInBars = 0
        engine.start(sequences: [seq], bpm: 60, mode: .exam, settings: settings, startHostTime: startHost)
        engine.tick(atHostTime: startHost &+ HostClock.secondsToHostTicks(0.5))
        #expect(engine.state == .completed)
        #expect(engine.lastResult?.stepResults.first?.rating == .miss)
        #expect(engine.lastResult?.passed == false)
    }

    @Test("Hands-split mode grades only practiced hand and auto-advances accompaniment-only steps")
    func handsSplitPlayAlong() {
        let engine = PracticeEngine()
        let step0 = DrillStep(
            index: 0,
            beatOffset: 0.0,
            durationBeats: 1.0,
            expectedSpelledPitches: [SpelledPitch(letter: .c, octave: 3), SpelledPitch(letter: .e, octave: 4)],
            expectedMidiNotes: [48, 64],
            expectedPitchClasses: [.c, .e],
            leftHandNotes: [48],
            rightHandNotes: [64],
            matchingMode: .exactMidi,
            label: "C • E4"
        )
        let step1 = DrillStep(
            index: 1,
            beatOffset: 1.0,
            durationBeats: 1.0,
            expectedSpelledPitches: [SpelledPitch(letter: .g, octave: 3)],
            expectedMidiNotes: [55],
            expectedPitchClasses: [.g],
            leftHandNotes: [55],
            rightHandNotes: [],
            matchingMode: .exactMidi,
            label: "LH G3"
        )
        let seq = DrillSequence(
            lessonId: "m6-l1",
            exerciseId: "ex-split",
            title: "Split Test",
            steps: [step0, step1],
            totalBeats: 2.0,
            timeSignature: .fourFour,
            recommendedStartBpm: 60,
            targetBpm: 60
        )

        var settings = AppSettings()
        settings.countInBars = 0
        let startHost = HostClock.secondsToHostTicks(300.0)
        engine.start(
            sequences: [seq],
            bpm: 60,
            mode: .exam,
            settings: settings,
            handMode: .rightWithAutoLH,
            startHostTime: startHost
        )

        // Playing only RH E4 (64) satisfies step 0!
        engine.processMIDIEvent(MIDIEvent(kind: .noteOn(note: 64, velocity: 90), hostTime: startHost))
        #expect(engine.stepResults.count == 1)
        #expect(engine.stepResults[0].passed == true)

        // At beat 1, auto-only LH step 1 auto-plays and finishes cleanly without requiring user keypress.
        engine.tick(atHostTime: startHost &+ HostClock.secondsToHostTicks(1.05))
        #expect(engine.state == .completed)
    }

    @Test("Bar loop restarts sequence cleanly when loopEnabled is true")
    func barLoopRestartsSequence() {
        let engine = PracticeEngine()
        let step0 = DrillStep(
            index: 0,
            beatOffset: 0.0,
            durationBeats: 1.0,
            expectedSpelledPitches: [SpelledPitch(letter: .c, octave: 4)],
            expectedMidiNotes: [60],
            expectedPitchClasses: [.c],
            matchingMode: .exactMidi,
            label: "C4"
        )
        let seq = DrillSequence(
            lessonId: "m7-l1",
            exerciseId: "ex-loop",
            title: "Loop Test",
            steps: [step0],
            totalBeats: 1.0,
            timeSignature: .fourFour,
            recommendedStartBpm: 60,
            targetBpm: 60
        )

        var settings = AppSettings()
        settings.countInBars = 0
        let startHost = HostClock.secondsToHostTicks(400.0)
        engine.start(
            sequences: [seq],
            bpm: 60,
            mode: .warmup,
            settings: settings,
            loopEnabled: true,
            startHostTime: startHost
        )
        engine.processMIDIEvent(MIDIEvent(kind: .noteOn(note: 60, velocity: 90), hostTime: startHost))
        #expect(engine.completedResults.count == 1)
        #expect(engine.state == .active)
        #expect(engine.currentStepIndex == 0)
    }
}
