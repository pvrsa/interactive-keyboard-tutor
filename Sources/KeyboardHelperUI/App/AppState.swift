import AppKit
import Foundation
import KeyboardCore
import Observation
import os

/// Top-level navigation destinations in the application sidebar.
public enum SidebarDestination: Hashable, Sendable {
    case freePlay
    case flashcards
    case lesson(String)
    case settings
}

/// Active segment inside `LessonView`.
public enum LessonTab: String, CaseIterable, Sendable {
    case theory = "Theory"
    case practice = "Practice"
}

/// Discrete-event `@MainActor @Observable` application coordinator.
/// Holds hardware contracts, practice state, active notes, chord detection, and persisted progress.
/// Never updates `@Observable` properties on a 60fps timer.
@MainActor
@Observable
public final class AppState {
    // MARK: - Dependencies

    public let midiInput: any MIDIInputProviding
    public let audioEngine: any AudioEngineControlling
    public let progressStore: ProgressStore
    public let practiceEngine: PracticeEngine
    public let examplePlayer: ExamplePlayer
    public let flashcardEngine: FlashcardEngine

    // MARK: - Persisted State

    public private(set) var userProgress: UserProgress

    // MARK: - Navigation & Selection

    public var selectedDestination: SidebarDestination
    public private(set) var selectedLessonId: String
    public private(set) var selectedExerciseIndex: Int = 0
    public var lessonTab: LessonTab = .theory

    // MARK: - Transport & Practice Configuration

    public var practiceMode: PracticeMode = .warmup
    public private(set) var bpm: Int
    public private(set) var timeSignature: TimeSignature
    public var speedLadderEnabled: Bool = false
    public var handPracticeMode: HandPracticeMode = .bothHands
    public var isLoopEnabled: Bool = false
    public var loopBarStart: Int = 1
    public var loopBarEnd: Int = 1
    public var transposeSemitones: Int = 0
    public var freePlayKeyRoot: PitchClass? = nil
    public var freePlayScaleType: ScaleType = .major
    public private(set) var customDrillSequence: DrillSequence?
    private var cachedPreviewSequence: DrillSequence?
    private var cachedTransposedKey: (lessonId: String, exerciseId: String, semitones: Int, preferFlats: Bool)?
    private var cachedTransposedSequence: DrillSequence?

    // MARK: - Live Discrete MIDI / QWERTY State

    public private(set) var activeMidiNotes: Set<Int> = []
    public private(set) var lastVelocity: UInt8 = 0
    public private(set) var sustainPedalDown: Bool = false
    public private(set) var detectedChord: DetectedChord?
    public private(set) var detectedInterval: String?

    public private(set) var qwertyModeEnabled: Bool = false
    public var qwertyOctaveOffset: Int = 0
    public private(set) var activeQwertyKeys: [String: Int] = [:]

    // MARK: - Free-Play Metronome State

    public private(set) var isFreePlayMetronomeRunning: Bool = false
    public private(set) var freePlayMetronomeClock: MetronomeClock?

    // MARK: - Modal / Focus Guard

    public var isModalOpen: Bool = false

    // MARK: - Private Observation State

    private var recordedResultCount: Int = 0
    private var lastObservedConnected: Bool
    private let cleanup = ObserverCleanup()

    /// QWERTY layout mapping (`A S D F G H J K L` white keys + `W E T Y U O P` black keys).
    public static let qwertySemitoneMap: [String: Int] = [
        "a": 0,   // C
        "w": 1,   // C#
        "s": 2,   // D
        "e": 3,   // D#
        "d": 4,   // E
        "f": 5,   // F
        "t": 6,   // F#
        "g": 7,   // G
        "y": 8,   // G#
        "h": 9,   // A
        "u": 10,  // A#
        "j": 11,  // B
        "k": 12,  // C+1
        "o": 13,  // C#+1
        "l": 14,  // D+1
        "p": 15   // D#+1
    ]

    public init(
        midiInput: any MIDIInputProviding,
        audioEngine: any AudioEngineControlling,
        progressStore: ProgressStore = ProgressStore(),
        observeLifecycleNotifications: Bool = true
    ) {
        self.midiInput = midiInput
        self.audioEngine = audioEngine
        self.progressStore = progressStore

        let loadedProgress = progressStore.load()
        self.userProgress = loadedProgress

        let firstLesson = CurriculumCatalog.allLessons.first
        let initialLessonId = firstLesson?.id ?? "m1-l1"
        let initialExercise = firstLesson?.exercises.first
        self.selectedLessonId = initialLessonId
        self.selectedDestination = .lesson(initialLessonId)
        self.bpm = Self.clampBpm(initialExercise?.recommendedStartBpm ?? 80)
        self.timeSignature = initialExercise?.timeSignature ?? .fourFour
        if let initialExercise {
            self.cachedPreviewSequence = DrillGenerator.generate(lessonId: initialLessonId, exercise: initialExercise)
        }

        self.practiceEngine = PracticeEngine(audioEngine: audioEngine)
        self.examplePlayer = ExamplePlayer(audioEngine: audioEngine)
        self.flashcardEngine = FlashcardEngine()
        self.flashcardEngine.preferFlats = loadedProgress.settings.preferFlats
        self.lastObservedConnected = midiInput.isConnected

        applyAudioSettings(loadedProgress.settings)
        if let savedDeviceID = loadedProgress.settings.selectedMidiSourceID {
            midiInput.selectDevice(savedDeviceID)
        }

        // Low-latency real-time audio path: zero actor hops.
        midiInput.onRealtimeAudioEvent = { [weak audioEngine] event in
            audioEngine?.handleRealtimeEvent(event)
        }

        // Discrete UI & scoring path on @MainActor.
        midiInput.onUIEvent = { [weak self] event in
            self?.handleIncomingUIEvent(event)
        }

        if observeLifecycleNotifications {
            startObservers()
        }
    }

    deinit {
        cleanup.invalidate()
    }

    // MARK: - Computed Helpers

    public var currentLesson: Lesson {
        CurriculumCatalog.lesson(id: selectedLessonId)
            ?? CurriculumCatalog.allLessons[0]
    }

    public var currentExercise: ExerciseSpec {
        let exercises = currentLesson.exercises
        guard !exercises.isEmpty else {
            return ExerciseSpec(
                id: "fallback",
                title: "Practice",
                hand: .right,
                kind: .scaleAscendingDescending
            )
        }
        let safeIndex = min(max(0, selectedExerciseIndex), exercises.count - 1)
        return exercises[safeIndex]
    }

    public var currentSequenceForDisplay: DrillSequence {
        if let active = practiceEngine.activeSequence,
           practiceEngine.state != .idle {
            return active
        }
        let base = currentBaseSequence
        if isLoopEnabled && base.barCount >= 2 {
            let safeStart = min(max(1, loopBarStart), base.barCount)
            let safeEnd = min(max(safeStart, loopBarEnd), base.barCount)
            return base.sliced(bars: safeStart...safeEnd)
        }
        return base
    }

    /// Full un-sliced sequence for the current exercise (or active weak-spot drill),
    /// with live key-aware transposition applied.
    public var currentBaseSequence: DrillSequence {
        if let customDrillSequence {
            return transposeSemitones == 0
                ? customDrillSequence
                : customDrillSequence.transposed(by: transposeSemitones)
        }
        let raw: DrillSequence
        if let cached = cachedPreviewSequence,
           cached.lessonId == currentLesson.id,
           cached.exerciseId == currentExercise.id {
            raw = cached
        } else {
            raw = DrillGenerator.generate(lessonId: currentLesson.id, exercise: currentExercise)
        }
        guard transposeSemitones != 0 else { return raw }

        let key = (
            lessonId: raw.lessonId,
            exerciseId: raw.exerciseId,
            semitones: transposeSemitones,
            preferFlats: userProgress.settings.preferFlats
        )
        if let cachedKey = cachedTransposedKey,
           cachedKey == key,
           let cachedTransposedSequence {
            return cachedTransposedSequence
        }
        let transposed = raw.transposed(by: transposeSemitones)
        cachedTransposedKey = key
        cachedTransposedSequence = transposed
        return transposed
    }

    /// Sets the live transposition offset in semitones (`-6...6`).
    public func setTransposeSemitones(_ semitones: Int) {
        let clamped = min(max(semitones, -6), 6)
        guard clamped != transposeSemitones else { return }
        transposeSemitones = clamped
        cachedTransposedKey = nil
        cachedTransposedSequence = nil
    }

    /// Roman numeral for the currently detected Free Play chord when a key is locked.
    public var detectedRomanNumeral: String? {
        guard let root = freePlayKeyRoot, let detected = detectedChord else { return nil }
        return ChordDetector.romanNumeral(
            for: detected.symbol,
            inKey: root,
            scaleType: freePlayScaleType,
            preferFlats: userProgress.settings.preferFlats
        )
    }

    /// In-key MIDI notes softly tinted on the keyboard when Free Play "Lock to Key" is active.
    public var inKeyHighlightNotes: Set<Int> {
        guard selectedDestination == .freePlay, let root = freePlayKeyRoot else { return [] }
        let pcs = Set(Scale(root: root, type: freePlayScaleType).pitchClasses)
        let range = userProgress.settings.keyboardRange.midiRange
        return Set(range.filter { pcs.contains(PitchClass(midiNote: $0)) })
    }

    public var isPracticeRunning: Bool {
        practiceEngine.state == .countingIn || practiceEngine.state == .active
    }

    public var isSettingsActive: Bool {
        selectedDestination == .settings
    }

    public var canUseBareSpaceShortcut: Bool {
        !qwertyModeEnabled && !isSettingsActive && !isModalOpen
    }

    /// Returns the live `MetronomeClock` directly for `TimelineView` / `Canvas` evaluation
    /// without reconstruction drift or 60fps `@Observable` updates.
    public var activeMetronomeClock: MetronomeClock? {
        if practiceEngine.state == .countingIn || practiceEngine.state == .active,
           let clock = practiceEngine.activeClock {
            return clock
        }
        if isFreePlayMetronomeRunning {
            return freePlayMetronomeClock
        }
        return nil
    }

    // MARK: - Navigation & Selection

    public func selectDestination(_ destination: SidebarDestination) {
        if selectedDestination == destination { return }
        stopPracticeAndSilence(resetResults: true)
        selectedDestination = destination

        if case .lesson(let lessonId) = destination {
            configureSelectedLesson(lessonId: lessonId, exerciseIndex: 0)
        }
    }

    public func selectLesson(id: String, exerciseIndex: Int = 0) {
        stopPracticeAndSilence(resetResults: true)
        selectedDestination = .lesson(id)
        configureSelectedLesson(lessonId: id, exerciseIndex: exerciseIndex)
    }

    public func selectExercise(at index: Int) {
        let exercises = currentLesson.exercises
        guard !exercises.isEmpty else { return }
        let clamped = min(max(0, index), exercises.count - 1)
        stopPracticeAndSilence(resetResults: true)
        self.selectedExerciseIndex = clamped
        self.customDrillSequence = nil
        let spec = exercises[clamped]
        self.cachedPreviewSequence = DrillGenerator.generate(lessonId: currentLesson.id, exercise: spec)
        resetLoopAndHandMode(for: self.cachedPreviewSequence)
        bpm = Self.clampBpm(spec.recommendedStartBpm)
        timeSignature = spec.timeSignature
    }

    // MARK: - Practice Lifecycle

    public func startPractice(startHostTime: UInt64? = nil) {
        examplePlayer.stop()
        stopFreePlayMetronome()
        silenceAllNotes()
        recordedResultCount = 0

        let baseSeq = currentBaseSequence
        let effectiveSeq: DrillSequence
        if isLoopEnabled && baseSeq.barCount >= 2 {
            let safeStart = min(max(1, loopBarStart), baseSeq.barCount)
            let safeEnd = min(max(safeStart, loopBarEnd), baseSeq.barCount)
            effectiveSeq = baseSeq.sliced(bars: safeStart...safeEnd)
        } else {
            effectiveSeq = baseSeq
        }

        let effectiveHandMode: HandPracticeMode = effectiveSeq.hasTwoHands ? handPracticeMode : .bothHands

        practiceEngine.start(
            sequences: [effectiveSeq],
            bpm: bpm,
            mode: practiceMode,
            settings: userProgress.settings,
            passThreshold: currentLesson.passThreshold,
            speedLadder: speedLadderEnabled,
            autoContinueSpeedLadder: false,
            handMode: effectiveHandMode,
            loopEnabled: isLoopEnabled && baseSeq.barCount >= 2,
            startHostTime: startHostTime
        )
    }

    public func stopPractice() {
        practiceEngine.stop(resetResults: false)
        examplePlayer.stop()
        silenceAllNotes()
        syncCompletedResults()
    }

    public func retryPractice(startHostTime: UInt64? = nil) {
        practiceEngine.stop(resetResults: true)
        examplePlayer.stop()
        silenceAllNotes()
        startPractice(startHostTime: startHostTime)
    }

    public func startWeakSpotDrill(startHostTime: UInt64? = nil) {
        guard let result = practiceEngine.lastResult else { return }
        let baseSequence = practiceEngine.activeSequence
            ?? customDrillSequence
            ?? DrillGenerator.generate(lessonId: currentLesson.id, exercise: currentExercise)
        guard let weakSeq = DrillGenerator.generateWeakSpotDrill(from: result, baseSequence: baseSequence) else {
            return
        }
        customDrillSequence = weakSeq
        bpm = Self.clampBpm(weakSeq.recommendedStartBpm)
        timeSignature = weakSeq.timeSignature
        startPractice(startHostTime: startHostTime)
    }

    public func clearWeakSpotDrill() {
        stopPractice()
        customDrillSequence = nil
        bpm = Self.clampBpm(currentExercise.recommendedStartBpm)
        timeSignature = currentExercise.timeSignature
    }

    /// Deterministic test helper to advance practice timers and flush persisted results synchronously.
    public func tickPractice(atHostTime hostTime: UInt64) {
        practiceEngine.tick(atHostTime: hostTime)
        syncCompletedResults()
    }

    // MARK: - Example Playback

    public func toggleExamplePlayback() {
        if examplePlayer.isPlaying {
            examplePlayer.stop()
            silenceAllNotes()
            return
        }
        stopPractice()
        stopFreePlayMetronome()
        let sequence = currentSequenceForDisplay
        examplePlayer.play(sequence: sequence, bpm: bpm)
    }

    public func playDiagramPreview(_ diagram: KeyboardDiagram) {
        stopPractice()
        stopFreePlayMetronome()
        silenceAllNotes()
        examplePlayer.play(diagram: diagram)
    }

    public func startFlashcards(atHostTime hostTime: UInt64 = HostClock.nowHostTime()) {
        stopPracticeAndSilence(resetResults: false)
        flashcardEngine.preferFlats = userProgress.settings.preferFlats
        flashcardEngine.start(atHostTime: hostTime)
    }

    public func stopFlashcards() {
        flashcardEngine.stop()
        stopFreePlayMetronome()
    }

    public func toggleFlashcards() {
        if flashcardEngine.isRunning {
            stopFlashcards()
        } else {
            startFlashcards()
        }
    }

    // MARK: - Free Play Metronome

    public func toggleFreePlayMetronome() {
        if isFreePlayMetronomeRunning {
            stopFreePlayMetronome()
        } else {
            startFreePlayMetronome()
        }
    }

    public func startFreePlayMetronome() {
        guard !isPracticeRunning else { return }
        examplePlayer.stop()
        let startHost = MetronomeClock.scheduledStartHostTime()
        let clock = MetronomeClock(
            bpm: Double(bpm),
            timeSignature: timeSignature,
            countInBars: 0,
            startHostTime: startHost
        )
        freePlayMetronomeClock = clock
        isFreePlayMetronomeRunning = true
        audioEngine.startMetronome(
            bpm: Double(bpm),
            beatsPerBar: timeSignature.beatsPerBar,
            secondaryAccentBeat: timeSignature.secondaryAccentBeat,
            subdivision: userProgress.settings.metronomeSubdivision,
            startHostTime: startHost
        )
    }

    public func stopFreePlayMetronome() {
        guard isFreePlayMetronomeRunning || freePlayMetronomeClock != nil else { return }
        isFreePlayMetronomeRunning = false
        freePlayMetronomeClock = nil
        audioEngine.stopMetronome()
    }

    // MARK: - Transport Controls

    public func setBpm(_ newBpm: Int) {
        let clamped = Self.clampBpm(newBpm)
        guard bpm != clamped else { return }
        bpm = clamped
        if isFreePlayMetronomeRunning, let existing = freePlayMetronomeClock {
            let now = HostClock.nowHostTime()
            freePlayMetronomeClock = existing.withUpdatedBpm(Double(clamped), atHostTime: now)
            audioEngine.updateMetronome(
                bpm: Double(clamped),
                beatsPerBar: timeSignature.beatsPerBar,
                secondaryAccentBeat: timeSignature.secondaryAccentBeat,
                subdivision: userProgress.settings.metronomeSubdivision
            )
        }
    }

    public func setTimeSignature(_ signature: TimeSignature) {
        guard timeSignature != signature else { return }
        timeSignature = signature
        if isFreePlayMetronomeRunning {
            startFreePlayMetronome()
        }
    }

    public func setSubdivision(_ subdivision: Int) {
        let clamped = (subdivision == 2) ? 2 : 1
        updateSettings { $0.metronomeSubdivision = clamped }
    }

    public func toggleSynthMute() {
        updateSettings { $0.synthEnabled.toggle() }
    }

    public func setSynthVolume(_ volume: Float) {
        let clamped = min(max(volume, 0), 1)
        updateSettings { $0.synthVolume = clamped }
    }

    public func toggleMetronomeMute() {
        updateSettings { $0.metronomeClickEnabled.toggle() }
    }

    public func setMetronomeVolume(_ volume: Float) {
        let clamped = min(max(volume, 0), 1)
        updateSettings { $0.metronomeVolume = clamped }
    }

    // MARK: - MIDI Device Management

    public func selectMIDIDevice(_ id: Int32?) {
        silenceAllNotes()
        midiInput.selectDevice(id)
        lastObservedConnected = midiInput.isConnected
        updateSettings { $0.selectedMidiSourceID = id }
    }

    public func refreshMIDIDevices() {
        let previousConnected = midiInput.isConnected
        midiInput.refreshDevices()
        if previousConnected && !midiInput.isConnected {
            silenceAllNotes()
        }
        lastObservedConnected = midiInput.isConnected
    }

    // MARK: - Incoming MIDI & QWERTY Input

    public func handleIncomingUIEvent(_ event: MIDIEvent) {
        let isAttack: Bool
        switch event.kind {
        case .noteOn(let note, let velocity) where velocity > 0:
            activeMidiNotes.insert(note)
            lastVelocity = velocity
            isAttack = true
        case .noteOn(let note, _):
            activeMidiNotes.remove(note)
            isAttack = false
        case .noteOff(let note):
            activeMidiNotes.remove(note)
            isAttack = false
        case .sustainPedal(let down):
            sustainPedalDown = down
            isAttack = false
        }

        updateChordAndIntervalDetection()
        if selectedDestination == .flashcards && flashcardEngine.isRunning {
            if isAttack || activeMidiNotes.isEmpty {
                flashcardEngine.evaluate(activeNotes: activeMidiNotes, atHostTime: event.hostTime)
            }
            return
        }
        practiceEngine.processMIDIEvent(event)
        syncCompletedResults()
    }

    public func toggleQwertyMode() {
        if qwertyModeEnabled {
            releaseAllQwertyKeys()
            qwertyModeEnabled = false
        } else {
            qwertyModeEnabled = true
        }
    }

    public func setQwertyMode(_ enabled: Bool) {
        if enabled != qwertyModeEnabled {
            toggleQwertyMode()
        }
    }

    @discardableResult
    public func handleQwertyKeyDown(_ character: String, isRepeat: Bool = false) -> Bool {
        guard qwertyModeEnabled else { return false }
        let key = character.lowercased()

        if key == "z" {
            if !isRepeat {
                qwertyOctaveOffset = max(-2, qwertyOctaveOffset - 1)
            }
            return true
        }
        if key == "x" {
            if !isRepeat {
                qwertyOctaveOffset = min(2, qwertyOctaveOffset + 1)
            }
            return true
        }

        guard let semitone = Self.qwertySemitoneMap[key] else {
            return false
        }
        if isRepeat || activeQwertyKeys[key] != nil {
            return true
        }

        let midiNote = min(max(60 + qwertyOctaveOffset * 12 + semitone, 0), 127)
        activeQwertyKeys[key] = midiNote
        emitMockMIDI(note: midiNote, velocity: 96)
        return true
    }

    @discardableResult
    public func handleQwertyKeyUp(_ character: String) -> Bool {
        let key = character.lowercased()
        guard let midiNote = activeQwertyKeys.removeValue(forKey: key) else {
            return qwertyModeEnabled && (Self.qwertySemitoneMap[key] != nil || key == "z" || key == "x")
        }
        emitMockMIDI(note: midiNote, velocity: nil)
        return true
    }

    public func injectVirtualKeyDown(_ midiNote: Int, velocity: UInt8 = 90) {
        emitMockMIDI(note: midiNote, velocity: velocity)
    }

    public func injectVirtualKeyUp(_ midiNote: Int) {
        emitMockMIDI(note: midiNote, velocity: nil)
    }

    // MARK: - Settings & Progress Persistence

    public func updateSettings(_ mutate: (inout AppSettings) -> Void) {
        mutate(&userProgress.settings)
        flashcardEngine.preferFlats = userProgress.settings.preferFlats
        applyAudioSettings(userProgress.settings)
        saveProgress()
    }

    public func setManualPass(_ passed: Bool, for lessonId: String) {
        userProgress.setManualPass(passed, for: lessonId)
        saveProgress()
    }

    public func resetProgress() {
        stopPracticeAndSilence(resetResults: true)
        userProgress.lessonProgress.removeAll()
        userProgress.totalPracticeSeconds = 0
        saveProgress()
    }

    public func handleAppDidResignActive() {
        examplePlayer.stop()
        releaseAllQwertyKeys()
        silenceAllNotes()
    }

    public func syncCompletedResults() {
        let results = practiceEngine.completedResults
        guard results.count > recordedResultCount else { return }

        for idx in recordedResultCount..<results.count {
            let result = results[idx]
            if result.exerciseId.hasSuffix("-weakspots") {
                userProgress.totalPracticeSeconds += max(0, result.durationSeconds)
            } else {
                let attempt = AttemptRecord(
                    bpm: result.bpm,
                    mode: practiceEngine.mode,
                    overallScore: result.overallScore,
                    pitchScore: result.pitchScore,
                    timingScore: result.timingScore,
                    passed: result.passed,
                    durationSeconds: result.durationSeconds
                )
                userProgress.recordAttempt(
                    attempt,
                    lessonId: result.lessonId,
                    exerciseId: result.exerciseId
                )
            }
        }
        recordedResultCount = results.count

        if practiceEngine.speedLadderEnabled,
           practiceEngine.currentBpm != bpm {
            bpm = Self.clampBpm(practiceEngine.currentBpm)
        }

        saveProgress()
    }

    // MARK: - Private Helpers

    private func configureSelectedLesson(lessonId: String, exerciseIndex: Int) {
        selectedLessonId = lessonId
        let exercises = currentLesson.exercises
        let clampedIndex = exercises.isEmpty ? 0 : min(max(0, exerciseIndex), exercises.count - 1)
        selectedExerciseIndex = clampedIndex
        customDrillSequence = nil

        if !exercises.isEmpty {
            let spec = exercises[clampedIndex]
            let generated = DrillGenerator.generate(lessonId: lessonId, exercise: spec)
            cachedPreviewSequence = generated
            resetLoopAndHandMode(for: generated)
            bpm = Self.clampBpm(spec.recommendedStartBpm)
            timeSignature = spec.timeSignature
        } else {
            cachedPreviewSequence = nil
            resetLoopAndHandMode(for: nil)
        }
    }

    private func resetLoopAndHandMode(for sequence: DrillSequence?) {
        handPracticeMode = .bothHands
        isLoopEnabled = false
        transposeSemitones = 0
        cachedTransposedKey = nil
        cachedTransposedSequence = nil
        loopBarStart = 1
        loopBarEnd = max(1, sequence?.barCount ?? 1)
    }

    private func emitMockMIDI(note: Int, velocity: UInt8?, hostTime: UInt64 = HostClock.nowHostTime()) {
        let clamped = min(max(note, 0), 127)
        let kind: MIDIEventKind = velocity.map { .noteOn(note: clamped, velocity: $0) } ?? .noteOff(note: clamped)
        midiInput.injectMockEvent(MIDIEvent(kind: kind, channel: 0, hostTime: hostTime))
    }

    private func stopPracticeAndSilence(resetResults: Bool) {
        practiceEngine.stop(resetResults: resetResults)
        flashcardEngine.stop()
        examplePlayer.stop()
        stopFreePlayMetronome()
        silenceAllNotes()
        if resetResults {
            recordedResultCount = 0
        }
    }

    private func releaseAllQwertyKeys() {
        guard !activeQwertyKeys.isEmpty else { return }
        let notes = activeQwertyKeys.values.sorted()
        activeQwertyKeys.removeAll()
        let now = HostClock.nowHostTime()
        for note in notes {
            emitMockMIDI(note: note, velocity: nil, hostTime: now)
        }
    }

    private func silenceAllNotes() {
        activeQwertyKeys.removeAll()
        activeMidiNotes.removeAll()
        sustainPedalDown = false
        detectedChord = nil
        detectedInterval = nil
        audioEngine.allNotesOff()
    }

    private func updateChordAndIntervalDetection() {
        if activeMidiNotes.count >= 3 {
            detectedChord = ChordDetector.detect(from: activeMidiNotes)
            detectedInterval = nil
        } else if activeMidiNotes.count == 2 {
            detectedChord = nil
            detectedInterval = ChordDetector.detectInterval(from: activeMidiNotes)
        } else {
            detectedChord = nil
            detectedInterval = nil
        }
    }

    private func applyAudioSettings(_ settings: AppSettings) {
        audioEngine.synthEnabled = settings.synthEnabled
        audioEngine.synthVolume = settings.synthVolume
        audioEngine.metronomeEnabled = settings.metronomeClickEnabled
        audioEngine.metronomeVolume = settings.metronomeVolume

        if isFreePlayMetronomeRunning {
            audioEngine.updateMetronome(
                bpm: Double(bpm),
                beatsPerBar: timeSignature.beatsPerBar,
                secondaryAccentBeat: timeSignature.secondaryAccentBeat,
                subdivision: settings.metronomeSubdivision
            )
        }
    }

    private func saveProgress() {
        try? progressStore.save(userProgress)
    }

    private static func clampBpm(_ value: Int) -> Int {
        min(max(value, 40), 220)
    }

    private func startObservers() {
        let token = NotificationCenter.default.addObserver(
            forName: NSApplication.didResignActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.handleAppDidResignActive()
            }
        }
        cleanup.addNotificationToken(token)

        let practiceTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                let changed = await Self.waitForObservationChange {
                    _ = self.practiceEngine.completedResults.count
                    _ = self.practiceEngine.state
                }
                if !changed || Task.isCancelled { break }
                self.syncCompletedResults()
            }
        }
        cleanup.addTask(practiceTask)

        if midiInput is any Observable {
            let midiTask = Task { @MainActor [weak self] in
                while !Task.isCancelled {
                    guard let self else { return }
                    let changed = await Self.waitForObservationChange {
                        _ = self.midiInput.isConnected
                        _ = self.midiInput.availableDevices
                        _ = self.midiInput.selectedDeviceID
                    }
                    if !changed || Task.isCancelled { break }
                    let connectedNow = self.midiInput.isConnected
                    if self.lastObservedConnected && !connectedNow {
                        self.silenceAllNotes()
                    }
                    self.lastObservedConnected = connectedNow
                }
            }
            cleanup.addTask(midiTask)
        }
    }

    @MainActor
    private static func waitForObservationChange(_ apply: @escaping @MainActor () -> Void) async -> Bool {
        let box = OSAllocatedUnfairLock<CheckedContinuation<Bool, Never>?>(initialState: nil)
        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                box.withLock { $0 = continuation }
                withObservationTracking {
                    apply()
                } onChange: {
                    let cont = box.withLock { slot -> CheckedContinuation<Bool, Never>? in
                        let c = slot
                        slot = nil
                        return c
                    }
                    cont?.resume(returning: true)
                }
            }
        } onCancel: {
            let cont = box.withLock { slot -> CheckedContinuation<Bool, Never>? in
                let c = slot
                slot = nil
                return c
            }
            cont?.resume(returning: false)
        }
    }
}

private struct NotificationTokenBox: @unchecked Sendable {
    let token: NSObjectProtocol
}

private final class ObserverCleanup: @unchecked Sendable {
    private let lock = OSAllocatedUnfairLock<(tasks: [Task<Void, Never>], tokens: [NotificationTokenBox])>(
        initialState: (tasks: [], tokens: [])
    )

    func addTask(_ task: Task<Void, Never>) {
        lock.withLock { $0.tasks.append(task) }
    }

    func addNotificationToken(_ token: NSObjectProtocol) {
        let box = NotificationTokenBox(token: token)
        lock.withLock { $0.tokens.append(box) }
    }

    func invalidate() {
        let state = lock.withLock { current -> (tasks: [Task<Void, Never>], tokens: [NotificationTokenBox]) in
            let copy = current
            current.tasks.removeAll()
            current.tokens.removeAll()
            return copy
        }
        for task in state.tasks {
            task.cancel()
        }
        for box in state.tokens {
            NotificationCenter.default.removeObserver(box.token)
        }
    }

    deinit {
        invalidate()
    }
}
