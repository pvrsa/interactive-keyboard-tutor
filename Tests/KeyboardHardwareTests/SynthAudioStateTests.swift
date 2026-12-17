import Darwin
import Foundation
import Testing
@testable import KeyboardCore
@testable import KeyboardHardware

@Suite("SynthAudioStateTests")
struct SynthAudioStateTests {
    private let sampleRate = 48_000.0

    private func renderBuffer(
        _ state: SynthAudioState,
        frameCount: Int,
        bufferStartHostTime: UInt64 = 10_000_000
    ) -> (left: [Float], right: [Float]) {
        var left = [Float](repeating: 0, count: frameCount)
        var right = [Float](repeating: 0, count: frameCount)
        left.withUnsafeMutableBufferPointer { lBuf in
            right.withUnsafeMutableBufferPointer { rBuf in
                state.render(
                    frameCount: frameCount,
                    sampleRate: sampleRate,
                    bufferStartHostTime: bufferStartHostTime,
                    outputLeft: lBuf.baseAddress!,
                    outputRight: rBuf.baseAddress!
                )
            }
        }
        return (left, right)
    }

    private func rms(_ samples: [Float]) -> Double {
        guard !samples.isEmpty else { return 0 }
        let sumSq = samples.reduce(0.0) { acc, s in acc + Double(s) * Double(s) }
        return sqrt(sumSq / Double(samples.count))
    }

    private func dftMagnitude(samples: [Float], frequency: Double, sampleRate: Double) -> Double {
        var real = 0.0
        var imag = 0.0
        let twoPiOverSR = 2.0 * Double.pi * frequency / sampleRate
        for (n, s) in samples.enumerated() {
            let angle = twoPiOverSR * Double(n)
            real += Double(s) * cos(angle)
            imag -= Double(s) * sin(angle)
        }
        return hypot(real, imag)
    }

    @Test("Ring-buffer overflow stays bounded and drains safely without crashing")
    func ringBufferOverflowSafety() {
        let state = SynthAudioState()
        let overflowCount = SynthAudioState.ringBufferCapacity + 144

        for i in 0..<overflowCount {
            let note = 36 + (i % 48)
            state.enqueueMIDIEvent(
                MIDIEvent(kind: .noteOn(note: note, velocity: 100), hostTime: UInt64(i))
            )
        }

        #expect(state.pendingEventCount == SynthAudioState.ringBufferCapacity)

        let (left, right) = renderBuffer(state, frameCount: 1024)
        #expect(state.pendingEventCount == 0)
        #expect(rms(left) > 0.01)
        #expect(left.allSatisfy { $0.isFinite && abs($0) <= 1.0 })
        #expect(right.allSatisfy { $0.isFinite && abs($0) <= 1.0 })
    }

    @Test("16-voice polyphony steals oldest voice on 17th note")
    func sixteenVoicePolyphonyAndStealing() {
        let state = SynthAudioState()

        // Trigger 16 distinct notes (notes 48...63).
        for n in 48..<64 {
            state.enqueueMIDIEvent(MIDIEvent(kind: .noteOn(note: n, velocity: 110), hostTime: 1000))
        }
        // Render 2048 frames so all 16 voices advance past attack.
        _ = renderBuffer(state, frameCount: 2048)

        // Trigger 17th note (note 72) which must steal oldest voice (48).
        state.enqueueMIDIEvent(MIDIEvent(kind: .noteOn(note: 72, velocity: 120), hostTime: 2000))
        _ = renderBuffer(state, frameCount: 1024)

        // Release all original 16 notes (48...63); note 72 must remain active!
        for n in 48..<64 {
            state.enqueueMIDIEvent(MIDIEvent(kind: .noteOff(note: n), hostTime: 3000))
        }

        // Render 1.0 second (~48000 frames) so released voices completely fade out (~0.12s tau).
        _ = renderBuffer(state, frameCount: 48_000)
        let (afterReleaseL, _) = renderBuffer(state, frameCount: 1024)
        #expect(rms(afterReleaseL) > 0.01)

        // Now release note 72 and verify silence after release tail.
        state.enqueueMIDIEvent(MIDIEvent(kind: .noteOff(note: 72), hostTime: 4000))
        _ = renderBuffer(state, frameCount: 48_000)
        let (finalL, _) = renderBuffer(state, frameCount: 512)
        #expect(rms(finalL) < 1e-4)
    }

    @Test("allNotesOff immediately silences sustained and active voices")
    func allNotesOffSilencesVoices() {
        let state = SynthAudioState()
        state.enqueueMIDIEvent(MIDIEvent(kind: .sustainPedal(down: true), hostTime: 100))
        state.enqueueMIDIEvent(MIDIEvent(kind: .noteOn(note: 60, velocity: 120), hostTime: 100))
        state.enqueueMIDIEvent(MIDIEvent(kind: .noteOn(note: 64, velocity: 120), hostTime: 100))
        state.enqueueMIDIEvent(MIDIEvent(kind: .noteOff(note: 60), hostTime: 200))
        state.enqueueMIDIEvent(MIDIEvent(kind: .noteOff(note: 64), hostTime: 200))

        let (sustainedL, _) = renderBuffer(state, frameCount: 2048)
        #expect(rms(sustainedL) > 0.01)

        state.requestAllNotesOff()
        let (silencedL, silencedR) = renderBuffer(state, frameCount: 512)
        let maxAbsL = silencedL.map { abs($0) }.max() ?? 1.0
        let maxAbsR = silencedR.map { abs($0) }.max() ?? 1.0
        #expect(maxAbsL == 0.0)
        #expect(maxAbsR == 0.0)
    }

    @Test("Sample-accurate metronome fires at exact host-time offset and distinguishes accent pitches")
    func sampleAccurateMetronomeClicks() {
        let state = SynthAudioState()
        state.setSynthEnabled(false)
        state.setMetronomeEnabled(true)
        state.setMetronomeVolume(1.0)

        let bufferStart = HostClock.secondsToHostTicks(100.0)
        let offsetFrames = 240 // 5 ms at 48 kHz
        let startHostTime = bufferStart &+ HostClock.secondsToHostTicks(Double(offsetFrames) / sampleRate)

        // 6/8 at 120 BPM with subdivision 2 (step = 0.25s, beat = 0.5s), secondary accent on beat 4.
        state.startMetronome(
            bpm: 120.0,
            beatsPerBar: 6,
            secondaryAccentBeat: 4,
            subdivision: 2,
            startHostTime: startHostTime
        )

        // 1. Buffer crossing startHostTime: frames 0..<239 must be silent; click starts right around frame 240.
        let (firstL, _) = renderBuffer(state, frameCount: 1024, bufferStartHostTime: bufferStart)
        let preOnsetMax = firstL[0..<(offsetFrames - 2)].map { abs($0) }.max() ?? 1.0
        let postOnsetMax = firstL[offsetFrames..<1024].map { abs($0) }.max() ?? 0.0
        #expect(preOnsetMax == 0.0)
        #expect(postOnsetMax > 0.05)

        // Check beat 1 dominant frequency (~1200 Hz).
        let beat1Slice = Array(firstL[offsetFrames..<min(firstL.count, offsetFrames + 720)])
        let candidateFreqs = [620.0, 820.0, 980.0, 1200.0]
        let beat1Peak = candidateFreqs.max {
            dftMagnitude(samples: beat1Slice, frequency: $0, sampleRate: sampleRate)
                < dftMagnitude(samples: beat1Slice, frequency: $1, sampleRate: sampleRate)
        }
        #expect(beat1Peak == 1200.0)

        // 2. Step 1 (off-beat eighth at +0.25s -> 620 Hz).
        let step1Time = startHostTime &+ HostClock.secondsToHostTicks(0.25)
        let (step1L, _) = renderBuffer(state, frameCount: 1024, bufferStartHostTime: step1Time)
        let step1Peak = candidateFreqs.max {
            dftMagnitude(samples: Array(step1L[0..<720]), frequency: $0, sampleRate: sampleRate)
                < dftMagnitude(samples: Array(step1L[0..<720]), frequency: $1, sampleRate: sampleRate)
        }
        #expect(step1Peak == 620.0)

        // 3. Beat 2 (step 2 at +0.50s -> 820 Hz).
        let beat2Time = startHostTime &+ HostClock.secondsToHostTicks(0.50)
        let (beat2L, _) = renderBuffer(state, frameCount: 1024, bufferStartHostTime: beat2Time)
        let beat2Peak = candidateFreqs.max {
            dftMagnitude(samples: Array(beat2L[0..<720]), frequency: $0, sampleRate: sampleRate)
                < dftMagnitude(samples: Array(beat2L[0..<720]), frequency: $1, sampleRate: sampleRate)
        }
        #expect(beat2Peak == 820.0)

        // 4. Beat 4 secondary accent (step 6 at +1.50s -> 980 Hz).
        let beat4Time = startHostTime &+ HostClock.secondsToHostTicks(1.50)
        let (beat4L, _) = renderBuffer(state, frameCount: 1024, bufferStartHostTime: beat4Time)
        let beat4Peak = candidateFreqs.max {
            dftMagnitude(samples: Array(beat4L[0..<720]), frequency: $0, sampleRate: sampleRate)
                < dftMagnitude(samples: Array(beat4L[0..<720]), frequency: $1, sampleRate: sampleRate)
        }
        #expect(beat4Peak == 980.0)
    }

    @Test("Master tanh limiter guarantees finite bounded [-1, 1] output under extreme load")
    func boundedFiniteAudioOutput() {
        let state = SynthAudioState()
        state.setSynthVolume(2.0)
        state.setMetronomeVolume(2.0)

        let start = HostClock.secondsToHostTicks(10.0)
        state.startMetronome(bpm: 180, beatsPerBar: 4, secondaryAccentBeat: nil, subdivision: 2, startHostTime: start)

        for n in 48..<64 {
            state.enqueueMIDIEvent(MIDIEvent(kind: .noteOn(note: n, velocity: 127), hostTime: start))
        }

        let (left, right) = renderBuffer(state, frameCount: 4096, bufferStartHostTime: start)
        #expect(left.allSatisfy { $0.isFinite && $0 >= -1.0 && $0 <= 1.0 })
        #expect(right.allSatisfy { $0.isFinite && $0 >= -1.0 && $0 <= 1.0 })
        #expect(rms(left) > 0.1)
    }
}
