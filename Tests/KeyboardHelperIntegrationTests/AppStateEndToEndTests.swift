import Foundation
import KeyboardCore
import KeyboardHelperUI
import os
import Testing

// MARK: - Deterministic Hardware Mocks

private final class MockMIDIInput: MIDIInputProviding, @unchecked Sendable {
    @MainActor var availableDevices: [MIDIDeviceInfo] = [
        MIDIDeviceInfo(id: 101, name: "Mock Studio 49", manufacturer: "TestAudio")
    ]
    @MainActor var selectedDeviceID: Int32?
    @MainActor var isConnected: Bool = true
    @MainActor var lastError: String?

    private struct CallbackBox: Sendable {
        var handler: (@Sendable (MIDIEvent) -> Void)?
    }

    private let realtimeCallbackLock = OSAllocatedUnfairLock<CallbackBox>(initialState: CallbackBox())

    var onRealtimeAudioEvent: (@Sendable (MIDIEvent) -> Void)? {
        get { realtimeCallbackLock.withLock { $0.handler } }
        set { realtimeCallbackLock.withLock { $0.handler = newValue } }
    }

    @MainActor var onUIEvent: (@MainActor @Sendable (MIDIEvent) -> Void)?

    @MainActor
    func selectDevice(_ id: Int32?) {
        selectedDeviceID = id
    }

    @MainActor
    func refreshDevices() {}

    @MainActor
    func injectMockEvent(_ event: MIDIEvent) {
        realtimeCallbackLock.withLock { $0.handler }?(event)
        onUIEvent?(event)
    }
}

private final class MockAudioEngine: AudioEngineControlling, @unchecked Sendable {
    @MainActor var synthEnabled: Bool = true
    @MainActor var synthVolume: Float = 0.75
    @MainActor var metronomeEnabled: Bool = true
    @MainActor var metronomeVolume: Float = 0.6
    @MainActor var lastError: String?

    private let realtimeEventsLock = OSAllocatedUnfairLock<[MIDIEvent]>(initialState: [])

    var receivedRealtimeEvents: [MIDIEvent] {
        realtimeEventsLock.withLock { $0 }
    }

    @MainActor var startMetronomeCount: Int = 0
    @MainActor var stopMetronomeCount: Int = 0
    @MainActor var allNotesOffCount: Int = 0

    func handleRealtimeEvent(_ event: MIDIEvent) {
        realtimeEventsLock.withLock { $0.append(event) }
    }

    @MainActor
    func startMetronome(
        bpm: Double,
        beatsPerBar: Int,
        secondaryAccentBeat: Int?,
        subdivision: Int,
        startHostTime: UInt64
    ) {
        startMetronomeCount += 1
    }

    @MainActor
    func updateMetronome(
        bpm: Double,
        beatsPerBar: Int,
        secondaryAccentBeat: Int?,
        subdivision: Int
    ) {}

    @MainActor
    func stopMetronome() {
        stopMetronomeCount += 1
    }

    @MainActor
    func allNotesOff() {
        allNotesOffCount += 1
    }
}

// MARK: - Integration Tests

@Suite("AppStateEndToEndTests")
@MainActor
struct AppStateEndToEndTests {
    private func makeTempStore() -> (store: ProgressStore, cleanupURL: URL) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("KeyboardHelperTests-\(UUID().uuidString)", isDirectory: true)
        let fileURL = dir.appendingPathComponent("progress.json", isDirectory: false)
        return (ProgressStore(fileURL: fileURL), dir)
    }

    private func playSequence(
        _ sequence: DrillSequence,
        bpm: Int,
        countInBars: Int,
        startHost: UInt64,
        skipStepIndices: Set<Int> = [],
        midiInput: MockMIDIInput
    ) {
        let clock = MetronomeClock(
            bpm: Double(bpm),
            timeSignature: sequence.timeSignature,
            countInBars: countInBars,
            startHostTime: startHost
        )
        for step in sequence.steps {
            if skipStepIndices.contains(step.index) || step.isRest {
                continue
            }
            let stepHost = clock.beatHostTime(forBeatOffset: step.beatOffset)
            for (offsetIdx, note) in step.expectedMidiNotes.sorted().enumerated() {
                let noteHost = stepHost &+ HostClock.secondsToHostTicks(Double(offsetIdx) * 0.005)
                midiInput.injectMockEvent(
                    MIDIEvent(kind: .noteOn(note: note, velocity: 92), hostTime: noteHost)
                )
            }
        }
    }

    @Test("Warmup flow completes cleanly and records attempt without marking exam passed")
    func warmupFlowCompletion() {
        let (store, cleanupDir) = makeTempStore()
        defer { try? FileManager.default.removeItem(at: cleanupDir) }

        let midi = MockMIDIInput()
        let audio = MockAudioEngine()
        let appState = AppState(
            midiInput: midi,
            audioEngine: audio,
            progressStore: store,
            observeLifecycleNotifications: false
        )

        appState.selectLesson(id: "m1-l1", exerciseIndex: 0)
        appState.updateSettings { $0.countInBars = 0 }
        appState.practiceMode = .warmup

        let startHost = HostClock.secondsToHostTicks(1000.0)
        appState.startPractice(startHostTime: startHost)
        #expect(appState.practiceEngine.state == .active)

        let seq = appState.currentSequenceForDisplay
        playSequence(seq, bpm: appState.bpm, countInBars: 0, startHost: startHost, midiInput: midi)

        #expect(appState.practiceEngine.state == .completed)
        #expect(appState.practiceEngine.lastResult?.pitchScore == 100.0)
        #expect(appState.practiceEngine.lastResult?.timingScore == 100.0)
        #expect(appState.practiceEngine.lastResult?.overallScore == 100.0)

        let persisted = store.load()
        let exProgress = persisted.lessonProgress["m1-l1"]?.exerciseProgress["m1-l1-ex1"]
        #expect(exProgress?.attempts.count == 1)
        #expect(exProgress?.attempts.first?.mode == .warmup)
        #expect(exProgress?.passed == false)
    }

    @Test("Exam flow with count-in, missed note, weak-spot drill, Speed Ladder, and persisted lesson pass")
    func examMissedNoteWeakSpotDrillAndSpeedLadderPass() throws {
        let (store, cleanupDir) = makeTempStore()
        defer { try? FileManager.default.removeItem(at: cleanupDir) }

        let midi = MockMIDIInput()
        let audio = MockAudioEngine()
        let appState = AppState(
            midiInput: midi,
            audioEngine: audio,
            progressStore: store,
            observeLifecycleNotifications: false
        )

        let lesson = try #require(CurriculumCatalog.lesson(id: "m5-l1"))
        appState.selectLesson(id: lesson.id, exerciseIndex: 0)
        appState.updateSettings { $0.countInBars = 1 }
        appState.practiceMode = .exam
        appState.speedLadderEnabled = true
        appState.setBpm(65) // targetBpm for m5-l1-ex1 is 70

        let start1 = HostClock.secondsToHostTicks(2000.0)
        appState.startPractice(startHostTime: start1)
        #expect(appState.practiceEngine.state == .countingIn)

        let baseSeq = appState.currentSequenceForDisplay
        // Deliberately miss step 1; playing step 2 causes step 1 to expire as .miss
        playSequence(
            baseSeq,
            bpm: 65,
            countInBars: 1,
            startHost: start1,
            skipStepIndices: [1],
            midiInput: midi
        )

        #expect(appState.practiceEngine.state == .completed)
        let firstRun = try #require(appState.practiceEngine.lastResult)
        #expect(firstRun.passed == false)
        #expect(firstRun.stepResults.count == baseSeq.steps.count)
        #expect(firstRun.stepResults[1].rating == .miss)
        #expect(firstRun.stepResults[1].timingDeltaMs == nil)

        // Generate & complete "Drill Weak Spots"
        let startWeak = HostClock.secondsToHostTicks(3000.0)
        appState.startWeakSpotDrill(startHostTime: startWeak)
        let weakSeq = try #require(appState.customDrillSequence)
        #expect(weakSeq.exerciseId == "m5-l1-ex1-weakspots")
        #expect(weakSeq.steps.count == 2) // 2 reps of the single missed step

        playSequence(
            weakSeq,
            bpm: appState.bpm,
            countInBars: 1,
            startHost: startWeak,
            midiInput: midi
        )
        #expect(appState.practiceEngine.state == .completed)
        #expect(appState.practiceEngine.lastResult?.pitchScore == 100.0)

        // Weak-spot drill should not pollute real exerciseProgress entries
        #expect(appState.userProgress.lessonProgress[lesson.id]?.exerciseProgress["m5-l1-ex1-weakspots"] == nil)

        // Return to full exercise at 65 BPM with Speed Ladder ON -> clean rep bumps to 70 BPM
        appState.clearWeakSpotDrill()
        appState.setBpm(65)
        appState.speedLadderEnabled = true
        appState.practiceMode = .exam

        let startLadder1 = HostClock.secondsToHostTicks(4000.0)
        appState.startPractice(startHostTime: startLadder1)
        playSequence(
            appState.currentSequenceForDisplay,
            bpm: 65,
            countInBars: 1,
            startHost: startLadder1,
            midiInput: midi
        )

        #expect(appState.practiceEngine.state == .completed)
        #expect(appState.practiceEngine.lastResult?.overallScore == 100.0)
        #expect(appState.practiceEngine.lastResult?.passed == false) // 65 < targetBpm (70)
        #expect(appState.practiceEngine.currentBpm == 70)
        #expect(appState.bpm == 70)

        // Run final rep at target 70 BPM -> passes exam gate and persists LessonProgress
        let startLadder2 = HostClock.secondsToHostTicks(5000.0)
        appState.startPractice(startHostTime: startLadder2)
        playSequence(
            appState.currentSequenceForDisplay,
            bpm: 70,
            countInBars: 1,
            startHost: startLadder2,
            midiInput: midi
        )

        #expect(appState.practiceEngine.state == .completed)
        #expect(appState.practiceEngine.lastResult?.passed == true)

        let persisted = store.load()
        let lessonProgress = try #require(persisted.lessonProgress[lesson.id])
        #expect(lessonProgress.status(for: lesson) == .passed)
        #expect(lessonProgress.exerciseProgress["m5-l1-ex1"]?.passed == true)
        #expect(lessonProgress.fastestPassedBpm == 70)
    }

    @Test("Stuck-note protection silences notes on stop, lesson switch, device switch, QWERTY off, and resign active")
    func stuckNoteProtection() {
        let (store, cleanupDir) = makeTempStore()
        defer { try? FileManager.default.removeItem(at: cleanupDir) }

        let midi = MockMIDIInput()
        let audio = MockAudioEngine()
        let appState = AppState(
            midiInput: midi,
            audioEngine: audio,
            progressStore: store,
            observeLifecycleNotifications: false
        )

        // 1. Held MIDI note cleared on stopPractice
        let baselineAllNotesOff = audio.allNotesOffCount
        midi.injectMockEvent(MIDIEvent(kind: .noteOn(note: 60, velocity: 100), hostTime: HostClock.nowHostTime()))
        #expect(appState.activeMidiNotes == [60])
        appState.stopPractice()
        #expect(appState.activeMidiNotes.isEmpty)
        #expect(audio.allNotesOffCount > baselineAllNotesOff)

        // 2. QWERTY held key cleared on toggling QWERTY off
        let afterStopCount = audio.allNotesOffCount
        appState.toggleQwertyMode()
        #expect(appState.handleQwertyKeyDown("a") == true)
        #expect(appState.activeMidiNotes == [60])
        #expect(appState.activeQwertyKeys["a"] == 60)
        appState.toggleQwertyMode()
        #expect(appState.qwertyModeEnabled == false)
        #expect(appState.activeMidiNotes.isEmpty)
        #expect(appState.activeQwertyKeys.isEmpty)
        #expect(audio.allNotesOffCount >= afterStopCount)

        // 3. ExamplePlayer & notes cleared on lesson switch
        let beforeSwitchCount = audio.allNotesOffCount
        appState.examplePlayer.play(notes: [60, 64, 67], stepDurationSeconds: 2.0, simultaneous: true)
        #expect(appState.examplePlayer.isPlaying == true)
        appState.selectLesson(id: "m2-l1")
        #expect(appState.examplePlayer.isPlaying == false)
        #expect(appState.activeMidiNotes.isEmpty)
        #expect(audio.allNotesOffCount > beforeSwitchCount)

        // 4. Held note cleared on MIDI device switch
        let beforeDeviceSwitchCount = audio.allNotesOffCount
        midi.injectMockEvent(MIDIEvent(kind: .noteOn(note: 64, velocity: 90), hostTime: HostClock.nowHostTime()))
        #expect(appState.activeMidiNotes == [64])
        appState.selectMIDIDevice(101)
        #expect(midi.selectedDeviceID == 101)
        #expect(appState.activeMidiNotes.isEmpty)
        #expect(audio.allNotesOffCount > beforeDeviceSwitchCount)

        // 5. Held note & QWERTY & ExamplePlayer cleared on NSApplication resign active
        let beforeResignCount = audio.allNotesOffCount
        appState.toggleQwertyMode()
        _ = appState.handleQwertyKeyDown("s")
        appState.examplePlayer.play(notes: [67], stepDurationSeconds: 2.0, simultaneous: true)
        appState.handleAppDidResignActive()
        #expect(appState.examplePlayer.isPlaying == false)
        #expect(appState.activeMidiNotes.isEmpty)
        #expect(appState.activeQwertyKeys.isEmpty)
        #expect(audio.allNotesOffCount > beforeResignCount)
    }
}
