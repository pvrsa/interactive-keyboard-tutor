import Foundation

/// Represents an available MIDI input source on macOS CoreMIDI.
public struct MIDIDeviceInfo: Identifiable, Hashable, Sendable {
    public let id: Int32
    public let name: String
    public let manufacturer: String

    public init(id: Int32, name: String, manufacturer: String = "") {
        self.id = id
        self.name = name
        self.manufacturer = manufacturer
    }
}

/// Normalized MIDI event payloads handled across hardware, practice engine, and UI.
public enum MIDIEventKind: Equatable, Hashable, Sendable {
    case noteOn(note: Int, velocity: UInt8)
    case noteOff(note: Int)
    case sustainPedal(down: Bool)
}

/// Hardware-timestamped MIDI event using the unified `HostClock` (`mach_absolute_time`) domain.
public struct MIDIEvent: Equatable, Sendable {
    public let kind: MIDIEventKind
    public let channel: UInt8
    public let hostTime: UInt64
    public let sourceID: Int32
    public let timestampSeconds: TimeInterval

    public init(
        kind: MIDIEventKind,
        channel: UInt8 = 0,
        hostTime: UInt64,
        sourceID: Int32 = 0,
        timestampSeconds: TimeInterval? = nil
    ) {
        self.kind = kind
        self.channel = channel
        self.hostTime = hostTime
        self.sourceID = sourceID
        self.timestampSeconds = timestampSeconds ?? HostClock.hostTicksToSeconds(hostTime)
    }
}

/// Contract for CoreMIDI and mock/QWERTY MIDI input providers.
/// Concrete `MIDIManager` implementations in `KeyboardHardware` MUST expose a public `init()`.
public protocol MIDIInputProviding: AnyObject, Sendable {
    @MainActor var availableDevices: [MIDIDeviceInfo] { get }
    @MainActor var selectedDeviceID: Int32? { get }
    @MainActor var isConnected: Bool { get }
    @MainActor var lastError: String? { get }

    @MainActor func selectDevice(_ id: Int32?)
    @MainActor func refreshDevices()
    @MainActor func injectMockEvent(_ event: MIDIEvent)

    /// Invoked directly from the CoreMIDI high-priority callback thread for low-latency audio.
    /// Implementations should back this with a thread-safe lock rather than requiring `@MainActor`.
    var onRealtimeAudioEvent: (@Sendable (MIDIEvent) -> Void)? { get set }

    /// Invoked on `@MainActor` for UI updates and practice scoring.
    @MainActor var onUIEvent: (@MainActor @Sendable (MIDIEvent) -> Void)? { get set }
}

/// Contract for the CoreAudio DSP synth and sample-accurate metronome engine.
/// Concrete `AudioEngine` implementations in `KeyboardHardware` MUST expose a public `init()`.
public protocol AudioEngineControlling: AnyObject, Sendable {
    /// Enqueues a MIDI event into the lock-protected real-time audio buffer without actor hops.
    func handleRealtimeEvent(_ event: MIDIEvent)

    @MainActor var synthEnabled: Bool { get set }
    @MainActor var synthVolume: Float { get set }
    @MainActor var metronomeEnabled: Bool { get set }
    @MainActor var metronomeVolume: Float { get set }
    @MainActor var lastError: String? { get }

    /// Starts metronome clicks aligned to `startHostTime`.
    /// `subdivision` is `1` for beat pulse or `2` for eighth-note subdivision.
    @MainActor func startMetronome(
        bpm: Double,
        beatsPerBar: Int,
        secondaryAccentBeat: Int?,
        subdivision: Int,
        startHostTime: UInt64
    )

    @MainActor func updateMetronome(
        bpm: Double,
        beatsPerBar: Int,
        secondaryAccentBeat: Int?,
        subdivision: Int
    )

    @MainActor func stopMetronome()
    @MainActor func allNotesOff()
}
