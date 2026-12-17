import Foundation
import os
import Testing
@testable import KeyboardCore

private final class SpyAudioEngine: AudioEngineControlling, Sendable {
    @MainActor var synthEnabled: Bool = true
    @MainActor var synthVolume: Float = 0.8
    @MainActor var metronomeEnabled: Bool = true
    @MainActor var metronomeVolume: Float = 0.6
    @MainActor var lastError: String?

    private let stateLock = OSAllocatedUnfairLock(initialState: [MIDIEvent]())
    @MainActor var allNotesOffCount = 0

    var events: [MIDIEvent] {
        stateLock.withLock { $0 }
    }

    func handleRealtimeEvent(_ event: MIDIEvent) {
        stateLock.withLock { $0.append(event) }
    }

    @MainActor func startMetronome(bpm: Double, beatsPerBar: Int, secondaryAccentBeat: Int?, subdivision: Int, startHostTime: UInt64) {}
    @MainActor func updateMetronome(bpm: Double, beatsPerBar: Int, secondaryAccentBeat: Int?, subdivision: Int) {}
    @MainActor func stopMetronome() {}

    @MainActor func allNotesOff() {
        allNotesOffCount += 1
    }
}

@Suite("ExamplePlayerTests")
@MainActor
struct ExamplePlayerTests {
    @Test("Plays NoteOn and NoteOff pairs and resets isPlaying on completion")
    func playsNotePairsAndCompletes() async throws {
        let spy = SpyAudioEngine()
        let player = ExamplePlayer(audioEngine: spy)

        player.play(notes: [60, 64], stepDurationSeconds: 0.06, simultaneous: false)
        #expect(player.isPlaying == true)

        try await Task.sleep(nanoseconds: 250_000_000)

        #expect(player.isPlaying == false)
        let events = spy.events
        let noteOns = events.compactMap { if case .noteOn(let n, _) = $0.kind { return n } else { return nil } }
        let noteOffs = events.compactMap { if case .noteOff(let n) = $0.kind { return n } else { return nil } }
        #expect(noteOns == [60, 64])
        #expect(noteOffs == [60, 64])
    }

    @Test("Stop cancels mid-playback cleanly and sends NoteOff + allNotesOff")
    func stopCancelsCleanly() async throws {
        let spy = SpyAudioEngine()
        let player = ExamplePlayer(audioEngine: spy)

        player.play(notes: [60, 64, 67], stepDurationSeconds: 0.5, simultaneous: true)
        try await Task.sleep(nanoseconds: 40_000_000)
        #expect(player.isPlaying == true)

        player.stop()
        #expect(player.isPlaying == false)
        #expect(player.activePreviewNotes.isEmpty)
        #expect(spy.allNotesOffCount >= 1)

        let events = spy.events
        let noteOffs = Set(events.compactMap { if case .noteOff(let n) = $0.kind { return n } else { return nil } })
        #expect(noteOffs == [60, 64, 67])
    }
}
