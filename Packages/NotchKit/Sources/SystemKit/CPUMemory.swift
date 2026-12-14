import Foundation
import Darwin

// MARK: - CPU

public struct CPUSnapshot: Sendable, Equatable {
    public var total: Double = 0        // 0...1
    public var user: Double = 0
    public var system: Double = 0
    public var idle: Double = 1
    public var perCore: [Double] = []
    public var pCoreCount = 0
    public var eCoreCount = 0
    public var pUsage: Double = 0
    public var eUsage: Double = 0
    public var logicalCores = 0
    public init() {}
}

/// CPU 占用：host_processor_info 前后两次 tick 差值
public final class CPUSampler {
    private var previous: [[UInt64]] = []   // [core][user, system, idle, nice]
    private let pCount = Sysctl.int("hw.perflevel0.logicalcpu") ?? 0
    private let eCount = Sysctl.int("hw.perflevel1.logicalcpu") ?? 0

    public init() {}

    public func sample() -> CPUSnapshot {
        var snap = CPUSnapshot()
        let ticks = Self.readTicks()
        guard !ticks.isEmpty else { return snap }
        defer { previous = ticks }
        guard previous.count == ticks.count else {
            previous = ticks
            return snap
        }
        var sumUser = 0.0, sumSys = 0.0, sumIdle = 0.0, sumAll = 0.0
        var cores: [Double] = []
        for (now, old) in zip(ticks, previous) {
            let d = (0..<4).map { Double(now[$0] &- old[$0]) }
            let user = d[0] + d[3], sys = d[1], idle = d[2]
            let all = user + sys + idle
            sumUser += user; sumSys += sys; sumIdle += idle; sumAll += all
            cores.append(all > 0 ? (user + sys) / all : 0)
        }
        guard sumAll > 0 else { return snap }
        snap.user = sumUser / sumAll
        snap.system = sumSys / sumAll
        snap.idle = sumIdle / sumAll
        snap.total = snap.user + snap.system
        snap.perCore = cores
        snap.logicalCores = cores.count
        snap.eCoreCount = eCount
        snap.pCoreCount = pCount > 0 ? pCount : max(0, cores.count - eCount)
        // Apple Silicon：低编号为能效核（E），其后为性能核（P）
        if eCount > 0, eCount < cores.count {
            let e = cores.prefix(eCount), p = cores.dropFirst(eCount)
            snap.eUsage = e.reduce(0, +) / Double(e.count)
            snap.pUsage = p.reduce(0, +) / Double(p.count)
        } else {
            snap.pUsage = snap.total
        }
        return snap
    }

    static func readTicks() -> [[UInt64]] {
        var cpuCount: natural_t = 0
        var info: processor_info_array_t?
        var infoCount: mach_msg_type_number_t = 0
        guard host_processor_info(mach_host_self(), PROCESSOR_CPU_LOAD_INFO, &cpuCount, &info, &infoCount) == KERN_SUCCESS,
              let info else { return [] }
        defer {
            vm_deallocate(mach_task_self_, vm_address_t(bitPattern: info),
                          vm_size_t(infoCount) * vm_size_t(MemoryLayout<integer_t>.stride))
        }
        var result: [[UInt64]] = []
        for i in 0..<Int(cpuCount) {
            let base = Int(CPU_STATE_MAX) * i
            func v(_ s: Int32) -> UInt64 { UInt64(UInt32(bitPattern: info[base + Int(s)])) }
            result.append([v(CPU_STATE_USER), v(CPU_STATE_SYSTEM), v(CPU_STATE_IDLE), v(CPU_STATE_NICE)])
        }
        return result
    }
}

// MARK: - 内存

public struct MemorySnapshot: Sendable, Equatable {
    public enum Pressure: Int, Sendable { case normal = 1, warning = 2, critical = 4 }
    public var total: Double = 0
    public var used: Double = 0
    public var app: Double = 0
    public var wired: Double = 0
    public var compressed: Double = 0
    public var free: Double = 0
    public var pressure: Pressure = .normal
    public var usage: Double { total > 0 ? used / total : 0 }
    public init() {}
}

public enum MemorySampler {
    public static func sample() -> MemorySnapshot {
        var snap = MemorySnapshot()
        snap.total = Double(ProcessInfo.processInfo.physicalMemory)
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)
        let kr = withUnsafeMutablePointer(to: &stats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }
        guard kr == KERN_SUCCESS else { return snap }
        let page = Double(getpagesize())
        // 与「活动监视器」口径一致：App 内存 + 联动 + 压缩
        snap.app = Double(Int64(stats.internal_page_count) - Int64(stats.purgeable_count)) * page
        snap.wired = Double(stats.wire_count) * page
        snap.compressed = Double(stats.compressor_page_count) * page
        snap.used = min(snap.total, snap.app + snap.wired + snap.compressed)
        snap.free = max(0, snap.total - snap.used)
        if let level = Sysctl.int("kern.memorystatus_vm_pressure_level"),
           let p = MemorySnapshot.Pressure(rawValue: level) { snap.pressure = p }
        return snap
    }
}
