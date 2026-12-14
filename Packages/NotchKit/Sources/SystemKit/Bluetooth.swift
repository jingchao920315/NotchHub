import Foundation
import IOBluetooth

// MARK: - 蓝牙

public struct BluetoothDevice: Sendable, Equatable, Identifiable, Hashable {
    public enum Kind: String, Sendable { case headphones, keyboard, mouse, trackpad, speaker, other }
    public var id: String { address.isEmpty ? name : address }
    public var name: String
    public var address: String
    public var kind: Kind
    public var connected: Bool
    public var batteryMain: Int?
    public var batteryLeft: Int?
    public var batteryRight: Int?
    public var batteryCase: Int?

    public init(
        name: String,
        address: String,
        kind: Kind,
        connected: Bool,
        batteryMain: Int? = nil,
        batteryLeft: Int? = nil,
        batteryRight: Int? = nil,
        batteryCase: Int? = nil
    ) {
        self.name = name
        self.address = address
        self.kind = kind
        self.connected = connected
        self.batteryMain = batteryMain
        self.batteryLeft = batteryLeft
        self.batteryRight = batteryRight
        self.batteryCase = batteryCase
    }

    public var isAirPods: Bool { name.localizedCaseInsensitiveContains("airpods") || (kind == .headphones && batteryLeft != nil) }
    public var symbol: String {
        switch kind {
        case .headphones: return isAirPods ? (name.localizedCaseInsensitiveContains("max") ? "airpodsmax" : "airpodspro") : "headphones"
        case .keyboard: return "keyboard"
        case .mouse: return "magicmouse"
        case .trackpad: return "rectangle.and.hand.point.up.left"
        case .speaker: return "hifispeaker"
        case .other: return "dot.radiowaves.left.and.right"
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
    public static var isPowered: Bool {
        IOBluetoothHostController.default()?.powerState == kBluetoothHCIPowerStateON
    }

    /// system_profiler 较慢（约 0.5–1s），由调度器低频调用
    public static func sample() -> BluetoothSnapshot {
        var snap = BluetoothSnapshot()
        snap.powered = isPowered
        guard let out = Shell.run("/usr/sbin/system_profiler", ["SPBluetoothDataType", "-json"]),
              let data = out.data(using: .utf8) else { return snap }
        snap.devices = parse(data)
        return snap
    }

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
                            batteryCase: percent(d["device_batteryLevelCase"])))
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
        if m.contains("headphone") || m.contains("headset") || n.contains("airpods") || n.contains("beats") { return .headphones }
        if m.contains("keyboard") || n.contains("keyboard") || n.contains("键盘") { return .keyboard }
        if m.contains("trackpad") || n.contains("trackpad") || n.contains("触控板") { return .trackpad }
        if m.contains("mouse") || n.contains("mouse") || n.contains("鼠标") { return .mouse }
        if m.contains("speaker") || m.contains("loudspeaker") { return .speaker }
        return .other
    }

    /// 蓝牙开关（私有 IOBluetoothPreferenceSetControllerPowerState）
    public static func setPower(_ on: Bool) -> Bool {
        typealias Fn = @convention(c) (Int32) -> Void
        guard let fn = PrivateSymbol.load("IOBluetoothPreferenceSetControllerPowerState", as: Fn.self) else { return false }
        fn(on ? 1 : 0)
        return true
    }
}
