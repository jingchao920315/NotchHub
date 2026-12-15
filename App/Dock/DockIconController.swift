import AppKit
import CoreModel
import Observation

// MARK: - 程序坞实时图标与角标控制器

@MainActor
final class DockIconController {
    private let store: MetricsStore
    private var isActive = false
    private var lastState: DockRenderState?
    private var dockImageView: NSImageView?
    nonisolated(unsafe) private var themeObserver: NSObjectProtocol?

    init(store: MetricsStore) {
        self.store = store
        themeObserver = DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name("AppleInterfaceThemeChangedNotification"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.refresh(force: true)
            }
        }
        observeStore()
    }

    deinit {
        if let themeObserver {
            DistributedNotificationCenter.default().removeObserver(themeObserver)
        }
    }

    func setActive(_ active: Bool) {
        guard isActive != active else {
            if active { refresh(force: true) }
            return
        }
        isActive = active
        if active {
            refresh(force: true)
        } else {
            clear()
        }
    }

    func clear() {
        lastState = nil
        NSApp.dockTile.contentView = nil
        NSApp.dockTile.badgeLabel = nil
        NSApp.dockTile.display()
    }

    private func observeStore() {
        withObservationTracking {
            _ = store.config
            _ = store.battery
            _ = store.connectivity
            _ = store.audio
            _ = store.aiUsage
            _ = store.displayAwake
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                self?.refresh(force: false)
                self?.observeStore()
            }
        }
    }

    func refresh(force: Bool) {
        guard isActive else { return }

        let systemDark = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let state = DockIconRenderer.state(from: store, systemIsDark: systemDark)

        if !force, state == lastState {
            return
        }
        lastState = state

        let image = DockIconRenderer.render(state: state)
        if dockImageView == nil {
            let iv = NSImageView(frame: NSRect(origin: .zero, size: DockIconRenderer.canvasSize))
            iv.imageScaling = .scaleProportionallyUpOrDown
            dockImageView = iv
        }
        dockImageView?.image = image
        NSApp.dockTile.contentView = dockImageView
        NSApp.dockTile.badgeLabel = resolvedBadgeLabel(for: state)
        NSApp.dockTile.display()
    }

    private func resolvedBadgeLabel(for state: DockRenderState) -> String? {
        guard state.showBadge else { return nil }
        if state.hasBattery && state.batteryState == .critical {
            return "!"
        }
        if state.highestAI5hPercent >= 80 {
            return "\(Int(state.highestAI5hPercent.rounded()))%"
        }
        return nil
    }
}
