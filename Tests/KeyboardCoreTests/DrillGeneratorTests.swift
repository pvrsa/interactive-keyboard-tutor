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
}
