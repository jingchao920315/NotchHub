import AppKit
import CoreModel
import SwiftUI
import WidgetShared

// MARK: - 高清界面截图导出器（使用脱敏演示数据，供 README 展示）

@MainActor
enum ScreenshotExporter {
    static func exportAll(store: MetricsStore, to outputDir: URL) async {
        try? FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

        let vm = PanelViewModel()
        let updateMgr = UpdateManager(store: store)
        let telemetrySvc = TelemetryService()
        let rootPanel = MainPanelView(
            store: store,
            updateManager: updateMgr,
            viewModel: vm,
            onOpenSettings: {},
            onRequestLocation: {}
        )
        .frame(width: 424, height: 620)
        .background(Color(nsColor: NSColor(srgbRed: 0.07, green: 0.08, blue: 0.11, alpha: 1.0)))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(.white.opacity(0.14), lineWidth: 1)
        )
        .padding(16)
        .background(Color(nsColor: NSColor(srgbRed: 0.04, green: 0.05, blue: 0.07, alpha: 1.0)))
        .environment(\.colorScheme, .dark)

        let panelWin = makeOffscreenWindow(width: 456, height: 652, rootView: rootPanel)
        panelWin.orderFrontRegardless()

        let tabs: [(PanelTab, String)] = [
            (.overview, "overview.png"),
            (.performance, "performance.png"),
            (.ai, "ai-quota.png"),
            (.devices, "devices.png"),
        ]

        for (tab, filename) in tabs {
            vm.activeTab = tab
            try? await Task.sleep(for: .milliseconds(350))
            if let view = panelWin.contentView {
                capture(view: view, to: outputDir.appendingPathComponent(filename))
            }
        }
        panelWin.orderOut(nil)

        let settingsRouter = SettingsRouter()
        let settingsRoot = SettingsView(
            store: store,
            updateManager: updateMgr,
            telemetryService: telemetrySvc,
            router: settingsRouter,
            lastWidgetSyncAt: Date(),
            onLaunchAtLoginChange: { _ in },
            onHotKeyChange: { _ in },
            onEvaluateNotch: {},
            onSyncWidgets: {},
            solidSidebarForExport: true
        )
        .frame(width: 900, height: 600)
        .background(Color(nsColor: NSColor(srgbRed: 0.11, green: 0.12, blue: 0.15, alpha: 1.0)))
        .environment(\.colorScheme, .dark)

        let settingsWin = NSWindow(
            contentRect: NSRect(x: 80, y: 80, width: 900, height: 600),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        settingsWin.title = ""
        settingsWin.titleVisibility = .hidden
        settingsWin.titlebarAppearsTransparent = true
        settingsWin.appearance = NSAppearance(named: .darkAqua)
        settingsWin.backgroundColor = NSColor(srgbRed: 0.11, green: 0.12, blue: 0.15, alpha: 1.0)
        let settingsHosting = NSHostingView(rootView: settingsRoot)
        settingsHosting.frame = NSRect(x: 0, y: 0, width: 900, height: 600)
        settingsHosting.appearance = NSAppearance(named: .darkAqua)
        settingsWin.contentView = settingsHosting
        settingsWin.orderFrontRegardless()
        try? await Task.sleep(for: .milliseconds(550))
        if let view = settingsWin.contentView {
            capture(view: view, to: outputDir.appendingPathComponent("settings.png"))
        }
        settingsWin.orderOut(nil)

        // 额外导出程序坞图标 + 桌面小组件全景展示图（供视觉验证与文档展示）
        let showcaseView = WidgetsAndDockShowcaseView(store: store)
            .frame(width: 820, height: 460)
            .environment(\.colorScheme, .dark)
        let showcaseWin = makeOffscreenWindow(width: 820, height: 460, rootView: showcaseView)
        showcaseWin.orderFrontRegardless()
        try? await Task.sleep(for: .milliseconds(350))
        if let view = showcaseWin.contentView {
            capture(view: view, to: outputDir.appendingPathComponent("widgets-dock.png"))
        }
        showcaseWin.orderOut(nil)
    }

    private static func makeOffscreenWindow<V: View>(width: CGFloat, height: CGFloat, rootView: V) -> NSWindow {
        let win = NSWindow(
            contentRect: NSRect(x: 80, y: 80, width: width, height: height),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        win.appearance = NSAppearance(named: .darkAqua)
        win.isOpaque = false
        win.backgroundColor = .clear
        let hosting = NSHostingView(rootView: rootView)
        hosting.frame = NSRect(x: 0, y: 0, width: width, height: height)
        hosting.appearance = NSAppearance(named: .darkAqua)
        win.contentView = hosting
        return win
    }

    private static func capture(view: NSView, to url: URL) {
        view.layoutSubtreeIfNeeded()
        let bounds = view.bounds
        guard let rep = view.bitmapImageRepForCachingDisplay(in: bounds) else { return }
        rep.size = bounds.size
        view.cacheDisplay(in: bounds, to: rep)
        guard let data = rep.representation(using: .png, properties: [:]) else { return }
        try? data.write(to: url, options: .atomic)
    }
}

private struct WidgetsAndDockShowcaseView: View {
    let store: MetricsStore

    var body: some View {
        let snap = store.makeWidgetSnapshot()
        ZStack(alignment: .bottom) {
            // macOS 暗色流体质感壁纸背景
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.05, blue: 0.09),
                    Color(red: 0.17, green: 0.06, blue: 0.12),
                    Color(red: 0.07, green: 0.08, blue: 0.15),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 24) {
                    widgetGlassShell(width: 170, height: 170) {
                        NotchDeviceRingsCardView(snapshot: snap).padding(14)
                    }
                    widgetGlassShell(width: 170, height: 170) {
                        NotchAIRingsCardView(snapshot: snap).padding(14)
                    }
                    widgetGlassShell(width: 364, height: 170) {
                        NotchDashboardMediumCardView(snapshot: snap).padding(14)
                    }
                }

                Spacer()
            }
            .padding(28)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            // 模拟底部程序坞实况条（展示 3 种风格程序坞实时图标）
            HStack(spacing: 16) {
                ForEach(MenuBarStyle.allCases) { style in
                    VStack(spacing: 4) {
                        DockIconPreviewView(state: dockState(for: style), size: 68)
                        Text(style.title)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 12)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(.white.opacity(0.20), lineWidth: 0.9)
            )
            .padding(.bottom, 22)
        }
    }

    private func widgetGlassShell<Content: View>(width: CGFloat, height: CGFloat, @ViewBuilder content: () -> Content) -> some View {
        content()
            .frame(width: width, height: height)
            .background(Color(red: 0.10, green: 0.11, blue: 0.14).opacity(0.62))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(.white.opacity(0.22), lineWidth: 0.9)
            )
            .shadow(color: .black.opacity(0.45), radius: 18, y: 8)
    }

    private func dockState(for style: MenuBarStyle) -> DockRenderState {
        var st = DockIconRenderer.state(from: store, systemIsDark: true)
        st.style = style
        return st
    }
}
