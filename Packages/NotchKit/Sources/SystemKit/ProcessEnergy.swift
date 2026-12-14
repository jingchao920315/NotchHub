import Foundation
import Darwin

// MARK: - 「电老虎」排行：proc_pid_rusage CPU 时间 60 秒滑动窗口

public struct ProcessUsage: Sendable, Equatable, Identifiable {
    public var id: String { name }
    public var pid: pid_t              // 主进程（占用最高者）
    public var pids: [pid_t] = []      // 同一应用的全部进程（E6 结束进程用）
    public var name: String
    public var path: String = ""       // .app 路径或可执行文件路径（取图标用）
    public var cpuPercent: Double      // 单核百分比口径（与活动监视器一致，可 >100）
    public var energyScore: Double     // CPU + 计费能耗综合分

    public init(pid: pid_t, pids: [pid_t] = [], name: String, path: String = "", cpuPercent: Double, energyScore: Double) {
        self.pid = pid
        self.pids = pids
        self.name = name
        self.path = path
        self.cpuPercent = cpuPercent
        self.energyScore = energyScore
    }
}

/// 纯算法部分（可单测）：给定各时刻累计 CPU 纳秒，计算窗口内平均占用
public struct SlidingWindow {
    public let window: TimeInterval
    private var samples: [(time: TimeInterval, values: [pid_t: (cpu: UInt64, energy: UInt64)])] = []

    public init(window: TimeInterval = 60) { self.window = window }

    public mutating func add(time: TimeInterval, values: [pid_t: (cpu: UInt64, energy: UInt64)]) {
        samples.append((time, values))
        while let first = samples.first, time - first.time > window, samples.count > 2 { samples.removeFirst() }
    }

    /// 返回 pid -> (cpu 百分比, 能耗速率 nJ/s)
    public func rates() -> [pid_t: (cpu: Double, energy: Double)] {
        guard let first = samples.first, let last = samples.last, last.time > first.time else { return [:] }
        let dt = last.time - first.time
        var result: [pid_t: (Double, Double)] = [:]
        for (pid, now) in last.values {
            guard let old = first.values[pid], now.cpu >= old.cpu else { continue }
            let cpu = Double(now.cpu - old.cpu) / 1e9 / dt * 100
            let energy = now.energy >= old.energy ? Double(now.energy - old.energy) / dt : 0
            result[pid] = (cpu, energy)
        }
        return result
    }
}

public final class ProcessEnergySampler {
    private var window = SlidingWindow(window: 60)
    private let timebase: Double = {
        var tb = mach_timebase_info_data_t()
        mach_timebase_info(&tb)
        return Double(tb.numer) / Double(tb.denom)
    }()

    public init() {}

    public func sample(limit: Int = 8) -> [ProcessUsage] {
        let count = proc_listallpids(nil, 0)
        guard count > 0 else { return [] }
        var pids = [pid_t](repeating: 0, count: Int(count) * 2)
        let n = proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.size))
        var values: [pid_t: (UInt64, UInt64)] = [:]
        for pid in pids.prefix(Int(max(0, n))) where pid > 0 {
            var info = rusage_info_v4()
            let ok = withUnsafeMutablePointer(to: &info) {
                $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
                    proc_pid_rusage(pid, RUSAGE_INFO_V4, $0)
                }
            }
            guard ok == 0 else { continue }
            // Apple Silicon 上 ri_user_time 为 mach tick，需要乘以 timebase 转纳秒
            let cpuNs = UInt64(Double(info.ri_user_time &+ info.ri_system_time) * timebase)
            values[pid] = (cpuNs, info.ri_billed_energy)
        }
        window.add(time: ProcessInfo.processInfo.systemUptime, values: values)
        let rates = window.rates()
        let maxEnergy = max(1, rates.values.map(\.energy).max() ?? 1)
        // 按应用合并（如 Chrome/Electron 的多个 Helper 进程）
        var grouped: [String: (usage: ProcessUsage, topCpu: Double)] = [:]
        for (pid, r) in rates {
            let (name, path) = Self.identity(of: pid)
            // 综合分：CPU 百分比为主，计费能耗（含 GPU/ANE）归一化后加权
            let score = r.cpu * 0.7 + (r.energy / maxEnergy * 100) * 0.3
            if var g = grouped[name] {
                if r.cpu > g.topCpu { g.usage.pid = pid; g.topCpu = r.cpu }
                g.usage.pids.append(pid); g.usage.cpuPercent += r.cpu; g.usage.energyScore += score
                grouped[name] = g
            } else {
                let u = ProcessUsage(pid: pid, pids: [pid], name: name, path: path, cpuPercent: r.cpu, energyScore: score)
                grouped[name] = (u, r.cpu)
            }
        }
        return grouped.values
            .map(\.usage)
            .filter { $0.energyScore > 0.05 }
            .sorted { $0.energyScore > $1.energyScore }
            .prefix(limit)
            .map { $0 }
    }

    /// 结束或强制结束进程组（E6），跳过系统关键进程和自身
    public static func terminate(pids: [pid_t], force: Bool = false) {
        let selfPid = getpid()
        let sig = force ? SIGKILL : SIGTERM
        for pid in pids where pid > 1 && pid != selfPid {
            Darwin.kill(pid, sig)
        }
    }

    /// 返回（展示名, 路径）：.app 内的进程归入最外层 App
    static func identity(of pid: pid_t) -> (String, String) {
        var buf = [CChar](repeating: 0, count: 4096)
        if proc_pidpath(pid, &buf, UInt32(buf.count)) > 0 {
            let path = String(cString: buf)
            if let r = path.range(of: ".app/") {
                let app = String(path[..<r.lowerBound]) + ".app"
                return (((app as NSString).lastPathComponent as NSString).deletingPathExtension, app)
            }
            return ((path as NSString).lastPathComponent, path)
        }
        return (name(of: pid), "")
    }

    static func name(of pid: pid_t) -> String {
        var buf = [CChar](repeating: 0, count: 1024)
        if proc_pidpath(pid, &buf, UInt32(buf.count)) > 0 {
            let path = String(cString: buf)
            // 取 .app 包名，否则取可执行文件名
            if let r = path.range(of: ".app/") {
                return (String(path[..<r.lowerBound]) as NSString).lastPathComponent
            }
            return (path as NSString).lastPathComponent
        }
        var nameBuf = [CChar](repeating: 0, count: 256)
        proc_name(pid, &nameBuf, UInt32(nameBuf.count))
        return String(cString: nameBuf)
    }
}
