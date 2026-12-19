import Testing
@testable import KeyboardCore

@Suite("DrillGeneratorTests")
struct DrillGeneratorTests {
    @Test("Scale ascending and descending produces 15 steps with verified RH/LH fingerings")
    func scaleAscDescWithFingerings() {
        let fMajorSpec = ExerciseSpec(
            id: "test-f-maj",
            title: "F Major RH",
            hand: .right,
            kind: .scaleAscendingDescending,
            scaleRoot: .f,
            scaleType: .major,
            octave: 4,
            preferFlats: true
        )
        let seq = DrillGenerator.generate(lessonId: "m1-l4", exercise: fMajorSpec)
        #expect(seq.steps.count == 15)
        // Step 3 is Bb4 (MIDI 70) with finger 4 in F major RH!
        #expect(seq.steps[3].expectedMidiNotes == [70])
        #expect(seq.steps[3].expectedSpelledPitches.first?.noteName == "Bb")
        #expect(seq.steps[3].fingeringHint[70] == 4)
        // Top F5 (MIDI 77) is finger 4
        #expect(seq.steps[7].expectedMidiNotes == [77])
        #expect(seq.steps[7].fingeringHint[77] == 4)
    }

    @Test("Contrary motion C major stays inside 36...84 and starts/ends on C4")
    func contraryMotion() {
        let spec = ExerciseSpec(
            id: "test-contrary",
            title: "Contrary Motion",
            hand: .contrary,
            kind: .scaleContraryMotion,
            scaleRoot: .c,
            scaleType: .major
        )
        let seq = DrillGenerator.generate(lessonId: "m1-l2", exercise: spec)
        #expect(seq.steps.count == 15)
        #expect(seq.steps[0].expectedMidiNotes == [60])
        #expect(seq.steps[7].expectedMidiNotes == [48, 72])
        #expect(seq.steps[14].expectedMidiNotes == [60])
        for step in seq.steps {
            #expect(step.expectedMidiNotes.allSatisfy { (36...84).contains($0) })
        }
    }

    @Test("Triad inversions use voicedChordWithBass and assign accurate requiredBass")
    func triadInversions() {
        let spec = ExerciseSpec(
            id: "test-inv",
            title: "C Inversions",
            hand: .right,
            kind: .triadInversions,
            matchingMode: .voicedChordWithBass,
            chordRoots: [.c],
            chordQualities: [.major],
            octave: 4
        )
        let seq = DrillGenerator.generate(lessonId: "m3-l1", exercise: spec)
        #expect(seq.steps.count == 3)
        #expect(seq.steps[0].requiredBass == .c)
        #expect(seq.steps[1].requiredBass == .e)
        #expect(seq.steps[2].requiredBass == .g)
    }

    @Test("Weak-spot drill extracts only failed steps and returns nil when all pass")
    func weakSpotGeneration() {
        let spec = ExerciseSpec(
            id: "test-scale",
            title: "C Major",
            hand: .right,
            kind: .scaleAscendingDescending,
            scaleRoot: .c,
            scaleType: .major
        )
        let base = DrillGenerator.generate(lessonId: "m1-l1", exercise: spec)

        let allPassing = SessionScoreResult(
            lessonId: "m1-l1",
            exerciseId: spec.id,
            bpm: 85,
            targetBpm: 85,
            passThreshold: 85.0,
            pitchScore: 100,
            timingScore: 100,
            overallScore: 100,
            passed: true,
            stepResults: base.steps.map {
                StepResult(
                    stepIndex: $0.index,
                    expectedNotes: $0.expectedMidiNotes,
                    playedNotes: $0.expectedMidiNotes,
                    timingDeltaMs: 0,
                    pitchMatched: true,
                    pitchAccuracy: 1.0,
                    timingScore: 1.0,
                    rating: .perfect,
                    passed: true
                )
            }
        )
        #expect(DrillGenerator.generateWeakSpotDrill(from: allPassing, baseSequence: base) == nil)

        var mixedResults = allPassing.stepResults
        mixedResults[3] = StepResult(
            stepIndex: 3,
            expectedNotes: base.steps[3].expectedMidiNotes,
            playedNotes: [66],
            timingDeltaMs: 10,
            pitchMatched: false,
            pitchAccuracy: 0,
            timingScore: 0,
            rating: .wrongPitch,
            passed: false
        )
        let partialSession = SessionScoreResult(
            lessonId: "m1-l1",
            exerciseId: spec.id,
            bpm: 85,
            targetBpm: 85,
            passThreshold: 85.0,
            pitchScore: 93,
            timingScore: 93,
            overallScore: 93,
            passed: true,
            stepResults: mixedResults
        )
        let weakDrill = DrillGenerator.generateWeakSpotDrill(from: partialSession, baseSequence: base)
        #expect(weakDrill != nil)
        #expect(weakDrill?.steps.count == 2) // 1 failing step repeated 2x
        #expect(weakDrill?.steps[0].expectedMidiNotes == base.steps[3].expectedMidiNotes)
        #expect(weakDrill?.steps[0].beatOffset == 0.0)
    }

    @Test("Two-hand drills populate LH/RH splits and sliced(bars:) rebases beat offsets cleanly")
    func handSplitAndBarSlicing() {
        let songLesson = CurriculumCatalog.lesson(id: "m7-l1")!
        let seq = DrillGenerator.generate(lessonId: songLesson.id, exercise: songLesson.exercises[0])
        #expect(seq.hasTwoHands == true)
        #expect(seq.barCount == 8)
        #expect(seq.steps[0].leftHandNotes == [48, 55])
        #expect(seq.steps[0].rightHandNotes == [64])

        let sliced = seq.sliced(bars: 2...3)
        #expect(sliced.barCount == 2)
        #expect(sliced.steps.first?.beatOffset == 0.0)
        #expect(sliced.steps.first?.index == 0)
        #expect(sliced.steps.allSatisfy { $0.beatOffset >= 0.0 && $0.beatOffset < 8.0 })
    }

    @Test("DrillSequence.transposed respells accidentals, preserves LH/RH separation, and folds into C2-C6")
    func transposedRespellingAndRangeFolding() {
        let step = DrillStep(
            index: 0,
            beatOffset: 0.0,
            durationBeats: 1.0,
            expectedSpelledPitches: [
                SpelledPitch(letter: .c, octave: 2), // 36
                SpelledPitch(letter: .g, octave: 2), // 43
                SpelledPitch(letter: .e, octave: 4), // 64
                SpelledPitch(letter: .c, octave: 5)  // 72
            ],
            expectedMidiNotes: [36, 43, 64, 72],
            expectedPitchClasses: [.c, .g, .e],
            leftHandNotes: [36, 43],
            rightHandNotes: [64, 72],
            requiredBass: .c,
            matchingMode: .exactMidi,
            label: "C",
            fingeringHint: [36: 5, 43: 1, 64: 1, 72: 5],
            staffPrompt: StaffPrompt(
                clef: .grand,
                keySignature: .cMajor,
                treblePitches: [SpelledPitch(letter: .e, octave: 4), SpelledPitch(letter: .c, octave: 5)],
                bassPitches: [SpelledPitch(letter: .c, octave: 2), SpelledPitch(letter: .g, octave: 2)]
            )
        )
        let seq = DrillSequence(
            lessonId: "m6-l1",
            exerciseId: "ex-transpose",
            title: "Transpose Test",
            steps: [step],
            totalBeats: 4.0,
            timeSignature: .fourFour,
            recommendedStartBpm: 60,
            targetBpm: 80
        )

        // Transpose -2 semitones -> Bb Major (flat spelling, LH folded cleanly up an octave into C2-C6).
        let flatSeq = seq.transposed(by: -2)
        let flatStep = flatSeq.steps[0]
        #expect(flatStep.expectedMidiNotes.allSatisfy { KeyboardRange.keys49.contains($0) })
        #expect(flatStep.leftHandNotes.count == 2)
        #expect(flatStep.rightHandNotes.count == 2)
        #expect(flatStep.leftHandNotes.union(flatStep.rightHandNotes) == flatStep.expectedMidiNotes)
        #expect(flatStep.leftHandNotes.max()! < flatStep.rightHandNotes.min()!)
        #expect(flatStep.staffPrompt?.keySignature.accidentals == -2)
        #expect(flatStep.expectedSpelledPitches.contains { $0.accidental == .flat })
        #expect(flatStep.label == "Bb")
        #expect(flatStep.requiredBass == .aSharp)
        #expect(Set(flatStep.fingeringHint.keys) == flatStep.expectedMidiNotes)

        // Transpose +2 semitones -> D Major (sharp spelling).
        let sharpSeq = seq.transposed(by: 2)
        let sharpStep = sharpSeq.steps[0]
        #expect(sharpStep.label == "D")
        #expect(sharpStep.staffPrompt?.keySignature.accidentals == 2)
        #expect(sharpStep.expectedSpelledPitches.contains { $0.noteName == "F#" })
    }

    @Test("Every curriculum exercise stays inside C2-C6 across all transposition offsets")
    func curriculumTranspositionStaysIn49KeyRange() {
        let range = KeyboardRange.keys49.midiRange
        let offsets = [-6, -3, -1, 1, 2, 5, 6]
        for lesson in CurriculumCatalog.allLessons {
            for exercise in lesson.exercises {
                let base = DrillGenerator.generate(lessonId: lesson.id, exercise: exercise)
                for offset in offsets {
                    let transposed = base.transposed(by: offset)
                    for step in transposed.steps where !step.isRest {
                        #expect(
                            step.expectedMidiNotes.allSatisfy { range.contains($0) },
                            "\(lesson.id)/\(exercise.id) offset \(offset) escaped C2-C6: \(step.expectedMidiNotes)"
                        )
                        #expect(
                            step.leftHandNotes.union(step.rightHandNotes).isSubset(of: step.expectedMidiNotes) ||
                            step.expectedMidiNotes.isSubset(of: step.leftHandNotes.union(step.rightHandNotes))
                        )
                    }
                }
            }
        }
    }

    @Test("transposeMusicLabel handles chords, slash chords, octaves, and preserves prose")
    func transposeMusicLabelCases() {
        #expect(DrillSequence.transposeMusicLabel("Cmaj7", by: 2, preferFlats: false) == "Dmaj7")
        #expect(DrillSequence.transposeMusicLabel("Dm7/F", by: -2, preferFlats: true) == "Cm7/Eb")
        #expect(DrillSequence.transposeMusicLabel("B3 • D4", by: 1, preferFlats: true) == "C4 • Eb4")
        #expect(DrillSequence.transposeMusicLabel("Rest", by: 3, preferFlats: false) == "Rest")
        #expect(DrillSequence.transposeMusicLabel("ii7", by: 2, preferFlats: false) == "ii7")
    }
}
