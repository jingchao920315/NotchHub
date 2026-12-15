import Foundation
import IOKit.ps

// MARK: - 蓝牙与系统配件电池（对齐 macOS 原生「电池」小组件数据源）

public struct BluetoothDevice: Sendable, Equatable, Identifiable, Hashable {
    public enum Kind: String, Sendable {
        case headphones, keyboard, mouse, trackpad, speaker, gameController, stylus, other
    }

    public var id: String { address.isEmpty ? name : address }
    public var name: String
    public var address: String
    public var kind: Kind
    public var connected: Bool
    public var batteryMain: Int?
    public var batteryLeft: Int?
    public var batteryRight: Int?
    public var batteryCase: Int?
    public var isCharging: Bool
    public var lowWarnLevel: Int?

    public init(
        name: String,
        address: String,
        kind: Kind,
        connected: Bool,
        batteryMain: Int? = nil,
        batteryLeft: Int? = nil,
        batteryRight: Int? = nil,
        batteryCase: Int? = nil,
        isCharging: Bool = false,
        lowWarnLevel: Int? = nil
    ) {
        self.name = name
        self.address = address
        self.kind = kind
        self.connected = connected
        self.batteryMain = batteryMain
        self.batteryLeft = batteryLeft
        self.batteryRight = batteryRight
        self.batteryCase = batteryCase
        self.isCharging = isCharging
        self.lowWarnLevel = lowWarnLevel
    }

    public var isAirPods: Bool {
        name.localizedCaseInsensitiveContains("airpods")
            || (kind == .headphones && (batteryLeft != nil || batteryRight != nil))
    }

    public var symbol: String {
        switch kind {
        case .headphones:
            return isAirPods ? (name.localizedCaseInsensitiveContains("max") ? "airpodsmax" : "airpodspro") : "headphones"
        case .keyboard:
            return "keyboard.fill"
        case .mouse:
            return "computermouse.fill"
        case .trackpad:
            return "rectangle.and.hand.point.up.left.filled"
        case .speaker:
            return "hifispeaker.fill"
        case .gameController:
            return "gamecontroller.fill"
        case .stylus:
            return "applepencil"
        case .other:
            return "dot.radiowaves.left.and.right"
        }
    }
}

public struct BluetoothSnapshot: Sendable, Equatable {
    public var powered = false
    public var devices: [BluetoothDevice] = []
    public var connected: [BluetoothDevice] { devices.filter(\.connected) }
    public init() {}
}

public enum BluetoothSampler {
    /// 从 `SPBluetoothDataType` 无锁解析蓝牙开关状态（避免调用 `IOBluetooth` 触发 CoreBluetooth 信号量死锁）
    public static func parsePowerState(_ data: Data) -> Bool? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let items = root["SPBluetoothDataType"] as? [[String: Any]] else { return nil }
        for item in items {
            if let props = item["controller_properties"] as? [String: Any],
               let state = props["controller_state"] as? String {
                return state.lowercased().contains("on")
            }
        }
        return nil
    }

    public static var isPowered: Bool {
        if let out = Shell.run("/usr/sbin/system_profiler", ["SPBluetoothDataType", "-json"]),
           let data = out.data(using: .utf8),
           let powered = parsePowerState(data) {
            return powered
        }
        return !sampleAccessories().isEmpty
    }

    /// 完整蓝牙采样：融合 `SPBluetoothDataType`、IOKit `IOPSCopyPowerSourcesByType(4)` 与 HID IOReg
    public static func sample() -> BluetoothSnapshot {
        var snap = BluetoothSnapshot()

        var spDevices: [BluetoothDevice] = []
        if let out = Shell.run("/usr/sbin/system_profiler", ["SPBluetoothDataType", "-json"]),
           let data = out.data(using: .utf8) {
            snap.powered = parsePowerState(data) ?? false
            spDevices = parse(data)
        }

        let accessories = sampleAccessories()
        if !accessories.isEmpty {
            snap.powered = true
        }
        snap.devices = merge(btDevices: spDevices, accessories: accessories)
        return snap
    }

    /// 轻量级微秒级采样：直接从 IOKit 读取 macOS 原生「电池」小组件同一数据源（不启动外部子进程）
    public static func sampleAccessories() -> [BluetoothDevice] {
        var result = sampleIOPSAccessories()
        let hidList = sampleHIDBatteryServices()
        if !hidList.isEmpty {
            result = merge(btDevices: result, accessories: hidList)
        }
        return result
    }

    // MARK: - 1. IOKit IOPSCopyPowerSourcesByType(4)（macOS 原生「电池」小组件核心接口）

    private static func sampleIOPSAccessories() -> [BluetoothDevice] {
        typealias CopyByTypeFn = @convention(c) (Int32) -> Unmanaged<CFTypeRef>?
        guard let fn = PrivateSymbol.load(
            "IOPSCopyPowerSourcesByType",
            from: "/System/Library/Frameworks/IOKit.framework/IOKit",
            as: CopyByTypeFn.self
        ),
              let blob = fn(4)?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(blob)?.takeRetainedValue() as? [CFTypeRef] else {
            return []
        }

        let entries: [[String: Any]] = list.compactMap { ps in
            guard let desc = IOPSGetPowerSourceDescription(blob, ps)?.takeUnretainedValue() as? [String: Any] else {
                return nil
            }
            let type = desc["Type"] as? String ?? ""
            guard type == "Accessory Source" || desc["Accessory Category"] != nil else { return nil }
            return desc
        }
        return parseIOPSAccessoryDescriptions(entries)
    }

    /// 按 Group Identifier 聚合同组配件（例如 AirPods Left / Right / Case 合并为单台设备）
    public static func parseIOPSAccessoryDescriptions(_ descriptions: [[String: Any]]) -> [BluetoothDevice] {
        struct Builder {
            var name: String
            var address: String
            var kind: BluetoothDevice.Kind
            var batteryMain: Int?
            var batteryLeft: Int?
            var batteryRight: Int?
            var batteryCase: Int?
            var isCharging: Bool = false
            var lowWarnLevel: Int?
        }

        var orderedKeys: [String] = []
        var grouped: [String: Builder] = [:]

        for d in descriptions {
            guard let rawName = d["Name"] as? String, !rawName.isEmpty else { continue }
            guard let curCap = (d["Current Capacity"] as? NSNumber)?.intValue else { continue }
            let maxCap = (d["Max Capacity"] as? NSNumber)?.intValue ?? 100
            let pct = max(0, min(100, maxCap > 0 ? Int((Double(curCap) / Double(maxCap) * 100.0).rounded()) : curCap))

            let category = d["Accessory Category"] as? String
            let devKind = kind(category, name: rawName)
            let part = (d["Part Identifier"] as? String ?? "").lowercased()
            let groupKey = (d["Group Identifier"] as? String)
                ?? (d["Accessory Identifier"] as? String)
                ?? rawName.lowercased()
            let addr = (d["Accessory Identifier"] as? String) ?? ""
            let charging = (d["Is Charging"] as? NSNumber)?.boolValue ?? false
            let warn = (d["Low Warn Level"] as? NSNumber)?.intValue

            if grouped[groupKey] == nil {
                orderedKeys.append(groupKey)
                grouped[groupKey] = Builder(
                    name: rawName,
                    address: addr,
                    kind: devKind,
                    lowWarnLevel: warn
                )
            }

            guard var b = grouped[groupKey] else { continue }
            if b.kind == .other && devKind != .other { b.kind = devKind }
            if charging { b.isCharging = true }
            if b.lowWarnLevel == nil { b.lowWarnLevel = warn }

            switch part {
            case "left":
                b.batteryLeft = pct
            case "right":
                b.batteryRight = pct
            case "case":
                b.batteryCase = pct
            default:
                b.batteryMain = pct
            }
            grouped[groupKey] = b
        }

        return orderedKeys.compactMap { key in
            guard let b = grouped[key] else { return nil }
            let main = b.batteryMain ?? [b.batteryLeft, b.batteryRight].compactMap { $0 }.min()
            return BluetoothDevice(
                name: b.name,
                address: b.address,
                kind: b.kind,
                connected: true,
                batteryMain: main,
                batteryLeft: b.batteryLeft,
                batteryRight: b.batteryRight,
                batteryCase: b.batteryCase,
                isCharging: b.isCharging,
                lowWarnLevel: b.lowWarnLevel
            )
        }
    }

    // MARK: - 2. IOReg HID 外设电量兜底读取

    private static func sampleHIDBatteryServices() -> [BluetoothDevice] {
        var result: [BluetoothDevice] = []
        IOReg.forEach(matching: "AppleDeviceManagementHIDEventService") { service in
            guard let props = IOReg.properties(service),
                  let pct = (props["BatteryPercent"] as? NSNumber)?.intValue else { return }
            let name = (props["Product"] as? String) ?? (props["DeviceName"] as? String) ?? ""
            guard !name.isEmpty else { return }
            let address = (props["DeviceAddress"] as? String) ?? ""
            result.append(BluetoothDevice(
                name: name,
                address: address,
                kind: kind(props["Transport"] as? String, name: name),
                connected: true,
                batteryMain: max(0, min(100, pct))
            ))
        }
        return result
    }

    // MARK: - 3. 多源合并逻辑

    public static func merge(btDevices: [BluetoothDevice], accessories: [BluetoothDevice]) -> [BluetoothDevice] {
        var merged = btDevices
        for acc in accessories {
            let normAccAddr = normalizeAddr(acc.address)
            let matchIdx = merged.firstIndex { existing in
                let normExisting = normalizeAddr(existing.address)
                if !normAccAddr.isEmpty, !normExisting.isEmpty, normAccAddr == normExisting {
                    return true
                }
                return existing.name.compare(acc.name, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
            }

            if let idx = matchIdx {
                merged[idx].connected = true
                if merged[idx].kind == .other && acc.kind != .other {
                    merged[idx].kind = acc.kind
                }
                if let m = acc.batteryMain { merged[idx].batteryMain = m }
                if let l = acc.batteryLeft { merged[idx].batteryLeft = l }
                if let r = acc.batteryRight { merged[idx].batteryRight = r }
                if let c = acc.batteryCase { merged[idx].batteryCase = c }
                if acc.isCharging { merged[idx].isCharging = true }
                if let w = acc.lowWarnLevel { merged[idx].lowWarnLevel = w }
            } else {
                merged.append(acc)
            }
        }
        return merged
    }

    private static func normalizeAddr(_ addr: String) -> String {
        addr.lowercased().filter { $0.isHexDigit }
    }

    // MARK: - 4. system_profiler SPBluetoothDataType 解析

    public static func parse(_ data: Data) -> [BluetoothDevice] {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let items = root["SPBluetoothDataType"] as? [[String: Any]] else { return [] }
        var result: [BluetoothDevice] = []
        for item in items {
            for (key, connected) in [("device_connected", true), ("device_not_connected", false)] {
                guard let list = item[key] as? [[String: Any]] else { continue }
                for entry in list {
                    for (name, value) in entry {
                        guard let d = value as? [String: Any] else { continue }
                        result.append(BluetoothDevice(
                            name: name,
                            address: d["device_address"] as? String ?? "",
                            kind: kind(d["device_minorType"] as? String, name: name),
                            connected: connected,
                            batteryMain: percent(d["device_batteryLevelMain"] ?? d["device_batteryLevel"]),
                            batteryLeft: percent(d["device_batteryLevelLeft"]),
                            batteryRight: percent(d["device_batteryLevelRight"]),
                            batteryCase: percent(d["device_batteryLevelCase"])
                        ))
                    }
                }
            }
        }
        return result
    }

    static func percent(_ any: Any?) -> Int? {
        guard let s = any as? String else { return (any as? NSNumber)?.intValue }
        return Int(s.trimmingCharacters(in: CharacterSet(charactersIn: "% ")))
    }

    static func kind(_ minor: String?, name: String) -> BluetoothDevice.Kind {
        let m = (minor ?? "").lowercased(), n = name.lowercased()
        if m.contains("headphone") || m.contains("headset") || m.contains("audio")
            || n.contains("airpods") || n.contains("beats") || n.contains("headphone") || n.contains("earbud") {
            return .headphones
        }
        if m.contains("keyboard") || n.contains("keyboard") || n.contains("键盘") { return .keyboard }
        if m.contains("trackpad") || n.contains("trackpad") || n.contains("触控板") { return .trackpad }
        if m.contains("mouse") || n.contains("mouse") || n.contains("mx master") || n.contains("mx anywhere") || n.contains("鼠标") {
            return .mouse
        }
        if m.contains("gamepad") || m.contains("controller") || n.contains("xbox") || n.contains("dualsense") || n.contains("controller") {
            return .gameController
        }
        if m.contains("stylus") || m.contains("pencil") || n.contains("pencil") { return .stylus }
        if m.contains("speaker") || m.contains("loudspeaker") || n.contains("speaker") { return .speaker }
        return .other
    }

    /// 蓝牙开关（私有 IOBluetoothPreferenceSetControllerPowerState）
    public static func setPower(_ on: Bool) -> Bool {
        typealias Fn = @convention(c) (Int32) -> Void
        guard let fn = PrivateSymbol.load(
            "IOBluetoothPreferenceSetControllerPowerState",
            from: "/System/Library/Frameworks/IOBluetooth.framework/IOBluetooth",
            as: Fn.self
        ) else { return false }
        fn(on ? 1 : 0)
        return true
    }
}
