import Foundation
import SystemKit
import AIUsageKit

// MARK: - 菜单栏 Token、实例配置与全局设置

public enum MetricToken: String, Codable, CaseIterable, Sendable, Identifiable {
    // 系统指标
    case cpuUsage, cpuTemp
    case gpuUsage, gpuTemp
    case memUsage, memUsed, memFree
    case diskUsage, diskRead, diskWrite
    case netDown, netUp
    case batteryPercent, batteryPower, systemPower

    // AI 用量指标（E0）
    case claude5h, claudeWeek, claudeReset
    case codex5h, codexWeek, codexReset
    case antigravity5h, antigravityWeek, antigravityReset
    case aiTodayTokens, aiTodayCost

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .cpuUsage: "{CPU 占用}"
        case .cpuTemp: "{CPU 温度}"
        case .gpuUsage: "{GPU 占用}"
        case .gpuTemp: "{GPU 温度}"
        case .memUsage: "{内存占用}"
        case .memUsed: "{已用内存}"
        case .memFree: "{可用内存}"
        case .diskUsage: "{硬盘占用}"
        case .diskRead: "{磁盘读取}"
        case .diskWrite: "{磁盘写入}"
        case .netDown: "{下载}"
        case .netUp: "{上传}"
        case .batteryPercent: "{电池电量}"
        case .batteryPower: "{电池功耗}"
        case .systemPower: "{系统功耗}"
        case .claude5h: "{Claude 5h}"
        case .claudeWeek: "{Claude 周}"
        case .claudeReset: "{Claude 重置}"
        case .codex5h: "{Codex 5h}"
        case .codexWeek: "{Codex 周}"
        case .codexReset: "{Codex 重置}"
        case .antigravity5h: "{AGY 5h}"
        case .antigravityWeek: "{AGY 周}"
        case .antigravityReset: "{AGY 重置}"
        case .aiTodayTokens: "{今日 tokens}"
        case .aiTodayCost: "{今日费用}"
        }
    }

    public var isAI: Bool {
        switch self {
        case .claude5h, .claudeWeek, .claudeReset,
             .codex5h, .codexWeek, .codexReset,
             .antigravity5h, .antigravityWeek, .antigravityReset,
             .aiTodayTokens, .aiTodayCost:
            return true
        default:
            return false
        }
    }
}

public struct MenuBarElement: Codable, Equatable, Sendable, Identifiable {
    public enum Kind: Codable, Equatable, Sendable {
        case token(MetricToken)
        case symbol(String)
        case text(String)
    }

    public var id: UUID
    public var kind: Kind

    public init(id: UUID = UUID(), kind: Kind) {
        self.id = id
        self.kind = kind
    }

    public static func token(_ t: MetricToken) -> MenuBarElement { MenuBarElement(kind: .token(t)) }
    public static func symbol(_ s: String) -> MenuBarElement { MenuBarElement(kind: .symbol(s)) }
    public static func text(_ s: String) -> MenuBarElement { MenuBarElement(kind: .text(s)) }

    public var displayTag: String {
        switch kind {
        case .token(let t): t.title
        case .symbol(let s): "[\(s)]"
        case .text(let s): s
        }
    }
}

public struct MenuBarInstance: Codable, Equatable, Sendable, Identifiable {
    public enum Layout: String, Codable, CaseIterable, Sendable {
        case single
        case double
        case topLarge
        case bottomLarge

        public var title: String {
            switch self {
            case .single: "单行"
            case .double: "双行"
            case .topLarge: "上大下小"
            case .bottomLarge: "上小下大"
            }
        }
    }

    public var id: UUID
    public var name: String
    public var enabled: Bool
    public var layout: Layout
    public var topRow: [MenuBarElement]
    public var bottomRow: [MenuBarElement]

    public init(
        id: UUID = UUID(),
        name: String,
        enabled: Bool = true,
        layout: Layout = .double,
        topRow: [MenuBarElement],
        bottomRow: [MenuBarElement] = []
    ) {
        self.id = id
        self.name = name
        self.enabled = enabled
        self.layout = layout
        self.topRow = topRow
        self.bottomRow = bottomRow
    }

    public static func presets() -> [MenuBarInstance] {
        [
            MenuBarInstance(
                name: "网络",
                enabled: false,
                layout: .double,
                topRow: [.symbol("arrow.up"), .token(.netUp)],
                bottomRow: [.symbol("arrow.down"), .token(.netDown)]
            ),
            MenuBarInstance(
                name: "AI 额度",
                enabled: true,
                layout: .double,
                topRow: [.text("C"), .token(.claude5h), .text("·"), .token(.claudeReset)],
                bottomRow: [.text("X"), .token(.codex5h), .text("·周"), .token(.codexWeek)]
            ),
            MenuBarInstance(
                name: "CPU 占用+温度",
                enabled: false,
                layout: .topLarge,
                topRow: [.text("CPU")],
                bottomRow: [.token(.cpuUsage), .token(.cpuTemp)]
            ),
            MenuBarInstance(
                name: "GPU 占用+温度",
                enabled: false,
                layout: .topLarge,
                topRow: [.text("GPU")],
                bottomRow: [.token(.gpuUsage), .token(.gpuTemp)]
            ),
            MenuBarInstance(
                name: "内存",
                enabled: false,
                layout: .bottomLarge,
                topRow: [.text("RAM")],
                bottomRow: [.token(.memUsage)]
            ),
            MenuBarInstance(
                name: "功耗",
                enabled: false,
                layout: .bottomLarge,
                topRow: [.text("Power")],
                bottomRow: [.token(.systemPower)]
            ),
        ]
    }
}

public struct BatteryColors: Codable, Equatable, Sendable {
    public var dischargingHex: String = "#111111"
    public var chargingHex: String = "#28CD41"
    public var pluggedNotChargingHex: String = "#34C759"
    public var lowPowerHex: String = "#FFCC00"
    public var highPowerHex: String = "#007AFF"
    public var criticalHex: String = "#FF3B30"

    public init() {}

    public func hex(for state: BatterySnapshot.State) -> String {
        switch state {
        case .discharging: dischargingHex
        case .charging: chargingHex
        case .pluggedNotCharging: pluggedNotChargingHex
        case .lowPower: lowPowerHex
        case .highPower: highPowerHex
        case .critical: criticalHex
        }
    }

    public mutating func setHex(_ hex: String, for state: BatterySnapshot.State) {
        switch state {
        case .discharging: dischargingHex = hex
        case .charging: chargingHex = hex
        case .pluggedNotCharging: pluggedNotChargingHex = hex
        case .lowPower: lowPowerHex = hex
        case .highPower: highPowerHex = hex
        case .critical: criticalHex = hex
        }
    }
}

public struct AlertThresholds: Codable, Equatable, Sendable {
    public var enabled: Bool = true
    public var cpuTempMax: Double = 90
    public var memoryPressureAlert: Bool = true
    public var diskFreeMinGB: Double = 20
    public var bluetoothLowBattery: Int = 15
    public var aiQuotaWarnPercent: Double = 80
    public var aiQuotaCriticalPercent: Double = 95
    public var aiQuotaResetNotify: Bool = true

    public init() {}
}

public enum PanelSectionID: String, Codable, CaseIterable, Sendable, Identifiable {
    case gauges, aiUsage, battery, quickActions, network, bluetooth, audio
    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .gauges: "系统仪表盘"
        case .aiUsage: "AI 额度与用量"
        case .battery: "电池状态"
        case .quickActions: "快捷操作"
        case .network: "网络与 VPN"
        case .bluetooth: "蓝牙外设"
        case .audio: "音频与麦克风"
        }
    }
}

public enum MenuBarStyle: String, Codable, CaseIterable, Sendable, Identifiable {
    case compact
    case capsule
    case dualRing

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .capsule: "现代胶囊"
        case .dualRing: "电量 + AI 双环"
        case .compact: "经典紧凑"
        }
    }

    public var subtitle: String {
        switch self {
        case .capsule: "圆角胶囊整合电量条、连接/常亮态与 AI 指示点"
        case .dualRing: "外环系统电量 + 内环最高活跃 AI 5h 额度"
        case .compact: "顶部圆弧电量、中心信号与底部音量条"
        }
    }
}

public enum AccentTheme: String, Codable, CaseIterable, Sendable, Identifiable {
    case indigo
    case amber
    case emerald
    case cyan
    case system

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .indigo: "Linear 暮蓝"
        case .amber: "香槟暖金"
        case .emerald: "鼠尾草绿"
        case .cyan: "北欧冰蓝"
        case .system: "极简石墨"
        }
    }

    public var hex: String? {
        switch self {
        case .indigo: "#818CF8"
        case .amber: "#E5B567"
        case .emerald: "#34D399"
        case .cyan: "#88C0D0"
        case .system: "#D4D8E1"
        }
    }
}

public struct AppConfig: Codable, Equatable, Sendable {
    // 图标与菜单栏
    public var showTrioIcon: Bool = true
    public var menuBarStyle: MenuBarStyle = .compact
    public var accentTheme: AccentTheme = .indigo
    public var trioShowPercent: Bool = true
    public var trioRingWidth: Double = 2.4
    public var instances: [MenuBarInstance] = MenuBarInstance.presets()

    // 电池颜色
    public var batteryColors: BatteryColors = BatteryColors()

    // 快捷操作与合盖不睡
    public var quickActionsEnabled: Bool = true
    public var quickActionsPerRow: Int = 4
    public var quickActions: [QuickActionID] = [
        .keepDisplayAwake, .lidNoSleep, .lowPowerMode, .highPowerMode,
        .darkMode, .nightShift, .lockScreen, .screenSaver,
    ]
    public var lidNoSleepAllowOnBattery: Bool = true
    public var lidNoSleepTurnOffDisplay: Bool = true

    // 监控采样
    public var sampleIntervalIdle: TimeInterval = 2.0
    public var sampleIntervalActive: TimeInterval = 1.0

    // AI 用量（E0）
    public var aiClaudeEnabled: Bool = true
    public var aiCodexEnabled: Bool = true
    public var aiAntigravityEnabled: Bool = true
    public var aiClaudePlan: ClaudePlan = .max5x
    public var aiClaudeCustom5hLimit: Int = 35_000_000
    public var aiClaudeUseOfficialOAuth: Bool = false
    public var aiAntigravityPlan: AntigravityPlan = .pro
    public var aiAntigravityCustom5hLimit: Int = 20_000_000
    public var aiRefreshInterval: TimeInterval = 30.0

    // 状态面板显示顺序与隐藏
    public var hiddenSections: Set<PanelSectionID> = []
    public var sectionOrder: [PanelSectionID] = PanelSectionID.allCases

    // 扩展：告警、刘海感知、热键、启动
    public var alerts: AlertThresholds = AlertThresholds()
    public var notchGuardEnabled: Bool = true
    public var globalHotKeyEnabled: Bool = true
    public var launchAtLogin: Bool = false

    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let def = AppConfig()
        showTrioIcon = try c.decodeIfPresent(Bool.self, forKey: .showTrioIcon) ?? def.showTrioIcon
        menuBarStyle = try c.decodeIfPresent(MenuBarStyle.self, forKey: .menuBarStyle) ?? def.menuBarStyle
        accentTheme = try c.decodeIfPresent(AccentTheme.self, forKey: .accentTheme) ?? def.accentTheme
        trioShowPercent = try c.decodeIfPresent(Bool.self, forKey: .trioShowPercent) ?? def.trioShowPercent
        trioRingWidth = try c.decodeIfPresent(Double.self, forKey: .trioRingWidth) ?? def.trioRingWidth
        instances = try c.decodeIfPresent([MenuBarInstance].self, forKey: .instances) ?? def.instances
        batteryColors = try c.decodeIfPresent(BatteryColors.self, forKey: .batteryColors) ?? def.batteryColors
        quickActionsEnabled = try c.decodeIfPresent(Bool.self, forKey: .quickActionsEnabled) ?? def.quickActionsEnabled
        quickActionsPerRow = try c.decodeIfPresent(Int.self, forKey: .quickActionsPerRow) ?? def.quickActionsPerRow
        quickActions = try c.decodeIfPresent([QuickActionID].self, forKey: .quickActions) ?? def.quickActions
        lidNoSleepAllowOnBattery = try c.decodeIfPresent(Bool.self, forKey: .lidNoSleepAllowOnBattery) ?? def.lidNoSleepAllowOnBattery
        lidNoSleepTurnOffDisplay = try c.decodeIfPresent(Bool.self, forKey: .lidNoSleepTurnOffDisplay) ?? def.lidNoSleepTurnOffDisplay
        sampleIntervalIdle = try c.decodeIfPresent(TimeInterval.self, forKey: .sampleIntervalIdle) ?? def.sampleIntervalIdle
        sampleIntervalActive = try c.decodeIfPresent(TimeInterval.self, forKey: .sampleIntervalActive) ?? def.sampleIntervalActive
        aiClaudeEnabled = try c.decodeIfPresent(Bool.self, forKey: .aiClaudeEnabled) ?? def.aiClaudeEnabled
        aiCodexEnabled = try c.decodeIfPresent(Bool.self, forKey: .aiCodexEnabled) ?? def.aiCodexEnabled
        aiAntigravityEnabled = try c.decodeIfPresent(Bool.self, forKey: .aiAntigravityEnabled) ?? def.aiAntigravityEnabled
        aiClaudePlan = try c.decodeIfPresent(ClaudePlan.self, forKey: .aiClaudePlan) ?? def.aiClaudePlan
        aiClaudeCustom5hLimit = try c.decodeIfPresent(Int.self, forKey: .aiClaudeCustom5hLimit) ?? def.aiClaudeCustom5hLimit
        aiClaudeUseOfficialOAuth = try c.decodeIfPresent(Bool.self, forKey: .aiClaudeUseOfficialOAuth) ?? def.aiClaudeUseOfficialOAuth
        aiAntigravityPlan = try c.decodeIfPresent(AntigravityPlan.self, forKey: .aiAntigravityPlan) ?? def.aiAntigravityPlan
        aiAntigravityCustom5hLimit = try c.decodeIfPresent(Int.self, forKey: .aiAntigravityCustom5hLimit) ?? def.aiAntigravityCustom5hLimit
        aiRefreshInterval = try c.decodeIfPresent(TimeInterval.self, forKey: .aiRefreshInterval) ?? def.aiRefreshInterval
        hiddenSections = try c.decodeIfPresent(Set<PanelSectionID>.self, forKey: .hiddenSections) ?? def.hiddenSections
        sectionOrder = try c.decodeIfPresent([PanelSectionID].self, forKey: .sectionOrder) ?? def.sectionOrder
        alerts = try c.decodeIfPresent(AlertThresholds.self, forKey: .alerts) ?? def.alerts
        notchGuardEnabled = try c.decodeIfPresent(Bool.self, forKey: .notchGuardEnabled) ?? def.notchGuardEnabled
        globalHotKeyEnabled = try c.decodeIfPresent(Bool.self, forKey: .globalHotKeyEnabled) ?? def.globalHotKeyEnabled
        launchAtLogin = try c.decodeIfPresent(Bool.self, forKey: .launchAtLogin) ?? def.launchAtLogin
    }

    public var aiConfig: AIUsageConfig {
        AIUsageConfig(
            claudeEnabled: aiClaudeEnabled,
            codexEnabled: aiCodexEnabled,
            antigravityEnabled: aiAntigravityEnabled,
            claudePlan: aiClaudePlan,
            claudeCustom5hLimit: aiClaudeCustom5hLimit,
            claudeUseOfficialOAuth: aiClaudeUseOfficialOAuth,
            antigravityPlan: aiAntigravityPlan,
            antigravityCustom5hLimit: aiAntigravityCustom5hLimit
        )
    }
}

// MARK: - JSON 持久化与导入导出

public enum ConfigStore {
    public static var configURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return base.appendingPathComponent("NotchHub/config.json")
    }

    public static func load(from url: URL = configURL) -> AppConfig {
        guard let data = try? Data(contentsOf: url),
              let cfg = try? JSONDecoder().decode(AppConfig.self, from: data) else {
            return AppConfig()
        }
        return cfg
    }

    public static func save(_ config: AppConfig, to url: URL = configURL) {
        let dir = url.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? enc.encode(config) else { return }
        try? data.write(to: url, options: .atomic)
    }

    public static func exportInstances(_ instances: [MenuBarInstance]) throws -> Data {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try enc.encode(instances)
    }

    public static func importInstances(from data: Data) throws -> [MenuBarInstance] {
        try JSONDecoder().decode([MenuBarInstance].self, from: data)
    }
}
