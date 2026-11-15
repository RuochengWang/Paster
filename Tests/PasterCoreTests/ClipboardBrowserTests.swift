import XCTest
@testable import PasterCore

final class ClipboardBrowserTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func item(_ text: String? = "Example", app: String? = "Safari", type: ContentType = .text, age: TimeInterval = 0, pinned: Bool = false) -> ClipboardItem {
        ClipboardItem(id: UUID(), contentType: type, textContent: text, timestamp: now.addingTimeInterval(-age), isPinned: pinned, sourceApp: app)
    }

    func testAllPreservesImagesAndSortsPinnedThenNewest() {
        let older = item(age: 20)
        let pinned = item(age: 100, pinned: true)
        let image = item(nil, type: .image, age: 5)
        let latest = item()
        let browser = ClipboardBrowser(items: [older, latest, pinned, image])
        XCTAssertEqual(browser.filteredItems().map(\.id), [pinned.id, latest.id, image.id, older.id])
        XCTAssertEqual(browser.filteredItems(query: " \n\t").count, 4)
    }

    func testURLCategoryRecognizesWebLinksAndEmbeddedUnicodeText() {
        let web = [
            item("https://example.com"),
            item("HTTP://example.org/path?q=hello"),
            item("说明 😀：查看 https://example.com/文章，然后继续"),
            item("www.example.com")
        ]
        XCTAssertEqual(Set(ClipboardBrowser(items: web).filteredItems(category: .urls).map(\.id)), Set(web.map(\.id)))
    }

    func testURLCategoryRejectsOtherProtocolsAndImages() {
        let other = [
            item("Contact person@example.com"),
            item("mailto:person@example.com"),
            item("file:///Users/example/Documents/note.txt"),
            item("ftp://example.com/file"),
            item("This is ordinary text"),
            item("https://example.com", type: .image)
        ]
        XCTAssertTrue(ClipboardBrowser(items: other).filteredItems(category: .urls).isEmpty)
    }

    func testSearchMatchesContentAndApplicationNamesIncludingImages() {
        let text = item("A Swift note", app: "Notes")
        let image = item(nil, app: "Safari", type: .image)
        let other = item("No match", app: "Finder")
        let browser = ClipboardBrowser(items: [text, image, other])
        XCTAssertEqual(browser.filteredItems(query: " swift ").map(\.id), [text.id])
        XCTAssertEqual(browser.filteredItems(query: " SAFARI\n").map(\.id), [image.id])
        XCTAssertTrue(browser.filteredItems(query: "missing").isEmpty)
    }

    func testURLAndSourceFiltersCombineWithSearch() {
        let safariURL = item("https://example.com/guide", app: "Safari")
        let safariText = item("guide", app: "Safari")
        let notesURL = item("https://example.com/guide", app: "Notes")
        let browser = ClipboardBrowser(items: [safariText, notesURL, safariURL])
        let application = browser.matchingApplications(query: "safari")[0]
        XCTAssertEqual(browser.filteredItems(category: .urls, query: "guide", applicationID: application.id).map(\.id), [safariURL.id])
        XCTAssertEqual(Set(browser.filteredItems(applicationID: application.id).map(\.id)), Set([safariURL.id, safariText.id]))
    }

    func testApplicationGroupsNormalizeNamesAndHandleMissingSources() {
        let browser = ClipboardBrowser(items: [item(app: "Safari"), item(app: " safari "), item(app: nil), item(app: " \n")])
        let groups = browser.applicationGroups()
        XCTAssertEqual(groups.count, 2)
        XCTAssertEqual(groups.first { $0.id == "safari" }?.items.count, 2)
        XCTAssertEqual(groups.first { $0.id.isEmpty }?.name, "Unknown App")
        XCTAssertEqual(browser.filteredItems(applicationID: "").count, 2)
    }

    func testGroupsUseLatestActivityRatherThanPinnedItemDate() {
        let pinned = item(app: "Safari", age: 100, pinned: true)
        let latestSafari = item(app: "Safari", age: 1)
        let notes = item(app: "Notes", age: 5)
        let browser = ClipboardBrowser(items: [notes, pinned, latestSafari])
        let groups = browser.applicationGroups()
        XCTAssertEqual(groups.map(\.name), ["Safari", "Notes"])
        XCTAssertEqual(groups[0].items.map(\.id), [pinned.id, latestSafari.id])
        XCTAssertEqual(browser.applicationGroups(for: browser.filteredItems(query: "notes")).map(\.name), ["Notes"])
    }

    func testApplicationSuggestionsUseNamesAndLeadToAllSourceRecords() {
        let browser = ClipboardBrowser(items: [item("A", app: "Safari"), item("B", app: "Safari"), item("Safari mentioned in text", app: "Notes")])
        let matches = browser.matchingApplications(query: "  sAf \n")
        XCTAssertEqual(matches.map(\.name), ["Safari"])
        XCTAssertEqual(browser.filteredItems(category: .applications, applicationID: matches[0].id).count, 2)
        XCTAssertTrue(browser.matchingApplications(query: " ").isEmpty)
        XCTAssertTrue(browser.matchingApplications(query: "mentioned").isEmpty)
    }

    func testEmptyHistoryAndRemovedApplicationHaveNoResults() {
        let browser = ClipboardBrowser(items: [])
        XCTAssertTrue(browser.filteredItems().isEmpty)
        XCTAssertTrue(browser.applicationGroups().isEmpty)
        XCTAssertTrue(browser.matchingApplications(query: "Safari").isEmpty)
        XCTAssertTrue(ClipboardBrowser(items: [item()]).filteredItems(applicationID: "removed").isEmpty)
    }
}
