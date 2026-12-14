import Foundation
import CoreWLAN
import SystemConfiguration
import Darwin

// MARK: - Wi‑Fi / VPN

public struct ConnectivitySnapshot: Sendable, Equatable {
    public var wifiPowered = false
    public var wifiConnected = false
    public var ssid: String?                // 需要定位授权
    public var rssi: Int = 0
    public var txRate: Double = 0
    public var primaryInterface: String?
    public var vpnActive = false
    public var vpnInterface: String?
    public init() {}

    /// 0...3 格信号
    public var signalBars: Int {
        guard wifiConnected else { return 0 }
        switch rssi {
        case (-60)...: return 3
        case (-70)...: return 2
        default: return 1
        }
    }
}

public enum ConnectivitySampler {
    public static func sample() -> ConnectivitySnapshot {
        var snap = ConnectivitySnapshot()
        if let iface = CWWiFiClient.shared().interface() {
            snap.wifiPowered = iface.powerOn()
            snap.ssid = iface.ssid()
            snap.rssi = iface.rssiValue()
            snap.txRate = iface.transmitRate()
            // 无定位授权时 ssid 为 nil，用 RSSI 判断是否已关联
            snap.wifiConnected = snap.wifiPowered && (snap.ssid != nil || snap.rssi != 0)
        }
        if let store = SCDynamicStoreCreate(nil, "NotchHub" as CFString, nil, nil),
           let v = SCDynamicStoreCopyValue(store, "State:/Network/Global/IPv4" as CFString) as? [String: Any] {
            snap.primaryInterface = v["PrimaryInterface"] as? String
        }
        if let p = snap.primaryInterface, isTunnel(p) {
            snap.vpnActive = true; snap.vpnInterface = p
        } else if let tun = tunnelWithIPv4() {
            snap.vpnActive = true; snap.vpnInterface = tun
        }
        return snap
    }

    static func isTunnel(_ name: String) -> Bool {
        name.hasPrefix("utun") || name.hasPrefix("ipsec") || name.hasPrefix("ppp") || name.hasPrefix("tun")
    }

    /// 是否存在带 IPv4 地址的隧道接口（Clash/Surge 等 TUN 模式）
    static func tunnelWithIPv4() -> String? {
        var ifap: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifap) == 0, let first = ifap else { return nil }
        defer { freeifaddrs(ifap) }
        var cursor: UnsafeMutablePointer<ifaddrs>? = first
        while let ifa = cursor {
            defer { cursor = ifa.pointee.ifa_next }
            let name = String(cString: ifa.pointee.ifa_name)
            guard isTunnel(name), let addr = ifa.pointee.ifa_addr,
                  addr.pointee.sa_family == UInt8(AF_INET) else { continue }
            var sin = sockaddr_in()
            memcpy(&sin, addr, MemoryLayout<sockaddr_in>.size)
            let ip = UInt32(bigEndian: sin.sin_addr.s_addr)
            if ip >> 16 != 0xA9FE { return name }   // 排除 169.254.x.x
        }
        return nil
    }

    public static func setWiFiPower(_ on: Bool) throws {
        try CWWiFiClient.shared().interface()?.setPower(on)
    }
}
