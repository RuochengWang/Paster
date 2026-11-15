import AppKit

@MainActor
final class ClipboardMonitor: NSObject {
    enum RestoreError: LocalizedError {
        case missingContent
        case missingImage
        case writeFailed

        var errorDescription: String? {
            switch self {
            case .missingContent: return "This record has no content to copy. The clipboard was not changed."
            case .missingImage: return "The saved image could not be loaded. The clipboard was not changed."
            case .writeFailed: return "The content could not be written to the clipboard. Please try again."
            }
        }
    }

    private var timer: Timer?
    private var lastChangeCount = 0
    private var dataStore: DataStore?
    private var currentSourceApp: String?
    private let pasteboard: NSPasteboard
    private let defaults: UserDefaults
    private let sourceApplication: (() -> String?)?
    private let excludedAppsKey = "com.paster.excludedApps"

    init(pasteboard: NSPasteboard = .general, defaults: UserDefaults = .standard, sourceApplication: (() -> String?)? = nil) {
        self.pasteboard = pasteboard
        self.defaults = defaults
        self.sourceApplication = sourceApplication
    }

    func start(dataStore: DataStore, scheduleTimer: Bool = true) {
        stop()
        self.dataStore = dataStore
        lastChangeCount = pasteboard.changeCount

        if sourceApplication == nil {
            currentSourceApp = NSWorkspace.shared.runningApplications.first { $0.isActive }?.localizedName
            NSWorkspace.shared.notificationCenter.addObserver(
                self,
                selector: #selector(activeAppChanged(_:)),
                name: NSWorkspace.didActivateApplicationNotification,
                object: nil
            )
        }

        if scheduleTimer {
            let timer = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
                Task { @MainActor in self?.checkPasteboard() }
            }
            RunLoop.main.add(timer, forMode: .common)
            self.timer = timer
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        dataStore = nil
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }

    @objc private func activeAppChanged(_ notification: Notification) {
        if let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication {
            currentSourceApp = app.localizedName
        }
    }

    func checkPasteboard() {
        dataStore?.cleanupExpiredIfNeeded()
        let count = pasteboard.changeCount
        guard count != lastChangeCount else { return }
        lastChangeCount = count

        let source = sourceApplication?() ?? currentSourceApp
        let excludedApps = defaults.stringArray(forKey: excludedAppsKey) ?? []
        if let source, excludedApps.contains(where: { $0.localizedCaseInsensitiveCompare(source) == .orderedSame }) {
            return
        }

        let types = pasteboard.types ?? []
        if types.contains(.string), let text = pasteboard.string(forType: .string), !text.isEmpty {
            dataStore?.addItem(contentType: .text, text: text, sourceApp: source)
        } else if types.contains(.tiff) || types.contains(.png),
                  let image = pasteboard.readObjects(forClasses: [NSImage.self], options: nil)?.first as? NSImage {
            dataStore?.addItem(contentType: .image, image: image, sourceApp: source)
        }
    }

    func restore(_ item: ClipboardItem) throws {
        let content: NSPasteboardWriting
        switch item.contentType {
        case .text:
            guard let text = item.textContent, !text.isEmpty else { throw RestoreError.missingContent }
            content = text as NSString
        case .image:
            guard let name = item.imageFileName, let image = dataStore?.loadImage(fileName: name) else { throw RestoreError.missingImage }
            content = image
        }

        pasteboard.clearContents()
        guard pasteboard.writeObjects([content]) else { throw RestoreError.writeFailed }
        lastChangeCount = pasteboard.changeCount
    }
}
