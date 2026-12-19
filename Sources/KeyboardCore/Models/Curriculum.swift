import Foundation

/// Meter signature for drills and metronome accentuation.
public enum TimeSignature: String, CaseIterable, Codable, Sendable, Hashable {
    case fourFour
    case threeFour
    case twoFour
    case sixEight

    /// Click pulses per bar (`4`, `3`, `2`, or `6`).
    public var beatsPerBar: Int {
        switch self {
        case .fourFour: return 4
        case .threeFour: return 3
        case .twoFour: return 2
        case .sixEight: return 6
        }
    }

    /// Lower time-signature denominator (`4` or `8`).
    public var beatUnit: Int {
        switch self {
        case .fourFour, .threeFour, .twoFour: return 4
        case .sixEight: return 8
        }
    }

    /// Optional 1-indexed secondary accent beat (`4` for `6/8`, `nil` otherwise).
    public var secondaryAccentBeat: Int? {
        switch self {
        case .sixEight: return 4
        case .fourFour, .threeFour, .twoFour: return nil
        }
    }

    /// Display string (`"4/4"`, `"3/4"`, `"2/4"`, `"6/8"`).
    public var label: String {
        switch self {
        case .fourFour: return "4/4"
        case .threeFour: return "3/4"
        case .twoFour: return "2/4"
        case .sixEight: return "6/8"
        }
    }
}

/// Target hand assignment for an exercise.
public enum HandAssignment: String, CaseIterable, Codable, Sendable, Hashable {
    case right
    case left
    case both
    case contrary
    case either

    public var displayName: String {
        switch self {
        case .right: return "Right Hand"
        case .left: return "Left Hand"
        case .both: return "Hands Together"
        case .contrary: return "Contrary Motion"
        case .either: return "Either Hand"
        }
    }
}

/// Musical staff clef rendered for sight-reading prompts.
public enum StaffClef: String, CaseIterable, Codable, Sendable, Hashable {
    case treble
    case bass
    case grand
}

/// Key signature specification (`accidentals > 0` = sharps, `< 0` = flats, `0` = natural).
public struct KeySignatureSpec: Codable, Sendable, Hashable {
    public let accidentals: Int
    public let label: String

    public init(accidentals: Int, label: String) {
        self.accidentals = accidentals
        self.label = label
    }

    public static let cMajor = KeySignatureSpec(accidentals: 0, label: "C Major / A Minor (0)")
    public static let gMajor = KeySignatureSpec(accidentals: 1, label: "G Major (1# - F#)")
    public static let dMajor = KeySignatureSpec(accidentals: 2, label: "D Major (2# - F#, C#)")
    public static let aMajor = KeySignatureSpec(accidentals: 3, label: "A Major (3# - F#, C#, G#)")
    public static let eMajor = KeySignatureSpec(accidentals: 4, label: "E Major (4# - F#, C#, G#, D#)")
    public static let bMajor = KeySignatureSpec(accidentals: 5, label: "B Major (5#)")
    public static let fSharpMajor = KeySignatureSpec(accidentals: 6, label: "F# Major (6#)")
    public static let fMajor = KeySignatureSpec(accidentals: -1, label: "F Major (1b - Bb)")
    public static let bbMajor = KeySignatureSpec(accidentals: -2, label: "Bb Major (2b - Bb, Eb)")
    public static let ebMajor = KeySignatureSpec(accidentals: -3, label: "Eb Major (3b - Bb, Eb, Ab)")
    public static let abMajor = KeySignatureSpec(accidentals: -4, label: "Ab Major (4b)")
    public static let dbMajor = KeySignatureSpec(accidentals: -5, label: "Db Major (5b)")
    public static let gbMajor = KeySignatureSpec(accidentals: -6, label: "Gb Major (6b)")

    /// Major tonic pitch class corresponding to this key signature's accidental count.
    public var majorRoot: PitchClass {
        let semitones = ((accidentals * 7) % 12 + 12) % 12
        return PitchClass(midiNote: semitones)
    }

    /// Returns the conventional key signature for a major tonic pitch class.
    public static func forMajorKey(_ root: PitchClass, preferFlats: Bool? = nil) -> KeySignatureSpec {
        let useFlats = preferFlats ?? root.prefersFlatsInMajorKey
        switch root {
        case .c: return .cMajor
        case .g: return .gMajor
        case .d: return .dMajor
        case .a: return .aMajor
        case .e: return .eMajor
        case .b: return .bMajor
        case .fSharp: return useFlats ? .gbMajor : .fSharpMajor
        case .cSharp: return useFlats ? .dbMajor : KeySignatureSpec(accidentals: 7, label: "C# Major (7#)")
        case .gSharp: return .abMajor
        case .dSharp: return .ebMajor
        case .aSharp: return .bbMajor
        case .f: return .fMajor
        }
    }

    /// Returns this key signature transposed by `semitones`.
    public func transposed(by semitones: Int, preferFlats: Bool? = nil) -> KeySignatureSpec {
        let newRoot = majorRoot.transposed(by: semitones)
        return KeySignatureSpec.forMajorKey(newRoot, preferFlats: preferFlats)
    }
}

/// Rhythmic duration value for sight-reading prompts.
public enum RhythmValue: String, CaseIterable, Codable, Sendable, Hashable {
    case whole
    case half
    case quarter
    case eighth

    /// Duration in quarter-note beats.
    public var beats: Double {
        switch self {
        case .whole: return 4.0
        case .half: return 2.0
        case .quarter: return 1.0
        case .eighth: return 0.5
        }
    }

    public var displayName: String {
        switch self {
        case .whole: return "Whole"
        case .half: return "Half"
        case .quarter: return "Quarter"
        case .eighth: return "Eighth"
        }
    }
}

/// Staff notation payload attached to a `DrillStep`.
public struct StaffPrompt: Codable, Sendable, Hashable {
    public let clef: StaffClef
    public let keySignature: KeySignatureSpec
    public let treblePitches: [SpelledPitch]
    public let bassPitches: [SpelledPitch]
    public let rhythmValue: RhythmValue
    public let isRest: Bool

    public init(
        clef: StaffClef,
        keySignature: KeySignatureSpec = .cMajor,
        treblePitches: [SpelledPitch] = [],
        bassPitches: [SpelledPitch] = [],
        rhythmValue: RhythmValue = .quarter,
        isRest: Bool = false
    ) {
        self.clef = clef
        self.keySignature = keySignature
        self.treblePitches = treblePitches
        self.bassPitches = bassPitches
        self.rhythmValue = rhythmValue
        self.isRest = isRest
    }
}

/// Pitch evaluation strategy for a drill step.
public enum MatchingMode: Codable, Sendable, Hashable {
    case exactMidi
    case pitchClassSet
    case voicedChordWithBass
    case tightRegisterWindow(centerMidi: Int, maxRadius: Int)
}

/// Generator template identifier for curriculum exercises.
public enum ExerciseVariationKind: String, CaseIterable, Codable, Sendable, Hashable {
    case scaleAscendingDescending
    case scaleContraryMotion
    case scaleHandsTogether
    case tieredShapeTriads
    case majorMinorRapidToggle
    case diatonicTriads
    case diminishedAndSuspended
    case triadInversions
    case voiceLeadingProgression
    case twoHandComping
    case slashBassProgression
    case syncopatedComping
    case balladArpeggioComping
    case melodyOverChords
    case songArrangement
    case seventhChordsAndShells
    case iiVIProgression
    case brokenChordsAndArpeggios
    case staffLandmarks
    case staffIntervals
    case staffRhythmAndKeySig
    case sightReadingMelody
    case grandStaffSightReading
}

/// A single rhythmic/harmonic hit inside a `SongMeasure` pairing optional left-hand
/// accompaniment notes with right-hand melody notes.
public struct SongHit: Codable, Sendable, Hashable {
    public let beatInBar: Double
    public let durationBeats: Double
    public let lhNotes: [Int]
    public let rhNotes: [Int]
    public let fingeringHint: [Int: Int]

    public init(
        beatInBar: Double,
        durationBeats: Double = 1.0,
        lhNotes: [Int] = [],
        rhNotes: [Int] = [],
        fingeringHint: [Int: Int] = [:]
    ) {
        self.beatInBar = beatInBar
        self.durationBeats = durationBeats
        self.lhNotes = lhNotes
        self.rhNotes = rhNotes
        self.fingeringHint = fingeringHint
    }
}

/// One bar of a chord-and-melody song arrangement.
public struct SongMeasure: Codable, Sendable, Hashable {
    public let chordLabel: String
    public let chordSymbol: ChordSymbol
    public let hits: [SongHit]

    public init(chordLabel: String, chordSymbol: ChordSymbol, hits: [SongHit]) {
        self.chordLabel = chordLabel
        self.chordSymbol = chordSymbol
        self.hits = hits
    }
}

/// Declarative specification of a playable exercise inside a `Lesson`.
public struct ExerciseSpec: Identifiable, Codable, Sendable, Hashable {
    public let id: String
    public let title: String
    public let hand: HandAssignment
    public let kind: ExerciseVariationKind
    public let matchingMode: MatchingMode
    public let repetitions: Int
    public let beatsPerStep: Double
    public let recommendedStartBpm: Int
    public let targetBpm: Int
    public let timeSignature: TimeSignature

    // Variation parameters
    public let scaleRoot: PitchClass?
    public let scaleType: ScaleType?
    public let secondaryScaleRoot: PitchClass?
    public let chordRoots: [PitchClass]
    public let chordQualities: [ChordQuality]
    public let progressionRomanNumerals: [String]
    public let keySignature: KeySignatureSpec?
    public let clef: StaffClef?
    public let octave: Int
    public let tier: Int
    public let preferFlats: Bool
    public let songMeasures: [SongMeasure]
    public let instructions: String?

    public init(
        id: String,
        title: String,
        hand: HandAssignment,
        kind: ExerciseVariationKind,
        matchingMode: MatchingMode = .exactMidi,
        repetitions: Int = 1,
        beatsPerStep: Double = 1.0,
        recommendedStartBpm: Int = 60,
        targetBpm: Int = 80,
        timeSignature: TimeSignature = .fourFour,
        scaleRoot: PitchClass? = nil,
        scaleType: ScaleType? = nil,
        secondaryScaleRoot: PitchClass? = nil,
        chordRoots: [PitchClass] = [],
        chordQualities: [ChordQuality] = [],
        progressionRomanNumerals: [String] = [],
        keySignature: KeySignatureSpec? = nil,
        clef: StaffClef? = nil,
        octave: Int = 4,
        tier: Int = 1,
        preferFlats: Bool = false,
        songMeasures: [SongMeasure] = [],
        instructions: String? = nil
    ) {
        self.id = id
        self.title = title
        self.hand = hand
        self.kind = kind
        self.matchingMode = matchingMode
        self.repetitions = repetitions
        self.beatsPerStep = beatsPerStep
        self.recommendedStartBpm = recommendedStartBpm
        self.targetBpm = targetBpm
        self.timeSignature = timeSignature
        self.scaleRoot = scaleRoot
        self.scaleType = scaleType
        self.secondaryScaleRoot = secondaryScaleRoot
        self.chordRoots = chordRoots
        self.chordQualities = chordQualities
        self.progressionRomanNumerals = progressionRomanNumerals
        self.keySignature = keySignature
        self.clef = clef
        self.octave = octave
        self.tier = tier
        self.preferFlats = preferFlats
        self.songMeasures = songMeasures
        self.instructions = instructions
    }
}

/// Interactive mini-keyboard illustration and audio preview payload in a theory card.
public struct KeyboardDiagram: Codable, Sendable, Hashable {
    public let highlightedMidiNotes: [Int]
    public let labeledNotes: [Int: String]
    public let previewNotes: [Int]
    public let previewStepDurationSeconds: Double
    public let playSimultaneously: Bool

    public init(
        highlightedMidiNotes: [Int],
        labeledNotes: [Int: String] = [:],
        previewNotes: [Int]? = nil,
        previewStepDurationSeconds: Double = 0.45,
        playSimultaneously: Bool = false
    ) {
        self.highlightedMidiNotes = highlightedMidiNotes
        self.labeledNotes = labeledNotes
        self.previewNotes = previewNotes ?? highlightedMidiNotes
        self.previewStepDurationSeconds = previewStepDurationSeconds
        self.playSimultaneously = playSimultaneously
    }
}

/// Visual staff-notation example embedded inside a theory section.
public struct StaffDiagramItem: Identifiable, Codable, Sendable, Hashable {
    public let id: String
    public let label: String
    public let caption: String?
    public let prompt: StaffPrompt

    public init(
        id: String,
        label: String,
        caption: String? = nil,
        prompt: StaffPrompt
    ) {
        self.id = id
        self.label = label
        self.caption = caption
        self.prompt = prompt
    }
}

/// Educational theory explanation section within a `Lesson`.
public struct TheorySection: Identifiable, Codable, Sendable, Hashable {
    public let id: String
    public let title: String
    public let body: String
    public let tip: String?
    public let keyTakeaways: [String]
    public let diagram: KeyboardDiagram?
    public let staffDiagrams: [StaffDiagramItem]

    public init(
        id: String = UUID().uuidString,
        title: String,
        body: String,
        tip: String? = nil,
        keyTakeaways: [String] = [],
        diagram: KeyboardDiagram? = nil,
        staffDiagrams: [StaffDiagramItem] = []
    ) {
        self.id = id
        self.title = title
        self.body = body
        self.tip = tip
        self.keyTakeaways = keyTakeaways
        self.diagram = diagram
        self.staffDiagrams = staffDiagrams
    }
}

/// A curriculum lesson containing theory cards and one or more practice exercises.
public struct Lesson: Identifiable, Codable, Sendable, Hashable {
    public let id: String
    public let moduleId: String
    public let index: Int
    public let title: String
    public let summary: String
    public let theorySections: [TheorySection]
    public let exercises: [ExerciseSpec]
    public let passThreshold: Double
    public let isAttackTimingNotice: Bool

    public init(
        id: String,
        moduleId: String,
        index: Int,
        title: String,
        summary: String,
        theorySections: [TheorySection],
        exercises: [ExerciseSpec],
        passThreshold: Double = 85.0,
        isAttackTimingNotice: Bool = false
    ) {
        self.id = id
        self.moduleId = moduleId
        self.index = index
        self.title = title
        self.summary = summary
        self.theorySections = theorySections
        self.exercises = exercises
        self.passThreshold = passThreshold
        self.isAttackTimingNotice = isAttackTimingNotice
    }
}

/// Top-level curriculum module grouping related lessons.
public struct Module: Identifiable, Codable, Sendable, Hashable {
    public let id: String
    public let index: Int
    public let title: String
    public let subtitle: String
    public let isEntryTrack: Bool
    public let prerequisiteModuleId: String?
    public let lessons: [Lesson]

    public init(
        id: String,
        index: Int,
        title: String,
        subtitle: String,
        isEntryTrack: Bool,
        prerequisiteModuleId: String? = nil,
        lessons: [Lesson]
    ) {
        self.id = id
        self.index = index
        self.title = title
        self.subtitle = subtitle
        self.isEntryTrack = isEntryTrack
        self.prerequisiteModuleId = prerequisiteModuleId
        self.lessons = lessons
    }
}

/// Hand-split play-along mode for two-hand drills.
public enum HandPracticeMode: String, CaseIterable, Codable, Sendable, Hashable {
    case bothHands
    case rightWithAutoLH
    case leftWithAutoRH

    public var displayName: String {
        switch self {
        case .bothHands: return "Both"
        case .rightWithAutoLH: return "RH + Auto-LH"
        case .leftWithAutoRH: return "LH + Auto-RH"
        }
    }
}

/// Single expected musical event (note, chord, interval, or rest) inside a generated `DrillSequence`.
public struct DrillStep: Identifiable, Codable, Sendable, Hashable {
    public let id: UUID
    public let index: Int
    public let beatOffset: Double
    public let durationBeats: Double
    public let expectedSpelledPitches: [SpelledPitch]
    public let expectedMidiNotes: Set<Int>
    public let expectedPitchClasses: Set<PitchClass>
    public let leftHandNotes: Set<Int>
    public let rightHandNotes: Set<Int>
    public let requiredBass: PitchClass?
    public let matchingMode: MatchingMode
    public let label: String
    public let sublabel: String?
    public let fingeringHint: [Int: Int]
    public let staffPrompt: StaffPrompt?
    public let isRest: Bool

    public init(
        id: UUID = UUID(),
        index: Int,
        beatOffset: Double,
        durationBeats: Double,
        expectedSpelledPitches: [SpelledPitch],
        expectedMidiNotes: Set<Int>,
        expectedPitchClasses: Set<PitchClass>,
        leftHandNotes: Set<Int> = [],
        rightHandNotes: Set<Int> = [],
        requiredBass: PitchClass? = nil,
        matchingMode: MatchingMode,
        label: String,
        sublabel: String? = nil,
        fingeringHint: [Int: Int] = [:],
        staffPrompt: StaffPrompt? = nil,
        isRest: Bool = false
    ) {
        self.id = id
        self.index = index
        self.beatOffset = beatOffset
        self.durationBeats = durationBeats
        self.expectedSpelledPitches = expectedSpelledPitches
        self.expectedMidiNotes = expectedMidiNotes
        self.expectedPitchClasses = expectedPitchClasses
        self.leftHandNotes = leftHandNotes
        self.rightHandNotes = rightHandNotes
        self.requiredBass = requiredBass
        self.matchingMode = matchingMode
        self.label = label
        self.sublabel = sublabel
        self.fingeringHint = fingeringHint
        self.staffPrompt = staffPrompt
        self.isRest = isRest
    }

    /// Returns the notes the player must strike and the notes played automatically by the synth for `mode`.
    public func splitNotes(for mode: HandPracticeMode) -> (player: Set<Int>, auto: Set<Int>) {
        guard !leftHandNotes.isEmpty || !rightHandNotes.isEmpty else {
            return (expectedMidiNotes, [])
        }
        switch mode {
        case .bothHands:
            return (expectedMidiNotes, [])
        case .rightWithAutoLH:
            return (rightHandNotes, leftHandNotes)
        case .leftWithAutoRH:
            return (leftHandNotes, rightHandNotes)
        }
    }
}

/// Complete playable sequence of `DrillStep`s generated from an `ExerciseSpec`.
public struct DrillSequence: Codable, Sendable, Hashable {
    public let lessonId: String
    public let exerciseId: String
    public let title: String
    public let steps: [DrillStep]
    public let totalBeats: Double
    public let timeSignature: TimeSignature
    public let recommendedStartBpm: Int
    public let targetBpm: Int

    public init(
        lessonId: String,
        exerciseId: String,
        title: String,
        steps: [DrillStep],
        totalBeats: Double,
        timeSignature: TimeSignature,
        recommendedStartBpm: Int,
        targetBpm: Int
    ) {
        self.lessonId = lessonId
        self.exerciseId = exerciseId
        self.title = title
        self.steps = steps
        self.totalBeats = totalBeats
        self.timeSignature = timeSignature
        self.recommendedStartBpm = recommendedStartBpm
        self.targetBpm = targetBpm
    }

    /// True when the sequence contains both left-hand and right-hand notes (eligible for Hands-Split Play-Along).
    public var hasTwoHands: Bool {
        steps.contains { !$0.leftHandNotes.isEmpty } && steps.contains { !$0.rightHandNotes.isEmpty }
    }

    /// Number of 1-indexed bars spanned by this sequence.
    public var barCount: Int {
        let bpb = Double(max(1, timeSignature.beatsPerBar))
        return max(1, Int(ceil((totalBeats - 1e-6) / bpb)))
    }

    /// Returns a sub-sequence restricted to the given 1-indexed bar range, rebased to beat `0.0`.
    public func sliced(bars: ClosedRange<Int>) -> DrillSequence {
        let maxBar = barCount
        let clampedLow = min(max(1, bars.lowerBound), maxBar)
        let clampedHigh = min(max(clampedLow, bars.upperBound), maxBar)
        if clampedLow == 1 && clampedHigh == maxBar {
            return self
        }

        let bpb = Double(max(1, timeSignature.beatsPerBar))
        let startBeat = Double(clampedLow - 1) * bpb
        let endBeat = Double(clampedHigh) * bpb

        let filtered = steps.filter { $0.beatOffset >= startBeat - 1e-6 && $0.beatOffset < endBeat - 1e-6 }
        guard !filtered.isEmpty else { return self }

        let rebased = filtered.enumerated().map { idx, step in
            DrillStep(
                index: idx,
                beatOffset: max(0.0, step.beatOffset - startBeat),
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
        }
        let newTotal = rebased.last.map { $0.beatOffset + $0.durationBeats } ?? 0.0
        return DrillSequence(
            lessonId: lessonId,
            exerciseId: exerciseId,
            title: clampedLow == clampedHigh ? "\(title) (Bar \(clampedLow))" : "\(title) (Bars \(clampedLow)–\(clampedHigh))",
            steps: rebased,
            totalBeats: newTotal,
            timeSignature: timeSignature,
            recommendedStartBpm: recommendedStartBpm,
            targetBpm: targetBpm
        )
    }

    /// Transposes every step in this sequence by `semitones` (clamped to `-6...6`), respelling
    /// `SpelledPitch` values and musical labels for the target key while folding all MIDI notes
    /// strictly inside `range` (default: 49-key `C2–C6`, MIDI `36...84`) and preserving LH/RH separation.
    public func transposed(
        by rawSemitones: Int,
        targetKey: PitchClass? = nil,
        preferFlats: Bool? = nil,
        range: ClosedRange<Int> = KeyboardRange.keys49.midiRange
    ) -> DrillSequence {
        let semitones = min(max(rawSemitones, -6), 6)
        guard semitones != 0 || preferFlats != nil || targetKey != nil else { return self }

        let resolvedKeyRoot: PitchClass? = targetKey
            ?? steps.compactMap { $0.staffPrompt?.keySignature.majorRoot }.first?.transposed(by: semitones)
            ?? steps.first?.expectedSpelledPitches.first?.pitchClass.transposed(by: semitones)
            ?? steps.first?.expectedMidiNotes.min().map { PitchClass(midiNote: $0 + semitones) }

        let resolvedPreferFlats: Bool = preferFlats
            ?? resolvedKeyRoot?.prefersFlatsInMajorKey
            ?? false

        let mappedSteps = steps.map { step -> DrillStep in
            let transposedKeySig = step.staffPrompt?.keySignature.transposed(
                by: semitones,
                preferFlats: preferFlats
            )

            if step.isRest {
                let updatedPrompt = step.staffPrompt.map { prompt in
                    StaffPrompt(
                        clef: prompt.clef,
                        keySignature: transposedKeySig ?? prompt.keySignature,
                        treblePitches: [],
                        bassPitches: [],
                        rhythmValue: prompt.rhythmValue,
                        isRest: true
                    )
                }
                return DrillStep(
                    id: step.id,
                    index: step.index,
                    beatOffset: step.beatOffset,
                    durationBeats: step.durationBeats,
                    expectedSpelledPitches: [],
                    expectedMidiNotes: [],
                    expectedPitchClasses: [],
                    leftHandNotes: [],
                    rightHandNotes: [],
                    requiredBass: nil,
                    matchingMode: step.matchingMode,
                    label: step.label,
                    sublabel: step.sublabel,
                    fingeringHint: [:],
                    staffPrompt: updatedPrompt,
                    isRest: true
                )
            }

            var midiMap: [Int: Int] = [:]
            let newLH: Set<Int>
            let newRH: Set<Int>
            let newExpectedMidi: Set<Int>

            if !step.leftHandNotes.isEmpty || !step.rightHandNotes.isEmpty {
                var lhShifted = Self.shiftGroupIntoRange(step.leftHandNotes, by: semitones, range: range)
                var rhShifted = Self.shiftGroupIntoRange(step.rightHandNotes, by: semitones, range: range)

                // Keep bass below treble where room allows inside the 49-key range.
                if let maxLH = lhShifted.values.max(), let minRH = rhShifted.values.min(), maxLH >= minRH {
                    if let minLH = lhShifted.values.min(), minLH - 12 >= range.lowerBound {
                        lhShifted = lhShifted.mapValues { $0 - 12 }
                    } else if let maxRH = rhShifted.values.max(), maxRH + 12 <= range.upperBound {
                        rhShifted = rhShifted.mapValues { $0 + 12 }
                    }
                }

                for (orig, mapped) in lhShifted { midiMap[orig] = mapped }
                for (orig, mapped) in rhShifted { midiMap[orig] = mapped }
                newLH = Set(lhShifted.values)
                newRH = Set(rhShifted.values)

                let unassigned = step.expectedMidiNotes.subtracting(step.leftHandNotes).subtracting(step.rightHandNotes)
                let extraShifted = Self.shiftGroupIntoRange(unassigned, by: semitones, range: range)
                for (orig, mapped) in extraShifted { midiMap[orig] = mapped }
                newExpectedMidi = Set(step.expectedMidiNotes.compactMap { midiMap[$0] })
            } else {
                let shifted = Self.shiftGroupIntoRange(step.expectedMidiNotes, by: semitones, range: range)
                midiMap = shifted
                newLH = []
                newRH = []
                newExpectedMidi = Set(shifted.values)
            }

            let newPCs = Set(newExpectedMidi.map { PitchClass(midiNote: $0) })

            let newSpelled: [SpelledPitch] = step.expectedSpelledPitches.map { pitch in
                let targetMidi = midiMap[pitch.midiNote]
                    ?? Note.foldedToRange(pitch.midiNote + semitones, in: range)
                return SpelledPitch(midiNote: targetMidi, preferFlats: resolvedPreferFlats)
            }

            var newFingering: [Int: Int] = [:]
            for (origNote, finger) in step.fingeringHint.sorted(by: { $0.key < $1.key }) {
                let mapped = midiMap[origNote] ?? Note.foldedToRange(origNote + semitones, in: range)
                if newFingering[mapped] == nil {
                    newFingering[mapped] = finger
                }
            }

            let newStaffPrompt: StaffPrompt? = step.staffPrompt.map { prompt in
                let mapPitch: (SpelledPitch) -> SpelledPitch = { pitch in
                    let targetMidi = midiMap[pitch.midiNote]
                        ?? Note.foldedToRange(pitch.midiNote + semitones, in: range)
                    return SpelledPitch(midiNote: targetMidi, preferFlats: resolvedPreferFlats)
                }
                return StaffPrompt(
                    clef: prompt.clef,
                    keySignature: transposedKeySig ?? prompt.keySignature,
                    treblePitches: prompt.treblePitches.map(mapPitch),
                    bassPitches: prompt.bassPitches.map(mapPitch),
                    rhythmValue: prompt.rhythmValue,
                    isRest: prompt.isRest
                )
            }

            let newMatchingMode: MatchingMode
            switch step.matchingMode {
            case .tightRegisterWindow(let centerMidi, let maxRadius):
                newMatchingMode = .tightRegisterWindow(
                    centerMidi: Note.foldedToRange(centerMidi + semitones, in: range),
                    maxRadius: maxRadius
                )
            default:
                newMatchingMode = step.matchingMode
            }

            let newLabel: String
            if semitones == 0 {
                newLabel = step.label
            } else if step.expectedSpelledPitches.count == 1,
                      newSpelled.count == 1,
                      step.label == step.expectedSpelledPitches[0].displayName {
                newLabel = newSpelled[0].displayName
            } else {
                newLabel = Self.transposeMusicLabel(step.label, by: semitones, preferFlats: resolvedPreferFlats)
            }

            return DrillStep(
                id: step.id,
                index: step.index,
                beatOffset: step.beatOffset,
                durationBeats: step.durationBeats,
                expectedSpelledPitches: newSpelled,
                expectedMidiNotes: newExpectedMidi,
                expectedPitchClasses: newPCs,
                leftHandNotes: newLH,
                rightHandNotes: newRH,
                requiredBass: step.requiredBass?.transposed(by: semitones),
                matchingMode: newMatchingMode,
                label: newLabel,
                sublabel: step.sublabel,
                fingeringHint: newFingering,
                staffPrompt: newStaffPrompt,
                isRest: false
            )
        }

        return DrillSequence(
            lessonId: lessonId,
            exerciseId: exerciseId,
            title: title,
            steps: mappedSteps,
            totalBeats: totalBeats,
            timeSignature: timeSignature,
            recommendedStartBpm: recommendedStartBpm,
            targetBpm: targetBpm
        )
    }

    private static func shiftGroupIntoRange(
        _ notes: Set<Int>,
        by semitones: Int,
        range: ClosedRange<Int>
    ) -> [Int: Int] {
        guard !notes.isEmpty else { return [:] }
        let rawPairs = notes.map { ($0, $0 + semitones) }
        guard let minRaw = rawPairs.map(\.1).min(),
              let maxRaw = rawPairs.map(\.1).max() else {
            return [:]
        }

        var uniformOctaveShift = 0
        if minRaw < range.lowerBound && maxRaw + 12 <= range.upperBound {
            uniformOctaveShift = 12
        } else if maxRaw > range.upperBound && minRaw - 12 >= range.lowerBound {
            uniformOctaveShift = -12
        }

        var result: [Int: Int] = [:]
        for (orig, raw) in rawPairs {
            result[orig] = Note.foldedToRange(raw + uniformOctaveShift, in: range)
        }
        return result
    }

    /// Transposes pitch/chord tokens inside a step label (e.g., `"Cmaj7"`, `"Dm7/F"`, `"C4 • E4"`)
    /// without altering plain words like `"Rest"` or Roman numerals like `"ii7"`.
    public static func transposeMusicLabel(
        _ label: String,
        by semitones: Int,
        preferFlats: Bool
    ) -> String {
        guard semitones != 0 else { return label }
        let validSuffixes: Set<String> = [
            "", "m", "min", "maj", "dim", "aug", "sus2", "sus4",
            "7", "maj7", "m7", "min7", "dim7", "m7b5", "add9", "6", "m6"
        ]

        func transposeToken(_ raw: String) -> String {
            let trimmed = raw.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { return raw }

            // Handle slash chords like "Dm7/F"
            if let slashIdx = trimmed.firstIndex(of: "/") {
                let left = String(trimmed[..<slashIdx])
                let right = String(trimmed[trimmed.index(after: slashIdx)...])
                if let (bassPC, bassRest) = PitchClass.parsePrefix(Substring(right)),
                   bassRest.isEmpty {
                    let newLeft = transposeToken(left)
                    if newLeft != left {
                        let newBass = bassPC.transposed(by: semitones).displayName(preferFlats: preferFlats)
                        return "\(newLeft)/\(newBass)"
                    }
                }
            }

            guard let (pc, rest) = PitchClass.parsePrefix(Substring(trimmed)) else {
                return raw
            }
            let suffix = String(rest)
            if !suffix.isEmpty, suffix.allSatisfy(\.isNumber), let octave = Int(suffix) {
                let rawOct = pc.rawValue + semitones
                let octCarry = rawOct >= 12 ? 1 : (rawOct < 0 ? -1 : 0)
                let newRoot = pc.transposed(by: semitones).displayName(preferFlats: preferFlats)
                return "\(newRoot)\(octave + octCarry)"
            }
            guard validSuffixes.contains(suffix) else {
                return raw
            }

            let newRoot = pc.transposed(by: semitones).displayName(preferFlats: preferFlats)
            return "\(newRoot)\(suffix)"
        }

        // Preserve common separators used across drill generators.
        let separators = [" • ", " → ", " - "]
        for sep in separators where label.contains(sep) {
            return label
                .components(separatedBy: sep)
                .map(transposeToken)
                .joined(separator: sep)
        }
        return transposeToken(label)
    }
}
