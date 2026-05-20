import AppKit

final class HotkeyManager {
    static let shared = HotkeyManager()

    private var globalMonitor: Any?
    private var localMonitor: Any?
    private var hotkeyKeyCode: UInt16 = 0
    private var hotkeyModifiers: NSEvent.ModifierFlags = []

    var onHotkeyPressed: (() -> Void)?

    private init() {}

    func register(modifierFlags: NSEvent.ModifierFlags, keyCode: UInt16) {
        unregister()

        guard keyCode != 0, !modifierFlags.isEmpty else { return }

        hotkeyKeyCode = keyCode
        hotkeyModifiers = modifierFlags

        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self else { return }
            let mods = event.modifierFlags.intersection([.command, .option, .control, .shift])
            if event.keyCode == self.hotkeyKeyCode && mods == self.hotkeyModifiers {
                DispatchQueue.main.async {
                    self.onHotkeyPressed?()
                }
            }
        }

        if globalMonitor == nil {
            promptAccessibilityPermission()
        }

        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self else { return event }
            let mods = event.modifierFlags.intersection([.command, .option, .control, .shift])
            if event.keyCode == self.hotkeyKeyCode && mods == self.hotkeyModifiers {
                self.onHotkeyPressed?()
                return nil
            }
            return event
        }
    }

    private func promptAccessibilityPermission() {
        let alert = NSAlert()
        alert.messageText = "Accessibility Permission Required"
        alert.informativeText = "Paster needs Accessibility permission to use the global keyboard shortcut. Please enable Paster in System Settings → Privacy & Security → Accessibility."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Open System Settings")
        alert.addButton(withTitle: "Later")
        if alert.runModal() == .alertFirstButtonReturn {
            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
        }
    }

    func unregister() {
        if let monitor = globalMonitor {
            NSEvent.removeMonitor(monitor)
            globalMonitor = nil
        }
        if let monitor = localMonitor {
            NSEvent.removeMonitor(monitor)
            localMonitor = nil
        }
        hotkeyKeyCode = 0
        hotkeyModifiers = []
    }
}
