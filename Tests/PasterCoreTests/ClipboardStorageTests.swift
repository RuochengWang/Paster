import AppKit
import XCTest
@testable import PasterCore

private final class TestClock {
    var date = Date(timeIntervalSince1970: 1_800_000_000)
}

@MainActor
private struct StorageFixture {
    let suite = "com.paster.tests.\(UUID().uuidString)"
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("PasterTests-\(UUID().uuidString)")
    let clock = TestClock()
    let defaults: UserDefaults
    let store: DataStore

    init(seed: [ClipboardItem] = [], limit: Int = 500) throws {
        defaults = UserDefaults(suiteName: suite)!
        if !seed.isEmpty { defaults.set(try JSONEncoder().encode(seed), forKey: "com.paster.clipboardItems") }
        let clock = clock
        store = DataStore(defaults: defaults, imageDirectory: root.appendingPathComponent("Images"), now: { clock.date }, maxItems: limit)
    }

    func clean() {
        defaults.removePersistentDomain(forName: suite)
        try? FileManager.default.removeItem(at: root)
    }

    func image(blue: Bool = false) -> NSImage {
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 4, pixelsHigh: 4, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .calibratedRGB, bytesPerRow: 16, bitsPerPixel: 32)!
        for pixel in 0..<16 {
            bitmap.bitmapData![pixel * 4] = blue ? 0 : 255
            bitmap.bitmapData![pixel * 4 + 1] = 0
            bitmap.bitmapData![pixel * 4 + 2] = blue ? 255 : 0
            bitmap.bitmapData![pixel * 4 + 3] = 255
        }
        let image = NSImage(size: NSSize(width: 4, height: 4))
        image.addRepresentation(bitmap)
        return image
    }
}

final class ClipboardStorageTests: XCTestCase {
    func testTextIsPreservedAndReloadedExactly() async throws {
        try await MainActor.run {
            let fixture = try StorageFixture()
            defer { fixture.clean() }
            let text = "  \tindented code\n\n"
            XCTAssertTrue(fixture.store.addItem(contentType: .text, text: text))
            let reloaded = DataStore(defaults: fixture.defaults, imageDirectory: fixture.store.imageDirectory, now: { fixture.clock.date })
            XCTAssertEqual(reloaded.items.first?.textContent, text)
            XCTAssertEqual(reloaded.items.first?.id, fixture.store.items.first?.id)
        }
    }

    func testConsecutiveDeduplicationStillAllowsLaterCopies() async throws {
        try await MainActor.run {
            let fixture = try StorageFixture()
            defer { fixture.clean() }
            XCTAssertTrue(fixture.store.addItem(contentType: .text, text: "A"))
            XCTAssertFalse(fixture.store.addItem(contentType: .text, text: "A"))
            fixture.clock.date.addTimeInterval(1)
            fixture.store.addItem(contentType: .text, text: "B")
            fixture.clock.date.addTimeInterval(1)
            fixture.store.addItem(contentType: .text, text: "A")
            XCTAssertEqual(fixture.store.items.map(\.textContent), ["A", "B", "A"])
        }
    }

    func testDuplicateImagesDoNotLeaveExtraFilesAndDeleteRemovesImage() async throws {
        try await MainActor.run {
            let fixture = try StorageFixture()
            defer { fixture.clean() }
            XCTAssertTrue(fixture.store.addItem(contentType: .image, image: fixture.image()))
            XCTAssertFalse(fixture.store.addItem(contentType: .image, image: fixture.image()))
            XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: fixture.store.imageDirectory.path).count, 1)
            XCTAssertTrue(fixture.store.addItem(contentType: .image, image: fixture.image(blue: true)))
            let image = fixture.store.items[0]
            fixture.store.deleteItem(image)
            XCTAssertNil(fixture.store.loadImage(fileName: image.imageFileName!))
            XCTAssertEqual(fixture.store.items.count, 1)
        }
    }

    func testFailedImageWriteDoesNotCreateHistoryRecord() async throws {
        try await MainActor.run {
            let fixture = try StorageFixture()
            defer { fixture.clean() }
            try FileManager.default.removeItem(at: fixture.store.imageDirectory)
            try Data("blocked".utf8).write(to: fixture.store.imageDirectory)
            XCTAssertFalse(fixture.store.addItem(contentType: .image, image: fixture.image()))
            XCTAssertTrue(fixture.store.items.isEmpty)
        }
    }

    func testExpiryRemovesImageFilesButRetainsPins() async throws {
        try await MainActor.run {
            let fixture = try StorageFixture()
            defer { fixture.clean() }
            fixture.store.addItem(contentType: .text, text: "Pinned")
            fixture.store.togglePin(fixture.store.items[0])
            fixture.store.addItem(contentType: .image, image: fixture.image())
            let name = fixture.store.items[0].imageFileName!
            fixture.clock.date.addTimeInterval(4 * 86_400)
            fixture.store.cleanupExpiredIfNeeded()
            XCTAssertEqual(fixture.store.items.map(\.textContent), ["Pinned"])
            XCTAssertFalse(FileManager.default.fileExists(atPath: fixture.store.imageDirectory.appendingPathComponent(name).path))
            fixture.store.togglePin(fixture.store.items[0])
            XCTAssertTrue(fixture.store.items.isEmpty)
        }
    }

    func testLimitKeepsPinnedRecordAndNewestUnpinnedRecords() async throws {
        try await MainActor.run {
            let fixture = try StorageFixture(limit: 3)
            defer { fixture.clean() }
            fixture.store.addItem(contentType: .text, text: "Pinned")
            fixture.store.togglePin(fixture.store.items[0])
            for text in ["A", "B", "C", "D"] {
                fixture.clock.date.addTimeInterval(1)
                fixture.store.addItem(contentType: .text, text: text)
            }
            XCTAssertEqual(fixture.store.items.map(\.textContent), ["D", "C", "Pinned"])
        }
    }

    func testFiveHundredItemLimitAlsoAppliesWhenLoading() async throws {
        try await MainActor.run {
            let date = Date(timeIntervalSince1970: 1_800_000_000)
            let records = (0..<502).map { ClipboardItem(id: UUID(), contentType: .text, textContent: "\($0)", timestamp: date.addingTimeInterval(-Double($0)), isPinned: false) }
            let fixture = try StorageFixture(seed: records)
            defer { fixture.clean() }
            XCTAssertEqual(fixture.store.items.count, 500)
            XCTAssertEqual(fixture.store.items.last?.textContent, "499")
        }
    }

    func testExpiryBoundaryAndInvalidContent() async throws {
        try await MainActor.run {
            let date = Date(timeIntervalSince1970: 1_800_000_000 - 3 * 86_400)
            let record = ClipboardItem(id: UUID(), contentType: .text, textContent: "At cutoff", timestamp: date, isPinned: false)
            let fixture = try StorageFixture(seed: [record])
            defer { fixture.clean() }
            XCTAssertEqual(fixture.store.items.count, 1)
            XCTAssertFalse(fixture.store.addItem(contentType: .text))
            XCTAssertFalse(fixture.store.addItem(contentType: .image))
            fixture.clock.date.addTimeInterval(1)
            fixture.store.cleanupExpired()
            XCTAssertTrue(fixture.store.items.isEmpty)
        }
    }

    func testUnreadableMetadataIsBackedUp() async throws {
        try await MainActor.run {
            let fixture = try StorageFixture()
            defer { fixture.clean() }
            let invalid = Data("invalid metadata".utf8)
            fixture.defaults.set(invalid, forKey: "com.paster.clipboardItems")
            let reloaded = DataStore(defaults: fixture.defaults, imageDirectory: fixture.store.imageDirectory)
            XCTAssertTrue(reloaded.items.isEmpty)
            XCTAssertEqual(fixture.defaults.data(forKey: "com.paster.clipboardItems.unreadableBackup"), invalid)
        }
    }

    func testRestoreDoesNotDuplicateOrSkipTheNextExternalCopy() async throws {
        try await MainActor.run {
            let fixture = try StorageFixture()
            let board = NSPasteboard(name: NSPasteboard.Name("com.paster.tests.\(UUID())"))
            let monitor = ClipboardMonitor(pasteboard: board, defaults: fixture.defaults, sourceApplication: { "Editor" })
            defer { monitor.stop(); board.releaseGlobally(); fixture.clean() }
            monitor.start(dataStore: fixture.store, scheduleTimer: false)
            board.clearContents()
            board.setString("  A\n", forType: .string)
            monitor.checkPasteboard()
            let original = fixture.store.items[0]
            board.clearContents()
            board.setString("B", forType: .string)
            monitor.checkPasteboard()
            try monitor.restore(original)
            XCTAssertEqual(board.string(forType: .string), "  A\n")
            monitor.checkPasteboard()
            XCTAssertEqual(fixture.store.items.count, 2)
            try monitor.restore(original)
            board.clearContents()
            board.setString("C", forType: .string)
            monitor.checkPasteboard()
            XCTAssertEqual(fixture.store.items.map(\.textContent), ["C", "B", "  A\n"])
        }
    }

    func testMissingImageLeavesExistingClipboardUntouched() async throws {
        try await MainActor.run {
            let fixture = try StorageFixture()
            let board = NSPasteboard(name: NSPasteboard.Name("com.paster.tests.\(UUID())"))
            let monitor = ClipboardMonitor(pasteboard: board, defaults: fixture.defaults, sourceApplication: { "Editor" })
            defer { monitor.stop(); board.releaseGlobally(); fixture.clean() }
            monitor.start(dataStore: fixture.store, scheduleTimer: false)
            fixture.store.addItem(contentType: .image, image: fixture.image())
            let record = fixture.store.items[0]
            try FileManager.default.removeItem(at: fixture.store.imageDirectory.appendingPathComponent(record.imageFileName!))
            board.clearContents()
            board.setString("Keep me", forType: .string)
            let version = board.changeCount
            XCTAssertThrowsError(try monitor.restore(record))
            XCTAssertEqual(board.string(forType: .string), "Keep me")
            XCTAssertEqual(board.changeCount, version)
        }
    }

    func testImageClipboardCaptureAndRestore() async throws {
        try await MainActor.run {
            let fixture = try StorageFixture()
            let board = NSPasteboard(name: NSPasteboard.Name("com.paster.tests.\(UUID())"))
            let monitor = ClipboardMonitor(pasteboard: board, defaults: fixture.defaults, sourceApplication: { "Image Editor" })
            defer { monitor.stop(); board.releaseGlobally(); fixture.clean() }
            monitor.start(dataStore: fixture.store, scheduleTimer: false)
            board.declareTypes([.tiff], owner: nil)
            board.setData(fixture.image().tiffRepresentation!, forType: .tiff)
            monitor.checkPasteboard()
            XCTAssertEqual(fixture.store.items.first?.contentType, .image)
            XCTAssertEqual(fixture.store.items.first?.sourceApp, "Image Editor")
            try monitor.restore(fixture.store.items[0])
            XCTAssertNotNil(board.readObjects(forClasses: [NSImage.self], options: nil)?.first)
            monitor.checkPasteboard()
            XCTAssertEqual(fixture.store.items.count, 1)
        }
    }

    func testExclusionsAndExpiryWithoutNewCopies() async throws {
        try await MainActor.run {
            let fixture = try StorageFixture()
            let board = NSPasteboard(name: NSPasteboard.Name("com.paster.tests.\(UUID())"))
            let monitor = ClipboardMonitor(pasteboard: board, defaults: fixture.defaults, sourceApplication: { "Editor" })
            defer { monitor.stop(); board.releaseGlobally(); fixture.clean() }
            monitor.start(dataStore: fixture.store, scheduleTimer: false)
            board.clearContents()
            board.setString("First", forType: .string)
            monitor.checkPasteboard()
            fixture.defaults.set(["editor"], forKey: "com.paster.excludedApps")
            board.clearContents()
            board.setString("Excluded", forType: .string)
            monitor.checkPasteboard()
            XCTAssertEqual(fixture.store.items.count, 1)
            fixture.clock.date.addTimeInterval(4 * 86_400)
            monitor.checkPasteboard()
            XCTAssertTrue(fixture.store.items.isEmpty)
        }
    }
}
