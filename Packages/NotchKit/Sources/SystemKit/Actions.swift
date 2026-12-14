import Foundation
import IOKit.pwr_mgt
import ObjectiveC

// MARK: - 快捷操作

public enum QuickActionID: String, Codable, CaseIterable, Sendable, Identifiable {
    case keepDisplayAwake, keepSystemAwake, lidNoSleep, lowPowerMode, highPowerMode
    case darkMode, nightShift, lockScreen, screenSaver
    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .keepDisplayAwake: "屏幕常亮"
        case .keepSystemAwake: "保持唤醒"
        case .lidNoSleep: "合盖不睡"
        case .lowPowerMode: "低电量模式"
        case .highPowerMode: "高电量模式"
        case .darkMode: "深色模式"
        case .nightShift: "夜览"
        case .lockScreen: "锁屏"
        case .screenSaver: "屏幕保护"
        }
    }

    public var symbol: String {
        switch self {
        case .keepDisplayAwake: "lightbulb.fill"
        case .keepSystemAwake: "display"
        case .lidNoSleep: "moon.zzz.fill"
        case .lowPowerMode: "leaf.fill"
        case .highPowerMode: "bolt.batteryblock.fill"
        case .darkMode: "circle.lefthalf.filled"
        case .nightShift: "sun.haze.fill"
        case .lockScreen: "lock.fill"
        case .screenSaver: "sparkles.tv"
        }
    }

    /// 是否是一次性动作（无开/关状态）
    public var isMomentary: Bool { self == .lockScreen || self == .screenSaver }
}

public enum ActionError: LocalizedError {
    case unsupported, cancelled, failed(String)
    public var errorDescription: String? {
        switch self {
        case .unsupported: "当前系统不支持该操作"
        case .cancelled: "已取消授权"
        case .failed(let m): m
        }
    }
}

/// 电源断言（屏幕常亮 / 保持系统唤醒）
public final class PowerAssertion {
    private var id: IOPMAssertionID = 0
    private let type: String
    public private(set) var expiresAt: Date?
    private var timer: DispatchSourceTimer?

    public init(type: String) { self.type = type }
    public static func display() -> PowerAssertion { PowerAssertion(type: "PreventUserIdleDisplaySleep") }
    public static func system() -> PowerAssertion { PowerAssertion(type: "PreventUserIdleSystemSleep") }

    public var isActive: Bool { id != 0 }

    /// duration = nil 表示一直保持（E5 定时常亮）
    public func enable(duration: TimeInterval? = nil, onExpire: (@Sendable () -> Void)? = nil) {
        if id == 0 {
            IOPMAssertionCreateWithName(type as CFString, IOPMAssertionLevel(kIOPMAssertionLevelOn),
                                        "NotchHub" as CFString, &id)
        }
        timer?.cancel(); timer = nil; expiresAt = nil
        if let duration {
            expiresAt = Date().addingTimeInterval(duration)
            let t = DispatchSource.makeTimerSource(queue: .main)
            t.schedule(deadline: .now() + duration)
            t.setEventHandler { [weak self] in self?.disable(); onExpire?() }
            t.resume()
            timer = t
        }
    }

    public func disable() {
        timer?.cancel(); timer = nil; expiresAt = nil
        if id != 0 { IOPMAssertionRelease(id); id = 0 }
    }
}

public enum SystemActions {
    // MARK: 需要管理员权限的 pmset（MVP：系统授权弹窗；后续替换为 SMAppService helper）

    public static func privilegedPmset(_ args: String) throws {
        let script = "do shell script \"/usr/bin/pmset \(args)\" with administrator privileges"
        var error: NSDictionary?
        NSAppleScript(source: script)?.executeAndReturnError(&error)
        if let error {
            let code = error[NSAppleScript.errorNumber] as? Int ?? 0
            throw code == -128 ? ActionError.cancelled : ActionError.failed(error[NSAppleScript.errorMessage] as? String ?? "pmset 失败")
        }
    }

    public static var lidSleepDisabled: Bool {
        // pmset -g 中 SleepDisabled 1
        (Shell.run("/usr/bin/pmset", ["-g"]) ?? "").contains("SleepDisabled\t\t1") ||
        (Shell.run("/usr/bin/pmset", ["-g"]) ?? "").range(of: #"SleepDisabled\s+1"#, options: .regularExpression) != nil
    }

    public static func setLidSleepDisabled(_ on: Bool) throws { try privilegedPmset("-a disablesleep \(on ? 1 : 0)") }
    public static func setLowPowerMode(_ on: Bool) throws { try privilegedPmset("-a lowpowermode \(on ? 1 : 0)") }
    public static func setHighPowerMode(_ on: Bool) throws { try privilegedPmset("-a powermode \(on ? 2 : 0)") }

    // MARK: 深色模式（自动化权限）

    public static var isDarkMode: Bool {
        UserDefaults.standard.persistentDomain(forName: UserDefaults.globalDomain)?["AppleInterfaceStyle"] as? String == "Dark"
    }

    public static func setDarkMode(_ on: Bool) throws {
        let src = "tell application \"System Events\" to tell appearance preferences to set dark mode to \(on)"
        var error: NSDictionary?
        NSAppleScript(source: src)?.executeAndReturnError(&error)
        if let error { throw ActionError.failed(error[NSAppleScript.errorMessage] as? String ?? "需要在「隐私与安全性 → 自动化」中允许") }
    }

    // MARK: 夜览（CoreBrightness 私有类 CBBlueLightClient）

    private static let blueLightClient: NSObject? = {
        _ = dlopen("/System/Library/PrivateFrameworks/CoreBrightness.framework/CoreBrightness", RTLD_LAZY)
        guard let cls = NSClassFromString("CBBlueLightClient") as? NSObject.Type else { return nil }
        return cls.init()
    }()

    public static var nightShiftSupported: Bool { blueLightClient != nil }

    public static var isNightShiftOn: Bool {
        guard let client = blueLightClient else { return false }
        let sel = NSSelectorFromString("getBlueLightStatus:")
        guard let m = class_getInstanceMethod(type(of: client), sel) else { return false }
        typealias Fn = @convention(c) (AnyObject, Selector, UnsafeMutableRawPointer) -> Bool
        let fn = unsafeBitCast(method_getImplementation(m), to: Fn.self)
        let buf = UnsafeMutableRawPointer.allocate(byteCount: 64, alignment: 8)
        defer { buf.deallocate() }
        memset(buf, 0, 64)
        guard fn(client, sel, buf) else { return false }
        return buf.load(fromByteOffset: 1, as: UInt8.self) != 0   // struct { BOOL active; BOOL enabled; ... }
    }

    public static func setNightShift(_ on: Bool) throws {
        guard let client = blueLightClient else { throw ActionError.unsupported }
        let sel = NSSelectorFromString("setEnabled:")
        guard let m = class_getInstanceMethod(type(of: client), sel) else { throw ActionError.unsupported }
        typealias Fn = @convention(c) (AnyObject, Selector, Bool) -> Bool
        _ = unsafeBitCast(method_getImplementation(m), to: Fn.self)(client, sel, on)
    }

    // MARK: 锁屏 / 屏保

    public static func lockScreen() throws {
        typealias Fn = @convention(c) () -> Void
        if let fn = PrivateSymbol.load("SACLockScreenImmediate",
                                       from: "/System/Library/PrivateFrameworks/login.framework/Versions/Current/login",
                                       as: Fn.self) {
            fn(); return
        }
        // 兜底：⌃⌘Q
        var error: NSDictionary?
        NSAppleScript(source: "tell application \"System Events\" to keystroke \"q\" using {control down, command down}")?
            .executeAndReturnError(&error)
        if error != nil { throw ActionError.unsupported }
    }

    public static func startScreenSaver() {
        Shell.run("/usr/bin/open", ["-a", "ScreenSaverEngine"])
    }
}
