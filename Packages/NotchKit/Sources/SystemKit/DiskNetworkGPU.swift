import Foundation
import Darwin
import IOKit

// MARK: - 磁盘

public struct DiskSnapshot: Sendable, Equatable {
    public var total: Double = 0
    public var available: Double = 0
    public var readPerSec: Double = 0
    public var writePerSec: Double = 0
    public var used: Double { max(0, total - available) }
    public var usage: Double { total > 0 ? used / total : 0 }
    public init() {}
}

public final class DiskSampler {
    private var last: (read: UInt64, write: UInt64, time: TimeInterval)?
    public init() {}

    public func sample() -> DiskSnapshot {
        var snap = DiskSnapshot()
        let url = URL(fileURLWithPath: "/")
        if let v = try? url.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey]) {
            snap.total = Double(v.volumeTotalCapacity ?? 0)
            snap.available = Double(v.volumeAvailableCapacityForImportantUsage ?? 0)
        }
        // 读写速率：IOBlockStorageDriver.Statistics 累计字节差值
        var read: UInt64 = 0, write: UInt64 = 0
        IOReg.forEach(matching: "IOBlockStorageDriver") { service in
            guard let props = IOReg.properties(service),
                  let stats = props["Statistics"] as? [String: Any] else { return }
            read &+= (stats["Bytes (Read)"] as? NSNumber)?.uint64Value ?? 0
            write &+= (stats["Bytes (Write)"] as? NSNumber)?.uint64Value ?? 0
        }
        let now = ProcessInfo.processInfo.systemUptime
        if let last, now > last.time, read >= last.read, write >= last.write {
            snap.readPerSec = Double(read - last.read) / (now - last.time)
            snap.writePerSec = Double(write - last.write) / (now - last.time)
        }
        last = (read, write, now)
        return snap
    }
}

// MARK: - 网络

public struct NetworkSnapshot: Sendable, Equatable {
    public var downPerSec: Double = 0
    public var upPerSec: Double = 0
    public var totalDown: UInt64 = 0
    public var totalUp: UInt64 = 0
    public init() {}
}

/// 网速：sysctl NET_RT_IFLIST2（64 位计数器，避免 if_data 的 32 位回绕）
public final class NetworkSampler {
    private var last: (down: UInt64, up: UInt64, time: TimeInterval)?
    public init() {}

    /// 只统计物理接口，避免 VPN/TUN 重复计数
    static func isPhysical(_ name: String) -> Bool {
        name.hasPrefix("en") || name.hasPrefix("pdp_ip")
    }

    public func sample() -> NetworkSnapshot {
        var snap = NetworkSnapshot()
        let (down, up) = Self.readCounters()
        snap.totalDown = down; snap.totalUp = up
        let now = ProcessInfo.processInfo.systemUptime
        if let last, now > last.time, down >= last.down, up >= last.up {
            snap.downPerSec = Double(down - last.down) / (now - last.time)
            snap.upPerSec = Double(up - last.up) / (now - last.time)
        }
        last = (down, up, now)
        return snap
    }

    static func readCounters() -> (UInt64, UInt64) {
        var mib: [Int32] = [CTL_NET, PF_ROUTE, 0, 0, NET_RT_IFLIST2, 0]
        var len = 0
        guard sysctl(&mib, 6, nil, &len, nil, 0) == 0, len > 0 else { return (0, 0) }
        var buf = [UInt8](repeating: 0, count: len)
        guard sysctl(&mib, 6, &buf, &len, nil, 0) == 0 else { return (0, 0) }
        var down: UInt64 = 0, up: UInt64 = 0
        var nameBuf = [CChar](repeating: 0, count: Int(IF_NAMESIZE))
        buf.withUnsafeBytes { raw in
            var offset = 0
            while offset + MemoryLayout<if_msghdr>.size <= len {
                let hdr = raw.loadUnaligned(fromByteOffset: offset, as: if_msghdr.self)
                guard hdr.ifm_msglen > 0 else { break }
                if Int32(hdr.ifm_type) == RTM_IFINFO2, offset + MemoryLayout<if_msghdr2>.size <= len {
                    let h2 = raw.loadUnaligned(fromByteOffset: offset, as: if_msghdr2.self)
                    if if_indextoname(UInt32(h2.ifm_index), &nameBuf) != nil,
                       isPhysical(String(cString: nameBuf)) {
                        down &+= h2.ifm_data.ifi_ibytes
                        up &+= h2.ifm_data.ifi_obytes
                    }
                }
                offset += Int(hdr.ifm_msglen)
            }
        }
        return (down, up)
    }
}

// MARK: - GPU

public struct GPUSnapshot: Sendable, Equatable {
    public var device: Double = 0     // 0...1
    public var renderer: Double = 0
    public var tiler: Double = 0
    public var memoryInUse: Double = 0
    public var name: String = DeviceInfo.chipName
    public init() {}
}

/// GPU：IOAccelerator.PerformanceStatistics
public enum GPUSampler {
    public static func sample() -> GPUSnapshot {
        var snap = GPUSnapshot()
        IOReg.forEach(matching: "IOAccelerator") { service in
            guard let props = IOReg.properties(service),
                  let perf = props["PerformanceStatistics"] as? [String: Any] else { return }
            func pct(_ k: String) -> Double { ((perf[k] as? NSNumber)?.doubleValue ?? 0) / 100 }
            snap.device = max(snap.device, pct("Device Utilization %"))
            snap.renderer = max(snap.renderer, pct("Renderer Utilization %"))
            snap.tiler = max(snap.tiler, pct("Tiler Utilization %"))
            snap.memoryInUse += (perf["In use system memory"] as? NSNumber)?.doubleValue ?? 0
        }
        return snap
    }
}
