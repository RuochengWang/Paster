import SwiftUI
import AppKit

struct ShortcutRecorder: View {
    @Binding var keyCode: UInt16
    @Binding var modifierFlags: NSEvent.ModifierFlags

    @State private var isRecording = false
    @State private var localMonitor: Any?

    private let keyCodeMap: [UInt16: String] = [
        0: "A", 1: "S", 2: "D", 3: "F", 4: "H", 5: "G", 6: "Z", 7: "X",
        8: "C", 9: "V", 11: "B", 12: "Q", 13: "W", 14: "E", 15: "R",
        16: "Y", 17: "T", 31: "O", 32: "U", 34: "I", 35: "P",
        37: "L", 38: "J", 40: "K", 45: "N", 46: "M",
        122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6",
        98: "F7", 100: "F8", 101: "F9", 109: "F10", 103: "F11", 111: "F12",
        36: "Return", 48: "Tab", 49: "Space", 51: "Delete",
        53: "Escape", 117: "Delete", 115: "Home", 119: "End",
        116: "Page Up", 121: "Page Down",
        123: "\u{2190}", 124: "\u{2192}", 125: "\u{2193}", 126: "\u{2191}",
        18: "1", 19: "2", 20: "3", 21: "4", 22: "5", 23: "6",
        24: "7", 25: "8", 26: "9", 27: "0", 28: "-", 29: "=",
        33: "[", 30: "]", 42: "\\", 41: ";", 39: "'",
        43: ",", 47: ".", 44: "/", 50: "`"
    ]

    var body: some View {
        HStack(spacing: 6) {
            Button {
                if isRecording {
                    stopRecording()
                } else {
                    startRecording()
                }
            } label: {
                Text(displayString)
                    .font(.body.monospaced())
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(isRecording ? Color.accentColor.opacity(0.1) : Color(.controlBackgroundColor))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(isRecording ? Color.accentColor : Color(.separatorColor).opacity(0.5), lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)

            if keyCode != 0 {
                Button {
                    clear()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                        .font(.callout)
                }
                .buttonStyle(.plain)
                .help("Clear shortcut")
            }
        }
        .onDisappear {
            cleanupMonitor()
            isRecording = false
        }
    }

    private var displayString: String {
        if isRecording { return "Type shortcut..." }
        if keyCode == 0 { return "Not Set" }
        return shortcutString
    }

    private var shortcutString: String {
        var parts: [String] = []
        if modifierFlags.contains(.command) { parts.append("\u{2318}") }
        if modifierFlags.contains(.option) { parts.append("\u{2325}") }
        if modifierFlags.contains(.control) { parts.append("\u{2303}") }
        if modifierFlags.contains(.shift) { parts.append("\u{21E7}") }
        if let char = keyCodeMap[keyCode] {
            parts.append(char)
        }
        return parts.joined()
    }

    private func startRecording() {
        cleanupMonitor()
        isRecording = true
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let mods = event.modifierFlags.intersection([.command, .option, .control, .shift])
            if mods.isEmpty && event.keyCode == 53 {
                self.isRecording = false
                self.cleanupMonitor()
                return nil
            }
            if !mods.isEmpty, let _ = self.keyCodeMap[event.keyCode] {
                self.keyCode = event.keyCode
                self.modifierFlags = mods
            }
            self.isRecording = false
            self.cleanupMonitor()
            return nil
        }
    }

    private func stopRecording() {
        isRecording = false
        cleanupMonitor()
    }

    private func clear() {
        keyCode = 0
        modifierFlags = []
    }

    private func cleanupMonitor() {
        if let monitor = localMonitor {
            NSEvent.removeMonitor(monitor)
            localMonitor = nil
        }
    }
}
