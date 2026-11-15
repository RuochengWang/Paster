import SwiftUI
import ServiceManagement

struct SettingsView: View {
    @EnvironmentObject var dataStore: DataStore
    @State private var draft = AppPreferences()
    @State private var appSearchText = ""
    @State private var installedApps: [String] = []

    @State private var saveError: String?
    @State private var shortcutIssue: String?

    private var filteredApps: [String] {
        let trimmed = appSearchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return installedApps }
        return installedApps.filter { $0.localizedCaseInsensitiveContains(trimmed) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: "square.stack.3d.up.fill")
                    .font(.title2)
                    .foregroundStyle(AppTheme.accentForeground)
                    .frame(width: 44, height: 44)
                    .background(AppTheme.accentSoft, in: RoundedRectangle(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 3) {
                    Text("Paster")
                        .font(.title2.weight(.semibold))
                    Text("Clipboard preferences")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)
            .padding(.bottom, 16)

            ThinScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    settingsSection("History", systemImage: "clock.arrow.circlepath", footer: "Pinned items are always kept.") {
                        historySettings
                    }
                    settingsSection("Keyboard Shortcut", systemImage: "keyboard") {
                        shortcutSettings
                        if let shortcutIssue {
                            Text(shortcutIssue)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    settingsSection("Startup", systemImage: "power", footer: "Automatically start Paster when you log in.") {
                        startupSettings
                    }
                    settingsSection("Excluded Apps", systemImage: "hand.raised.fill", footer: "Clipboard content from selected apps will not be recorded.") {
                        excludedAppsSettings
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            }

            Divider()

            PasterGlassGroup {
                HStack {
                    Button("Cancel") {
                        NSApp.keyWindow?.close()
                    }
                    .pasterButtonStyle()

                    Spacer()

                    Button("Reset to Defaults") {
                        resetToDefaults()
                    }
                    .buttonStyle(.link)
                    .font(.caption)
                    .foregroundStyle(AppTheme.accentForeground)

                    Button("Done") {
                        saveAndClose()
                    }
                    .pasterButtonStyle(prominent: true)
                    .keyboardShortcut(.return)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .frame(width: 460, height: 600)
        .tint(AppTheme.accent)
        .onAppear {
            let status = SMAppService.mainApp.status
            draft = AppPreferences(defaults: .standard, launchAtLogin: status == .enabled || status == .requiresApproval)
            shortcutIssue = HotkeyManager.shared.lastRegistrationError
            installedApps = getInstalledApps()
        }
        .onChange(of: draft.shortcut) { _, _ in shortcutIssue = nil }
        .alert("Unable to Save Settings", isPresented: Binding(
            get: { saveError != nil },
            set: { if !$0 { saveError = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(saveError ?? "")
        }
    }

    private var historySettings: some View {
        LabeledContent("Keep history for") {
            Picker("", selection: $draft.retentionDays) {
                ForEach(DataStore.RetentionDays.allCases, id: \.self) { option in
                    Text(option.label).tag(option.rawValue)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 200)
        }
    }

    private var shortcutSettings: some View {
        LabeledContent("Show / hide Paster") {
            ShortcutRecorder(
                keyCode: $draft.shortcut.keyCode,
                modifierFlags: $draft.shortcut.modifierFlags
            )
        }
    }

    private var startupSettings: some View {
        Toggle("Launch at Login", isOn: $draft.launchAtLogin)
        .toggleStyle(.switch)
    }

    private var excludedAppsSettings: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("", text: $appSearchText, prompt: Text("Search apps..."))
                .textFieldStyle(.roundedBorder)
                .accessibilityLabel("Search excluded apps")

            VStack(alignment: .leading, spacing: 2) {
                ForEach(filteredApps, id: \.self) { app in
                    Toggle(app, isOn: Binding(
                        get: { draft.excludedApps.contains(app) },
                        set: { excluded in
                            if excluded {
                                draft.excludedApps.append(app)
                            } else {
                                draft.excludedApps.removeAll { $0 == app }
                            }
                        }
                    ))
                    .toggleStyle(.checkbox)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background(
                        draft.excludedApps.contains(app) ? AppTheme.accentSoft : Color.clear,
                        in: RoundedRectangle(cornerRadius: 6)
                    )
                }
                if filteredApps.isEmpty {
                    Text("No matching apps")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 12)
                }
            }
        }
    }

    private func settingsSection<Content: View>(_ title: String, systemImage: String, footer: String? = nil, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: systemImage)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.accentForeground)

            content()
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.controlBackgroundColor), in: RoundedRectangle(cornerRadius: 10))

            if let footer {
                Text(footer)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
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

    private func saveAndClose() {
        let status = SMAppService.mainApp.status
        let wasRequested = status == .enabled || status == .requiresApproval
        let previous = AppPreferences(defaults: .standard, launchAtLogin: wasRequested)
        do {
            try HotkeyManager.shared.register(draft.shortcut)
            do {
                if draft.launchAtLogin != wasRequested {
                    if draft.launchAtLogin {
                        try SMAppService.mainApp.register()
                    } else {
                        try SMAppService.mainApp.unregister()
                    }
                }
            } catch {
                try? HotkeyManager.shared.register(previous.shortcut)
                throw error
            }
            draft.save(to: .standard)
            dataStore.retentionDays = DataStore.RetentionDays(rawValue: draft.retentionDays) ?? .three
            let window = NSApp.keyWindow
            if draft.launchAtLogin, SMAppService.mainApp.status == .requiresApproval {
                let alert = NSAlert()
                alert.messageText = "Login Item Needs Approval"
                alert.informativeText = "Allow Paster in System Settings → General → Login Items to finish enabling launch at login."
                alert.addButton(withTitle: "Open System Settings")
                alert.addButton(withTitle: "Later")
                if alert.runModal() == .alertFirstButtonReturn { SMAppService.openSystemSettingsLoginItems() }
            }
            window?.close()
        } catch {
            saveError = error.localizedDescription
        }
    }

    private func resetToDefaults() {
        draft = AppPreferences()
        appSearchText = ""
    }
}
