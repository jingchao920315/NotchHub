import Foundation
import IOKit
import IOKit.ps

// MARK: - 电池

public struct BatterySnapshot: Sendable, Equatable {
    public enum State: String, Sendable, Codable, CaseIterable {
        case discharging, charging, pluggedNotCharging, lowPower, highPower, critical
    }
    public var hasBattery = false
    public var percent: Int = 0
    public var isCharging = false
    public var isPluggedIn = false
    public var fullyCharged = false
    public var timeRemaining: TimeInterval?     // 秒；nil = 计算中
    public var cycleCount: Int = 0
    public var voltage: Double = 0              // V
    public var amperage: Double = 0             // A（放电为负）
    public var temperature: Double = 0          // °C
    public var designCapacity: Int = 0          // mAh
    public var maxCapacity: Int = 0             // mAh（原始满充容量）
    public var nominalCapacity: Int = 0
    public var health: Double = 1               // 0...1
    public var batteryPower: Double = 0         // W（正 = 放电）
    public var systemPower: Double?             // W
    public var adapterWatts: Int?
    public var lowPowerMode = false
    public var highPowerModeSupported = false
    public var highPowerMode = false
    public var sampledAt = Date()
    public init() {}

    /// 用于菜单栏图标配色
    public var state: State {
        if percent <= 10 && !isPluggedIn { return .critical }
        if lowPowerMode { return .lowPower }
        if highPowerMode { return .highPower }
        if isCharging { return .charging }
        if isPluggedIn { return .pluggedNotCharging }
        return .discharging
    }
}

public enum BatterySampler {
    public static func sample() -> BatterySnapshot {
        var snap = BatterySnapshot()
        snap.lowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled

        // 1. IOPowerSources：百分比、剩余时间
        if let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
           let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] {
            for ps in list {
                guard let d = IOPSGetPowerSourceDescription(info, ps)?.takeUnretainedValue() as? [String: Any],
                      (d[kIOPSTypeKey] as? String) == kIOPSInternalBatteryType else { continue }
                snap.hasBattery = true
                let cur = d[kIOPSCurrentCapacityKey] as? Int ?? 0
                let max = d[kIOPSMaxCapacityKey] as? Int ?? 100
                snap.percent = max > 0 ? Int((Double(cur) / Double(max) * 100).rounded()) : cur
                snap.isCharging = d[kIOPSIsChargingKey] as? Bool ?? false
                snap.isPluggedIn = (d[kIOPSPowerSourceStateKey] as? String) == kIOPSACPowerValue
                snap.fullyCharged = d[kIOPSIsChargedKey] as? Bool ?? false
                let minutes = (snap.isCharging ? d[kIOPSTimeToFullChargeKey] : d[kIOPSTimeToEmptyKey]) as? Int ?? -1
                snap.timeRemaining = minutes > 0 ? TimeInterval(minutes * 60) : nil
            }
        }

        // 2. AppleSmartBattery：循环次数、电压、电流、温度、容量、功耗遥测
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        if service != 0, let p = IOReg.properties(service) {
            defer { IOObjectRelease(service) }
            snap.hasBattery = true
            snap.cycleCount = int(p["CycleCount"])
            snap.voltage = Double(int(p["Voltage"])) / 1000
            snap.amperage = Double(int(p["InstantAmperage"] ?? p["Amperage"])) / 1000
            snap.temperature = Double(int(p["Temperature"])) / 100
            snap.designCapacity = int(p["DesignCapacity"])
            snap.maxCapacity = int(p["AppleRawMaxCapacity"] ?? p["MaxCapacity"])
            snap.nominalCapacity = int(p["NominalChargeCapacity"])
            let full = snap.nominalCapacity > 0 ? snap.nominalCapacity : snap.maxCapacity
            if snap.designCapacity > 0, full > 0 {
                snap.health = min(1, Double(full) / Double(snap.designCapacity))
            }
            snap.batteryPower = -snap.voltage * snap.amperage
            if let tele = p["PowerTelemetryData"] as? [String: Any] {
                let load = int(tele["SystemLoad"])
                if load > 0 { snap.systemPower = Double(load) / 1000 }
            }
            if let adapter = p["AdapterDetails"] as? [String: Any] {
                let w = int(adapter["Watts"]); if w > 0 { snap.adapterWatts = w }
            }
            if snap.timeRemaining == nil, !snap.isCharging {
                let m = int(p["TimeRemaining"]); if m > 0, m < 6000 { snap.timeRemaining = TimeInterval(m * 60) }
            }
        } else if service != 0 { IOObjectRelease(service) }
        if snap.systemPower == nil, !snap.isPluggedIn, snap.batteryPower > 0 { snap.systemPower = snap.batteryPower }
        return snap
    }

    /// IORegistry 中的有符号数常以 UInt64 位模式存放
    static func int(_ any: Any?) -> Int {
        guard let n = any as? NSNumber else { return 0 }
        let u = n.uint64Value
        return Int(Int64(bitPattern: u))
    }
}

// MARK: - 电源模式（pmset 读取）

public enum PowerMode {
    /// pmset -g 输出中解析 lowpowermode / powermode
    public static func parse(_ output: String) -> (low: Bool?, high: Bool?, highSupported: Bool) {
        var low: Bool?, high: Bool?, supported = false
        for line in output.split(separator: "\n") {
            let parts = line.split(separator: " ", omittingEmptySubsequences: true)
            guard parts.count >= 2, let v = Int(parts[1]) else { continue }
            switch parts[0] {
            case "lowpowermode": low = v == 1
            case "powermode": supported = true; high = v == 2; if v == 1 { low = true }
            default: break
            }
        }
        return (low, high, supported)
    }

    public static func read() -> (low: Bool?, high: Bool?, highSupported: Bool) {
        parse(Shell.run("/usr/bin/pmset", ["-g"]) ?? "")
    }
}

public enum Shell {
    /// 同步执行命令并返回 stdout（仅用于后台线程）
    @discardableResult
    public static func run(_ path: String, _ args: [String], timeout: TimeInterval = 10) -> String? {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: path)
        p.arguments = args
        let out = Pipe()
        p.standardOutput = out
        p.standardError = Pipe()
        do { try p.run() } catch { return nil }
        let data = out.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        return String(data: data, encoding: .utf8)
    }
}
