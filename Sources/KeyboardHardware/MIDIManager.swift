import CoreMIDI
import Foundation
import KeyboardCore
import os

/// CoreMIDI hardware input manager supporting UMP MIDI 1.0 packet decoding, hot-plugging,
/// single-device or "All MIDI Inputs" selection, and lock-protected real-time audio dispatch.
public final class MIDIManager: MIDIInputProviding, @unchecked Sendable {
    // MARK: - MIDIInputProviding State

    @MainActor public private(set) var availableDevices: [MIDIDeviceInfo] = []
    @MainActor public private(set) var selectedDeviceID: Int32?
    @MainActor public private(set) var isConnected: Bool = false
    @MainActor public private(set) var lastError: String?

    @MainActor public var onUIEvent: (@MainActor @Sendable (MIDIEvent) -> Void)?

    private struct RealtimeHandlerBox: Sendable {
        var handler: (@Sendable (MIDIEvent) -> Void)?
    }

    private let realtimeHandlerLock = OSAllocatedUnfairLock<RealtimeHandlerBox>(initialState: RealtimeHandlerBox())

    public var onRealtimeAudioEvent: (@Sendable (MIDIEvent) -> Void)? {
        get { realtimeHandlerLock.withLock { $0.handler } }
        set { realtimeHandlerLock.withLock { $0.handler = newValue } }
    }

    // MARK: - Thread-Safe CoreMIDI State

    private struct CoreMIDIHandles: Sendable {
        var clientRef: MIDIClientRef = 0
        var inputPortRef: MIDIPortRef = 0
        var connectedSources: [MIDIEndpointRef: Int32] = [:]
        var selectedDeviceID: Int32? = nil
        var setupError: String? = nil
    }

    private let midiLock = OSAllocatedUnfairLock<CoreMIDIHandles>(initialState: CoreMIDIHandles())

    // MARK: - Lifecycle

    public init() {
        setupCoreMIDI()
        if Thread.isMainThread {
            MainActor.assumeIsolated {
                self.lastError = midiLock.withLock { $0.setupError }
                self.refreshDevices()
            }
        } else {
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.lastError = self.midiLock.withLock { $0.setupError }
                self.refreshDevices()
            }
        }
    }

    deinit {
        let handles = midiLock.withLock { state -> CoreMIDIHandles in
            let copy = state
            state.connectedSources.removeAll()
            state.inputPortRef = 0
            state.clientRef = 0
            return copy
        }
        if handles.inputPortRef != 0 {
            for endpoint in handles.connectedSources.keys {
                MIDIPortDisconnectSource(handles.inputPortRef, endpoint)
            }
            MIDIPortDispose(handles.inputPortRef)
        }
        if handles.clientRef != 0 {
            MIDIClientDispose(handles.clientRef)
        }
    }

    // MARK: - Pure Testable UMP & Timestamp Helpers

    /// Resolves a CoreMIDI packet timestamp, falling back to `HostClock.nowHostTime()` when `0`.
    public static func resolvePacketHostTime(_ packetTimeStamp: UInt64) -> UInt64 {
        packetTimeStamp != 0 ? packetTimeStamp : HostClock.nowHostTime()
    }

    /// Decodes Universal MIDI Packet (UMP) 32-bit words into normalized `MIDIEvent`s.
    ///
    /// Handles UMP Message Type `0x2` (MIDI 1.0 Channel Voice):
    /// - `0x9` Note On (`velocity == 0` produces `.noteOff`)
    /// - `0x8` Note Off
    /// - `0xB` Control Change (controller `64` -> `.sustainPedal`)
    /// Non-MIDI 1.0 UMP packets are skipped safely according to their message-type word length.
    public static func decodeUMPWords(
        _ words: [UInt32],
        hostTime: UInt64,
        sourceID: Int32
    ) -> [MIDIEvent] {
        var events: [MIDIEvent] = []
        var index = 0

        while index < words.count {
            let word = words[index]
            let messageType = UInt8((word >> 28) & 0xF)
            let packetWordLength = umpWordLength(forMessageType: messageType)

            guard index + packetWordLength <= words.count else {
                break
            }

            if messageType == 0x2 {
                let status = UInt8((word >> 20) & 0xF)
                let channel = UInt8((word >> 16) & 0xF)
                let data1 = Int((word >> 8) & 0x7F)
                let data2 = UInt8(word & 0x7F)

                switch status {
                case 0x9:
                    let kind: MIDIEventKind = data2 == 0
                        ? .noteOff(note: data1)
                        : .noteOn(note: data1, velocity: data2)
                    events.append(
                        MIDIEvent(
                            kind: kind,
                            channel: channel,
                            hostTime: hostTime,
                            sourceID: sourceID
                        )
                    )
                case 0x8:
                    events.append(
                        MIDIEvent(
                            kind: .noteOff(note: data1),
                            channel: channel,
                            hostTime: hostTime,
                            sourceID: sourceID
                        )
                    )
                case 0xB where data1 == 64:
                    events.append(
                        MIDIEvent(
                            kind: .sustainPedal(down: data2 >= 64),
                            channel: channel,
                            hostTime: hostTime,
                            sourceID: sourceID
                        )
                    )
                default:
                    break
                }
            }

            index += packetWordLength
        }

        return events
    }

    private static func umpWordLength(forMessageType messageType: UInt8) -> Int {
        switch messageType {
        case 0x0, 0x1, 0x2, 0x6, 0x7:
            return 1
        case 0x3, 0x4, 0x8, 0x9, 0xA:
            return 2
        case 0xB, 0xC:
            return 3
        default: // 0x5, 0xD, 0xE, 0xF
            return 4
        }
    }

    // MARK: - Device Selection & Refresh

    @MainActor
    public func selectDevice(_ id: Int32?) {
        selectedDeviceID = id
        midiLock.withLock { $0.selectedDeviceID = id }
        refreshDevices()
    }

    @MainActor
    public func refreshDevices() {
        let sourceCount = MIDIGetNumberOfSources()
        var discovered: [MIDIDeviceInfo] = []
        var endpointByID: [Int32: MIDIEndpointRef] = [:]

        for index in 0..<sourceCount {
            let endpoint = MIDIGetSource(index)
            guard endpoint != 0 else { continue }

            var offline: Int32 = 0
            if MIDIObjectGetIntegerProperty(endpoint, kMIDIPropertyOffline, &offline) == noErr, offline != 0 {
                continue
            }

            let deviceID = readUniqueID(for: endpoint)
            let name = readStringProperty(kMIDIPropertyDisplayName, from: endpoint)
                ?? readStringProperty(kMIDIPropertyName, from: endpoint)
                ?? "MIDI Input \(index + 1)"
            let manufacturer = readStringProperty(kMIDIPropertyManufacturer, from: endpoint) ?? ""

            discovered.append(MIDIDeviceInfo(id: deviceID, name: name, manufacturer: manufacturer))
            endpointByID[deviceID] = endpoint
        }

        availableDevices = discovered
        let targetID = selectedDeviceID

        let desiredEndpoints: [MIDIEndpointRef: Int32]
        if let targetID {
            if let endpoint = endpointByID[targetID] {
                desiredEndpoints = [endpoint: targetID]
            } else {
                desiredEndpoints = [:]
            }
        } else {
            var all: [MIDIEndpointRef: Int32] = [:]
            for (deviceID, endpoint) in endpointByID {
                all[endpoint] = deviceID
            }
            desiredEndpoints = all
        }

        let connectErrors = midiLock.withLock { state -> [String] in
            guard state.inputPortRef != 0 else { return [] }
            var errors: [String] = []

            for endpoint in state.connectedSources.keys where desiredEndpoints[endpoint] == nil {
                MIDIPortDisconnectSource(state.inputPortRef, endpoint)
            }

            var updatedConnections: [MIDIEndpointRef: Int32] = [:]
            for (endpoint, deviceID) in desiredEndpoints {
                if state.connectedSources[endpoint] == deviceID {
                    updatedConnections[endpoint] = deviceID
                } else {
                    let refCon = UnsafeMutableRawPointer(bitPattern: Int(deviceID))
                    let status = MIDIPortConnectSource(state.inputPortRef, endpoint, refCon)
                    if status == noErr {
                        updatedConnections[endpoint] = deviceID
                    } else {
                        errors.append("MIDIPortConnectSource failed (\(status))")
                    }
                }
            }

            state.connectedSources = updatedConnections
            return errors
        }

        isConnected = midiLock.withLock { !$0.connectedSources.isEmpty }
        if let firstError = connectErrors.first {
            lastError = firstError
        } else if midiLock.withLock({ $0.setupError == nil }) {
            lastError = nil
        }
    }

    @MainActor
    public func injectMockEvent(_ event: MIDIEvent) {
        let handler = realtimeHandlerLock.withLock { $0.handler }
        handler?(event)
        onUIEvent?(event)
    }

    // MARK: - CoreMIDI Setup & Packet Handling

    private func setupCoreMIDI() {
        var client: MIDIClientRef = 0
        let clientStatus = MIDIClientCreateWithBlock("com.keyboardhelper.midi" as CFString, &client) { [weak self] notificationPtr in
            let messageID = notificationPtr.pointee.messageID
            switch messageID {
            case .msgObjectAdded, .msgObjectRemoved, .msgSetupChanged:
                Task { @MainActor [weak self] in
                    self?.refreshDevices()
                }
            default:
                break
            }
        }

        guard clientStatus == noErr else {
            midiLock.withLock {
                $0.setupError = "MIDIClientCreateWithBlock failed (\(clientStatus))"
            }
            return
        }

        var inputPort: MIDIPortRef = 0
        let portStatus = MIDIInputPortCreateWithProtocol(
            client,
            "com.keyboardhelper.midi.input" as CFString,
            ._1_0,
            &inputPort
        ) { [weak self] eventListPtr, srcConnRefCon in
            self?.handleIncomingEventList(eventListPtr, srcConnRefCon: srcConnRefCon)
        }

        guard portStatus == noErr else {
            MIDIClientDispose(client)
            midiLock.withLock {
                $0.setupError = "MIDIInputPortCreateWithProtocol failed (\(portStatus))"
            }
            return
        }

        let createdClient = client
        let createdPort = inputPort
        midiLock.withLock {
            $0.clientRef = createdClient
            $0.inputPortRef = createdPort
        }
    }

    private func handleIncomingEventList(
        _ eventListPtr: UnsafePointer<MIDIEventList>,
        srcConnRefCon: UnsafeMutableRawPointer?
    ) {
        let sourceID: Int32 = srcConnRefCon.map { Int32(Int(bitPattern: $0)) } ?? 0
        let selectedFilter = midiLock.withLock { $0.selectedDeviceID }
        if let selectedFilter, selectedFilter != sourceID {
            return
        }

        let rawList = UnsafeRawPointer(eventListPtr)
        let numPacketsOffset = MemoryLayout<MIDIEventList>.offset(of: \.numPackets) ?? 4
        let firstPacketOffset = MemoryLayout<MIDIEventList>.offset(of: \.packet) ?? 8
        let timeStampOffset = MemoryLayout<MIDIEventPacket>.offset(of: \.timeStamp) ?? 0
        let wordCountOffset = MemoryLayout<MIDIEventPacket>.offset(of: \.wordCount) ?? 8
        let wordsOffset = MemoryLayout<MIDIEventPacket>.offset(of: \.words) ?? 12

        let numPackets = Int(rawList.loadUnaligned(fromByteOffset: numPacketsOffset, as: UInt32.self))
        guard numPackets > 0 else { return }

        var packetPtr = UnsafePointer<MIDIEventPacket>(
            rawList.advanced(by: firstPacketOffset).assumingMemoryBound(to: MIDIEventPacket.self)
        )

        let realtimeHandler = realtimeHandlerLock.withLock { $0.handler }
        var uiBatch: [MIDIEvent] = []

        for _ in 0..<numPackets {
            let rawPacket = UnsafeRawPointer(packetPtr)
            let packetTimeStamp = rawPacket.loadUnaligned(fromByteOffset: timeStampOffset, as: MIDITimeStamp.self)
            let rawWordCount = rawPacket.loadUnaligned(fromByteOffset: wordCountOffset, as: UInt32.self)
            let wordCount = min(Int(rawWordCount), 64)

            if wordCount > 0 {
                var words: [UInt32] = []
                words.reserveCapacity(wordCount)
                for w in 0..<wordCount {
                    let word = rawPacket.loadUnaligned(
                        fromByteOffset: wordsOffset + w * MemoryLayout<UInt32>.stride,
                        as: UInt32.self
                    )
                    words.append(word)
                }

                let hostTime = Self.resolvePacketHostTime(packetTimeStamp)
                let decoded = Self.decodeUMPWords(words, hostTime: hostTime, sourceID: sourceID)
                for event in decoded {
                    realtimeHandler?(event)
                    uiBatch.append(event)
                }
            }

            packetPtr = UnsafePointer(MIDIEventPacketNext(packetPtr))
        }

        if !uiBatch.isEmpty {
            let eventsForUI = uiBatch
            Task { @MainActor [weak self] in
                guard let handler = self?.onUIEvent else { return }
                for event in eventsForUI {
                    handler(event)
                }
            }
        }
    }

    // MARK: - CoreMIDI Property Helpers

    private func readUniqueID(for endpoint: MIDIEndpointRef) -> Int32 {
        var uid: MIDIUniqueID = 0
        let status = MIDIObjectGetIntegerProperty(endpoint, kMIDIPropertyUniqueID, &uid)
        if status == noErr && uid != 0 {
            return uid
        }
        return Int32(bitPattern: endpoint)
    }

    private func readStringProperty(_ property: CFString, from object: MIDIObjectRef) -> String? {
        var cfStr: Unmanaged<CFString>?
        let status = MIDIObjectGetStringProperty(object, property, &cfStr)
        guard status == noErr, let value = cfStr?.takeRetainedValue() else {
            return nil
        }
        return value as String
    }
}
