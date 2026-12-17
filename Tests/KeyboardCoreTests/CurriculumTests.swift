import Testing
@testable import KeyboardCore

@Suite("CurriculumTests")
struct CurriculumTests {
    @Test("Curriculum has 7 modules and 40 lessons with expected track structure")
    func moduleAndLessonCounts() {
        #expect(CurriculumCatalog.modules.count == 7)
        #expect(CurriculumCatalog.allLessons.count == 40)

        let counts = CurriculumCatalog.modules.map(\.lessons.count)
        #expect(counts == [7, 6, 7, 5, 5, 6, 4])

        #expect(CurriculumCatalog.modules[0].isEntryTrack == true)
        #expect(CurriculumCatalog.modules[1].isEntryTrack == true)
        #expect(CurriculumCatalog.modules[2].isEntryTrack == false)
        #expect(CurriculumCatalog.modules[2].prerequisiteModuleId == "module-2")
        #expect(CurriculumCatalog.modules[3].isEntryTrack == false)
        #expect(CurriculumCatalog.modules[3].prerequisiteModuleId == "module-3")
        #expect(CurriculumCatalog.modules[4].isEntryTrack == true)
        #expect(CurriculumCatalog.modules[5].isEntryTrack == true)
        #expect(CurriculumCatalog.modules[6].isEntryTrack == false)
        #expect(CurriculumCatalog.modules[6].prerequisiteModuleId == "module-6")
    }

    @Test("Lesson 1 includes MIDI finger-detection theory notice and Module 5 sets attack-timing notice")
    func curriculumNotices() {
        let lesson1 = CurriculumCatalog.lesson(id: "m1-l1")
        #expect(lesson1 != nil)
        #expect(lesson1?.exercises.count == 2)
        let theoryText = lesson1?.theorySections.map { "\($0.body) \($0.tip ?? "")" }.joined(separator: " ") ?? ""
        #expect(theoryText.localizedCaseInsensitiveContains("finger"))

        let lesson2 = CurriculumCatalog.lesson(id: "m1-l2")
        #expect(lesson2?.exercises.first?.recommendedStartBpm == 65)
        #expect(lesson2?.exercises.first?.targetBpm == 70)

        let module5 = CurriculumCatalog.module(id: "module-5")!
        for lesson in module5.lessons {
            #expect(lesson.isAttackTimingNotice == true)
        }

        let lesson43 = CurriculumCatalog.lesson(id: "m4-l3")!
        #expect(lesson43.exercises.contains { $0.timeSignature == .fourFour })
        #expect(lesson43.exercises.contains { $0.timeSignature == .threeFour })
    }

    @Test("Every generated drill step and theory diagram across all 40 lessons stays strictly in MIDI 36...84")
    func allExercisesStrictlyInsideRange() {
        let allowed = 36...84
        for module in CurriculumCatalog.modules {
            for lesson in module.lessons {
                #expect(!lesson.exercises.isEmpty)
                for section in lesson.theorySections {
                    if let diagram = section.diagram {
                        for midi in diagram.highlightedMidiNotes + diagram.previewNotes {
                            #expect(allowed.contains(midi), "Out of range diagram note \(midi) in \(lesson.id)")
                        }
                    }
                }
                for exercise in lesson.exercises {
                    let seq = DrillGenerator.generate(lessonId: lesson.id, exercise: exercise)
                    #expect(!seq.steps.isEmpty, "Empty drill generated for \(exercise.id)")
                    for step in seq.steps {
                        for midi in step.expectedMidiNotes {
                            #expect(allowed.contains(midi), "Out of range drill note \(midi) in \(exercise.id)")
                        }
                        if !step.isRest {
                            #expect(!step.expectedMidiNotes.isEmpty)
                            #expect(!step.expectedSpelledPitches.isEmpty)
                        }
                    }
                }
            }
        }
    }

    @Test("Verified ScaleType fingerings match piano pedagogy specs")
    func verifiedScaleFingerings() {
        #expect(ScaleType.major.fingering(for: .c, hand: .right, ascending: true) == [1, 2, 3, 1, 2, 3, 4, 5])
        #expect(ScaleType.major.fingering(for: .c, hand: .right, ascending: false) == [5, 4, 3, 2, 1, 3, 2, 1])
        #expect(ScaleType.major.fingering(for: .c, hand: .left, ascending: true) == [5, 4, 3, 2, 1, 3, 2, 1])
        #expect(ScaleType.major.fingering(for: .c, hand: .left, ascending: false) == [1, 2, 3, 1, 2, 3, 4, 5])

        #expect(ScaleType.major.fingering(for: .f, hand: .right, ascending: true) == [1, 2, 3, 4, 1, 2, 3, 4])
        #expect(ScaleType.major.fingering(for: .f, hand: .right, ascending: false) == [4, 3, 2, 1, 4, 3, 2, 1])
        #expect(ScaleType.major.fingering(for: .f, hand: .left, ascending: true) == [5, 4, 3, 2, 1, 3, 2, 1])

        #expect(ScaleType.major.fingering(for: .aSharp, hand: .right, ascending: true) == [4, 1, 2, 3, 1, 2, 3, 4])
        #expect(ScaleType.major.fingering(for: .aSharp, hand: .left, ascending: true) == [3, 2, 1, 4, 3, 2, 1, 3])

        #expect(ScaleType.major.fingering(for: .dSharp, hand: .right, ascending: true) == [3, 1, 2, 3, 4, 1, 2, 3])
        #expect(ScaleType.major.fingering(for: .dSharp, hand: .left, ascending: true) == [3, 2, 1, 4, 3, 2, 1, 3])
    }

    @Test("Module & lesson unlock rules respect entry tracks, prerequisites, and unlockAllLessons")
    func unlockProgression() {
        var progress = UserProgress()
        let m1 = CurriculumCatalog.module(id: "module-1")!
        let m3 = CurriculumCatalog.module(id: "module-3")!
        let m5 = CurriculumCatalog.module(id: "module-5")!
        let m6 = CurriculumCatalog.module(id: "module-6")!
        let m7 = CurriculumCatalog.module(id: "module-7")!

        #expect(CurriculumCatalog.isModuleUnlocked(m1, progress: progress) == true)
        #expect(CurriculumCatalog.isModuleUnlocked(m3, progress: progress) == false)
        #expect(CurriculumCatalog.isModuleUnlocked(m5, progress: progress) == true)
        #expect(CurriculumCatalog.isModuleUnlocked(m6, progress: progress) == true)
        #expect(CurriculumCatalog.isModuleUnlocked(m7, progress: progress) == false)

        progress.settings.unlockAllLessons = true
        #expect(CurriculumCatalog.isModuleUnlocked(m3, progress: progress) == true)
        #expect(CurriculumCatalog.isModuleUnlocked(m7, progress: progress) == true)
    }
}
