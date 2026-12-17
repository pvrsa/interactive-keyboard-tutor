import Darwin
import Foundation

/// Single source of truth for macOS hardware host-tick (`mach_absolute_time`) conversions.
public enum HostClock: Sendable {
    @usableFromInline
    static let secondsPerTick: Double = {
        var info = mach_timebase_info_data_t()
        mach_timebase_info(&info)
        let denom = info.denom == 0 ? 1 : UInt64(info.denom)
        return Double(info.numer) / Double(denom) / 1_000_000_000.0
    }()

    /// Returns the current hardware host time in ticks.
    @inlinable
    public static func nowHostTime() -> UInt64 {
        mach_absolute_time()
    }

    /// Converts hardware host ticks to seconds using the system timebase.
    @inlinable
    public static func hostTicksToSeconds(_ ticks: UInt64) -> TimeInterval {
        Double(ticks) * secondsPerTick
    }

    /// Converts a duration in seconds to hardware host ticks.
    @inlinable
    public static func secondsToHostTicks(_ seconds: TimeInterval) -> UInt64 {
        guard seconds > 0 else { return 0 }
        return UInt64((seconds / secondsPerTick).rounded())
    }

    /// Returns the current hardware host time in seconds.
    @inlinable
    public static func nowSeconds() -> TimeInterval {
        hostTicksToSeconds(nowHostTime())
    }
}
