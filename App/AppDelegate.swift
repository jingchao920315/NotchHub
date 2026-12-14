import AppKit
import CoreLocation
import CoreModel
import ServiceManagement
import SwiftUI
import SystemKit
import UserNotifications

// MARK: - 应用生命周期协调器

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, @preconcurrency CLLocationManagerDelegate {
    let store = MetricsStore()
    private var statusController: StatusItemController?
    private var panelController: PanelController?
    private var settingsWindow: NSWindow?
    private let hotKeyManager = GlobalHotKeyManager()
    private let locationManager = CLLocationManager()
    private var sleepObservers: [NSObjectProtocol] = []
    private var notchTimer: Timer?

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

        statusController = StatusItemController(store: store)
        panelController = PanelController(store: store)
        panelController?.onOpenSettings = { [weak self] in
            self?.openSettingsWindow()
        }
        panelController?.onRequestLocation = { [weak self] in
            self?.requestLocationForSSID()
        }

        statusController?.onTogglePanel = { [weak self] anchorButton in
            self?.panelController?.toggle(relativeTo: anchorButton)
        }
        statusController?.onOpenSettings = { [weak self] in
            self?.openSettingsWindow()
        }

        // E4 全局热键 ⌥⌘S
        hotKeyManager.register(enabled: store.config.globalHotKeyEnabled) { [weak self] in
            guard let self else { return }
            let btn = self.statusController?.primaryAnchorButton()
            self.panelController?.toggle(relativeTo: btn)
        }

        // E2 告警通知桥接
        setupNotifications()
        store.onAlerts = { [weak self] events in
            self?.deliverNotifications(events)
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
            }
        })

        locationManager.delegate = self
        store.start()

        // E1 刘海周期检测
        evaluateNotch()
        notchTimer = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.evaluateNotch() }
        }

        // 启动后短暂延迟自动展开主面板，给予明确可见反馈（避免纯菜单栏应用静默驻留误以为未启动）
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
            guard let self else { return }
            self.panelController?.open(relativeTo: self.statusController?.primaryAnchorButton())
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        panelController?.open(relativeTo: statusController?.primaryAnchorButton())
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        hotKeyManager.unregister()
        notchTimer?.invalidate()
        for obs in sleepObservers { NSWorkspace.shared.notificationCenter.removeObserver(obs) }
        store.stop()
    }

    func openSettingsWindow() {
        if settingsWindow == nil {
            let root = SettingsView(
                store: store,
                onLaunchAtLoginChange: { [weak self] in self?.syncLaunchAtLogin($0) },
                onHotKeyChange: { [weak self] in self?.syncHotKey($0) },
                onEvaluateNotch: { [weak self] in self?.evaluateNotch() }
            )
            let win = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 920, height: 640),
                styleMask: [.titled, .closable, .miniaturizable, .resizable],
                backing: .buffered,
                defer: false
            )
            win.title = "NotchHub 设置"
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

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { await store.refreshMedium() }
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
            let btn = self.statusController?.primaryAnchorButton()
            self.panelController?.toggle(relativeTo: btn)
        }
    }

    func evaluateNotch() {
        let eval = NotchGuard.evaluate(enabled: store.config.notchGuardEnabled)
        store.availableMenuBarWidth = eval.availableRightWidth.map { Double($0) }
        store.notchWarning = eval.warning
    }

    private func setupNotifications() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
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
}
