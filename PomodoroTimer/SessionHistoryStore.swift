import Foundation

struct DayData: Identifiable {
    let id = UUID()
    let date: Date
    let sets: Int
    let focusMinutes: Int

    var shortLabel: String {
        let f = DateFormatter()
        f.dateFormat = "M/d"
        return f.string(from: date)
    }

    var weekdayLabel: String {
        let f = DateFormatter()
        f.dateFormat = "EEE"
        return String(f.string(from: date).prefix(3))
    }
}

struct SessionHistoryStore {
    private let defaults: UserDefaults
    private let calendar: Calendar

    init(defaults: UserDefaults = .standard, calendar: Calendar = .current) {
        self.defaults = defaults
        self.calendar = calendar
    }

    func dayKey(for date: Date) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
    }

    // MARK: - Sets

    func completedSets(forDayKey dayKey: String) -> Int {
        defaults.integer(forKey: "completedSets.\(dayKey)")
    }

    func setCompletedSets(_ count: Int, forDayKey dayKey: String) {
        defaults.set(count, forKey: "completedSets.\(dayKey)")
    }

    // MARK: - Focus Minutes

    func focusMinutes(forDayKey dayKey: String) -> Int {
        defaults.integer(forKey: "focusMinutes.\(dayKey)")
    }

    func addFocusMinutes(_ minutes: Int, forDayKey dayKey: String) {
        let current = focusMinutes(forDayKey: dayKey)
        defaults.set(current + minutes, forKey: "focusMinutes.\(dayKey)")
    }

    // MARK: - Streak

    func streak(upTo date: Date) -> Int {
        var checking = calendar.startOfDay(for: date)

        // 今日まだ達成していなければ昨日から数える
        if completedSets(forDayKey: dayKey(for: checking)) == 0 {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: checking) else { return 0 }
            checking = yesterday
        }

        var count = 0
        while true {
            guard completedSets(forDayKey: dayKey(for: checking)) > 0 else { break }
            count += 1
            guard let prev = calendar.date(byAdding: .day, value: -1, to: checking) else { break }
            checking = prev
        }
        return count
    }

    // MARK: - Chart Data

    func data(endingAt date: Date, days: Int) -> [DayData] {
        let start = calendar.startOfDay(for: date)
        return (0..<days).compactMap { offset -> DayData? in
            guard let d = calendar.date(byAdding: .day, value: -(days - 1 - offset), to: start) else { return nil }
            let key = dayKey(for: d)
            return DayData(date: d, sets: completedSets(forDayKey: key), focusMinutes: focusMinutes(forDayKey: key))
        }
    }
}
