import Foundation

/// 里程碑判定。
enum MilestoneRules {
    static func evaluate(
        flags: [Flag],
        existing: [Milestone],
        justSettled: Flag?,
        todayEpoch: Int = DayHelper.epochDay()
    ) -> [Milestone] {
        var out: [Milestone] = []
        out += lifetime(flags: flags, existing: existing, justSettled: justSettled, todayEpoch: todayEpoch)
        let ym = DayHelper.yearMonth(fromEpochDay: todayEpoch)
        out += monthCandidates(flags: flags, existing: existing + out, year: ym.year, month: ym.month)
        return out
    }

    static func reconcile(flags: [Flag], existing: [Milestone], todayEpoch: Int = DayHelper.epochDay()) -> [Milestone] {
        var out: [Milestone] = []
        out += lifetime(flags: flags, existing: existing, justSettled: nil, todayEpoch: todayEpoch)
        var months = Set<String>()
        for f in flags {
            guard let ms = f.settledAt else { continue }
            let ym = DayHelper.yearMonth(fromMillis: ms)
            months.insert(String(format: "%04d%02d", ym.year, ym.month))
        }
        if months.isEmpty {
            let ym = DayHelper.yearMonth(fromEpochDay: todayEpoch)
            months.insert(String(format: "%04d%02d", ym.year, ym.month))
        }
        for key in months {
            let y = Int(key.prefix(4)) ?? 1970
            let m = Int(key.suffix(2)) ?? 1
            out += monthCandidates(flags: flags, existing: existing + out, year: y, month: m)
        }
        return out
    }

    static func forPeriod(_ all: [Milestone], period: Period) -> [Milestone] {
        let lifetime = all.filter { !$0.type.isMonthly }
        let monthly = all.filter { $0.type.isMonthly }
        switch period {
        case .all: return all
        case .yearOf(let y):
            return lifetime + monthly.filter { DayHelper.yearMonth(fromEpochDay: $0.triggeredDay).year == y }
        case .monthOf(let y, let m):
            return lifetime + monthly.filter {
                let ym = DayHelper.yearMonth(fromEpochDay: $0.triggeredDay)
                return ym.year == y && ym.month == m
            }
        }
    }

    private static func lifetime(
        flags: [Flag],
        existing: [Milestone],
        justSettled: Flag?,
        todayEpoch: Int
    ) -> [Milestone] {
        var out: [Milestone] = []
        let done = flags.filter { $0.status == .completed }
        if !done.isEmpty && !existing.contains(where: { $0.type == .firstDone }) {
            out.append(Milestone(type: .firstDone, triggeredDay: todayEpoch, flagId: justSettled?.id))
        }
        if justSettled != nil && !existing.contains(where: { $0.type == .firstSettled }) {
            out.append(Milestone(type: .firstSettled, triggeredDay: todayEpoch, flagId: justSettled?.id))
        }
        return out
    }

    private static func monthCandidates(
        flags: [Flag],
        existing: [Milestone],
        year: Int,
        month: Int
    ) -> [Milestone] {
        var out: [Milestone] = []
        let doneInMonth = flags.filter { f in
            guard f.status == .completed, let ms = f.settledAt else { return false }
            let ym = DayHelper.yearMonth(fromMillis: ms)
            return ym.year == year && ym.month == month
        }
        let anchor = doneInMonth.compactMap { f -> Int? in
            guard let ms = f.settledAt else { return nil }
            return DayHelper.epochDay(for: Date(timeIntervalSince1970: ms / 1000.0))
        }.max() ?? DayHelper.epochDay(for: Calendar.current.date(from: DateComponents(year: year, month: month, day: 1))!)

        if !doneInMonth.isEmpty && !hasMonthly(existing, .streak30, year: year, month: month) {
            out.append(Milestone(type: .streak30, triggeredDay: anchor, flagId: doneInMonth.last?.id))
        }
        if doneInMonth.count >= 3 && !hasMonthly(existing, .monthly3, year: year, month: month) {
            out.append(Milestone(type: .monthly3, triggeredDay: anchor, flagId: doneInMonth.last?.id))
        }
        return out
    }

    private static func hasMonthly(_ existing: [Milestone], _ type: MilestoneType, year: Int, month: Int) -> Bool {
        existing.contains { m in
            guard m.type == type else { return false }
            let ym = DayHelper.yearMonth(fromEpochDay: m.triggeredDay)
            return ym.year == year && ym.month == month
        }
    }
}
