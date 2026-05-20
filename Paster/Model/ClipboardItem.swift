import Foundation

enum ContentType: String, Codable {
    case text
    case image
}

struct ClipboardItem: Identifiable, Codable, Equatable {
    let id: UUID
    let contentType: ContentType
    var textContent: String?
    var imageFileName: String?
    let timestamp: Date
    var isPinned: Bool
    var sourceApp: String?

    var formattedTime: String {
        let now = Date()
        let ref = min(timestamp, now)
        return Self.timeFormatter.localizedString(for: ref, relativeTo: now)
    }

    private static let timeFormatter: RelativeDateTimeFormatter = {
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .abbreviated
        return f
    }()
}
