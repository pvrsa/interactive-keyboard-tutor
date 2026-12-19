import Foundation
import Testing
@testable import KeyboardCore

@Suite("FlashcardEngineTests")
@MainActor
struct FlashcardEngineTests {
    @Test("Random ordering avoids immediate back-to-back repeats")
    func randomAvoidsImmediateRepeat() {
        let engine = FlashcardEngine(randomIndexProvider: { _ in 0 })
        engine.category = .triads
        engine.order = .random
        engine.selectedKey = .c

        let first = engine.dealNextPrompt(atHostTime: HostClock.secondsToHostTicks(10))
        let second = engine.dealNextPrompt(atHostTime: HostClock.secondsToHostTicks(11))
        #expect(first.identityKey != second.identityKey)
    }

    @Test("Cycle of Fourths ordering traverses all 12 roots in exact fourths")
    func cycleOfFourthsOrder() {
        let engine = FlashcardEngine()
        engine.category = .triads
        engine.order = .cycleOfFourths
        engine.selectedKey = nil

        let expected: [PitchClass] = [
            .c, .f, .aSharp, .dSharp, .gSharp, .cSharp, .fSharp, .b, .e, .a, .d, .g
        ]
        var seen: [PitchClass] = []
        for idx in 0..<12 {
            let prompt = engine.dealNextPrompt(atHostTime: HostClock.secondsToHostTicks(Double(idx)))
            seen.append(prompt.symbol.root)
        }
        #expect(seen == expected)
    }

    @Test("Validation honors octave equivalence, strict inversions, and subset rolls")
    func inversionAndOctaveValidation() {
        let engine = FlashcardEngine(randomIndexProvider: { _ in 0 })
        engine.category = .inversions
        engine.order = .chromatic
        engine.selectedKey = .c

        let startHost = HostClock.secondsToHostTicks(100.0)
        engine.start(atHostTime: startHost)
        let prompt = engine.currentPrompt!
        #expect(prompt.requireStrictInversion == true)
        #expect(prompt.symbol.root == .c)
        #expect(prompt.symbol.bass == .e) // 1st inversion C/E

        // Partial chord tone subset waits silently without marking wrong.
        engine.evaluate(activeNotes: [64, 67], atHostTime: startHost &+ HostClock.secondsToHostTicks(0.2))
        #expect(engine.totalAttempts == 0)

        // Root-position voicing fails strict inversion bass check.
        engine.evaluate(activeNotes: [60, 64, 67], atHostTime: startHost &+ HostClock.secondsToHostTicks(0.3))
        #expect(engine.totalAttempts == 1)
        #expect(engine.correctCount == 0)
        #expect(engine.currentStreak == 0)

        // Lower-octave 1st inversion (E3-G3-C4) passes and records latency in ms.
        engine.evaluate(activeNotes: [52, 55, 60], atHostTime: startHost &+ HostClock.secondsToHostTicks(0.5))
        #expect(engine.correctCount == 1)
        #expect(engine.currentStreak == 1)
        #expect(engine.bestStreak == 1)
        #expect(engine.medianLatencyMs != nil)
        #expect(abs((engine.medianLatencyMs ?? 0) - 500.0) < 5.0)
    }

    @Test("All generated flashcard target voicings stay inside C2-C6")
    func flashcardTargetsWithin49KeyRange() {
        let range = KeyboardRange.keys49.midiRange
        let engine = FlashcardEngine()
        for category in FlashcardCategory.allCases {
            engine.category = category
            engine.order = .chromatic
            for _ in 0..<24 {
                let prompt = engine.dealNextPrompt(atHostTime: 0)
                #expect(prompt.targetMidiNotes.allSatisfy { range.contains($0) })
            }
        }
    }
}
