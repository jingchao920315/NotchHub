import SwiftUI
import WidgetKit
import WidgetShared

// MARK: - 共享 TimelineEntry 与静态配置 Provider

struct NotchWidgetEntry: TimelineEntry, Sendable {
    let date: Date
    let snapshot: WidgetSnapshot
}

struct NotchWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> NotchWidgetEntry {
        NotchWidgetEntry(date: Date(), snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (NotchWidgetEntry) -> Void) {
        let snap = context.isPreview
            ? (WidgetSnapshotStore.readFromWidget() ?? .placeholder)
            : (WidgetSnapshotStore.readFromWidget() ?? .placeholder)
        completion(NotchWidgetEntry(date: Date(), snapshot: snap))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<NotchWidgetEntry>) -> Void) {
        let now = Date()
        let snap = WidgetSnapshotStore.readFromWidget() ?? .placeholder
        let entry = NotchWidgetEntry(date: now, snapshot: snap)
        let nextRefresh = now.addingTimeInterval(300)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }
}

// MARK: - 1. 设备电量圆环小组件（2×2 · 与 macOS 原生电池外观一致）

struct NotchHubDeviceRingsWidget: Widget {
    let kind = "NotchHubDeviceRings"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: NotchWidgetProvider()) { entry in
            NotchDeviceRingsCardView(snapshot: entry.snapshot)
                .padding(14)
                .containerBackground(.fill.tertiary, for: .widget)
                .widgetURL(URL(string: "notchhub://tab/devices"))
        }
        .configurationDisplayName("设备电量圆环")
        .description("2×2 圆环实时显示 MacBook 与已连接蓝牙外设电量。")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}

// MARK: - 2. AI 额度圆环小组件（2×2）

struct NotchHubAIRingsWidget: Widget {
    let kind = "NotchHubAIRings"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: NotchWidgetProvider()) { entry in
            NotchAIRingsCardView(snapshot: entry.snapshot)
                .padding(14)
                .containerBackground(.fill.tertiary, for: .widget)
                .widgetURL(URL(string: "notchhub://tab/ai"))
        }
        .configurationDisplayName("AI 额度看板")
        .description("底边进度胶囊实时展示 Antigravity、Codex、Claude 的 5h 与周额度。")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}

// MARK: - 3. 系统性能圆环小组件（2×2）

struct NotchHubSystemRingsWidget: Widget {
    let kind = "NotchHubSystemRings"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: NotchWidgetProvider()) { entry in
            NotchSystemRingsCardView(snapshot: entry.snapshot)
                .padding(14)
                .containerBackground(.fill.tertiary, for: .widget)
                .widgetURL(URL(string: "notchhub://tab/performance"))
        }
        .configurationDisplayName("系统性能圆环")
        .description("实时查看 CPU、GPU、内存占用与 SoC 温度。")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}

// MARK: - 4. 全能聚合看板小组件（4×2 中组件）

struct NotchHubDashboardWidget: Widget {
    let kind = "NotchHubDashboard"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: NotchWidgetProvider()) { entry in
            NotchDashboardMediumCardView(snapshot: entry.snapshot)
                .padding(14)
                .containerBackground(.fill.tertiary, for: .widget)
                .widgetURL(URL(string: "notchhub://tab/overview"))
        }
        .configurationDisplayName("NotchHub 聚合看板")
        .description("同屏呈现硬件负载、网络蓝牙与三工具 AI 5h/周额度。")
        .supportedFamilies([.systemMedium])
        .contentMarginsDisabled()
    }
}

// MARK: - WidgetBundle 入口

@main
struct NotchHubWidgetBundle: WidgetBundle {
    var body: some Widget {
        NotchHubDeviceRingsWidget()
        NotchHubAIRingsWidget()
        NotchHubSystemRingsWidget()
        NotchHubDashboardWidget()
    }
}
