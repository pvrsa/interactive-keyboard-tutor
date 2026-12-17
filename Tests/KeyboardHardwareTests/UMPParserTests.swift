import Testing
@testable import KeyboardCore
@testable import KeyboardHardware

@Suite("UMPParserTests")
struct UMPParserTests {
    private func umpType2Word(
        group: UInt8 = 0,
        status: UInt8,
        channel: UInt8 = 0,
        data1: UInt8,
        data2: UInt8
    ) -> UInt32 {
        (UInt32(0x2) << 28)
            | (UInt32(group & 0xF) << 24)
            | (UInt32(status & 0xF) << 20)
            | (UInt32(channel & 0xF) << 16)
            | (UInt32(data1 & 0x7F) << 8)
            | UInt32(data2 & 0x7F)
    }

    @Test("UMP 0x2 NoteOn with nonzero velocity decodes to noteOn")
    func decodeNoteOn() {
        let word = umpType2Word(status: 0x9, channel: 2, data1: 60, data2: 100)
        let hostTime: UInt64 = 42_000_000
        let events = MIDIManager.decodeUMPWords([word], hostTime: hostTime, sourceID: 77)

        #expect(events.count == 1)
        #expect(events[0].kind == .noteOn(note: 60, velocity: 100))
        #expect(events[0].channel == 2)
        #expect(events[0].hostTime == hostTime)
        #expect(events[0].sourceID == 77)
    }

    @Test("UMP 0x2 NoteOn with velocity 0 decodes to noteOff")
    func decodeNoteOnZeroVelocityAsNoteOff() {
        let word = umpType2Word(status: 0x9, channel: 0, data1: 64, data2: 0)
        let events = MIDIManager.decodeUMPWords([word], hostTime: 1000, sourceID: 1)

        #expect(events.count == 1)
        #expect(events[0].kind == .noteOff(note: 64))
    }

    @Test("UMP 0x2 NoteOff decodes to noteOff")
    func decodeNoteOff() {
        let word = umpType2Word(status: 0x8, channel: 5, data1: 72, data2: 64)
        let events = MIDIManager.decodeUMPWords([word], hostTime: 2000, sourceID: 9)

        #expect(events.count == 1)
        #expect(events[0].kind == .noteOff(note: 72))
        #expect(events[0].channel == 5)
    }

    @Test("UMP 0x2 CC64 decodes sustain pedal threshold <64 vs >=64 and ignores other CCs")
    func decodeControlChangeSustain() {
        let cc64Off0 = umpType2Word(status: 0xB, data1: 64, data2: 0)
        let cc64Off63 = umpType2Word(status: 0xB, data1: 64, data2: 63)
        let cc64On64 = umpType2Word(status: 0xB, data1: 64, data2: 64)
        let cc64On127 = umpType2Word(status: 0xB, data1: 64, data2: 127)
        let cc1ModWheel = umpType2Word(status: 0xB, data1: 1, data2: 127)

        let events = MIDIManager.decodeUMPWords(
            [cc64Off0, cc64Off63, cc64On64, cc64On127, cc1ModWheel],
            hostTime: 5000,
            sourceID: 3
        )

        #expect(events.count == 4)
        #expect(events[0].kind == .sustainPedal(down: false))
        #expect(events[1].kind == .sustainPedal(down: false))
        #expect(events[2].kind == .sustainPedal(down: true))
        #expect(events[3].kind == .sustainPedal(down: true))
    }

    @Test("Non-MIDI1 UMP messages are ignored including multi-word payloads")
    func ignoreNonMIDI1UMP() {
        let utility = UInt32(0x0000_0000) // Type 0x0 (1 word)
        // Type 0x4 (MIDI 2.0 Channel Voice, 2 words): second word mimics a Type 0x2 NoteOn.
        let midi2Word0 = UInt32(0x4090_3C00)
        let midi2Word1 = umpType2Word(status: 0x9, data1: 60, data2: 100)
        // Type 0x5 (Data 128-bit, 4 words): trailing words also mimic Type 0x2.
        let sysex8Word0 = UInt32(0x5000_0000)
        let sysex8Word1 = umpType2Word(status: 0x9, data1: 61, data2: 100)
        let sysex8Word2 = umpType2Word(status: 0x9, data1: 62, data2: 100)
        let sysex8Word3 = umpType2Word(status: 0x9, data1: 63, data2: 100)
        // Valid Type 0x2 NoteOn after skipped packets.
        let validNote = umpType2Word(status: 0x9, data1: 67, data2: 90)

        let events = MIDIManager.decodeUMPWords(
            [
                utility,
                midi2Word0, midi2Word1,
                sysex8Word0, sysex8Word1, sysex8Word2, sysex8Word3,
                validNote
            ],
            hostTime: 9999,
            sourceID: 4
        )

        #expect(events.count == 1)
        #expect(events[0].kind == .noteOn(note: 67, velocity: 90))
    }

    @Test("resolvePacketHostTime falls back to HostClock when packet timestamp is 0")
    func resolvePacketHostTimeFallback() {
        let explicit: UInt64 = 123_456_789
        #expect(MIDIManager.resolvePacketHostTime(explicit) == explicit)

        let before = HostClock.nowHostTime()
        let resolved = MIDIManager.resolvePacketHostTime(0)
        let after = HostClock.nowHostTime()

        #expect(resolved != 0)
        #expect(resolved >= before)
        #expect(resolved <= after)
    }
}
