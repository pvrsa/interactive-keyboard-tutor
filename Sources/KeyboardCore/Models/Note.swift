import Foundation

/// Diatonic note letter names C through B.
public enum NoteLetter: Int, CaseIterable, Codable, Sendable, Hashable, Comparable {
    case c = 0
    case d = 1
    case e = 2
    case f = 3
    case g = 4
    case a = 5
    case b = 6

    /// Zero-based diatonic index within an octave (`c = 0 ... b = 6`).
    public var diatonicIndex: Int { rawValue }

    /// Natural semitone offset above C (`c = 0, d = 2, e = 4, f = 5, g = 7, a = 9, b = 11`).
    public var baseSemitone: Int {
        switch self {
        case .c: return 0
        case .d: return 2
        case .e: return 4
        case .f: return 5
        case .g: return 7
        case .a: return 9
        case .b: return 11
        }
    }

    /// Uppercase letter symbol (`"C"` ... `"B"`).
    public var letterName: String {
        switch self {
        case .c: return "C"
        case .d: return "D"
        case .e: return "E"
        case .f: return "F"
        case .g: return "G"
        case .a: return "A"
        case .b: return "B"
        }
    }

    public static func < (lhs: NoteLetter, rhs: NoteLetter) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// Musical accidentals applied to a `NoteLetter`.
public enum Accidental: Int, CaseIterable, Codable, Sendable, Hashable {
    case doubleFlat = -2
    case flat = -1
    case natural = 0
    case sharp = 1
    case doubleSharp = 2

    /// Semitone displacement applied by this accidental.
    public var semitoneOffset: Int { rawValue }

    /// ASCII display symbol (`""`, `"#"`, `"b"`, `"x"`, `"bb"`).
    public var symbol: String {
        switch self {
        case .natural: return ""
        case .sharp: return "#"
        case .flat: return "b"
        case .doubleSharp: return "x"
        case .doubleFlat: return "bb"
        }
    }

    /// Unicode music engraving symbol (`""`, `"♯"`, `"♭"`, `"𝄪"`, `"𝄫"`).
    public var unicodeSymbol: String {
        switch self {
        case .natural: return ""
        case .sharp: return "♯"
        case .flat: return "♭"
        case .doubleSharp: return "𝄪"
        case .doubleFlat: return "𝄫"
        }
    }
}

/// Twelve chromatic pitch classes (`C = 0` through `B = 11`).
public enum PitchClass: Int, CaseIterable, Codable, Sendable, Hashable, Comparable {
    case c = 0
    case cSharp = 1
    case d = 2
    case dSharp = 3
    case e = 4
    case f = 5
    case fSharp = 6
    case g = 7
    case gSharp = 8
    case a = 9
    case aSharp = 10
    case b = 11

    /// Initializes a pitch class from any MIDI note number using positive modulo 12.
    public init(midiNote: Int) {
        let normalized = ((midiNote % 12) + 12) % 12
        self = PitchClass(rawValue: normalized) ?? .c
    }

    /// Sharp-preferring name (`"C"`, `"C#"`, `"D"`, ...).
    public var sharpName: String {
        switch self {
        case .c: return "C"
        case .cSharp: return "C#"
        case .d: return "D"
        case .dSharp: return "D#"
        case .e: return "E"
        case .f: return "F"
        case .fSharp: return "F#"
        case .g: return "G"
        case .gSharp: return "G#"
        case .a: return "A"
        case .aSharp: return "A#"
        case .b: return "B"
        }
    }

    /// Flat-preferring name (`"C"`, `"Db"`, `"D"`, ...).
    public var flatName: String {
        switch self {
        case .c: return "C"
        case .cSharp: return "Db"
        case .d: return "D"
        case .dSharp: return "Eb"
        case .e: return "E"
        case .f: return "F"
        case .fSharp: return "Gb"
        case .g: return "G"
        case .gSharp: return "Ab"
        case .a: return "A"
        case .aSharp: return "Bb"
        case .b: return "B"
        }
    }

    /// Returns either `flatName` or `sharpName`.
    public func displayName(preferFlats: Bool = false) -> String {
        preferFlats ? flatName : sharpName
    }

    /// Whether this pitch class corresponds to a black piano key.
    public var isBlackKey: Bool {
        switch self {
        case .cSharp, .dSharp, .fSharp, .gSharp, .aSharp:
            return true
        case .c, .d, .e, .f, .g, .a, .b:
            return false
        }
    }

    /// Returns the pitch class transposed upward by `semitones`.
    public func transposed(by semitones: Int) -> PitchClass {
        PitchClass(midiNote: rawValue + semitones)
    }

    /// Upward semitone distance (`0...11`) from `self` to `other`.
    public func interval(to other: PitchClass) -> Int {
        ((other.rawValue - rawValue) + 12) % 12
    }

    /// Standard major-key flat preference (true for `F`, `Bb`, `Eb`, `Ab`, `Db`, `Gb`).
    public var prefersFlatsInMajorKey: Bool {
        switch self {
        case .f, .aSharp, .dSharp, .gSharp, .cSharp:
            return true
        case .c, .g, .d, .a, .e, .b, .fSharp:
            return false
        }
    }

    /// Parses a pitch-class prefix at the start of a token (e.g., `"C#"`, `"Bb"`, `"F"`),
    /// returning the parsed pitch class and remaining suffix.
    public static func parsePrefix(_ text: Substring) -> (pitchClass: PitchClass, rest: Substring)? {
        guard let first = text.first else { return nil }
        let base: Int
        switch first {
        case "C": base = 0
        case "D": base = 2
        case "E": base = 4
        case "F": base = 5
        case "G": base = 7
        case "A": base = 9
        case "B": base = 11
        default: return nil
        }

        var index = text.index(after: text.startIndex)
        var offset = 0
        if index < text.endIndex {
            switch text[index] {
            case "#", "♯":
                offset = 1
                index = text.index(after: index)
            case "b", "♭":
                offset = -1
                index = text.index(after: index)
            default:
                break
            }
        }
        return (PitchClass(midiNote: base + offset), text[index...])
    }

    public static func < (lhs: PitchClass, rhs: PitchClass) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// Enharmonically spelled musical pitch with letter, accidental, and scientific octave (Middle C = C4 = MIDI 60).
public struct SpelledPitch: Codable, Sendable, Hashable, Comparable {
    public let letter: NoteLetter
    public let accidental: Accidental
    public let octave: Int

    public init(letter: NoteLetter, accidental: Accidental = .natural, octave: Int) {
        self.letter = letter
        self.accidental = accidental
        self.octave = octave
    }

    /// Creates a spelled pitch from a MIDI note number using sharp or flat defaults.
    public init(midiNote: Int, preferFlats: Bool = false) {
        let pc = PitchClass(midiNote: midiNote)
        let oct = Note.octave(forMidiNote: midiNote)
        self.init(pitchClass: pc, octave: oct, preferFlats: preferFlats)
    }

    /// Creates a spelled pitch from a pitch class and octave.
    public init(pitchClass: PitchClass, octave: Int, preferFlats: Bool = false) {
        self.octave = octave
        switch pitchClass {
        case .c: (self.letter, self.accidental) = (.c, .natural)
        case .cSharp:
            (self.letter, self.accidental) = preferFlats ? (.d, .flat) : (.c, .sharp)
        case .d: (self.letter, self.accidental) = (.d, .natural)
        case .dSharp:
            (self.letter, self.accidental) = preferFlats ? (.e, .flat) : (.d, .sharp)
        case .e: (self.letter, self.accidental) = (.e, .natural)
        case .f: (self.letter, self.accidental) = (.f, .natural)
        case .fSharp:
            (self.letter, self.accidental) = preferFlats ? (.g, .flat) : (.f, .sharp)
        case .g: (self.letter, self.accidental) = (.g, .natural)
        case .gSharp:
            (self.letter, self.accidental) = preferFlats ? (.a, .flat) : (.g, .sharp)
        case .a: (self.letter, self.accidental) = (.a, .natural)
        case .aSharp:
            (self.letter, self.accidental) = preferFlats ? (.b, .flat) : (.a, .sharp)
        case .b: (self.letter, self.accidental) = (.b, .natural)
        }
    }

    /// MIDI note number (`C4 = 60`).
    public var midiNote: Int {
        (octave + 1) * 12 + letter.baseSemitone + accidental.semitoneOffset
    }

    /// Resolved chromatic pitch class.
    public var pitchClass: PitchClass {
        PitchClass(midiNote: midiNote)
    }

    /// Pitch name without octave (e.g. `"F#"`, `"Bb"`).
    public var noteName: String {
        "\(letter.letterName)\(accidental.symbol)"
    }

    /// Pitch name with octave (e.g. `"C4"`, `"F#4"`, `"Bb3"`).
    public var displayName: String {
        "\(letter.letterName)\(accidental.symbol)\(octave)"
    }

    /// Absolute diatonic step number used for staff line/space placement (`C4 = 28, E4 = 30`).
    public var diatonicNumber: Int {
        octave * 7 + letter.diatonicIndex
    }

    /// Returns a new pitch transposed by `semitones`, optionally folded into `range` by octaves
    /// and respelled using `preferFlats` for key-aware staff notation.
    public func transposed(
        by semitones: Int,
        preferFlats: Bool,
        in range: ClosedRange<Int>? = nil
    ) -> SpelledPitch {
        var target = midiNote + semitones
        if let range {
            target = Note.foldedToRange(target, in: range)
        }
        return SpelledPitch(midiNote: target, preferFlats: preferFlats)
    }

    public static func < (lhs: SpelledPitch, rhs: SpelledPitch) -> Bool {
        if lhs.midiNote != rhs.midiNote {
            return lhs.midiNote < rhs.midiNote
        }
        return lhs.diatonicNumber < rhs.diatonicNumber
    }
}

/// Concrete MIDI note value with pitch class, octave, name, and equal-temperament frequency.
public struct Note: Codable, Sendable, Hashable, Comparable, Identifiable {
    public let midiNumber: Int

    public var id: Int { midiNumber }

    public init(midiNumber: Int) {
        self.midiNumber = midiNumber
    }

    public init(pitchClass: PitchClass, octave: Int) {
        self.midiNumber = (octave + 1) * 12 + pitchClass.rawValue
    }

    /// Computes scientific pitch octave for any MIDI note (`C4 = 60 -> 4`).
    public static func octave(forMidiNote midiNote: Int) -> Int {
        let flooredDiv = midiNote >= 0 ? midiNote / 12 : (midiNote - 11) / 12
        return flooredDiv - 1
    }

    /// Folds a MIDI note by octaves (`±12`) into `range` (defaults to 49-key `C2–C6` / `36...84`).
    public static func foldedToRange(
        _ midiNote: Int,
        in range: ClosedRange<Int> = KeyboardRange.keys49.midiRange
    ) -> Int {
        var value = midiNote
        while value < range.lowerBound {
            value += 12
        }
        while value > range.upperBound {
            value -= 12
        }
        return value
    }

    public var pitchClass: PitchClass {
        PitchClass(midiNote: midiNumber)
    }

    public var octave: Int {
        Note.octave(forMidiNote: midiNumber)
    }

    public func name(preferFlats: Bool = false) -> String {
        "\(pitchClass.displayName(preferFlats: preferFlats))\(octave)"
    }

    /// Equal-temperament frequency in Hz (`A4 = MIDI 69 = 440 Hz`).
    public var frequencyHz: Double {
        440.0 * pow(2.0, Double(midiNumber - 69) / 12.0)
    }

    public static func < (lhs: Note, rhs: Note) -> Bool {
        lhs.midiNumber < rhs.midiNumber
    }
}

/// Supported physical MIDI keyboard key-count ranges.
public enum KeyboardRange: String, CaseIterable, Codable, Sendable, Hashable, Identifiable {
    case keys25
    case keys32
    case keys49
    case keys61
    case keys88

    public var id: String { rawValue }

    /// Default range (`49` keys: `C2` MIDI 36 to `C6` MIDI 84).
    public static let defaultRange: KeyboardRange = .keys49

    /// Lowest MIDI note on this keyboard range.
    public var lowestMidi: Int {
        switch self {
        case .keys25: return 48 // C3
        case .keys32: return 41 // F2
        case .keys49: return 36 // C2
        case .keys61: return 36 // C2
        case .keys88: return 21 // A0
        }
    }

    /// Highest MIDI note on this keyboard range.
    public var highestMidi: Int {
        switch self {
        case .keys25: return 72  // C5
        case .keys32: return 72  // C5
        case .keys49: return 84  // C6
        case .keys61: return 96  // C7
        case .keys88: return 108 // C8
        }
    }

    /// Inclusive MIDI note range.
    public var midiRange: ClosedRange<Int> {
        lowestMidi...highestMidi
    }

    /// Total key count (`25`, `32`, `49`, `61`, or `88`).
    public var keyCount: Int {
        highestMidi - lowestMidi + 1
    }

    /// Human-readable label for settings UI.
    public var displayName: String {
        switch self {
        case .keys25: return "25 Keys (C3–C5)"
        case .keys32: return "32 Keys (F2–C5)"
        case .keys49: return "49 Keys (C2–C6)"
        case .keys61: return "61 Keys (C2–C7)"
        case .keys88: return "88 Keys (A0–C8)"
        }
    }

    /// Returns `true` if `midi` falls within this keyboard range.
    public func contains(_ midi: Int) -> Bool {
        midiRange.contains(midi)
    }
}
