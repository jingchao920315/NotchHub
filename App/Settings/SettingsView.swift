import CoreModel
import SwiftUI

// MARK: - 原生 macOS 风格设置主窗口（5 分组）

enum SettingsTab: String, CaseIterable, Identifiable {
    case appearanceStyle
    case instances
    case aiUsage
    case quickActions
    case monitoringGeneral

    var id: String { rawValue }

    var title: String {
        switch self {
        case .appearanceStyle: "外观与菜单栏"
        case .instances: "菜单栏扩展条"
        case .aiUsage: "AI 额度"
        case .quickActions: "快捷操作与电源"
        case .monitoringGeneral: "监控、告警与通用"
        }
    }

    var symbol: String {
        switch self {
        case .appearanceStyle: "paintbrush.pointed"
        case .instances: "menubar.rectangle"
        case .aiUsage: "sparkles"
        case .quickActions: "switch.2"
        case .monitoringGeneral: "gearshape"
        }
    }
}

struct SettingsView: View {
    @Bindable var store: MetricsStore
    let onLaunchAtLoginChange: (Bool) -> Void
    let onHotKeyChange: (Bool) -> Void
    let onEvaluateNotch: () -> Void
    var solidSidebarForExport: Bool = false

    @State private var selection: SettingsTab? = .appearanceStyle

    var body: some View {
        Group {
            if solidSidebarForExport {
                HStack(spacing: 0) {
                    exportSidebarView
                        .frame(width: 195)
                        .background(Color(red: 0.08, green: 0.09, blue: 0.12))
                    Divider().opacity(0.35)
                    detailContent
                }
            } else {
                NavigationSplitView {
                    sidebarList
                        .navigationSplitViewColumnWidth(min: 180, ideal: 195, max: 215)
                } detail: {
                    detailContent
                }
            }
        }
        .tint(ThemePalette.accent(for: store.config.accentTheme))
    }

    @ViewBuilder
    private var detailContent: some View {
        switch selection ?? .appearanceStyle {
        case .appearanceStyle:
            AppearanceAndStyleSettingsView(store: store)
        case .instances:
            InstancesSettingsView(store: store)
        case .aiUsage:
            AIUsageSettingsView(store: store)
        case .quickActions:
            QuickActionsSettingsView(store: store)
        case .monitoringGeneral:
            AlertsAndAppSettingsView(
                store: store,
                onLaunchAtLoginChange: onLaunchAtLoginChange,
                onHotKeyChange: onHotKeyChange,
                onEvaluateNotch: onEvaluateNotch
            )
        }
    }

    private var exportSidebarView: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("外观与布局")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                exportSidebarItem(.appearanceStyle)
                exportSidebarItem(.instances)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("能力与规则")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                exportSidebarItem(.aiUsage)
                exportSidebarItem(.quickActions)
                exportSidebarItem(.monitoringGeneral)
            }
            Spacer()
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 8)
    }

    private func exportSidebarItem(_ tab: SettingsTab) -> some View {
        let active = (selection ?? .appearanceStyle) == tab
        return HStack(spacing: 8) {
            Image(systemName: tab.symbol)
                .font(.system(size: 12.5))
                .foregroundStyle(active ? .white : .secondary)
                .frame(width: 18)
            Text(tab.title)
                .font(.system(size: 12.5, weight: active ? .semibold : .regular))
                .foregroundStyle(active ? .white : .primary.opacity(0.85))
            Spacer()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(active ? ThemePalette.accent(for: store.config.accentTheme).opacity(0.28) : .clear)
        )
    }

    @ViewBuilder
    private var sidebarList: some View {
        let base = List(selection: $selection) {
            Section("外观与布局") {
                tabRow(.appearanceStyle)
                tabRow(.instances)
            }
            Section("能力与规则") {
                tabRow(.aiUsage)
                tabRow(.quickActions)
                tabRow(.monitoringGeneral)
            }
        }
        .listStyle(.sidebar)

        if solidSidebarForExport {
            base
                .scrollContentBackground(.hidden)
                .background(Color(red: 0.08, green: 0.09, blue: 0.12))
        } else {
            base
        }
    }

    private func tabRow(_ tab: SettingsTab) -> some View {
        Label(tab.title, systemImage: tab.symbol)
            .tag(tab)
    }
}
