import Foundation

extension CurriculumCatalog {
    // MARK: - Module 6: Melody Over Chord Progressions (6 Lessons, Entry Track)

    static let module6MelodyOverChords = Module(
        id: "module-6",
        index: 6,
        title: "Melody Over Chord Progressions",
        subtitle: "Play left-hand chord anchors and arpeggios while your right hand sings a melody",
        isEntryTrack: true,
        prerequisiteModuleId: nil,
        lessons: [
            Lesson(
                id: "m6-l1",
                moduleId: "module-6",
                index: 1,
                title: "Bass Anchors + RH Melody (I–V–vi–IV)",
                summary: "Hold open fifths in your left hand on Beat 1 while your right hand plays a 4-beat melody over C–G–Am–F.",
                theorySections: [
                    TheorySection(
                        id: "m6-l1-t1",
                        title: "Open Fifths Leave Room for Melody",
                        body: "When playing songs with two hands, playing a full low triad in the left hand can sound muddy. Playing a clean Root+5th shell (e.g., C3+G3) anchors the harmony while your right hand plays the tune above C4.",
                        tip: "Strike the LH root+5th together with the first melody note on Beat 1, then hold LH smoothly as RH steps through beats 2, 3, and 4.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [48, 55, 64, 67, 69],
                            labeledNotes: [48: "LH 5", 55: "LH 1", 64: "RH 1", 67: "RH 3", 69: "RH 4"],
                            previewNotes: [48, 55, 64, 67, 69]
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m6-l1-ex1",
                        title: "C–G–Am–F Melody (C Major)",
                        hand: .both,
                        kind: .melodyOverChords,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 1.0,
                        recommendedStartBpm: 58,
                        targetBpm: 72,
                        timeSignature: .fourFour,
                        scaleRoot: .c,
                        songMeasures: [
                            SongMeasure(
                                chordLabel: "C",
                                chordSymbol: ChordSymbol(root: .c, quality: .major),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [48, 55], rhNotes: [64]),
                                    SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [67]),
                                    SongHit(beatInBar: 2, durationBeats: 1, rhNotes: [69]),
                                    SongHit(beatInBar: 3, durationBeats: 1, rhNotes: [67])
                                ]
                            ),
                            SongMeasure(
                                chordLabel: "G",
                                chordSymbol: ChordSymbol(root: .g, quality: .major),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [43, 50], rhNotes: [62]),
                                    SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [67]),
                                    SongHit(beatInBar: 2, durationBeats: 1, rhNotes: [71]),
                                    SongHit(beatInBar: 3, durationBeats: 1, rhNotes: [67])
                                ]
                            ),
                            SongMeasure(
                                chordLabel: "Am",
                                chordSymbol: ChordSymbol(root: .a, quality: .minor),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [45, 52], rhNotes: [64]),
                                    SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [69]),
                                    SongHit(beatInBar: 2, durationBeats: 1, rhNotes: [72]),
                                    SongHit(beatInBar: 3, durationBeats: 1, rhNotes: [69])
                                ]
                            ),
                            SongMeasure(
                                chordLabel: "F",
                                chordSymbol: ChordSymbol(root: .f, quality: .major),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 2, lhNotes: [41, 48], rhNotes: [65]),
                                    SongHit(beatInBar: 2, durationBeats: 2, rhNotes: [64])
                                ]
                            )
                        ],
                        instructions: "Hold LH Root+5th from Beat 1 while RH walks through the melody."
                    ),
                    ExerciseSpec(
                        id: "m6-l1-ex2",
                        title: "G–D–Em–C Melody (G Major)",
                        hand: .both,
                        kind: .melodyOverChords,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 1.0,
                        recommendedStartBpm: 58,
                        targetBpm: 72,
                        timeSignature: .fourFour,
                        scaleRoot: .g,
                        songMeasures: [
                            SongMeasure(
                                chordLabel: "G",
                                chordSymbol: ChordSymbol(root: .g, quality: .major),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [43, 50], rhNotes: [71]),
                                    SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [74]),
                                    SongHit(beatInBar: 2, durationBeats: 1, rhNotes: [76]),
                                    SongHit(beatInBar: 3, durationBeats: 1, rhNotes: [74])
                                ]
                            ),
                            SongMeasure(
                                chordLabel: "D",
                                chordSymbol: ChordSymbol(root: .d, quality: .major),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [38, 45], rhNotes: [69]),
                                    SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [74]),
                                    SongHit(beatInBar: 2, durationBeats: 1, rhNotes: [78]),
                                    SongHit(beatInBar: 3, durationBeats: 1, rhNotes: [74])
                                ]
                            ),
                            SongMeasure(
                                chordLabel: "Em",
                                chordSymbol: ChordSymbol(root: .e, quality: .minor),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [40, 47], rhNotes: [71]),
                                    SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [72]),
                                    SongHit(beatInBar: 2, durationBeats: 1, rhNotes: [74]),
                                    SongHit(beatInBar: 3, durationBeats: 1, rhNotes: [71])
                                ]
                            ),
                            SongMeasure(
                                chordLabel: "C",
                                chordSymbol: ChordSymbol(root: .c, quality: .major),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 2, lhNotes: [48, 55], rhNotes: [72]),
                                    SongHit(beatInBar: 2, durationBeats: 2, rhNotes: [71])
                                ]
                            )
                        ]
                    )
                ]
            ),
            Lesson(
                id: "m6-l2",
                moduleId: "module-6",
                index: 2,
                title: "Chord-Tone Targeting Over Changes",
                summary: "Aim right-hand melody notes onto the 3rd and 5th of each chord as your left hand shifts harmony.",
                theorySections: [
                    TheorySection(
                        id: "m6-l2-t1",
                        title: "Why Chord Tones Always Sound Musical",
                        body: "Landing your melody on the 3rd of the new chord on Beat 1 instantly reveals the chord change to the listener's ear—even before the left hand completes a rhythm.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [48, 52, 55, 64, 67, 72],
                            labeledNotes: [48: "LH C", 52: "LH E", 55: "LH G", 64: "3rd", 67: "5th", 72: "Oct"],
                            previewNotes: [48, 52, 55, 64, 67]
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m6-l2-ex1",
                        title: "Target 3rds & 5ths (C–F–G–C)",
                        hand: .both,
                        kind: .melodyOverChords,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 1.0,
                        recommendedStartBpm: 58,
                        targetBpm: 74,
                        songMeasures: [
                            SongMeasure(
                                chordLabel: "C",
                                chordSymbol: ChordSymbol(root: .c, quality: .major),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [48, 52, 55], rhNotes: [64]),
                                    SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [67]),
                                    SongHit(beatInBar: 2, durationBeats: 2, rhNotes: [72])
                                ]
                            ),
                            SongMeasure(
                                chordLabel: "F",
                                chordSymbol: ChordSymbol(root: .f, quality: .major),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [48, 53, 57], rhNotes: [69]),
                                    SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [65]),
                                    SongHit(beatInBar: 2, durationBeats: 2, rhNotes: [69])
                                ]
                            ),
                            SongMeasure(
                                chordLabel: "G",
                                chordSymbol: ChordSymbol(root: .g, quality: .major),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [47, 50, 55], rhNotes: [71]),
                                    SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [67]),
                                    SongHit(beatInBar: 2, durationBeats: 2, rhNotes: [62])
                                ]
                            ),
                            SongMeasure(
                                chordLabel: "C",
                                chordSymbol: ChordSymbol(root: .c, quality: .major),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 4, lhNotes: [48, 52, 55], rhNotes: [64])
                                ]
                            )
                        ]
                    )
                ]
            ),
            Lesson(
                id: "m6-l3",
                moduleId: "module-6",
                index: 3,
                title: "Passing Tones & 50s Groove (I–vi–IV–V)",
                summary: "Connect chord tones using smooth stepwise passing notes while your left hand pulses on beats 1 & 3.",
                theorySections: [
                    TheorySection(
                        id: "m6-l3-t1",
                        title: "Stepping Between Chord Tones",
                        body: "A passing tone bridges two chord tones by step (like E -> F -> G or A -> B -> C). Pulsing the LH root+5th on Beat 1 and Beat 3 keeps the groove moving underneath.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [48, 55, 64, 65, 67, 69, 71, 72],
                            labeledNotes: [48: "LH", 64: "3", 65: "pass", 67: "5", 72: "8"],
                            previewNotes: [48, 55, 64, 65, 67, 72]
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m6-l3-ex1",
                        title: "C–Am–F–G Stepwise Melody + LH Pulse",
                        hand: .both,
                        kind: .melodyOverChords,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 1.0,
                        recommendedStartBpm: 60,
                        targetBpm: 76,
                        songMeasures: [
                            SongMeasure(
                                chordLabel: "C",
                                chordSymbol: ChordSymbol(root: .c, quality: .major),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [48, 55], rhNotes: [64]),
                                    SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [65]),
                                    SongHit(beatInBar: 2, durationBeats: 1, lhNotes: [48, 55], rhNotes: [67]),
                                    SongHit(beatInBar: 3, durationBeats: 1, rhNotes: [69])
                                ]
                            ),
                            SongMeasure(
                                chordLabel: "Am",
                                chordSymbol: ChordSymbol(root: .a, quality: .minor),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [45, 52], rhNotes: [72]),
                                    SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [71]),
                                    SongHit(beatInBar: 2, durationBeats: 1, lhNotes: [45, 52], rhNotes: [69]),
                                    SongHit(beatInBar: 3, durationBeats: 1, rhNotes: [64])
                                ]
                            ),
                            SongMeasure(
                                chordLabel: "F",
                                chordSymbol: ChordSymbol(root: .f, quality: .major),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [41, 48], rhNotes: [65]),
                                    SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [67]),
                                    SongHit(beatInBar: 2, durationBeats: 1, lhNotes: [41, 48], rhNotes: [69]),
                                    SongHit(beatInBar: 3, durationBeats: 1, rhNotes: [67])
                                ]
                            ),
                            SongMeasure(
                                chordLabel: "G",
                                chordSymbol: ChordSymbol(root: .g, quality: .major),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [43, 50], rhNotes: [67]),
                                    SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [65]),
                                    SongHit(beatInBar: 2, durationBeats: 2, lhNotes: [43, 50], rhNotes: [62])
                                ]
                            )
                        ]
                    )
                ]
            ),
            Lesson(
                id: "m6-l4",
                moduleId: "module-6",
                index: 4,
                title: "Minor Ballad Melody (Am–F–C–G)",
                summary: "Shape expressive minor-key phrases over i–VI–III–VII chords with left-hand triads and fifths.",
                theorySections: [
                    TheorySection(
                        id: "m6-l4-t1",
                        title: "Playing Minor-Key Songs",
                        body: "The minor progression Am–F–C–G powers countless emotional ballads. Notice how keeping E4 or C5 singing in the top melody creates a bittersweet thread across all four chords.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [45, 52, 64, 69, 72],
                            labeledNotes: [45: "LH A", 52: "LH E", 64: "E4", 69: "A4", 72: "C5"],
                            previewNotes: [45, 52, 72, 71, 69, 64]
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m6-l4-ex1",
                        title: "Am–F–C–G Ballad Melody",
                        hand: .both,
                        kind: .melodyOverChords,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 1.0,
                        recommendedStartBpm: 58,
                        targetBpm: 74,
                        songMeasures: [
                            SongMeasure(
                                chordLabel: "Am",
                                chordSymbol: ChordSymbol(root: .a, quality: .minor),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [45, 52], rhNotes: [72]),
                                    SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [71]),
                                    SongHit(beatInBar: 2, durationBeats: 1, lhNotes: [45, 52], rhNotes: [69]),
                                    SongHit(beatInBar: 3, durationBeats: 1, rhNotes: [64])
                                ]
                            ),
                            SongMeasure(
                                chordLabel: "F",
                                chordSymbol: ChordSymbol(root: .f, quality: .major),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [41, 48], rhNotes: [69]),
                                    SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [67]),
                                    SongHit(beatInBar: 2, durationBeats: 2, lhNotes: [41, 48], rhNotes: [65])
                                ]
                            ),
                            SongMeasure(
                                chordLabel: "C",
                                chordSymbol: ChordSymbol(root: .c, quality: .major),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [48, 55], rhNotes: [64]),
                                    SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [67]),
                                    SongHit(beatInBar: 2, durationBeats: 1, lhNotes: [48, 55], rhNotes: [72]),
                                    SongHit(beatInBar: 3, durationBeats: 1, rhNotes: [71])
                                ]
                            ),
                            SongMeasure(
                                chordLabel: "G",
                                chordSymbol: ChordSymbol(root: .g, quality: .major),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 2, lhNotes: [43, 50], rhNotes: [67]),
                                    SongHit(beatInBar: 2, durationBeats: 2, lhNotes: [43, 50], rhNotes: [62])
                                ]
                            )
                        ]
                    )
                ]
            ),
            Lesson(
                id: "m6-l5",
                moduleId: "module-6",
                index: 5,
                title: "Broken LH Arpeggio + RH Melody",
                summary: "Coordinate a rolling 1–5–8 left-hand arpeggio underneath a flowing right-hand melody.",
                theorySections: [
                    TheorySection(
                        id: "m6-l5-t1",
                        title: "Left-Hand Motion Under Sustained Melody",
                        body: "On Beat 1 both hands strike together. On Beats 2 and 3, your left hand rolls up to the 5th and octave while your right hand holds or answers with a Beat 4 pickup note.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [48, 55, 60, 64, 67, 72],
                            labeledNotes: [48: "1", 55: "5", 60: "8", 64: "RH", 72: "RH"],
                            previewNotes: [48, 55, 60, 64]
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m6-l5-ex1",
                        title: "Rolling 1–5–8 LH + RH Melody (C–G–Am–F)",
                        hand: .both,
                        kind: .melodyOverChords,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 1.0,
                        recommendedStartBpm: 56,
                        targetBpm: 72,
                        songMeasures: [
                            SongMeasure(
                                chordLabel: "C",
                                chordSymbol: ChordSymbol(root: .c, quality: .major),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [48], rhNotes: [64]),
                                    SongHit(beatInBar: 1, durationBeats: 1, lhNotes: [55]),
                                    SongHit(beatInBar: 2, durationBeats: 1, lhNotes: [60], rhNotes: [67]),
                                    SongHit(beatInBar: 3, durationBeats: 1, lhNotes: [55], rhNotes: [69])
                                ]
                            ),
                            SongMeasure(
                                chordLabel: "G",
                                chordSymbol: ChordSymbol(root: .g, quality: .major),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [43], rhNotes: [71]),
                                    SongHit(beatInBar: 1, durationBeats: 1, lhNotes: [50]),
                                    SongHit(beatInBar: 2, durationBeats: 1, lhNotes: [55], rhNotes: [67]),
                                    SongHit(beatInBar: 3, durationBeats: 1, lhNotes: [50], rhNotes: [62])
                                ]
                            ),
                            SongMeasure(
                                chordLabel: "Am",
                                chordSymbol: ChordSymbol(root: .a, quality: .minor),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [45], rhNotes: [64]),
                                    SongHit(beatInBar: 1, durationBeats: 1, lhNotes: [52]),
                                    SongHit(beatInBar: 2, durationBeats: 1, lhNotes: [57], rhNotes: [72]),
                                    SongHit(beatInBar: 3, durationBeats: 1, lhNotes: [52], rhNotes: [71])
                                ]
                            ),
                            SongMeasure(
                                chordLabel: "F",
                                chordSymbol: ChordSymbol(root: .f, quality: .major),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [41], rhNotes: [69]),
                                    SongHit(beatInBar: 1, durationBeats: 1, lhNotes: [48]),
                                    SongHit(beatInBar: 2, durationBeats: 2, lhNotes: [53], rhNotes: [65])
                                ]
                            )
                        ]
                    )
                ]
            ),
            Lesson(
                id: "m6-l6",
                moduleId: "module-6",
                index: 6,
                title: "Melodic Motifs Over ii7–V7–Imaj7–vi7",
                summary: "Play warm neo-soul / jazz melodic hooks over left-hand 7th-chord shells.",
                theorySections: [
                    TheorySection(
                        id: "m6-l6-t1",
                        title: "Color Tones on 7th Chords",
                        body: "Playing the 9th (E on Dm7) or 7th (B on Cmaj7) in your right-hand melody over clean left-hand 1–7 shells gives an effortless, rich modern sound.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [50, 60, 64, 65, 69],
                            labeledNotes: [50: "D3", 60: "C4 (7)", 64: "E4 (9)", 65: "F4 (3)", 69: "A4 (5)"],
                            previewNotes: [50, 60, 64, 65, 69]
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m6-l6-ex1",
                        title: "Dm7–G7–Cmaj7–Am7 Motif (C Major)",
                        hand: .both,
                        kind: .melodyOverChords,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 1.0,
                        recommendedStartBpm: 58,
                        targetBpm: 72,
                        songMeasures: [
                            SongMeasure(
                                chordLabel: "Dm7",
                                chordSymbol: ChordSymbol(root: .d, quality: .minor7),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [50, 60], rhNotes: [65]),
                                    SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [69]),
                                    SongHit(beatInBar: 2, durationBeats: 1, rhNotes: [72]),
                                    SongHit(beatInBar: 3, durationBeats: 1, rhNotes: [69])
                                ]
                            ),
                            SongMeasure(
                                chordLabel: "G7",
                                chordSymbol: ChordSymbol(root: .g, quality: .dominant7),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [43, 53], rhNotes: [71]),
                                    SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [67]),
                                    SongHit(beatInBar: 2, durationBeats: 1, rhNotes: [65]),
                                    SongHit(beatInBar: 3, durationBeats: 1, rhNotes: [62])
                                ]
                            ),
                            SongMeasure(
                                chordLabel: "Cmaj7",
                                chordSymbol: ChordSymbol(root: .c, quality: .major7),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [48, 59], rhNotes: [64]),
                                    SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [67]),
                                    SongHit(beatInBar: 2, durationBeats: 2, rhNotes: [71])
                                ]
                            ),
                            SongMeasure(
                                chordLabel: "Am7",
                                chordSymbol: ChordSymbol(root: .a, quality: .minor7),
                                hits: [
                                    SongHit(beatInBar: 0, durationBeats: 2, lhNotes: [45, 55], rhNotes: [69]),
                                    SongHit(beatInBar: 2, durationBeats: 2, rhNotes: [64])
                                ]
                            )
                        ]
                    )
                ]
            )
        ]
    )

    // MARK: - Module 7: Playable Song Studies & Arrangements (4 Lessons)

    static let module7SongStudies = Module(
        id: "module-7",
        index: 7,
        title: "Playable Song Studies",
        subtitle: "Complete 8-bar Verse and Chorus arrangements putting chords, groove, and melody together",
        isEntryTrack: false,
        prerequisiteModuleId: "module-6",
        lessons: [
            Lesson(
                id: "m7-l1",
                moduleId: "module-7",
                index: 1,
                title: "Song Study 1: Pop Anthem (C Major)",
                summary: "Perform a full 8-bar Verse + Chorus arrangement over I–V–vi–IV.",
                theorySections: [
                    TheorySection(
                        id: "m7-l1-t1",
                        title: "Building Energy from Verse to Chorus",
                        body: "A great piano arrangement contrasts a sparse, lyrical Verse (sustained LH root+5th + simple RH hook) with an energized Chorus (pulsing LH beats 1 & 3 + higher-octave RH melody).",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [48, 55, 64, 67, 72],
                            labeledNotes: [48: "LH C3", 55: "LH G3", 64: "E4", 67: "G4", 72: "C5"],
                            previewNotes: [48, 55, 64, 67, 72]
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m7-l1-ex1",
                        title: "Verse: Gentle Hook (8 Bars)",
                        hand: .both,
                        kind: .songArrangement,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 1.0,
                        recommendedStartBpm: 62,
                        targetBpm: 76,
                        songMeasures: [
                            SongMeasure(chordLabel: "C", chordSymbol: ChordSymbol(root: .c, quality: .major), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [48, 55], rhNotes: [64]),
                                SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [64]),
                                SongHit(beatInBar: 2, durationBeats: 1, rhNotes: [67]),
                                SongHit(beatInBar: 3, durationBeats: 1, rhNotes: [64])
                            ]),
                            SongMeasure(chordLabel: "G", chordSymbol: ChordSymbol(root: .g, quality: .major), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [43, 50], rhNotes: [62]),
                                SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [67]),
                                SongHit(beatInBar: 2, durationBeats: 2, rhNotes: [62])
                            ]),
                            SongMeasure(chordLabel: "Am", chordSymbol: ChordSymbol(root: .a, quality: .minor), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [45, 52], rhNotes: [64]),
                                SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [69]),
                                SongHit(beatInBar: 2, durationBeats: 1, rhNotes: [72]),
                                SongHit(beatInBar: 3, durationBeats: 1, rhNotes: [69])
                            ]),
                            SongMeasure(chordLabel: "F", chordSymbol: ChordSymbol(root: .f, quality: .major), hits: [
                                SongHit(beatInBar: 0, durationBeats: 2, lhNotes: [41, 48], rhNotes: [65]),
                                SongHit(beatInBar: 2, durationBeats: 2, rhNotes: [64])
                            ]),
                            SongMeasure(chordLabel: "C", chordSymbol: ChordSymbol(root: .c, quality: .major), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [48, 55], rhNotes: [67]),
                                SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [64]),
                                SongHit(beatInBar: 2, durationBeats: 2, rhNotes: [72])
                            ]),
                            SongMeasure(chordLabel: "G", chordSymbol: ChordSymbol(root: .g, quality: .major), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [43, 50], rhNotes: [71]),
                                SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [67]),
                                SongHit(beatInBar: 2, durationBeats: 2, rhNotes: [62])
                            ]),
                            SongMeasure(chordLabel: "F", chordSymbol: ChordSymbol(root: .f, quality: .major), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [41, 48], rhNotes: [65]),
                                SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [69]),
                                SongHit(beatInBar: 2, durationBeats: 2, rhNotes: [67])
                            ]),
                            SongMeasure(chordLabel: "C", chordSymbol: ChordSymbol(root: .c, quality: .major), hits: [
                                SongHit(beatInBar: 0, durationBeats: 4, lhNotes: [48, 52, 55], rhNotes: [60])
                            ])
                        ]
                    ),
                    ExerciseSpec(
                        id: "m7-l1-ex2",
                        title: "Chorus: Pulsing LH + High Melody (8 Bars)",
                        hand: .both,
                        kind: .songArrangement,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 1.0,
                        recommendedStartBpm: 66,
                        targetBpm: 82,
                        songMeasures: [
                            SongMeasure(chordLabel: "C", chordSymbol: ChordSymbol(root: .c, quality: .major), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [48, 55], rhNotes: [72]),
                                SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [76]),
                                SongHit(beatInBar: 2, durationBeats: 1, lhNotes: [48, 55], rhNotes: [79]),
                                SongHit(beatInBar: 3, durationBeats: 1, rhNotes: [76])
                            ]),
                            SongMeasure(chordLabel: "G", chordSymbol: ChordSymbol(root: .g, quality: .major), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [43, 50], rhNotes: [74]),
                                SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [71]),
                                SongHit(beatInBar: 2, durationBeats: 2, lhNotes: [43, 50], rhNotes: [74])
                            ]),
                            SongMeasure(chordLabel: "Am", chordSymbol: ChordSymbol(root: .a, quality: .minor), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [45, 52], rhNotes: [72]),
                                SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [76]),
                                SongHit(beatInBar: 2, durationBeats: 1, lhNotes: [45, 52], rhNotes: [81]),
                                SongHit(beatInBar: 3, durationBeats: 1, rhNotes: [79])
                            ]),
                            SongMeasure(chordLabel: "F", chordSymbol: ChordSymbol(root: .f, quality: .major), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [41, 48], rhNotes: [77]),
                                SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [76]),
                                SongHit(beatInBar: 2, durationBeats: 2, lhNotes: [41, 48], rhNotes: [72])
                            ]),
                            SongMeasure(chordLabel: "C", chordSymbol: ChordSymbol(root: .c, quality: .major), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [48, 55], rhNotes: [76]),
                                SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [79]),
                                SongHit(beatInBar: 2, durationBeats: 2, lhNotes: [48, 55], rhNotes: [76])
                            ]),
                            SongMeasure(chordLabel: "G", chordSymbol: ChordSymbol(root: .g, quality: .major), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [43, 50], rhNotes: [74]),
                                SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [71]),
                                SongHit(beatInBar: 2, durationBeats: 2, lhNotes: [43, 50], rhNotes: [67])
                            ]),
                            SongMeasure(chordLabel: "F", chordSymbol: ChordSymbol(root: .f, quality: .major), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [41, 48], rhNotes: [69]),
                                SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [72]),
                                SongHit(beatInBar: 2, durationBeats: 2, lhNotes: [41, 48], rhNotes: [74])
                            ]),
                            SongMeasure(chordLabel: "C", chordSymbol: ChordSymbol(root: .c, quality: .major), hits: [
                                SongHit(beatInBar: 0, durationBeats: 4, lhNotes: [48, 55], rhNotes: [72])
                            ])
                        ]
                    )
                ]
            ),
            Lesson(
                id: "m7-l2",
                moduleId: "module-7",
                index: 2,
                title: "Song Study 2: Cinematic Minor Ballad (Am)",
                summary: "Flowing left-hand broken arpeggios under an 8-bar cinematic melody in A Minor.",
                theorySections: [
                    TheorySection(
                        id: "m7-l2-t1",
                        title: "Lyrical Space & Sustained Resonance",
                        body: "Leave breathing room in your right hand while your left hand carries steady 1–5–8 motion. Notice how holding Beat 2 let-ring creates a warm film-score texture.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [45, 52, 57, 64, 69, 72],
                            labeledNotes: [45: "A2", 52: "E3", 57: "A3", 64: "E4", 72: "C5"],
                            previewNotes: [45, 52, 57, 72, 71, 69]
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m7-l2-ex1",
                        title: "Am–F–C–G Cinematic Study (8 Bars)",
                        hand: .both,
                        kind: .songArrangement,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 1.0,
                        recommendedStartBpm: 58,
                        targetBpm: 74,
                        songMeasures: [
                            SongMeasure(chordLabel: "Am", chordSymbol: ChordSymbol(root: .a, quality: .minor), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [45], rhNotes: [72]),
                                SongHit(beatInBar: 1, durationBeats: 1, lhNotes: [52]),
                                SongHit(beatInBar: 2, durationBeats: 1, lhNotes: [57], rhNotes: [71]),
                                SongHit(beatInBar: 3, durationBeats: 1, lhNotes: [52], rhNotes: [69])
                            ]),
                            SongMeasure(chordLabel: "F", chordSymbol: ChordSymbol(root: .f, quality: .major), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [41], rhNotes: [69]),
                                SongHit(beatInBar: 1, durationBeats: 1, lhNotes: [48]),
                                SongHit(beatInBar: 2, durationBeats: 1, lhNotes: [53], rhNotes: [67]),
                                SongHit(beatInBar: 3, durationBeats: 1, lhNotes: [48], rhNotes: [65])
                            ]),
                            SongMeasure(chordLabel: "C", chordSymbol: ChordSymbol(root: .c, quality: .major), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [48], rhNotes: [64]),
                                SongHit(beatInBar: 1, durationBeats: 1, lhNotes: [55]),
                                SongHit(beatInBar: 2, durationBeats: 1, lhNotes: [60], rhNotes: [67]),
                                SongHit(beatInBar: 3, durationBeats: 1, lhNotes: [55], rhNotes: [72])
                            ]),
                            SongMeasure(chordLabel: "G", chordSymbol: ChordSymbol(root: .g, quality: .major), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [43], rhNotes: [71]),
                                SongHit(beatInBar: 1, durationBeats: 1, lhNotes: [50]),
                                SongHit(beatInBar: 2, durationBeats: 2, lhNotes: [55], rhNotes: [67])
                            ]),
                            SongMeasure(chordLabel: "Am", chordSymbol: ChordSymbol(root: .a, quality: .minor), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [45, 52], rhNotes: [76]),
                                SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [74]),
                                SongHit(beatInBar: 2, durationBeats: 1, lhNotes: [45, 52], rhNotes: [72]),
                                SongHit(beatInBar: 3, durationBeats: 1, rhNotes: [71])
                            ]),
                            SongMeasure(chordLabel: "F", chordSymbol: ChordSymbol(root: .f, quality: .major), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [41, 48], rhNotes: [69]),
                                SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [72]),
                                SongHit(beatInBar: 2, durationBeats: 2, lhNotes: [41, 48], rhNotes: [76])
                            ]),
                            SongMeasure(chordLabel: "G", chordSymbol: ChordSymbol(root: .g, quality: .major), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [43, 50], rhNotes: [74]),
                                SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [71]),
                                SongHit(beatInBar: 2, durationBeats: 2, lhNotes: [43, 50], rhNotes: [67])
                            ]),
                            SongMeasure(chordLabel: "Am", chordSymbol: ChordSymbol(root: .a, quality: .minor), hits: [
                                SongHit(beatInBar: 0, durationBeats: 4, lhNotes: [45, 52], rhNotes: [69])
                            ])
                        ]
                    )
                ]
            ),
            Lesson(
                id: "m7-l3",
                moduleId: "module-7",
                index: 3,
                title: "Song Study 3: Warm 6/8 Soul Ballad (G Major)",
                summary: "Play a swaying 6/8 ballad featuring a borrowed minor iv (Cm) color chord.",
                theorySections: [
                    TheorySection(
                        id: "m7-l3-t1",
                        title: "6/8 Sway & The Minor iv Turn",
                        body: "Count 1-2-3  4-5-6 with natural accents on Beat 1 and Beat 4. Moving from C Major (IV) to C Minor (iv) before resolving to G Major gives an unmistakable soulful lift.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [48, 55, 63, 67, 72],
                            labeledNotes: [48: "C3", 55: "G3", 63: "Eb4 (b3)", 67: "G4", 72: "C5"],
                            previewNotes: [48, 55, 63, 67, 62]
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m7-l3-ex1",
                        title: "6/8 Soul Ballad (G–Bm–C–Cm–G)",
                        hand: .both,
                        kind: .songArrangement,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 1.0,
                        recommendedStartBpm: 96,
                        targetBpm: 120,
                        timeSignature: .sixEight,
                        scaleRoot: .g,
                        songMeasures: [
                            SongMeasure(chordLabel: "G", chordSymbol: ChordSymbol(root: .g, quality: .major), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [43], rhNotes: [71]),
                                SongHit(beatInBar: 1, durationBeats: 1, lhNotes: [50]),
                                SongHit(beatInBar: 2, durationBeats: 1, lhNotes: [55]),
                                SongHit(beatInBar: 3, durationBeats: 1, lhNotes: [43], rhNotes: [74]),
                                SongHit(beatInBar: 4, durationBeats: 1, lhNotes: [50]),
                                SongHit(beatInBar: 5, durationBeats: 1, lhNotes: [55], rhNotes: [71])
                            ]),
                            SongMeasure(chordLabel: "Bm", chordSymbol: ChordSymbol(root: .b, quality: .minor), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [47], rhNotes: [74]),
                                SongHit(beatInBar: 1, durationBeats: 1, lhNotes: [54]),
                                SongHit(beatInBar: 2, durationBeats: 1, lhNotes: [59]),
                                SongHit(beatInBar: 3, durationBeats: 1, lhNotes: [47], rhNotes: [78]),
                                SongHit(beatInBar: 4, durationBeats: 1, lhNotes: [54]),
                                SongHit(beatInBar: 5, durationBeats: 1, lhNotes: [59], rhNotes: [74])
                            ]),
                            SongMeasure(chordLabel: "C", chordSymbol: ChordSymbol(root: .c, quality: .major), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [48], rhNotes: [76]),
                                SongHit(beatInBar: 1, durationBeats: 1, lhNotes: [55]),
                                SongHit(beatInBar: 2, durationBeats: 1, lhNotes: [60]),
                                SongHit(beatInBar: 3, durationBeats: 1, lhNotes: [48], rhNotes: [72]),
                                SongHit(beatInBar: 4, durationBeats: 1, lhNotes: [55]),
                                SongHit(beatInBar: 5, durationBeats: 1, lhNotes: [60], rhNotes: [67])
                            ]),
                            SongMeasure(chordLabel: "Cm", chordSymbol: ChordSymbol(root: .c, quality: .minor), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [48], rhNotes: [75]),
                                SongHit(beatInBar: 1, durationBeats: 1, lhNotes: [55]),
                                SongHit(beatInBar: 2, durationBeats: 1, lhNotes: [60]),
                                SongHit(beatInBar: 3, durationBeats: 3, lhNotes: [43, 50], rhNotes: [74])
                            ])
                        ]
                    )
                ]
            ),
            Lesson(
                id: "m7-l4",
                moduleId: "module-7",
                index: 4,
                title: "Song Study 4: Sunset Groove (F Major 7ths)",
                summary: "Combine smooth left-hand 3–7 shells with a melodic hook over Gm7–C7–Fmaj7–Dm7.",
                theorySections: [
                    TheorySection(
                        id: "m7-l4-t1",
                        title: "Grooving With 7th-Chord Shells",
                        body: "Using compact 1–7 or 1–3–7 shells in your left hand keeps your accompaniment light and jazzy while giving your right hand freedom to phrase across the upper octaves.",
                        diagram: KeyboardDiagram(
                            highlightedMidiNotes: [43, 53, 62, 65, 69, 70],
                            labeledNotes: [43: "G2", 53: "F3 (7)", 65: "F4", 69: "A4", 70: "Bb4"],
                            previewNotes: [43, 53, 65, 69, 70]
                        )
                    )
                ],
                exercises: [
                    ExerciseSpec(
                        id: "m7-l4-ex1",
                        title: "Gm7–C7–Fmaj7–Dm7 Groove (F Major)",
                        hand: .both,
                        kind: .songArrangement,
                        matchingMode: .exactMidi,
                        repetitions: 1,
                        beatsPerStep: 1.0,
                        recommendedStartBpm: 60,
                        targetBpm: 76,
                        scaleRoot: .f,
                        preferFlats: true,
                        songMeasures: [
                            SongMeasure(chordLabel: "Gm7", chordSymbol: ChordSymbol(root: .g, quality: .minor7), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1.5, lhNotes: [43, 53], rhNotes: [70]),
                                SongHit(beatInBar: 1.5, durationBeats: 1.5, rhNotes: [69]),
                                SongHit(beatInBar: 3, durationBeats: 1, lhNotes: [43, 53], rhNotes: [67])
                            ]),
                            SongMeasure(chordLabel: "C7", chordSymbol: ChordSymbol(root: .c, quality: .dominant7), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1.5, lhNotes: [48, 58], rhNotes: [64]),
                                SongHit(beatInBar: 1.5, durationBeats: 1.5, rhNotes: [67]),
                                SongHit(beatInBar: 3, durationBeats: 1, lhNotes: [48, 58], rhNotes: [70])
                            ]),
                            SongMeasure(chordLabel: "Fmaj7", chordSymbol: ChordSymbol(root: .f, quality: .major7), hits: [
                                SongHit(beatInBar: 0, durationBeats: 1, lhNotes: [41, 52], rhNotes: [69]),
                                SongHit(beatInBar: 1, durationBeats: 1, rhNotes: [72]),
                                SongHit(beatInBar: 2, durationBeats: 2, lhNotes: [41, 52], rhNotes: [76])
                            ]),
                            SongMeasure(chordLabel: "Dm7", chordSymbol: ChordSymbol(root: .d, quality: .minor7), hits: [
                                SongHit(beatInBar: 0, durationBeats: 2, lhNotes: [50, 60], rhNotes: [74]),
                                SongHit(beatInBar: 2, durationBeats: 2, lhNotes: [50, 60], rhNotes: [69])
                            ])
                        ]
                    )
                ]
            )
        ]
    )
}
