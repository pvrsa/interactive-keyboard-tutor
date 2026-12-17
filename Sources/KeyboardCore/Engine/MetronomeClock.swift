import Foundation

/// Instantaneous musical beat position computed from a hardware host-time timestamp.
public struct BeatSnapshot: Equatable, Sendable {
    public let hostTime: UInt64
    public let isBeforeStart: Bool
    public let isCountingIn: Bool
    public let sessionBeat: Double
    public let drillBeat: Double
    public let barIndex: Int
    public let beatInBar: Int
    public let isDownbeat: Bool
    public let isSecondaryAccent: Bool
    public let countInRemainingBeats: Int

    public init(
        hostTime: UInt64,
        isBeforeStart: Bool,
        isCountingIn: Bool,
        sessionBeat: Double,
        drillBeat: Double,
        barIndex: Int,
        beatInBar: Int,
        isDownbeat: Bool,
        isSecondaryAccent: Bool,
        countInRemainingBeats: Int
    ) {
        self.hostTime = hostTime
        self.isBeforeStart = isBeforeStart
        self.isCountingIn = isCountingIn
        self.sessionBeat = sessionBeat
        self.drillBeat = drillBeat
        self.barIndex = barIndex
        self.beatInBar = beatInBar
        self.isDownbeat = isDownbeat
        self.isSecondaryAccent = isSecondaryAccent
        self.countInRemainingBeats = countInRemainingBeats
    }
}

/// Pure host-time beat clock unifying count-in, metronome clicks, and drill step scheduling.
public struct MetronomeClock: Equatable, Sendable {
    /// Default start lookahead (`50 ms`) so audio metronome and UI start on an identical `mHostTime` origin.
    public static let defaultStartLookaheadSeconds: TimeInterval = 0.050

    public let bpm: Double
    public let timeSignature: TimeSignature
    public let countInBars: Int
    public let startHostTime: UInt64

    public init(
        bpm: Double,
        timeSignature: TimeSignature = .fourFour,
        countInBars: Int = 1,
        startHostTime: UInt64
    ) {
        self.bpm = min(max(bpm, 20.0), 300.0)
        self.timeSignature = timeSignature
        self.countInBars = min(max(countInBars, 0), 2)
        self.startHostTime = startHostTime
    }

    /// Computes a future `mHostTime` start origin (`now + 50 ms` by default).
    public static func scheduledStartHostTime(
        from now: UInt64 = HostClock.nowHostTime(),
        lookaheadSeconds: TimeInterval = defaultStartLookaheadSeconds
    ) -> UInt64 {
        now &+ HostClock.secondsToHostTicks(max(0, lookaheadSeconds))
    }

    /// Duration of one click-pulse beat in seconds.
    public var secondsPerBeat: TimeInterval {
        60.0 / bpm
    }

    /// Duration of one click-pulse beat in milliseconds.
    public var beatDurationMs: Double {
        secondsPerBeat * 1000.0
    }

    /// Total number of count-in beats preceding drill beat `0.0`.
    public var countInBeats: Int {
        countInBars * timeSignature.beatsPerBar
    }

    /// Host time for the first active drill beat (`beatOffset == 0.0`).
    public var activeStartHostTime: UInt64 {
        beatHostTime(forBeatOffset: 0.0)
    }

    /// Returns the exact hardware host time for a drill `beatOffset` (after count-in).
    public func beatHostTime(forBeatOffset beatOffset: Double) -> UInt64 {
        let totalSessionBeats = Double(countInBeats) + beatOffset
        return sessionBeatHostTime(forSessionBeat: totalSessionBeats)
    }

    /// Returns the hardware host time for a session beat measured directly from `startHostTime`.
    public func sessionBeatHostTime(forSessionBeat sessionBeat: Double) -> UInt64 {
        let deltaSeconds = sessionBeat * secondsPerBeat
        if deltaSeconds >= 0 {
            return startHostTime &+ HostClock.secondsToHostTicks(deltaSeconds)
        } else {
            let backTicks = HostClock.secondsToHostTicks(-deltaSeconds)
            return startHostTime > backTicks ? startHostTime - backTicks : 0
        }
    }

    /// Evaluates the pure beat snapshot at an arbitrary `hostTime`.
    public func beatSnapshot(atHostTime hostTime: UInt64) -> BeatSnapshot {
        let beatsPerBar = timeSignature.beatsPerBar

        if hostTime < startHostTime {
            let elapsedSeconds = HostClock.hostTicksToSeconds(startHostTime - hostTime)
            let sessionBeat = -(elapsedSeconds / secondsPerBeat)
            let drillBeat = sessionBeat - Double(countInBeats)
            return BeatSnapshot(
                hostTime: hostTime,
                isBeforeStart: true,
                isCountingIn: countInBeats > 0,
                sessionBeat: sessionBeat,
                drillBeat: drillBeat,
                barIndex: 0,
                beatInBar: 1,
                isDownbeat: true,
                isSecondaryAccent: false,
                countInRemainingBeats: countInBeats
            )
        }

        let elapsedSeconds = HostClock.hostTicksToSeconds(hostTime - startHostTime)
        let sessionBeat = elapsedSeconds / secondsPerBeat
        let drillBeat = sessionBeat - Double(countInBeats)
        let wholeBeat = max(0, Int(floor(sessionBeat + 1e-9)))
        let beatInBar = (wholeBeat % beatsPerBar) + 1
        let isDownbeat = beatInBar == 1
        let isSecondaryAccent = timeSignature.secondaryAccentBeat == beatInBar
        let isCountingIn = wholeBeat < countInBeats

        if isCountingIn {
            let remaining = max(0, countInBeats - wholeBeat)
            return BeatSnapshot(
                hostTime: hostTime,
                isBeforeStart: false,
                isCountingIn: true,
                sessionBeat: sessionBeat,
                drillBeat: drillBeat,
                barIndex: wholeBeat / beatsPerBar,
                beatInBar: beatInBar,
                isDownbeat: isDownbeat,
                isSecondaryAccent: isSecondaryAccent,
                countInRemainingBeats: remaining
            )
        } else {
            let activeBeat = wholeBeat - countInBeats
            return BeatSnapshot(
                hostTime: hostTime,
                isBeforeStart: false,
                isCountingIn: false,
                sessionBeat: sessionBeat,
                drillBeat: drillBeat,
                barIndex: activeBeat / beatsPerBar,
                beatInBar: beatInBar,
                isDownbeat: isDownbeat,
                isSecondaryAccent: isSecondaryAccent,
                countInRemainingBeats: 0
            )
        }
    }

    /// Returns a new clock updated to `newBpm` anchored seamlessly at `anchorHostTime` (zero beat jump).
    public func withUpdatedBpm(_ newBpm: Double, atHostTime anchorHostTime: UInt64) -> MetronomeClock {
        let clampedNewBpm = min(max(newBpm, 20.0), 300.0)
        let snapshot = beatSnapshot(atHostTime: anchorHostTime)
        let newSecondsPerBeat = 60.0 / clampedNewBpm
        let elapsedAtNewTempo = snapshot.sessionBeat * newSecondsPerBeat
        let newStart: UInt64
        if elapsedAtNewTempo >= 0 {
            let ticks = HostClock.secondsToHostTicks(elapsedAtNewTempo)
            newStart = anchorHostTime > ticks ? anchorHostTime - ticks : 0
        } else {
            newStart = anchorHostTime &+ HostClock.secondsToHostTicks(-elapsedAtNewTempo)
        }
        return MetronomeClock(
            bpm: clampedNewBpm,
            timeSignature: timeSignature,
            countInBars: countInBars,
            startHostTime: newStart
        )
    }
}
