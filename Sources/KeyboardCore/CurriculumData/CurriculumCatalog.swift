import Foundation

/// Complete 7-module, 40-lesson curriculum catalog for KeyboardHelper.
public enum CurriculumCatalog: Sendable {
    public static let modules: [Module] = [
        module1ScalesAndFingerings,
        module2TriadsAndDiatonicHarmony,
        module3InversionsAndVoiceLeading,
        module4SeventhsShellsAndGrooves,
        module5SightReadingAndStaff,
        module6MelodyOverChords,
        module7SongStudies
    ]

    /// All 40 lessons flattened in curriculum order.
    public static var allLessons: [Lesson] {
        modules.flatMap(\.lessons)
    }

    public static func module(id: String) -> Module? {
        modules.first { $0.id == id }
    }

    public static func lesson(id: String) -> Lesson? {
        allLessons.first { $0.id == id }
    }

    /// Returns whether a module is unlocked given current `UserProgress`.
    public static func isModuleUnlocked(_ module: Module, progress: UserProgress) -> Bool {
        if progress.settings.unlockAllLessons || module.isEntryTrack {
            return true
        }
        guard let prereqId = module.prerequisiteModuleId,
              let prereqModule = self.module(id: prereqId) else {
            return true
        }
        return prereqModule.lessons.allSatisfy { lesson in
            progress.lessonProgress[lesson.id]?.status(for: lesson) == .passed
        }
    }

    /// Returns whether a lesson within a module is unlocked given current `UserProgress`.
    public static func isLessonUnlocked(_ lesson: Lesson, in module: Module, progress: UserProgress) -> Bool {
        if progress.settings.unlockAllLessons {
            return true
        }
        guard isModuleUnlocked(module, progress: progress) else {
            return false
        }
        guard let idx = module.lessons.firstIndex(where: { $0.id == lesson.id }) else {
            return false
        }
        if idx == 0 {
            return true
        }
        let previous = module.lessons[idx - 1]
        return progress.lessonProgress[previous.id]?.status(for: previous) == .passed
    }

    // MARK: - Module 1: Scales & Finger Mechanics (7 Lessons)

    private static let module1ScalesAndFingerings = Module(
        id: "module-1",
        index: 1,
        title: "Scales & Finger Mechanics",
        subtitle: "Thumb crossings, tactile topography, and major/minor fluency",
        isEntryTrack: true,
        prerequisiteModuleId: nil,
        lessons: [
            Lesson(
                id: "m1-l1",
                moduleId: "module-1",
                index: 1,
                title: "C Major Hands Separate",
                summary: "Master the 3+5 thumb-tuck pattern in right and left hands on all white keys.",
                theorySections: [
                    TheorySection(
                        id: "m1-l1-t1",
                        title: "The 3-Then-5 Thumb Crossing",
                        body: "Ascending the C Major scale in your right hand uses fingers 1-2-3 on C-D-E, then tucks your thumb (1) smoothly under finger 3 to land on F-G-A-B-C with 1-2-3-4-5.",
                        tip: "Keep your wrist level and loose. Note: MIDI hardware detects which keys you strike and when—not which physical finger strikes a key—so watch the finger badges carefully!",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [60, 62, 64, 65, 67, 69, 71, 72],
                            labeledNotes: [60: "1", 62: "2", 64: "3", 65: "1", 67: "2", 69: "3", 71: "4", 72: "5"],
                            previewNotes: [60, 62, 64, 65, 67, 69, 71, 72]
                        )
                    ),
                    TheorySection(
                        id: "m1-l1-t2",
                        title: "Left Hand Mirror Pattern",
                        body: "Ascending in the left hand starts on pinky 5 (C3) and uses 5-4-3-2-1 up to G3, then crosses finger 3 over the thumb onto A3-B3-C4 (3-2-1).",
                        tip: "MIDI keyboards cannot detect fingerings automatically—focus on smooth thumb crossings without twisting your elbow.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [48, 50, 52, 53, 55, 57, 59, 60],
                            labeledNotes: [48: "5", 50: "4", 52: "3", 53: "2", 55: "1", 57: "3", 59: "2", 60: "1"],
                            previewNotes: [48, 50, 52, 53, 55, 57, 59, 60]
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m1-l1-ex1",
                        title: "C Major Right Hand (Asc & Desc)",
                        hand: .right,
                        kind: .scaleAscendingDescending,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 1.0,
                        recommendedStartBpm: 65,
                        targetBpm: 85,
                        timeSignature: .fourFour,
                        scaleRoot: .c,
                        scaleType: .major,
                        octave: 4,
                        instructions: "RH: 1-2-3-1-2-3-4-5 up, 5-4-3-2-1-3-2-1 down."
                    ),
                    ExerciseSpec(
                        id: "m1-l1-ex2",
                        title: "C Major Left Hand (Asc & Desc)",
                        hand: .left,
                        kind: .scaleAscendingDescending,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 1.0,
                        recommendedStartBpm: 65,
                        targetBpm: 85,
                        timeSignature: .fourFour,
                        scaleRoot: .c,
                        scaleType: .major,
                        octave: 3,
                        instructions: "LH: 5-4-3-2-1-3-2-1 up, 1-2-3-1-2-3-4-5 down."
                    )
                ]
            ),
            Lesson(
                id: "m1-l2",
                moduleId: "module-1",
                index: 2,
                title: "C Major Contrary Motion & Hands Together",
                summary: "Coordinate both hands symmetrically in contrary motion before parallel octaves at 65–70 BPM.",
                theorySections: [
                    TheorySection(
                        id: "m1-l2-t1",
                        title: "Why Contrary Motion Comes First",
                        body: "In contrary motion, both thumbs start on Middle C (C4) and mirror each other outward: both hands cross their thumbs on the exact same beat (finger 3 -> thumb 1).",
                        tip: "Practice at 65–70 BPM so your brain locks in symmetrical thumb crossings before trying parallel octaves.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [48, 52, 55, 60, 64, 67, 72],
                            labeledNotes: [60: "1/1", 64: "3", 55: "2", 72: "5", 48: "5"],
                            previewNotes: [60, 62, 64, 65, 67, 69, 71, 72]
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m1-l2-ex1",
                        title: "C Major Contrary Motion",
                        hand: .contrary,
                        kind: .scaleContraryMotion,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 1.0,
                        recommendedStartBpm: 65,
                        targetBpm: 70,
                        timeSignature: .fourFour,
                        scaleRoot: .c,
                        scaleType: .major,
                        octave: 4
                    ),
                    ExerciseSpec(
                        id: "m1-l2-ex2",
                        title: "C Major Hands Together (Parallel Octaves)",
                        hand: .both,
                        kind: .scaleHandsTogether,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 1.0,
                        recommendedStartBpm: 65,
                        targetBpm: 70,
                        timeSignature: .fourFour,
                        scaleRoot: .c,
                        scaleType: .major,
                        octave: 4
                    )
                ]
            ),
            Lesson(
                id: "m1-l3",
                moduleId: "module-1",
                index: 3,
                title: "G Major Scale (F#)",
                summary: "Introduce your first sharp key while keeping the exact same C Major fingerings.",
                theorySections: [
                    TheorySection(
                        id: "m1-l3-t1",
                        title: "One Sharp: F# & The Circle of Fifths",
                        body: "G Major uses the formula W-W-H-W-W-W-H, which raises F to F# on the 7th degree so E→F# is a whole step and F#→G is a half step. Because G is a fifth above C, it adds the first sharp in the Circle of Fifths (order of sharps: F-C-G-D-A-E-B).",
                        keyTakeaways: [
                            "Scale Formula: Whole – Whole – Half – Whole – Whole – Whole – Half.",
                            "F# is played by RH finger 4 and LH finger 2; all crossings match C Major."
                        ],
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [67, 69, 71, 72, 74, 76, 78, 79],
                            labeledNotes: [67: "G", 78: "F# (4)", 79: "G"],
                            previewNotes: [67, 69, 71, 72, 74, 76, 78, 79]
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m1-l3-ex1",
                        title: "G Major Right Hand",
                        hand: .right,
                        kind: .scaleAscendingDescending,
                        recommendedStartBpm: 65,
                        targetBpm: 80,
                        scaleRoot: .g,
                        scaleType: .major,
                        octave: 4
                    ),
                    ExerciseSpec(
                        id: "m1-l3-ex2",
                        title: "G Major Left Hand",
                        hand: .left,
                        kind: .scaleAscendingDescending,
                        recommendedStartBpm: 65,
                        targetBpm: 80,
                        scaleRoot: .g,
                        scaleType: .major,
                        octave: 3
                    )
                ]
            ),
            Lesson(
                id: "m1-l4",
                moduleId: "module-1",
                index: 4,
                title: "F Major Scale (Bb)",
                summary: "Learn the 4-finger right-hand crossing so your thumb never lands on Bb.",
                theorySections: [
                    TheorySection(
                        id: "m1-l4-t1",
                        title: "The 1-2-3-4 Right-Hand Pattern",
                        body: "Because Bb is a black key on degree 4, playing F Major with 1-2-3-1 would force your thumb onto Bb. Instead, play F-G-A-Bb with 1-2-3-4, then tuck 1 under 4 onto C-D-E-F (1-2-3-4).",
                        tip: "LH stays standard: 5-4-3-2-1-3-2-1.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [65, 67, 69, 70, 72, 74, 76, 77],
                            labeledNotes: [65: "1", 67: "2", 69: "3", 70: "Bb(4)", 72: "1", 77: "4"],
                            previewNotes: [65, 67, 69, 70, 72, 74, 76, 77]
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m1-l4-ex1",
                        title: "F Major Right Hand (4-Finger Crossing)",
                        hand: .right,
                        kind: .scaleAscendingDescending,
                        recommendedStartBpm: 60,
                        targetBpm: 80,
                        scaleRoot: .f,
                        scaleType: .major,
                        octave: 4,
                        preferFlats: true
                    ),
                    ExerciseSpec(
                        id: "m1-l4-ex2",
                        title: "F Major Left Hand",
                        hand: .left,
                        kind: .scaleAscendingDescending,
                        recommendedStartBpm: 60,
                        targetBpm: 80,
                        scaleRoot: .f,
                        scaleType: .major,
                        octave: 3,
                        preferFlats: true
                    )
                ]
            ),
            Lesson(
                id: "m1-l5",
                moduleId: "module-1",
                index: 5,
                title: "D & A Major Scales",
                summary: "Navigate two and three sharps (F#, C#, G#) using the standard C Major fingering template.",
                theorySections: [
                    TheorySection(
                        id: "m1-l5-t1",
                        title: "Adding C# and G#",
                        body: "D Major adds C# to G Major's F# (played by RH finger 3 and 4). A Major adds G# as the leading tone. Both keys keep the standard 1-2-3-1-2-3-4-5 RH fingering.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [62, 64, 66, 67, 69, 71, 73, 74],
                            labeledNotes: [62: "D", 66: "F#", 73: "C#"],
                            previewNotes: [62, 64, 66, 67, 69, 71, 73, 74]
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m1-l5-ex1",
                        title: "D Major Right Hand",
                        hand: .right,
                        kind: .scaleAscendingDescending,
                        recommendedStartBpm: 60,
                        targetBpm: 80,
                        scaleRoot: .d,
                        scaleType: .major,
                        octave: 4
                    ),
                    ExerciseSpec(
                        id: "m1-l5-ex2",
                        title: "A Major Right & Left Hand",
                        hand: .both,
                        kind: .scaleAscendingDescending,
                        recommendedStartBpm: 55,
                        targetBpm: 75,
                        scaleRoot: .a,
                        scaleType: .major,
                        octave: 4
                    )
                ]
            ),
            Lesson(
                id: "m1-l6",
                moduleId: "module-1",
                index: 6,
                title: "Black-Key Scales (Bb & Eb Major)",
                summary: "Master ergonomic crossings when starting directly on black keys.",
                theorySections: [
                    TheorySection(
                        id: "m1-l6-t1",
                        title: "Black-Key Entry Points",
                        body: "When starting on Bb or Eb, keep your thumb off the black keys. Bb Major RH starts with finger 4 on Bb (4-1-2-3-1-2-3-4) and LH starts with 3 (3-2-1-4-3-2-1-3). Eb Major RH starts with 3 (3-1-2-3-4-1-2-3).",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [58, 60, 62, 63, 65, 67, 69, 70],
                            labeledNotes: [58: "Bb(4)", 60: "C(1)", 63: "Eb(3)", 65: "F(1)"],
                            previewNotes: [58, 60, 62, 63, 65, 67, 69, 70]
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m1-l6-ex1",
                        title: "Bb Major Right Hand",
                        hand: .right,
                        kind: .scaleAscendingDescending,
                        recommendedStartBpm: 60,
                        targetBpm: 75,
                        scaleRoot: .aSharp,
                        scaleType: .major,
                        octave: 3,
                        preferFlats: true
                    ),
                    ExerciseSpec(
                        id: "m1-l6-ex2",
                        title: "Eb Major Right & Left Hand",
                        hand: .right,
                        kind: .scaleAscendingDescending,
                        recommendedStartBpm: 60,
                        targetBpm: 75,
                        scaleRoot: .dSharp,
                        scaleType: .major,
                        octave: 4,
                        preferFlats: true
                    )
                ]
            ),
            Lesson(
                id: "m1-l7",
                moduleId: "module-1",
                index: 7,
                title: "Natural Minor Scales (Am, Em, Dm)",
                summary: "Connect relative minors (A, E, D) to C, G, and F Major using W-H-W-W-H-W-W.",
                theorySections: [
                    TheorySection(
                        id: "m1-l7-t1",
                        title: "Relative Minor Connection",
                        body: "Every major scale has a relative minor starting on its 6th degree: A minor shares C major's white keys; E minor shares G major's F#; D minor shares F major's Bb.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [57, 59, 60, 62, 64, 65, 67, 69],
                            labeledNotes: [57: "A", 60: "C (b3)", 65: "F (b6)", 67: "G (b7)"],
                            previewNotes: [57, 59, 60, 62, 64, 65, 67, 69]
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m1-l7-ex1",
                        title: "A Natural Minor (RH)",
                        hand: .right,
                        kind: .scaleAscendingDescending,
                        recommendedStartBpm: 65,
                        targetBpm: 80,
                        scaleRoot: .a,
                        scaleType: .naturalMinor,
                        octave: 4
                    ),
                    ExerciseSpec(
                        id: "m1-l7-ex2",
                        title: "E & D Natural Minor (RH)",
                        hand: .right,
                        kind: .scaleAscendingDescending,
                        recommendedStartBpm: 60,
                        targetBpm: 75,
                        scaleRoot: .e,
                        scaleType: .naturalMinor,
                        secondaryScaleRoot: .d,
                        octave: 4
                    )
                ]
            )
        ]
    )

    // MARK: - Module 2: Triads & Diatonic Harmony (5 Lessons)

    private static let module2TriadsAndDiatonicHarmony = Module(
        id: "module-2",
        index: 2,
        title: "Triads & Diatonic Harmony",
        subtitle: "12-key tactile chord shapes, rapid quality switching, and diatonic harmony",
        isEntryTrack: true,
        prerequisiteModuleId: nil,
        lessons: [
            Lesson(
                id: "m2-l1",
                moduleId: "module-2",
                index: 1,
                title: "Major Triads by Tactile Shape",
                summary: "Learn all 12 major triads grouped by physical hand geometry rather than rote memorization.",
                theorySections: [
                    TheorySection(
                        id: "m2-l1-t1",
                        title: "Tactile Triad Families & Semitone Formula",
                        body: "Every Major Triad uses the exact same interval recipe: Root + 4 semitones (Major 3rd) + 3 semitones (Minor 3rd) = [0, 4, 7]. Grouping the 12 keys by physical keyboard geometry lets your hand recognize shapes instantly: All-White (C, F, G), Oreo White-Black-White (D, E, A), Reverse-Oreo Black-White-Black (Db, Eb, Ab), and Unique Shapes (Gb all-black, Bb B-W-W, B W-B-B).",
                        keyTakeaways: [
                            "Major Triad Formula = Root + 4 semitones + 3 semitones.",
                            "Fingers 1–3–5 (RH) or 5–3–1 (LH) naturally outline root-position triads."
                        ],
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [62, 66, 69],
                            labeledNotes: [62: "D (W)", 66: "F# (B)", 69: "A (W)"],
                            previewNotes: [62, 66, 69],
                            previewStepDurationSeconds: 1.0,
                            playSimultaneously: true
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m2-l1-ex1",
                        title: "Tier 1 & 2: White & Oreo Major Triads",
                        hand: .right,
                        kind: .tieredShapeTriads,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 60,
                        targetBpm: 75,
                        chordRoots: [.c, .f, .g, .d, .e, .a],
                        chordQualities: [.major],
                        octave: 4,
                        tier: 1
                    ),
                    ExerciseSpec(
                        id: "m2-l1-ex2",
                        title: "Tier 3: Black-Key & Special Major Triads",
                        hand: .right,
                        kind: .tieredShapeTriads,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 55,
                        targetBpm: 70,
                        chordRoots: [.cSharp, .dSharp, .gSharp, .fSharp, .aSharp, .b],
                        chordQualities: [.major],
                        octave: 4,
                        tier: 3,
                        preferFlats: true
                    )
                ]
            ),
            Lesson(
                id: "m2-l2",
                moduleId: "module-2",
                index: 2,
                title: "Minor Triads by Tactile Shape",
                summary: "Lower the middle third by one semitone across all 12 keys.",
                theorySections: [
                    TheorySection(
                        id: "m2-l2-t1",
                        title: "Flattening the 3rd (1 - b3 - 5)",
                        body: "To turn any Major triad into Minor, move only your middle finger left by one half-step. All-white minor triads are Dm, Em, and Am; Oreo minor triads are Cm, Fm, Gm.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [60, 63, 67],
                            labeledNotes: [60: "C", 63: "Eb (b3)", 67: "G"],
                            previewNotes: [60, 63, 67],
                            previewStepDurationSeconds: 1.0,
                            playSimultaneously: true
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m2-l2-ex1",
                        title: "Tier 1 & 2: White & Oreo Minor Triads",
                        hand: .right,
                        kind: .tieredShapeTriads,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 60,
                        targetBpm: 75,
                        chordRoots: [.d, .e, .a, .c, .f, .g],
                        chordQualities: [.minor],
                        octave: 4,
                        tier: 1,
                        preferFlats: true
                    ),
                    ExerciseSpec(
                        id: "m2-l2-ex2",
                        title: "Tier 3: Black-Key Minor Triads",
                        hand: .right,
                        kind: .tieredShapeTriads,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 55,
                        targetBpm: 70,
                        chordRoots: [.cSharp, .dSharp, .fSharp, .gSharp, .aSharp, .b],
                        chordQualities: [.minor],
                        octave: 4,
                        tier: 3,
                        preferFlats: false
                    )
                ]
            ),
            Lesson(
                id: "m2-l3",
                moduleId: "module-2",
                index: 3,
                title: "Major vs Minor Rapid Toggle",
                summary: "Build instant third-finger reflexes by toggling Major to Minor on the same root.",
                theorySections: [
                    TheorySection(
                        id: "m2-l3-t1",
                        title: "The Bright-to-Dark Toggle",
                        body: "Keep your thumb (1) and pinky (5) anchored on the root and fifth while sliding only finger 3 down a half-step to switch from Major to Minor.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [60, 63, 64, 67],
                            labeledNotes: [60: "1", 63: "b3", 64: "3", 67: "5"],
                            previewNotes: [60, 64, 67, 60, 63, 67],
                            previewStepDurationSeconds: 0.35
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m2-l3-ex1",
                        title: "Major/Minor Toggle (C, F, G, D, A, E)",
                        hand: .right,
                        kind: .majorMinorRapidToggle,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 60,
                        targetBpm: 80,
                        chordRoots: [.c, .f, .g, .d, .a, .e],
                        octave: 4
                    )
                ]
            ),
            Lesson(
                id: "m2-l4",
                moduleId: "module-2",
                index: 4,
                title: "Diatonic Triads (I–ii–iii–IV–V–vi–vii°)",
                summary: "Walk the seven chords built naturally inside C, G, and F Major.",
                theorySections: [
                    TheorySection(
                        id: "m2-l4-t1",
                        title: "The Diatonic Chord Recipe (Scale → Chords)",
                        body: "Building a 3-note triad on every step of a Major Scale using only notes from that scale always yields the exact same Roman-numeral family: Uppercase = Major (I, IV, V), Lowercase = minor (ii, iii, vi), and ° = diminished (vii°). That's why knowing one key's scale immediately tells you every natural chord in songs written in that key!",
                        keyTakeaways: [
                            "Primary Major Chords in any key: I, IV, V (e.g., C, F, G).",
                            "Relative Minor & Secondary Chords: ii, iii, vi (e.g., Dm, Em, Am).",
                            "Leading-Tone Tension Chord: vii° (e.g., Bdim)."
                        ],
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [60, 64, 67, 62, 65, 69],
                            labeledNotes: [60: "I", 62: "ii"],
                            previewNotes: [60, 64, 67]
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m2-l4-ex1",
                        title: "Diatonic Triads in C Major",
                        hand: .right,
                        kind: .diatonicTriads,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 60,
                        targetBpm: 75,
                        scaleRoot: .c,
                        octave: 4
                    ),
                    ExerciseSpec(
                        id: "m2-l4-ex2",
                        title: "Diatonic Triads in G & F Major",
                        hand: .right,
                        kind: .diatonicTriads,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 55,
                        targetBpm: 70,
                        scaleRoot: .g,
                        octave: 4
                    ),
                    ExerciseSpec(
                        id: "m2-l4-ex3",
                        title: "Diatonic Triads in F Major",
                        hand: .right,
                        kind: .diatonicTriads,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 55,
                        targetBpm: 70,
                        scaleRoot: .f,
                        octave: 4,
                        preferFlats: true
                    )
                ]
            ),
            Lesson(
                id: "m2-l5",
                moduleId: "module-2",
                index: 5,
                title: "Diminished & Suspended Triads",
                summary: "Explore tense diminished chords (1-b3-b5) and open sus2/sus4 colors.",
                theorySections: [
                    TheorySection(
                        id: "m2-l5-t1",
                        title: "Tension & Release",
                        body: "Diminished triads stack two minor thirds (0-3-6). Suspended chords replace the 3rd with a 2nd (sus2: 0-2-7) or 4th (sus4: 0-5-7) before resolving back to Major.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [60, 65, 67],
                            labeledNotes: [60: "C", 65: "F (sus4)", 67: "G"],
                            previewNotes: [60, 65, 67],
                            previewStepDurationSeconds: 0.9,
                            playSimultaneously: true
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m2-l5-ex1",
                        title: "dim, sus2, sus4 & Resolution",
                        hand: .right,
                        kind: .diminishedAndSuspended,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 60,
                        targetBpm: 75,
                        chordRoots: [.c, .d, .f, .g],
                        chordQualities: [.diminished, .sus2, .sus4, .major],
                        octave: 4
                    )
                ]
            ),
            Lesson(
                id: "m2-l6",
                moduleId: "module-2",
                index: 6,
                title: "Minor-Key Diatonic Chords",
                summary: "Master the 7 natural minor chord families (i–ii°–III–iv–v–VI–VII) in A, E, and D Minor.",
                theorySections: [
                    TheorySection(
                        id: "m2-l6-t1",
                        title: "Minor Song Harmony",
                        body: "In Natural Minor, the chord qualities follow i–ii°–III–iv–v–VI–VII. In A Minor, those are Am, Bdim, C, Dm, Em, F, and G—the exact building blocks of dramatic pop, rock, and film songs.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [57, 60, 64, 65, 67, 69, 71, 72],
                            labeledNotes: [57: "i (Am)", 60: "III (C)", 65: "VI (F)", 67: "VII (G)"],
                            previewNotes: [57, 60, 64]
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m2-l6-ex1",
                        title: "Minor Diatonic Chords in A Minor",
                        hand: .right,
                        kind: .diatonicTriads,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 60,
                        targetBpm: 75,
                        scaleRoot: .a,
                        scaleType: .naturalMinor,
                        octave: 4
                    ),
                    ExerciseSpec(
                        id: "m2-l6-ex2",
                        title: "Minor Diatonic Chords in E & D Minor",
                        hand: .right,
                        kind: .diatonicTriads,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 55,
                        targetBpm: 70,
                        scaleRoot: .d,
                        scaleType: .naturalMinor,
                        octave: 4,
                        preferFlats: true
                    )
                ]
            )
        ]
    )

    // MARK: - Module 3: Inversions & Voice Leading (4 Lessons)

    private static let module3InversionsAndVoiceLeading = Module(
        id: "module-3",
        index: 3,
        title: "Inversions & Voice Leading",
        subtitle: "Slash bass inversions, smooth register transitions, and two-hand comping",
        isEntryTrack: false,
        prerequisiteModuleId: "module-2",
        lessons: [
            Lesson(
                id: "m3-l1",
                moduleId: "module-3",
                index: 1,
                title: "Triad Inversions",
                summary: "Rotate C, F, and G triads across root position, 1st inversion, and 2nd inversion.",
                theorySections: [
                    TheorySection(
                        id: "m3-l1-t1",
                        title: "Same Notes, Different Lowest Note",
                        body: "Rotating the bottom note up an octave creates 1st inversion (3rd in the bass, e.g. C/E = E-G-C) and 2nd inversion (5th in the bass, e.g. C/G = G-C-E). The chord is still C Major, but its lowest note defines the inversion and lets you connect chords without jumping.",
                        keyTakeaways: [
                            "Root Position: Root on bottom (1–3–5, fingers 1–3–5 RH).",
                            "1st Inversion (C/E): 3rd on bottom (3–5–1, compact 1–2–5 RH).",
                            "2nd Inversion (C/G): 5th on bottom (5–1–3, fingers 1–3–5 RH)."
                        ],
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [64, 67, 72],
                            labeledNotes: [64: "E (Bass)", 67: "G", 72: "C"],
                            previewNotes: [64, 67, 72],
                            previewStepDurationSeconds: 0.9,
                            playSimultaneously: true
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m3-l1-ex1",
                        title: "C, F, G Triad Inversions",
                        hand: .right,
                        kind: .triadInversions,
                        matchingMode: .voicedChordWithBass,
                        repetitions: 1,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 60,
                        targetBpm: 75,
                        chordRoots: [.c, .f, .g],
                        chordQualities: [.major],
                        octave: 4
                    )
                ]
            ),
            Lesson(
                id: "m3-l2",
                moduleId: "module-3",
                index: 2,
                title: "Closest-Position I–IV–V",
                summary: "Connect I, IV, and V chords with minimal hand movement inside a tight register window.",
                theorySections: [
                    TheorySection(
                        id: "m3-l2-t1",
                        title: "Smooth Voice Leading",
                        body: "Instead of jumping from C root position up to F root position, keep C on the bottom and step E->F and G->A (F 2nd inversion). Every voice moves at most a step!",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [60, 65, 69],
                            labeledNotes: [60: "C (common)", 65: "F", 69: "A"],
                            previewNotes: [60, 65, 69],
                            previewStepDurationSeconds: 0.9,
                            playSimultaneously: true
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m3-l2-ex1",
                        title: "Closest I–IV–V–I in C",
                        hand: .right,
                        kind: .voiceLeadingProgression,
                        matchingMode: .tightRegisterWindow(centerMidi: 64, maxRadius: 12),
                        repetitions: 2,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 60,
                        targetBpm: 75,
                        scaleRoot: .c,
                        progressionRomanNumerals: ["I", "IV", "V", "I"]
                    ),
                    ExerciseSpec(
                        id: "m3-l2-ex2",
                        title: "Closest I–IV–V–I in G",
                        hand: .right,
                        kind: .voiceLeadingProgression,
                        matchingMode: .tightRegisterWindow(centerMidi: 64, maxRadius: 12),
                        repetitions: 2,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 55,
                        targetBpm: 70,
                        scaleRoot: .g,
                        progressionRomanNumerals: ["I", "IV", "V", "I"]
                    )
                ]
            ),
            Lesson(
                id: "m3-l3",
                moduleId: "module-3",
                index: 3,
                title: "Pop I–V–vi–IV Progression",
                summary: "Play the four-chord pop progression smoothly inside a tight register window.",
                theorySections: [
                    TheorySection(
                        id: "m3-l3-t1",
                        title: "The Four-Chord Engine",
                        body: "In C Major, I–V–vi–IV is C–G–Am–F. Voice-leading them in one hand position lets you focus on groove and dynamics rather than looking down at your hands.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [60, 64, 67],
                            labeledNotes: [60: "C", 64: "E", 67: "G"],
                            previewNotes: [60, 64, 67],
                            previewStepDurationSeconds: 0.9,
                            playSimultaneously: true
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m3-l3-ex1",
                        title: "Pop I–V–vi–IV in C & F",
                        hand: .right,
                        kind: .voiceLeadingProgression,
                        matchingMode: .tightRegisterWindow(centerMidi: 64, maxRadius: 12),
                        repetitions: 2,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 65,
                        targetBpm: 80,
                        scaleRoot: .c,
                        progressionRomanNumerals: ["I", "V", "vi", "IV"]
                    )
                ]
            ),
            Lesson(
                id: "m3-l4",
                moduleId: "module-3",
                index: 4,
                title: "Two-Hand Comping & Rhythmic Grooves",
                summary: "Pair left-hand bass roots with rhythmic right-hand chord comping hits.",
                theorySections: [
                    TheorySection(
                        id: "m3-l4-t1",
                        title: "Splitting Bass & Harmony",
                        body: "Your left hand anchors the root on beat 1 while your right hand supplies compact, voice-led chords on beats 1 and 3—the foundation of pop, rock, and jazz accompaniment.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [48, 60, 64, 67],
                            labeledNotes: [48: "LH Root", 60: "RH", 64: "RH", 67: "RH"],
                            previewNotes: [48, 60, 64, 67],
                            previewStepDurationSeconds: 0.9,
                            playSimultaneously: true
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m3-l4-ex1",
                        title: "Two-Hand Groove (I–V–vi–IV)",
                        hand: .both,
                        kind: .twoHandComping,
                        matchingMode: .voicedChordWithBass,
                        repetitions: 1,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 65,
                        targetBpm: 80,
                        scaleRoot: .c,
                        progressionRomanNumerals: ["I", "V", "vi", "IV"]
                    )
                ]
            ),
            Lesson(
                id: "m3-l5",
                moduleId: "module-3",
                index: 5,
                title: "Classic Song Progressions (vi–IV–I–V & 50s)",
                summary: "Fluidly cycle through vi–IV–I–V, I–vi–IV–V, and minor i–VI–III–VII in multiple keys.",
                theorySections: [
                    TheorySection(
                        id: "m3-l5-t1",
                        title: "One Shape Family, Many Songs",
                        body: "Rotating the four chords of I–V–vi–IV to start on vi (Am–F–C–G) changes the emotional center completely. Practicing them with closest voice leading unlocks hundreds of songs instantly.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [57, 60, 64, 65],
                            labeledNotes: [57: "A", 60: "C", 64: "E", 65: "F (to IV)"],
                            previewNotes: [57, 60, 64],
                            previewStepDurationSeconds: 0.9,
                            playSimultaneously: true
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m3-l5-ex1",
                        title: "50s Turnaround (I–vi–IV–V in C & G)",
                        hand: .right,
                        kind: .voiceLeadingProgression,
                        matchingMode: .tightRegisterWindow(centerMidi: 64, maxRadius: 12),
                        repetitions: 2,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 65,
                        targetBpm: 80,
                        scaleRoot: .c,
                        progressionRomanNumerals: ["I", "vi", "IV", "V"]
                    ),
                    ExerciseSpec(
                        id: "m3-l5-ex2",
                        title: "Minor Epic Progression (i–VI–III–VII in Am)",
                        hand: .right,
                        kind: .voiceLeadingProgression,
                        matchingMode: .tightRegisterWindow(centerMidi: 64, maxRadius: 12),
                        repetitions: 2,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 65,
                        targetBpm: 80,
                        scaleRoot: .a,
                        progressionRomanNumerals: ["i", "VI", "III", "VII"]
                    )
                ]
            ),
            Lesson(
                id: "m3-l6",
                moduleId: "module-3",
                index: 6,
                title: "Descending Bass Walkdowns & Slash Chords",
                summary: "Walk your left hand stepwise down the scale (C -> G/B -> Am -> C/G -> F) under steady RH chords.",
                theorySections: [
                    TheorySection(
                        id: "m3-l6-t1",
                        title: "Basslines Tell the Story",
                        body: "A descending bassline—C, B, A, G, F, E, D, G—creates irresistible forward motion while your right hand barely moves between chord shapes.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [48, 47, 45, 43, 41],
                            labeledNotes: [48: "C", 47: "B (G/B)", 45: "A (Am)", 43: "G (C/G)", 41: "F"],
                            previewNotes: [48, 47, 45, 43, 41]
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m3-l6-ex1",
                        title: "8-Chord Slash Bass Walkdown in C",
                        hand: .both,
                        kind: .slashBassProgression,
                        matchingMode: .voicedChordWithBass,
                        repetitions: 1,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 58,
                        targetBpm: 74,
                        scaleRoot: .c,
                        progressionRomanNumerals: ["I", "V/7", "vi", "I/5", "IV", "I/3", "ii7", "V"]
                    )
                ]
            ),
            Lesson(
                id: "m3-l7",
                moduleId: "module-3",
                index: 7,
                title: "Borrowed Chords & Song Color (IV–iv–I)",
                summary: "Use modal mixture chords (minor iv, III7, bVII) for rich bridges and heartfelt resolutions.",
                theorySections: [
                    TheorySection(
                        id: "m3-l7-t1",
                        title: "Borrowing from Parallel Minor",
                        body: "Dropping the 3rd of the IV chord (F Major -> F Minor in C Major) creates a bittersweet half-step pull (Ab -> G) back home to C.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [60, 65, 68, 67],
                            labeledNotes: [60: "C", 65: "F", 68: "Ab (iv)", 67: "G (resolves)"],
                            previewNotes: [60, 65, 68],
                            previewStepDurationSeconds: 0.9,
                            playSimultaneously: true
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m3-l7-ex1",
                        title: "Plagal Color (I–IV–iv–I in C)",
                        hand: .right,
                        kind: .voiceLeadingProgression,
                        matchingMode: .tightRegisterWindow(centerMidi: 64, maxRadius: 12),
                        repetitions: 2,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 60,
                        targetBpm: 75,
                        scaleRoot: .c,
                        progressionRomanNumerals: ["I", "IV", "iv", "I"],
                        preferFlats: true
                    ),
                    ExerciseSpec(
                        id: "m3-l7-ex2",
                        title: "Pop Lift (I–III7–vi–IV in C)",
                        hand: .right,
                        kind: .voiceLeadingProgression,
                        matchingMode: .tightRegisterWindow(centerMidi: 64, maxRadius: 12),
                        repetitions: 2,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 58,
                        targetBpm: 72,
                        scaleRoot: .c,
                        progressionRomanNumerals: ["I", "III7", "vi", "IV"]
                    )
                ]
            )
        ]
    )

    // MARK: - Module 4: 7th Chords, Shells & Grooves (3 Lessons)

    private static let module4SeventhsShellsAndGrooves = Module(
        id: "module-4",
        index: 4,
        title: "7th Chords, Shells & Grooves",
        subtitle: "Four-note 7th chords, 3-7 jazz shells, ii–V–I voice leading, and arpeggios",
        isEntryTrack: false,
        prerequisiteModuleId: "module-3",
        lessons: [
            Lesson(
                id: "m4-l1",
                moduleId: "module-4",
                index: 1,
                title: "Seventh Chords & 3-7 Shell Voicings",
                summary: "Add the 7th to triads and distill chords down to their essential 1-3-7 shell voicings.",
                theorySections: [
                    TheorySection(
                        id: "m4-l1-t1",
                        title: "Why Shells Omit the 5th",
                        body: "A chord's 3rd and 7th (guide tones) define its harmonic color. Playing just Root-3rd-7th (1-3-7 for maj7, 1-3-b7 for dom7, 1-b3-b7 for min7) sounds clean and open without mud.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [60, 64, 71],
                            labeledNotes: [60: "1 (C)", 64: "3 (E)", 71: "7 (B)"],
                            previewNotes: [60, 64, 71],
                            previewStepDurationSeconds: 0.9,
                            playSimultaneously: true
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m4-l1-ex1",
                        title: "Full 7th Chords (maj7, 7, m7, m7b5)",
                        hand: .right,
                        kind: .seventhChordsAndShells,
                        matchingMode: .pitchClassSet,
                        repetitions: 1,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 60,
                        targetBpm: 75,
                        chordRoots: [.c, .g, .d, .b],
                        chordQualities: [.major7, .dominant7, .minor7, .halfDiminished7],
                        octave: 4
                    ),
                    ExerciseSpec(
                        id: "m4-l1-ex2",
                        title: "3-Note Shell Voicings (1-3-7 / 1-b3-b7 / 1-3-b7)",
                        hand: .both,
                        kind: .seventhChordsAndShells,
                        matchingMode: .pitchClassSet,
                        repetitions: 1,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 60,
                        targetBpm: 75,
                        chordRoots: [.d, .g, .c, .f],
                        chordQualities: [.shellMinor7, .shellDominant7, .shellMajor7, .shellMajor7],
                        octave: 4
                    )
                ]
            ),
            Lesson(
                id: "m4-l2",
                moduleId: "module-4",
                index: 2,
                title: "Smooth ii–V–I Voice Leading & Shells",
                summary: "Master the most important cadence in jazz and modern harmony using guide-tone motion.",
                theorySections: [
                    TheorySection(
                        id: "m4-l2-t1",
                        title: "Guide-Tone Resolution",
                        body: "In Dm7 -> G7 -> Cmaj7, the 7th of Dm7 (C) steps down a half-step to the 3rd of G7 (B), while the 3rd of Dm7 (F) becomes the 7th of G7—then resolves down to E in Cmaj7.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [62, 65, 72],
                            labeledNotes: [62: "D", 65: "F (3)", 72: "C (7)"],
                            previewNotes: [62, 65, 72],
                            previewStepDurationSeconds: 0.9,
                            playSimultaneously: true
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m4-l2-ex1",
                        title: "ii–V–I Shells in C Major",
                        hand: .right,
                        kind: .iiVIProgression,
                        matchingMode: .tightRegisterWindow(centerMidi: 63, maxRadius: 12),
                        repetitions: 2,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 60,
                        targetBpm: 75,
                        scaleRoot: .c,
                        chordQualities: [.shellMinor7, .shellDominant7, .shellMajor7]
                    ),
                    ExerciseSpec(
                        id: "m4-l2-ex2",
                        title: "ii–V–I Full 7ths in F Major",
                        hand: .right,
                        kind: .iiVIProgression,
                        matchingMode: .tightRegisterWindow(centerMidi: 63, maxRadius: 12),
                        repetitions: 2,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 55,
                        targetBpm: 70,
                        scaleRoot: .f,
                        chordQualities: [.minor7, .dominant7, .major7],
                        preferFlats: true
                    )
                ]
            ),
            Lesson(
                id: "m4-l3",
                moduleId: "module-4",
                index: 3,
                title: "Broken Chords & Arpeggio Groove",
                summary: "Break chords into flowing 4/4 and 3/4 waltz arpeggio patterns.",
                theorySections: [
                    TheorySection(
                        id: "m4-l3-t1",
                        title: "Arpeggiating Across Meters",
                        body: "In 4/4 time, a 1-3-5-8 broken pattern fills one bar cleanly. In 3/4 waltz time, a 1-3-5 pattern gives each chord a three-beat lilt.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [60, 64, 67, 72],
                            labeledNotes: [60: "1", 64: "3", 67: "5", 72: "8"],
                            previewNotes: [60, 64, 67, 72],
                            previewStepDurationSeconds: 0.35
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m4-l3-ex1",
                        title: "4/4 Broken Chord Arpeggios",
                        hand: .right,
                        kind: .brokenChordsAndArpeggios,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 1.0,
                        recommendedStartBpm: 70,
                        targetBpm: 90,
                        timeSignature: .fourFour,
                        chordRoots: [.c, .a, .f, .g],
                        chordQualities: [.major, .minor, .major, .major],
                        octave: 4
                    ),
                    ExerciseSpec(
                        id: "m4-l3-ex2",
                        title: "3/4 Waltz Arpeggios",
                        hand: .right,
                        kind: .brokenChordsAndArpeggios,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 1.0,
                        recommendedStartBpm: 70,
                        targetBpm: 90,
                        timeSignature: .threeFour,
                        chordRoots: [.c, .f, .g, .c],
                        chordQualities: [.major, .major, .major, .major],
                        octave: 4
                    )
                ]
            ),
            Lesson(
                id: "m4-l4",
                moduleId: "module-4",
                index: 4,
                title: "Ballad Rolling Arpeggios (1–5–8–10)",
                summary: "Sweep smoothly across both hands with lush 1-5-8-10 ballad accompaniment patterns.",
                theorySections: [
                    TheorySection(
                        id: "m4-l4-t1",
                        title: "The Open 10th Ballad Sweep",
                        body: "Playing Root-5th-Octave in the lower range and adding the 3rd an octave up (the 10th) turns simple triads into wide, warm piano ballad textures.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [48, 55, 60, 64],
                            labeledNotes: [48: "1", 55: "5", 60: "8", 64: "10 (3rd)"],
                            previewNotes: [48, 55, 60, 64],
                            previewStepDurationSeconds: 0.35
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m4-l4-ex1",
                        title: "1–5–8–10 Ballad Roll (I–V–vi–IV)",
                        hand: .both,
                        kind: .balladArpeggioComping,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 1.0,
                        recommendedStartBpm: 68,
                        targetBpm: 88,
                        scaleRoot: .c,
                        progressionRomanNumerals: ["I", "V", "vi", "IV"]
                    )
                ]
            ),
            Lesson(
                id: "m4-l5",
                moduleId: "module-4",
                index: 5,
                title: "Syncopated Pop & R&B Comping",
                summary: "Lock in Beat 1 bass hits with upbeat '2-and' and Beat 4 right-hand rhythmic pushes.",
                theorySections: [
                    TheorySection(
                        id: "m4-l5-t1",
                        title: "Anticipating the Bar",
                        body: "Instead of hitting every chord squarely on beats 1 and 3, pushing the right hand onto the 'and' of Beat 2 (beat 2.5) immediately creates modern pop and R&B momentum.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [48, 60, 64, 67],
                            labeledNotes: [48: "Beat 1", 60: "RH Push", 64: "RH", 67: "RH"],
                            previewNotes: [48, 60, 64, 67],
                            previewStepDurationSeconds: 0.5,
                            playSimultaneously: true
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m4-l5-ex1",
                        title: "Pop Syncopation (I–V–vi–IV in C)",
                        hand: .both,
                        kind: .syncopatedComping,
                        matchingMode: .voicedChordWithBass,
                        repetitions: 1,
                        beatsPerStep: 1.0,
                        recommendedStartBpm: 66,
                        targetBpm: 84,
                        scaleRoot: .c,
                        progressionRomanNumerals: ["I", "V", "vi", "IV"]
                    )
                ]
            )
        ]
    )

    // MARK: - Module 5: Sight-Reading & Staff Fluency (5 Lessons)

    private static let module5SightReadingAndStaff = Module(
        id: "module-5",
        index: 5,
        title: "Sight-Reading & Staff Fluency",
        subtitle: "Landmark notes, interval recognition, rhythms, key signatures, and grand staff",
        isEntryTrack: true,
        prerequisiteModuleId: nil,
        lessons: [
            Lesson(
                id: "m5-l1",
                moduleId: "module-5",
                index: 1,
                title: "Treble Clef Landmarks",
                summary: "Learn how the 5-line staff works and anchor your eyes on Middle C4, Treble G4, and Treble C5.",
                theorySections: [
                    TheorySection(
                        id: "m5-l1-t1",
                        title: "1. How the 5-Line Staff Works",
                        body: "Sheet music is a pitch graph read left-to-right across time and bottom-to-top for pitch. A staff has 5 horizontal lines and 4 spaces between them. Every adjacent move from a line to the very next space (or space to line) is one alphabetical music step (A–B–C–D–E–F–G). When notes go above or below the 5 lines, short horizontal dashes called ledger lines extend the staff—like Middle C (C4) right below the Treble staff.",
                        keyTakeaways: [
                            "Bottom-to-top = low-to-high pitch on the keyboard (left-to-right).",
                            "Moving Line → Space → Line → Space walks stepwise through consecutive white keys.",
                            "Ledger lines are temporary extra lines for notes outside the 5-line grid (Middle C4 sits on one ledger line below Treble)."
                        ],
                        staffDiagrams: [
                            StaffDiagramItem(
                                id: "m5-l1-sd-c4",
                                label: "Middle C (C4)",
                                caption: "1 ledger line below staff",
                                prompt: StaffPrompt(
                                    clef: .treble,
                                    treblePitches: [SpelledPitch(letter: .c, octave: 4)],
                                    rhythmValue: .whole
                                )
                            ),
                            StaffDiagramItem(
                                id: "m5-l1-sd-e4",
                                label: "Line 1 (E4)",
                                caption: "Bottom line of Treble",
                                prompt: StaffPrompt(
                                    clef: .treble,
                                    treblePitches: [SpelledPitch(letter: .e, octave: 4)],
                                    rhythmValue: .whole
                                )
                            ),
                            StaffDiagramItem(
                                id: "m5-l1-sd-f4",
                                label: "Space 1 (F4)",
                                caption: "Bottom space (1 step above E4)",
                                prompt: StaffPrompt(
                                    clef: .treble,
                                    treblePitches: [SpelledPitch(letter: .f, octave: 4)],
                                    rhythmValue: .whole
                                )
                            )
                        ]
                    ),
                    TheorySection(
                        id: "m5-l1-t2",
                        title: "2. The Treble (G) Clef & Your 3 Landmark Anchors",
                        body: "The Treble Clef is actually an ornate letter 'G' whose inner spiral curls directly around Line 2—fixing Line 2 as G4 (the G above Middle C). Instead of slowly counting lines from the bottom every time, memorize 3 anchor notes: Middle C (C4) below, Treble G (G4) on Line 2, and Treble C (C5) in Space 3. For quick double-checks, the 4 Spaces spell F-A-C-E from bottom to top, and the 5 Lines are E-G-B-D-F ('Every Good Boy Does Fine').",
                        tip: "Scoring evaluates attack timing (NoteOn) against the beat; hold duration is not penalized.",
                        keyTakeaways: [
                            "Treble Clef = G Clef: Line 2 is always G4.",
                            "3 Fast Landmarks: C4 (ledger below) • G4 (Line 2) • C5 (Space 3).",
                            "Treble Spaces = F-A-C-E | Treble Lines = E-G-B-D-F."
                        ],
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [60, 64, 67, 72, 77],
                            labeledNotes: [60: "C4", 64: "E4 (L1)", 67: "G4 (L2)", 72: "C5 (S3)", 77: "F5 (L5)"],
                            previewNotes: [60, 67, 72]
                        ),
                        staffDiagrams: [
                            StaffDiagramItem(
                                id: "m5-l1-sd-g4",
                                label: "G4 (Line 2)",
                                caption: "Clef spiral wraps this line",
                                prompt: StaffPrompt(
                                    clef: .treble,
                                    treblePitches: [SpelledPitch(letter: .g, octave: 4)],
                                    rhythmValue: .whole
                                )
                            ),
                            StaffDiagramItem(
                                id: "m5-l1-sd-c5",
                                label: "C5 (Space 3)",
                                caption: "High C landmark (F-A-C-E)",
                                prompt: StaffPrompt(
                                    clef: .treble,
                                    treblePitches: [SpelledPitch(letter: .c, octave: 5)],
                                    rhythmValue: .whole
                                )
                            ),
                            StaffDiagramItem(
                                id: "m5-l1-sd-f5",
                                label: "F5 (Line 5)",
                                caption: "Top line of Treble",
                                prompt: StaffPrompt(
                                    clef: .treble,
                                    treblePitches: [SpelledPitch(letter: .f, octave: 5)],
                                    rhythmValue: .whole
                                )
                            )
                        ]
                    ),
                    TheorySection(
                        id: "m5-l1-t3",
                        title: "3. Reading Neighbor Notes Without Counting",
                        body: "Once you spot C4, G4, and C5 instantly, every other note is just one step away: D4 hangs immediately below Line 1 (E4), A4 sits in the space right above G4, and B4 sits on the middle line right below C5. Train your eye to see 'one step above G4 = A4' rather than reciting E-G-B-D-F every bar.",
                        keyTakeaways: [
                            "D4 = hangs under Line 1 | F4 = Space 1 just above E4.",
                            "A4 = Space 2 just above G4 | B4 = Line 3 just below C5."
                        ]
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m5-l1-ex1",
                        title: "Treble Clef Landmark Drill",
                        hand: .right,
                        kind: .staffLandmarks,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 1.0,
                        recommendedStartBpm: 55,
                        targetBpm: 70,
                        clef: .treble
                    )
                ],
                isAttackTimingNotice: true
            ),
            Lesson(
                id: "m5-l2",
                moduleId: "module-5",
                index: 2,
                title: "Bass Clef Landmarks",
                summary: "Master the Bass (F) Clef for your left hand using F3, C3, and Middle C4.",
                theorySections: [
                    TheorySection(
                        id: "m5-l2-t1",
                        title: "1. The Bass (F) Clef & Left-Hand Register",
                        body: "Notes below Middle C live on the Bass Staff. The Bass Clef is an ornate letter 'F' whose two dots sit directly above and below Line 4—locking Line 4 as F3 (the F below Middle C). From F3, your three instant left-hand landmarks are: Bass C (C3) in Space 2, Bass F (F3) on Line 4, and Middle C (C4) sitting on one ledger line above the top of the Bass staff.",
                        keyTakeaways: [
                            "Bass Clef = F Clef: the two dots straddle Line 4 (F3).",
                            "3 Fast Landmarks: C3 (Space 2) • F3 (Line 4) • C4 (ledger line above).",
                            "Bass Lines (bottom to top): G-B-D-F-A ('Good Boys Do Fine Always').",
                            "Bass Spaces (bottom to top): A-C-E-G ('All Cows Eat Grass')."
                        ],
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [43, 48, 53, 57, 60],
                            labeledNotes: [43: "G2 (L1)", 48: "C3 (S2)", 53: "F3 (L4)", 57: "A3 (L5)", 60: "C4"],
                            previewNotes: [48, 53, 60]
                        ),
                        staffDiagrams: [
                            StaffDiagramItem(
                                id: "m5-l2-sd-g2",
                                label: "G2 (Line 1)",
                                caption: "Bottom line of Bass",
                                prompt: StaffPrompt(
                                    clef: .bass,
                                    bassPitches: [SpelledPitch(letter: .g, octave: 2)],
                                    rhythmValue: .whole
                                )
                            ),
                            StaffDiagramItem(
                                id: "m5-l2-sd-c3",
                                label: "C3 (Space 2)",
                                caption: "Bass C landmark",
                                prompt: StaffPrompt(
                                    clef: .bass,
                                    bassPitches: [SpelledPitch(letter: .c, octave: 3)],
                                    rhythmValue: .whole
                                )
                            ),
                            StaffDiagramItem(
                                id: "m5-l2-sd-f3",
                                label: "F3 (Line 4)",
                                caption: "Between the two clef dots",
                                prompt: StaffPrompt(
                                    clef: .bass,
                                    bassPitches: [SpelledPitch(letter: .f, octave: 3)],
                                    rhythmValue: .whole
                                )
                            ),
                            StaffDiagramItem(
                                id: "m5-l2-sd-c4",
                                label: "Middle C (C4)",
                                caption: "1 ledger line above Bass",
                                prompt: StaffPrompt(
                                    clef: .bass,
                                    bassPitches: [SpelledPitch(letter: .c, octave: 4)],
                                    rhythmValue: .whole
                                )
                            )
                        ]
                    ),
                    TheorySection(
                        id: "m5-l2-t2",
                        title: "2. Why Bass Lines Look Shifted Down by One",
                        body: "A common beginner trap is reading Bass Clef using Treble note names. Notice every line/space in Bass Clef is shifted one line higher visually for the same letter (e.g., Bass G2 is Line 1 while Treble G4 is Line 2; Bass F3 is Line 4 while Treble F4 is Space 1). Anchoring on F3 (the dots) and C3 (Space 2) prevents Treble-to-Bass confusion.",
                        keyTakeaways: [
                            "Middle C (C4) is the exact bridge: 1 ledger line below Treble = 1 ledger line above Bass.",
                            "Never apply Treble 'FACE' to Bass Clef—use Bass 'A-C-E-G' for spaces."
                        ]
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m5-l2-ex1",
                        title: "Bass Clef Landmark Drill",
                        hand: .left,
                        kind: .staffLandmarks,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 1.0,
                        recommendedStartBpm: 55,
                        targetBpm: 70,
                        clef: .bass
                    )
                ],
                isAttackTimingNotice: true
            ),
            Lesson(
                id: "m5-l3",
                moduleId: "module-5",
                index: 3,
                title: "Intervals on the Staff",
                summary: "Recognize 2nds, 3rds, 4ths, 5ths, and Octaves instantly by geometric line/space parity.",
                theorySections: [
                    TheorySection(
                        id: "m5-l3-t1",
                        title: "1. Sight-Reading by Shape: Odd vs. Even Parity",
                        body: "Fluent sight-readers don't name every single note—they read the visual distance (interval) from one note to the next. Every odd-numbered interval (3rd, 5th, 7th) ALWAYS sits Line-to-Line or Space-to-Space. Every even-numbered interval (2nd, 4th, 6th, Octave) ALWAYS mixes one Line and one Space!",
                        keyTakeaways: [
                            "2nd (Step): adjacent Line + Space (noteheads touch diagonally when stacked).",
                            "3rd (Skip): Line → next Line, or Space → next Space.",
                            "5th (Chord Shell): Line → skip a line → Line (or Space → skip a space → Space).",
                            "Octave (8ve): 1 Line + 1 Space, spanning 7 steps (same letter name)."
                        ],
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [60, 62, 64, 65, 67, 72],
                            labeledNotes: [60: "1", 62: "2nd", 64: "3rd", 65: "4th", 67: "5th", 72: "8ve"],
                            previewNotes: [60, 64]
                        ),
                        staffDiagrams: [
                            StaffDiagramItem(
                                id: "m5-l3-sd-2nd",
                                label: "2nd (C4–D4)",
                                caption: "Adjacent step: offset side-by-side",
                                prompt: StaffPrompt(
                                    clef: .treble,
                                    treblePitches: [SpelledPitch(letter: .c, octave: 4), SpelledPitch(letter: .d, octave: 4)],
                                    rhythmValue: .half
                                )
                            ),
                            StaffDiagramItem(
                                id: "m5-l3-sd-3rd",
                                label: "3rd (C4–E4)",
                                caption: "Odd: Line-to-Line (skip 0)",
                                prompt: StaffPrompt(
                                    clef: .treble,
                                    treblePitches: [SpelledPitch(letter: .c, octave: 4), SpelledPitch(letter: .e, octave: 4)],
                                    rhythmValue: .half
                                )
                            ),
                            StaffDiagramItem(
                                id: "m5-l3-sd-5th",
                                label: "5th (C4–G4)",
                                caption: "Odd: Line-to-Line (skip 1 line)",
                                prompt: StaffPrompt(
                                    clef: .treble,
                                    treblePitches: [SpelledPitch(letter: .c, octave: 4), SpelledPitch(letter: .g, octave: 4)],
                                    rhythmValue: .half
                                )
                            ),
                            StaffDiagramItem(
                                id: "m5-l3-sd-8ve",
                                label: "Octave (C4–C5)",
                                caption: "Even: Ledger Line + Space 3",
                                prompt: StaffPrompt(
                                    clef: .treble,
                                    treblePitches: [SpelledPitch(letter: .c, octave: 4), SpelledPitch(letter: .c, octave: 5)],
                                    rhythmValue: .half
                                )
                            )
                        ]
                    ),
                    TheorySection(
                        id: "m5-l3-t2",
                        title: "2. How Interval Reading Unlocks Chords on Sight",
                        body: "A root-position triad on the staff looks like a tidy snowman of three Lines (E–G–B) or three Spaces (F–A–C) stacked together! When the top note jumps a 4th instead of a 3rd, you instantly recognize a 1st or 2nd inversion without spelling every pitch individually.",
                        keyTakeaways: [
                            "3 stacked Lines or 3 stacked Spaces = Root-Position Triad.",
                            "3rd on bottom + 4th on top = 1st Inversion; 4th on bottom + 3rd on top = 2nd Inversion."
                        ]
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m5-l3-ex1",
                        title: "Treble Staff Intervals",
                        hand: .right,
                        kind: .staffIntervals,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 55,
                        targetBpm: 70,
                        clef: .treble
                    ),
                    ExerciseSpec(
                        id: "m5-l3-ex2",
                        title: "Bass Staff Intervals",
                        hand: .left,
                        kind: .staffIntervals,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 55,
                        targetBpm: 70,
                        clef: .bass
                    )
                ],
                isAttackTimingNotice: true
            ),
            Lesson(
                id: "m5-l4",
                moduleId: "module-5",
                index: 4,
                title: "Rhythm Values, Rests & Key Signatures",
                summary: "Decode whole, half, quarter, and eighth notes, rests, time signatures, and sharp/flat key signatures.",
                theorySections: [
                    TheorySection(
                        id: "m5-l4-t1",
                        title: "1. Note Values & The Rhythm Tree",
                        body: "A note's vertical position tells you WHICH key to press; its shape tells you WHEN and HOW LONG to hold it. Each level splits cleanly in half: 1 Whole Note (4 beats, hollow oval with no stem) = 2 Half Notes (2 beats each, hollow oval + stem) = 4 Quarter Notes (1 beat each, filled oval + stem) = 8 Eighth Notes (1/2 beat each, filled + flag or beam).",
                        keyTakeaways: [
                            "Whole = 4 beats (hollow, no stem) | Half = 2 beats (hollow + stem).",
                            "Quarter = 1 beat (solid + stem) | Eighth = 1/2 beat (solid + stem + flag).",
                            "Time Signature top number = beats per bar; bottom number 4 = quarter note gets 1 beat."
                        ],
                        staffDiagrams: [
                            StaffDiagramItem(
                                id: "m5-l4-sd-whole",
                                label: "Whole (4 Beats)",
                                caption: "Hollow oval, no stem",
                                prompt: StaffPrompt(
                                    clef: .treble,
                                    treblePitches: [SpelledPitch(letter: .g, octave: 4)],
                                    rhythmValue: .whole
                                )
                            ),
                            StaffDiagramItem(
                                id: "m5-l4-sd-half",
                                label: "Half (2 Beats)",
                                caption: "Hollow oval + stem",
                                prompt: StaffPrompt(
                                    clef: .treble,
                                    treblePitches: [SpelledPitch(letter: .g, octave: 4)],
                                    rhythmValue: .half
                                )
                            ),
                            StaffDiagramItem(
                                id: "m5-l4-sd-quarter",
                                label: "Quarter (1 Beat)",
                                caption: "Solid oval + stem",
                                prompt: StaffPrompt(
                                    clef: .treble,
                                    treblePitches: [SpelledPitch(letter: .g, octave: 4)],
                                    rhythmValue: .quarter
                                )
                            ),
                            StaffDiagramItem(
                                id: "m5-l4-sd-eighth",
                                label: "Eighth (1/2 Beat)",
                                caption: "Solid + stem + flag",
                                prompt: StaffPrompt(
                                    clef: .treble,
                                    treblePitches: [SpelledPitch(letter: .g, octave: 4)],
                                    rhythmValue: .eighth
                                )
                            )
                        ]
                    ),
                    TheorySection(
                        id: "m5-l4-t2",
                        title: "2. Rests & Silent Beats",
                        body: "Music breathes through silence. Every note duration has a matching Rest symbol instructing you NOT to play for that duration: a Whole Rest hangs *down* from Line 4 (think 'heavy whole falls down'), a Half Rest sits *on top* of Line 3 (looks like a 'hat' = Half), a Quarter Rest is a lightning-bolt squiggle, and an Eighth Rest has a single flag dot.",
                        tip: "Scoring evaluates NoteOn attacks: playing a key during a rest counts as a mistake, while staying silent earns 100%.",
                        staffDiagrams: [
                            StaffDiagramItem(
                                id: "m5-l4-sd-wrest",
                                label: "Whole Rest (4 Beats)",
                                caption: "Hangs below Line 4",
                                prompt: StaffPrompt(clef: .treble, rhythmValue: .whole, isRest: true)
                            ),
                            StaffDiagramItem(
                                id: "m5-l4-sd-hrest",
                                label: "Half Rest (2 Beats)",
                                caption: "Sits on Line 3 ('Hat')",
                                prompt: StaffPrompt(clef: .treble, rhythmValue: .half, isRest: true)
                            ),
                            StaffDiagramItem(
                                id: "m5-l4-sd-qrest",
                                label: "Quarter Rest (1 Beat)",
                                caption: "1 beat of silence",
                                prompt: StaffPrompt(clef: .treble, rhythmValue: .quarter, isRest: true)
                            ),
                            StaffDiagramItem(
                                id: "m5-l4-sd-erest",
                                label: "Eighth Rest (1/2 Beat)",
                                caption: "1/2 beat of silence",
                                prompt: StaffPrompt(clef: .treble, rhythmValue: .eighth, isRest: true)
                            )
                        ]
                    ),
                    TheorySection(
                        id: "m5-l4-t3",
                        title: "3. Key Signatures & Accidentals (#, b, ♮)",
                        body: "Rather than writing a sharp (#) or flat (b) in front of every F# in G Major or every Bb in F Major, a Key Signature places those sharps or flats once right next to the clef. That rule applies to EVERY octave of that note for the entire piece unless cancelled temporarily inside a measure by a natural sign (♮). Temporary accidentals inside a measure last only until the next barline.",
                        keyTakeaways: [
                            "Key of G Major = 1 Sharp (F# on top Line 5) → every F is played as F#.",
                            "Key of F Major = 1 Flat (Bb on middle Line 3) → every B is played as Bb.",
                            "Sharp (#) raises 1 semitone right; Flat (b) lowers 1 semitone left; Natural (♮) cancels."
                        ],
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [66, 70],
                            labeledNotes: [66: "F# (G Maj)", 70: "Bb (F Maj)"],
                            previewNotes: [67, 69, 71, 66, 67]
                        ),
                        staffDiagrams: [
                            StaffDiagramItem(
                                id: "m5-l4-sd-keysig-g",
                                label: "G Major (1# = F#)",
                                caption: "All F notes become F#",
                                prompt: StaffPrompt(
                                    clef: .treble,
                                    keySignature: .gMajor,
                                    treblePitches: [SpelledPitch(letter: .f, accidental: .sharp, octave: 4)],
                                    rhythmValue: .half
                                )
                            ),
                            StaffDiagramItem(
                                id: "m5-l4-sd-keysig-f",
                                label: "F Major (1b = Bb)",
                                caption: "All B notes become Bb",
                                prompt: StaffPrompt(
                                    clef: .treble,
                                    keySignature: .fMajor,
                                    treblePitches: [SpelledPitch(letter: .b, accidental: .flat, octave: 4)],
                                    rhythmValue: .half
                                )
                            )
                        ]
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m5-l4-ex1",
                        title: "Rhythms, Rests & Key of G (F#)",
                        hand: .right,
                        kind: .staffRhythmAndKeySig,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 1.0,
                        recommendedStartBpm: 60,
                        targetBpm: 75,
                        keySignature: .gMajor,
                        clef: .treble
                    ),
                    ExerciseSpec(
                        id: "m5-l4-ex2",
                        title: "Rhythms, Rests & Key of F (Bb)",
                        hand: .right,
                        kind: .staffRhythmAndKeySig,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 1.0,
                        recommendedStartBpm: 60,
                        targetBpm: 75,
                        keySignature: .fMajor,
                        clef: .treble,
                        preferFlats: true
                    )
                ],
                isAttackTimingNotice: true
            ),
            Lesson(
                id: "m5-l5",
                moduleId: "module-5",
                index: 5,
                title: "Timed Sight-Reading Melodies & Grand Staff",
                summary: "Unite Treble and Bass clefs on the Grand Staff and sight-read continuous phrases in time.",
                theorySections: [
                    TheorySection(
                        id: "m5-l5-t1",
                        title: "1. Anatomy of the Grand Staff",
                        body: "Piano music joins a Treble Staff (typically Right Hand) above a Bass Staff (typically Left Hand) using a curly Brace and vertical barline on the left. Notes stacked vertically at the same horizontal position are played at the exact same beat—making both hands read like one vertical chord or counterpoint slice.",
                        keyTakeaways: [
                            "Curly Brace + Barline = play both staves simultaneously.",
                            "Middle C (C4) sits in the open middle lane between Treble and Bass.",
                            "Read every vertical stack from the bottom Bass note upward."
                        ],
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [48, 64],
                            labeledNotes: [48: "Bass C3", 64: "Treble E4"],
                            previewNotes: [48, 64],
                            previewStepDurationSeconds: 0.9,
                            playSimultaneously: true
                        ),
                        staffDiagrams: [
                            StaffDiagramItem(
                                id: "m5-l5-sd-grand",
                                label: "Grand Staff (C3 + E4)",
                                caption: "Vertical alignment = strike together",
                                prompt: StaffPrompt(
                                    clef: .grand,
                                    keySignature: .cMajor,
                                    treblePitches: [SpelledPitch(letter: .e, octave: 4)],
                                    bassPitches: [SpelledPitch(letter: .c, octave: 3)],
                                    rhythmValue: .half
                                )
                            ),
                            StaffDiagramItem(
                                id: "m5-l5-sd-grand-g",
                                label: "Grand Staff in G (G2 + B4)",
                                caption: "Key signature applies to both clefs",
                                prompt: StaffPrompt(
                                    clef: .grand,
                                    keySignature: .gMajor,
                                    treblePitches: [SpelledPitch(letter: .b, octave: 4)],
                                    bassPitches: [SpelledPitch(letter: .g, octave: 2)],
                                    rhythmValue: .half
                                )
                            )
                        ]
                    ),
                    TheorySection(
                        id: "m5-l5-t2",
                        title: "2. Three Habits of Strong Sight-Readers",
                        body: "1) Scan the Key Signature and Time Signature before Beat 1 so sharps/flats never surprise you. 2) Keep your eyes one beat ahead of your fingers—never stare down at your hands. 3) Never stop for a missed note during Exam runs; staying locked to the metronome grid keeps the music alive.",
                        keyTakeaways: [
                            "Check Key + Meter first → Feel the pulse → Keep eyes 1 beat ahead.",
                            "Trust tactile keyboard spacing (white/black key groups of 2 and 3) instead of looking down."
                        ]
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m5-l5-ex1",
                        title: "Treble Sight-Reading Melody (G Major)",
                        hand: .right,
                        kind: .sightReadingMelody,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 1.0,
                        recommendedStartBpm: 60,
                        targetBpm: 75,
                        keySignature: .gMajor,
                        clef: .treble
                    ),
                    ExerciseSpec(
                        id: "m5-l5-ex2",
                        title: "Intro Grand Staff Coordination",
                        hand: .both,
                        kind: .grandStaffSightReading,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 2.0,
                        recommendedStartBpm: 55,
                        targetBpm: 70,
                        keySignature: .cMajor,
                        clef: .grand
                    )
                ],
                isAttackTimingNotice: true
            )
        ]
    )
}
