import Foundation

enum TimerFormatting {
    static let secondsPerMinute = 60

    static func seconds(fromMinutes minutes: Int) -> Int {
        minutes * secondsPerMinute
    }

    static func clock(_ seconds: Int) -> String {
        let clampedSeconds = max(seconds, 0)
        return String(
            format: "%02d:%02d",
            clampedSeconds / secondsPerMinute,
            clampedSeconds % secondsPerMinute
        )
    }
}
