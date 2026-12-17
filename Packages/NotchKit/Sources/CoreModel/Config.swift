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

    // AI 用量指标（E0 + 国内 Agent）
    case claude5h, claudeWeek, claudeReset
    case codex5h, codexWeek, codexReset
    case antigravity5h, antigravityWeek, antigravityReset
    case openClaw5h, qwen5h, kimi5h, trae5h, codeBuddy5h, qoder5h, openCode5h
    case aiTodayTokens, aiTodayCost

    public var id: String { rawValue }

    public var title: String {
        "{\(cleanTitle)}"
    }

    public var cleanTitle: String {
        switch self {
        case .cpuUsage: "CPU 占用"
        case .cpuTemp: "CPU 温度"
        case .gpuUsage: "GPU 占用"
        case .gpuTemp: "GPU 温度"
        case .memUsage: "内存占用"
        case .memUsed: "已用内存"
        case .memFree: "可用内存"
        case .diskUsage: "硬盘占用"
        case .diskRead: "磁盘读取"
        case .diskWrite: "磁盘写入"
        case .netDown: "下载"
        case .netUp: "上传"
        case .batteryPercent: "电池电量"
        case .batteryPower: "电池功耗"
        case .systemPower: "系统功耗"
        case .claude5h: "Claude 5h"
        case .claudeWeek: "Claude 周"
        case .claudeReset: "Claude 重置"
        case .codex5h: "Codex 5h"
        case .codexWeek: "Codex 周"
        case .codexReset: "Codex 重置"
        case .antigravity5h: "AGY 5h"
        case .antigravityWeek: "AGY 周"
        case .antigravityReset: "AGY 重置"
        case .openClaw5h: "OpenClaw 5h"
        case .qwen5h: "Qwen 5h"
        case .kimi5h: "Kimi 5h"
        case .trae5h: "Trae 5h"
        case .codeBuddy5h: "CodeBuddy 5h"
        case .qoder5h: "Qoder 5h"
        case .openCode5h: "OpenCode 5h"
        case .aiTodayTokens: "今日 tokens"
        case .aiTodayCost: "今日费用"
        }
    }

    public var symbol: String {
        switch self {
        case .cpuUsage: "cpu"
        case .cpuTemp: "thermometer.medium"
        case .gpuUsage, .gpuTemp: "square.stack.3d.up"
        case .memUsage, .memUsed, .memFree: "memorychip"
        case .diskUsage, .diskRead, .diskWrite: "internaldrive"
        case .netDown: "arrow.down"
        case .netUp: "arrow.up"
        case .batteryPercent, .batteryPower: "battery.75percent"
        case .systemPower: "bolt.fill"
        case .claude5h, .claudeWeek, .claudeReset: "sparkles"
        case .codex5h, .codexWeek, .codexReset: "terminal"
        case .antigravity5h, .antigravityWeek, .antigravityReset: "atom"
        case .openClaw5h: "pawprint.fill"
        case .qwen5h: "cpu"
        case .kimi5h: "moon.stars.fill"
        case .trae5h: "bolt.horizontal.circle"
        case .codeBuddy5h: "bubble.left.and.text.bubble.right"
        case .qoder5h: "chevron.left.forwardslash.chevron.right"
        case .openCode5h: "command.square"
        case .aiTodayTokens: "chart.bar"
        case .aiTodayCost: "dollarsign.circle"
        }
    }

    public var isAI: Bool {
        switch self {
        case .claude5h, .claudeWeek, .claudeReset,
             .codex5h, .codexWeek, .codexReset,
             .antigravity5h, .antigravityWeek, .antigravityReset,
             .openClaw5h, .qwen5h, .kimi5h, .trae5h, .codeBuddy5h, .qoder5h, .openCode5h,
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
                name: "国内 Agent",
                enabled: true,
                layout: .double,
                topRow: [.text("OC"), .token(.openClaw5h), .text("·Q"), .token(.qwen5h)],
                bottomRow: [.text("K"), .token(.kimi5h), .text("·CB"), .token(.codeBuddy5h)]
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

public enum DisplayPlacement: String, Codable, CaseIterable, Sendable, Identifiable {
    case menuBarOnly
    case dockOnly
    case both

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .menuBarOnly: "仅菜单栏"
        case .dockOnly: "仅程序坞"
        case .both: "两处同时"
        }
    }

    public var showsInMenuBar: Bool { self != .dockOnly }
    public var showsInDock: Bool { self != .menuBarOnly }
}

public enum DockAppearanceMode: String, Codable, CaseIterable, Sendable, Identifiable {
    case system
    case dark
    case light

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .system: "跟随系统"
        case .dark: "深色"
        case .light: "浅色"
        }
    }
}

public enum DesktopWidgetKind: String, Codable, CaseIterable, Sendable, Identifiable {
    case deviceRings
    case aiRings
    case systemRings
    case dashboardMedium

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .deviceRings: "设备电量圆环"
        case .aiRings: "AI 额度看板"
        case .systemRings: "系统性能圆环"
        case .dashboardMedium: "全能聚合看板"
        }
    }

    public var subtitle: String {
        switch self {
        case .deviceRings: "MacBook 与蓝牙外设电量 2×2 圆环（系统同款）"
        case .aiRings: "Antigravity / Codex / Claude 5h 与周额度胶囊"
        case .systemRings: "CPU / GPU / 内存 / SoC 温度四维圆环"
        case .dashboardMedium: "硬件状态、AI 额度进度与屏幕常亮一键切换"
        }
    }

    public var symbol: String {
        switch self {
        case .deviceRings: "laptopcomputer.and.iphone"
        case .aiRings: "sparkles"
        case .systemRings: "cpu"
        case .dashboardMedium: "rectangle.split.2x1"
        }
    }

    public var sizeLabel: String {
        switch self {
        case .dashboardMedium: "中组件 4×2"
        default: "小组件 2×2"
        }
    }

    public var defaultSize: (width: Double, height: Double) {
        switch self {
        case .dashboardMedium: (364, 170)
        default: (170, 170)
        }
    }
}

public enum DesktopWidgetStyle: String, Codable, CaseIterable, Sendable, Identifiable {
    case darkGlass
    case system
    case lightGlass
    case oledDark

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .darkGlass: "深色暗玻璃"
        case .system: "跟随系统"
        case .lightGlass: "浅色磨砂"
        case .oledDark: "深曜石高对比"
        }
    }
}

public struct DesktopWidgetItem: Codable, Equatable, Sendable, Identifiable {
    public var id: DesktopWidgetKind { kind }
    public var kind: DesktopWidgetKind
    public var enabled: Bool
    public var originX: Double?
    public var originY: Double?

    public init(kind: DesktopWidgetKind, enabled: Bool, originX: Double? = nil, originY: Double? = nil) {
        self.kind = kind
        self.enabled = enabled
        self.originX = originX
        self.originY = originY
    }
}

public struct DesktopWidgetsConfig: Codable, Equatable, Sendable {
    public var enabled: Bool = false
    public var style: DesktopWidgetStyle = .darkGlass
    public var floatAboveWindows: Bool = false
    public var lockPositions: Bool = false
    public var showRingLabels: Bool = true
    public var items: [DesktopWidgetItem] = DesktopWidgetsConfig.defaultItems()

    public init() {}

    public static func defaultItems() -> [DesktopWidgetItem] {
        [
            DesktopWidgetItem(kind: .deviceRings, enabled: true),
            DesktopWidgetItem(kind: .aiRings, enabled: true),
            DesktopWidgetItem(kind: .systemRings, enabled: false),
            DesktopWidgetItem(kind: .dashboardMedium, enabled: false),
        ]
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let def = DesktopWidgetsConfig()
        enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? def.enabled
        style = try c.decodeIfPresent(DesktopWidgetStyle.self, forKey: .style) ?? def.style
        floatAboveWindows = try c.decodeIfPresent(Bool.self, forKey: .floatAboveWindows) ?? def.floatAboveWindows
        lockPositions = try c.decodeIfPresent(Bool.self, forKey: .lockPositions) ?? def.lockPositions
        showRingLabels = try c.decodeIfPresent(Bool.self, forKey: .showRingLabels) ?? def.showRingLabels
        items = try c.decodeIfPresent([DesktopWidgetItem].self, forKey: .items) ?? def.items
    }
}

public enum SamplingProfile: String, Codable, CaseIterable, Sendable, Identifiable {
    case accurate      // 准确优先
    case balanced      // 均衡模式（推荐/默认）
    case performance   // 性能优先（减少后台唤醒与前台干扰）
    case powerSaver    // 省电优先（续航优先）
    case custom        // 自定义（带防呆约束）

    public var id: String { rawValue }

    /// 供设置页 2x2 预设卡片展示的 4 个标准档位
    public static var presetCases: [SamplingProfile] {
        [.accurate, .balanced, .performance, .powerSaver]
    }

    public var title: String {
        switch self {
        case .accurate: "准确优先"
        case .balanced: "均衡模式"
        case .performance: "性能优先"
        case .powerSaver: "省电优先"
        case .custom: "自定义"
        }
    }

    public var badge: String {
        switch self {
        case .accurate: "高实时 · 略增耗电"
        case .balanced: "推荐 · 均衡"
        case .performance: "低干扰 · 极低占用"
        case .powerSaver: "超长续航"
        case .custom: "防呆微调"
        }
    }

    public var subtitle: String {
        switch self {
        case .accurate: "适合排查高负载、实时观察网速与功耗波动"
        case .balanced: "日常默认，稳态约 0.2% CPU，响应与省电兼顾"
        case .performance: "减少后台采样与进程扫描，编译/游戏/剪辑零干扰"
        case .powerSaver: "拉长后台间隔并合并唤醒窗口，显著延长电池续航"
        case .custom: "手动微调频率，自动保证后台间隔不快于前台"
        }
    }

    public var symbol: String {
        switch self {
        case .accurate: "waveform.path.ecg"
        case .balanced: "gauge.with.dots.needle.50percent"
        case .performance: "cpu"
        case .powerSaver: "leaf.fill"
        case .custom: "slider.horizontal.3"
        }
    }

    public var activeInterval: TimeInterval {
        switch self {
        case .accurate: 0.5
        case .balanced: 1.0
        case .performance: 1.5
        case .powerSaver: 2.0
        case .custom: 1.0
        }
    }

    public var idleInterval: TimeInterval {
        switch self {
        case .accurate: 1.0
        case .balanced: 2.0
        case .performance: 4.0
        case .powerSaver: 6.0
        case .custom: 2.0
        }
    }

    public var bluetoothInterval: TimeInterval {
        switch self {
        case .accurate: 20.0
        case .balanced: 30.0
        case .performance: 45.0
        case .powerSaver: 60.0
        case .custom: 30.0
        }
    }

    public var aiInterval: TimeInterval {
        switch self {
        case .accurate: 20.0
        case .balanced: 30.0
        case .performance: 60.0
        case .powerSaver: 120.0
        case .custom: 30.0
        }
    }

    public var leewayRatio: Double {
        switch self {
        case .accurate: 0.10
        case .balanced: 0.20
        case .performance: 0.30
        case .powerSaver: 0.40
        case .custom: 0.20
        }
    }

    /// 拔电自动降频时下移一档
    public var steppedDownForBattery: SamplingProfile {
        switch self {
        case .accurate: .balanced
        case .balanced: .performance
        case .performance: .powerSaver
        case .powerSaver: .powerSaver
        case .custom: .custom
        }
    }

    /// 从旧版 config.json 的 (active, idle) 推断最匹配的档位
    public static func infer(active: TimeInterval, idle: TimeInterval) -> SamplingProfile {
        for preset in presetCases {
            if abs(preset.activeInterval - active) < 0.05 && abs(preset.idleInterval - idle) < 0.05 {
                return preset
            }
        }
        return .custom
    }

    /// 格式化秒数（例如 0.5s / 2s）
    public static func formatSeconds(_ seconds: TimeInterval) -> String {
        if seconds.rounded() == seconds {
            return "\(Int(seconds))s"
        }
        return String(format: "%.1fs", seconds)
    }
}

public struct EffectiveSamplingPolicy: Equatable, Sendable {
    public let effectiveProfile: SamplingProfile
    public let activeInterval: TimeInterval
    public let idleInterval: TimeInterval
    public let mediumIntervalActive: TimeInterval
    public let mediumIntervalIdle: TimeInterval
    public let bluetoothInterval: TimeInterval
    public let aiInterval: TimeInterval
    public let leewayRatio: Double
    public let skipProcessScanWhenIdle: Bool
    public let isAutoThrottled: Bool
    public let throttleReason: String?
}

public enum TelemetryConsent: String, Codable, Equatable, Sendable {
    case undecided
    case disabled
    case enabled
}

public struct AppConfig: Codable, Equatable, Sendable {
    // 图标、菜单栏与程序坞
    public var showTrioIcon: Bool = true
    public var menuBarStyle: MenuBarStyle = .compact
    public var accentTheme: AccentTheme = .indigo
    public var iconPlacement: DisplayPlacement = .menuBarOnly
    public var dockAppearance: DockAppearanceMode = .system
    public var dockShowBadge: Bool = false
    public var trioShowPercent: Bool = true
    public var trioRingWidth: Double = 2.4
    public var instances: [MenuBarInstance] = []
    public var desktopWidgets: DesktopWidgetsConfig = DesktopWidgetsConfig()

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
    public var samplingProfile: SamplingProfile = .balanced
    public var autoPowerSaveOnBattery: Bool = true
    public var sampleIntervalIdle: TimeInterval = 2.0
    public var sampleIntervalActive: TimeInterval = 1.0

    // AI 用量
    public var aiClaudeEnabled: Bool = true
    public var aiCodexEnabled: Bool = true
    public var aiAntigravityEnabled: Bool = true
    public var aiOpenClawEnabled: Bool = false
    public var aiQwenCodeEnabled: Bool = false
    public var aiKimiCodeEnabled: Bool = false
    public var aiTraeEnabled: Bool = false
    public var aiCodeBuddyEnabled: Bool = false
    public var aiQoderEnabled: Bool = false
    public var aiOpenCodeEnabled: Bool = false
    public var aiClaudePlan: ClaudePlan = .max5x
    public var aiClaudeCustom5hLimit: Int = 35_000_000
    public var aiClaudeUseOfficialOAuth: Bool = false
    public var aiAntigravityPlan: AntigravityPlan = .pro
    public var aiAntigravityCustom5hLimit: Int = 20_000_000
    public var aiDomesticPlan: DomesticAgentPlan = .pro
    public var aiDomesticCustom5hLimit: Int = 30_000_000
    public var aiRefreshInterval: TimeInterval = 30.0

    // 状态面板显示顺序与隐藏
    public var hiddenSections: Set<PanelSectionID> = []
    public var sectionOrder: [PanelSectionID] = PanelSectionID.allCases

    // 扩展：告警、刘海感知、热键、启动
    public var alerts: AlertThresholds = AlertThresholds()
    public var notchGuardEnabled: Bool = true
    public var globalHotKeyEnabled: Bool = true
    public var launchAtLogin: Bool = false

    // 隐私遥测与版本更新
    public var telemetryConsent: TelemetryConsent = .undecided
    public var telemetryInstallID: String = UUID().uuidString.lowercased()
    public var telemetryLastSentAt: Date? = nil
    public var telemetryLastFailedAt: Date? = nil
    public var autoCheckUpdates: Bool = true
    public var skippedUpdateVersion: String? = nil
    public var updateLastCheckedAt: Date? = nil
    public var serviceBaseURL: String = "https://notchhub.jclab.asia"

    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let def = AppConfig()
        showTrioIcon = try c.decodeIfPresent(Bool.self, forKey: .showTrioIcon) ?? def.showTrioIcon
        menuBarStyle = try c.decodeIfPresent(MenuBarStyle.self, forKey: .menuBarStyle) ?? def.menuBarStyle
        accentTheme = try c.decodeIfPresent(AccentTheme.self, forKey: .accentTheme) ?? def.accentTheme
        iconPlacement = try c.decodeIfPresent(DisplayPlacement.self, forKey: .iconPlacement) ?? def.iconPlacement
        dockAppearance = try c.decodeIfPresent(DockAppearanceMode.self, forKey: .dockAppearance) ?? def.dockAppearance
        dockShowBadge = try c.decodeIfPresent(Bool.self, forKey: .dockShowBadge) ?? def.dockShowBadge
        trioShowPercent = try c.decodeIfPresent(Bool.self, forKey: .trioShowPercent) ?? def.trioShowPercent
        trioRingWidth = try c.decodeIfPresent(Double.self, forKey: .trioRingWidth) ?? def.trioRingWidth
        instances = try c.decodeIfPresent([MenuBarInstance].self, forKey: .instances) ?? def.instances
        desktopWidgets = try c.decodeIfPresent(DesktopWidgetsConfig.self, forKey: .desktopWidgets) ?? def.desktopWidgets
        batteryColors = try c.decodeIfPresent(BatteryColors.self, forKey: .batteryColors) ?? def.batteryColors
        quickActionsEnabled = try c.decodeIfPresent(Bool.self, forKey: .quickActionsEnabled) ?? def.quickActionsEnabled
        quickActionsPerRow = try c.decodeIfPresent(Int.self, forKey: .quickActionsPerRow) ?? def.quickActionsPerRow
        quickActions = try c.decodeIfPresent([QuickActionID].self, forKey: .quickActions) ?? def.quickActions
        lidNoSleepAllowOnBattery = try c.decodeIfPresent(Bool.self, forKey: .lidNoSleepAllowOnBattery) ?? def.lidNoSleepAllowOnBattery
        lidNoSleepTurnOffDisplay = try c.decodeIfPresent(Bool.self, forKey: .lidNoSleepTurnOffDisplay) ?? def.lidNoSleepTurnOffDisplay
        sampleIntervalIdle = try c.decodeIfPresent(TimeInterval.self, forKey: .sampleIntervalIdle) ?? def.sampleIntervalIdle
        sampleIntervalActive = try c.decodeIfPresent(TimeInterval.self, forKey: .sampleIntervalActive) ?? def.sampleIntervalActive
        samplingProfile = try c.decodeIfPresent(SamplingProfile.self, forKey: .samplingProfile) ?? SamplingProfile.infer(active: sampleIntervalActive, idle: sampleIntervalIdle)
        autoPowerSaveOnBattery = try c.decodeIfPresent(Bool.self, forKey: .autoPowerSaveOnBattery) ?? def.autoPowerSaveOnBattery
        aiClaudeEnabled = try c.decodeIfPresent(Bool.self, forKey: .aiClaudeEnabled) ?? def.aiClaudeEnabled
        aiCodexEnabled = try c.decodeIfPresent(Bool.self, forKey: .aiCodexEnabled) ?? def.aiCodexEnabled
        aiAntigravityEnabled = try c.decodeIfPresent(Bool.self, forKey: .aiAntigravityEnabled) ?? def.aiAntigravityEnabled
        aiOpenClawEnabled = try c.decodeIfPresent(Bool.self, forKey: .aiOpenClawEnabled) ?? def.aiOpenClawEnabled
        aiQwenCodeEnabled = try c.decodeIfPresent(Bool.self, forKey: .aiQwenCodeEnabled) ?? def.aiQwenCodeEnabled
        aiKimiCodeEnabled = try c.decodeIfPresent(Bool.self, forKey: .aiKimiCodeEnabled) ?? def.aiKimiCodeEnabled
        aiTraeEnabled = try c.decodeIfPresent(Bool.self, forKey: .aiTraeEnabled) ?? def.aiTraeEnabled
        aiCodeBuddyEnabled = try c.decodeIfPresent(Bool.self, forKey: .aiCodeBuddyEnabled) ?? def.aiCodeBuddyEnabled
        aiQoderEnabled = try c.decodeIfPresent(Bool.self, forKey: .aiQoderEnabled) ?? def.aiQoderEnabled
        aiOpenCodeEnabled = try c.decodeIfPresent(Bool.self, forKey: .aiOpenCodeEnabled) ?? def.aiOpenCodeEnabled
        aiClaudePlan = try c.decodeIfPresent(ClaudePlan.self, forKey: .aiClaudePlan) ?? def.aiClaudePlan
        aiClaudeCustom5hLimit = try c.decodeIfPresent(Int.self, forKey: .aiClaudeCustom5hLimit) ?? def.aiClaudeCustom5hLimit
        aiClaudeUseOfficialOAuth = try c.decodeIfPresent(Bool.self, forKey: .aiClaudeUseOfficialOAuth) ?? def.aiClaudeUseOfficialOAuth
        aiAntigravityPlan = try c.decodeIfPresent(AntigravityPlan.self, forKey: .aiAntigravityPlan) ?? def.aiAntigravityPlan
        aiAntigravityCustom5hLimit = try c.decodeIfPresent(Int.self, forKey: .aiAntigravityCustom5hLimit) ?? def.aiAntigravityCustom5hLimit
        aiDomesticPlan = try c.decodeIfPresent(DomesticAgentPlan.self, forKey: .aiDomesticPlan) ?? def.aiDomesticPlan
        aiDomesticCustom5hLimit = try c.decodeIfPresent(Int.self, forKey: .aiDomesticCustom5hLimit) ?? def.aiDomesticCustom5hLimit
        aiRefreshInterval = try c.decodeIfPresent(TimeInterval.self, forKey: .aiRefreshInterval) ?? def.aiRefreshInterval
        hiddenSections = try c.decodeIfPresent(Set<PanelSectionID>.self, forKey: .hiddenSections) ?? def.hiddenSections
        sectionOrder = try c.decodeIfPresent([PanelSectionID].self, forKey: .sectionOrder) ?? def.sectionOrder
        alerts = try c.decodeIfPresent(AlertThresholds.self, forKey: .alerts) ?? def.alerts
        notchGuardEnabled = try c.decodeIfPresent(Bool.self, forKey: .notchGuardEnabled) ?? def.notchGuardEnabled
        globalHotKeyEnabled = try c.decodeIfPresent(Bool.self, forKey: .globalHotKeyEnabled) ?? def.globalHotKeyEnabled
        launchAtLogin = try c.decodeIfPresent(Bool.self, forKey: .launchAtLogin) ?? def.launchAtLogin

        // 从无遥测字段的旧版 config.json 升级时，默认启用匿名活跃统计（可在设置中随时关闭）
        if c.contains(.telemetryConsent) {
            telemetryConsent = try c.decodeIfPresent(TelemetryConsent.self, forKey: .telemetryConsent) ?? .enabled
        } else {
            telemetryConsent = .enabled
        }
        let rawInstallID = (try c.decodeIfPresent(String.self, forKey: .telemetryInstallID) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        telemetryInstallID = rawInstallID.isEmpty ? UUID().uuidString.lowercased() : rawInstallID
        telemetryLastSentAt = try c.decodeIfPresent(Date.self, forKey: .telemetryLastSentAt)
        telemetryLastFailedAt = try c.decodeIfPresent(Date.self, forKey: .telemetryLastFailedAt)
        autoCheckUpdates = try c.decodeIfPresent(Bool.self, forKey: .autoCheckUpdates) ?? def.autoCheckUpdates
        skippedUpdateVersion = try c.decodeIfPresent(String.self, forKey: .skippedUpdateVersion)
        updateLastCheckedAt = try c.decodeIfPresent(Date.self, forKey: .updateLastCheckedAt)
        let rawURL = (try c.decodeIfPresent(String.self, forKey: .serviceBaseURL) ?? def.serviceBaseURL).trimmingCharacters(in: .whitespacesAndNewlines)
        serviceBaseURL = rawURL.isEmpty ? def.serviceBaseURL : rawURL
        normalizeSamplingIntervals()
    }

    public mutating func applySamplingProfile(_ profile: SamplingProfile) {
        samplingProfile = profile
        if profile != .custom {
            sampleIntervalActive = profile.activeInterval
            sampleIntervalIdle = profile.idleInterval
            aiRefreshInterval = profile.aiInterval
        }
        normalizeSamplingIntervals()
    }

    public mutating func normalizeSamplingIntervals() {
        sampleIntervalActive = min(max(sampleIntervalActive, 0.5), 5.0)
        sampleIntervalIdle = min(max(sampleIntervalIdle, 1.0), 15.0)
        if sampleIntervalIdle < sampleIntervalActive {
            sampleIntervalIdle = sampleIntervalActive
        }
        aiRefreshInterval = min(max(aiRefreshInterval, 15.0), 300.0)
    }

    public func effectiveSamplingPolicy(onBattery: Bool, lowPowerMode: Bool) -> EffectiveSamplingPolicy {
        let baseActive: TimeInterval
        let baseIdle: TimeInterval
        let baseBT: TimeInterval
        let baseAI = max(15.0, aiRefreshInterval)
        let baseLeeway: Double

        if samplingProfile == .custom {
            let normActive = min(max(sampleIntervalActive, 0.5), 5.0)
            let normIdle = max(normActive, min(max(sampleIntervalIdle, 1.0), 15.0))
            baseActive = normActive
            baseIdle = normIdle
            baseBT = min(60.0, max(20.0, normIdle * 15.0))
            baseLeeway = samplingProfile.leewayRatio
        } else {
            baseActive = samplingProfile.activeInterval
            baseIdle = samplingProfile.idleInterval
            baseBT = samplingProfile.bluetoothInterval
            baseLeeway = samplingProfile.leewayRatio
        }

        var effectiveProfile = samplingProfile
        var active = baseActive
        var idle = baseIdle
        var bt = baseBT
        var ai = baseAI
        var leeway = baseLeeway
        var isThrottled = false
        var reason: String?

        if autoPowerSaveOnBattery && lowPowerMode {
            let floor = SamplingProfile.powerSaver
            active = max(baseActive, floor.activeInterval)
            idle = max(baseIdle, floor.idleInterval)
            bt = max(baseBT, floor.bluetoothInterval)
            ai = max(baseAI, floor.aiInterval)
            leeway = max(baseLeeway, floor.leewayRatio)
            isThrottled = (active > baseActive || idle > baseIdle || bt > baseBT || ai > baseAI || leeway > baseLeeway)
            if isThrottled {
                effectiveProfile = .powerSaver
                reason = "系统低电量模式已开启，已自动切入省电采样"
            }
        } else if autoPowerSaveOnBattery && onBattery {
            if samplingProfile != .custom {
                let down = samplingProfile.steppedDownForBattery
                active = max(baseActive, down.activeInterval)
                idle = max(baseIdle, down.idleInterval)
                bt = max(baseBT, down.bluetoothInterval)
                ai = max(baseAI, down.aiInterval)
                leeway = max(baseLeeway, down.leewayRatio)
                isThrottled = (down != samplingProfile)
                if isThrottled {
                    effectiveProfile = down
                }
            } else {
                active = max(baseActive, 1.5)
                idle = max(active, max(baseIdle * 1.5, 4.0))
                bt = max(baseBT, 45.0)
                ai = max(baseAI, 60.0)
                leeway = max(baseLeeway, 0.30)
                isThrottled = (active > baseActive || idle > baseIdle || bt > baseBT || ai > baseAI)
            }
            if isThrottled {
                reason = "电池供电中，已自动降频减少唤醒"
            }
        }

        idle = max(idle, active)
        let skipProcessScan = (samplingProfile != .accurate) || isThrottled

        return EffectiveSamplingPolicy(
            effectiveProfile: effectiveProfile,
            activeInterval: active,
            idleInterval: idle,
            mediumIntervalActive: max(2.0, active * 2.0),
            mediumIntervalIdle: max(6.0, idle * 2.5),
            bluetoothInterval: bt,
            aiInterval: ai,
            leewayRatio: leeway,
            skipProcessScanWhenIdle: skipProcessScan,
            isAutoThrottled: isThrottled,
            throttleReason: reason
        )
    }

    public var aiConfig: AIUsageConfig {
        AIUsageConfig(
            claudeEnabled: aiClaudeEnabled,
            codexEnabled: aiCodexEnabled,
            antigravityEnabled: aiAntigravityEnabled,
            openClawEnabled: aiOpenClawEnabled,
            qwenCodeEnabled: aiQwenCodeEnabled,
            kimiCodeEnabled: aiKimiCodeEnabled,
            traeEnabled: aiTraeEnabled,
            codeBuddyEnabled: aiCodeBuddyEnabled,
            qoderEnabled: aiQoderEnabled,
            openCodeEnabled: aiOpenCodeEnabled,
            claudePlan: aiClaudePlan,
            claudeCustom5hLimit: aiClaudeCustom5hLimit,
            claudeUseOfficialOAuth: aiClaudeUseOfficialOAuth,
            antigravityPlan: aiAntigravityPlan,
            antigravityCustom5hLimit: aiAntigravityCustom5hLimit,
            domesticPlan: aiDomesticPlan,
            domesticCustom5hLimit: aiDomesticCustom5hLimit
        )
    }

    public func isProviderEnabled(_ id: AIProviderID) -> Bool {
        aiConfig.isEnabled(id)
    }

    public var hasAnyAIProviderEnabled: Bool {
        AIProviderID.allCases.contains { isProviderEnabled($0) }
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
