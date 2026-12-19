import Darwin
import Foundation
import KeyboardCore
import os

/// Thread-safe, zero-allocation-on-render DSP state shared between MIDI/UI threads and CoreAudio's render thread.
///
/// Uses an `OSAllocatedUnfairLock` exclusively to enqueue incoming MIDI events and copy scalar settings.
/// `render(...)` locks only long enough to drain pending events into a pre-allocated scratch buffer and
/// snapshot scalar settings (O(1) lock hold), then runs all polyphonic synth and metronome DSP lock-free.
public final class SynthAudioState: @unchecked Sendable {
    /// Fixed capacity of the lock-protected MIDI event ring buffer.
    public static let ringBufferCapacity = 256
    /// Maximum simultaneous polyphonic electric-piano voices.
    public static let maxVoices = 16

    // MARK: - Lock-Protected State

    private struct FixedEventBuffer: @unchecked Sendable {
        let storage: UnsafeMutableBufferPointer<MIDIEvent>
        let capacity: Int

        init(capacity: Int) {
            self.capacity = capacity
            self.storage = UnsafeMutableBufferPointer<MIDIEvent>.allocate(capacity: capacity)
            let placeholder = MIDIEvent(kind: .noteOff(note: 0), hostTime: 0)
            self.storage.initialize(repeating: placeholder)
        }

        func deallocate() {
            storage.deinitialize()
            storage.deallocate()
        }
    }

    private struct SharedSettings: Sendable {
        var bpm: Double = 120.0
        var beatsPerBar: Int = 4
        var secondaryAccentBeat: Int? = nil
        var subdivision: Int = 1
        var startHostTime: UInt64 = 0
        var isMetronomeRunning: Bool = false
        var metronomeEpoch: UInt64 = 0
        var metronomeEnabled: Bool = true
        var metronomeVolume: Float = 0.7
        var synthEnabled: Bool = true
        var synthVolume: Float = 0.8
        var allNotesOffRequested: Bool = false
    }

    private struct SharedState: Sendable {
        let ring: FixedEventBuffer
        var head: Int = 0
        var tail: Int = 0
        var count: Int = 0
        var settings = SharedSettings()

        mutating func enqueue(_ event: MIDIEvent) {
            if count == ring.capacity {
                // Overwrite oldest event on overflow to stay bounded with zero allocations.
                head = (head + 1) % ring.capacity
                count -= 1
            }
            ring.storage[tail] = event
            tail = (tail + 1) % ring.capacity
            count += 1
        }

        mutating func drain(into scratch: FixedEventBuffer) -> (eventCount: Int, settings: SharedSettings) {
            let drainedCount = count
            for i in 0..<drainedCount {
                let idx = (head + i) % ring.capacity
                scratch.storage[i] = ring.storage[idx]
            }
            head = 0
            tail = 0
            count = 0

            let snapshot = settings
            settings.allNotesOffRequested = false
            return (drainedCount, snapshot)
        }
    }

    private let lock: OSAllocatedUnfairLock<SharedState>

    // MARK: - Render-Thread-Owned State (Never Touched Under Lock)

    private enum EnvStage {
        case idle
        case attack
        case decay
        case sustain
        case release
    }

    private struct Voice {
        var isActive: Bool = false
        var note: Int = 60
        var frequency: Double = 261.625565
        var velocityGain: Double = 0.0
        var isKeyDown: Bool = false
        var isSustained: Bool = false
        var age: UInt64 = 0
        var phase1: Double = 0.0
        var phase2: Double = 0.0
        var phase3: Double = 0.0
        var envLevel: Double = 0.0
        var envStage: EnvStage = .idle
        var timeSinceTrigger: Double = 0.0
    }

    private struct ClickState {
        var isActive: Bool = false
        var phase: Double = 0.0
        var ageSeconds: Double = 0.0
        var baseFrequency: Double = 820.0
        var amplitude: Double = 0.0
    }

    private let renderScratch: FixedEventBuffer
    private var voices: UnsafeMutableBufferPointer<Voice>
    private var voiceAgeCounter: UInt64 = 0
    private var sustainPedalDown: Bool = false

    private var clickState = ClickState()
    private var lastMetronomeEpoch: UInt64 = 0
    private var lastFiredStepIndex: Int64 = -1
    private var lastMetronomeBpm: Double = 120.0
    private var lastMetronomeSubdivision: Int = 1

    // MARK: - Lifecycle

    public init() {
        let ring = FixedEventBuffer(capacity: Self.ringBufferCapacity)
        self.lock = OSAllocatedUnfairLock(initialState: SharedState(ring: ring))
        self.renderScratch = FixedEventBuffer(capacity: Self.ringBufferCapacity)
        self.voices = UnsafeMutableBufferPointer<Voice>.allocate(capacity: Self.maxVoices)
        self.voices.initialize(repeating: Voice())
    }

    deinit {
        lock.withLock { state in
            state.ring.deallocate()
        }
        renderScratch.deallocate()
        voices.deinitialize()
        voices.deallocate()
    }

    // MARK: - Thread-Safe Control & Enqueue

    /// Enqueues a MIDI event into the fixed-size lock-protected ring buffer (zero heap allocations).
    public func enqueueMIDIEvent(_ event: MIDIEvent) {
        lock.withLock { state in
            state.enqueue(event)
        }
    }

    /// Number of queued MIDI events awaiting drain on the next render cycle.
    public var pendingEventCount: Int {
        lock.withLock { $0.count }
    }

    public func setSynthEnabled(_ enabled: Bool) {
        lock.withLock { $0.settings.synthEnabled = enabled }
    }

    public func setSynthVolume(_ volume: Float) {
        let clamped = max(0.0, min(volume, 2.0))
        lock.withLock { $0.settings.synthVolume = clamped }
    }

    public func setMetronomeEnabled(_ enabled: Bool) {
        lock.withLock { $0.settings.metronomeEnabled = enabled }
    }

    public func setMetronomeVolume(_ volume: Float) {
        let clamped = max(0.0, min(volume, 2.0))
        lock.withLock { $0.settings.metronomeVolume = clamped }
    }

    public func startMetronome(
        bpm: Double,
        beatsPerBar: Int,
        secondaryAccentBeat: Int?,
        subdivision: Int,
        startHostTime: UInt64
    ) {
        let clampedBpm = min(max(bpm, 20.0), 300.0)
        let clampedBeats = max(1, beatsPerBar)
        let clampedSubdiv = (subdivision == 2) ? 2 : 1

        lock.withLock { state in
            state.settings.bpm = clampedBpm
            state.settings.beatsPerBar = clampedBeats
            state.settings.secondaryAccentBeat = secondaryAccentBeat
            state.settings.subdivision = clampedSubdiv
            state.settings.startHostTime = startHostTime
            state.settings.isMetronomeRunning = true
            state.settings.metronomeEpoch &+= 1
        }
    }

    public func updateMetronome(
        bpm: Double,
        beatsPerBar: Int,
        secondaryAccentBeat: Int?,
        subdivision: Int
    ) {
        let clampedBpm = min(max(bpm, 20.0), 300.0)
        let clampedBeats = max(1, beatsPerBar)
        let clampedSubdiv = (subdivision == 2) ? 2 : 1

        lock.withLock { state in
            state.settings.bpm = clampedBpm
            state.settings.beatsPerBar = clampedBeats
            state.settings.secondaryAccentBeat = secondaryAccentBeat
            state.settings.subdivision = clampedSubdiv
        }
    }

    public func stopMetronome() {
        lock.withLock { state in
            state.settings.isMetronomeRunning = false
            state.settings.metronomeEpoch &+= 1
        }
    }

    public func requestAllNotesOff() {
        lock.withLock { state in
            state.settings.allNotesOffRequested = true
        }
    }

    // MARK: - Real-Time Audio Render

    /// Renders stereo Float32 audio for `frameCount` frames.
    /// Safe to invoke directly on CoreAudio's real-time render thread and in headless unit tests.
    public func render(
        frameCount: Int,
        sampleRate: Double,
        bufferStartHostTime: UInt64,
        outputLeft: UnsafeMutablePointer<Float>,
        outputRight: UnsafeMutablePointer<Float>
    ) {
        guard frameCount > 0, sampleRate > 0 else { return }

        // 1. O(1) lock drain into render-owned scratch buffer, then unlock immediately.
        let (eventCount, settings) = lock.withLock { state in
            state.drain(into: renderScratch)
        }

        // 2. Apply drained MIDI events & panic state to render-owned voices.
        if settings.allNotesOffRequested {
            silenceAllVoices()
        }

        for i in 0..<eventCount {
            handleRenderMIDIEvent(renderScratch.storage[i])
        }

        // 3. Synchronize metronome epoch / tempo changes on render-owned state.
        if settings.metronomeEpoch != lastMetronomeEpoch {
            lastMetronomeEpoch = settings.metronomeEpoch
            lastFiredStepIndex = -1
            clickState.isActive = false
            lastMetronomeBpm = settings.bpm
            lastMetronomeSubdivision = settings.subdivision
        }

        if !settings.isMetronomeRunning {
            lastFiredStepIndex = -1
            clickState.isActive = false
        }

        // 4. Sample-accurate DSP loop (zero locks, zero heap allocations, zero ARC).
        let invSampleRate = 1.0 / sampleRate
        let attackRate = invSampleRate / 0.004   // 4 ms attack
        let decayCoef = exp(-invSampleRate / 0.45)
        let releaseCoef = exp(-invSampleRate / 0.12)
        let sustainDecayCoef = exp(-invSampleRate / 3.5)
        let ticksPerSample = HostClock.secondsToHostTicks(invSampleRate)
        let synthGain = settings.synthEnabled ? Double(settings.synthVolume) : 0.0
        let metroGain = settings.metronomeEnabled ? Double(settings.metronomeVolume) : 0.0

        let secondsPerBeat = 60.0 / settings.bpm
        let subdiv = settings.subdivision == 2 ? 2 : 1
        let secondsPerStep = secondsPerBeat / Double(subdiv)
        let boundarySnapWindow = 1.5 / (sampleRate * secondsPerStep)

        if settings.isMetronomeRunning && (lastMetronomeBpm != settings.bpm || lastMetronomeSubdivision != subdiv) {
            lastMetronomeBpm = settings.bpm
            lastMetronomeSubdivision = subdiv
            if bufferStartHostTime >= settings.startHostTime {
                let elapsed = HostClock.hostTicksToSeconds(bufferStartHostTime - settings.startHostTime)
                let currentStep = Int64(floor(elapsed / secondsPerStep + 1e-9))
                lastFiredStepIndex = currentStep - 1
            } else {
                lastFiredStepIndex = -1
            }
        }

        for frame in 0..<frameCount {
            var mixL = 0.0
            var mixR = 0.0

            // Polyphonic electric-piano additive/FM tine synthesis.
            if synthGain > 0.0 {
                let synthSample = renderSynthSample(
                    invSampleRate: invSampleRate,
                    attackRate: attackRate,
                    decayCoef: decayCoef,
                    releaseCoef: releaseCoef,
                    sustainDecayCoef: sustainDecayCoef
                ) * synthGain
                mixL += synthSample
                mixR += synthSample
            } else {
                advanceSynthEnvelopesOnly(
                    invSampleRate: invSampleRate,
                    attackRate: attackRate,
                    decayCoef: decayCoef,
                    releaseCoef: releaseCoef,
                    sustainDecayCoef: sustainDecayCoef
                )
            }

            // Sample-index-accurate metronome click generator.
            if settings.isMetronomeRunning {
                let frameHostTime = bufferStartHostTime &+ (UInt64(frame) &* ticksPerSample)
                if frameHostTime >= settings.startHostTime {
                    let elapsedSeconds = HostClock.hostTicksToSeconds(frameHostTime - settings.startHostTime)
                    let stepFloat = elapsedSeconds / secondsPerStep
                    let stepIndex = Int64(floor(stepFloat + 1e-9))

                    var shouldFire = false
                    if lastFiredStepIndex < 0 {
                        let frac = stepFloat - Double(stepIndex)
                        if frac <= boundarySnapWindow {
                            shouldFire = true
                        }
                        lastFiredStepIndex = stepIndex
                    } else if stepIndex > lastFiredStepIndex {
                        shouldFire = true
                        lastFiredStepIndex = stepIndex
                    }

                    if shouldFire && settings.metronomeEnabled {
                        triggerClick(
                            stepIndex: stepIndex,
                            beatsPerBar: settings.beatsPerBar,
                            secondaryAccentBeat: settings.secondaryAccentBeat,
                            subdivision: subdiv
                        )
                    }
                }
            }

            if clickState.isActive {
                let clickSample = renderClickSample(invSampleRate: invSampleRate) * metroGain
                mixL += clickSample
                mixR += clickSample
            }

            // Transparent soft-knee limiter: 100% linear (zero intermodulation distortion on chords)
            // up to 0.82, then smoothly saturates strictly within [-1.0, 1.0].
            outputLeft[frame] = Float(Self.softLimit(mixL))
            outputRight[frame] = Float(Self.softLimit(mixR))
        }
    }

    private static func softLimit(_ x: Double) -> Double {
        guard x.isFinite else { return 0.0 }
        let absX = abs(x)
        let threshold = 0.82
        if absX <= threshold {
            return x
        }
        let headroom = 1.0 - threshold
        let compressed = threshold + headroom * tanh((absX - threshold) / headroom)
        return x >= 0.0 ? compressed : -compressed
    }

    // MARK: - Voice Management (Render Thread)

    private func silenceAllVoices() {
        sustainPedalDown = false
        for i in 0..<Self.maxVoices {
            voices[i] = Voice()
        }
    }

    private func handleRenderMIDIEvent(_ event: MIDIEvent) {
        switch event.kind {
        case let .noteOn(note, velocity):
            if velocity == 0 {
                releaseNote(note)
            } else {
                triggerNote(note, velocity: velocity)
            }
        case let .noteOff(note):
            releaseNote(note)
        case let .sustainPedal(down):
            sustainPedalDown = down
            if !down {
                for i in 0..<Self.maxVoices where voices[i].isActive && voices[i].isSustained && !voices[i].isKeyDown {
                    voices[i].isSustained = false
                    voices[i].envStage = .release
                }
            }
        }
    }

    private func triggerNote(_ rawNote: Int, velocity: UInt8) {
        let note = min(max(rawNote, 0), 127)
        let velNorm = Double(min(max(velocity, 1), 127)) / 127.0
        let freq = 440.0 * pow(2.0, Double(note - 69) / 12.0)

        var targetIndex = -1
        // 1. Reuse an existing voice on the same note if active, or pick the first inactive slot.
        for i in 0..<Self.maxVoices {
            if voices[i].isActive && voices[i].note == note {
                targetIndex = i
                break
            }
            if !voices[i].isActive && targetIndex < 0 {
                targetIndex = i
            }
        }

        // 2. Oldest-voice stealing when all 16 voices are active (prefer oldest releasing voice first).
        if targetIndex < 0 {
            var oldestReleasingIdx = -1
            var oldestReleasingAge = UInt64.max
            var oldestAnyIdx = 0
            var oldestAnyAge = UInt64.max

            for i in 0..<Self.maxVoices {
                let voiceAge = voices[i].age
                if voices[i].envStage == .release && voiceAge < oldestReleasingAge {
                    oldestReleasingAge = voiceAge
                    oldestReleasingIdx = i
                }
                if voiceAge < oldestAnyAge {
                    oldestAnyAge = voiceAge
                    oldestAnyIdx = i
                }
            }
            targetIndex = oldestReleasingIdx >= 0 ? oldestReleasingIdx : oldestAnyIdx
        }

        voiceAgeCounter &+= 1
        var voice = Voice()
        voice.isActive = true
        voice.note = note
        voice.frequency = freq
        voice.velocityGain = 0.25 + 0.75 * (velNorm * velNorm)
        voice.isKeyDown = true
        voice.isSustained = false
        voice.age = voiceAgeCounter
        voice.envStage = .attack
        voice.envLevel = 0.0
        voice.timeSinceTrigger = 0.0
        voices[targetIndex] = voice
    }

    private func releaseNote(_ rawNote: Int) {
        let note = min(max(rawNote, 0), 127)
        for i in 0..<Self.maxVoices where voices[i].isActive && voices[i].note == note && voices[i].isKeyDown {
            voices[i].isKeyDown = false
            if sustainPedalDown {
                voices[i].isSustained = true
            } else {
                voices[i].envStage = .release
            }
        }
    }

    // MARK: - Electric-Piano Additive / FM Tine DSP

    private func renderSynthSample(
        invSampleRate: Double,
        attackRate: Double,
        decayCoef: Double,
        releaseCoef: Double,
        sustainDecayCoef: Double
    ) -> Double {
        let twoPi = 2.0 * Double.pi
        var sum = 0.0

        for i in 0..<Self.maxVoices {
            guard voices[i].isActive else { continue }

            advanceEnvelope(
                voiceIndex: i,
                attackRate: attackRate,
                decayCoef: decayCoef,
                releaseCoef: releaseCoef,
                sustainDecayCoef: sustainDecayCoef
            )
            guard voices[i].isActive else { continue }

            let f0 = voices[i].frequency
            let t = voices[i].timeSinceTrigger
            voices[i].timeSinceTrigger = t + invSampleRate

            // Phase increments for fundamental, 2nd harmonic, and 3rd/tine FM partial.
            voices[i].phase1 += f0 * invSampleRate
            if voices[i].phase1 >= 1.0 { voices[i].phase1 -= floor(voices[i].phase1) }

            voices[i].phase2 += (2.0 * f0) * invSampleRate
            if voices[i].phase2 >= 1.0 { voices[i].phase2 -= floor(voices[i].phase2) }

            voices[i].phase3 += (3.0 * f0) * invSampleRate
            if voices[i].phase3 >= 1.0 { voices[i].phase3 -= floor(voices[i].phase3) }

            // Gentle key-tracking reduces upper-register FM/harmonic harshness on chords.
            let brightnessScale = max(0.35, min(1.0, 1.15 - Double(voices[i].note - 48) / 48.0))
            let tineDecay = exp(-t * 16.0)
            let fmMod = sin(twoPi * voices[i].phase3) * (0.18 * brightnessScale * tineDecay * voices[i].velocityGain)
            let fundamental = sin(twoPi * voices[i].phase1 + fmMod)
            let harmonic2 = (0.22 * brightnessScale) * exp(-t * 4.5) * sin(twoPi * voices[i].phase2)
            let harmonic3 = (0.08 * brightnessScale) * exp(-t * 10.0) * sin(twoPi * voices[i].phase3)

            let sample = (fundamental + harmonic2 + harmonic3) * 0.14 * voices[i].velocityGain * voices[i].envLevel
            sum += sample
        }

        return sum
    }

    private func advanceSynthEnvelopesOnly(
        invSampleRate: Double,
        attackRate: Double,
        decayCoef: Double,
        releaseCoef: Double,
        sustainDecayCoef: Double
    ) {
        for i in 0..<Self.maxVoices where voices[i].isActive {
            advanceEnvelope(
                voiceIndex: i,
                attackRate: attackRate,
                decayCoef: decayCoef,
                releaseCoef: releaseCoef,
                sustainDecayCoef: sustainDecayCoef
            )
            voices[i].timeSinceTrigger += invSampleRate
        }
    }

    private func advanceEnvelope(
        voiceIndex i: Int,
        attackRate: Double,
        decayCoef: Double,
        releaseCoef: Double,
        sustainDecayCoef: Double
    ) {
        let sustainTarget = 0.35

        switch voices[i].envStage {
        case .idle:
            voices[i].isActive = false
        case .attack:
            voices[i].envLevel += attackRate
            if voices[i].envLevel >= 1.0 {
                voices[i].envLevel = 1.0
                voices[i].envStage = .decay
            }
        case .decay:
            voices[i].envLevel = sustainTarget + (voices[i].envLevel - sustainTarget) * decayCoef
            if voices[i].envLevel <= sustainTarget + 0.001 {
                voices[i].envLevel = sustainTarget
                voices[i].envStage = .sustain
            }
        case .sustain:
            // Gentle natural piano string/tine decay while held.
            voices[i].envLevel *= sustainDecayCoef
            if voices[i].envLevel < 1e-4 {
                voices[i].envLevel = 0.0
                voices[i].envStage = .idle
                voices[i].isActive = false
            }
        case .release:
            voices[i].envLevel *= releaseCoef
            if voices[i].envLevel < 1e-4 {
                voices[i].envLevel = 0.0
                voices[i].envStage = .idle
                voices[i].isActive = false
            }
        }
    }

    // MARK: - Metronome Woodblock / Sine-Chirp DSP

    private func triggerClick(
        stepIndex: Int64,
        beatsPerBar: Int,
        secondaryAccentBeat: Int?,
        subdivision: Int
    ) {
        let frequency: Double
        let amplitude: Double

        if subdivision == 2 && (stepIndex % 2 != 0) {
            frequency = 620.0
            amplitude = 0.45
        } else {
            let wholeBeat = Int(stepIndex / Int64(subdivision))
            let beatInBar = (wholeBeat % max(1, beatsPerBar)) + 1
            if beatInBar == 1 {
                frequency = 1200.0
                amplitude = 1.0
            } else if let secondary = secondaryAccentBeat, beatInBar == secondary {
                frequency = 980.0
                amplitude = 0.78
            } else {
                frequency = 820.0
                amplitude = 0.62
            }
        }

        clickState.isActive = true
        clickState.phase = 0.0
        clickState.ageSeconds = 0.0
        clickState.baseFrequency = frequency
        clickState.amplitude = amplitude
    }

    private func renderClickSample(invSampleRate: Double) -> Double {
        let t = clickState.ageSeconds
        let twoPi = 2.0 * Double.pi

        // Woodblock / sine-chirp transient: subtle 4% pitch chirp on first ~1.5 ms, centered on exact click pitch.
        let instantFreq = clickState.baseFrequency * (1.0 + 0.04 * exp(-t / 0.0015))
        let env = exp(-t / 0.008)
        let body = sin(twoPi * clickState.phase)
        let transient = 0.20 * sin(twoPi * clickState.phase * 2.0) * exp(-t / 0.002)
        let sample = (body + transient) * env * clickState.amplitude * 0.55

        clickState.phase += instantFreq * invSampleRate
        if clickState.phase >= 1.0 {
            clickState.phase -= floor(clickState.phase)
        }
        clickState.ageSeconds = t + invSampleRate
        if clickState.ageSeconds >= 0.045 {
            clickState.isActive = false
        }

        return sample
    }
}
