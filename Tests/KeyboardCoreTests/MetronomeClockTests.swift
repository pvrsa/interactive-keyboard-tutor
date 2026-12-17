import Testing
@testable import KeyboardCore

@Suite("MetronomeClockTests")
struct MetronomeClockTests {
    @Test("Count-in bars, 4/4 downbeat, and 6/8 secondary accent beat 4 work accurately")
    func countInAndTimeSignatures() {
        let start = HostClock.secondsToHostTicks(100.0)
        let clock68 = MetronomeClock(bpm: 120, timeSignature: .sixEight, countInBars: 1, startHostTime: start)
        #expect(clock68.countInBeats == 6)
        #expect(clock68.secondsPerBeat == 0.5)

        // Beat 1 of count-in
        let snap1 = clock68.beatSnapshot(atHostTime: start &+ HostClock.secondsToHostTicks(0.05))
        #expect(snap1.isCountingIn == true)
        #expect(snap1.beatInBar == 1)
        #expect(snap1.isDownbeat == true)
        #expect(snap1.isSecondaryAccent == false)
        #expect(snap1.countInRemainingBeats == 6)

        // Beat 4 of count-in -> secondary accent in 6/8!
        let snap4 = clock68.beatSnapshot(atHostTime: start &+ HostClock.secondsToHostTicks(1.55))
        #expect(snap4.isCountingIn == true)
        #expect(snap4.beatInBar == 4)
        #expect(snap4.isDownbeat == false)
        #expect(snap4.isSecondaryAccent == true)
        #expect(snap4.countInRemainingBeats == 3)

        // Active beat 0 (session beat 6)
        let activeHost = clock68.beatHostTime(forBeatOffset: 0.0)
        let activeSnap = clock68.beatSnapshot(atHostTime: activeHost &+ HostClock.secondsToHostTicks(0.01))
        #expect(activeSnap.isCountingIn == false)
        #expect(activeSnap.barIndex == 0)
        #expect(activeSnap.beatInBar == 1)
        #expect(activeSnap.isDownbeat == true)
    }

    @Test("Zero count-in bar starts active drill immediately at startHostTime")
    func zeroCountIn() {
        let start = HostClock.secondsToHostTicks(50.0)
        let clock = MetronomeClock(bpm: 60, timeSignature: .threeFour, countInBars: 0, startHostTime: start)
        #expect(clock.countInBeats == 0)
        #expect(clock.beatHostTime(forBeatOffset: 0.0) == start)
        #expect(clock.beatHostTime(forBeatOffset: 3.0) == start &+ HostClock.secondsToHostTicks(3.0))

        let snap = clock.beatSnapshot(atHostTime: start &+ HostClock.secondsToHostTicks(3.1))
        #expect(snap.isCountingIn == false)
        #expect(snap.barIndex == 1)
        #expect(snap.beatInBar == 1)
    }

    @Test("Scheduled start host time adds default 50ms lookahead")
    func scheduledStartLookahead() {
        let now = HostClock.secondsToHostTicks(10.0)
        let scheduled = MetronomeClock.scheduledStartHostTime(from: now)
        let deltaSec = HostClock.hostTicksToSeconds(scheduled - now)
        #expect(abs(deltaSec - 0.050) < 0.001)
    }
}
