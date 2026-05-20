import SwiftUI
import ServiceManagement

struct SettingsView: View {
    @EnvironmentObject var dataStore: DataStore
    @State private var excludedApps: [String] = []
    @State private var appSearchText = ""
    @State private var installedApps: [String] = []

    @AppStorage("com.paster.hotkeyKeyCode") private var hotkeyKeyCode: Int = 0
    @AppStorage("com.paster.hotkeyModifiers") private var hotkeyModifiers: Int = 0

    private var filteredApps: [String] {
        let trimmed = appSearchText.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return installedApps }
        return installedApps.filter { $0.localizedCaseInsensitiveContains(trimmed) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Settings")
                .font(.headline)
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 16)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {

                    // Retention
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Retention")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Picker("", selection: Binding(
                            get: { dataStore.retentionDays },
                            set: { dataStore.retentionDays = $0 }
                        )) {
                            ForEach(DataStore.RetentionDays.allCases, id: \.self) { option in
                                Text(option.label).tag(option)
                            }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .frame(width: 220)
                    }

                    Divider()

                    // Keyboard shortcut
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Keyboard Shortcut")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Text("Global shortcut to show/hide Paster")
                            .font(.caption)
                            .foregroundColor(Color(.secondaryLabelColor).opacity(0.7))

                        ShortcutRecorder(
                            keyCode: Binding(
                                get: { UInt16(hotkeyKeyCode) },
                                set: { hotkeyKeyCode = Int($0) }
                            ),
                            modifierFlags: Binding(
                                get: { NSEvent.ModifierFlags(rawValue: UInt(hotkeyModifiers)) },
                                set: { hotkeyModifiers = Int($0.rawValue) }
                            )
                        )
                    }

                    Divider()

                    // Excluded apps
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Excluded Apps")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Text("Clipboard content from these apps will not be recorded")
                            .font(.caption)
                            .foregroundColor(Color(.secondaryLabelColor).opacity(0.7))

                        TextField("Search apps...", text: $appSearchText)
                            .textFieldStyle(.roundedBorder)

                        List(filteredApps, id: \.self) { app in
                            Button {
                                if excludedApps.contains(app) {
                                    excludedApps.removeAll { $0 == app }
                                } else {
                                    excludedApps.append(app)
                                }
                            } label: {
                                HStack {
                                    Image(systemName: excludedApps.contains(app) ? "checkmark.square.fill" : "square")
                                        .foregroundColor(excludedApps.contains(app) ? .accentColor : .secondary)
                                    Text(app)
                                        .foregroundColor(.primary)
                                    Spacer()
                                }
                            }
                            .buttonStyle(.plain)
                        }
                        .listStyle(.plain)
                        .frame(height: 180)
                    }

                    Divider()

                    // Auto start
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Launch at Login")
                                    .font(.subheadline)
                                Text("Automatically start Paster when you log in")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { SMAppService.mainApp.status == .enabled },
                                set: { enabled in
                                    if enabled {
                                        try? SMAppService.mainApp.register()
                                    } else {
                                        try? SMAppService.mainApp.unregister()
                                    }
                                }
                            ))
                            .toggleStyle(.switch)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            }

            Divider()

            HStack {
                Button("Cancel") {
                    NSApp.keyWindow?.close()
                }

                Spacer()

                Button("Reset to Defaults") {
                    resetToDefaults()
                }
                .font(.caption)

                Button("Done") {
                    saveAndClose()
                }
                .keyboardShortcut(.return)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .frame(width: 420, height: 520)
        .onAppear {
            excludedApps = UserDefaults.standard.stringArray(forKey: "com.paster.excludedApps") ?? []
            installedApps = getInstalledApps()
        }
    }

    private func getInstalledApps() -> [String] {
        var apps = Set<String>()
        let searchPaths = [
            "/Applications",
            "/System/Applications",
            ("~/Applications" as NSString).expandingTildeInPath
        ]
        let fm = FileManager.default
        for path in searchPaths {
            guard let contents = try? fm.contentsOfDirectory(atPath: path) else { continue }
            for item in contents where item.hasSuffix(".app") {
                apps.insert((item as NSString).deletingPathExtension)
            }
        }
        return Array(apps).sorted()
    }

    private func saveExcludedApps() {
        UserDefaults.standard.set(excludedApps, forKey: "com.paster.excludedApps")
    }

    private func saveAndClose() {
        saveExcludedApps()
        let keyCode = UInt16(hotkeyKeyCode)
        let modifiers = NSEvent.ModifierFlags(rawValue: UInt(hotkeyModifiers))
        NSApp.keyWindow?.close()
        DispatchQueue.main.async {
            HotkeyManager.shared.register(modifierFlags: modifiers, keyCode: keyCode)
        }
    }

    private func resetToDefaults() {
        dataStore.retentionDays = .three
        excludedApps = []
        hotkeyKeyCode = 0
        hotkeyModifiers = 0
        DispatchQueue.main.async {
            HotkeyManager.shared.unregister()
        }
    }
}
