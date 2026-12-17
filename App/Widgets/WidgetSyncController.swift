import CoreModel
import Foundation
import Observation
import WidgetKit
import WidgetShared

// MARK: - 主应用与官方 WidgetKit 扩展的数据同步与 Timeline 刷新协调器

@MainActor
@Observable
final class WidgetSyncController {
    private let store: MetricsStore
    private(set) var lastSyncedAt: Date?
    private var lastSnapshot: WidgetSnapshot?
    private var lastReloadTime: Date = .distantPast

    init(store: MetricsStore) {
        self.store = store
        syncNow(forceReload: true)
        observeStore()
    }

    private func observeStore() {
        withObservationTracking {
            _ = store.battery
            _ = store.bluetooth
            _ = store.cpu
            _ = store.gpu
            _ = store.memory
            _ = store.disk
            _ = store.network
            _ = store.sensors
            _ = store.aiUsage
            _ = store.displayAwake
            _ = store.connectivity
            _ = store.config.accentTheme
            _ = store.config.desktopWidgets.showRingLabels
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                self?.syncIfNeeded()
                self?.observeStore()
            }
        }
    }

    func syncNow(forceReload: Bool) {
        let snap = store.makeWidgetSnapshot()
        WidgetSnapshotStore.writeFromHost(snap)
        lastSnapshot = snap
        lastSyncedAt = Date()

        let now = Date()
        if forceReload || now.timeIntervalSince(lastReloadTime) >= 15 {
            lastReloadTime = now
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    private func syncIfNeeded() {
        let snap = store.makeWidgetSnapshot()
        // 仅当展示内容发生变化时落盘（忽略 updatedAt 时间戳差异）
        let configChanged = lastSnapshot?.showRingLabels != snap.showRingLabels
            || lastSnapshot?.accentHex != snap.accentHex
            || lastSnapshot?.hasBattery != snap.hasBattery
            || lastSnapshot?.batteryPercent != snap.batteryPercent
            || lastSnapshot?.isCharging != snap.isCharging
            || lastSnapshot?.bluetoothDevices != snap.bluetoothDevices
            || lastSnapshot?.displayAwake != snap.displayAwake
            || lastSnapshot?.antigravity != snap.antigravity
            || lastSnapshot?.codex != snap.codex
            || lastSnapshot?.claude != snap.claude
            || lastSnapshot?.providers != snap.providers

        if lastSnapshot == nil || configChanged || Date().timeIntervalSince(lastReloadTime) >= 15 {
            syncNow(forceReload: configChanged)
        } else {
            WidgetSnapshotStore.writeFromHost(snap)
            lastSnapshot = snap
            lastSyncedAt = Date()
        }
    }
}
