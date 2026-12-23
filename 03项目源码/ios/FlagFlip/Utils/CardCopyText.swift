import Foundation

/// 口语复制文案池。
enum CardCopyText {
    static func bigText(_ flag: Flag) -> String {
        flag.status == .completed ? L10n.t("card_big_kept") : L10n.t("card_big_flipped")
    }

    static func copyLine(_ flag: Flag) -> String {
        if let r = flag.failReason, !r.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return r
        }
        return randomLine(status: flag.status, seed: flag.id.hashValue)
    }

    static func build(_ flag: Flag) -> String {
        L10n.tf("copy_build", bigText(flag), flag.title, copyLine(flag))
    }

    static func randomLine(status: FlagStatus, seed: Int) -> String {
        let pool = status == .completed ? keptPool : flipPool
        let idx = abs(seed) % pool.count
        return L10n.t(pool[idx])
    }

    private static let keptPool = (1...16).map { "copy_kept_\($0)" }
    private static let flipPool = (1...16).map { "copy_flip_\($0)" }
}

/// 挑战卡口语句。按挑战 id 锁定，并跟随当前语言。
enum ChallengeCopyText {
    static func displayLine(_ c: Challenge) -> String {
        if c.status == .failed, let raw = c.failReason?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty,
           raw != "提前结束", raw != "打卡率未达 80%" {
            return raw
        }
        let pool = c.status == .completed ? donePool : failPool
        let raw = kotlinStyleHash(c.id)
        let mod = raw % Int32(pool.count)
        let idx = Int(mod < 0 ? mod + Int32(pool.count) : mod)
        return L10n.t(pool[idx])
    }

    /// 与 Kotlin String.hashCode 一致，保证同一条挑战在两端选中同一句。
    private static func kotlinStyleHash(_ s: String) -> Int32 {
        var h: Int32 = 0
        for unit in s.utf16 {
            h = h &* 31 &+ Int32(unit)
        }
        return h
    }

    private static let donePool = (1...5).map { "ch_copy_done_\($0)" }
    private static let failPool = (1...5).map { "ch_copy_fail_\($0)" }
}
