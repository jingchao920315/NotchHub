import AppKit
import CoreModel
import Observation
import SwiftUI

// MARK: - 原生 macOS 风格设置主窗口（6 分组 · 无标题固定顶栏 + 最左侧折叠按钮 + 隔离滚动区）

enum SettingsTab: String, CaseIterable, Identifiable {
    case appearanceStyle
    case desktopWidgets
    case instances
    case aiUsage
    case quickActions
    case monitoringGeneral

    var id: String { rawValue }

    var title: String {
        switch self {
        case .appearanceStyle: "外观与图标位置"
        case .desktopWidgets: "桌面小组件"
        case .instances: "菜单栏扩展条"
        case .aiUsage: "AI 额度"
        case .quickActions: "快捷操作与电源"
        case .monitoringGeneral: "监控、告警与通用"
        }
    }

    var symbol: String {
        switch self {
        case .appearanceStyle: "paintbrush.pointed"
        case .desktopWidgets: "rectangle.3.group"
        case .instances: "menubar.rectangle"
        case .aiUsage: "sparkles"
        case .quickActions: "switch.2"
        case .monitoringGeneral: "gearshape"
        }
    }
}

@MainActor
@Observable
final class SettingsRouter {
    var selectedTab: SettingsTab = .appearanceStyle
}

struct SettingsView: View {
    @Bindable var store: MetricsStore
    @Bindable var updateManager: UpdateManager
    @Bindable var telemetryService: TelemetryService
    @Bindable var router: SettingsRouter
    var lastWidgetSyncAt: Date? = nil
    let onLaunchAtLoginChange: (Bool) -> Void
    let onHotKeyChange: (Bool) -> Void
    let onEvaluateNotch: () -> Void
    let onSyncWidgets: () -> Void
    var onOpenOnboarding: () -> Void = {}
    var solidSidebarForExport: Bool = false

    @State private var isSidebarVisible = true
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let palette = ResolvedPalette(theme: store.config.accentTheme, colorScheme: colorScheme)

        VStack(spacing: 0) {
            // 固定 38pt 顶栏（不显示标题文字；最左侧红绿灯旁放置折叠按钮；支持原生拖拽窗口）
            topToolbarBar(palette: palette)

            Divider().opacity(0.32)

            // 主内容分栏严格位于顶栏下方并独立裁剪，滚动绝不会与顶栏或折叠按钮重叠
            HStack(spacing: 0) {
                if isSidebarVisible {
                    sidebarPane(palette: palette)
                        .frame(width: 198)
                        .transition(.move(edge: .leading).combined(with: .opacity))

                    Divider().opacity(0.32)
                }

                detailContent
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .ignoresSafeArea(.container, edges: .top)
        .tint(ThemePalette.accent(for: store.config.accentTheme))
    }

    private func topToolbarBar(palette: ResolvedPalette) -> some View {
        HStack(spacing: 0) {
            // 左侧：折叠按钮贴合侧边栏右缘（与参考图一致）；侧边栏收起后回到最左侧
            if isSidebarVisible {
                HStack(spacing: 0) {
                    if solidSidebarForExport {
                        sidebarToggle(palette: palette)
                            .padding(.leading, 14)
                        Spacer(minLength: 0)
                    } else {
                        Spacer(minLength: 0)
                        sidebarToggle(palette: palette)
                            .padding(.trailing, 12)
                    }
                }
                .frame(width: 198)
                .animation(.easeInOut(duration: 0.18), value: solidSidebarForExport)
            } else {
                sidebarToggle(palette: palette)
                    .padding(.leading, 78)
            }

            // 内容列面包屑：设置 / 当前分组
            BreadcrumbLabel(parent: "设置", current: router.selectedTab.title, palette: palette)
                .padding(.leading, isSidebarVisible ? 14 : 4)

            Spacer(minLength: 10)

            // 右侧动作组：更新状态胶囊 + 刷新 + 引导
            UpdateConnectControl(updateManager: updateManager, palette: palette, compact: false)

            TopBarIconButton(
                symbol: "arrow.clockwise",
                palette: palette,
                hoverRotation: 90,
                size: 28,
                help: "立即刷新全部指标 (⌘R)"
            ) {
                store.refreshAllNow()
            }

            TopBarIconButton(
                symbol: "questionmark.circle",
                palette: palette,
                hoverRotation: 20,
                size: 28,
                help: "重新查看新手指引与匿名统计说明"
            ) {
                onOpenOnboarding()
            }
            .padding(.trailing, 14)
        }
        .frame(height: 40)
        .background(
            ZStack {
                if colorScheme == .dark {
                    Color(red: 0.11, green: 0.12, blue: 0.15)
                } else {
                    Color(nsColor: .windowBackgroundColor)
                }
                SettingsWindowDragView()
            }
        )
    }

    private func sidebarToggle(palette: ResolvedPalette) -> some View {
        TopBarIconButton(
            symbol: "sidebar.left",
            palette: palette,
            hoverRotation: -16,
            size: 26,
            help: isSidebarVisible ? "收起侧边栏" : "展开侧边栏"
        ) {
            withAnimation(.easeInOut(duration: 0.18)) {
                isSidebarVisible.toggle()
            }
        }
    }

    @ViewBuilder
    private var detailContent: some View {
        switch router.selectedTab {
        case .appearanceStyle:
            AppearanceAndStyleSettingsView(store: store, onOpenOnboarding: onOpenOnboarding)
        case .desktopWidgets:
            DesktopWidgetsSettingsView(
                store: store,
                lastSyncedAt: lastWidgetSyncAt,
                onSyncNow: onSyncWidgets
            )
        case .instances:
            InstancesSettingsView(store: store)
        case .aiUsage:
            AIUsageSettingsView(store: store)
        case .quickActions:
            QuickActionsSettingsView(store: store)
        case .monitoringGeneral:
            AlertsAndAppSettingsView(
                store: store,
                updateManager: updateManager,
                telemetryService: telemetryService,
                onLaunchAtLoginChange: onLaunchAtLoginChange,
                onHotKeyChange: onHotKeyChange,
                onEvaluateNotch: onEvaluateNotch,
                onOpenOnboarding: onOpenOnboarding
            )
        }
    }

    private func sidebarPane(palette: ResolvedPalette) -> some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("外观与布局")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 10)
                        .padding(.bottom, 2)
                    sidebarItem(.appearanceStyle, palette: palette)
                    sidebarItem(.desktopWidgets, palette: palette)
                    sidebarItem(.instances, palette: palette)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("能力与规则")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 10)
                        .padding(.bottom, 2)
                    sidebarItem(.aiUsage, palette: palette)
                    sidebarItem(.quickActions, palette: palette)
                    sidebarItem(.monitoringGeneral, palette: palette)
                }

                Spacer(minLength: 0)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 8)
        }
        .background(
            solidSidebarForExport
                ? Color(red: 0.08, green: 0.09, blue: 0.12)
                : (colorScheme == .dark ? Color(red: 0.085, green: 0.095, blue: 0.125) : Color.primary.opacity(0.03))
        )
    }

    private func sidebarItem(_ tab: SettingsTab, palette: ResolvedPalette) -> some View {
        let active = router.selectedTab == tab
        return Button {
            withAnimation(.easeOut(duration: 0.16)) {
                router.selectedTab = tab
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: tab.symbol)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(active ? palette.accent : .secondary)
                    .frame(width: 18)
                Text(tab.title)
                    .font(.system(size: 12.5, weight: active ? .semibold : .regular))
                    .foregroundStyle(active ? Color.primary : Color.primary.opacity(0.84))
                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(active ? palette.accent.opacity(colorScheme == .dark ? 0.22 : 0.14) : .clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(active ? palette.accent.opacity(0.35) : .clear, lineWidth: 0.6)
            )
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private struct SettingsWindowDragView: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = DragAreaNSView()
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}

    private final class DragAreaNSView: NSView {
        override var mouseDownCanMoveWindow: Bool { true }
    }
}
