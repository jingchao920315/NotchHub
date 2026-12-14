import AppKit
import CoreModel
import SwiftUI

// MARK: - 高清界面截图导出器（使用脱敏演示数据，供 README 展示）

@MainActor
enum ScreenshotExporter {
    static func exportAll(store: MetricsStore, to outputDir: URL) async {
        try? FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

        let vm = PanelViewModel()
        let rootPanel = MainPanelView(
            store: store,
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

        let settingsRoot = SettingsView(
            store: store,
            onLaunchAtLoginChange: { _ in },
            onHotKeyChange: { _ in },
            onEvaluateNotch: {},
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
        settingsWin.title = "NotchHub 设置"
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
