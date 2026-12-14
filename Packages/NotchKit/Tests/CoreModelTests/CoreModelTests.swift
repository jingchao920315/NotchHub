import Testing
import Foundation
@testable import CoreModel
@testable import SystemKit
@testable import AIUsageKit

@Suite struct CoreModelTests {
    @Test func configCodableRoundTrip() throws {
        var cfg = AppConfig()
        cfg.aiClaudePlan = .pro
        cfg.quickActionsPerRow = 5
        cfg.batteryColors.chargingHex = "#00FF00"
        cfg.menuBarStyle = .dualRing
        cfg.accentTheme = .cyan

        let data = try JSONEncoder().encode(cfg)
        let decoded = try JSONDecoder().decode(AppConfig.self, from: data)
        #expect(decoded == cfg)

        let instData = try ConfigStore.exportInstances(cfg.instances)
        let instDecoded = try ConfigStore.importInstances(from: instData)
        #expect(instDecoded == cfg.instances)
    }

    @Test func alertEngineTriggersAndCooldown() {
        let engine = AlertEngine(cooldown: 600)
        let t = AlertThresholds()
        var sensors = SensorSnapshot()
        sensors.cpuTemp = 95

        var mem = MemorySnapshot()
        mem.total = 16_000_000_000
        mem.used = 15_000_000_000
        mem.pressure = .critical

        var disk = DiskSnapshot()
        disk.total = 500_000_000_000
        disk.available = 10_000_000_000   // 约 9.3 GB < 20 GB

        let ai = AIUsageSnapshot(providers: [
            .codex: ProviderUsageSummary(
                provider: .codex,
                installed: true,
                fiveHour: QuotaWindow(kind: .fiveHour, usedPercent: 85, resetsAt: nil, source: .official),
                weekly: nil
            ),
        ])

        let now = Date()
        let first = engine.evaluate(
            thresholds: t, sensors: sensors, memory: mem, disk: disk,
            bluetooth: BluetoothSnapshot(), aiUsage: ai, now: now
        )
        #expect(first.count == 4) // 温度 + 内存 + 磁盘 + Codex 85%

        // 冷却期内同一告警不再重复触发
        let second = engine.evaluate(
            thresholds: t, sensors: sensors, memory: mem, disk: disk,
            bluetooth: BluetoothSnapshot(), aiUsage: ai, now: now.addingTimeInterval(60)
        )
        #expect(second.isEmpty)

        // 5h 额度从 85% 归零时触发重置提醒（不受冷却阻塞）
        let resetAI = AIUsageSnapshot(providers: [
            .codex: ProviderUsageSummary(
                provider: .codex,
                installed: true,
                fiveHour: QuotaWindow(kind: .fiveHour, usedPercent: 0, resetsAt: nil, source: .official),
                weekly: nil
            ),
        ])
        let third = engine.evaluate(
            thresholds: t, sensors: SensorSnapshot(), memory: MemorySnapshot(), disk: DiskSnapshot(),
            bluetooth: BluetoothSnapshot(), aiUsage: resetAI, now: now.addingTimeInterval(120)
        )
        #expect(third.contains { $0.id == "ai_reset_codex" })
    }

    @Test @MainActor func tokenFormatting() {
        let store = MetricsStore(config: AppConfig())
        #expect(store.formatToken(.claude5h) == "—")
        #expect(store.formatToken(.aiTodayTokens) == "0")
        #expect(store.formatToken(.aiTodayCost) == "$0.00")
    }
}
