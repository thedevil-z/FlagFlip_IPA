import Foundation
import Combine

/// 本地单一状态源。
final class FlagFlipStore: ObservableObject {
    static let shared = FlagFlipStore()

    private let defaults = UserDefaults.standard
    private let kFlags = "flagflip_flags"
    private let kMilestones = "flagflip_milestones"
    private let kChallenges = "flagflip_challenges"

    @Published var flags: [Flag] = []
    @Published var milestones: [Milestone] = []
    @Published var challenges: [Challenge] = []
    @Published var period: Period = {
        let c = Calendar.current.dateComponents([.year, .month], from: Date())
        return .monthOf(year: c.year ?? 2026, month: c.month ?? 1)
    }()
    @Published var statusFilter: StatusFilter = .all
    @Published var categoryFilter: FlagCategory? = nil

    var pendingCount: Int { flags.filter { $0.status == .pending }.count }

    private init() {
        load()
        reconcileMilestones()
        FlagDueScheduler.rescheduleAllPending(flags)
        FlagDueScheduler.requestPermission(completion: nil)
        #if ENABLE_DEMO_SEED
        DemoSeed.apply(store: self)   // 演示 / 截图种子数据（正式包默认关）
        #endif
        closeExpiredChallenges()
    }

    /// 截图示例整包写入并落盘。只由 DemoSeed 调用。
    func installDemo(flags: [Flag], milestones: [Milestone], challenges: [Challenge]) {
        self.flags = flags
        self.milestones = milestones
        self.challenges = challenges
        let c = Calendar.current.dateComponents([.year, .month], from: Date())
        period = .monthOf(year: c.year ?? 2026, month: c.month ?? 1)
        persist()
        persistChallenges()
    }

    @discardableResult
    func createFlag(title: String, due: Date, category: FlagCategory, mustDo: Bool, reason: String?) -> Bool {
        let clamped = DayHelper.clampDue(due)
        let flag = Flag(
            id: UUID().uuidString,
            title: String(title.prefix(40)),
            reason: reason?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true ? nil : reason,
            category: category,
            isMustDo: mustDo,
            dueEpochDay: DayHelper.epochDay(for: clamped),
            status: .pending,
            createdAt: Date().timeIntervalSince1970 * 1000,
            settledAt: nil,
            failReason: nil
        )
        flags.append(flag)
        persist()
        FlagDueScheduler.schedule(flag)
        return true
    }

    func accept(flagId: String, settled: Bool, failReason: String?) {
        guard let i = flags.firstIndex(where: { $0.id == flagId }) else { return }
        guard flags[i].status == .pending else { return }
        flags[i].status = settled ? .completed : .failed
        flags[i].settledAt = Date().timeIntervalSince1970 * 1000
        flags[i].failReason = settled ? nil : failReason?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        let updated = flags[i]
        persist()
        FlagDueScheduler.cancel(flagId)
        let fired = MilestoneRules.evaluate(flags: flags, existing: milestones, justSettled: updated)
        mergeMilestones(fired)
    }

    func abandon(flagId: String, reason: String = "") {
        let r = reason.isEmpty ? L10n.t("abandon_default_reason") : reason
        accept(flagId: flagId, settled: false, failReason: r)
    }

    func clearFilters() {
        statusFilter = .all
        categoryFilter = nil
    }

    func nextDue() -> Flag? {
        let pending = flags.filter { $0.status == .pending }
        let must = pending.filter { $0.isMustDo }
        let pool = must.isEmpty ? pending : must
        return pool.min(by: { $0.dueEpochDay < $1.dueEpochDay })
    }

    // MARK: - 挑战（暗门，FEATURE 默认关）

    @discardableResult
    func createChallenge(title: String, totalDays: Int, notify: Bool) -> Challenge? {
        guard FeatureFlags.challengeEnabled else { return nil }
        if challenges.contains(where: { $0.status == .pending }) { return nil }
        let days = min(365, max(7, totalDays))
        let start = DayHelper.epochDay()
        let c = Challenge(
            id: UUID().uuidString,
            title: String(title.prefix(20)),
            totalDays: days,
            startEpochDay: start,
            dueEpochDay: start + days - 1,
            status: .pending,
            createdAt: Date().timeIntervalSince1970 * 1000,
            settledAt: nil,
            failReason: nil,
            checkinDays: [],
            notify: notify
        )
        challenges.append(c)
        persistChallenges()
        return c
    }

    func checkIn(challengeId: String) {
        guard FeatureFlags.challengeEnabled else { return }
        guard let i = challenges.firstIndex(where: { $0.id == challengeId }) else { return }
        guard challenges[i].status == .pending else { return }
        let today = DayHelper.epochDay()
        if ChallengeVerdict.windowClosed(due: challenges[i].dueEpochDay, today: today) { return }
        if challenges[i].checkinDays.contains(today) { return }
        challenges[i].checkinDays.append(today)
        challenges[i].checkinDays.sort()
        persistChallenges()
        if !milestones.contains(where: { $0.type == .challengeFirstGrid }) {
            mergeMilestones([Milestone(type: .challengeFirstGrid, triggeredDay: today, flagId: nil)])
        }
    }

    /// 到期按打卡率，未到期一律翻车。不接受调用方自选兑现。
    func settleChallenge(challengeId: String, early: Bool) {
        guard FeatureFlags.challengeEnabled else { return }
        guard let i = challenges.firstIndex(where: { $0.id == challengeId }) else { return }
        guard challenges[i].status == .pending else { return }
        let today = DayHelper.epochDay()
        let forcedEarly = early || !challenges[i].isDue(today)
        let passed = ChallengeVerdict.passed(
            done: challenges[i].doneCount,
            total: challenges[i].totalDays,
            early: forcedEarly
        )
        challenges[i].status = passed ? .completed : .failed
        challenges[i].settledAt = Date().timeIntervalSince1970 * 1000
        if forcedEarly {
            challenges[i].failReason = "提前结束"
        } else if !passed {
            challenges[i].failReason = "打卡率未达 80%"
        } else {
            challenges[i].failReason = nil
        }
        persistChallenges()
    }

    /// 设定天数走完后自动结算：达到 80% 兑现，不超过则翻车。
    func closeExpiredChallenges() {
        let today = DayHelper.epochDay()
        let now = Date().timeIntervalSince1970 * 1000
        var changed = false
        for i in challenges.indices {
            guard challenges[i].status == .pending else { continue }
            guard ChallengeVerdict.windowClosed(due: challenges[i].dueEpochDay, today: today) else { continue }
            let passed = ChallengeVerdict.ratePassed(done: challenges[i].doneCount, total: challenges[i].totalDays)
            challenges[i].status = passed ? .completed : .failed
            challenges[i].settledAt = now
            challenges[i].failReason = passed ? nil : "打卡率未达 80%"
            changed = true
        }
        if changed { persistChallenges() }
    }

    // MARK: - 私有

    private func mergeMilestones(_ fired: [Milestone]) {
        for m in fired {
            if m.type.isMonthly {
                let ym = DayHelper.yearMonth(fromEpochDay: m.triggeredDay)
                if !milestones.contains(where: {
                    $0.type == m.type &&
                    DayHelper.yearMonth(fromEpochDay: $0.triggeredDay).year == ym.year &&
                    DayHelper.yearMonth(fromEpochDay: $0.triggeredDay).month == ym.month
                }) {
                    milestones.append(m)
                }
            } else if !milestones.contains(where: { $0.type == m.type }) {
                milestones.append(m)
            }
        }
        persistMilestones()
    }

    private func reconcileMilestones() {
        mergeMilestones(MilestoneRules.reconcile(flags: flags, existing: milestones))
    }

    private func load() {
        if let data = defaults.data(forKey: kFlags),
           let list = try? JSONDecoder().decode([Flag].self, from: data) {
            flags = list
        }
        if let data = defaults.data(forKey: kMilestones),
           let list = try? JSONDecoder().decode([Milestone].self, from: data) {
            milestones = list
        }
        if let data = defaults.data(forKey: kChallenges),
           let list = try? JSONDecoder().decode([Challenge].self, from: data) {
            challenges = list
        }
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(flags) {
            defaults.set(data, forKey: kFlags)
        }
        persistMilestones()
    }

    private func persistMilestones() {
        if let data = try? JSONEncoder().encode(milestones) {
            defaults.set(data, forKey: kMilestones)
        }
    }

    private func persistChallenges() {
        if let data = try? JSONEncoder().encode(challenges) {
            defaults.set(data, forKey: kChallenges)
        }
    }
}

private extension String {
    var nilIfEmpty: String? {
        let t = trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : t
    }
}
