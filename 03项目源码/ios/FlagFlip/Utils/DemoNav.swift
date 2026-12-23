import Foundation
#if canImport(SwiftUI)
import SwiftUI
#endif

#if ENABLE_DEMO_SEED
/// 上架截图专用：冷启动传 `-FFScreen <name>` 直接停在指定界面，免去 WebDriverAgent。
/// 仅 `ENABLE_DEMO_SEED` 编译，正式包既编译不进这段、也不会有人传这个参数，无副作用。
/// 界面里的 flag/挑战 id 取 DemoSeed 固定种子（d1 今天到期、d5 已兑现、c1 进行中挑战、c2 已兑现挑战）。
enum DemoNav {
    static var pending: String?

    static func readFromArguments() {
        let a = CommandLine.arguments
        if let i = a.firstIndex(of: "-FFScreen"), i + 1 < a.count {
            pending = a[i + 1]
        }
    }

    /// 取一次目标并消费掉；返回 nil = 停在首页。`date` 额外置 `openDatePicker`。
    static var openDatePicker = false
    @discardableResult
    static func consume() -> String? {
        defer { pending = nil }
        guard let s = pending, s != "home" else { return nil }
        openDatePicker = (s == "date")
        return s
    }
}
#endif
