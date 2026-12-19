import Testing
@testable import KeyboardCore

@Suite("ChordDetectorTests")
struct ChordDetectorTests {
    @Test("Detects root-position major and minor triads")
    func majorAndMinorTriads() {
        let cMajor = ChordDetector.detect(from: [60, 64, 67])
        #expect(cMajor?.symbol.root == .c)
        #expect(cMajor?.symbol.quality == .major)
        #expect(cMajor?.symbol.bass == nil)
        #expect(cMajor?.isShellVoicing == false)
        #expect(cMajor?.symbol.displayName() == "C")

        let aMinor = ChordDetector.detect(from: [57, 60, 64])
        #expect(aMinor?.symbol.root == .a)
        #expect(aMinor?.symbol.quality == .minor)
        #expect(aMinor?.symbol.displayName() == "Am")
    }

    @Test("Detects bass-weighted sus2 vs sus4 disambiguation (C-D-G)")
    func sus2VsSus4BassWeighted() {
        let cLowest = ChordDetector.detect(from: [60, 62, 67]) // C4-D4-G4 -> Csus2
        #expect(cLowest?.symbol.root == .c)
        #expect(cLowest?.symbol.quality == .sus2)
        #expect(cLowest?.symbol.displayName() == "Csus2")

        let gLowest = ChordDetector.detect(from: [55, 60, 62]) // G3-C4-D4 -> Gsus4
        #expect(gLowest?.symbol.root == .g)
        #expect(gLowest?.symbol.quality == .sus4)
        #expect(gLowest?.symbol.displayName() == "Gsus4")
    }

    @Test("Detects C-E-G-A with A vs C in bass")
    func cegaBassWeighted() {
        let aInBass = ChordDetector.detect(from: [57, 60, 64, 67]) // A3-C4-E4-G4
        #expect(aInBass?.symbol.root == .a)
        #expect(aInBass?.symbol.quality == .minor7)
        #expect(aInBass?.symbol.bass == nil)
        #expect(aInBass?.symbol.displayName() == "Am7")

        let cInBass = ChordDetector.detect(from: [60, 64, 67, 69]) // C4-E4-G4-A4
        #expect(cInBass?.symbol.root == .a)
        #expect(cInBass?.symbol.quality == .minor7)
        #expect(cInBass?.symbol.bass == .c)
        #expect(cInBass?.symbol.inversion == 1)
        #expect(cInBass?.symbol.displayName() == "Am7/C")
    }

    @Test("Detects 3-note jazz shell templates (1-3-7, 1-3-b7, 1-b3-b7)")
    func jazzShellVoicings() {
        let maj7Shell = ChordDetector.detect(from: [60, 64, 71]) // C-E-B
        #expect(maj7Shell?.symbol.root == .c)
        #expect(maj7Shell?.symbol.quality == .shellMajor7)
        #expect(maj7Shell?.isShellVoicing == true)
        #expect(maj7Shell?.symbol.displayName() == "Cmaj7")

        let dom7Shell = ChordDetector.detect(from: [60, 64, 70]) // C-E-Bb
        #expect(dom7Shell?.symbol.root == .c)
        #expect(dom7Shell?.symbol.quality == .shellDominant7)
        #expect(dom7Shell?.isShellVoicing == true)

        let min7Shell = ChordDetector.detect(from: [60, 63, 70]) // C-Eb-Bb
        #expect(min7Shell?.symbol.root == .c)
        #expect(min7Shell?.symbol.quality == .shellMinor7)
        #expect(min7Shell?.isShellVoicing == true)
    }

    @Test("Detects symmetrical augmented and diminished7 chords rooted on bass")
    func symmetricalChordsRespectBass() {
        let aug = ChordDetector.detect(from: [64, 68, 72]) // E-G#-C
        #expect(aug?.symbol.root == .e)
        #expect(aug?.symbol.quality == .augmented)

        let dim7 = ChordDetector.detect(from: [62, 65, 68, 71]) // D-F-Ab-B
        #expect(dim7?.symbol.root == .d)
        #expect(dim7?.symbol.quality == .diminished7)
    }

    @Test("Detects 2-note intervals and returns nil for 0, 1, or >2 notes in detectInterval")
    func twoNoteIntervals() {
        #expect(ChordDetector.detectInterval(from: []) == nil)
        #expect(ChordDetector.detectInterval(from: [60]) == nil)
        #expect(ChordDetector.detectInterval(from: [60, 64, 67]) == nil)
        #expect(ChordDetector.detectInterval(from: [60, 61]) == "Minor 2nd")
        #expect(ChordDetector.detectInterval(from: [60, 64]) == "Major 3rd")
        #expect(ChordDetector.detectInterval(from: [60, 66]) == "Tritone")
        #expect(ChordDetector.detectInterval(from: [60, 67]) == "Perfect 5th")
        #expect(ChordDetector.detectInterval(from: [60, 72]) == "Octave")
    }

    @Test("Computes Roman numerals in major, minor, borrowed, and slash chords")
    func romanNumerals() {
        #expect(ChordDetector.romanNumeral(for: ChordSymbol(root: .c, quality: .major), inKey: .c, scaleType: .major) == "I")
        #expect(ChordDetector.romanNumeral(for: ChordSymbol(root: .f, quality: .major), inKey: .c, scaleType: .major) == "IV")
        #expect(ChordDetector.romanNumeral(for: ChordSymbol(root: .g, quality: .dominant7), inKey: .c, scaleType: .major) == "V7")
        #expect(ChordDetector.romanNumeral(for: ChordSymbol(root: .a, quality: .minor), inKey: .c, scaleType: .major) == "vi")
        #expect(ChordDetector.romanNumeral(for: ChordSymbol(root: .f, quality: .minor), inKey: .c, scaleType: .major) == "iv")
        #expect(ChordDetector.romanNumeral(for: ChordSymbol(root: .aSharp, quality: .major), inKey: .c, scaleType: .major) == "bVII")
        #expect(ChordDetector.romanNumeral(for: ChordSymbol(root: .c, quality: .major, bass: .e), inKey: .c, scaleType: .major) == "I/E")
        #expect(ChordDetector.romanNumeral(for: ChordSymbol(root: .a, quality: .minor), inKey: .a, scaleType: .naturalMinor) == "i")
        #expect(ChordDetector.romanNumeral(for: ChordSymbol(root: .f, quality: .major), inKey: .a, scaleType: .naturalMinor) == "VI")
    }
}
