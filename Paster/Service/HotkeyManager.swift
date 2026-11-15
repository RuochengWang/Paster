import AppKit
import Carbon

@MainActor
final class HotkeyManager {
    static let shared = HotkeyManager()
    private nonisolated static let eventSignature: OSType = 0x50535452

    private var hotkey: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private var registeredShortcut: KeyboardShortcut?
    private var isSuspended = false

    private(set) var lastRegistrationError: String?
    var onHotkeyPressed: (() -> Void)?

    private init() {}

    func register(modifierFlags: NSEvent.ModifierFlags, keyCode: UInt16) throws {
        try register(KeyboardShortcut(keyCode: keyCode, modifierFlags: modifierFlags))
    }

    func register(_ shortcut: KeyboardShortcut) throws {
        guard shortcut.isConfigured else {
            unregister()
            return
        }
        if registeredShortcut == shortcut, hotkey != nil, !isSuspended { return }
        try installHandler()

        var candidate: EventHotKeyRef?
        let identifier = EventHotKeyID(signature: Self.eventSignature, id: 1)
        let status = RegisterEventHotKey(UInt32(shortcut.keyCode), shortcut.carbonModifiers, identifier, GetApplicationEventTarget(), OptionBits(kEventHotKeyExclusive), &candidate)
        guard status == noErr, let candidate else {
            throw registrationError(status)
        }

        if let hotkey { UnregisterEventHotKey(hotkey) }
        hotkey = candidate
        registeredShortcut = shortcut
        isSuspended = false
        lastRegistrationError = nil
    }

    func suspend() {
        isSuspended = true
        if let hotkey { UnregisterEventHotKey(hotkey) }
        hotkey = nil
    }

    func resume() throws {
        guard isSuspended else { return }
        guard let registeredShortcut else {
            isSuspended = false
            return
        }
        try register(registeredShortcut)
    }

    func unregister() {
        if let hotkey { UnregisterEventHotKey(hotkey) }
        if let handler { RemoveEventHandler(handler) }
        hotkey = nil
        handler = nil
        registeredShortcut = nil
        isSuspended = false
        lastRegistrationError = nil
    }

    private func installHandler() throws {
        guard handler == nil else { return }
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let status = InstallEventHandler(GetApplicationEventTarget(), { _, event, context in
            guard let event, let context else { return OSStatus(eventNotHandledErr) }
            var identifier = EventHotKeyID()
            let result = GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &identifier)
            guard result == noErr, identifier.signature == HotkeyManager.eventSignature, identifier.id == 1 else {
                return OSStatus(eventNotHandledErr)
            }
            let manager = Unmanaged<HotkeyManager>.fromOpaque(context).takeUnretainedValue()
            DispatchQueue.main.async {
                if !manager.isSuspended, manager.hotkey != nil { manager.onHotkeyPressed?() }
            }
            return noErr
        }, 1, &type, Unmanaged.passUnretained(self).toOpaque(), &handler)
        guard status == noErr else { throw registrationError(status) }
    }

    private func registrationError(_ status: OSStatus) -> NSError {
        let message = status == eventHotKeyExistsErr
            ? "This shortcut is already in use. Please choose another combination."
            : "macOS could not register this shortcut. Please choose another combination."
        lastRegistrationError = message
        return NSError(domain: "com.paster.hotkey", code: Int(status), userInfo: [NSLocalizedDescriptionKey: message])
    }
}
