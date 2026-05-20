import Foundation
import AppKit

@MainActor
class DataStore: ObservableObject {
    @Published var items: [ClipboardItem] = []

    private let storageKey = "com.paster.clipboardItems"
    private let retentionKey = "com.paster.retentionDays"
    private let maxItems = 500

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

    var retentionDays: RetentionDays {
        get {
            let raw = UserDefaults.standard.integer(forKey: retentionKey)
            return RetentionDays(rawValue: raw > 0 ? raw : 3) ?? .three
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: retentionKey)
            DispatchQueue.main.async { [weak self] in
                self?.cleanupExpired()
            }
        }
    }

    let imageDirectory: URL = {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return appSupport.appendingPathComponent("Paster/Images")
    }()

    init() {
        ensureImageDirectory()
        loadItems()
        cleanupExpired()
    }

    // MARK: - CRUD

    func addItem(contentType: ContentType, text: String? = nil, image: NSImage? = nil, sourceApp: String? = nil) {
        let id = UUID()
        var imageFileName: String? = nil

        if let image = image {
            imageFileName = saveImage(image, id: id)
        }

        // Dedup: skip if same as most recent
        if let latest = items.first {
            if latest.contentType == contentType {
                if contentType == .text, latest.textContent == text {
                    return
                }
                if contentType == .image, latest.imageFileName == imageFileName {
                    return
                }
            }
        }

        let item = ClipboardItem(
            id: id,
            contentType: contentType,
            textContent: text,
            imageFileName: imageFileName,
            timestamp: Date(),
            isPinned: false,
            sourceApp: sourceApp
        )

        items.insert(item, at: 0)
        enforceLimit()
        saveItems()
        cleanupExpired()
    }

    func deleteItem(_ item: ClipboardItem) {
        if let fileName = item.imageFileName {
            deleteImage(fileName)
        }
        items.removeAll { $0.id == item.id }
        saveItems()
    }

    func togglePin(_ item: ClipboardItem) {
        if let index = items.firstIndex(where: { $0.id == item.id }) {
            items[index].isPinned.toggle()
            saveItems()
        }
    }

    func searchItems(query: String) -> [ClipboardItem] {
        let sorted = items.sorted { a, b in
            if a.isPinned != b.isPinned { return a.isPinned }
            return a.timestamp > b.timestamp
        }

        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return sorted }

        return sorted.filter { item in
            if case .text = item.contentType {
                return item.textContent?.localizedCaseInsensitiveContains(trimmed) ?? false
            }
            return false
        }
    }

    // MARK: - Persistence

    private func loadItems() {
        guard let data = UserDefaults.standard.data(forKey: storageKey) else { return }
        do {
            items = try JSONDecoder().decode([ClipboardItem].self, from: data)
        } catch {
            items = []
        }
    }

    private func saveItems() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    func cleanupExpired() {
        let cutoff = Calendar.current.date(
            byAdding: .day,
            value: -retentionDays.rawValue,
            to: Date()
        ) ?? Date()

        let expired = items.filter { $0.timestamp < cutoff && !$0.isPinned }
        guard !expired.isEmpty else { return }
        for item in expired {
            if let fileName = item.imageFileName {
                deleteImage(fileName)
            }
        }
        items.removeAll { $0.timestamp < cutoff && !$0.isPinned }
        saveItems()
    }

    private func enforceLimit() {
        while items.count > maxItems {
            if let index = items.lastIndex(where: { !$0.isPinned }) {
                let removed = items.remove(at: index)
                if let fileName = removed.imageFileName {
                    deleteImage(fileName)
                }
            } else {
                break
            }
        }
    }

    // MARK: - Image file handling

    private func ensureImageDirectory() {
        try? FileManager.default.createDirectory(at: imageDirectory, withIntermediateDirectories: true)
    }

    private func saveImage(_ image: NSImage, id: UUID) -> String? {
        guard let tiff = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff),
              let png = bitmap.representation(using: .png, properties: [:]) else {
            return nil
        }
        let fileName = "\(id.uuidString).png"
        let url = imageDirectory.appendingPathComponent(fileName)
        try? png.write(to: url)
        return fileName
    }

    func loadImage(fileName: String) -> NSImage? {
        let url = imageDirectory.appendingPathComponent(fileName)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return NSImage(data: data)
    }

    private func deleteImage(_ fileName: String) {
        let url = imageDirectory.appendingPathComponent(fileName)
        try? FileManager.default.removeItem(at: url)
    }
}
