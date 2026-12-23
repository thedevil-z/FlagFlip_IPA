// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "FlagFlip",
    platforms: [
        .iOS("15.0")
    ],
    products: [
        .library(name: "FlagFlip", targets: ["FlagFlip"])
    ],
    targets: [
        .target(
            name: "FlagFlip",
            path: "FlagFlip",
            exclude: [
                "Info.plist",
                "FlagFlip.entitlements",
                "Assets.xcassets",
                "zh-Hans.lproj",
                "en.lproj",
                "ja.lproj",
                "ko.lproj",
                "zh-Hant.lproj"
            ],
            resources: [
                .process("Resources")
            ],
            swiftSettings: [
                .unsafeFlags([
                    "-Xfrontend", "-disable-emit-type-malloc-for-coro-frame"
                ])
                // 商店包默认不打开 ENABLE_DEMO_SEED / DEMO_LANG_*。
                // 界面跟随系统语言；演示种子只留在源码的编译开关里，正式包不编进去。
            ]
        )
    ],
    swiftLanguageModes: [.v5]
)
