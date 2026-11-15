import Foundation

enum ClipboardCategory: String, CaseIterable, Identifiable {
    case all
    case urls
    case applications

    var id: Self { self }

    var label: String {
        switch self {
        case .all: return "All"
        case .urls: return "URLs"
        case .applications: return "By App"
        }
    }
}

struct ClipboardApplication: Identifiable {
    let id: String
    let name: String
    let items: [ClipboardItem]

    var latestTimestamp: Date {
        items.map(\.timestamp).max() ?? .distantPast
    }
}

struct ClipboardBrowser {
    private let items: [ClipboardItem]
    private static let linkDetector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)

    init(items: [ClipboardItem]) {
        self.items = items.sorted(by: Self.orderedBefore)
    }

    func filteredItems(category: ClipboardCategory = .all, query: String = "", applicationID: String? = nil) -> [ClipboardItem] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)

        return items.filter { item in
            if let applicationID, Self.applicationID(for: item) != applicationID {
                return false
            }
            if !trimmed.isEmpty {
                let matchesText = item.contentType == .text && (item.textContent?.localizedCaseInsensitiveContains(trimmed) ?? false)
                let matchesApplication = Self.applicationName(for: item).localizedCaseInsensitiveContains(trimmed)
                guard matchesText || matchesApplication else { return false }
            }
            return category != .urls || Self.containsWebURL(item)
        }
    }

    func applicationGroups(for records: [ClipboardItem]? = nil) -> [ClipboardApplication] {
        Dictionary(grouping: records ?? items, by: Self.applicationID)
            .map { id, records in
                ClipboardApplication(
                    id: id,
                    name: Self.applicationName(for: records[0]),
                    items: records.sorted(by: Self.orderedBefore)
                )
            }
            .sorted { lhs, rhs in
                if lhs.latestTimestamp != rhs.latestTimestamp {
                    return lhs.latestTimestamp > rhs.latestTimestamp
                }
                return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
            }
    }

    func matchingApplications(query: String) -> [ClipboardApplication] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        return applicationGroups().filter { $0.name.localizedCaseInsensitiveContains(trimmed) }
    }

    private static func applicationID(for item: ClipboardItem) -> String {
        item.sourceApp?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
    }

    private static func applicationName(for item: ClipboardItem) -> String {
        let name = item.sourceApp?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return name.isEmpty ? "Unknown App" : name
    }

    private static func orderedBefore(_ lhs: ClipboardItem, _ rhs: ClipboardItem) -> Bool {
        if lhs.isPinned != rhs.isPinned { return lhs.isPinned }
        if lhs.timestamp != rhs.timestamp { return lhs.timestamp > rhs.timestamp }
        return lhs.id.uuidString < rhs.id.uuidString
    }

    private static func containsWebURL(_ item: ClipboardItem) -> Bool {
        guard item.contentType == .text, let text = item.textContent else { return false }
        var containsURL = false
        let range = NSRange(location: 0, length: text.utf16.count)
        linkDetector?.enumerateMatches(in: text, range: range) { match, _, stop in
            guard let url = match?.url,
                  let scheme = url.scheme?.lowercased(),
                  scheme == "http" || scheme == "https",
                  let host = url.host, !host.isEmpty else { return }
            containsURL = true
            stop.pointee = true
        }
        return containsURL
    }
}
