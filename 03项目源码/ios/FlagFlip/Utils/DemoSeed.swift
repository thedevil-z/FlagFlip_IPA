import Foundation

#if ENABLE_DEMO_SEED
/// 演示 / 上架截图用种子数据。仅 `ENABLE_DEMO_SEED` 编译开关打开时生效（正式包默认关，不会进生产 IPA）。
/// 标题走 L10n。语言包由 DEMO_LANG_* 固定；未打语言包时跟随系统。
enum DemoSeed {
    /// 填充一套有"进行中 + 已兑现 + 已翻车 + 挑战"的示例，覆盖首页各区块。
    @discardableResult
    static func apply(store: FlagFlipStore) -> Bool {
        let t = DayHelper.epochDay()
        let now = Date().timeIntervalSince1970 * 1000
        func settled(_ d: Int) -> Double { now }

        // 进行中（含 1 条今天到期 → 首页"现在"倒计时 + 待验收）
        var flags: [Flag] = [
            Flag(id: "d1", title: L10n.t("demo_flag_walk"), reason: nil, category: .fitness,
                 isMustDo: true, dueEpochDay: t, status: .pending, createdAt: now, settledAt: nil, failReason: nil),
            Flag(id: "d2", title: L10n.t("demo_flag_report"), reason: nil, category: .work,
                 isMustDo: true, dueEpochDay: t + 1, status: .pending, createdAt: now, settledAt: nil, failReason: nil),
            Flag(id: "d3", title: L10n.t("demo_flag_book"), reason: L10n.t("demo_reason_book"), category: .study,
                 isMustDo: false, dueEpochDay: t + 3, status: .pending, createdAt: now, settledAt: nil, failReason: nil),
            Flag(id: "d4", title: L10n.t("demo_flag_gym"), reason: nil, category: .fitness,
                 isMustDo: false, dueEpochDay: t + 5, status: .pending, createdAt: now, settledAt: nil, failReason: nil)
        ]

        // 已闭环（进"回顾"成就墙 + 贡献里程碑）
        flags += [
            Flag(id: "d5", title: L10n.t("demo_flag_save"), reason: nil, category: .finance,
                 isMustDo: false, dueEpochDay: t - 2, status: .completed, createdAt: now, settledAt: settled(t - 2), failReason: nil),
            Flag(id: "d6", title: L10n.t("demo_flag_call"), reason: nil, category: .life,
                 isMustDo: false, dueEpochDay: t - 6, status: .failed, createdAt: now, settledAt: settled(t - 6),
                 failReason: L10n.t("demo_fail_travel")),
            Flag(id: "d7", title: L10n.t("demo_flag_budget"), reason: nil, category: .finance,
                 isMustDo: false, dueEpochDay: t - 1, status: .completed, createdAt: now, settledAt: settled(t - 1), failReason: nil),
            Flag(id: "d8", title: L10n.t("demo_flag_nocig"), reason: nil, category: .life,
                 isMustDo: false, dueEpochDay: t - 4, status: .completed, createdAt: now, settledAt: settled(t - 4), failReason: nil)
        ]

        // 里程碑：首个兑现 / 翻车也值得 / 单月 3 连 / 月内兑现（triggeredDay 落在本月）
        let milestones = [
            Milestone(type: .firstDone, triggeredDay: t - 1, flagId: "d7"),
            Milestone(type: .firstSettled, triggeredDay: t - 6, flagId: "d6"),
            Milestone(type: .monthly3, triggeredDay: t - 1, flagId: "d8"),
            Milestone(type: .streak30, triggeredDay: t - 2, flagId: "d5")
        ]

        // 挑战：1 进行中（今天还没打，截图能看到「去打卡」）+ 1 已兑现
        let challenges = [
            Challenge(id: "c1", title: L10n.t("demo_challenge_run"), totalDays: 30,
                      startEpochDay: t - 9, dueEpochDay: t + 20, status: .pending, createdAt: now,
                      settledAt: nil, failReason: nil, checkinDays: Array((t - 9)..<(t)), notify: true),
            Challenge(id: "c2", title: L10n.t("demo_challenge_read"), totalDays: 14,
                      startEpochDay: t - 14, dueEpochDay: t - 1, status: .completed, createdAt: now,
                      settledAt: settled(t - 1), failReason: nil, checkinDays: Array((t - 14)...(t - 2)), notify: false)
        ]

        store.installDemo(flags: flags, milestones: milestones, challenges: challenges)
        return true
    }

    /// 清掉 seed（切回真实数据 / 清 App 数据）。
    static func clear(store: FlagFlipStore) {
        store.flags = []
        store.milestones = []
        store.challenges = []
    }
}
#endif
