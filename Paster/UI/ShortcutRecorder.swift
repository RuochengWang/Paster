import SwiftUI
import AppKit

struct ShortcutRecorder: View {
    @Binding var keyCode: UInt16
    @Binding var modifierFlags: NSEvent.ModifierFlags

    @State private var isRecording = false
    @State private var localMonitor: Any?
    @State private var registrationError: String?

    private var shortcut: KeyboardShortcut {
        KeyboardShortcut(keyCode: keyCode, modifierFlags: modifierFlags)
    }

    var body: some View {
        HStack(spacing: 6) {
            Button {
                if isRecording { stopRecording() } else { startRecording() }
            } label: {
                Text(isRecording ? "Type shortcut..." : shortcut.displayString)
                    .font(.body.monospaced())
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .foregroundStyle(isRecording ? AppTheme.accentForeground : Color.primary)
                    .pasterGlass(cornerRadius: 6)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(isRecording ? AppTheme.accentForeground : Color.clear, lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isRecording ? "Cancel shortcut recording" : "Record keyboard shortcut")

            if shortcut.isConfigured {
                Button {
                    stopRecording()
                    keyCode = 0
                    modifierFlags = []
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                        .font(.callout)
                }
                .buttonStyle(.plain)
                .help("Clear shortcut")
            }
        }
        .onDisappear { stopRecording() }
        .alert("Shortcut Unavailable", isPresented: Binding(
            get: { registrationError != nil },
            set: { if !$0 { registrationError = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(registrationError ?? "")
        }
    }

    private func startRecording() {
        stopRecording()
        HotkeyManager.shared.suspend()
        isRecording = true
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let modifiers = event.modifierFlags.intersection([.command, .option, .control, .shift])
            if modifiers.isEmpty, event.keyCode == 53 {
                stopRecording()
                return nil
            }
            guard !modifiers.isEmpty, KeyboardShortcut.keyNames[event.keyCode] != nil else {
                return nil
            }
            keyCode = event.keyCode
            modifierFlags = modifiers
            stopRecording()
            return nil
        }
    }

    private func stopRecording() {
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        localMonitor = nil
        isRecording = false
        do {
            try HotkeyManager.shared.resume()
        } catch {
            registrationError = error.localizedDescription
        }
    }
}
