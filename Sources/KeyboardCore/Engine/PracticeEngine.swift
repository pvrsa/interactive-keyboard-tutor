import Foundation
import Observation

/// Discrete lifecycle state of `PracticeEngine`.
public enum PracticeState: String, Codable, Sendable, Hashable {
    case idle
    case countingIn
    case active
    case completed
}

/// Real-time `@MainActor @Observable` practice session engine with unified `MetronomeClock`,
/// early Beat-1 count-in acceptance, discrete beat/miss scheduling, and optional Speed Ladder.
@MainActor
@Observable
public final class PracticeEngine {
    // MARK: - Observable State

    public private(set) var state: PracticeState = .idle
    public private(set) var mode: PracticeMode = .warmup
    public private(set) var currentBpm: Int = 60
    public private(set) var activeSequence: DrillSequence?
    public private(set) var currentExerciseIndex: Int = 0
    public private(set) var totalExercisesCount: Int = 0
    public private(set) var currentStepIndex: Int = 0
    public private(set) var stepResults: [StepResult] = []
    public private(set) var completedResults: [SessionScoreResult] = []
    public private(set) var lastResult: SessionScoreResult?
    public private(set) var activeNotes: Set<Int> = []
    public private(set) var currentBeatSnapshot: BeatSnapshot?
    public private(set) var speedLadderEnabled: Bool = false
    public private(set) var handPracticeMode: HandPracticeMode = .bothHands
    public private(set) var loopEnabled: Bool = false

    // MARK: - Private Runtime State

    private let audioEngine: (any AudioEngineControlling)?
    private var queue: [DrillSequence] = []
    private var settings: AppSettings = AppSettings()
    private var passThreshold: Double = 85.0
    private var autoContinueSpeedLadder: Bool = false
    private var clock: MetronomeClock?
    private var pendingAttacks: [AttackSample] = []
    private var autoPlayedStepIndices: Set<Int> = []
    private var activeAutoNotes: Set<Int> = []
    private var tickerTask: Task<Void, Never>?

    public init(audioEngine: (any AudioEngineControlling)? = nil) {
        self.audioEngine = audioEngine
    }

    /// Read-only access to the live `MetronomeClock` for 60fps `TimelineView` rendering without reconstruction drift.
    public var activeClock: MetronomeClock? { clock }

    /// Current expected `DrillStep` while counting in or active.
    public var currentStep: DrillStep? {
        guard let seq = activeSequence,
              currentStepIndex >= 0,
              currentStepIndex < seq.steps.count else {
            return nil
        }
        return seq.steps[currentStepIndex]
    }

    /// Starts practice for a single `ExerciseSpec` within a `Lesson`.
    public func start(
        lesson: Lesson,
        exercise: ExerciseSpec,
        bpm: Int? = nil,
        mode: PracticeMode = .warmup,
        settings: AppSettings = AppSettings(),
        speedLadder: Bool = false,
        autoContinueSpeedLadder: Bool = false,
        handMode: HandPracticeMode = .bothHands,
        loopEnabled: Bool = false,
        startHostTime: UInt64? = nil
    ) {
        let sequence = DrillGenerator.generate(lessonId: lesson.id, exercise: exercise)
        start(
            sequences: [sequence],
            bpm: bpm ?? exercise.recommendedStartBpm,
            mode: mode,
            settings: settings,
            passThreshold: lesson.passThreshold,
            speedLadder: speedLadder,
            autoContinueSpeedLadder: autoContinueSpeedLadder,
            handMode: handMode,
            loopEnabled: loopEnabled,
            startHostTime: startHostTime
        )
    }

    /// Starts practice across one or more `ExerciseSpec`s within a `Lesson`.
    public func start(
        lesson: Lesson,
        exercises: [ExerciseSpec],
        bpm: Int? = nil,
        mode: PracticeMode = .warmup,
        settings: AppSettings = AppSettings(),
        speedLadder: Bool = false,
        autoContinueSpeedLadder: Bool = false,
        handMode: HandPracticeMode = .bothHands,
        loopEnabled: Bool = false,
        startHostTime: UInt64? = nil
    ) {
        let sequences = exercises.map { DrillGenerator.generate(lessonId: lesson.id, exercise: $0) }
        let startBpm = bpm ?? exercises.first?.recommendedStartBpm ?? 60
        start(
            sequences: sequences,
            bpm: startBpm,
            mode: mode,
            settings: settings,
            passThreshold: lesson.passThreshold,
            speedLadder: speedLadder,
            autoContinueSpeedLadder: autoContinueSpeedLadder,
            handMode: handMode,
            loopEnabled: loopEnabled,
            startHostTime: startHostTime
        )
    }

    /// Starts practice with pre-generated `DrillSequence`s and an optional deterministic `startHostTime`.
    public func start(
        sequences: [DrillSequence],
        bpm: Int? = nil,
        mode: PracticeMode = .warmup,
        settings: AppSettings = AppSettings(),
        passThreshold: Double = 85.0,
        speedLadder: Bool = false,
        autoContinueSpeedLadder: Bool = false,
        handMode: HandPracticeMode = .bothHands,
        loopEnabled: Bool = false,
        startHostTime: UInt64? = nil
    ) {
        stop(resetResults: true)
        guard let first = sequences.first, !first.steps.isEmpty else { return }

        self.handPracticeMode = handMode
        self.loopEnabled = loopEnabled
        self.queue = sequences.map { Self.applyHandMode(handMode, to: $0) }
        self.totalExercisesCount = self.queue.count
        self.currentExerciseIndex = 0
        self.mode = mode
        self.settings = settings
        self.passThreshold = passThreshold
        self.speedLadderEnabled = speedLadder
        self.autoContinueSpeedLadder = autoContinueSpeedLadder
        self.currentBpm = min(max(bpm ?? first.recommendedStartBpm, 20), 300)

        beginSequence(self.queue[0], startHostTime: startHostTime, scheduleTicker: startHostTime == nil)
    }

    /// Stops playback, silences metronome/notes, and returns to `.idle`.
    public func stop(resetResults: Bool = false) {
        tickerTask?.cancel()
        tickerTask = nil
        releaseAutoNotes(atHostTime: HostClock.nowHostTime())
        autoPlayedStepIndices.removeAll()
        audioEngine?.stopMetronome()
        audioEngine?.allNotesOff()
        clock = nil
        pendingAttacks.removeAll()
        state = .idle
        currentBeatSnapshot = nil
        if resetResults {
            completedResults.removeAll()
            lastResult = nil
            stepResults.removeAll()
            currentStepIndex = 0
        }
    }

    /// Feeds a live or test `MIDIEvent` into the engine.
    public func processMIDIEvent(_ event: MIDIEvent) {
        switch event.kind {
        case .noteOn(let note, let velocity) where velocity > 0:
            activeNotes.insert(note)
        case .noteOn(let note, _):
            activeNotes.remove(note)
            return
        case .noteOff(let note):
            activeNotes.remove(note)
            return
        case .sustainPedal:
            return
        }

        guard state == .countingIn || state == .active,
              let sequence = activeSequence,
              let clock else {
            return
        }

        // Advance any expired steps or pending chord groups up to the event timestamp.
        tick(atHostTime: event.hostTime)

        guard (state == .countingIn || state == .active),
              currentStepIndex < sequence.steps.count else {
            return
        }

        guard case .noteOn(let note, let velocity) = event.kind, velocity > 0 else {
            return
        }

        let attack = AttackSample(
            midiNote: note,
            velocity: velocity,
            timestampSeconds: event.timestampSeconds
        )
        handleAttack(attack, in: sequence, clock: clock)
    }

    /// Advances discrete beat state, expires missed steps, and finalizes timed-out chord groups.
    public func tick(atHostTime now: UInt64) {
        guard (state == .countingIn || state == .active),
              let sequence = activeSequence,
              let clock else {
            return
        }

        let snapshot = clock.beatSnapshot(atHostTime: now)
        currentBeatSnapshot = snapshot

        if state == .countingIn && !snapshot.isCountingIn && !snapshot.isBeforeStart {
            state = .active
        }

        let nowSeconds = HostClock.hostTicksToSeconds(now)
        let calibrationSeconds = settings.timingCalibrationOffsetMs / 1000.0
        let groupingWindowSeconds = settings.strictness.chordGroupingWindowMs / 1000.0

        while (state == .countingIn || state == .active),
              currentStepIndex < sequence.steps.count {
            let step = sequence.steps[currentStepIndex]
            let expectedSeconds = HostClock.hostTicksToSeconds(
                clock.beatHostTime(forBeatOffset: step.beatOffset)
            )
            let windows = TimingWindows(bpm: Double(currentBpm), durationBeats: step.durationBeats)
            let missDeadlineSeconds = expectedSeconds + (windows.missMs / 1000.0)

            // Trigger auto-accompaniment notes for the automated hand once the step beat arrives.
            if handPracticeMode != .bothHands,
               !autoPlayedStepIndices.contains(step.index),
               nowSeconds >= expectedSeconds - 0.015 {
                let (_, autoNotes) = step.splitNotes(for: handPracticeMode)
                if !autoNotes.isEmpty {
                    triggerAutoNotes(autoNotes, atHostTime: now)
                }
                autoPlayedStepIndices.insert(step.index)

                // If this step has no notes for the practiced hand, advance cleanly without scoring a miss.
                if step.expectedMidiNotes.isEmpty && !step.isRest {
                    pendingAttacks.removeAll()
                    currentStepIndex += 1
                    if currentStepIndex >= sequence.steps.count {
                        finishCurrentSequence(sequence)
                        return
                    }
                    continue
                }
            }

            // Finalize a pending partial chord once its grouping window expires.
            if let firstPending = pendingAttacks.first {
                let firstCalibrated = firstPending.timestampSeconds - calibrationSeconds
                if (nowSeconds - calibrationSeconds) > min(missDeadlineSeconds, firstCalibrated + groupingWindowSeconds) {
                    if mode == .warmup && !step.isRest {
                        // In Warmup (wait-for-note) mode, discard the incomplete roll and stay on this step.
                        pendingAttacks.removeAll()
                        break
                    }
                    if finalizeCurrentStep(step: step, attacks: pendingAttacks, expectedSeconds: expectedSeconds) {
                        return
                    }
                    continue
                }
            }

            // Expire rest or unplayed step past its miss deadline (Exam mode or rests only).
            if (nowSeconds - calibrationSeconds) > missDeadlineSeconds {
                if step.isRest {
                    if finalizeCurrentStep(step: step, attacks: [], expectedSeconds: expectedSeconds) {
                        return
                    }
                    continue
                } else if mode == .exam {
                    if finalizeCurrentStep(step: step, attacks: pendingAttacks, expectedSeconds: expectedSeconds) {
                        return
                    }
                    continue
                }
            }

            break
        }
    }

    // MARK: - Internal Execution

    private func beginSequence(
        _ sequence: DrillSequence,
        startHostTime: UInt64?,
        scheduleTicker: Bool
    ) {
        activeSequence = sequence
        currentStepIndex = 0
        stepResults = []
        pendingAttacks.removeAll()
        releaseAutoNotes(atHostTime: HostClock.nowHostTime())
        autoPlayedStepIndices.removeAll()

        let resolvedStart = startHostTime ?? MetronomeClock.scheduledStartHostTime()
        let countInBars = max(0, min(settings.countInBars, 2))
        let newClock = MetronomeClock(
            bpm: Double(currentBpm),
            timeSignature: sequence.timeSignature,
            countInBars: countInBars,
            startHostTime: resolvedStart
        )
        self.clock = newClock
        self.currentBeatSnapshot = newClock.beatSnapshot(atHostTime: resolvedStart)
        self.state = countInBars > 0 ? .countingIn : .active

        audioEngine?.startMetronome(
            bpm: Double(currentBpm),
            beatsPerBar: sequence.timeSignature.beatsPerBar,
            secondaryAccentBeat: sequence.timeSignature.secondaryAccentBeat,
            subdivision: settings.metronomeSubdivision,
            startHostTime: resolvedStart
        )

        if scheduleTicker {
            scheduleDiscreteTicker()
        }
    }

    private func handleAttack(
        _ attack: AttackSample,
        in sequence: DrillSequence,
        clock: MetronomeClock
    ) {
        let calibrationSeconds = settings.timingCalibrationOffsetMs / 1000.0
        let groupingWindowSeconds = settings.strictness.chordGroupingWindowMs / 1000.0

        while currentStepIndex < sequence.steps.count && (state == .countingIn || state == .active) {
            let step = sequence.steps[currentStepIndex]
            let expectedSeconds = HostClock.hostTicksToSeconds(
                clock.beatHostTime(forBeatOffset: step.beatOffset)
            )
            let windows = TimingWindows(bpm: Double(currentBpm), durationBeats: step.durationBeats)
            let missWindowSeconds = windows.missMs / 1000.0
            let earliestSeconds = expectedSeconds - missWindowSeconds
            let latestSeconds = expectedSeconds + missWindowSeconds
            let calibratedAttack = attack.timestampSeconds - calibrationSeconds

            // Early count-in attacks before Step 0's acceptance boundary are ignored.
            if calibratedAttack < earliestSeconds {
                return
            }

            // Early Beat-1 count-in acceptance boundary transitions into active play.
            if state == .countingIn && currentStepIndex == 0 && calibratedAttack >= earliestSeconds {
                state = .active
            }

            if calibratedAttack > latestSeconds && (mode == .exam || step.isRest) {
                if finalizeCurrentStep(step: step, attacks: pendingAttacks, expectedSeconds: expectedSeconds) {
                    return
                }
                continue
            }

            if step.isRest {
                _ = finalizeCurrentStep(step: step, attacks: [attack], expectedSeconds: expectedSeconds)
                return
            }

            if let firstPending = pendingAttacks.first {
                let firstCalibrated = firstPending.timestampSeconds - calibrationSeconds
                if calibratedAttack - firstCalibrated > groupingWindowSeconds {
                    if mode == .warmup {
                        // Reset the incomplete attempt and start a fresh chord group for this step.
                        pendingAttacks.removeAll()
                    } else {
                        if finalizeCurrentStep(step: step, attacks: pendingAttacks, expectedSeconds: expectedSeconds) {
                            return
                        }
                        continue
                    }
                }
            }

            pendingAttacks.append(attack)
            let playedSet = Set(pendingAttacks.map(\.midiNote))

            // Early-complete as soon as the grouped chord satisfies the step.
            if ScoringEngine.matchesPitch(playedNotes: playedSet, for: step) {
                triggerAutoAccompanimentIfNeeded(for: step, atHostTime: attackHostTime(from: attack))
                _ = finalizeCurrentStep(step: step, attacks: pendingAttacks, expectedSeconds: expectedSeconds)
                return
            }

            // Fail single-note exact steps immediately in Exam mode; in Warmup mode clear and wait for the right note.
            if step.expectedMidiNotes.count == 1 && step.matchingMode == .exactMidi {
                if mode == .warmup {
                    pendingAttacks.removeAll()
                    return
                }
                triggerAutoAccompanimentIfNeeded(for: step, atHostTime: attackHostTime(from: attack))
                _ = finalizeCurrentStep(step: step, attacks: pendingAttacks, expectedSeconds: expectedSeconds)
                return
            }

            // In Warmup mode, if a multi-note attempt already includes a wrong pitch, clear it so the player can retry cleanly.
            if mode == .warmup {
                let isValidSubset: Bool
                switch step.matchingMode {
                case .exactMidi:
                    isValidSubset = playedSet.isSubset(of: step.expectedMidiNotes)
                case .pitchClassSet, .voicedChordWithBass, .tightRegisterWindow:
                    let playedPCs = Set(playedSet.map { PitchClass(midiNote: $0) })
                    isValidSubset = playedPCs.isSubset(of: step.expectedPitchClasses)
                }
                if !isValidSubset {
                    pendingAttacks.removeAll()
                }
            }

            return
        }
    }

    /// Returns `true` if finalizing this step completed/restarted the sequence so callers must exit their loop.
    private func finalizeCurrentStep(
        step: DrillStep,
        attacks: [AttackSample],
        expectedSeconds: TimeInterval
    ) -> Bool {
        let result = ScoringEngine.evaluateStep(
            step,
            playedAttacks: attacks,
            expectedBeatSeconds: expectedSeconds,
            bpm: Double(currentBpm),
            timingCalibrationOffsetMs: settings.timingCalibrationOffsetMs
        )
        stepResults.append(result)
        pendingAttacks.removeAll()
        currentStepIndex += 1

        if let sequence = activeSequence, currentStepIndex >= sequence.steps.count {
            finishCurrentSequence(sequence)
            return true
        }
        return false
    }

    private func finishCurrentSequence(_ sequence: DrillSequence) {
        let durationSeconds = sequence.totalBeats * (60.0 / Double(max(currentBpm, 20)))
        let sessionResult = ScoringEngine.aggregateSession(
            sequence: sequence,
            stepResults: stepResults,
            bpm: currentBpm,
            passThreshold: passThreshold,
            durationSeconds: durationSeconds
        )
        lastResult = sessionResult
        completedResults.append(sessionResult)

        // Advance to next queued exercise if running a multi-exercise selection.
        if currentExerciseIndex + 1 < queue.count {
            currentExerciseIndex += 1
            let nextSeq = queue[currentExerciseIndex]
            let nextStart = MetronomeClock.scheduledStartHostTime()
            beginSequence(nextSeq, startHostTime: nextStart, scheduleTicker: tickerTask != nil)
            return
        }

        // Handle Speed Ladder (+5 BPM per clean rep up to targetBpm), unified with A-B bar looping.
        if speedLadderEnabled &&
            sessionResult.overallScore >= passThreshold &&
            currentBpm < sequence.targetBpm {
            let nextBpm = min(currentBpm + 5, sequence.targetBpm)
            currentBpm = nextBpm

            if loopEnabled || autoContinueSpeedLadder {
                audioEngine?.updateMetronome(
                    bpm: Double(nextBpm),
                    beatsPerBar: sequence.timeSignature.beatsPerBar,
                    secondaryAccentBeat: sequence.timeSignature.secondaryAccentBeat,
                    subdivision: settings.metronomeSubdivision
                )
                let nextStart = MetronomeClock.scheduledStartHostTime()
                beginSequence(sequence, startHostTime: nextStart, scheduleTicker: tickerTask != nil)
                return
            }
        } else if loopEnabled {
            // Keep looping at currentBpm (below pass threshold, already at targetBpm, or Speed Ladder off).
            let nextStart = MetronomeClock.scheduledStartHostTime()
            beginSequence(sequence, startHostTime: nextStart, scheduleTicker: tickerTask != nil)
            return
        }

        tickerTask?.cancel()
        tickerTask = nil
        audioEngine?.stopMetronome()
        state = .completed
    }

    private func scheduleDiscreteTicker() {
        tickerTask?.cancel()
        tickerTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                let now = HostClock.nowHostTime()
                self.tick(atHostTime: now)

                guard (self.state == .countingIn || self.state == .active),
                      let nextWakeHost = self.nextDiscreteWakeHostTime(after: now) else {
                    return
                }

                let waitTicks = nextWakeHost > now ? nextWakeHost - now : 0
                let waitSeconds = max(0.002, HostClock.hostTicksToSeconds(waitTicks))
                let nanos = UInt64(waitSeconds * 1_000_000_000.0)
                try? await Task.sleep(nanoseconds: nanos)
            }
        }
    }

    private func nextDiscreteWakeHostTime(after now: UInt64) -> UInt64? {
        guard let sequence = activeSequence, let clock else { return nil }
        let snapshot = clock.beatSnapshot(atHostTime: now)
        let nextWholeBeat = floor(snapshot.sessionBeat + 1e-6) + 1.0
        var candidate = clock.sessionBeatHostTime(forSessionBeat: nextWholeBeat)

        if currentStepIndex < sequence.steps.count {
            let step = sequence.steps[currentStepIndex]
            let stepHost = clock.beatHostTime(forBeatOffset: step.beatOffset)
            let windows = TimingWindows(bpm: Double(currentBpm), durationBeats: step.durationBeats)
            let calibrationTicks = HostClock.secondsToHostTicks(max(0, settings.timingCalibrationOffsetMs / 1000.0))
            let missTicks = HostClock.secondsToHostTicks(windows.missMs / 1000.0)
            let stepMissDeadline = stepHost &+ missTicks &+ calibrationTicks
            if stepMissDeadline > now && stepMissDeadline < candidate {
                candidate = stepMissDeadline
            }

            if let firstPending = pendingAttacks.first {
                let groupWindowSeconds = settings.strictness.chordGroupingWindowMs / 1000.0
                let groupDeadlineHost = HostClock.secondsToHostTicks(firstPending.timestampSeconds + groupWindowSeconds)
                if groupDeadlineHost > now && groupDeadlineHost < candidate {
                    candidate = groupDeadlineHost
                }
            }
        }

        return candidate
    }

    // MARK: - Hand-Split Play-Along Helpers

    private func attackHostTime(from attack: AttackSample) -> UInt64 {
        HostClock.secondsToHostTicks(attack.timestampSeconds)
    }

    private func triggerAutoAccompanimentIfNeeded(for step: DrillStep, atHostTime hostTime: UInt64) {
        guard handPracticeMode != .bothHands,
              !autoPlayedStepIndices.contains(step.index) else { return }
        let (_, autoNotes) = step.splitNotes(for: handPracticeMode)
        if !autoNotes.isEmpty {
            triggerAutoNotes(autoNotes, atHostTime: hostTime)
        }
        autoPlayedStepIndices.insert(step.index)
    }

    private func triggerAutoNotes(_ notes: Set<Int>, atHostTime hostTime: UInt64) {
        releaseAutoNotes(atHostTime: hostTime)
        guard let audioEngine else { return }
        for note in notes.sorted() {
            audioEngine.handleRealtimeEvent(
                MIDIEvent(kind: .noteOn(note: note, velocity: 72), channel: 1, hostTime: hostTime)
            )
            activeAutoNotes.insert(note)
        }
    }

    private func releaseAutoNotes(atHostTime hostTime: UInt64) {
        guard !activeAutoNotes.isEmpty else { return }
        if let audioEngine {
            for note in activeAutoNotes.sorted() {
                audioEngine.handleRealtimeEvent(
                    MIDIEvent(kind: .noteOff(note: note), channel: 1, hostTime: hostTime)
                )
            }
        }
        activeAutoNotes.removeAll()
    }

    public static func applyHandMode(_ mode: HandPracticeMode, to sequence: DrillSequence) -> DrillSequence {
        guard mode != .bothHands, sequence.hasTwoHands else { return sequence }
        let mappedSteps = sequence.steps.map { step -> DrillStep in
            let (player, _) = step.splitNotes(for: mode)
            let playerPitches = step.expectedSpelledPitches.filter { player.contains($0.midiNote) }
            let playerPCs = Set(player.map { PitchClass(midiNote: $0) })
            return DrillStep(
                id: step.id,
                index: step.index,
                beatOffset: step.beatOffset,
                durationBeats: step.durationBeats,
                expectedSpelledPitches: playerPitches,
                expectedMidiNotes: player,
                expectedPitchClasses: playerPCs,
                leftHandNotes: step.leftHandNotes,
                rightHandNotes: step.rightHandNotes,
                requiredBass: mode == .rightWithAutoLH ? nil : step.requiredBass,
                matchingMode: step.matchingMode,
                label: step.label,
                sublabel: step.sublabel,
                fingeringHint: step.fingeringHint.filter { player.contains($0.key) },
                staffPrompt: step.staffPrompt,
                isRest: step.isRest
            )
        }
        return DrillSequence(
            lessonId: sequence.lessonId,
            exerciseId: sequence.exerciseId,
            title: sequence.title,
            steps: mappedSteps,
            totalBeats: sequence.totalBeats,
            timeSignature: sequence.timeSignature,
            recommendedStartBpm: sequence.recommendedStartBpm,
            targetBpm: sequence.targetBpm
        )
    }
}
