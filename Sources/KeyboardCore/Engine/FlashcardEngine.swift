import Foundation
import Observation

/// Prompt category filter for the 12-Key Infinite Flashcard Drill.
public enum FlashcardCategory: String, CaseIterable, Identifiable, Codable, Sendable, Hashable {
    case triads
    case sevenths
    case shellVoicings
    case inversions
    case romanNumerals

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .triads: return "Triads"
        case .sevenths: return "7th Chords"
        case .shellVoicings: return "Shell Voicings"
        case .inversions: return "Inversions"
        case .romanNumerals: return "Roman Numerals"
        }
    }
}

/// Ordering strategy for flashcard prompts.
public enum FlashcardOrder: String, CaseIterable, Identifiable, Codable, Sendable, Hashable {
    case random
    case cycleOfFourths
    case chromatic

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .random: return "Random"
        case .cycleOfFourths: return "Cycle of 4ths"
        case .chromatic: return "Chromatic"
        }
    }
}

/// A single generated flashcard prompt.
public struct FlashcardPrompt: Identifiable, Sendable, Hashable {
    public let id: UUID
    public let category: FlashcardCategory
    public let symbol: ChordSymbol
    public let displayText: String
    public let subtext: String?
    public let keyContext: PitchClass?
    public let requireStrictInversion: Bool
    public let targetMidiNotes: Set<Int>
    public let revealedAtHostTime: UInt64

    public init(
        id: UUID = UUID(),
        category: FlashcardCategory,
        symbol: ChordSymbol,
        displayText: String,
        subtext: String? = nil,
        keyContext: PitchClass? = nil,
        requireStrictInversion: Bool = false,
        targetMidiNotes: Set<Int>,
        revealedAtHostTime: UInt64
    ) {
        self.id = id
        self.category = category
        self.symbol = symbol
        self.displayText = displayText
        self.subtext = subtext
        self.keyContext = keyContext
        self.requireStrictInversion = requireStrictInversion
        self.targetMidiNotes = targetMidiNotes
        self.revealedAtHostTime = revealedAtHostTime
    }

    /// Unique key used to prevent immediate back-to-back duplicate prompts in random mode.
    public var identityKey: String {
        let keyPart = keyContext.map { "\($0.rawValue):" } ?? ""
        let invPart = symbol.inversion.map { "i\($0)" } ?? "i0"
        return "\(category.rawValue):\(keyPart)\(symbol.root.rawValue):\(symbol.quality.rawValue):\(invPart)"
    }
}

/// Result recorded for a single answered flashcard attempt.
public struct FlashcardAttempt: Identifiable, Sendable, Hashable {
    public let id: UUID
    public let prompt: FlashcardPrompt
    public let latencyMs: Double
    public let correct: Bool
    public let playedChordName: String?
    public let timestamp: Date

    public init(
        id: UUID = UUID(),
        prompt: FlashcardPrompt,
        latencyMs: Double,
        correct: Bool,
        playedChordName: String? = nil,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.prompt = prompt
        self.latencyMs = latencyMs
        self.correct = correct
        self.playedChordName = playedChordName
        self.timestamp = timestamp
    }
}

/// Immediate visual feedback after evaluating a MIDI chord against the active flashcard.
public enum FlashcardFeedback: Equatable, Sendable {
    case correct(label: String, latencyMs: Double)
    case wrong(playedName: String)
}

/// Zero-friction infinite chord/voicing speed trainer reusing `ChordDetector` and `HostClock`.
@MainActor
@Observable
public final class FlashcardEngine {
    /// Standard Cycle of Fourths progression: C, F, Bb, Eb, Ab, Db, Gb, B, E, A, D, G.
    public static let cycleOfFourthsOrder: [PitchClass] = [
        .c, .f, .aSharp, .dSharp, .gSharp, .cSharp, .fSharp, .b, .e, .a, .d, .g
    ]

    /// Chromatic progression: C through B.
    public static let chromaticOrder: [PitchClass] = PitchClass.allCases

    // MARK: - Configuration

    public var category: FlashcardCategory = .triads
    public var order: FlashcardOrder = .random
    public var selectedKey: PitchClass? = nil
    public var strictInversion: Bool = false
    public var showHint: Bool = false
    public var preferFlats: Bool = false

    // MARK: - Observable Runtime State

    public private(set) var isRunning: Bool = false
    public private(set) var currentPrompt: FlashcardPrompt?
    public private(set) var recentAttempts: [FlashcardAttempt] = []
    public private(set) var correctCount: Int = 0
    public private(set) var totalAttempts: Int = 0
    public private(set) var currentStreak: Int = 0
    public private(set) var bestStreak: Int = 0
    public private(set) var lastFeedback: FlashcardFeedback?

    // MARK: - Private State

    private let maxRecentAttempts = 50
    private var orderCursor: Int = 0
    private var lastIdentityKey: String?
    private var lastErrorSignature: Set<Int>?
    private var randomIndexProvider: @Sendable (Int) -> Int

    public init(randomIndexProvider: (@Sendable (Int) -> Int)? = nil) {
        self.randomIndexProvider = randomIndexProvider ?? { upperBound in
            Int.random(in: 0..<max(1, upperBound))
        }
    }

    // MARK: - Computed Metrics

    public var accuracyPercent: Double {
        guard totalAttempts > 0 else { return 0 }
        return (Double(correctCount) / Double(totalAttempts)) * 100.0
    }

    public var averageLatencyMs: Double? {
        let correct = recentAttempts.filter(\.correct).map(\.latencyMs)
        guard !correct.isEmpty else { return nil }
        return correct.reduce(0, +) / Double(correct.count)
    }

    public var medianLatencyMs: Double? {
        let latencies = recentAttempts.filter(\.correct).map(\.latencyMs).sorted()
        guard !latencies.isEmpty else { return nil }
        let mid = latencies.count / 2
        if latencies.count % 2 == 0 {
            return (latencies[mid - 1] + latencies[mid]) / 2.0
        }
        return latencies[mid]
    }

    // MARK: - Lifecycle

    public func start(atHostTime hostTime: UInt64 = HostClock.nowHostTime()) {
        resetSession()
        isRunning = true
        dealNextPrompt(atHostTime: hostTime)
    }

    public func stop() {
        isRunning = false
        lastErrorSignature = nil
    }

    public func resetSession() {
        recentAttempts.removeAll()
        correctCount = 0
        totalAttempts = 0
        currentStreak = 0
        bestStreak = 0
        lastFeedback = nil
        orderCursor = 0
        lastIdentityKey = nil
        lastErrorSignature = nil
        currentPrompt = nil
    }

    public func skipPrompt(atHostTime hostTime: UInt64 = HostClock.nowHostTime()) {
        guard isRunning else { return }
        lastErrorSignature = nil
        dealNextPrompt(atHostTime: hostTime)
    }

    /// Evaluates the currently sounding MIDI note set against `currentPrompt`.
    public func evaluate(activeNotes: Set<Int>, atHostTime hostTime: UInt64 = HostClock.nowHostTime()) {
        guard isRunning, let prompt = currentPrompt else { return }

        if activeNotes.isEmpty {
            lastErrorSignature = nil
            return
        }

        let targetPCs = prompt.symbol.pitchClasses
        let playedPCs = Set(activeNotes.map { PitchClass(midiNote: $0) })

        // Wait silently while the player is rolling into the target chord tones.
        if playedPCs.isSubset(of: targetPCs) && playedPCs.count < targetPCs.count {
            return
        }

        // Exact pitch-class match check (with optional strict inversion bass check).
        if playedPCs == targetPCs {
            let expectedBass = prompt.symbol.bass ?? prompt.symbol.root
            let lowestPlayed = activeNotes.min().map { PitchClass(midiNote: $0) }
            let enforceInversion = prompt.requireStrictInversion || strictInversion || category == .inversions

            if !enforceInversion || lowestPlayed == expectedBass {
                let latencyTicks = hostTime > prompt.revealedAtHostTime ? (hostTime - prompt.revealedAtHostTime) : 0
                let latencyMs = max(0, HostClock.hostTicksToSeconds(latencyTicks) * 1000.0)
                let attempt = FlashcardAttempt(
                    prompt: prompt,
                    latencyMs: latencyMs,
                    correct: true,
                    playedChordName: prompt.symbol.displayName(preferFlats: effectivePreferFlats(for: prompt))
                )
                record(attempt)
                correctCount += 1
                currentStreak += 1
                bestStreak = max(bestStreak, currentStreak)
                lastFeedback = .correct(label: prompt.displayText, latencyMs: latencyMs)
                lastErrorSignature = nil
                dealNextPrompt(atHostTime: hostTime)
                return
            }

            // Right chord tones, wrong bass inversion.
            guard lastErrorSignature != activeNotes else { return }
            lastErrorSignature = activeNotes
            let bassLabel = lowestPlayed?.displayName(preferFlats: effectivePreferFlats(for: prompt)) ?? "?"
            let expectedLabel = expectedBass.displayName(preferFlats: effectivePreferFlats(for: prompt))
            recordWrong(prompt: prompt, playedName: "Bass \(bassLabel) (need \(expectedLabel))", atHostTime: hostTime)
            return
        }

        // Player hit at least one pitch class outside the target chord (or too many distinct tones).
        guard activeNotes != lastErrorSignature else { return }
        if playedPCs.count >= targetPCs.count || !playedPCs.isSubset(of: targetPCs) {
            // Only flag wrong once at least 3 notes are down, or if an out-of-chord note is played while >= 2 notes down.
            if activeNotes.count >= 3 || (activeNotes.count >= 2 && !playedPCs.isSubset(of: targetPCs)) {
                lastErrorSignature = activeNotes
                let detectedName = ChordDetector.detect(from: activeNotes)?
                    .symbol
                    .displayName(preferFlats: effectivePreferFlats(for: prompt))
                    ?? activeNotes.sorted().map { PitchClass(midiNote: $0).displayName(preferFlats: preferFlats) }.joined(separator: " ")
                recordWrong(prompt: prompt, playedName: detectedName, atHostTime: hostTime)
            }
        }
    }

    /// Generates and exposes the next prompt according to `category`, `order`, and `selectedKey`.
    @discardableResult
    public func dealNextPrompt(atHostTime hostTime: UInt64 = HostClock.nowHostTime()) -> FlashcardPrompt {
        let candidates = buildCandidatePool()
        let chosen: FlashcardPrompt

        switch order {
        case .random:
            let filtered: [FlashcardPrompt]
            if candidates.count > 1, let lastKey = lastIdentityKey {
                filtered = candidates.filter { $0.identityKey != lastKey }
            } else {
                filtered = candidates
            }
            let idx = max(0, min(randomIndexProvider(filtered.count), filtered.count - 1))
            let template = filtered[idx]
            chosen = FlashcardPrompt(
                category: template.category,
                symbol: template.symbol,
                displayText: template.displayText,
                subtext: template.subtext,
                keyContext: template.keyContext,
                requireStrictInversion: template.requireStrictInversion,
                targetMidiNotes: template.targetMidiNotes,
                revealedAtHostTime: hostTime
            )

        case .cycleOfFourths, .chromatic:
            let rootSequence = (order == .cycleOfFourths) ? Self.cycleOfFourthsOrder : Self.chromaticOrder
            let orderedRoots: [PitchClass] = selectedKey.map { [$0] } ?? rootSequence
            let targetRoot = orderedRoots[orderCursor % orderedRoots.count]
            let rootCandidates = candidates.filter {
                if category == .romanNumerals {
                    return $0.keyContext == targetRoot
                }
                return $0.symbol.root == targetRoot
            }
            let pool = rootCandidates.isEmpty ? candidates : rootCandidates
            let variationIdx = (orderCursor / orderedRoots.count) % pool.count
            orderCursor += 1
            let template = pool[variationIdx]
            chosen = FlashcardPrompt(
                category: template.category,
                symbol: template.symbol,
                displayText: template.displayText,
                subtext: template.subtext,
                keyContext: template.keyContext,
                requireStrictInversion: template.requireStrictInversion,
                targetMidiNotes: template.targetMidiNotes,
                revealedAtHostTime: hostTime
            )
        }

        lastIdentityKey = chosen.identityKey
        currentPrompt = chosen
        return chosen
    }

    // MARK: - Candidate Generation

    private func buildCandidatePool() -> [FlashcardPrompt] {
        let keys: [PitchClass] = selectedKey.map { [$0] } ?? Self.chromaticOrder
        var prompts: [FlashcardPrompt] = []

        switch category {
        case .triads:
            let qualities: [ChordQuality] = [.major, .minor, .diminished, .augmented]
            for root in keys {
                let useFlats = useFlats(for: root)
                for quality in qualities {
                    let symbol = ChordSymbol(root: root, quality: quality)
                    prompts.append(makePrompt(
                        category: .triads,
                        symbol: symbol,
                        displayText: symbol.displayName(preferFlats: useFlats),
                        subtext: quality.displayName,
                        keyContext: nil,
                        strictInversion: false
                    ))
                }
            }

        case .sevenths:
            let qualities: [ChordQuality] = [.major7, .minor7, .dominant7, .halfDiminished7]
            for root in keys {
                let useFlats = useFlats(for: root)
                for quality in qualities {
                    let symbol = ChordSymbol(root: root, quality: quality)
                    prompts.append(makePrompt(
                        category: .sevenths,
                        symbol: symbol,
                        displayText: symbol.displayName(preferFlats: useFlats),
                        subtext: quality.displayName,
                        keyContext: nil,
                        strictInversion: false
                    ))
                }
            }

        case .shellVoicings:
            let qualities: [ChordQuality] = [.shellMajor7, .shellMinor7, .shellDominant7]
            for root in keys {
                let useFlats = useFlats(for: root)
                for quality in qualities {
                    let symbol = ChordSymbol(root: root, quality: quality)
                    prompts.append(makePrompt(
                        category: .shellVoicings,
                        symbol: symbol,
                        displayText: symbol.displayName(preferFlats: useFlats),
                        subtext: "Shell (1–3–7)",
                        keyContext: nil,
                        strictInversion: false
                    ))
                }
            }

        case .inversions:
            let qualities: [ChordQuality] = [.major, .minor]
            for root in keys {
                let useFlats = useFlats(for: root)
                for quality in qualities {
                    let chordPCs = quality.intervals.map { root.transposed(by: $0) }
                    for inv in 1...2 {
                        let bass = chordPCs[inv]
                        let symbol = ChordSymbol(root: root, quality: quality, bass: bass, inversion: inv)
                        let invLabel = inv == 1 ? "1st Inversion" : "2nd Inversion"
                        prompts.append(makePrompt(
                            category: .inversions,
                            symbol: symbol,
                            displayText: symbol.displayName(preferFlats: useFlats),
                            subtext: invLabel,
                            keyContext: nil,
                            strictInversion: true
                        ))
                    }
                }
            }

        case .romanNumerals:
            let degrees: [(semitones: Int, quality: ChordQuality, numeral: String)] = [
                (0, .major, "I"),
                (2, .minor, "ii"),
                (4, .minor, "iii"),
                (5, .major, "IV"),
                (7, .major, "V"),
                (7, .dominant7, "V7"),
                (9, .minor, "vi"),
                (11, .diminished, "vii°")
            ]
            for key in keys {
                let useFlats = useFlats(for: key)
                let keyName = key.displayName(preferFlats: useFlats)
                for degree in degrees {
                    let root = key.transposed(by: degree.semitones)
                    let symbol = ChordSymbol(root: root, quality: degree.quality)
                    prompts.append(makePrompt(
                        category: .romanNumerals,
                        symbol: symbol,
                        displayText: degree.numeral,
                        subtext: "Key of \(keyName)",
                        keyContext: key,
                        strictInversion: false
                    ))
                }
            }
        }

        return prompts
    }

    private func makePrompt(
        category: FlashcardCategory,
        symbol: ChordSymbol,
        displayText: String,
        subtext: String?,
        keyContext: PitchClass?,
        strictInversion: Bool
    ) -> FlashcardPrompt {
        let range = KeyboardRange.keys49.midiRange
        let voiced = symbol.midiNotes(inOctave: 4).map { Note.foldedToRange($0, in: range) }
        return FlashcardPrompt(
            category: category,
            symbol: symbol,
            displayText: displayText,
            subtext: subtext,
            keyContext: keyContext,
            requireStrictInversion: strictInversion,
            targetMidiNotes: Set(voiced),
            revealedAtHostTime: 0
        )
    }

    private func useFlats(for root: PitchClass) -> Bool {
        if preferFlats { return true }
        return root.prefersFlatsInMajorKey
    }

    private func effectivePreferFlats(for prompt: FlashcardPrompt) -> Bool {
        if let key = prompt.keyContext {
            return useFlats(for: key)
        }
        return useFlats(for: prompt.symbol.root)
    }

    private func recordWrong(prompt: FlashcardPrompt, playedName: String, atHostTime hostTime: UInt64) {
        let latencyTicks = hostTime > prompt.revealedAtHostTime ? (hostTime - prompt.revealedAtHostTime) : 0
        let latencyMs = max(0, HostClock.hostTicksToSeconds(latencyTicks) * 1000.0)
        record(FlashcardAttempt(
            prompt: prompt,
            latencyMs: latencyMs,
            correct: false,
            playedChordName: playedName
        ))
        currentStreak = 0
        lastFeedback = .wrong(playedName: playedName)
    }

    private func record(_ attempt: FlashcardAttempt) {
        totalAttempts += 1
        recentAttempts.insert(attempt, at: 0)
        if recentAttempts.count > maxRecentAttempts {
            recentAttempts.removeLast(recentAttempts.count - maxRecentAttempts)
        }
    }
}
