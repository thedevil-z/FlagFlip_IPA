import SwiftUI
import UserNotifications

@main
struct FlagFlipApp: App {
    @StateObject private var store = FlagFlipStore.shared
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    init() {
        #if ENABLE_DEMO_SEED
        DemoNav.readFromArguments()
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                // 跟随系统语言；强制浅色
                .environment(\.locale, L10n.locale)
                .id(L10n.lang.rawValue)
                .preferredColorScheme(.light)
                .accentColor(FFTheme.primary)
                #if ENABLE_DEMO_SEED
                .demoNoChrome()
                #endif
        }
    }
}

extension View {
    /// 上架截图用：隐藏系统状态栏与 home 指示条。
    /// 注意：SwiftUI 的 sheet 是独立 UIWindow，主窗口的隐藏不会传递——每个 .sheet 根也要挂一次
    /// （各调用处用 `#if ENABLE_DEMO_SEED` 门控，生产包不挂、保留正常系统 UI）。
    func demoNoChrome() -> some View {
        modifier(DemoNoChrome())
    }
}

private struct DemoNoChrome: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 16.0, *) {
            content
                .statusBarHidden(true)
                .persistentSystemOverlays(.hidden)
        } else {
            content.statusBarHidden(true)
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        FlagDueScheduler.requestPermission(completion: nil)
        return true
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        if #available(iOS 14.0, *) {
            completionHandler([.banner, .sound])
        } else {
            completionHandler([.alert, .sound])
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var store: FlagFlipStore

    var body: some View {
        NavigationView {
            HomeScreen()
                .background(
                    // 暗门：连点品牌无入口；开发调试可改 FeatureFlags
                    EmptyView()
                )
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear {
            FlagDueScheduler.rescheduleAllPending(store.flags)
        }
    }
}
