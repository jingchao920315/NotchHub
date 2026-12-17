import Testing
import Foundation
@testable import CoreModel
@testable import SystemKit
@testable import AIUsageKit
@testable import WidgetShared

@Suite struct CoreModelTests {
    @Test func configCodableRoundTrip() throws {
        var cfg = AppConfig()
        #expect(cfg.instances.isEmpty)
        #expect(MenuBarInstance.presets().count >= 6)
        #expect(cfg.aiAntigravityEnabled == true)
        #expect(cfg.aiClaudeEnabled == true)
        #expect(cfg.aiCodexEnabled == true)
        #expect(cfg.aiOpenClawEnabled == false)
        #expect(cfg.aiQwenCodeEnabled == false)
        #expect(cfg.aiKimiCodeEnabled == false)
        #expect(cfg.aiTraeEnabled == false)
        #expect(cfg.aiCodeBuddyEnabled == false)
        #expect(cfg.aiQoderEnabled == false)
        #expect(cfg.aiOpenCodeEnabled == false)
        cfg.aiClaudePlan = .pro
        cfg.aiDomesticPlan = .max
        cfg.quickActionsPerRow = 5
        cfg.batteryColors.chargingHex = "#00FF00"
        cfg.menuBarStyle = .dualRing
        cfg.accentTheme = .cyan

        let data = try JSONEncoder().encode(cfg)
        let decoded = try JSONDecoder().decode(AppConfig.self, from: data)
        #expect(decoded == cfg)

        let presets = MenuBarInstance.presets()
        let instData = try ConfigStore.exportInstances(presets)
        let instDecoded = try ConfigStore.importInstances(from: instData)
        #expect(instDecoded == presets)
    }

    @Test func legacyConfigBackwardCompatibilityAndPlacementMatrix() throws {
        // 模拟旧版 config.json（不含 iconPlacement、dockAppearance、desktopWidgets）
        let legacyJSON = """
        {
          "showTrioIcon": true,
          "menuBarStyle": "compact",
          "accentTheme": "indigo"
        }
        """.data(using: .utf8)!

        let decoded = try JSONDecoder().decode(AppConfig.self, from: legacyJSON)
        #expect(decoded.aiAntigravityEnabled == true)
        #expect(decoded.aiClaudeEnabled == true)
        #expect(decoded.aiCodexEnabled == true)
        #expect(decoded.aiOpenClawEnabled == false)
        #expect(decoded.aiQwenCodeEnabled == false)
        #expect(decoded.aiKimiCodeEnabled == false)
        #expect(decoded.aiTraeEnabled == false)
        #expect(decoded.aiCodeBuddyEnabled == false)
        #expect(decoded.aiQoderEnabled == false)
        #expect(decoded.aiOpenCodeEnabled == false)
        #expect(decoded.iconPlacement == .menuBarOnly)
        #expect(decoded.dockAppearance == .system)
        #expect(decoded.dockShowBadge == false)
        #expect(decoded.desktopWidgets.enabled == false)
        #expect(decoded.desktopWidgets.items.count == 4)

        // 验证显示位置矩阵
        #expect(DisplayPlacement.menuBarOnly.showsInMenuBar == true)
        #expect(DisplayPlacement.menuBarOnly.showsInDock == false)
        #expect(DisplayPlacement.dockOnly.showsInMenuBar == false)
        #expect(DisplayPlacement.dockOnly.showsInDock == true)
        #expect(DisplayPlacement.both.showsInMenuBar == true)
        #expect(DisplayPlacement.both.showsInDock == true)

        // 验证自定义坐标与小组件配置序列化往返
        var custom = AppConfig()
        custom.iconPlacement = .both
        custom.dockAppearance = .dark
        custom.dockShowBadge = true
        custom.desktopWidgets.enabled = true
        custom.desktopWidgets.style = .oledDark
        custom.desktopWidgets.floatAboveWindows = true
        custom.desktopWidgets.lockPositions = true
        custom.desktopWidgets.showRingLabels = false
        custom.desktopWidgets.items[0].originX = 120
        custom.desktopWidgets.items[0].originY = 480

        let data = try JSONEncoder().encode(custom)
        let roundTrip = try JSONDecoder().decode(AppConfig.self, from: data)
        #expect(roundTrip == custom)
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
        #expect(store.formatToken(.openClaw5h) == "—")
        #expect(store.formatToken(.qwen5h) == "—")
        #expect(store.formatToken(.kimi5h) == "—")
        #expect(store.formatToken(.aiTodayTokens) == "0")
        #expect(store.formatToken(.aiTodayCost) == "$0.00")
        #expect(MetricToken.openClaw5h.cleanTitle == "OpenClaw 5h")
    }

    @Test @MainActor func widgetSnapshotCreationAndRoundTrip() throws {
        let store = MetricsStore(config: AppConfig())
        store.loadDemoData()
        let snap = store.makeWidgetSnapshot()
        #expect(snap.batteryPercent == 84)
        #expect(snap.bluetoothDevices.count == 3)
        #expect(snap.bluetoothDevices.contains { $0.name.contains("充电盒") })
        #expect(snap.antigravity.installed == true)

        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        let data = try enc.encode(snap)

        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        let decoded = try dec.decode(WidgetSnapshot.self, from: data)
        #expect(decoded.batteryPercent == snap.batteryPercent)
        #expect(decoded.bluetoothDevices == snap.bluetoothDevices)
        #expect(decoded.todayCostText == snap.todayCostText)
        #expect(decoded.displayProviders.count == 3)
        #expect(decoded.displayProviders == snap.displayProviders)
    }

    @Test func samplingProfilePresetsAndFoolproofNormalization() {
        var cfg = AppConfig()
        #expect(cfg.samplingProfile == .balanced)
        #expect(cfg.autoPowerSaveOnBattery == true)

        cfg.applySamplingProfile(.accurate)
        #expect(cfg.sampleIntervalActive == 0.5)
        #expect(cfg.sampleIntervalIdle == 1.0)
        #expect(cfg.aiRefreshInterval == 20.0)

        cfg.applySamplingProfile(.performance)
        #expect(cfg.sampleIntervalActive == 1.5)
        #expect(cfg.sampleIntervalIdle == 4.0)
        #expect(cfg.aiRefreshInterval == 60.0)

        cfg.applySamplingProfile(.powerSaver)
        #expect(cfg.sampleIntervalActive == 2.0)
        #expect(cfg.sampleIntervalIdle == 6.0)
        #expect(cfg.aiRefreshInterval == 120.0)

        // 防呆约束：后台间隔绝不快于前台，且数值会被安全钳制
        cfg.samplingProfile = .custom
        cfg.sampleIntervalActive = 2.5
        cfg.sampleIntervalIdle = 0.5
        cfg.aiRefreshInterval = 5.0
        cfg.normalizeSamplingIntervals()
        #expect(cfg.sampleIntervalActive == 2.5)
        #expect(cfg.sampleIntervalIdle == 2.5)
        #expect(cfg.aiRefreshInterval == 15.0)
    }

    @Test func samplingAutoPowerSaveAndLegacyMigration() throws {
        // 旧版 JSON（缺少 samplingProfile 和 autoPowerSaveOnBattery）向后兼容
        let balancedJSON = """
        {
          "sampleIntervalActive": 1.0,
          "sampleIntervalIdle": 2.0
        }
        """.data(using: .utf8)!
        let balanced = try JSONDecoder().decode(AppConfig.self, from: balancedJSON)
        #expect(balanced.samplingProfile == .balanced)
        #expect(balanced.autoPowerSaveOnBattery == true)

        let accurateJSON = """
        {
          "sampleIntervalActive": 0.5,
          "sampleIntervalIdle": 1.0
        }
        """.data(using: .utf8)!
        let accurate = try JSONDecoder().decode(AppConfig.self, from: accurateJSON)
        #expect(accurate.samplingProfile == .accurate)

        let customJSON = """
        {
          "sampleIntervalActive": 0.5,
          "sampleIntervalIdle": 5.0
        }
        """.data(using: .utf8)!
        let custom = try JSONDecoder().decode(AppConfig.self, from: customJSON)
        #expect(custom.samplingProfile == .custom)

        // 插电不降频
        var cfg = AppConfig()
        cfg.applySamplingProfile(.balanced)
        let acPolicy = cfg.effectiveSamplingPolicy(onBattery: false, lowPowerMode: false)
        #expect(acPolicy.effectiveProfile == .balanced)
        #expect(acPolicy.isAutoThrottled == false)
        #expect(acPolicy.idleInterval == 2.0)

        // 拔电降档：准确 -> 均衡，均衡 -> 性能优先，并跳过后台进程扫描
        var accCfg = AppConfig()
        accCfg.applySamplingProfile(.accurate)
        let accBattery = accCfg.effectiveSamplingPolicy(onBattery: true, lowPowerMode: false)
        #expect(accBattery.effectiveProfile == .balanced)
        #expect(accBattery.isAutoThrottled == true)
        #expect(accBattery.skipProcessScanWhenIdle == true)

        let balBattery = cfg.effectiveSamplingPolicy(onBattery: true, lowPowerMode: false)
        #expect(balBattery.effectiveProfile == .performance)
        #expect(balBattery.isAutoThrottled == true)
        #expect(balBattery.skipProcessScanWhenIdle == true)
        #expect(balBattery.idleInterval == 4.0)

        // 开启系统低电量模式时强制不低于省电优先
        let lowPower = cfg.effectiveSamplingPolicy(onBattery: false, lowPowerMode: true)
        #expect(lowPower.effectiveProfile == .powerSaver)
        #expect(lowPower.isAutoThrottled == true)
        #expect(lowPower.idleInterval >= 6.0)
        #expect(lowPower.activeInterval >= 2.0)

        // 关闭自动节能保护后不再降频
        cfg.autoPowerSaveOnBattery = false
        let disabledPolicy = cfg.effectiveSamplingPolicy(onBattery: true, lowPowerMode: true)
        #expect(disabledPolicy.effectiveProfile == .balanced)
        #expect(disabledPolicy.isAutoThrottled == false)
        #expect(disabledPolicy.idleInterval == 2.0)
    }

    @Test func telemetryConsentMigrationAndRateLimiting() throws {
        // 旧版 JSON（无 telemetryConsent）升级时默认开启（.enabled），且自动生成 install_id
        let legacyData = """
        {
          "showTrioIcon": true
        }
        """.data(using: .utf8)!
        let upgraded = try JSONDecoder().decode(AppConfig.self, from: legacyData)
        #expect(upgraded.telemetryConsent == .enabled)
        #expect(!upgraded.telemetryInstallID.isEmpty)
        #expect(upgraded.autoCheckUpdates == true)
        #expect(upgraded.serviceBaseURL == "https://notchhub.jclab.asia")

        // 全新配置默认未决定（首次引导默认打开开关）；未确认前绝不发送；显式关闭后保持关闭
        let fresh = AppConfig()
        #expect(fresh.telemetryConsent == .undecided)
        #expect(fresh.telemetryConsent != .disabled)
        #expect(TelemetryService.shouldSend(consent: .undecided, isEligible: true, lastSentAt: nil, lastFailedAt: nil, now: Date()) == false)
        var explicitlyDisabled = fresh
        explicitlyDisabled.telemetryConsent = .disabled
        #expect((explicitlyDisabled.telemetryConsent != .disabled) == false)

        // 20h 成功间隔与 6h 失败冷却 + 非生产构建拦截
        let now = Date()
        #expect(TelemetryService.shouldSend(consent: .disabled, isEligible: true, lastSentAt: nil, lastFailedAt: nil, now: now) == false)
        #expect(TelemetryService.shouldSend(consent: .enabled, isEligible: false, lastSentAt: nil, lastFailedAt: nil, now: now) == false)
        #expect(TelemetryService.shouldSend(consent: .enabled, isEligible: true, lastSentAt: nil, lastFailedAt: nil, now: now) == true)
        #expect(TelemetryService.shouldSend(consent: .enabled, isEligible: true, lastSentAt: now.addingTimeInterval(-19 * 3600), lastFailedAt: nil, now: now) == false)
        #expect(TelemetryService.shouldSend(consent: .enabled, isEligible: true, lastSentAt: now.addingTimeInterval(-21 * 3600), lastFailedAt: nil, now: now) == true)
        #expect(TelemetryService.shouldSend(consent: .enabled, isEligible: true, lastSentAt: nil, lastFailedAt: now.addingTimeInterval(-5 * 3600), now: now) == false)
        #expect(TelemetryService.shouldSend(consent: .enabled, isEligible: true, lastSentAt: nil, lastFailedAt: now.addingTimeInterval(-7 * 3600), now: now) == true)

        // 语言标准化与图标位置映射
        #expect(TelemetryService.normalizeLanguageTag("zh-Hans-CN") == "zh-Hans")
        #expect(TelemetryService.normalizeLanguageTag("zh-Hant-TW") == "zh-Hant")
        #expect(TelemetryService.normalizeLanguageTag("pt-BR") == "pt-BR")
        #expect(TelemetryService.normalizeLanguageTag("en-US") == "en")
        #expect(TelemetryService.iconLocationValue(for: .menuBarOnly) == "menuBar")
        #expect(TelemetryService.iconLocationValue(for: .dockOnly) == "dock")
        #expect(TelemetryService.iconLocationValue(for: .both) == "both")
    }

    @Test func semanticVersionAndUpdateComparison() throws {
        #expect(SemanticVersion("0.10.0")! > SemanticVersion("0.2.0")!)
        #expect(SemanticVersion("v1.0.0-beta") == SemanticVersion("1.0.0"))
        #expect(SemanticVersion.isNewer(remoteVersion: "0.2.0", remoteBuild: "1", currentVersion: "0.1.0", currentBuild: "1") == true)
        #expect(SemanticVersion.isNewer(remoteVersion: "0.1.0", remoteBuild: "2", currentVersion: "0.1.0", currentBuild: "1") == true)
        #expect(SemanticVersion.isNewer(remoteVersion: "0.1.0", remoteBuild: "1", currentVersion: "0.1.0", currentBuild: "1") == false)
        #expect(SemanticVersion.isNewer(remoteVersion: "0.0.9", remoteBuild: "9", currentVersion: "0.1.0", currentBuild: "1") == false)

        let manifestJSON = """
        {
          "app_id": "notchhub",
          "version": "0.2.0",
          "build": "2",
          "release_notes": "新版支持应用内升级",
          "published_at": "2026-12-15T08:00:00Z",
          "min_macos_version": "14.0",
          "filename": "NotchHub-0.2.0-arm64.zip",
          "size_bytes": 3145728,
          "sha256": "deadbeef"
        """ + ",\"download_url\": \"https://notchhub.jclab.asia/v1/update/download/latest\"}"
        let manifest = try JSONDecoder().decode(ReleaseManifest.self, from: manifestJSON.data(using: .utf8)!)
        #expect(manifest.version == "0.2.0")
        #expect(manifest.filename == "NotchHub-0.2.0-arm64.zip")
    }

    @Test @MainActor func audioListenerBackgroundCallbackDoesNotTrap() async {
        // 在 @MainActor 上下文中注册 @Sendable 音频监听并执行快照读取，确认不会触发 Swift 6 隔离断言崩溃
        let controller = AudioController()
        let box = SendableFlag()
        controller.startListening {
            box.mark()
            Task { @MainActor in
                _ = AudioController.shared.snapshot()
            }
        }
        try? await Task.sleep(for: .milliseconds(100))
        let snap = controller.snapshot()
        #expect(snap.output.volume >= 0 && snap.output.volume <= 1)
    }
}

private final class SendableFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var triggered = false
    func mark() {
        lock.lock()
        triggered = true
        lock.unlock()
    }
}
