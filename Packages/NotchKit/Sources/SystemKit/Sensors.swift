import Foundation
import IOKit

// MARK: - 温度传感器（Apple Silicon：IOHIDEventSystemClient 私有接口，dlsym 动态解析）

public struct SensorSnapshot: Sendable, Equatable {
    public var cpuTemp: Double?   // °C
    public var gpuTemp: Double?
    public var batteryTemp: Double?
    public var ssdTemp: Double?
    public var all: [String: Double] = [:]
    public init() {}
}

public final class SensorSampler {
    private typealias CreateFn = @convention(c) (CFAllocator?) -> Unmanaged<AnyObject>?
    private typealias SetMatchingFn = @convention(c) (AnyObject, CFDictionary) -> Int32
    private typealias CopyServicesFn = @convention(c) (AnyObject) -> Unmanaged<CFArray>?
    private typealias CopyPropertyFn = @convention(c) (AnyObject, CFString) -> Unmanaged<CFTypeRef>?
    private typealias CopyEventFn = @convention(c) (AnyObject, Int64, Int32, Int64) -> Unmanaged<AnyObject>?
    private typealias GetFloatFn = @convention(c) (AnyObject, Int32) -> Double

    private let create = PrivateSymbol.load("IOHIDEventSystemClientCreate", as: CreateFn.self)
    private let setMatching = PrivateSymbol.load("IOHIDEventSystemClientSetMatching", as: SetMatchingFn.self)
    private let copyServices = PrivateSymbol.load("IOHIDEventSystemClientCopyServices", as: CopyServicesFn.self)
    private let copyProperty = PrivateSymbol.load("IOHIDServiceClientCopyProperty", as: CopyPropertyFn.self)
    private let copyEvent = PrivateSymbol.load("IOHIDServiceClientCopyEvent", as: CopyEventFn.self)
    private let getFloat = PrivateSymbol.load("IOHIDEventGetFloatValue", as: GetFloatFn.self)

    private var client: AnyObject?
    private static let temperatureEvent: Int64 = 15   // kIOHIDEventTypeTemperature

    public init() {
        guard let create, let setMatching else { return }
        guard let c = create(kCFAllocatorDefault)?.takeRetainedValue() else { return }
        // PrimaryUsagePage 0xff00 / PrimaryUsage 5 = 温度传感器
        let match = ["PrimaryUsagePage": 0xff00, "PrimaryUsage": 5] as CFDictionary
        _ = setMatching(c, match)
        client = c
    }

    public var isSupported: Bool { client != nil && copyEvent != nil }

    public func sample() -> SensorSnapshot {
        var snap = SensorSnapshot()
        guard let client, let copyServices, let copyProperty, let copyEvent, let getFloat,
              let services = copyServices(client)?.takeRetainedValue() as? [AnyObject] else { return snap }
        for service in services {
            guard let name = copyProperty(service, "Product" as CFString)?.takeRetainedValue() as? String,
                  let event = copyEvent(service, Self.temperatureEvent, 0, 0)?.takeRetainedValue() else { continue }
            let value = getFloat(event, Int32(Self.temperatureEvent << 16))
            if value > 0, value < 130 { snap.all[name] = value }
        }
        snap.cpuTemp = Self.average(snap.all, where: { $0.contains("tdie") || $0.contains("pACC") || $0.contains("eACC") })
        snap.gpuTemp = Self.average(snap.all, where: { $0.localizedCaseInsensitiveContains("GPU") })
        snap.batteryTemp = Self.average(snap.all, where: { $0.localizedCaseInsensitiveContains("battery") || $0.contains("gas gauge") })
        if snap.cpuTemp == nil { snap.cpuTemp = Self.average(snap.all, where: { $0.hasPrefix("PMU") }) }
        // M4 等芯片无独立 GPU 传感器：CPU/GPU 同属一颗 SoC 裸片，回退为 SoC 温度
        if snap.gpuTemp == nil { snap.gpuTemp = snap.cpuTemp }
        snap.ssdTemp = Self.average(snap.all, where: { $0.hasPrefix("NAND") })
        return snap
    }

    static func average(_ dict: [String: Double], where pred: (String) -> Bool) -> Double? {
        let v = dict.filter { pred($0.key) }.map(\.value)
        return v.isEmpty ? nil : v.reduce(0, +) / Double(v.count)
    }
}
