import Foundation
import CoreAudio
import AudioToolbox

// MARK: - 音频（CoreAudio，事件监听 + 读写音量）

public struct AudioDeviceInfo: Sendable, Equatable {
    public var id: AudioDeviceID = 0
    public var name: String = ""
    public var volume: Double = 0     // 0...1
    public var muted = false
    public var isBluetooth = false
    public var isBuiltIn = false
    public init() {}
}

public struct AudioSnapshot: Sendable, Equatable {
    public var output = AudioDeviceInfo()
    public var input = AudioDeviceInfo()
    public init() {}
}

public final class AudioController: @unchecked Sendable {
    public static let shared = AudioController()
    private var onChange: (@Sendable () -> Void)?
    private var listenedDevices: Set<AudioDeviceID> = []
    private var isListening = false
    private let queue = DispatchQueue(label: "notchhub.audio")

    public func snapshot() -> AudioSnapshot {
        var s = AudioSnapshot()
        if let out = Self.defaultDevice(input: false) { s.output = Self.info(out, input: false) }
        if let inp = Self.defaultDevice(input: true) { s.input = Self.info(inp, input: true) }
        return s
    }

    /// 监听默认设备与音量变化
    public func startListening(_ handler: @escaping @Sendable () -> Void) {
        queue.async { [weak self] in
            guard let self else { return }
            self.onChange = handler
            if !self.isListening {
                self.isListening = true
                let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
                    self?.rebindDeviceListenersOnQueue()
                    self?.notifyChangeOnQueue()
                }
                for selector in [kAudioHardwarePropertyDefaultOutputDevice, kAudioHardwarePropertyDefaultInputDevice] {
                    var addr = AudioObjectPropertyAddress(
                        mSelector: selector,
                        mScope: kAudioObjectPropertyScopeGlobal,
                        mElement: kAudioObjectPropertyElementMain
                    )
                    AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &addr, self.queue, block)
                }
            }
            self.rebindDeviceListenersOnQueue()
        }
    }

    private func notifyChangeOnQueue() {
        guard let handler = onChange else { return }
        DispatchQueue.main.async {
            handler()
        }
    }

    private func rebindDeviceListenersOnQueue() {
        for (input, dev) in [(false, Self.defaultDevice(input: false)), (true, Self.defaultDevice(input: true))] {
            guard let dev, !listenedDevices.contains(dev) else { continue }
            listenedDevices.insert(dev)
            let scope = input ? kAudioDevicePropertyScopeInput : kAudioDevicePropertyScopeOutput
            for sel in [kAudioHardwareServiceDeviceProperty_VirtualMainVolume, kAudioDevicePropertyMute] {
                var addr = AudioObjectPropertyAddress(mSelector: sel, mScope: scope, mElement: kAudioObjectPropertyElementMain)
                guard AudioObjectHasProperty(dev, &addr) else { continue }
                AudioObjectAddPropertyListenerBlock(dev, &addr, queue) { [weak self] _, _ in
                    self?.notifyChangeOnQueue()
                }
            }
        }
    }

    public func setVolume(_ value: Double, input: Bool) {
        guard let dev = Self.defaultDevice(input: input) else { return }
        var v = Float32(min(1, max(0, value)))
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: input ? kAudioDevicePropertyScopeInput : kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        guard AudioObjectHasProperty(dev, &addr) else { return }
        var settable = DarwinBoolean(false)
        guard AudioObjectIsPropertySettable(dev, &addr, &settable) == noErr, settable.boolValue else { return }
        AudioObjectSetPropertyData(dev, &addr, 0, nil, UInt32(MemoryLayout<Float32>.size), &v)
        if !input, v > 0 { setMute(false, input: false) }
    }

    public func setMute(_ muted: Bool, input: Bool) {
        guard let dev = Self.defaultDevice(input: input) else { return }
        var m: UInt32 = muted ? 1 : 0
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: input ? kAudioDevicePropertyScopeInput : kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        guard AudioObjectHasProperty(dev, &addr) else { return }
        var settable = DarwinBoolean(false)
        guard AudioObjectIsPropertySettable(dev, &addr, &settable) == noErr, settable.boolValue else { return }
        AudioObjectSetPropertyData(dev, &addr, 0, nil, UInt32(MemoryLayout<UInt32>.size), &m)
    }

    // MARK: 读取

    static func defaultDevice(input: Bool) -> AudioDeviceID? {
        var id = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var addr = AudioObjectPropertyAddress(
            mSelector: input ? kAudioHardwarePropertyDefaultInputDevice : kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &id) == noErr,
              id != 0 else { return nil }
        return id
    }

    static func info(_ dev: AudioDeviceID, input: Bool) -> AudioDeviceInfo {
        var info = AudioDeviceInfo()
        info.id = dev
        let scope = input ? kAudioDevicePropertyScopeInput : kAudioDevicePropertyScopeOutput
        var name: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        var addr = AudioObjectPropertyAddress(mSelector: kAudioObjectPropertyName, mScope: kAudioObjectPropertyScopeGlobal,
                                              mElement: kAudioObjectPropertyElementMain)
        if AudioObjectGetPropertyData(dev, &addr, 0, nil, &size, &name) == noErr, let n = name?.takeRetainedValue() {
            info.name = n as String
        }
        var vol = Float32(0)
        size = UInt32(MemoryLayout<Float32>.size)
        addr = AudioObjectPropertyAddress(mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
                                          mScope: scope, mElement: kAudioObjectPropertyElementMain)
        if AudioObjectGetPropertyData(dev, &addr, 0, nil, &size, &vol) == noErr { info.volume = Double(vol) }
        var mute = UInt32(0)
        size = UInt32(MemoryLayout<UInt32>.size)
        addr = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyMute, mScope: scope, mElement: kAudioObjectPropertyElementMain)
        if AudioObjectGetPropertyData(dev, &addr, 0, nil, &size, &mute) == noErr { info.muted = mute != 0 }
        var transport = UInt32(0)
        size = UInt32(MemoryLayout<UInt32>.size)
        addr = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyTransportType, mScope: kAudioObjectPropertyScopeGlobal,
                                          mElement: kAudioObjectPropertyElementMain)
        if AudioObjectGetPropertyData(dev, &addr, 0, nil, &size, &transport) == noErr {
            info.isBluetooth = transport == kAudioDeviceTransportTypeBluetooth || transport == kAudioDeviceTransportTypeBluetoothLE
            info.isBuiltIn = transport == kAudioDeviceTransportTypeBuiltIn
        }
        return info
    }
}
