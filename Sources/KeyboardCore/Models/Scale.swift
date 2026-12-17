import Foundation

/// Supported scale types with semitone offsets, step formulas, and standard piano fingerings.
public enum ScaleType: String, CaseIterable, Codable, Sendable, Hashable {
    case major
    case naturalMinor
    case harmonicMinor
    case pentatonicMajor
    case pentatonicMinor
    case blues

    /// Semitone intervals from the root for one octave (excluding the octave repeat).
    public var semitoneOffsets: [Int] {
        switch self {
        case .major: return [0, 2, 4, 5, 7, 9, 11]
        case .naturalMinor: return [0, 2, 3, 5, 7, 8, 10]
        case .harmonicMinor: return [0, 2, 3, 5, 7, 8, 11]
        case .pentatonicMajor: return [0, 2, 4, 7, 9]
        case .pentatonicMinor: return [0, 3, 5, 7, 10]
        case .blues: return [0, 3, 5, 6, 7, 10]
        }
    }

    /// Interval step formula string (e.g., `"W-W-H-W-W-W-H"`).
    public var formulaString: String {
        switch self {
        case .major: return "W-W-H-W-W-W-H"
        case .naturalMinor: return "W-H-W-W-H-W-W"
        case .harmonicMinor: return "W-H-W-W-H-A2-H"
        case .pentatonicMajor: return "W-W-m3-W-m3"
        case .pentatonicMinor: return "m3-W-W-m3-W"
        case .blues: return "m3-W-H-H-m3-W"
        }
    }

    /// Human-readable scale name.
    public var displayName: String {
        switch self {
        case .major: return "Major"
        case .naturalMinor: return "Natural Minor"
        case .harmonicMinor: return "Harmonic Minor"
        case .pentatonicMajor: return "Major Pentatonic"
        case .pentatonicMinor: return "Minor Pentatonic"
        case .blues: return "Blues"
        }
    }

    /// Verified 1-octave ascending or descending fingerings (8 values for 7-note scales, root through octave).
    public func fingering(for root: PitchClass, hand: HandAssignment, ascending: Bool) -> [Int] {
        let isLeft = (hand == .left)

        switch self {
        case .major:
            switch root {
            case .f:
                if isLeft {
                    return ascending ? [5, 4, 3, 2, 1, 3, 2, 1] : [1, 2, 3, 1, 2, 3, 4, 5]
                } else {
                    return ascending ? [1, 2, 3, 4, 1, 2, 3, 4] : [4, 3, 2, 1, 4, 3, 2, 1]
                }
            case .aSharp: // Bb Major
                if isLeft {
                    return ascending ? [3, 2, 1, 4, 3, 2, 1, 3] : [3, 1, 2, 3, 4, 1, 2, 3]
                } else {
                    return ascending ? [4, 1, 2, 3, 1, 2, 3, 4] : [4, 3, 2, 1, 3, 2, 1, 4]
                }
            case .dSharp: // Eb Major
                if isLeft {
                    return ascending ? [3, 2, 1, 4, 3, 2, 1, 3] : [3, 1, 2, 3, 4, 1, 2, 3]
                } else {
                    return ascending ? [3, 1, 2, 3, 4, 1, 2, 3] : [3, 2, 1, 4, 3, 2, 1, 3]
                }
            case .gSharp: // Ab Major
                if isLeft {
                    return ascending ? [3, 2, 1, 4, 3, 2, 1, 3] : [3, 1, 2, 3, 4, 1, 2, 3]
                } else {
                    return ascending ? [3, 4, 1, 2, 3, 1, 2, 3] : [3, 2, 1, 3, 2, 1, 4, 3]
                }
            case .cSharp: // Db Major
                if isLeft {
                    return ascending ? [3, 2, 1, 4, 3, 2, 1, 3] : [3, 1, 2, 3, 4, 1, 2, 3]
                } else {
                    return ascending ? [2, 3, 1, 2, 3, 4, 1, 2] : [2, 1, 4, 3, 2, 1, 3, 2]
                }
            case .fSharp: // F# Major
                if isLeft {
                    return ascending ? [4, 3, 2, 1, 3, 2, 1, 4] : [4, 1, 2, 3, 1, 2, 3, 4]
                } else {
                    return ascending ? [2, 3, 4, 1, 2, 3, 1, 2] : [2, 1, 3, 2, 1, 4, 3, 2]
                }
            case .b: // B Major
                if isLeft {
                    return ascending ? [4, 3, 2, 1, 4, 3, 2, 1] : [1, 2, 3, 4, 1, 2, 3, 4]
                } else {
                    return ascending ? [1, 2, 3, 1, 2, 3, 4, 5] : [5, 4, 3, 2, 1, 3, 2, 1]
                }
            default: // C, G, D, A, E Major
                if isLeft {
                    return ascending ? [5, 4, 3, 2, 1, 3, 2, 1] : [1, 2, 3, 1, 2, 3, 4, 5]
                } else {
                    return ascending ? [1, 2, 3, 1, 2, 3, 4, 5] : [5, 4, 3, 2, 1, 3, 2, 1]
                }
            }

        case .naturalMinor, .harmonicMinor:
            if isLeft {
                return ascending ? [5, 4, 3, 2, 1, 3, 2, 1] : [1, 2, 3, 1, 2, 3, 4, 5]
            } else {
                return ascending ? [1, 2, 3, 1, 2, 3, 4, 5] : [5, 4, 3, 2, 1, 3, 2, 1]
            }

        case .pentatonicMajor, .pentatonicMinor:
            if isLeft {
                return ascending ? [5, 4, 3, 2, 1, 5] : [5, 1, 2, 3, 4, 5]
            } else {
                return ascending ? [1, 2, 3, 1, 2, 5] : [5, 2, 1, 3, 2, 1]
            }

        case .blues:
            if isLeft {
                return ascending ? [5, 4, 3, 2, 1, 3, 1] : [1, 3, 1, 2, 3, 4, 5]
            } else {
                return ascending ? [1, 2, 3, 4, 1, 2, 5] : [5, 2, 1, 4, 3, 2, 1]
            }
        }
    }
}

/// Concrete musical scale rooted at a `PitchClass` with spelled pitch and MIDI sequence helpers.
public struct Scale: Codable, Sendable, Hashable {
    public let root: PitchClass
    public let type: ScaleType

    public init(root: PitchClass, type: ScaleType) {
        self.root = root
        self.type = type
    }

    /// Whether flat spelling is conventional for this root and scale type.
    public var preferFlats: Bool {
        switch type {
        case .major, .pentatonicMajor:
            switch root {
            case .f, .aSharp, .dSharp, .gSharp, .cSharp:
                return true
            default:
                return false
            }
        case .naturalMinor, .harmonicMinor, .pentatonicMinor, .blues:
            switch root {
            case .d, .g, .c, .f, .aSharp, .dSharp:
                return true
            default:
                return false
            }
        }
    }

    /// Display name such as `"C Major"`, `"Bb Major"`, or `"A Natural Minor"`.
    public var displayName: String {
        "\(root.displayName(preferFlats: preferFlats)) \(type.displayName)"
    }

    /// Ordered pitch classes in one octave of the scale.
    public var pitchClasses: [PitchClass] {
        type.semitoneOffsets.map { root.transposed(by: $0) }
    }

    /// Generates MIDI note numbers starting at `startOctave` across `octaves`.
    public func midiNotes(
        startOctave: Int = 4,
        octaves: Int = 1,
        includeTopOctave: Bool = true
    ) -> [Int] {
        let clampedOctaves = max(1, octaves)
        let baseMidi = Note(pitchClass: root, octave: startOctave).midiNumber
        var result: [Int] = []

        for oct in 0..<clampedOctaves {
            for offset in type.semitoneOffsets {
                result.append(baseMidi + oct * 12 + offset)
            }
        }
        if includeTopOctave {
            result.append(baseMidi + clampedOctaves * 12)
        }
        return result
    }

    /// Generates properly enharmonically spelled pitches (consecutive diatonic letters for 7-note scales).
    public func spelledPitches(
        startOctave: Int = 4,
        octaves: Int = 1,
        includeTopOctave: Bool = true
    ) -> [SpelledPitch] {
        let clampedOctaves = max(1, octaves)
        let midis = midiNotes(startOctave: startOctave, octaves: clampedOctaves, includeTopOctave: includeTopOctave)

        // For 7-note diatonic/harmonic scales, assign consecutive NoteLetters from the root letter.
        if type.semitoneOffsets.count == 7 {
            let rootSpelled = SpelledPitch(pitchClass: root, octave: startOctave, preferFlats: preferFlats)
            return midis.enumerated().map { idx, targetMidi in
                let diatonicStep = rootSpelled.diatonicNumber + idx
                let letterRaw = ((diatonicStep % 7) + 7) % 7
                let letter = NoteLetter(rawValue: letterRaw) ?? .c
                let octave = (diatonicStep - letterRaw) / 7
                let naturalMidi = SpelledPitch(letter: letter, accidental: .natural, octave: octave).midiNote
                let delta = targetMidi - naturalMidi
                let accidental = Accidental(rawValue: delta) ?? .natural
                if accidental.semitoneOffset == delta {
                    return SpelledPitch(letter: letter, accidental: accidental, octave: octave)
                }
                return SpelledPitch(midiNote: targetMidi, preferFlats: preferFlats)
            }
        }

        // For pentatonic and blues scales, use key-appropriate sharp/flat spelling.
        return midis.map { SpelledPitch(midiNote: $0, preferFlats: preferFlats) }
    }
}
