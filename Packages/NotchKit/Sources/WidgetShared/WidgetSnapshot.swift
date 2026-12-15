import Foundation

// MARK: - 主应用与官方 WidgetKit 扩展共享的轻量级快照与容器读写工具

public struct WidgetBluetoothDevice: Codable, Equatable, Sendable, Identifiable {
    public var id: String
    public var name: String
    public var symbol: String
    public var batteryPercent: Int
    public var isCharging: Bool
    public var lowWarnLevel: Int

    public init(
        id: String,
        name: String,
        symbol: String,
        batteryPercent: Int,
        isCharging: Bool = false,
        lowWarnLevel: Int = 20
    ) {
        self.id = id
        self.name = name
        self.symbol = symbol
        self.batteryPercent = batteryPercent
        self.isCharging = isCharging
        self.lowWarnLevel = lowWarnLevel
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        symbol = try c.decode(String.self, forKey: .symbol)
        batteryPercent = try c.decode(Int.self, forKey: .batteryPercent)
        isCharging = try c.decodeIfPresent(Bool.self, forKey: .isCharging) ?? false
        lowWarnLevel = try c.decodeIfPresent(Int.self, forKey: .lowWarnLevel) ?? 20
    }
}

public struct WidgetAIProvider: Codable, Equatable, Sendable {
    public var name: String
    public var symbol: String
    public var installed: Bool
    public var fiveHourPercent: Double
    public var weeklyPercent: Double?

    public init(name: String, symbol: String, installed: Bool, fiveHourPercent: Double, weeklyPercent: Double? = nil) {
        self.name = name
        self.symbol = symbol
        self.installed = installed
        self.fiveHourPercent = fiveHourPercent
        self.weeklyPercent = weeklyPercent
    }
}

public struct WidgetSnapshot: Codable, Equatable, Sendable {
    public var updatedAt: Date
    public var accentHex: String
    public var showRingLabels: Bool

    // 设备电量
    public var hasBattery: Bool
    public var batteryPercent: Int
    public var isCharging: Bool
    public var bluetoothDevices: [WidgetBluetoothDevice]

    // 系统性能
    public var cpuPercent: Double
    public var gpuPercent: Double
    public var memoryPercent: Double
    public var memoryUsedText: String
    public var diskPercent: Double
    public var cpuTemp: Double?
    public var netDownText: String
    public var wifiLabel: String
    public var displayAwake: Bool

    // AI 用量与额度
    public var todayTokensText: String
    public var todayCostUSD: Double
    public var todayCostText: String
    public var peakWeeklyPercent: Double
    public var antigravity: WidgetAIProvider
    public var codex: WidgetAIProvider
    public var claude: WidgetAIProvider

    public init(
        updatedAt: Date = Date(),
        accentHex: String = "#818CF8",
        showRingLabels: Bool = true,
        hasBattery: Bool = true,
        batteryPercent: Int = 84,
        isCharging: Bool = false,
        bluetoothDevices: [WidgetBluetoothDevice] = [],
        cpuPercent: Double = 24,
        gpuPercent: Double = 32,
        memoryPercent: Double = 54,
        memoryUsedText: String = "26GB",
        diskPercent: Double = 58,
        cpuTemp: Double? = 43,
        netDownText: String = "3.4 MB/s",
        wifiLabel: String = "Wi‑Fi",
        displayAwake: Bool = false,
        todayTokensText: String = "66.20M",
        todayCostUSD: Double = 22.4,
        todayCostText: String = "$22.4",
        peakWeeklyPercent: Double = 24,
        antigravity: WidgetAIProvider = WidgetAIProvider(name: "Antigravity", symbol: "atom", installed: true, fiveHourPercent: 62, weeklyPercent: 24),
        codex: WidgetAIProvider = WidgetAIProvider(name: "Codex", symbol: "terminal.fill", installed: true, fiveHourPercent: 31, weeklyPercent: 9),
        claude: WidgetAIProvider = WidgetAIProvider(name: "Claude", symbol: "sparkles", installed: true, fiveHourPercent: 18, weeklyPercent: 7)
    ) {
        self.updatedAt = updatedAt
        self.accentHex = accentHex
        self.showRingLabels = showRingLabels
        self.hasBattery = hasBattery
        self.batteryPercent = batteryPercent
        self.isCharging = isCharging
        self.bluetoothDevices = bluetoothDevices
        self.cpuPercent = cpuPercent
        self.gpuPercent = gpuPercent
        self.memoryPercent = memoryPercent
        self.memoryUsedText = memoryUsedText
        self.diskPercent = diskPercent
        self.cpuTemp = cpuTemp
        self.netDownText = netDownText
        self.wifiLabel = wifiLabel
        self.displayAwake = displayAwake
        self.todayTokensText = todayTokensText
        self.todayCostUSD = todayCostUSD
        self.todayCostText = todayCostText
        self.peakWeeklyPercent = peakWeeklyPercent
        self.antigravity = antigravity
        self.codex = codex
        self.claude = claude
    }

    /// 供「编辑小组件」画廊与初始占位显示的高质感示例快照
    public static var placeholder: WidgetSnapshot {
        WidgetSnapshot(
            bluetoothDevices: [
                WidgetBluetoothDevice(id: "demo-mouse", name: "MX Master 3S", symbol: "computermouse.fill", batteryPercent: 88),
                WidgetBluetoothDevice(id: "demo-kb", name: "Magic Keyboard", symbol: "keyboard.fill", batteryPercent: 78),
            ],
            displayAwake: true
        )
    }
}

public enum WidgetSnapshotStore {
    public static let widgetBundleID = "com.notchhub.app.widgets"

    /// 非沙盒主应用直接写入沙盒化 Widget 扩展自己的 Application Support 容器，无需 App Group 签名配置
    public static func hostTargetURL() -> URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Containers/\(widgetBundleID)/Data/Library/Application Support/NotchHub/widget_snapshot.json")
    }

    /// 沙盒内 Widget 扩展通过自身 applicationSupportDirectory 读取同一份文件
    public static func widgetLocalURL() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
        return base.appendingPathComponent("NotchHub/widget_snapshot.json")
    }

    public static func writeFromHost(_ snapshot: WidgetSnapshot) {
        let url = hostTargetURL()
        let dir = url.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        guard let data = try? enc.encode(snapshot) else { return }
        try? data.write(to: url, options: .atomic)
    }

    public static func readFromWidget() -> WidgetSnapshot? {
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        for url in [widgetLocalURL(), hostTargetURL()] {
            if let data = try? Data(contentsOf: url),
               let snap = try? dec.decode(WidgetSnapshot.self, from: data) {
                return snap
            }
        }
        return nil
    }
}
