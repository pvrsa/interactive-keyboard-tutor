@preconcurrency import AVFoundation
import Foundation
import KeyboardCore
import os

/// CoreAudio / `AVAudioEngine` wrapper driving polyphonic electric-piano synthesis and sample-accurate metronome clicks.
public final class AudioEngine: AudioEngineControlling, @unchecked Sendable {
    private let synthState: SynthAudioState

    private struct EngineBox: @unchecked Sendable {
        let engine = AVAudioEngine()
        var sourceNode: AVAudioSourceNode?
        var configObserver: NSObjectProtocol?
        var isReconfiguring = false
        var setupError: String?
    }

    private let engineLock = OSAllocatedUnfairLock<EngineBox>(initialState: EngineBox())

    // MARK: - AudioEngineControlling Properties

    @MainActor
    public var synthEnabled: Bool = true {
        didSet { synthState.setSynthEnabled(synthEnabled) }
    }

    @MainActor
    public var synthVolume: Float = 0.8 {
        didSet { synthState.setSynthVolume(synthVolume) }
    }

    @MainActor
    public var metronomeEnabled: Bool = true {
        didSet { synthState.setMetronomeEnabled(metronomeEnabled) }
    }

    @MainActor
    public var metronomeVolume: Float = 0.7 {
        didSet { synthState.setMetronomeVolume(metronomeVolume) }
    }

    @MainActor
    public private(set) var lastError: String?

    // MARK: - Lifecycle

    public init() {
        self.synthState = SynthAudioState()
        installConfigurationObserver()
        configureAndStartEngine()

        let startupError = engineLock.withLock { $0.setupError }
        if Thread.isMainThread {
            MainActor.assumeIsolated {
                self.lastError = startupError
            }
        } else {
            Task { @MainActor [weak self] in
                self?.lastError = startupError
            }
        }
    }

    deinit {
        let box = engineLock.withLock { state -> (AVAudioEngine, NSObjectProtocol?) in
            let obs = state.configObserver
            state.configObserver = nil
            return (state.engine, obs)
        }
        if let observer = box.1 {
            NotificationCenter.default.removeObserver(observer)
        }
        box.0.stop()
    }

    // MARK: - Real-Time MIDI Ingress

    /// Enqueues a hardware or mock MIDI event into the lock-protected real-time audio buffer without actor hops.
    public func handleRealtimeEvent(_ event: MIDIEvent) {
        synthState.enqueueMIDIEvent(event)
    }

    // MARK: - Metronome & Panic Controls

    @MainActor
    public func startMetronome(
        bpm: Double,
        beatsPerBar: Int,
        secondaryAccentBeat: Int?,
        subdivision: Int,
        startHostTime: UInt64
    ) {
        synthState.startMetronome(
            bpm: bpm,
            beatsPerBar: beatsPerBar,
            secondaryAccentBeat: secondaryAccentBeat,
            subdivision: subdivision,
            startHostTime: startHostTime
        )
    }

    @MainActor
    public func updateMetronome(
        bpm: Double,
        beatsPerBar: Int,
        secondaryAccentBeat: Int?,
        subdivision: Int
    ) {
        synthState.updateMetronome(
            bpm: bpm,
            beatsPerBar: beatsPerBar,
            secondaryAccentBeat: secondaryAccentBeat,
            subdivision: subdivision
        )
    }

    @MainActor
    public func stopMetronome() {
        synthState.stopMetronome()
    }

    @MainActor
    public func allNotesOff() {
        synthState.requestAllNotesOff()
    }

    // MARK: - AVAudioEngine Setup & Route Change Recovery

    private func installConfigurationObserver() {
        let engineInstance = engineLock.withLock { $0.engine }
        let observer = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange,
            object: engineInstance,
            queue: nil
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.handleConfigurationChange()
            }
        }
        engineLock.withLock { $0.configObserver = observer }
    }

    @MainActor
    private func handleConfigurationChange() {
        configureAndStartEngine()
        lastError = engineLock.withLock { $0.setupError }
    }

    private func configureAndStartEngine() {
        engineLock.withLock { box in
            guard !box.isReconfiguring else { return }
            box.isReconfiguring = true
            defer { box.isReconfiguring = false }

            let engine = box.engine
            engine.stop()

            if let oldNode = box.sourceNode {
                engine.detach(oldNode)
                box.sourceNode = nil
            }

            let hardwareFormat = engine.outputNode.outputFormat(forBus: 0)
            let sampleRate = hardwareFormat.sampleRate > 0 ? hardwareFormat.sampleRate : 48_000.0
            guard let renderFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2) else {
                box.setupError = "Failed to create stereo AVAudioFormat at \(sampleRate) Hz."
                return
            }

            let state = self.synthState
            let node = AVAudioSourceNode(format: renderFormat) { _, timestamp, frameCount, outputData -> OSStatus in
                let bufferStartHostTime = timestamp.pointee.mFlags.contains(.hostTimeValid)
                    ? timestamp.pointee.mHostTime
                    : HostClock.nowHostTime()

                let abl = UnsafeMutableAudioBufferListPointer(outputData)
                let frames = Int(frameCount)
                guard frames > 0 else { return noErr }

                if abl.count >= 2,
                   let left = abl[0].mData?.assumingMemoryBound(to: Float.self),
                   let right = abl[1].mData?.assumingMemoryBound(to: Float.self) {
                    state.render(
                        frameCount: frames,
                        sampleRate: sampleRate,
                        bufferStartHostTime: bufferStartHostTime,
                        outputLeft: left,
                        outputRight: right
                    )
                } else if abl.count == 1,
                          let channelPtr = abl[0].mData?.assumingMemoryBound(to: Float.self) {
                    // Safe fallback if the host ever negotiates a single buffer.
                    state.render(
                        frameCount: frames,
                        sampleRate: sampleRate,
                        bufferStartHostTime: bufferStartHostTime,
                        outputLeft: channelPtr,
                        outputRight: channelPtr
                    )
                }
                return noErr
            }

            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: renderFormat)
            box.sourceNode = node

            do {
                engine.prepare()
                try engine.start()
                box.setupError = nil
            } catch {
                box.setupError = error.localizedDescription
            }
        }
    }
}
