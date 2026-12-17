import Foundation
import Observation

/// `@MainActor @Observable` preview player ("Hear It") that schedules NoteOn/NoteOff pairs
/// into `AudioEngineControlling.handleRealtimeEvent(_:)` with clean cancellation.
@MainActor
@Observable
public final class ExamplePlayer {
    public private(set) var isPlaying: Bool = false
    public private(set) var activePreviewNotes: Set<Int> = []

    private let audioEngine: any AudioEngineControlling
    private var playbackTask: Task<Void, Never>?

    public init(audioEngine: any AudioEngineControlling) {
        self.audioEngine = audioEngine
    }

    /// Plays a `KeyboardDiagram` preview.
    public func play(diagram: KeyboardDiagram) {
        play(
            notes: diagram.previewNotes,
            stepDurationSeconds: diagram.previewStepDurationSeconds,
            simultaneous: diagram.playSimultaneously
        )
    }

    /// Plays an array of MIDI notes either sequentially or as a simultaneous chord.
    public func play(
        notes: [Int],
        stepDurationSeconds: Double = 0.45,
        simultaneous: Bool = false,
        velocity: UInt8 = 90
    ) {
        stop()
        guard !notes.isEmpty else { return }

        let duration = max(0.05, stepDurationSeconds)
        isPlaying = true

        playbackTask = Task { [weak self] in
            guard let self else { return }

            if simultaneous {
                self.sendNoteOns(notes, velocity: velocity)
                try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000.0))
                if !Task.isCancelled {
                    self.sendNoteOffs(notes)
                }
            } else {
                let gateSeconds = duration * 0.85
                let gapSeconds = max(0.01, duration - gateSeconds)
                for note in notes {
                    if Task.isCancelled { break }
                    self.sendNoteOns([note], velocity: velocity)
                    try? await Task.sleep(nanoseconds: UInt64(gateSeconds * 1_000_000_000.0))
                    if Task.isCancelled { break }
                    self.sendNoteOffs([note])
                    try? await Task.sleep(nanoseconds: UInt64(gapSeconds * 1_000_000_000.0))
                }
            }

            if !Task.isCancelled {
                self.isPlaying = false
                self.activePreviewNotes.removeAll()
            }
        }
    }

    /// Plays a full `DrillSequence` at the specified tempo.
    public func play(sequence: DrillSequence, bpm: Int? = nil, velocity: UInt8 = 90) {
        stop()
        guard !sequence.steps.isEmpty else { return }

        let effectiveBpm = Double(min(max(bpm ?? sequence.recommendedStartBpm, 20), 300))
        let secondsPerBeat = 60.0 / effectiveBpm
        isPlaying = true

        playbackTask = Task { [weak self] in
            guard let self else { return }

            for step in sequence.steps {
                if Task.isCancelled { break }
                let stepDuration = max(0.05, step.durationBeats * secondsPerBeat)

                if step.isRest || step.expectedMidiNotes.isEmpty {
                    try? await Task.sleep(nanoseconds: UInt64(stepDuration * 1_000_000_000.0))
                    continue
                }

                let notes = step.expectedMidiNotes.sorted()
                let gateSeconds = stepDuration * 0.85
                let gapSeconds = max(0.01, stepDuration - gateSeconds)

                self.sendNoteOns(notes, velocity: velocity)
                try? await Task.sleep(nanoseconds: UInt64(gateSeconds * 1_000_000_000.0))
                if Task.isCancelled { break }
                self.sendNoteOffs(notes)
                try? await Task.sleep(nanoseconds: UInt64(gapSeconds * 1_000_000_000.0))
            }

            if !Task.isCancelled {
                self.isPlaying = false
                self.activePreviewNotes.removeAll()
            }
        }
    }

    /// Cancels active playback immediately and sends NoteOff for any sounding preview notes.
    public func stop() {
        playbackTask?.cancel()
        playbackTask = nil

        if !activePreviewNotes.isEmpty {
            let notesToRelease = activePreviewNotes.sorted()
            sendNoteOffs(notesToRelease)
        }
        audioEngine.allNotesOff()
        activePreviewNotes.removeAll()
        isPlaying = false
    }

    private func sendNoteOns(_ notes: [Int], velocity: UInt8) {
        let now = HostClock.nowHostTime()
        for note in notes {
            activePreviewNotes.insert(note)
            let event = MIDIEvent(
                kind: .noteOn(note: note, velocity: velocity),
                channel: 0,
                hostTime: now
            )
            audioEngine.handleRealtimeEvent(event)
        }
    }

    private func sendNoteOffs(_ notes: [Int]) {
        let now = HostClock.nowHostTime()
        for note in notes {
            activePreviewNotes.remove(note)
            let event = MIDIEvent(
                kind: .noteOff(note: note),
                channel: 0,
                hostTime: now
            )
            audioEngine.handleRealtimeEvent(event)
        }
    }
}
