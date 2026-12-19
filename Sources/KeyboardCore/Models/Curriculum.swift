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
    public static let fMajor = KeySignatureSpec(accidentals: -1, label: "F Major (1b - Bb)")
    public static let bbMajor = KeySignatureSpec(accidentals: -2, label: "Bb Major (2b - Bb, Eb)")
    public static let ebMajor = KeySignatureSpec(accidentals: -3, label: "Eb Major (3b - Bb, Eb, Ab)")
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
}
