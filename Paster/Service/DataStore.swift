import Foundation
import AppKit
import OSLog

@MainActor
final class DataStore: ObservableObject {
    enum RetentionDays: Int, CaseIterable {
        case one = 1
        case three = 3
        case five = 5

        var label: String {
            switch self {
            case .one: return "1 Day"
            case .three: return "3 Days"
            case .five: return "5 Days"
            }
        }
    }

    @Published private(set) var items: [ClipboardItem] = []
    @Published var retentionDays: RetentionDays {
        didSet {
            defaults.set(retentionDays.rawValue, forKey: retentionKey)
            DispatchQueue.main.async { [weak self] in self?.cleanupExpired() }
        }
    }

    let imageDirectory: URL

    private let defaults: UserDefaults
    private let now: () -> Date
    private let maxItems: Int
    private let storageKey = "com.paster.clipboardItems"
    private let retentionKey = "com.paster.retentionDays"
    private let logger = Logger(subsystem: "com.paster.app", category: "Storage")
    private var nextCleanup = Date.distantPast

    init(defaults: UserDefaults = .standard, imageDirectory: URL? = nil, now: @escaping () -> Date = Date.init, maxItems: Int = 500) {
        self.defaults = defaults
        self.now = now
        self.maxItems = max(1, maxItems)
        self.imageDirectory = imageDirectory ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Paster/Images")
        retentionDays = RetentionDays(rawValue: defaults.integer(forKey: "com.paster.retentionDays")) ?? .three
        do {
            try FileManager.default.createDirectory(at: self.imageDirectory, withIntermediateDirectories: true)
        } catch {
            logger.error("Could not create the image directory: \(error.localizedDescription, privacy: .public)")
        }
        loadItems()
        cleanupExpired()
        if enforceLimit() { saveItems() }
    }

    @discardableResult
    func addItem(contentType: ContentType, text: String? = nil, image: NSImage? = nil, sourceApp: String? = nil) -> Bool {
        cleanupExpired()
        let latest = items.first
        var imageData: Data?

        switch contentType {
        case .text:
            guard let text, !text.isEmpty else { return false }
            guard latest?.contentType != .text || latest?.textContent != text else { return false }
        case .image:
            guard let image,
                  let tiff = image.tiffRepresentation,
                  let bitmap = NSBitmapImageRep(data: tiff),
                  let png = bitmap.representation(using: .png, properties: [:]) else { return false }
            if latest?.contentType == .image, let name = latest?.imageFileName, loadImageData(fileName: name) == png {
                return false
            }
            imageData = png
        }

        let id = UUID()
        var imageFileName: String?
        if let imageData {
            let fileName = "\(id.uuidString).png"
            do {
                try imageData.write(to: imageDirectory.appendingPathComponent(fileName), options: .atomic)
                imageFileName = fileName
            } catch {
                logger.error("Could not save a clipboard image: \(error.localizedDescription, privacy: .public)")
                return false
            }
        }

        items.insert(ClipboardItem(
            id: id,
            contentType: contentType,
            textContent: contentType == .text ? text : nil,
            imageFileName: imageFileName,
            timestamp: now(),
            isPinned: false,
            sourceApp: sourceApp
        ), at: 0)
        enforceLimit()
        saveItems()
        return items.contains { $0.id == id }
    }

    func deleteItem(_ item: ClipboardItem) {
        guard let saved = items.first(where: { $0.id == item.id }) else { return }
        if let fileName = saved.imageFileName { deleteImage(fileName) }
        items.removeAll { $0.id == item.id }
        saveItems()
    }

    func togglePin(_ item: ClipboardItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[index].isPinned.toggle()
        removeExpired()
        enforceLimit()
        saveItems()
    }

    func searchItems(query: String) -> [ClipboardItem] {
        ClipboardBrowser(items: items).filteredItems(query: query)
    }

    func cleanupExpiredIfNeeded() {
        if now() >= nextCleanup { cleanupExpired() }
    }

    func cleanupExpired() {
        nextCleanup = now().addingTimeInterval(60)
        if removeExpired() { saveItems() }
    }

    @discardableResult
    private func removeExpired() -> Bool {
        let cutoff = now().addingTimeInterval(-Double(retentionDays.rawValue) * 86_400)
        let expired = items.filter { $0.timestamp < cutoff && !$0.isPinned }
        guard !expired.isEmpty else { return false }
        for item in expired {
            if let fileName = item.imageFileName { deleteImage(fileName) }
        }
        let expiredIDs = Set(expired.map(\.id))
        items.removeAll { expiredIDs.contains($0.id) }
        return true
    }

    @discardableResult
    private func enforceLimit() -> Bool {
        var changed = false
        while items.count > maxItems, let index = items.lastIndex(where: { !$0.isPinned }) {
            let removed = items.remove(at: index)
            if let fileName = removed.imageFileName { deleteImage(fileName) }
            changed = true
        }
        return changed
    }

    private func loadItems() {
        guard let data = defaults.data(forKey: storageKey) else { return }
        do {
            items = try JSONDecoder().decode([ClipboardItem].self, from: data).sorted { $0.timestamp > $1.timestamp }
        } catch {
            defaults.set(data, forKey: storageKey + ".unreadableBackup")
            logger.error("Could not decode clipboard history; retained an unreadable-data backup.")
        }
    }

    private func saveItems() {
        do {
            defaults.set(try JSONEncoder().encode(items), forKey: storageKey)
        } catch {
            logger.error("Could not encode clipboard history.")
        }
    }

    func loadImageData(fileName: String) -> Data? {
        try? Data(contentsOf: imageDirectory.appendingPathComponent(fileName))
    }

    func loadImage(fileName: String) -> NSImage? {
        guard let data = loadImageData(fileName: fileName) else { return nil }
        return NSImage(data: data)
    }

    private func deleteImage(_ fileName: String) {
        let url = imageDirectory.appendingPathComponent(fileName)
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        do {
            try FileManager.default.removeItem(at: url)
        } catch {
            logger.error("Could not remove a clipboard image: \(error.localizedDescription, privacy: .public)")
        }
    }
}
