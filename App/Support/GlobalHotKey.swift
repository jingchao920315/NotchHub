import Carbon
import Foundation

// MARK: - 全局热键（E4，基于 Carbon RegisterEventHotKey，默认 ⌥⌘S）

@MainActor
public final class GlobalHotKeyManager {
    private var hotKeyRef: EventHotKeyRef?
    private var handlerRef: EventHandlerRef?
    private static var callback: (@MainActor () -> Void)?

    public init() {}

    public func register(enabled: Bool, handler: @escaping @MainActor () -> Void) {
        unregister()
        guard enabled else { return }
        Self.callback = handler

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, _, _ -> OSStatus in
                Task { @MainActor in
                    GlobalHotKeyManager.callback?()
                }
                return noErr
            },
            1,
            &eventType,
            nil,
            &handlerRef
        )

        // ⌥⌘S (kVK_ANSI_S = 1)
        let hotKeyID = EventHotKeyID(signature: 0x4E48_4B59, id: 1) // "NHKY"
        RegisterEventHotKey(
            UInt32(kVK_ANSI_S),
            UInt32(cmdKey | optionKey),
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
    }

    public func unregister() {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }
        if let handlerRef {
            RemoveEventHandler(handlerRef)
            self.handlerRef = nil
        }
        Self.callback = nil
    }
}
