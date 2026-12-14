import Foundation
import Darwin

// MARK: - 通用工具

enum Sysctl {
    static func int(_ name: String) -> Int? {
        var value: Int64 = 0
        var size = MemoryLayout<Int64>.size
        guard sysctlbyname(name, &value, &size, nil, 0) == 0 else { return nil }
        if size == 4 { return Int(Int32(truncatingIfNeeded: value)) }
        return Int(value)
    }

    static func string(_ name: String) -> String? {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buf = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &buf, &size, nil, 0) == 0 else { return nil }
        return String(cString: buf)
    }

    static var bootTime: Date? {
        var tv = timeval()
        var size = MemoryLayout<timeval>.size
        guard sysctlbyname("kern.boottime", &tv, &size, nil, 0) == 0 else { return nil }
        return Date(timeIntervalSince1970: TimeInterval(tv.tv_sec) + TimeInterval(tv.tv_usec) / 1_000_000)
    }
}

/// 设备信息
public enum DeviceInfo {
    public static var chipName: String { Sysctl.string("machdep.cpu.brand_string") ?? "Apple Silicon" }
    public static var modelIdentifier: String { Sysctl.string("hw.model") ?? "Mac" }
    public static var uptime: TimeInterval {
        guard let boot = Sysctl.bootTime else { return ProcessInfo.processInfo.systemUptime }
        return Date().timeIntervalSince(boot)
    }
}

/// 字节格式化（菜单栏紧凑格式）
public enum ByteFormat {
    /// 速率：如 "881 KB/s"、"2.0 MB/s"
    public static func rate(_ bytesPerSec: Double) -> (value: String, unit: String) {
        let units = ["B/s", "KB/s", "MB/s", "GB/s"]
        var v = max(0, bytesPerSec)
        var i = 0
        while v >= 1000, i < units.count - 1 { v /= 1024; i += 1 }
        let s = (v < 10 && i > 0) ? String(format: "%.1f", v) : String(format: "%.0f", v)
        return (s, units[i])
    }

    public static func rateString(_ bytesPerSec: Double) -> String {
        let r = rate(bytesPerSec); return "\(r.value) \(r.unit)"
    }

    /// 容量：如 "12GB"、"163GB"、"311 MB"
    public static func size(_ bytes: Double, spaced: Bool = false) -> String {
        let units = ["B", "KB", "MB", "GB", "TB"]
        var v = max(0, bytes)
        var i = 0
        while v >= 1000, i < units.count - 1 { v /= 1024; i += 1 }
        let s = (v < 10 && i > 0) ? String(format: "%.1f", v) : String(format: "%.0f", v)
        return spaced ? "\(s) \(units[i])" : "\(s)\(units[i])"
    }
}

/// 时长格式化
public enum TimeFormat {
    /// 紧凑格式（用于菜单栏和进度条右侧）：如 "2h13m"、"45m"、"3d5h"
    public static func compact(_ seconds: TimeInterval) -> String {
        let s = max(0, Int(seconds))
        let days = s / 86400
        let hours = (s % 86400) / 3600
        let mins = (s % 3600) / 60
        if days > 0 { return "\(days)d\(hours)h" }
        if hours > 0 { return String(format: "%dh%02dm", hours, mins) }
        return "\(max(1, mins))m"
    }

    /// 详细中文格式（用于电池和详情页）：如 "4 小时 51 分钟"、"7 天 12 小时 49 分钟"
    public static func chinese(_ seconds: TimeInterval) -> String {
        let s = max(0, Int(seconds))
        let days = s / 86400
        let hours = (s % 86400) / 3600
        let mins = (s % 3600) / 60
        if days > 0 { return "\(days) 天 \(hours) 小时 \(mins) 分钟" }
        if hours > 0 { return "\(hours) 小时 \(mins) 分钟" }
        return "\(max(1, mins)) 分钟"
    }
}

/// 动态加载私有符号：解析失败返回 nil，调用方必须降级
enum PrivateSymbol {
    static func load<T>(_ name: String, from path: String? = nil, as type: T.Type) -> T? {
        let handle: UnsafeMutableRawPointer?
        if let path { handle = dlopen(path, RTLD_LAZY) } else { handle = UnsafeMutableRawPointer(bitPattern: -2) } // RTLD_DEFAULT
        guard let sym = dlsym(handle, name) else { return nil }
        return unsafeBitCast(sym, to: type)
    }
}

/// 读取 IORegistry 条目全部属性
enum IOReg {
    static func properties(_ entry: io_registry_entry_t) -> [String: Any]? {
        var props: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(entry, &props, kCFAllocatorDefault, 0) == KERN_SUCCESS,
              let dict = props?.takeRetainedValue() as? [String: Any] else { return nil }
        return dict
    }

    /// 遍历匹配的服务
    static func forEach(matching className: String, _ body: (io_object_t) -> Void) {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching(className), &iterator) == KERN_SUCCESS else { return }
        defer { IOObjectRelease(iterator) }
        var service = IOIteratorNext(iterator)
        while service != 0 {
            body(service)
            IOObjectRelease(service)
            service = IOIteratorNext(iterator)
        }
    }
}

import IOKit
