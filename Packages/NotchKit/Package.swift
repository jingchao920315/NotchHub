// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NotchKit",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "SystemKit", targets: ["SystemKit"]),
        .library(name: "AIUsageKit", targets: ["AIUsageKit"]),
        .library(name: "WidgetShared", targets: ["WidgetShared"]),
        .library(name: "CoreModel", targets: ["CoreModel"]),
    ],
    targets: [
        // 轻量级桌面小组件数据契约与共享 SwiftUI 视图（无硬件依赖）
        .target(name: "WidgetShared"),
        // 系统指标采集 + 快捷操作（私有 API 统一 dlsym 动态解析）
        .target(
            name: "SystemKit",
            // 大量 Mach/IOKit C 全局变量（mach_task_self_ 等），该模块使用 Swift 5 语言模式
            swiftSettings: [.swiftLanguageMode(.v5)],
            linkerSettings: [
                .linkedFramework("AudioToolbox"),
                .linkedFramework("IOKit"),
                .linkedFramework("CoreWLAN"),
                .linkedFramework("IOBluetooth"),
                .linkedFramework("CoreAudio"),
                .linkedFramework("SystemConfiguration"),
            ]
        ),
        // AI 编程工具用量统计（Codex / Claude Code）
        .target(name: "AIUsageKit"),
        // Store、调度器、配置、告警
        .target(name: "CoreModel", dependencies: ["SystemKit", "AIUsageKit", "WidgetShared"]),
        .testTarget(name: "SystemKitTests", dependencies: ["SystemKit"]),
        .testTarget(name: "AIUsageKitTests", dependencies: ["AIUsageKit"],
                    resources: [.copy("Fixtures")]),
        .testTarget(name: "CoreModelTests", dependencies: ["CoreModel"]),
    ]
)
