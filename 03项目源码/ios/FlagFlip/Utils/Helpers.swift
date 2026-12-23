import Foundation

enum DayHelper {
    static let epoch = Calendar.current.startOfDay(for: Date(timeIntervalSince1970: 0))

    static func epochDay(for date: Date = Date()) -> Int {
        let start = Calendar.current.startOfDay(for: date)
        return Calendar.current.dateComponents([.day], from: epoch, to: start).day ?? 0
    }

    static func date(fromEpochDay day: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: day, to: epoch) ?? Date()
    }

    static func yearMonth(fromEpochDay day: Int) -> (year: Int, month: Int) {
        let d = date(fromEpochDay: day)
        let c = Calendar.current.dateComponents([.year, .month], from: d)
        return (c.year ?? 1970, c.month ?? 1)
    }

    static func yearMonth(fromMillis ms: Double) -> (year: Int, month: Int) {
        let d = Date(timeIntervalSince1970: ms / 1000.0)
        let c = Calendar.current.dateComponents([.year, .month], from: d)
        return (c.year ?? 1970, c.month ?? 1)
    }

    /// 到期日不得早于今天。
    static func clampDue(_ date: Date, today: Date = Date()) -> Date {
        let t0 = Calendar.current.startOfDay(for: today)
        let d0 = Calendar.current.startOfDay(for: date)
        return d0 < t0 ? t0 : d0
    }
}
