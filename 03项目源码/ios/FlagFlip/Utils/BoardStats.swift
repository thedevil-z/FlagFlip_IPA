import Foundation

struct BoardStats {
    var total: Int
    var pending: Int
    var completed: Int
    var failed: Int
    var settled: Int
    var completionRate: Int
    var due: Int
    var catCounts: [FlagCategory: Int]
}

enum BoardStatsCalc {
    static func compute(
        flags: [Flag],
        period: Period,
        todayEpoch: Int = DayHelper.epochDay(),
        challenges: [Challenge] = []
    ) -> BoardStats {
        let inPeriod = flagsInPeriod(flags, period: period)
        let challengePeriod = challengesInPeriod(challenges, period: period)
        let pending = inPeriod.filter { $0.status == .pending }.count
            + challengePeriod.filter { $0.status == .pending }.count
        let completed = inPeriod.filter { $0.status == .completed }.count
            + challengePeriod.filter { $0.status == .completed }.count
        let failed = inPeriod.filter { $0.status == .failed }.count
            + challengePeriod.filter { $0.status == .failed }.count
        let total = inPeriod.count + challengePeriod.count
        let settled = completed + failed
        let rate = settled == 0 ? 0 : Int((Double(completed) / Double(settled) * 100).rounded())
        let due = inPeriod.filter { $0.status == .pending && $0.dueEpochDay <= todayEpoch }.count
            + challengePeriod.filter { $0.status == .pending && $0.dueEpochDay <= todayEpoch }.count
        var cats: [FlagCategory: Int] = [:]
        for f in inPeriod { cats[f.category, default: 0] += 1 }
        return BoardStats(
            total: total, pending: pending, completed: completed, failed: failed,
            settled: settled, completionRate: rate, due: due, catCounts: cats
        )
    }

    /// 挑战按到期日归属，和 flag 共用同一套周期。
    static func challengesInPeriod(_ challenges: [Challenge], period: Period) -> [Challenge] {
        switch period {
        case .all: return challenges
        case .yearOf(let y):
            return challenges.filter { DayHelper.yearMonth(fromEpochDay: $0.dueEpochDay).year == y }
        case .monthOf(let y, let m):
            return challenges.filter {
                let ym = DayHelper.yearMonth(fromEpochDay: $0.dueEpochDay)
                return ym.year == y && ym.month == m
            }
        }
    }

    /// 已结算挑战按结算日归属；没有结算时间时回退到期日。
    static func challengesInPeriodBySettled(_ challenges: [Challenge], period: Period) -> [Challenge] {
        switch period {
        case .all: return challenges
        case .yearOf(let y):
            return challenges.filter { settledYearMonth($0).year == y }
        case .monthOf(let y, let m):
            return challenges.filter {
                let ym = settledYearMonth($0)
                return ym.year == y && ym.month == m
            }
        }
    }

    private static func settledYearMonth(_ c: Challenge) -> (year: Int, month: Int) {
        if let ms = c.settledAt { return DayHelper.yearMonth(fromMillis: ms) }
        return DayHelper.yearMonth(fromEpochDay: c.dueEpochDay)
    }

    /// 看板 / 行动区：按到期日归属。
    static func flagsInPeriod(_ flags: [Flag], period: Period) -> [Flag] {
        switch period {
        case .all: return flags
        case .yearOf(let y):
            return flags.filter { DayHelper.yearMonth(fromEpochDay: $0.dueEpochDay).year == y }
        case .monthOf(let y, let m):
            return flags.filter {
                let ym = DayHelper.yearMonth(fromEpochDay: $0.dueEpochDay)
                return ym.year == y && ym.month == m
            }
        }
    }

    /// 回顾 / 成就墙：按验收日归属。
    static func flagsInPeriodBySettled(_ flags: [Flag], period: Period) -> [Flag] {
        switch period {
        case .all: return flags
        case .yearOf(let y):
            return flags.filter { f in
                if let ms = f.settledAt {
                    return DayHelper.yearMonth(fromMillis: ms).year == y
                }
                return DayHelper.yearMonth(fromEpochDay: f.dueEpochDay).year == y
            }
        case .monthOf(let y, let m):
            return flags.filter { f in
                let ym: (year: Int, month: Int)
                if let ms = f.settledAt {
                    ym = DayHelper.yearMonth(fromMillis: ms)
                } else {
                    ym = DayHelper.yearMonth(fromEpochDay: f.dueEpochDay)
                }
                return ym.year == y && ym.month == m
            }
        }
    }
}
