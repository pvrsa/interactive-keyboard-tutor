import Foundation

/// Timing quality bucket for a single evaluated `DrillStep`.
public enum TimingRating: String, Codable, Sendable, Hashable {
    case perfect
    case great
    case good
    case poor
    case wrongPitch
    case miss

    /// Normalized timing score (`0.0...1.0`) for this rating.
    public var timingScore: Double {
        switch self {
        case .perfect: return 1.0
        case .great: return 0.85
        case .good: return 0.65
        case .poor: return 0.30
        case .wrongPitch, .miss: return 0.0
        }
    }
}

/// Dynamic tempo-capped timing thresholds (in milliseconds) for a step.
public struct TimingWindows: Equatable, Sendable {
    public let stepIntervalMs: Double
    public let perfectMs: Double
    public let greatMs: Double
    public let goodMs: Double
    public let missMs: Double

    public init(bpm: Double, durationBeats: Double = 1.0) {
        let clampedBpm = min(max(bpm, 20.0), 300.0)
        let beats = max(durationBeats, 0.25)
        let interval = (60_000.0 / clampedBpm) * beats
        self.stepIntervalMs = interval
        self.perfectMs = min(0.15 * interval, 65.0)
        self.greatMs = min(0.30 * interval, 140.0)
        self.goodMs = min(0.45 * interval, 210.0)
        self.missMs = min(0.49 * interval, 350.0)
    }
}

/// Timestamped NoteOn attack used by `ScoringEngine`.
public struct AttackSample: Equatable, Sendable {
    public let midiNote: Int
    public let velocity: UInt8
    public let timestampSeconds: TimeInterval

    public init(midiNote: Int, velocity: UInt8, timestampSeconds: TimeInterval) {
        self.midiNote = midiNote
        self.velocity = velocity
        self.timestampSeconds = timestampSeconds
    }
}

/// Per-step scoring diagnostic output.
public struct StepResult: Identifiable, Codable, Sendable, Hashable {
    public var id: Int { stepIndex }
    public let stepIndex: Int
    public let expectedNotes: Set<Int>
    public let playedNotes: Set<Int>
    public let timingDeltaMs: Double?
    public let pitchMatched: Bool
    public let pitchAccuracy: Double
    public let timingScore: Double
    public let rating: TimingRating
    public let passed: Bool
    public let isRest: Bool

    public init(
        stepIndex: Int,
        expectedNotes: Set<Int>,
        playedNotes: Set<Int>,
        timingDeltaMs: Double?,
        pitchMatched: Bool,
        pitchAccuracy: Double,
        timingScore: Double,
        rating: TimingRating,
        passed: Bool,
        isRest: Bool = false
    ) {
        self.stepIndex = stepIndex
        self.expectedNotes = expectedNotes
        self.playedNotes = playedNotes
        self.timingDeltaMs = timingDeltaMs
        self.pitchMatched = pitchMatched
        self.pitchAccuracy = pitchAccuracy
        self.timingScore = timingScore
        self.rating = rating
        self.passed = passed
        self.isRest = isRest
    }
}

/// Aggregate session score (`60% Pitch + 40% Timing`) and pass-gate evaluation.
public struct SessionScoreResult: Codable, Sendable, Hashable {
    public let lessonId: String
    public let exerciseId: String
    public let bpm: Int
    public let targetBpm: Int
    public let passThreshold: Double
    public let pitchScore: Double
    public let timingScore: Double
    public let overallScore: Double
    public let passed: Bool
    public let stepResults: [StepResult]
    public let durationSeconds: TimeInterval

    public init(
        lessonId: String,
        exerciseId: String,
        bpm: Int,
        targetBpm: Int,
        passThreshold: Double,
        pitchScore: Double,
        timingScore: Double,
        overallScore: Double,
        passed: Bool,
        stepResults: [StepResult],
        durationSeconds: TimeInterval = 0
    ) {
        self.lessonId = lessonId
        self.exerciseId = exerciseId
        self.bpm = bpm
        self.targetBpm = targetBpm
        self.passThreshold = passThreshold
        self.pitchScore = pitchScore
        self.timingScore = timingScore
        self.overallScore = overallScore
        self.passed = passed
        self.stepResults = stepResults
        self.durationSeconds = durationSeconds
    }
}

/// Pure, attack-only MIDI drill evaluator supporting early-complete chord grouping and dynamic timing windows.
public enum ScoringEngine: Sendable {
    public static let pitchWeight: Double = 0.60
    public static let timingWeight: Double = 0.40

    /// Extracts valid NoteOn attack samples (`velocity > 0`), ignoring NoteOff and CC64 sustain pedal events.
    public static func attackSamples(from events: [MIDIEvent]) -> [AttackSample] {
        events.compactMap { event in
            switch event.kind {
            case .noteOn(let note, let velocity) where velocity > 0:
                return AttackSample(
                    midiNote: note,
                    velocity: velocity,
                    timestampSeconds: event.timestampSeconds
                )
            case .noteOn, .noteOff, .sustainPedal:
                return nil
            }
        }
        .sorted { $0.timestampSeconds < $1.timestampSeconds }
    }

    /// Checks whether a set of played MIDI notes satisfies a `DrillStep`'s `MatchingMode`.
    public static func matchesPitch(playedNotes: Set<Int>, for step: DrillStep) -> Bool {
        if step.isRest {
            return playedNotes.isEmpty
        }
        guard !playedNotes.isEmpty else { return false }

        let playedPCs = Set(playedNotes.map { PitchClass(midiNote: $0) })

        switch step.matchingMode {
        case .exactMidi:
            return playedNotes == step.expectedMidiNotes

        case .pitchClassSet:
            return playedPCs == step.expectedPitchClasses

        case .voicedChordWithBass:
            guard playedPCs == step.expectedPitchClasses else { return false }
            if let requiredBass = step.requiredBass, let lowest = playedNotes.min() {
                return PitchClass(midiNote: lowest) == requiredBass
            }
            return true

        case .tightRegisterWindow(let centerMidi, let maxRadius):
            guard playedPCs == step.expectedPitchClasses else { return false }
            guard playedNotes.allSatisfy({ abs($0 - centerMidi) <= maxRadius }) else { return false }
            if let requiredBass = step.requiredBass, let lowest = playedNotes.min() {
                return PitchClass(midiNote: lowest) == requiredBass
            }
            return true
        }
    }

    /// Evaluates a single `DrillStep` against grouped `AttackSample`s.
    public static func evaluateStep(
        _ step: DrillStep,
        playedAttacks: [AttackSample],
        expectedBeatSeconds: TimeInterval,
        bpm: Double,
        timingCalibrationOffsetMs: Double = 0
    ) -> StepResult {
        if step.isRest {
            if playedAttacks.isEmpty {
                return StepResult(
                    stepIndex: step.index,
                    expectedNotes: [],
                    playedNotes: [],
                    timingDeltaMs: 0,
                    pitchMatched: true,
                    pitchAccuracy: 1.0,
                    timingScore: 1.0,
                    rating: .perfect,
                    passed: true,
                    isRest: true
                )
            } else {
                let played = Set(playedAttacks.map(\.midiNote))
                return StepResult(
                    stepIndex: step.index,
                    expectedNotes: [],
                    playedNotes: played,
                    timingDeltaMs: nil,
                    pitchMatched: false,
                    pitchAccuracy: 0.0,
                    timingScore: 0.0,
                    rating: .wrongPitch,
                    passed: false,
                    isRest: true
                )
            }
        }

        guard !playedAttacks.isEmpty else {
            return StepResult(
                stepIndex: step.index,
                expectedNotes: step.expectedMidiNotes,
                playedNotes: [],
                timingDeltaMs: nil,
                pitchMatched: false,
                pitchAccuracy: 0.0,
                timingScore: 0.0,
                rating: .miss,
                passed: false,
                isRest: false
            )
        }

        let playedNotes = Set(playedAttacks.map(\.midiNote))
        let pitchMatched = matchesPitch(playedNotes: playedNotes, for: step)

        // Subtract user calibration offset from raw timestamps before computing timing delta.
        let calibratedMeanSeconds =
            playedAttacks.map { $0.timestampSeconds - (timingCalibrationOffsetMs / 1000.0) }.reduce(0, +) /
            Double(playedAttacks.count)
        let deltaMs = (calibratedMeanSeconds - expectedBeatSeconds) * 1000.0

        guard pitchMatched else {
            let accuracy: Double
            if step.matchingMode == .exactMidi {
                if step.expectedMidiNotes.count > 1 {
                    let overlap = step.expectedMidiNotes.intersection(playedNotes).count
                    let unionCount = step.expectedMidiNotes.union(playedNotes).count
                    accuracy = unionCount > 0 ? Double(overlap) / Double(unionCount) : 0.0
                } else {
                    accuracy = 0.0
                }
            } else {
                let playedPCs = Set(playedNotes.map { PitchClass(midiNote: $0) })
                let overlap = step.expectedPitchClasses.intersection(playedPCs).count
                let unionCount = step.expectedPitchClasses.union(playedPCs).count
                accuracy = unionCount > 0 ? Double(overlap) / Double(unionCount) : 0.0
            }
            return StepResult(
                stepIndex: step.index,
                expectedNotes: step.expectedMidiNotes,
                playedNotes: playedNotes,
                timingDeltaMs: deltaMs,
                pitchMatched: false,
                pitchAccuracy: accuracy,
                timingScore: 0.0,
                rating: .wrongPitch,
                passed: false,
                isRest: false
            )
        }

        let windows = TimingWindows(bpm: bpm, durationBeats: step.durationBeats)
        let absDelta = abs(deltaMs)
        let rating: TimingRating
        if absDelta <= windows.perfectMs {
            rating = .perfect
        } else if absDelta <= windows.greatMs {
            rating = .great
        } else if absDelta <= windows.goodMs {
            rating = .good
        } else {
            rating = .poor
        }

        return StepResult(
            stepIndex: step.index,
            expectedNotes: step.expectedMidiNotes,
            playedNotes: playedNotes,
            timingDeltaMs: deltaMs,
            pitchMatched: true,
            pitchAccuracy: 1.0,
            timingScore: rating.timingScore,
            rating: rating,
            passed: rating != .poor,
            isRest: false
        )
    }

    /// Aggregates per-step results into a final `SessionScoreResult` (`60% Pitch + 40% Timing`).
    public static func aggregateSession(
        sequence: DrillSequence,
        stepResults: [StepResult],
        bpm: Int,
        passThreshold: Double = 85.0,
        durationSeconds: TimeInterval = 0
    ) -> SessionScoreResult {
        guard !stepResults.isEmpty else {
            return SessionScoreResult(
                lessonId: sequence.lessonId,
                exerciseId: sequence.exerciseId,
                bpm: bpm,
                targetBpm: sequence.targetBpm,
                passThreshold: passThreshold,
                pitchScore: 0,
                timingScore: 0,
                overallScore: 0,
                passed: false,
                stepResults: [],
                durationSeconds: durationSeconds
            )
        }

        let count = Double(stepResults.count)
        let avgPitch = (stepResults.map(\.pitchAccuracy).reduce(0, +) / count) * 100.0
        let avgTiming = (stepResults.map(\.timingScore).reduce(0, +) / count) * 100.0
        let overall = (avgPitch * pitchWeight) + (avgTiming * timingWeight)
        let passed = overall >= passThreshold && bpm >= sequence.targetBpm

        return SessionScoreResult(
            lessonId: sequence.lessonId,
            exerciseId: sequence.exerciseId,
            bpm: bpm,
            targetBpm: sequence.targetBpm,
            passThreshold: passThreshold,
            pitchScore: avgPitch,
            timingScore: avgTiming,
            overallScore: overall,
            passed: passed,
            stepResults: stepResults,
            durationSeconds: durationSeconds
        )
    }

    /// Offline deterministic evaluation of a full `DrillSequence` against recorded `MIDIEvent`s.
    public static func evaluateSequence(
        _ sequence: DrillSequence,
        events: [MIDIEvent],
        clock: MetronomeClock,
        bpm: Int,
        passThreshold: Double = 85.0,
        strictness: StrictnessPreset = .standard,
        timingCalibrationOffsetMs: Double = 0
    ) -> SessionScoreResult {
        let attacks = attackSamples(from: events)
        let groupingWindowSeconds = strictness.chordGroupingWindowMs / 1000.0
        let calibrationSeconds = timingCalibrationOffsetMs / 1000.0

        var attackIndex = 0
        var results: [StepResult] = []
        results.reserveCapacity(sequence.steps.count)

        for step in sequence.steps {
            let expectedSeconds = HostClock.hostTicksToSeconds(clock.beatHostTime(forBeatOffset: step.beatOffset))
            let windows = TimingWindows(bpm: Double(bpm), durationBeats: step.durationBeats)
            let missWindowSeconds = windows.missMs / 1000.0
            let earliestSeconds = expectedSeconds - missWindowSeconds
            let latestSeconds = expectedSeconds + missWindowSeconds

            // Advance past attacks that occurred too early for this step.
            while attackIndex < attacks.count &&
                    (attacks[attackIndex].timestampSeconds - calibrationSeconds) < earliestSeconds {
                attackIndex += 1
            }

            if step.isRest {
                var intrudingAttacks: [AttackSample] = []
                while attackIndex < attacks.count &&
                        (attacks[attackIndex].timestampSeconds - calibrationSeconds) <= latestSeconds {
                    intrudingAttacks.append(attacks[attackIndex])
                    attackIndex += 1
                }
                results.append(
                    evaluateStep(
                        step,
                        playedAttacks: intrudingAttacks,
                        expectedBeatSeconds: expectedSeconds,
                        bpm: Double(bpm),
                        timingCalibrationOffsetMs: timingCalibrationOffsetMs
                    )
                )
                continue
            }

            // Collect chord/note attack group inside the step acceptance and grouping window.
            var stepAttacks: [AttackSample] = []
            if attackIndex < attacks.count {
                let firstCalibrated = attacks[attackIndex].timestampSeconds - calibrationSeconds
                if firstCalibrated <= latestSeconds {
                    let groupDeadline = min(latestSeconds, firstCalibrated + groupingWindowSeconds)
                    while attackIndex < attacks.count {
                        let candidate = attacks[attackIndex]
                        let candidateCalibrated = candidate.timestampSeconds - calibrationSeconds
                        guard candidateCalibrated <= groupDeadline else { break }
                        stepAttacks.append(candidate)
                        attackIndex += 1

                        // Early-complete as soon as the grouped chord satisfies the step.
                        let playedSet = Set(stepAttacks.map(\.midiNote))
                        if matchesPitch(playedNotes: playedSet, for: step) {
                            break
                        }
                    }
                }
            }

            results.append(
                evaluateStep(
                    step,
                    playedAttacks: stepAttacks,
                    expectedBeatSeconds: expectedSeconds,
                    bpm: Double(bpm),
                    timingCalibrationOffsetMs: timingCalibrationOffsetMs
                )
            )
        }

        let durationSeconds = sequence.totalBeats * (60.0 / Double(max(bpm, 20)))
        return aggregateSession(
            sequence: sequence,
            stepResults: results,
            bpm: bpm,
            passThreshold: passThreshold,
            durationSeconds: durationSeconds
        )
    }
}
