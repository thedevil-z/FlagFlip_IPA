// swift-tools-version: 6.0
import PackageDescription

// Xcode 用 path: FlagFlip。WSL/xtool 请用 xtool-Package.swift + Sources 布局（见 sync）。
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
            ]
        )
    ],
    swiftLanguageModes: [.v5]
)
