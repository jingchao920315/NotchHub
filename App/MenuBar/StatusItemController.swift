import AppKit
import CoreModel
import Observation

// MARK: - 菜单栏 NSStatusItem 生命周期与响应观察（直接通过 button.image 渲染，完全兼容 macOS 14–26）

@MainActor
final class StatusItemController: NSObject {
    private let store: MetricsStore
    private let updateManager: UpdateManager
    private var trioItem: NSStatusItem?
    private var instanceItems: [UUID: NSStatusItem] = [:]
    nonisolated(unsafe) private var themeObserver: NSObjectProtocol?

    var onTogglePanel: ((NSView?) -> Void)?
    var onOpenSettings: (() -> Void)?
    var onOpenWidgetSettings: (() -> Void)?
    var onOpenUpdateSettings: (() -> Void)?
    var onSyncWidgets: (() -> Void)?

    init(store: MetricsStore, updateManager: UpdateManager) {
        self.store = store
        self.updateManager = updateManager
        super.init()
        syncItems()
        observeStore()
        themeObserver = DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name("AppleInterfaceThemeChangedNotification"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.updateViews()
            }
        }
    }

    deinit {
        if let themeObserver {
            DistributedNotificationCenter.default().removeObserver(themeObserver)
        }
    }

    func primaryAnchorButton() -> NSView? {
        trioItem?.button ?? instanceItems.values.first?.button
    }

    private func observeStore() {
        withObservationTracking {
            _ = store.config
            _ = store.battery
            _ = store.connectivity
            _ = store.audio
            _ = store.cpu
            _ = store.gpu
            _ = store.memory
            _ = store.disk
            _ = store.network
            _ = store.sensors
            _ = store.aiUsage
            _ = store.displayAwake
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                self?.syncItems()
                self?.updateViews()
                self?.observeStore()
            }
        }
    }

    private func syncItems() {
        let showInMenuBar = store.config.iconPlacement.showsInMenuBar

        // 1. 三合一图标
        if showInMenuBar && store.config.showTrioIcon {
            if trioItem == nil {
                let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
                item.autosaveName = "NotchHub.Trio"
                configureButton(item.button)
                trioItem = item
            }
        } else if let item = trioItem {
            NSStatusBar.system.removeStatusItem(item)
            trioItem = nil
        }

        // 2. 自定义实例
        let enabledInstances = showInMenuBar ? store.config.instances.filter(\.enabled) : []
        let wantedIDs = Set(enabledInstances.map(\.id))

        for (id, item) in instanceItems where !wantedIDs.contains(id) {
            NSStatusBar.system.removeStatusItem(item)
            instanceItems.removeValue(forKey: id)
        }

        for inst in enabledInstances where instanceItems[inst.id] == nil {
            let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
            item.autosaveName = "NotchHub.Instance.\(inst.id.uuidString)"
            configureButton(item.button)
            instanceItems[inst.id] = item
        }

        updateViews()
    }

    private func configureButton(_ button: NSStatusBarButton?) {
        guard let button else { return }
        button.title = ""
        button.imagePosition = .imageOnly
        button.target = self
        button.action = #selector(handleStatusButtonClick(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    private func updateViews() {
        if let trioItem, let btn = trioItem.button {
            let appearance = btn.effectiveAppearance
            let state = MenuBarRenderHelper.trioState(from: store)
            btn.image = MenuBarImageRenderer.renderTrio(state: state, appearance: appearance)
            trioItem.length = NSStatusItem.variableLength
        }

        for inst in store.config.instances where inst.enabled {
            guard let item = instanceItems[inst.id], let btn = item.button else { continue }
            let appearance = btn.effectiveAppearance
            let top = MenuBarRenderHelper.pieces(from: inst.topRow, store: store)
            let bottom = MenuBarRenderHelper.pieces(from: inst.bottomRow, store: store)
            btn.image = MenuBarImageRenderer.renderInstance(
                layout: inst.layout,
                topPieces: top,
                bottomPieces: bottom,
                appearance: appearance
            )
            item.length = NSStatusItem.variableLength
        }
    }

    @objc private func handleStatusButtonClick(_ sender: NSStatusBarButton) {
        let event = NSApp.currentEvent
        let isRightClick = event?.type == .rightMouseUp || (event?.modifierFlags.contains(.control) == true)
        if isRightClick, let event {
            showContextMenu(anchor: sender, event: event)
        } else {
            onTogglePanel?(sender)
        }
    }

    private func showContextMenu(anchor: NSView, event: NSEvent) {
        let menu = NSMenu()
        let openItem = NSMenuItem(title: "打开状态面板", action: #selector(menuTogglePanel), keyEquivalent: "")
        openItem.target = self
        menu.addItem(openItem)

        let refreshAI = NSMenuItem(title: "立即刷新 AI 用量", action: #selector(menuRefreshAI), keyEquivalent: "")
        refreshAI.target = self
        menu.addItem(refreshAI)

        let syncWidgets = NSMenuItem(title: "刷新桌面小组件", action: #selector(menuSyncWidgets), keyEquivalent: "")
        syncWidgets.target = self
        menu.addItem(syncWidgets)

        let widgetSettings = NSMenuItem(title: "桌面小组件指南与设置…", action: #selector(menuOpenWidgetSettings), keyEquivalent: "")
        widgetSettings.target = self
        menu.addItem(widgetSettings)

        let updateTitle = updateManager.availableRelease.map { "发现新版本 v\($0.version) · 前往升级…" } ?? "检查更新…"
        let checkUpdate = NSMenuItem(title: updateTitle, action: #selector(menuCheckUpdates), keyEquivalent: "")
        checkUpdate.target = self
        menu.addItem(checkUpdate)

        menu.addItem(.separator())

        let settingsItem = NSMenuItem(title: "设置…", action: #selector(menuOpenSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        let quitItem = NSMenuItem(title: "退出 NotchHub", action: #selector(menuQuit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        NSMenu.popUpContextMenu(menu, with: event, for: anchor)
    }

    @objc private func menuTogglePanel() { onTogglePanel?(primaryAnchorButton()) }
    @objc private func menuRefreshAI() { store.refreshAIUsageNow() }
    @objc private func menuSyncWidgets() { onSyncWidgets?() }
    @objc private func menuOpenWidgetSettings() { onOpenWidgetSettings?() }
    @objc private func menuCheckUpdates() {
        updateManager.checkForUpdatesNow(manual: true)
        onOpenUpdateSettings?()
    }
    @objc private func menuOpenSettings() { onOpenSettings?() }
    @objc private func menuQuit() { NSApp.terminate(nil) }
}
