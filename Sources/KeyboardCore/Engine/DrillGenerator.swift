import Foundation

/// Deterministic generator converting `ExerciseSpec` definitions into playable `DrillSequence`s
/// strictly bounded within `36...84` (`C2...C6`).
public enum DrillGenerator: Sendable {
    public static let allowedMidiRange: ClosedRange<Int> = KeyboardRange.keys49.midiRange // 36...84

    /// Shifts any MIDI note by octaves into `range` (`36...84` by default).
    public static func clampToRange(_ midi: Int, range: ClosedRange<Int> = allowedMidiRange) -> Int {
        var note = midi
        while note < range.lowerBound { note += 12 }
        while note > range.upperBound { note -= 12 }
        return note
    }

    /// Generates a complete `DrillSequence` for a given `ExerciseSpec`.
    public static func generate(
        lessonId: String,
        exercise spec: ExerciseSpec
    ) -> DrillSequence {
        var steps: [DrillStep] = []

        switch spec.kind {
        case .scaleAscendingDescending:
            steps = generateScaleAscDesc(spec: spec)

        case .scaleContraryMotion:
            steps = generateScaleContraryMotion(spec: spec)

        case .scaleHandsTogether:
            steps = generateScaleHandsTogether(spec: spec)

        case .tieredShapeTriads:
            steps = generateTieredShapeTriads(spec: spec)

        case .majorMinorRapidToggle:
            steps = generateMajorMinorToggle(spec: spec)

        case .diatonicTriads:
            steps = generateDiatonicTriads(spec: spec)

        case .diminishedAndSuspended:
            steps = generateDimAndSus(spec: spec)

        case .triadInversions:
            steps = generateTriadInversions(spec: spec)

        case .voiceLeadingProgression:
            steps = generateVoiceLeadingProgression(spec: spec)

        case .twoHandComping:
            steps = generateTwoHandComping(spec: spec)

        case .slashBassProgression:
            steps = generateSlashBassProgression(spec: spec)

        case .syncopatedComping:
            steps = generateSyncopatedComping(spec: spec)

        case .balladArpeggioComping:
            steps = generateBalladArpeggioComping(spec: spec)

        case .melodyOverChords, .songArrangement:
            steps = generateSongMeasuresDrill(spec: spec)

        case .seventhChordsAndShells:
            steps = generateSeventhsAndShells(spec: spec)

        case .iiVIProgression:
            steps = generateIIVIProgression(spec: spec)

        case .brokenChordsAndArpeggios:
            steps = generateBrokenChords(spec: spec)

        case .staffLandmarks:
            steps = generateStaffLandmarks(spec: spec)

        case .staffIntervals:
            steps = generateStaffIntervals(spec: spec)

        case .staffRhythmAndKeySig:
            steps = generateStaffRhythmAndKeySig(spec: spec)

        case .sightReadingMelody:
            steps = generateSightReadingMelody(spec: spec)

        case .grandStaffSightReading:
            steps = generateGrandStaffSightReading(spec: spec)
        }

        let totalBeats: Double
        if let last = steps.last {
            totalBeats = last.beatOffset + last.durationBeats
        } else {
            totalBeats = 0
        }

        return DrillSequence(
            lessonId: lessonId,
            exerciseId: spec.id,
            title: spec.title,
            steps: steps,
            totalBeats: totalBeats,
            timeSignature: spec.timeSignature,
            recommendedStartBpm: spec.recommendedStartBpm,
            targetBpm: spec.targetBpm
        )
    }

    /// Generates a targeted weak-spot drill from failed steps in a prior `SessionScoreResult`.
    /// Returns `nil` when all steps passed.
    public static func generateWeakSpotDrill(
        from result: SessionScoreResult,
        baseSequence: DrillSequence
    ) -> DrillSequence? {
        let failedIndices = Set(result.stepResults.filter { !$0.passed }.map(\.stepIndex))
        guard !failedIndices.isEmpty else { return nil }

        let failedSteps = baseSequence.steps.filter { failedIndices.contains($0.index) }
        guard !failedSteps.isEmpty else { return nil }

        var rebuiltSteps: [DrillStep] = []
        var cursorBeat = 0.0
        let reps = 2

        for _ in 0..<reps {
            for step in failedSteps {
                rebuiltSteps.append(
                    DrillStep(
                        index: rebuiltSteps.count,
                        beatOffset: cursorBeat,
                        durationBeats: step.durationBeats,
                        expectedSpelledPitches: step.expectedSpelledPitches,
                        expectedMidiNotes: step.expectedMidiNotes,
                        expectedPitchClasses: step.expectedPitchClasses,
                        leftHandNotes: step.leftHandNotes,
                        rightHandNotes: step.rightHandNotes,
                        requiredBass: step.requiredBass,
                        matchingMode: step.matchingMode,
                        label: step.label,
                        sublabel: step.sublabel,
                        fingeringHint: step.fingeringHint,
                        staffPrompt: step.staffPrompt,
                        isRest: step.isRest
                    )
                )
                cursorBeat += step.durationBeats
            }
        }

        return DrillSequence(
            lessonId: baseSequence.lessonId,
            exerciseId: "\(baseSequence.exerciseId)-weakspots",
            title: "\(baseSequence.title) — Weak Spots",
            steps: rebuiltSteps,
            totalBeats: cursorBeat,
            timeSignature: baseSequence.timeSignature,
            recommendedStartBpm: max(45, baseSequence.recommendedStartBpm - 5),
            targetBpm: baseSequence.targetBpm
        )
    }

    // MARK: - Scale Generators

    private static func generateScaleAscDesc(spec: ExerciseSpec) -> [DrillStep] {
        let primaryRoot = spec.scaleRoot ?? .c
        let scaleType = spec.scaleType ?? .major
        var roots: [PitchClass] = [primaryRoot]
        if let secondary = spec.secondaryScaleRoot {
            roots.append(secondary)
        }

        var steps: [DrillStep] = []
        var beat = 0.0
        let keySig = spec.keySignature ?? keySignature(for: primaryRoot, scaleType: scaleType)

        for _ in 0..<max(1, spec.repetitions) {
            for root in roots {
                let scale = Scale(root: root, type: scaleType)
                let rhOctave = spec.hand == .left ? 3 : safeScaleOctave(root: root, preferred: spec.octave)
                let lhOctave = safeScaleOctave(root: root, preferred: max(2, rhOctave - 1))

                if spec.hand == .both {
                    let rhPitches = scale.spelledPitches(startOctave: rhOctave, octaves: 1, includeTopOctave: true)
                    let lhPitches = scale.spelledPitches(startOctave: lhOctave, octaves: 1, includeTopOctave: true)
                    let rhAscF = scaleType.fingering(for: root, hand: .right, ascending: true)
                    let rhDescF = scaleType.fingering(for: root, hand: .right, ascending: false)
                    let lhAscF = scaleType.fingering(for: root, hand: .left, ascending: true)
                    let lhDescF = scaleType.fingering(for: root, hand: .left, ascending: false)

                    let rhSeq = rhPitches + rhPitches.dropLast().reversed()
                    let lhSeq = lhPitches + lhPitches.dropLast().reversed()
                    let rhFing = rhAscF + Array(rhDescF.dropFirst())
                    let lhFing = lhAscF + Array(lhDescF.dropFirst())

                    for idx in rhSeq.indices {
                        let r = rhSeq[idx]
                        let l = lhSeq[idx]
                        let rMidi = clampToRange(r.midiNote)
                        let lMidi = clampToRange(l.midiNote)
                        var hints: [Int: Int] = [:]
                        if idx < rhFing.count { hints[rMidi] = rhFing[idx] }
                        if idx < lhFing.count { hints[lMidi] = lhFing[idx] }
                        steps.append(
                            DrillStep(
                                index: steps.count,
                                beatOffset: beat,
                                durationBeats: spec.beatsPerStep,
                                expectedSpelledPitches: [l, r],
                                expectedMidiNotes: [lMidi, rMidi],
                                expectedPitchClasses: [r.pitchClass],
                                leftHandNotes: [lMidi],
                                rightHandNotes: [rMidi],
                                matchingMode: spec.matchingMode,
                                label: r.noteName,
                                sublabel: "\(scale.displayName)",
                                fingeringHint: hints,
                                staffPrompt: StaffPrompt(
                                    clef: .grand,
                                    keySignature: keySig,
                                    treblePitches: [r],
                                    bassPitches: [l],
                                    rhythmValue: rhythmValue(forBeats: spec.beatsPerStep)
                                )
                            )
                        )
                        beat += spec.beatsPerStep
                    }
                } else {
                    let activeOctave = (spec.hand == .left) ? lhOctave : rhOctave
                    let ascPitches = scale.spelledPitches(startOctave: activeOctave, octaves: 1, includeTopOctave: true)
                    let ascF = scaleType.fingering(for: root, hand: spec.hand, ascending: true)
                    let descF = scaleType.fingering(for: root, hand: spec.hand, ascending: false)
                    let seq = ascPitches + ascPitches.dropLast().reversed()
                    let fings = ascF + Array(descF.dropFirst())

                    for idx in seq.indices {
                        let p = seq[idx]
                        let midi = clampToRange(p.midiNote)
                        let hint: [Int: Int] = idx < fings.count ? [midi: fings[idx]] : [:]
                        let clef: StaffClef = (spec.hand == .left) ? .bass : .treble
                        steps.append(
                            DrillStep(
                                index: steps.count,
                                beatOffset: beat,
                                durationBeats: spec.beatsPerStep,
                                expectedSpelledPitches: [p],
                                expectedMidiNotes: [midi],
                                expectedPitchClasses: [p.pitchClass],
                                matchingMode: spec.matchingMode,
                                label: p.noteName,
                                sublabel: idx < fings.count ? "Finger \(fings[idx])" : scale.displayName,
                                fingeringHint: hint,
                                staffPrompt: StaffPrompt(
                                    clef: clef,
                                    keySignature: keySig,
                                    treblePitches: clef == .treble ? [p] : [],
                                    bassPitches: clef == .bass ? [p] : [],
                                    rhythmValue: rhythmValue(forBeats: spec.beatsPerStep)
                                )
                            )
                        )
                        beat += spec.beatsPerStep
                    }
                }
            }
        }
        return steps
    }

    private static func generateScaleContraryMotion(spec: ExerciseSpec) -> [DrillStep] {
        let root = spec.scaleRoot ?? .c
        let scale = Scale(root: root, type: spec.scaleType ?? .major)
        let centerOctave = 4
        let rhAsc = scale.spelledPitches(startOctave: centerOctave, octaves: 1, includeTopOctave: true)
        let lhDescBase = scale.spelledPitches(startOctave: centerOctave - 1, octaves: 1, includeTopOctave: true)
        // LH goes downward from C4 -> B3 -> A3 -> G3 -> F3 -> E3 -> D3 -> C3, then back up.
        let lhDown = Array(lhDescBase.reversed())
        let rhSeq = rhAsc + rhAsc.dropLast().reversed()
        let lhSeq = lhDown + lhDown.dropLast().reversed()

        let rhAscF = ScaleType.major.fingering(for: root, hand: .right, ascending: true)
        let rhDescF = ScaleType.major.fingering(for: root, hand: .right, ascending: false)
        let rhFings = rhAscF + Array(rhDescF.dropFirst())

        var steps: [DrillStep] = []
        var beat = 0.0

        for _ in 0..<max(1, spec.repetitions) {
            for idx in rhSeq.indices {
                let r = rhSeq[idx]
                let l = lhSeq[idx]
                let rMidi = clampToRange(r.midiNote)
                let lMidi = clampToRange(l.midiNote)
                let expectedSet: Set<Int> = [lMidi, rMidi]
                let pcs: Set<PitchClass> = [l.pitchClass, r.pitchClass]
                var hints: [Int: Int] = [:]
                if idx < rhFings.count {
                    hints[rMidi] = rhFings[idx]
                    hints[lMidi] = rhFings[idx]
                }
                let label = lMidi == rMidi ? r.noteName : "\(l.noteName) + \(r.noteName)"
                steps.append(
                    DrillStep(
                        index: steps.count,
                        beatOffset: beat,
                        durationBeats: spec.beatsPerStep,
                        expectedSpelledPitches: lMidi == rMidi ? [r] : [l, r],
                        expectedMidiNotes: expectedSet,
                        expectedPitchClasses: pcs,
                        leftHandNotes: [lMidi],
                        rightHandNotes: [rMidi],
                        matchingMode: spec.matchingMode,
                        label: label,
                        sublabel: "Contrary Motion",
                        fingeringHint: hints,
                        staffPrompt: StaffPrompt(
                            clef: .grand,
                            keySignature: .cMajor,
                            treblePitches: [r],
                            bassPitches: [l],
                            rhythmValue: rhythmValue(forBeats: spec.beatsPerStep)
                        )
                    )
                )
                beat += spec.beatsPerStep
            }
        }
        return steps
    }

    private static func generateScaleHandsTogether(spec: ExerciseSpec) -> [DrillStep] {
        var modified = spec
        modified = ExerciseSpec(
            id: spec.id,
            title: spec.title,
            hand: .both,
            kind: .scaleAscendingDescending,
            matchingMode: spec.matchingMode,
            repetitions: spec.repetitions,
            beatsPerStep: spec.beatsPerStep,
            recommendedStartBpm: spec.recommendedStartBpm,
            targetBpm: spec.targetBpm,
            timeSignature: spec.timeSignature,
            scaleRoot: spec.scaleRoot,
            scaleType: spec.scaleType,
            secondaryScaleRoot: spec.secondaryScaleRoot,
            octave: spec.octave,
            preferFlats: spec.preferFlats
        )
        return generateScaleAscDesc(spec: modified)
    }

    // MARK: - Chord & Triad Generators

    private static func generateTieredShapeTriads(spec: ExerciseSpec) -> [DrillStep] {
        let roots = spec.chordRoots.isEmpty ? [.c, .f, .g] : spec.chordRoots
        let quality = spec.chordQualities.first ?? .major
        return generateChordSequence(roots: roots, quality: quality, spec: spec, sublabel: "Tier \(spec.tier) Shape")
    }

    private static func generateMajorMinorToggle(spec: ExerciseSpec) -> [DrillStep] {
        let roots = spec.chordRoots.isEmpty ? [.c, .f, .g, .a] : spec.chordRoots
        var steps: [DrillStep] = []
        var beat = 0.0

        for _ in 0..<max(1, spec.repetitions) {
            for root in roots {
                for quality in [ChordQuality.major, ChordQuality.minor] {
                    let symbol = ChordSymbol(root: root, quality: quality)
                    let step = chordStep(
                        index: steps.count,
                        beatOffset: beat,
                        durationBeats: spec.beatsPerStep,
                        symbol: symbol,
                        octave: safeChordOctave(root: root, quality: quality, preferred: spec.octave),
                        matchingMode: spec.matchingMode,
                        preferFlats: spec.preferFlats || quality == .minor,
                        sublabel: quality == .major ? "Major" : "Minor"
                    )
                    steps.append(step)
                    beat += spec.beatsPerStep
                }
            }
        }
        return steps
    }

    private static func generateDiatonicTriads(spec: ExerciseSpec) -> [DrillStep] {
        let keyRoot = spec.scaleRoot ?? .c
        let isMinor = spec.scaleType == .naturalMinor
        let scale = Scale(root: keyRoot, type: isMinor ? .naturalMinor : .major)
        let scalePCs = scale.pitchClasses
        let qualities: [ChordQuality] = isMinor
            ? [.minor, .diminished, .major, .minor, .minor, .major, .major]
            : [.major, .minor, .minor, .major, .major, .minor, .diminished]
        let numerals = isMinor
            ? ["i", "ii°", "III", "iv", "v", "VI", "VII"]
            : ["I", "ii", "iii", "IV", "V", "vi", "vii°"]

        var steps: [DrillStep] = []
        var beat = 0.0

        for _ in 0..<max(1, spec.repetitions) {
            for idx in 0..<scalePCs.count {
                let root = scalePCs[idx]
                let quality = qualities[idx]
                let symbol = ChordSymbol(root: root, quality: quality)
                let oct = safeChordOctave(root: root, quality: quality, preferred: spec.octave)
                steps.append(
                    chordStep(
                        index: steps.count,
                        beatOffset: beat,
                        durationBeats: spec.beatsPerStep,
                        symbol: symbol,
                        octave: oct,
                        matchingMode: spec.matchingMode,
                        preferFlats: spec.preferFlats || scale.preferFlats,
                        labelOverride: "\(numerals[idx]) (\(symbol.displayName(preferFlats: spec.preferFlats || scale.preferFlats)))",
                        sublabel: "\(scale.displayName)"
                    )
                )
                beat += spec.beatsPerStep
            }
        }
        return steps
    }

    private static func generateDimAndSus(spec: ExerciseSpec) -> [DrillStep] {
        let roots = spec.chordRoots.isEmpty ? [.c, .d, .f, .g] : spec.chordRoots
        let qualities: [ChordQuality] = spec.chordQualities.isEmpty
            ? [.diminished, .sus2, .sus4, .major]
            : spec.chordQualities

        var steps: [DrillStep] = []
        var beat = 0.0

        for _ in 0..<max(1, spec.repetitions) {
            for root in roots {
                for quality in qualities {
                    let symbol = ChordSymbol(root: root, quality: quality)
                    steps.append(
                        chordStep(
                            index: steps.count,
                            beatOffset: beat,
                            durationBeats: spec.beatsPerStep,
                            symbol: symbol,
                            octave: safeChordOctave(root: root, quality: quality, preferred: spec.octave),
                            matchingMode: spec.matchingMode,
                            preferFlats: spec.preferFlats,
                            sublabel: quality.displayName
                        )
                    )
                    beat += spec.beatsPerStep
                }
            }
        }
        return steps
    }

    private static func generateTriadInversions(spec: ExerciseSpec) -> [DrillStep] {
        let roots = spec.chordRoots.isEmpty ? [.c, .f, .g] : spec.chordRoots
        let quality = spec.chordQualities.first ?? .major
        let inversionLabels = ["Root Position", "1st Inversion", "2nd Inversion"]

        var steps: [DrillStep] = []
        var beat = 0.0

        for _ in 0..<max(1, spec.repetitions) {
            for root in roots {
                for inv in 0...2 {
                    let rawMidis = ChordSymbol(root: root, quality: quality, inversion: inv)
                        .midiNotes(inOctave: safeChordOctave(root: root, quality: quality, preferred: spec.octave))
                    let midis = rawMidis.map { clampToRange($0) }.sorted()
                    let bassPC = PitchClass(midiNote: midis[0])
                    let symbol = ChordSymbol(
                        root: root,
                        quality: quality,
                        bass: inv == 0 ? nil : bassPC,
                        inversion: inv
                    )
                    let spelled = midis.map { SpelledPitch(midiNote: $0, preferFlats: spec.preferFlats) }
                    steps.append(
                        DrillStep(
                            index: steps.count,
                            beatOffset: beat,
                            durationBeats: spec.beatsPerStep,
                            expectedSpelledPitches: spelled,
                            expectedMidiNotes: Set(midis),
                            expectedPitchClasses: symbol.pitchClasses,
                            requiredBass: bassPC,
                            matchingMode: .voicedChordWithBass,
                            label: symbol.displayName(preferFlats: spec.preferFlats),
                            sublabel: inversionLabels[inv],
                            fingeringHint: inv == 0 ? [midis[0]: 1, midis[1]: 3, midis[2]: 5] : [:]
                        )
                    )
                    beat += spec.beatsPerStep
                }
            }
        }
        return steps
    }

    private static func generateVoiceLeadingProgression(spec: ExerciseSpec) -> [DrillStep] {
        let keyRoot = spec.scaleRoot ?? .c
        let numerals = spec.progressionRomanNumerals.isEmpty ? ["I", "IV", "V", "I"] : spec.progressionRomanNumerals
        let centerMidi = 64

        var steps: [DrillStep] = []
        var beat = 0.0
        var prevMean: Double = Double(centerMidi)

        for _ in 0..<max(1, spec.repetitions) {
            for numeral in numerals {
                let (root, quality) = resolveRomanNumeral(numeral, inKey: keyRoot)
                let bestNotes = closestVoicing(
                    root: root,
                    quality: quality,
                    near: prevMean,
                    centerMidi: centerMidi,
                    maxRadius: 12
                )
                prevMean = Double(bestNotes.reduce(0, +)) / Double(bestNotes.count)
                let symbol = ChordSymbol(root: root, quality: quality)
                let preferFlats = spec.preferFlats || Scale(root: keyRoot, type: .major).preferFlats
                let spelled = bestNotes.map { SpelledPitch(midiNote: $0, preferFlats: preferFlats) }

                steps.append(
                    DrillStep(
                        index: steps.count,
                        beatOffset: beat,
                        durationBeats: spec.beatsPerStep,
                        expectedSpelledPitches: spelled,
                        expectedMidiNotes: Set(bestNotes),
                        expectedPitchClasses: symbol.pitchClasses,
                        matchingMode: spec.matchingMode,
                        label: "\(numeral) (\(symbol.displayName(preferFlats: preferFlats)))",
                        sublabel: "Closest Voice Leading"
                    )
                )
                beat += spec.beatsPerStep
            }
        }
        return steps
    }

    private static func generateTwoHandComping(spec: ExerciseSpec) -> [DrillStep] {
        let keyRoot = spec.scaleRoot ?? .c
        let numerals = spec.progressionRomanNumerals.isEmpty ? ["I", "V", "vi", "IV"] : spec.progressionRomanNumerals
        let preferFlats = spec.preferFlats || Scale(root: keyRoot, type: .major).preferFlats

        var steps: [DrillStep] = []
        var beat = 0.0

        for _ in 0..<max(1, spec.repetitions) {
            for numeral in numerals {
                let (root, quality) = resolveRomanNumeral(numeral, inKey: keyRoot)
                let symbol = ChordSymbol(root: root, quality: quality)
                let lhBass = clampToRange(Note(pitchClass: root, octave: 3).midiNumber, range: 36...59)
                let rhChord = closestVoicing(root: root, quality: quality, near: 65, centerMidi: 66, maxRadius: 10)
                let combined1 = ([lhBass] + rhChord).sorted()
                let spelled1 = combined1.map { SpelledPitch(midiNote: $0, preferFlats: preferFlats) }

                // Beat 1: Bass + RH chord
                steps.append(
                    DrillStep(
                        index: steps.count,
                        beatOffset: beat,
                        durationBeats: 2.0,
                        expectedSpelledPitches: spelled1,
                        expectedMidiNotes: Set(combined1),
                        expectedPitchClasses: symbol.pitchClasses,
                        leftHandNotes: [lhBass],
                        rightHandNotes: Set(rhChord),
                        requiredBass: root,
                        matchingMode: .voicedChordWithBass,
                        label: symbol.displayName(preferFlats: preferFlats),
                        sublabel: "LH Bass + RH Chord"
                    )
                )
                beat += 2.0

                // Beat 3: RH off-beat chord pulse (or LH fifth + RH chord)
                let spelled2 = rhChord.map { SpelledPitch(midiNote: $0, preferFlats: preferFlats) }
                steps.append(
                    DrillStep(
                        index: steps.count,
                        beatOffset: beat,
                        durationBeats: 2.0,
                        expectedSpelledPitches: spelled2,
                        expectedMidiNotes: Set(rhChord),
                        expectedPitchClasses: symbol.pitchClasses,
                        leftHandNotes: [],
                        rightHandNotes: Set(rhChord),
                        matchingMode: .tightRegisterWindow(centerMidi: 66, maxRadius: 12),
                        label: symbol.displayName(preferFlats: preferFlats),
                        sublabel: "RH Comp Hit"
                    )
                )
                beat += 2.0
            }
        }
        return steps
    }

    private static func generateSlashBassProgression(spec: ExerciseSpec) -> [DrillStep] {
        let keyRoot = spec.scaleRoot ?? .c
        let numerals = spec.progressionRomanNumerals.isEmpty
            ? ["I", "V/7", "vi", "I/5", "IV", "I/3", "ii7", "V"]
            : spec.progressionRomanNumerals
        let preferFlats = spec.preferFlats || Scale(root: keyRoot, type: .major).preferFlats

        var steps: [DrillStep] = []
        var beat = 0.0
        var prevMean = 64.0

        for _ in 0..<max(1, spec.repetitions) {
            for numeral in numerals {
                let (root, quality, slashBass) = resolveRomanNumeralWithBass(numeral, inKey: keyRoot)
                let bassPC = slashBass ?? root
                let symbol = ChordSymbol(root: root, quality: quality, bass: slashBass)
                let lhBass = clampToRange(Note(pitchClass: bassPC, octave: 3).midiNumber, range: 36...58)
                let rhChord = closestVoicing(root: root, quality: quality, near: prevMean, centerMidi: 65, maxRadius: 10)
                prevMean = Double(rhChord.reduce(0, +)) / Double(rhChord.count)
                let combined = ([lhBass] + rhChord).sorted()
                let spelled = combined.map { SpelledPitch(midiNote: $0, preferFlats: preferFlats) }

                steps.append(
                    DrillStep(
                        index: steps.count,
                        beatOffset: beat,
                        durationBeats: spec.beatsPerStep,
                        expectedSpelledPitches: spelled,
                        expectedMidiNotes: Set(combined),
                        expectedPitchClasses: symbol.pitchClasses,
                        leftHandNotes: [lhBass],
                        rightHandNotes: Set(rhChord),
                        requiredBass: bassPC,
                        matchingMode: .voicedChordWithBass,
                        label: symbol.displayName(preferFlats: preferFlats),
                        sublabel: "LH Bass: \(bassPC.displayName(preferFlats: preferFlats))  |  RH Chord"
                    )
                )
                beat += spec.beatsPerStep
            }
        }
        return steps
    }

    private static func generateSyncopatedComping(spec: ExerciseSpec) -> [DrillStep] {
        let keyRoot = spec.scaleRoot ?? .c
        let numerals = spec.progressionRomanNumerals.isEmpty ? ["I", "V", "vi", "IV"] : spec.progressionRomanNumerals
        let preferFlats = spec.preferFlats || Scale(root: keyRoot, type: .major).preferFlats

        var steps: [DrillStep] = []
        var barStart = 0.0

        for _ in 0..<max(1, spec.repetitions) {
            for numeral in numerals {
                let (root, quality) = resolveRomanNumeral(numeral, inKey: keyRoot)
                let symbol = ChordSymbol(root: root, quality: quality)
                let lhBass = clampToRange(Note(pitchClass: root, octave: 3).midiNumber, range: 36...58)
                let rhChord = closestVoicing(root: root, quality: quality, near: 65, centerMidi: 65, maxRadius: 10)
                let combined1 = ([lhBass] + rhChord).sorted()
                let chordName = symbol.displayName(preferFlats: preferFlats)

                // Beat 1: LH Bass + RH Chord
                steps.append(
                    DrillStep(
                        index: steps.count,
                        beatOffset: barStart,
                        durationBeats: 1.5,
                        expectedSpelledPitches: combined1.map { SpelledPitch(midiNote: $0, preferFlats: preferFlats) },
                        expectedMidiNotes: Set(combined1),
                        expectedPitchClasses: symbol.pitchClasses,
                        leftHandNotes: [lhBass],
                        rightHandNotes: Set(rhChord),
                        requiredBass: root,
                        matchingMode: .voicedChordWithBass,
                        label: chordName,
                        sublabel: "Beat 1: LH + RH"
                    )
                )

                // Beat 2-and (1.5): Syncopated RH Push
                steps.append(
                    DrillStep(
                        index: steps.count,
                        beatOffset: barStart + 1.5,
                        durationBeats: 1.5,
                        expectedSpelledPitches: rhChord.map { SpelledPitch(midiNote: $0, preferFlats: preferFlats) },
                        expectedMidiNotes: Set(rhChord),
                        expectedPitchClasses: symbol.pitchClasses,
                        leftHandNotes: [],
                        rightHandNotes: Set(rhChord),
                        matchingMode: .tightRegisterWindow(centerMidi: 65, maxRadius: 12),
                        label: chordName,
                        sublabel: "Beat 2-and: RH Push"
                    )
                )

                // Beat 4 (3.0): RH Groove Hit
                steps.append(
                    DrillStep(
                        index: steps.count,
                        beatOffset: barStart + 3.0,
                        durationBeats: 1.0,
                        expectedSpelledPitches: rhChord.map { SpelledPitch(midiNote: $0, preferFlats: preferFlats) },
                        expectedMidiNotes: Set(rhChord),
                        expectedPitchClasses: symbol.pitchClasses,
                        leftHandNotes: [],
                        rightHandNotes: Set(rhChord),
                        matchingMode: .tightRegisterWindow(centerMidi: 65, maxRadius: 12),
                        label: chordName,
                        sublabel: "Beat 4: RH Hit"
                    )
                )

                barStart += 4.0
            }
        }
        return steps
    }

    private static func generateBalladArpeggioComping(spec: ExerciseSpec) -> [DrillStep] {
        let keyRoot = spec.scaleRoot ?? .c
        let numerals = spec.progressionRomanNumerals.isEmpty ? ["I", "V", "vi", "IV"] : spec.progressionRomanNumerals
        let preferFlats = spec.preferFlats || Scale(root: keyRoot, type: .major).preferFlats

        var steps: [DrillStep] = []
        var beat = 0.0

        for _ in 0..<max(1, spec.repetitions) {
            for numeral in numerals {
                let (root, quality) = resolveRomanNumeral(numeral, inKey: keyRoot)
                let symbol = ChordSymbol(root: root, quality: quality)
                let baseOctave = root.rawValue >= 7 ? 2 : 3
                let rootMidi = clampToRange(Note(pitchClass: root, octave: baseOctave).midiNumber, range: 36...55)
                let fifthMidi = clampToRange(rootMidi + 7, range: 43...62)
                let octaveMidi = clampToRange(rootMidi + 12, range: 48...67)
                let thirdOffset = quality.intervals.contains(3) ? 3 : 4
                let tenthMidi = clampToRange(octaveMidi + thirdOffset, range: 52...76)

                // Ballad 1 - 5 - 8 - 10 rolling pattern
                let pattern = [rootMidi, fifthMidi, octaveMidi, tenthMidi]
                let chordName = symbol.displayName(preferFlats: preferFlats)

                for (idx, midi) in pattern.enumerated() {
                    let p = SpelledPitch(midiNote: midi, preferFlats: preferFlats)
                    let role = idx < 2 ? "LH" : "RH"
                    steps.append(
                        DrillStep(
                            index: steps.count,
                            beatOffset: beat,
                            durationBeats: spec.beatsPerStep,
                            expectedSpelledPitches: [p],
                            expectedMidiNotes: [midi],
                            expectedPitchClasses: [p.pitchClass],
                            leftHandNotes: idx < 2 ? [midi] : [],
                            rightHandNotes: idx < 2 ? [] : [midi],
                            matchingMode: .exactMidi,
                            label: "\(chordName) • \(p.noteName)",
                            sublabel: "\(role) Roll (\(idx == 0 ? "1" : idx == 1 ? "5" : idx == 2 ? "8" : "10"))"
                        )
                    )
                    beat += spec.beatsPerStep
                }
            }
        }
        return steps
    }

    private static func generateSongMeasuresDrill(spec: ExerciseSpec) -> [DrillStep] {
        guard !spec.songMeasures.isEmpty else {
            return generateTwoHandComping(spec: spec)
        }

        let barLength = Double(spec.timeSignature.beatsPerBar)
        var steps: [DrillStep] = []

        for rep in 0..<max(1, spec.repetitions) {
            for (barIndex, measure) in spec.songMeasures.enumerated() {
                let barStart = Double(rep * spec.songMeasures.count + barIndex) * barLength
                for hit in measure.hits.sorted(by: { $0.beatInBar < $1.beatInBar }) {
                    let lh = hit.lhNotes.map { clampToRange($0) }
                    let rh = hit.rhNotes.map { clampToRange($0) }
                    let combined = (lh + rh).sorted()
                    guard !combined.isEmpty else { continue }

                    let spelled = combined.map { SpelledPitch(midiNote: $0, preferFlats: spec.preferFlats) }
                    let rhNames = rh.map { SpelledPitch(midiNote: $0, preferFlats: spec.preferFlats).noteName }.joined(separator: "+")
                    let lhNames = lh.map { SpelledPitch(midiNote: $0, preferFlats: spec.preferFlats).noteName }.joined(separator: "+")

                    let label: String
                    let sublabel: String
                    if !lh.isEmpty && !rh.isEmpty {
                        label = "\(measure.chordLabel) • \(rhNames)"
                        sublabel = "LH: \(lhNames)  |  RH: \(rhNames)"
                    } else if !rh.isEmpty {
                        label = "\(measure.chordLabel) • \(rhNames)"
                        sublabel = "Hold LH  |  RH: \(rhNames)"
                    } else {
                        label = measure.chordLabel
                        sublabel = "LH: \(lhNames)"
                    }

                    steps.append(
                        DrillStep(
                            index: steps.count,
                            beatOffset: barStart + hit.beatInBar,
                            durationBeats: hit.durationBeats,
                            expectedSpelledPitches: spelled,
                            expectedMidiNotes: Set(combined),
                            expectedPitchClasses: Set(combined.map { PitchClass(midiNote: $0) }),
                            leftHandNotes: Set(lh),
                            rightHandNotes: Set(rh),
                            matchingMode: .exactMidi,
                            label: label,
                            sublabel: sublabel,
                            fingeringHint: hit.fingeringHint
                        )
                    )
                }
            }
        }
        return steps
    }

    private static func generateSeventhsAndShells(spec: ExerciseSpec) -> [DrillStep] {
        let roots = spec.chordRoots.isEmpty ? [.c, .f, .g, .d] : spec.chordRoots
        let qualities = spec.chordQualities.isEmpty
            ? [.major7, .dominant7, .minor7, .shellMajor7]
            : spec.chordQualities

        var steps: [DrillStep] = []
        var beat = 0.0

        for _ in 0..<max(1, spec.repetitions) {
            for (idx, root) in roots.enumerated() {
                let quality = qualities[idx % qualities.count]
                let symbol = ChordSymbol(root: root, quality: quality)
                steps.append(
                    chordStep(
                        index: steps.count,
                        beatOffset: beat,
                        durationBeats: spec.beatsPerStep,
                        symbol: symbol,
                        octave: safeChordOctave(root: root, quality: quality, preferred: spec.octave),
                        matchingMode: spec.matchingMode,
                        preferFlats: spec.preferFlats || quality == .dominant7 || quality == .minor7,
                        sublabel: quality.displayName
                    )
                )
                beat += spec.beatsPerStep
            }
        }
        return steps
    }

    private static func generateIIVIProgression(spec: ExerciseSpec) -> [DrillStep] {
        let keyRoot = spec.scaleRoot ?? .c
        let useShells = spec.chordQualities.contains(where: \.isShell)
        let iiRoot = keyRoot.transposed(by: 2)
        let vRoot = keyRoot.transposed(by: 7)
        let iRoot = keyRoot

        let chords: [(String, PitchClass, ChordQuality)] = useShells
            ? [
                ("ii7 (Shell)", iiRoot, .shellMinor7),
                ("V7 (Shell)", vRoot, .shellDominant7),
                ("Imaj7 (Shell)", iRoot, .shellMajor7)
            ]
            : [
                ("ii7", iiRoot, .minor7),
                ("V7", vRoot, .dominant7),
                ("Imaj7", iRoot, .major7)
            ]

        var steps: [DrillStep] = []
        var beat = 0.0
        var prevMean = 62.0
        let preferFlats = spec.preferFlats || Scale(root: keyRoot, type: .major).preferFlats

        for _ in 0..<max(1, spec.repetitions) {
            for (roman, root, quality) in chords {
                let voiced = closestVoicing(root: root, quality: quality, near: prevMean, centerMidi: 63, maxRadius: 12)
                prevMean = Double(voiced.reduce(0, +)) / Double(voiced.count)
                let symbol = ChordSymbol(root: root, quality: quality)
                let spelled = voiced.map { SpelledPitch(midiNote: $0, preferFlats: preferFlats) }

                steps.append(
                    DrillStep(
                        index: steps.count,
                        beatOffset: beat,
                        durationBeats: spec.beatsPerStep,
                        expectedSpelledPitches: spelled,
                        expectedMidiNotes: Set(voiced),
                        expectedPitchClasses: symbol.pitchClasses,
                        matchingMode: spec.matchingMode,
                        label: "\(roman) — \(symbol.displayName(preferFlats: preferFlats))",
                        sublabel: quality.isShell ? "3-7 Shell Voicing" : "Smooth ii–V–I"
                    )
                )
                beat += spec.beatsPerStep
            }
        }
        return steps
    }

    private static func generateBrokenChords(spec: ExerciseSpec) -> [DrillStep] {
        let roots = spec.chordRoots.isEmpty ? [.c, .a, .f, .g] : spec.chordRoots
        let qualities = spec.chordQualities.isEmpty ? [.major, .minor, .major, .major] : spec.chordQualities

        var steps: [DrillStep] = []
        var beat = 0.0

        for _ in 0..<max(1, spec.repetitions) {
            for (idx, root) in roots.enumerated() {
                let quality = qualities[idx % qualities.count]
                let oct = safeChordOctave(root: root, quality: quality, preferred: spec.octave)
                let triad = ChordSymbol(root: root, quality: quality).midiNotes(inOctave: oct).map { clampToRange($0) }
                let pattern: [Int]
                if spec.timeSignature == .threeFour {
                    pattern = triad // 3 notes per bar in 3/4
                } else {
                    let topOctave = clampToRange(triad[0] + 12)
                    pattern = triad + [topOctave] // 4 notes per bar in 4/4
                }
                let symbol = ChordSymbol(root: root, quality: quality)
                for midi in pattern {
                    let p = SpelledPitch(midiNote: midi, preferFlats: spec.preferFlats)
                    steps.append(
                        DrillStep(
                            index: steps.count,
                            beatOffset: beat,
                            durationBeats: spec.beatsPerStep,
                            expectedSpelledPitches: [p],
                            expectedMidiNotes: [midi],
                            expectedPitchClasses: [p.pitchClass],
                            leftHandNotes: idx < 2 ? [midi] : [],
                            rightHandNotes: idx < 2 ? [] : [midi],
                            matchingMode: .exactMidi,
                            label: p.noteName,
                            sublabel: "\(symbol.displayName(preferFlats: spec.preferFlats)) Arpeggio"
                        )
                    )
                    beat += spec.beatsPerStep
                }
            }
        }
        return steps
    }

    // MARK: - Staff & Sight-Reading Generators

    private static func generateStaffLandmarks(spec: ExerciseSpec) -> [DrillStep] {
        let clef = spec.clef ?? .treble
        let landmarks: [(SpelledPitch, String)]
        if clef == .bass {
            landmarks = [
                (SpelledPitch(letter: .f, octave: 3), "Bass F (F3 Line 4)"),
                (SpelledPitch(letter: .c, octave: 3), "Bass C (C3 Space 2)"),
                (SpelledPitch(letter: .g, octave: 2), "Bottom Line G (G2)"),
                (SpelledPitch(letter: .a, octave: 3), "Top Line A (A3)"),
                (SpelledPitch(letter: .c, octave: 4), "Middle C (C4)"),
                (SpelledPitch(letter: .e, octave: 3), "E3 (Space 3)"),
                (SpelledPitch(letter: .g, octave: 3), "G3 (Space 4)"),
                (SpelledPitch(letter: .f, octave: 3), "Bass F (F3)")
            ]
        } else {
            landmarks = [
                (SpelledPitch(letter: .g, octave: 4), "Treble G (G4 Line 2)"),
                (SpelledPitch(letter: .c, octave: 4), "Middle C (C4)"),
                (SpelledPitch(letter: .c, octave: 5), "Treble C (C5 Space 3)"),
                (SpelledPitch(letter: .e, octave: 4), "Bottom Line E (E4)"),
                (SpelledPitch(letter: .f, octave: 5), "Top Line F (F5)"),
                (SpelledPitch(letter: .f, octave: 4), "F4 (Space 1)"),
                (SpelledPitch(letter: .a, octave: 4), "A4 (Space 2)"),
                (SpelledPitch(letter: .g, octave: 4), "Treble G (G4)")
            ]
        }

        var steps: [DrillStep] = []
        var beat = 0.0
        let rhythm = rhythmValue(forBeats: spec.beatsPerStep)

        for _ in 0..<max(1, spec.repetitions) {
            for (pitch, hint) in landmarks {
                let midi = clampToRange(pitch.midiNote)
                steps.append(
                    DrillStep(
                        index: steps.count,
                        beatOffset: beat,
                        durationBeats: spec.beatsPerStep,
                        expectedSpelledPitches: [pitch],
                        expectedMidiNotes: [midi],
                        expectedPitchClasses: [pitch.pitchClass],
                        matchingMode: .exactMidi,
                        label: pitch.displayName,
                        sublabel: hint,
                        staffPrompt: StaffPrompt(
                            clef: clef,
                            keySignature: .cMajor,
                            treblePitches: clef == .treble ? [pitch] : [],
                            bassPitches: clef == .bass ? [pitch] : [],
                            rhythmValue: rhythm
                        )
                    )
                )
                beat += spec.beatsPerStep
            }
        }
        return steps
    }

    private static func generateStaffIntervals(spec: ExerciseSpec) -> [DrillStep] {
        let clef = spec.clef ?? .treble
        let pairs: [(SpelledPitch, SpelledPitch, String)] = clef == .bass
            ? [
                (SpelledPitch(letter: .c, octave: 3), SpelledPitch(letter: .d, octave: 3), "2nd (Step)"),
                (SpelledPitch(letter: .c, octave: 3), SpelledPitch(letter: .e, octave: 3), "3rd (Line–Line)"),
                (SpelledPitch(letter: .c, octave: 3), SpelledPitch(letter: .f, octave: 3), "4th"),
                (SpelledPitch(letter: .c, octave: 3), SpelledPitch(letter: .g, octave: 3), "5th"),
                (SpelledPitch(letter: .f, octave: 3), SpelledPitch(letter: .c, octave: 4), "5th"),
                (SpelledPitch(letter: .c, octave: 3), SpelledPitch(letter: .c, octave: 4), "Octave")
            ]
            : [
                (SpelledPitch(letter: .c, octave: 4), SpelledPitch(letter: .d, octave: 4), "2nd (Step)"),
                (SpelledPitch(letter: .c, octave: 4), SpelledPitch(letter: .e, octave: 4), "3rd (Line–Line)"),
                (SpelledPitch(letter: .d, octave: 4), SpelledPitch(letter: .g, octave: 4), "4th"),
                (SpelledPitch(letter: .c, octave: 4), SpelledPitch(letter: .g, octave: 4), "5th"),
                (SpelledPitch(letter: .c, octave: 4), SpelledPitch(letter: .a, octave: 4), "6th"),
                (SpelledPitch(letter: .c, octave: 4), SpelledPitch(letter: .c, octave: 5), "Octave")
            ]

        var steps: [DrillStep] = []
        var beat = 0.0

        for _ in 0..<max(1, spec.repetitions) {
            for (low, high, label) in pairs {
                let lowMidi = clampToRange(low.midiNote)
                let highMidi = clampToRange(high.midiNote)
                steps.append(
                    DrillStep(
                        index: steps.count,
                        beatOffset: beat,
                        durationBeats: spec.beatsPerStep,
                        expectedSpelledPitches: [low, high],
                        expectedMidiNotes: [lowMidi, highMidi],
                        expectedPitchClasses: [low.pitchClass, high.pitchClass],
                        matchingMode: .exactMidi,
                        label: "\(low.noteName)–\(high.noteName)",
                        sublabel: label,
                        staffPrompt: StaffPrompt(
                            clef: clef,
                            keySignature: .cMajor,
                            treblePitches: clef == .treble ? [low, high] : [],
                            bassPitches: clef == .bass ? [low, high] : [],
                            rhythmValue: rhythmValue(forBeats: spec.beatsPerStep)
                        )
                    )
                )
                beat += spec.beatsPerStep
            }
        }
        return steps
    }

    private static func generateStaffRhythmAndKeySig(spec: ExerciseSpec) -> [DrillStep] {
        let keySig = spec.keySignature ?? .gMajor
        let isSharpKey = keySig.accidentals >= 0

        let items: [(SpelledPitch?, RhythmValue, Bool)] = isSharpKey
            ? [
                (SpelledPitch(letter: .g, octave: 4), .quarter, false),
                (SpelledPitch(letter: .a, octave: 4), .quarter, false),
                (SpelledPitch(letter: .b, octave: 4), .half, false),
                (nil, .quarter, true),
                (SpelledPitch(letter: .d, octave: 5), .quarter, false),
                (SpelledPitch(letter: .f, accidental: .sharp, octave: 4), .half, false),
                (SpelledPitch(letter: .g, octave: 4), .whole, false)
            ]
            : [
                (SpelledPitch(letter: .f, octave: 4), .quarter, false),
                (SpelledPitch(letter: .g, octave: 4), .quarter, false),
                (SpelledPitch(letter: .a, octave: 4), .half, false),
                (nil, .quarter, true),
                (SpelledPitch(letter: .b, accidental: .flat, octave: 4), .quarter, false),
                (SpelledPitch(letter: .a, octave: 4), .half, false),
                (SpelledPitch(letter: .f, octave: 4), .whole, false)
            ]

        var steps: [DrillStep] = []
        var beat = 0.0

        for _ in 0..<max(1, spec.repetitions) {
            for (pitchOpt, rhythm, isRest) in items {
                if isRest || pitchOpt == nil {
                    steps.append(
                        DrillStep(
                            index: steps.count,
                            beatOffset: beat,
                            durationBeats: rhythm.beats,
                            expectedSpelledPitches: [],
                            expectedMidiNotes: [],
                            expectedPitchClasses: [],
                            matchingMode: .exactMidi,
                            label: "Rest",
                            sublabel: "\(rhythm.displayName) Rest",
                            staffPrompt: StaffPrompt(
                                clef: .treble,
                                keySignature: keySig,
                                rhythmValue: rhythm,
                                isRest: true
                            ),
                            isRest: true
                        )
                    )
                } else if let pitch = pitchOpt {
                    let midi = clampToRange(pitch.midiNote)
                    steps.append(
                        DrillStep(
                            index: steps.count,
                            beatOffset: beat,
                            durationBeats: rhythm.beats,
                            expectedSpelledPitches: [pitch],
                            expectedMidiNotes: [midi],
                            expectedPitchClasses: [pitch.pitchClass],
                            matchingMode: .exactMidi,
                            label: pitch.displayName,
                            sublabel: "\(rhythm.displayName) • \(keySig.label)",
                            staffPrompt: StaffPrompt(
                                clef: .treble,
                                keySignature: keySig,
                                treblePitches: [pitch],
                                rhythmValue: rhythm
                            )
                        )
                    )
                }
                beat += rhythm.beats
            }
        }
        return steps
    }

    private static func generateSightReadingMelody(spec: ExerciseSpec) -> [DrillStep] {
        let keySig = spec.keySignature ?? .cMajor
        let clef = spec.clef ?? .treble

        let melody: [(SpelledPitch, RhythmValue)] = clef == .bass
            ? [
                (SpelledPitch(letter: .c, octave: 3), .quarter),
                (SpelledPitch(letter: .e, octave: 3), .quarter),
                (SpelledPitch(letter: .g, octave: 3), .half),
                (SpelledPitch(letter: .f, octave: 3), .quarter),
                (SpelledPitch(letter: .d, octave: 3), .quarter),
                (SpelledPitch(letter: .c, octave: 3), .half)
            ]
            : (keySig.accidentals > 0
                ? [
                    (SpelledPitch(letter: .g, octave: 4), .quarter),
                    (SpelledPitch(letter: .b, octave: 4), .quarter),
                    (SpelledPitch(letter: .d, octave: 5), .quarter),
                    (SpelledPitch(letter: .b, octave: 4), .quarter),
                    (SpelledPitch(letter: .a, octave: 4), .quarter),
                    (SpelledPitch(letter: .f, accidental: .sharp, octave: 4), .quarter),
                    (SpelledPitch(letter: .g, octave: 4), .half)
                ]
                : [
                    (SpelledPitch(letter: .c, octave: 4), .quarter),
                    (SpelledPitch(letter: .d, octave: 4), .quarter),
                    (SpelledPitch(letter: .e, octave: 4), .quarter),
                    (SpelledPitch(letter: .g, octave: 4), .quarter),
                    (SpelledPitch(letter: .f, octave: 4), .quarter),
                    (SpelledPitch(letter: .d, octave: 4), .quarter),
                    (SpelledPitch(letter: .c, octave: 4), .half)
                ])

        var steps: [DrillStep] = []
        var beat = 0.0

        for _ in 0..<max(1, spec.repetitions) {
            for (pitch, rhythm) in melody {
                let midi = clampToRange(pitch.midiNote)
                steps.append(
                    DrillStep(
                        index: steps.count,
                        beatOffset: beat,
                        durationBeats: rhythm.beats,
                        expectedSpelledPitches: [pitch],
                        expectedMidiNotes: [midi],
                        expectedPitchClasses: [pitch.pitchClass],
                        matchingMode: .exactMidi,
                        label: pitch.displayName,
                        sublabel: rhythm.displayName,
                        staffPrompt: StaffPrompt(
                            clef: clef,
                            keySignature: keySig,
                            treblePitches: clef == .treble ? [pitch] : [],
                            bassPitches: clef == .bass ? [pitch] : [],
                            rhythmValue: rhythm
                        )
                    )
                )
                beat += rhythm.beats
            }
        }
        return steps
    }

    private static func generateGrandStaffSightReading(spec: ExerciseSpec) -> [DrillStep] {
        let keySig = spec.keySignature ?? .cMajor
        let pairs: [(SpelledPitch, SpelledPitch, RhythmValue)] = [
            (SpelledPitch(letter: .c, octave: 3), SpelledPitch(letter: .e, octave: 4), .half),
            (SpelledPitch(letter: .g, octave: 3), SpelledPitch(letter: .d, octave: 4), .half),
            (SpelledPitch(letter: .f, octave: 3), SpelledPitch(letter: .c, octave: 4), .half),
            (SpelledPitch(letter: .g, octave: 3), SpelledPitch(letter: .b, octave: 3), .half),
            (SpelledPitch(letter: .c, octave: 3), SpelledPitch(letter: .c, octave: 4), .whole)
        ]

        var steps: [DrillStep] = []
        var beat = 0.0

        for _ in 0..<max(1, spec.repetitions) {
            for (bass, treble, rhythm) in pairs {
                let bMidi = clampToRange(bass.midiNote)
                let tMidi = clampToRange(treble.midiNote)
                steps.append(
                    DrillStep(
                        index: steps.count,
                        beatOffset: beat,
                        durationBeats: rhythm.beats,
                        expectedSpelledPitches: [bass, treble],
                        expectedMidiNotes: [bMidi, tMidi],
                        expectedPitchClasses: [bass.pitchClass, treble.pitchClass],
                        leftHandNotes: [bMidi],
                        rightHandNotes: [tMidi],
                        matchingMode: .exactMidi,
                        label: "\(bass.noteName) + \(treble.noteName)",
                        sublabel: "Grand Staff",
                        staffPrompt: StaffPrompt(
                            clef: .grand,
                            keySignature: keySig,
                            treblePitches: [treble],
                            bassPitches: [bass],
                            rhythmValue: rhythm
                        )
                    )
                )
                beat += rhythm.beats
            }
        }
        return steps
    }

    // MARK: - Helpers

    private static func generateChordSequence(
        roots: [PitchClass],
        quality: ChordQuality,
        spec: ExerciseSpec,
        sublabel: String?
    ) -> [DrillStep] {
        var steps: [DrillStep] = []
        var beat = 0.0
        for _ in 0..<max(1, spec.repetitions) {
            for root in roots {
                let symbol = ChordSymbol(root: root, quality: quality)
                steps.append(
                    chordStep(
                        index: steps.count,
                        beatOffset: beat,
                        durationBeats: spec.beatsPerStep,
                        symbol: symbol,
                        octave: safeChordOctave(root: root, quality: quality, preferred: spec.octave),
                        matchingMode: spec.matchingMode,
                        preferFlats: spec.preferFlats || root == .aSharp || root == .dSharp || root == .gSharp || root == .cSharp,
                        sublabel: sublabel
                    )
                )
                beat += spec.beatsPerStep
            }
        }
        return steps
    }

    private static func chordStep(
        index: Int,
        beatOffset: Double,
        durationBeats: Double,
        symbol: ChordSymbol,
        octave: Int,
        matchingMode: MatchingMode,
        preferFlats: Bool,
        labelOverride: String? = nil,
        sublabel: String? = nil
    ) -> DrillStep {
        let midis = symbol.midiNotes(inOctave: octave).map { clampToRange($0) }.sorted()
        let spelled = midis.map { SpelledPitch(midiNote: $0, preferFlats: preferFlats) }
        return DrillStep(
            index: index,
            beatOffset: beatOffset,
            durationBeats: durationBeats,
            expectedSpelledPitches: spelled,
            expectedMidiNotes: Set(midis),
            expectedPitchClasses: symbol.pitchClasses,
            requiredBass: symbol.bass,
            matchingMode: matchingMode,
            label: labelOverride ?? symbol.displayName(preferFlats: preferFlats),
            sublabel: sublabel
        )
    }

    private static func closestVoicing(
        root: PitchClass,
        quality: ChordQuality,
        near targetMean: Double,
        centerMidi: Int,
        maxRadius: Int
    ) -> [Int] {
        let count = quality.intervals.count
        var best: [Int] = ChordSymbol(root: root, quality: quality).midiNotes(inOctave: 4).map { clampToRange($0) }
        var bestCost = Double.greatestFiniteMagnitude

        for octave in 3...5 {
            for inv in 0..<count {
                let candidate = ChordSymbol(root: root, quality: quality, inversion: inv).midiNotes(inOctave: octave)
                guard candidate.allSatisfy({ allowedMidiRange.contains($0) && abs($0 - centerMidi) <= maxRadius }) else {
                    continue
                }
                let mean = Double(candidate.reduce(0, +)) / Double(candidate.count)
                let cost = abs(mean - targetMean)
                if cost < bestCost {
                    bestCost = cost
                    best = candidate
                }
            }
        }
        return best.sorted()
    }

    private static func resolveRomanNumeral(_ numeral: String, inKey keyRoot: PitchClass) -> (PitchClass, ChordQuality) {
        let (root, quality, _) = resolveRomanNumeralWithBass(numeral, inKey: keyRoot)
        return (root, quality)
    }

    private static func resolveRomanNumeralWithBass(
        _ numeral: String,
        inKey keyRoot: PitchClass
    ) -> (PitchClass, ChordQuality, PitchClass?) {
        switch numeral {
        case "I": return (keyRoot, .major, nil)
        case "i": return (keyRoot, .minor, nil)
        case "I/3": return (keyRoot, .major, keyRoot.transposed(by: 4))
        case "I/5": return (keyRoot, .major, keyRoot.transposed(by: 7))
        case "i/b7": return (keyRoot, .minor, keyRoot.transposed(by: 10))
        case "Imaj7": return (keyRoot, .major7, nil)
        case "ii": return (keyRoot.transposed(by: 2), .minor, nil)
        case "ii7": return (keyRoot.transposed(by: 2), .minor7, nil)
        case "ii°": return (keyRoot.transposed(by: 2), .diminished, nil)
        case "iii": return (keyRoot.transposed(by: 4), .minor, nil)
        case "III": return (keyRoot.transposed(by: 3), .major, nil)
        case "III7": return (keyRoot.transposed(by: 4), .dominant7, nil)
        case "IV": return (keyRoot.transposed(by: 5), .major, nil)
        case "iv": return (keyRoot.transposed(by: 5), .minor, nil)
        case "V": return (keyRoot.transposed(by: 7), .major, nil)
        case "v": return (keyRoot.transposed(by: 7), .minor, nil)
        case "V7": return (keyRoot.transposed(by: 7), .dominant7, nil)
        case "V/7": return (keyRoot.transposed(by: 7), .major, keyRoot.transposed(by: 11))
        case "vi": return (keyRoot.transposed(by: 9), .minor, nil)
        case "vi7": return (keyRoot.transposed(by: 9), .minor7, nil)
        case "vi/5": return (keyRoot.transposed(by: 9), .minor, keyRoot.transposed(by: 4))
        case "VI", "bVI": return (keyRoot.transposed(by: 8), .major, nil)
        case "VII", "bVII": return (keyRoot.transposed(by: 10), .major, nil)
        case "vii°": return (keyRoot.transposed(by: 11), .diminished, nil)
        default: return (keyRoot, .major, nil)
        }
    }

    private static func safeScaleOctave(root: PitchClass, preferred: Int) -> Int {
        let topMidi = Note(pitchClass: root, octave: preferred).midiNumber + 12
        if topMidi > allowedMidiRange.upperBound {
            return preferred - 1
        }
        let bottomMidi = Note(pitchClass: root, octave: preferred).midiNumber
        if bottomMidi < allowedMidiRange.lowerBound {
            return preferred + 1
        }
        return preferred
    }

    private static func safeChordOctave(root: PitchClass, quality: ChordQuality, preferred: Int) -> Int {
        let topOffset = quality.intervals.max() ?? 7
        let topMidi = Note(pitchClass: root, octave: preferred).midiNumber + topOffset
        if topMidi > allowedMidiRange.upperBound {
            return preferred - 1
        }
        let bottomMidi = Note(pitchClass: root, octave: preferred).midiNumber
        if bottomMidi < allowedMidiRange.lowerBound {
            return preferred + 1
        }
        return preferred
    }

    private static func keySignature(for root: PitchClass, scaleType: ScaleType) -> KeySignatureSpec {
        if scaleType == .major {
            switch root {
            case .g: return .gMajor
            case .d: return .dMajor
            case .a: return .aMajor
            case .f: return .fMajor
            case .aSharp: return .bbMajor
            case .dSharp: return .ebMajor
            default: return .cMajor
            }
        }
        return .cMajor
    }

    private static func rhythmValue(forBeats beats: Double) -> RhythmValue {
        if beats >= 4.0 { return .whole }
        if beats >= 2.0 { return .half }
        if beats >= 1.0 { return .quarter }
        return .eighth
    }
}
