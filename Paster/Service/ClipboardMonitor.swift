import AppKit

@MainActor
class ClipboardMonitor: NSObject {
    private var timer: Timer?
    private var lastChangeCount: Int = 0
    private var dataStore: DataStore?
    static var shouldIgnoreNextChange = false

    private var currentSourceApp: String?

    private let excludedAppsKey = "com.paster.excludedApps"

    var excludedApps: [String] {
        get {
            UserDefaults.standard.stringArray(forKey: excludedAppsKey) ?? []
        }
        set {
            UserDefaults.standard.set(newValue, forKey: excludedAppsKey)
        }
    }

    func start(dataStore: DataStore) {
        self.dataStore = dataStore
        lastChangeCount = NSPasteboard.general.changeCount

        currentSourceApp = NSWorkspace.shared.runningApplications.first { $0.isActive }?.localizedName

        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(activeAppChanged(_:)),
            name: NSWorkspace.didActivateApplicationNotification,
            object: nil
        )

        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.checkPasteboard()
            }
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }

    @objc private func activeAppChanged(_ notification: Notification) {
        if let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication {
            currentSourceApp = app.localizedName
        }
    }

    private func checkPasteboard() {
        let pasteboard = NSPasteboard.general
        let currentChangeCount = pasteboard.changeCount

        guard currentChangeCount != lastChangeCount else { return }

        if Self.shouldIgnoreNextChange {
            Self.shouldIgnoreNextChange = false
            lastChangeCount = currentChangeCount
            return
        }

        lastChangeCount = currentChangeCount

        if let app = currentSourceApp, excludedApps.contains(app) {
            return
        }

        let types = pasteboard.types ?? []

        if types.contains(.string),
           let text = pasteboard.string(forType: .string)?.trimmingCharacters(in: .whitespacesAndNewlines),
           !text.isEmpty {
            dataStore?.addItem(contentType: .text, text: text, sourceApp: currentSourceApp)
            return
        }

        if types.contains(.tiff) || types.contains(.png),
           let image = pasteboard.readObjects(forClasses: [NSImage.self], options: nil)?.first as? NSImage {
            dataStore?.addItem(contentType: .image, image: image, sourceApp: currentSourceApp)
            return
        }
    }
}
