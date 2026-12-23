import Foundation
import UserNotifications

/// 到期本地通知。
/// 普通：到期日 00:00；必做：到期日 09:00（已过则约 60s 后补推）。
enum FlagDueScheduler {
    static let categoryId = "FLAG_DUE"

    static func requestPermission(completion: ((Bool) -> Void)? = nil) {
        #if ENABLE_DEMO_SEED
        // 截图/演示包：不弹系统通知授权框，保持屏幕干净（生产包不受影响）。
        return
        #endif
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { ok, _ in
            DispatchQueue.main.async { completion?(ok) }
        }
    }

    static func schedule(_ flag: Flag) {
        guard flag.status == .pending else { return }
        cancel(flag.id)
        guard let fire = triggerDate(flag) else { return }
        let content = UNMutableNotificationContent()
        content.title = flag.isMustDo
            ? L10n.tf("notif_must_do_title", flag.title)
            : "FlagFlip"
        content.body = L10n.tf("notif_due_body_title", flag.title)
        content.sound = .default
        content.userInfo = ["flag_id": flag.id]
        content.categoryIdentifier = categoryId

        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: fire)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let req = UNNotificationRequest(identifier: notifId(flag.id), content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(req, withCompletionHandler: nil)
    }

    static func cancel(_ flagId: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [notifId(flagId)])
        UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: [notifId(flagId)])
    }

    static func rescheduleAllPending(_ flags: [Flag]) {
        flags.filter { $0.status == .pending }.forEach { schedule($0) }
    }

    private static func notifId(_ flagId: String) -> String { "flag_due_\(flagId)" }

    private static func triggerDate(_ flag: Flag) -> Date? {
        let dueDay = DayHelper.date(fromEpochDay: flag.dueEpochDay)
        let cal = Calendar.current
        let now = Date()
        if flag.isMustDo {
            var c = cal.dateComponents([.year, .month, .day], from: dueDay)
            c.hour = 9
            c.minute = 0
            c.second = 0
            let nine = cal.date(from: c) ?? dueDay
            return nine > now ? nine : now.addingTimeInterval(60)
        }
        let midnight = cal.startOfDay(for: dueDay)
        if midnight < now { return nil }
        return midnight
    }
}
