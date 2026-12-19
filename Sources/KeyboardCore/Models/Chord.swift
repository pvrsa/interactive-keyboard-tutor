import Foundation

/// Supported chord qualities including triads, seventh chords, and 3-note jazz shell voicings.
public enum ChordQuality: String, CaseIterable, Codable, Sendable, Hashable {
    case major
    case minor
    case diminished
    case augmented
    case sus2
    case sus4
    case major7
    case minor7
    case dominant7
    case halfDiminished7
    case diminished7
    case shellMajor7
    case shellMinor7
    case shellDominant7

    /// Semitone intervals above the chord root in root position.
    public var intervals: [Int] {
        switch self {
        case .major: return [0, 4, 7]
        case .minor: return [0, 3, 7]
        case .diminished: return [0, 3, 6]
        case .augmented: return [0, 4, 8]
        case .sus2: return [0, 2, 7]
        case .sus4: return [0, 5, 7]
        case .major7: return [0, 4, 7, 11]
        case .minor7: return [0, 3, 7, 10]
        case .dominant7: return [0, 4, 7, 10]
        case .halfDiminished7: return [0, 3, 6, 10]
        case .diminished7: return [0, 3, 6, 9]
        case .shellMajor7: return [0, 4, 11]
        case .shellMinor7: return [0, 3, 10]
        case .shellDominant7: return [0, 4, 10]
        }
    }

    /// Suffix appended to the root name (e.g., `""`, `"m"`, `"maj7"`, `"m7b5"`).
    public var symbolSuffix: String {
        switch self {
        case .major: return ""
        case .minor: return "m"
        case .diminished: return "dim"
        case .augmented: return "aug"
        case .sus2: return "sus2"
        case .sus4: return "sus4"
        case .major7: return "maj7"
        case .minor7: return "m7"
        case .dominant7: return "7"
        case .halfDiminished7: return "m7b5"
        case .diminished7: return "dim7"
        case .shellMajor7: return "maj7"
        case .shellMinor7: return "m7"
        case .shellDominant7: return "7"
        }
    }

    /// Human-readable quality name.
    public var displayName: String {
        switch self {
        case .major: return "Major"
        case .minor: return "Minor"
        case .diminished: return "Diminished"
        case .augmented: return "Augmented"
        case .sus2: return "Sus2"
        case .sus4: return "Sus4"
        case .major7: return "Major 7"
        case .minor7: return "Minor 7"
        case .dominant7: return "Dominant 7"
        case .halfDiminished7: return "Half-Diminished 7"
        case .diminished7: return "Diminished 7"
        case .shellMajor7: return "Major 7 (Shell)"
        case .shellMinor7: return "Minor 7 (Shell)"
        case .shellDominant7: return "Dominant 7 (Shell)"
        }
    }

    /// Whether this quality represents a 3-note jazz shell voicing (`1-3-7`, `1-b3-b7`, `1-3-b7`).
    public var isShell: Bool {
        switch self {
        case .shellMajor7, .shellMinor7, .shellDominant7:
            return true
        default:
            return false
        }
    }
}

/// Symbolic representation of a chord with optional slash-bass and inversion index.
public struct ChordSymbol: Codable, Sendable, Hashable {
    public let root: PitchClass
    public let quality: ChordQuality
    public let bass: PitchClass?
    public let inversion: Int?

    public init(
        root: PitchClass,
        quality: ChordQuality,
        bass: PitchClass? = nil,
        inversion: Int? = nil
    ) {
        self.root = root
        self.quality = quality
        self.bass = bass
        self.inversion = inversion
    }

    /// Pitch classes belonging to this chord (including `bass` if specified).
    public var pitchClasses: Set<PitchClass> {
        var pcs = Set(quality.intervals.map { root.transposed(by: $0) })
        if let bass {
            pcs.insert(bass)
        }
        return pcs
    }

    /// Generates voiced MIDI notes starting from `octave` (respecting `inversion` or `bass` when provided).
    public func midiNotes(inOctave octave: Int = 4) -> [Int] {
        let baseRoot = Note(pitchClass: root, octave: octave).midiNumber
        var notes = quality.intervals.map { baseRoot + $0 }

        if let inversion, inversion > 0, !notes.isEmpty {
            let steps = inversion % notes.count
            for idx in 0..<steps {
                notes[idx] += 12
            }
            return notes.sorted()
        }

        if let bass, bass != root {
            let chordPCs = quality.intervals.map { root.transposed(by: $0) }
            if let bassIndex = chordPCs.firstIndex(of: bass), bassIndex > 0 {
                for idx in 0..<bassIndex {
                    notes[idx] += 12
                }
                return notes.sorted()
            } else {
                var bassMidi = Note(pitchClass: bass, octave: octave - 1).midiNumber
                while bassMidi >= notes[0] {
                    bassMidi -= 12
                }
                return ([bassMidi] + notes).sorted()
            }
        }

        return notes
    }

    /// Formats the chord symbol (e.g., `"Cmaj7"`, `"Dm7/F"`, `"Bb7"`).
    public func displayName(preferFlats: Bool = false) -> String {
        let rootName = root.displayName(preferFlats: preferFlats)
        let base = "\(rootName)\(quality.symbolSuffix)"
        if let bass, bass != root {
            return "\(base)/\(bass.displayName(preferFlats: preferFlats))"
        }
        return base
    }
}

/// Real-time chord detection result from MIDI input.
public struct DetectedChord: Equatable, Sendable {
    public let symbol: ChordSymbol
    public let matchedMidiNotes: [Int]
    public let isShellVoicing: Bool

    public init(symbol: ChordSymbol, matchedMidiNotes: [Int], isShellVoicing: Bool) {
        self.symbol = symbol
        self.matchedMidiNotes = matchedMidiNotes.sorted()
        self.isShellVoicing = isShellVoicing
    }
}

/// Stateless real-time chord and interval detector using bass-weighted root scoring.
public enum ChordDetector: Sendable {
    private struct CandidateScore {
        let symbol: ChordSymbol
        let score: Int
        let isShell: Bool
    }

    /// Detects a chord from a set of sounding MIDI notes using bass-weighted root scoring.
    /// Requires at least 3 distinct pitch classes.
    public static func detect(from notes: Set<Int>) -> DetectedChord? {
        guard notes.count >= 3 else { return nil }
        let sorted = notes.sorted()
        let inputPCs = Set(sorted.map { PitchClass(midiNote: $0) })
        guard inputPCs.count >= 3 else { return nil }

        let bassPC = PitchClass(midiNote: sorted[0])
        var best: CandidateScore?

        for root in PitchClass.allCases {
            for quality in ChordQuality.allCases {
                let templatePCs = quality.intervals.map { root.transposed(by: $0) }
                guard Set(templatePCs) == inputPCs else { continue }

                var score = 0

                // Strongest weight when the lowest MIDI note is the candidate root.
                if root == bassPC {
                    score += 100
                } else if let chordToneIndex = templatePCs.firstIndex(of: bassPC) {
                    // Prefer 1st inversion (3rd in bass) and 2nd inversion (5th in bass) over 7th/2nd in bass.
                    let bassInterval = quality.intervals[chordToneIndex]
                    switch bassInterval {
                    case 3, 4: score += 20
                    case 7: score += 15
                    case 10, 11: score += 8
                    default: score += 4
                    }
                }

                score += qualityPriority(quality)

                let inversionIndex = templatePCs.firstIndex(of: bassPC) ?? 0
                let slashBass: PitchClass? = (bassPC == root) ? nil : bassPC
                let symbol = ChordSymbol(
                    root: root,
                    quality: quality,
                    bass: slashBass,
                    inversion: inversionIndex
                )
                let candidate = CandidateScore(symbol: symbol, score: score, isShell: quality.isShell)

                if let currentBest = best {
                    if candidate.score > currentBest.score {
                        best = candidate
                    }
                } else {
                    best = candidate
                }
            }
        }

        guard let best else { return nil }
        return DetectedChord(
            symbol: best.symbol,
            matchedMidiNotes: sorted,
            isShellVoicing: best.isShell
        )
    }

    /// Detects a two-note musical interval name (e.g. `"Major 3rd"`, `"Perfect 5th"`, `"Octave"`).
    public static func detectInterval(from notes: Set<Int>) -> String? {
        guard notes.count == 2 else { return nil }
        let sorted = notes.sorted()
        let semitones = sorted[1] - sorted[0]
        guard semitones > 0 else { return nil }

        switch semitones {
        case 1: return "Minor 2nd"
        case 2: return "Major 2nd"
        case 3: return "Minor 3rd"
        case 4: return "Major 3rd"
        case 5: return "Perfect 4th"
        case 6: return "Tritone"
        case 7: return "Perfect 5th"
        case 8: return "Minor 6th"
        case 9: return "Major 6th"
        case 10: return "Minor 7th"
        case 11: return "Major 7th"
        case 12: return "Octave"
        case 13: return "Minor 9th"
        case 14: return "Major 9th"
        case 15: return "Minor 10th"
        case 16: return "Major 10th"
        case 17: return "Perfect 11th"
        case 18: return "Compound Tritone"
        case 19: return "Perfect 12th"
        case 20: return "Minor 13th"
        case 21: return "Major 13th"
        case 22: return "Minor 14th"
        case 23: return "Major 14th"
        case 24: return "2 Octaves"
        default:
            let octaves = semitones / 12
            let remainder = semitones % 12
            if remainder == 0 {
                return "\(octaves) Octaves"
            }
            let baseName = detectInterval(from: [0, remainder]) ?? "\(remainder) semitones"
            return "\(baseName) (+\(octaves) oct)"
        }
    }

    /// Returns a Roman-numeral label for `symbol` relative to `keyRoot` and `scaleType`
    /// (e.g. `"I"`, `"ii"`, `"V7"`, `"vi"`, `"iv"`, `"bVII"`, `"I/E"`).
    public static func romanNumeral(
        for symbol: ChordSymbol,
        inKey keyRoot: PitchClass,
        scaleType: ScaleType = .major,
        preferFlats: Bool = false
    ) -> String? {
        let interval = (symbol.root.rawValue - keyRoot.rawValue + 12) % 12
        let isMinorFamily: Bool
        switch symbol.quality {
        case .minor, .minor7, .shellMinor7, .diminished, .halfDiminished7, .diminished7:
            isMinorFamily = true
        default:
            isMinorFamily = false
        }

        let base: String
        if scaleType == .naturalMinor {
            switch interval {
            case 0: base = isMinorFamily ? "i" : "I"
            case 2: base = "ii°"
            case 3: base = isMinorFamily ? "iii" : "III"
            case 5: base = isMinorFamily ? "iv" : "IV"
            case 7: base = isMinorFamily ? "v" : "V"
            case 8: base = isMinorFamily ? "vi" : "VI"
            case 10: base = isMinorFamily ? "vii" : "VII"
            case 11: base = isMinorFamily ? "vii°" : "VII"
            default: return nil
            }
        } else {
            switch interval {
            case 0: base = isMinorFamily ? "i" : "I"
            case 2: base = isMinorFamily ? "ii" : "II"
            case 3: base = isMinorFamily ? "biii" : "bIII"
            case 4: base = isMinorFamily ? "iii" : "III"
            case 5: base = isMinorFamily ? "iv" : "IV"
            case 7: base = isMinorFamily ? "v" : "V"
            case 8: base = isMinorFamily ? "bvi" : "bVI"
            case 9: base = isMinorFamily ? "vi" : "VI"
            case 10: base = isMinorFamily ? "bvii" : "bVII"
            case 11: base = isMinorFamily ? "vii°" : "VII"
            default: return nil
            }
        }

        let extSuffix: String
        switch symbol.quality {
        case .major7, .shellMajor7: extSuffix = "maj7"
        case .minor7, .shellMinor7, .dominant7, .shellDominant7: extSuffix = "7"
        case .halfDiminished7: extSuffix = "ø7"
        case .diminished7: extSuffix = "°7"
        case .diminished: extSuffix = base.hasSuffix("°") ? "" : "°"
        case .augmented: extSuffix = "+"
        case .sus2: extSuffix = "sus2"
        case .sus4: extSuffix = "sus4"
        default: extSuffix = ""
        }

        let result = "\(base)\(extSuffix)"
        if let bass = symbol.bass, bass != symbol.root {
            return "\(result)/\(bass.displayName(preferFlats: preferFlats))"
        }
        return result
    }

    private static func qualityPriority(_ quality: ChordQuality) -> Int {
        switch quality {
        case .major: return 14
        case .minor: return 13
        case .major7: return 12
        case .minor7: return 11
        case .dominant7: return 10
        case .halfDiminished7: return 9
        case .diminished: return 8
        case .augmented: return 7
        case .diminished7: return 6
        case .sus4: return 5
        case .sus2: return 4
        case .shellMajor7: return 3
        case .shellDominant7: return 2
        case .shellMinor7: return 1
        }
    }
}
