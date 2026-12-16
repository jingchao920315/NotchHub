import AppKit
import CoreLocation
import CoreModel
import Observation
import ServiceManagement
import SwiftUI
import SystemKit
import UserNotifications

// MARK: - 应用生命周期协调器

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, @preconcurrency CLLocationManagerDelegate {
    let store = MetricsStore()
    let telemetryService = TelemetryService()
    private(set) lazy var updateManager = UpdateManager(store: store)
    private var statusController: StatusItemController?
    private var dockController: DockIconController?
    private var widgetSyncController: WidgetSyncController?
    private var panelController: PanelController?
    private var settingsWindow: NSWindow?
    private var onboardingWindow: NSWindow?
    private var settingsRouter = SettingsRouter()
    private let hotKeyManager = GlobalHotKeyManager()
    private let locationManager = CLLocationManager()
    private var sleepObservers: [NSObjectProtocol] = []
    private var notchTimer: Timer?
    private var lastAppliedPlacement: DisplayPlacement?

    func applicationDidFinishLaunching(_ notification: Notification) {
        if let idx = CommandLine.arguments.firstIndex(of: "--export-screenshots"),
           idx + 1 < CommandLine.arguments.count {
            let dir = URL(fileURLWithPath: CommandLine.arguments[idx + 1])
            NSApp.setActivationPolicy(.prohibited)
            store.loadDemoData()
            Task { @MainActor in
                await ScreenshotExporter.exportAll(store: store, to: dir)
                NSApp.terminate(nil)
            }
            return
        }

        NSApp.setActivationPolicy(.accessory)

        statusController = StatusItemController(store: store, updateManager: updateManager)
        dockController = DockIconController(store: store)
        widgetSyncController = WidgetSyncController(store: store)
        panelController = PanelController(store: store, updateManager: updateManager)
        panelController?.onOpenSettings = { [weak self] in
            let hasUpdate = self?.updateManager.availableRelease != nil
            self?.openSettingsWindow(initialTab: hasUpdate ? .monitoringGeneral : nil)
        }
        panelController?.onRequestLocation = { [weak self] in
            self?.requestLocationForSSID()
        }

        statusController?.onTogglePanel = { [weak self] anchorButton in
            self?.panelController?.toggle(anchor: .statusBar(anchorButton))
        }
        statusController?.onOpenSettings = { [weak self] in
            self?.openSettingsWindow()
        }
        statusController?.onOpenWidgetSettings = { [weak self] in
            self?.openSettingsWindow(initialTab: .desktopWidgets)
        }
        statusController?.onOpenUpdateSettings = { [weak self] in
            self?.openSettingsWindow(initialTab: .monitoringGeneral)
        }
        statusController?.onSyncWidgets = { [weak self] in
            self?.widgetSyncController?.syncNow(forceReload: true)
        }

        applyIconPlacement(force: true)
        observePlacement()

        // E4 全局热键 ⌥⌘S
        hotKeyManager.register(enabled: store.config.globalHotKeyEnabled) { [weak self] in
            guard let self else { return }
            self.panelController?.toggle(anchor: self.preferredAnchor())
        }

        // E2 告警通知桥接与新版本更新提示
        setupNotifications()
        store.onAlerts = { [weak self] events in
            self?.deliverNotifications(events)
        }
        updateManager.onNewVersionDiscovered = { [weak self] manifest in
            self?.deliverUpdateNotification(manifest)
        }

        // 休眠 / 锁屏暂停采样以省电
        let ws = NSWorkspace.shared.notificationCenter
        sleepObservers.append(ws.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.store.isScreenAsleep = true }
        })
        sleepObservers.append(ws.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in
                self?.store.isScreenAsleep = false
                self?.store.refreshAllNow()
                if let self {
                    self.telemetryService.triggerCheckIfNeeded(store: self.store)
                    if self.store.config.autoCheckUpdates {
                        self.updateManager.checkForUpdatesNow(manual: false)
                    }
                }
            }
        })

        locationManager.delegate = self
        store.start()
        telemetryService.start(store: store)
        updateManager.start()

        // E1 刘海周期检测
        evaluateNotch()
        notchTimer = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.evaluateNotch() }
        }

        // 启动后短暂延迟自动展开主面板，给予明确可见反馈（避免纯菜单栏应用静默驻留误以为未启动）
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
            guard let self else { return }
            self.panelController?.open(anchor: self.preferredAnchor())
            if self.store.config.telemetryConsent == .undecided {
                self.presentTelemetryOnboarding(isReopened: false)
            }
        }
    }

    private func preferredAnchor() -> PanelAnchor {
        if store.config.iconPlacement.showsInMenuBar {
            return .statusBar(statusController?.primaryAnchorButton())
        }
        return .dock(nil)
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls where url.scheme == "notchhub" {
            let segment = url.pathComponents.dropFirst().first ?? url.host
            let targetTab: PanelTab = switch url.lastPathComponent {
            case "devices": .devices
            case "ai": .ai
            case "performance": .performance
            case "overview": .overview
            default:
                switch segment {
                case "devices": .devices
                case "ai": .ai
                case "performance": .performance
                default: .overview
                }
            }
            panelController?.open(tab: targetTab, anchor: preferredAnchor())
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        panelController?.toggle(anchor: .dock(NSEvent.mouseLocation))
        return true
    }

    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        let menu = NSMenu()
        let openPanel = NSMenuItem(title: "打开 / 收起状态面板", action: #selector(dockTogglePanel), keyEquivalent: "")
        openPanel.target = self
        menu.addItem(openPanel)

        let awakeTitle = store.displayAwake ? "关闭屏幕常亮" : "开启屏幕常亮（1 小时）"
        let awakeItem = NSMenuItem(title: awakeTitle, action: #selector(dockToggleDisplayAwake), keyEquivalent: "")
        awakeItem.target = self
        menu.addItem(awakeItem)

        let syncWidgetsItem = NSMenuItem(title: "刷新桌面小组件", action: #selector(dockSyncWidgets), keyEquivalent: "")
        syncWidgetsItem.target = self
        menu.addItem(syncWidgetsItem)

        let refreshItem = NSMenuItem(title: "立即刷新全部指标", action: #selector(dockRefreshNow), keyEquivalent: "")
        refreshItem.target = self
        menu.addItem(refreshItem)

        menu.addItem(.separator())

        let settingsItem = NSMenuItem(title: "外观与程序坞设置…", action: #selector(dockOpenSettings), keyEquivalent: "")
        settingsItem.target = self
        menu.addItem(settingsItem)

        let updateTitle = updateManager.availableRelease.map { "发现新版本 v\($0.version) · 前往升级…" } ?? "检查更新…"
        let updateItem = NSMenuItem(title: updateTitle, action: #selector(dockCheckUpdates), keyEquivalent: "")
        updateItem.target = self
        menu.addItem(updateItem)
        return menu
    }

    @objc private func dockTogglePanel() {
        panelController?.toggle(anchor: .dock(NSEvent.mouseLocation))
    }

    @objc private func dockToggleDisplayAwake() {
        store.toggleAction(.keepDisplayAwake, duration: store.displayAwake ? nil : 3600)
    }

    @objc private func dockSyncWidgets() {
        widgetSyncController?.syncNow(forceReload: true)
    }

    @objc private func dockRefreshNow() {
        store.refreshAllNow()
    }

    @objc private func dockOpenSettings() {
        openSettingsWindow(initialTab: .appearanceStyle)
    }

    @objc private func dockCheckUpdates() {
        updateManager.checkForUpdatesNow(manual: true)
        openSettingsWindow(initialTab: .monitoringGeneral)
    }

    private func observePlacement() {
        withObservationTracking {
            _ = store.config.iconPlacement
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                self?.applyIconPlacement(force: false)
                self?.observePlacement()
            }
        }
    }

    func applyIconPlacement(force: Bool) {
        let placement = store.config.iconPlacement
        if force || lastAppliedPlacement != placement {
            lastAppliedPlacement = placement
            let wasSettingsVisible = settingsWindow?.isVisible == true
            NSApp.setActivationPolicy(placement.showsInDock ? .regular : .accessory)
            if wasSettingsVisible {
                NSApp.activate(ignoringOtherApps: true)
                settingsWindow?.makeKeyAndOrderFront(nil)
            }
        }
        dockController?.setActive(placement.showsInDock)
    }

    func applicationWillTerminate(_ notification: Notification) {
        store.flushConfigSave()
        hotKeyManager.unregister()
        notchTimer?.invalidate()
        for obs in sleepObservers { NSWorkspace.shared.notificationCenter.removeObserver(obs) }
        telemetryService.stop()
        updateManager.stop()
        store.stop()
    }

    func openSettingsWindow(initialTab: SettingsTab? = nil) {
        if let initialTab {
            settingsRouter.selectedTab = initialTab
        }
        if settingsWindow == nil {
            let root = SettingsView(
                store: store,
                updateManager: updateManager,
                telemetryService: telemetryService,
                router: settingsRouter,
                lastWidgetSyncAt: widgetSyncController?.lastSyncedAt,
                onLaunchAtLoginChange: { [weak self] in self?.syncLaunchAtLogin($0) },
                onHotKeyChange: { [weak self] in self?.syncHotKey($0) },
                onEvaluateNotch: { [weak self] in self?.evaluateNotch() },
                onSyncWidgets: { [weak self] in self?.widgetSyncController?.syncNow(forceReload: true) },
                onOpenOnboarding: { [weak self] in self?.presentTelemetryOnboarding(isReopened: true) }
            )
            let win = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 920, height: 640),
                styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                backing: .buffered,
                defer: false
            )
            win.title = ""
            win.titleVisibility = .hidden
            win.titlebarAppearsTransparent = true
            win.minSize = NSSize(width: 820, height: 560)
            win.isReleasedWhenClosed = false
            win.collectionBehavior.insert(.moveToActiveSpace)
            win.contentView = NSHostingView(rootView: root)
            win.center()
            settingsWindow = win
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
        settingsWindow?.orderFrontRegardless()
    }

    func requestLocationForSSID() {
        locationManager.requestWhenInUseAuthorization()
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor [weak self] in
            await self?.store.refreshMedium()
        }
    }

    func syncLaunchAtLogin(_ enabled: Bool) {
        if enabled {
            try? SMAppService.mainApp.register()
        } else {
            try? SMAppService.mainApp.unregister()
        }
    }

    func syncHotKey(_ enabled: Bool) {
        hotKeyManager.register(enabled: enabled) { [weak self] in
            guard let self else { return }
            self.panelController?.toggle(anchor: self.preferredAnchor())
        }
    }

    func evaluateNotch() {
        let eval = NotchGuard.evaluate(enabled: store.config.notchGuardEnabled)
        store.availableMenuBarWidth = eval.availableRightWidth.map { Double($0) }
        store.notchWarning = eval.warning
    }

    private func setupNotifications() {
        Task.detached(priority: .utility) {
            _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        }
    }

    private func deliverNotifications(_ events: [AlertEvent]) {
        let center = UNUserNotificationCenter.current()
        for ev in events {
            let content = UNMutableNotificationContent()
            content.title = ev.title
            content.body = ev.body
            content.sound = .default
            let req = UNNotificationRequest(identifier: "\(ev.id)-\(Int(Date().timeIntervalSince1970))", content: content, trigger: nil)
            center.add(req)
        }
    }

    private func deliverUpdateNotification(_ manifest: ReleaseManifest) {
        let content = UNMutableNotificationContent()
        content.title = "NotchHub 有新版本可用（v\(manifest.version)）"
        content.body = manifest.release_notes.isEmpty ? "打开面板或「设置 → 软件更新」即可一键升级。" : manifest.release_notes
        content.sound = .default
        let req = UNNotificationRequest(identifier: "notchhub-update-\(manifest.version)", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(req)
    }

    private func presentTelemetryOnboarding(isReopened: Bool) {
        if let existing = onboardingWindow {
            NSApp.activate(ignoringOtherApps: true)
            existing.makeKeyAndOrderFront(nil)
            existing.orderFrontRegardless()
            return
        }

        let commitConsent: (Bool) -> Void = { [weak self] enabled in
            guard let self else { return }
            self.store.config.telemetryConsent = enabled ? .enabled : .disabled
            self.store.flushConfigSave()
            if enabled {
                self.telemetryService.triggerCheckIfNeeded(store: self.store)
            }
        }

        let view = TelemetryOnboardingView(
            store: store,
            isReopened: isReopened,
            onFinish: { [weak self] enabled in
                guard let self else { return }
                commitConsent(enabled)
                let win = self.onboardingWindow
                self.onboardingWindow = nil
                win?.close()
                if !isReopened {
                    self.panelController?.open(anchor: self.preferredAnchor())
                }
            },
            onCustomize: { [weak self] enabled in
                guard let self else { return }
                commitConsent(enabled)
                let win = self.onboardingWindow
                self.onboardingWindow = nil
                win?.close()
                self.openSettingsWindow(initialTab: .appearanceStyle)
            }
        )

        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 548, height: 500),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        win.title = isReopened ? "NotchHub 新手引导" : "欢迎使用 NotchHub"
        win.isReleasedWhenClosed = false
        win.delegate = self
        win.collectionBehavior.insert(.moveToActiveSpace)
        win.contentView = NSHostingView(rootView: view)
        win.center()
        onboardingWindow = win

        NSApp.activate(ignoringOtherApps: true)
        win.makeKeyAndOrderFront(nil)
        win.orderFrontRegardless()
    }

    func windowWillClose(_ notification: Notification) {
        // 直接点击引导窗口红叉关闭时，保持原 telemetryConsent（如 .undecided 下次启动再询问）
        if let closing = notification.object as? NSWindow, closing === onboardingWindow {
            onboardingWindow = nil
        }
    }
}
