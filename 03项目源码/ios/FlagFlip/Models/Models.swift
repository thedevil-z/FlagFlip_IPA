import Foundation

/// Flag 三态；「待验收」= PENDING 且 due ≤ 今天（非独立状态）。
enum FlagStatus: String, Codable, CaseIterable {
    case pending = "PENDING"
    case completed = "COMPLETED"
    case failed = "FAILED"
}

enum FlagCategory: String, Codable, CaseIterable, Hashable {
    case fitness = "FITNESS"
    case study = "STUDY"
    case work = "WORK"
    case finance = "FINANCE"
    case life = "LIFE"
    case other = "OTHER"

    var l10nKey: String {
        switch self {
        case .fitness: return "category_fitness"
        case .study: return "category_study"
        case .work: return "category_work"
        case .finance: return "category_finance"
        case .life: return "category_life"
        case .other: return "category_other"
        }
    }
}

/// 看板/列表周期。
enum Period: Equatable, Hashable {
    case all
    case yearOf(Int)
    case monthOf(year: Int, month: Int)
}

struct Flag: Identifiable, Codable, Equatable {
    var id: String
    var title: String
    var reason: String?
    var category: FlagCategory
    var isMustDo: Bool
    var dueEpochDay: Int
    var status: FlagStatus
    var createdAt: Double
    var settledAt: Double?
    var failReason: String?
}

enum MilestoneType: String, Codable, CaseIterable, Hashable {
    case firstDone = "FIRST_DONE"
    case monthly3 = "MONTHLY_3"
    case streak30 = "STREAK_30"
    case firstSettled = "FIRST_SETTLED"
    case challengeFirstGrid = "CHALLENGE_FIRST_GRID"

    var isMonthly: Bool { self == .monthly3 || self == .streak30 }

    var l10nKey: String {
        switch self {
        case .firstDone: return "milestone_first_done"
        case .monthly3: return "milestone_monthly_3"
        case .streak30: return "milestone_window_30"
        case .firstSettled: return "milestone_first_settled"
        case .challengeFirstGrid: return "milestone_challenge_grid"
        }
    }
}

struct Milestone: Codable, Equatable, Hashable {
    var type: MilestoneType
    var triggeredDay: Int
    var flagId: String?
}

enum StatusFilter: Equatable {
    case all, completed, pending, failed
}

/// 打卡挑战。
struct Challenge: Identifiable, Codable, Equatable {
    var id: String
    var title: String
    var totalDays: Int
    var startEpochDay: Int
    var dueEpochDay: Int
    var status: FlagStatus
    var createdAt: Double
    var settledAt: Double?
    var failReason: String?
    var checkinDays: [Int]
    var notify: Bool

    var doneCount: Int { checkinDays.count }

    func isCheckedIn(_ today: Int) -> Bool { checkinDays.contains(today) }

    func isDue(_ today: Int) -> Bool { status == .pending && dueEpochDay <= today }

    func longestStreak() -> Int {
        guard !checkinDays.isEmpty else { return 0 }
        let days = checkinDays.sorted()
        var maxS = 1, cur = 1
        for i in 1..<days.count {
            cur = days[i] - days[i - 1] == 1 ? cur + 1 : 1
            maxS = max(maxS, cur)
        }
        return maxS
    }
}

enum FeatureFlags {
    /// 打卡挑战对 Pro 开放。
    static let challengeEnabled = true
}

enum ChallengeVerdict {
    static let passPercent = 80
    /// 最后一天已过。到期当天仍可打卡。
    static func windowClosed(due: Int, today: Int) -> Bool { today > due }

    static func ratePassed(done: Int, total: Int) -> Bool {
        total > 0 && done * 100 >= total * passPercent
    }
    static func passed(done: Int, total: Int, early: Bool) -> Bool {
        !early && ratePassed(done: done, total: total)
    }
    static func percent(done: Int, total: Int) -> Int {
        guard total > 0 else { return 0 }
        return min(100, done * 100 / total)
    }
}
