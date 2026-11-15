import AppKit
import Carbon

struct KeyboardShortcut: Equatable {
    var keyCode: UInt16 = 0
    var modifierFlags: NSEvent.ModifierFlags = []

    var normalizedModifiers: NSEvent.ModifierFlags {
        modifierFlags.intersection([.command, .option, .control, .shift])
    }

    var isConfigured: Bool { !normalizedModifiers.isEmpty }

    var carbonModifiers: UInt32 {
        var result: UInt32 = 0
        if normalizedModifiers.contains(.command) { result |= UInt32(cmdKey) }
        if normalizedModifiers.contains(.option) { result |= UInt32(optionKey) }
        if normalizedModifiers.contains(.control) { result |= UInt32(controlKey) }
        if normalizedModifiers.contains(.shift) { result |= UInt32(shiftKey) }
        return result
    }

    var displayString: String {
        guard isConfigured else { return "Not Set" }
        var parts: [String] = []
        if normalizedModifiers.contains(.control) { parts.append("⌃") }
        if normalizedModifiers.contains(.option) { parts.append("⌥") }
        if normalizedModifiers.contains(.shift) { parts.append("⇧") }
        if normalizedModifiers.contains(.command) { parts.append("⌘") }
        parts.append(Self.keyNames[keyCode] ?? "Key \(keyCode)")
        return parts.joined()
    }

    static let keyNames: [UInt16: String] = [
        0: "A", 1: "S", 2: "D", 3: "F", 4: "H", 5: "G", 6: "Z", 7: "X",
        8: "C", 9: "V", 11: "B", 12: "Q", 13: "W", 14: "E", 15: "R",
        16: "Y", 17: "T", 31: "O", 32: "U", 34: "I", 35: "P",
        37: "L", 38: "J", 40: "K", 45: "N", 46: "M",
        122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6",
        98: "F7", 100: "F8", 101: "F9", 109: "F10", 103: "F11", 111: "F12",
        36: "Return", 48: "Tab", 49: "Space", 51: "Delete", 53: "Escape",
        117: "Delete", 115: "Home", 119: "End", 116: "Page Up", 121: "Page Down",
        123: "←", 124: "→", 125: "↓", 126: "↑",
        18: "1", 19: "2", 20: "3", 21: "4", 22: "6", 23: "5",
        24: "=", 25: "9", 26: "7", 27: "-", 28: "8", 29: "0",
        33: "[", 30: "]", 42: "\\", 41: ";", 39: "'", 43: ",", 47: ".", 44: "/", 50: "`"
    ]
}
