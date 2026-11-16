import AppKit
import SwiftUI
import ScreenCaptureKit

@main
struct PanelLayoutChecks {
    @MainActor static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let suite = "com.paster.panel-layout.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        let now = Date()
        let sample = [
            "https://github.com/example/clipboard-layout-fixture/pull/3#issuecomment-6906181646",
            "界面回归测试用的多行文字：这里包含较长的中文内容、标点与数字，用于验证在窄面板中自动换行、最多显示三行，并且不会覆盖下一条记录或改变复制按钮的位置。",
            "这是第二条测试记录：切换分类和滚动以后，文字、时间以及图钉仍应保持正确的位置。"
        ]
        func records(_ count: Int) -> [ClipboardItem] {
            (0..<count).map { index in
                ClipboardItem(id: UUID(), contentType: .text, textContent: count == 3 ? sample[index] : (index.isMultiple(of: 2) ? "https://example.com/records/\(index)/a-long-path?query=clipboard-history" : "记录 \(index)：" + sample[1]), imageFileName: nil, timestamp: now.addingTimeInterval(-Double(index)), isPinned: false, sourceApp: index.isMultiple(of: 2) ? "Safari" : "ChatGPT")
            }
        }
        let window = NSWindow(contentRect: NSRect(x: 200, y: 200, width: 180, height: 40), styleMask: [.titled], backing: .buffered, defer: false)
        let anchor = NSButton(title: "Paster Layout Checks", target: nil, action: nil)
        window.contentView = anchor
        window.makeKeyAndOrderFront(nil)
        app.activate()
        Task { @MainActor in
            var failed = false
            do {
                for count in [3, 500] {
                    defaults.set(try JSONEncoder().encode(records(count)), forKey: "com.paster.clipboardItems")
                    let store = DataStore(defaults: defaults, imageDirectory: directory)
                    let popover = NSPopover()
                    popover.behavior = .applicationDefined
                    popover.animates = false
                    popover.contentSize = NSSize(width: 360, height: 340)
                    var copiedID: UUID?
                    let controller = NSHostingController(rootView: ContentView(onCopy: { copiedID = $0.id }).environmentObject(store))
                    popover.contentViewController = controller
                    popover.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .maxY)
                    try await settle()
                    for (name, x) in [("all-initial", 68.0), ("urls", 180.0), ("all-return", 68.0), ("by-app", 292.0), ("urls-return", 180.0)] {
                        try clickCategory(x: x, root: controller.view)
                        try await settle()
                        if count == 3 && ["urls", "all-return", "by-app"].contains(name), let output = ProcessInfo.processInfo.environment["PASTER_LAYOUT_OUTPUT"] {
                            try await screenshot(controller.view.window!, to: URL(fileURLWithPath: output).appendingPathComponent("\(name).png"))
                        }
                        let scroll = try scrollView(in: controller.view)
                        guard abs(scroll.contentView.bounds.origin.y) < 1 else { throw CheckFailure("Category \(name) did not reset to top: \(scroll.contentView.bounds)") }
                        try checkRows(scroll, name: "\(count)-\(name)")
                        if count == 3 && name == "urls" {
                            let rects = rowFrames(scroll)
                            guard rects.count == 1, rects[0].height >= 70 else { throw CheckFailure("Single URL has incorrect row height: \(rects)") }
                            let document = scroll.documentView!
                            let item = ClipboardBrowser(items: store.items).filteredItems(category: .urls)[0]
                            click(point: document.convert(NSPoint(x: rects[0].minX + 60, y: rects[0].midY), to: nil), window: controller.view.window!)
                            guard copiedID == item.id else { throw CheckFailure("URL copy target did not respond") }
                            click(point: document.convert(NSPoint(x: rects[0].maxX - 16, y: rects[0].minY + 18), to: nil), window: controller.view.window!)
                            try await settle()
                            guard store.items.first(where: { $0.id == item.id })?.isPinned == true else { throw CheckFailure("URL pin target did not respond") }
                            store.togglePin(item)
                        }
                        if count == 500 {
                            let initial = scroll.contentView.bounds.origin.y
                            for _ in 0..<8 {
                                let cg = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: -48, wheel2: 0, wheel3: 0)!
                                cg.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
                                scroll.scrollWheel(with: NSEvent(cgEvent: cg)!)
                                try await Task.sleep(for: .milliseconds(16))
                            }
                            try await settle()
                            guard scroll.contentView.bounds.origin.y > initial + 100 else { throw CheckFailure("Wheel events did not scroll \(name)") }
                            try checkRows(scroll, name: "\(count)-\(name)-scrolled")
                        }
                    }
                    popover.performClose(nil)
                }
                let store = DataStore(defaults: defaults, imageDirectory: directory)
                let settings = NSHostingView(rootView: SettingsView().environmentObject(store))
                window.contentView = settings
                window.setContentSize(NSSize(width: 460, height: 600))
                try await settle()
                let settingsScroll = try scrollView(in: settings)
                guard settingsScroll.scrollerStyle == .overlay, settingsScroll.verticalScroller?.controlSize == .small else { throw CheckFailure("Settings scrollbar style changed") }
                let bottom = max(0, settingsScroll.documentView!.bounds.height - settingsScroll.contentView.bounds.height)
                settingsScroll.contentView.scroll(to: NSPoint(x: 0, y: bottom))
                settingsScroll.reflectScrolledClipView(settingsScroll.contentView)
                try await settle()
                guard abs(settingsScroll.contentView.bounds.origin.y - bottom) < 1 else { throw CheckFailure("Settings could not reach bottom") }
                settingsScroll.contentView.scroll(to: .zero)
                settingsScroll.reflectScrolledClipView(settingsScroll.contentView)
                try await settle()
                guard abs(settingsScroll.contentView.bounds.origin.y) < 1 else { throw CheckFailure("Settings could not return to top") }
                print("SETTINGS_LAYOUT_PASS: single scroll area, small overlay scrollbar, bottom and back to top")
                print("PANEL_LAYOUT_PASS: actual popover, 3 and 500 records, repeated category changes, URL row height, nonoverlapping copy targets, precise wheel scrolling")
            } catch {
                failed = true
                print("PANEL_LAYOUT_FAIL: \(error)")
            }
            defaults.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: directory)
            fflush(stdout)
            if failed { exit(1) }
            app.terminate(nil)
        }
        app.run()
    }

    struct CheckFailure: Error, CustomStringConvertible {
        let description: String
        init(_ description: String) { self.description = description }
    }

    @MainActor static func settle() async throws {
        try await Task.sleep(for: .milliseconds(250))
    }

    @MainActor static func descendants(_ view: NSView) -> [NSView] {
        [view] + view.subviews.flatMap(descendants)
    }

    @MainActor static func scrollView(in root: NSView) throws -> NSScrollView {
        let views = descendants(root).compactMap { $0 as? NSScrollView }
        guard views.count == 1 else { throw CheckFailure("Expected one scroll area, found \(views.count)") }
        return views[0]
    }

    @MainActor static func rowFrames(_ scroll: NSScrollView) -> [NSRect] {
        guard let document = scroll.documentView else { return [] }
        return descendants(document).filter {
            String(describing: type(of: $0)) == "_FocusRingView" && !$0.isHiddenOrHasHiddenAncestor && $0.bounds.width > 250 && $0.bounds.height > 30
        }.map { $0.convert($0.bounds, to: document) }.sorted { $0.minY < $1.minY }
    }

    @MainActor static func checkRows(_ scroll: NSScrollView, name: String) throws {
        let rects = rowFrames(scroll)
        guard !rects.isEmpty else { throw CheckFailure("No copy targets in \(name)") }
        guard rects.allSatisfy({ $0.minY >= -0.5 && $0.maxY <= scroll.documentView!.bounds.height + 0.5 }) else { throw CheckFailure("Rows extend beyond document height in \(name): \(rects)") }
        for (first, second) in zip(rects, rects.dropFirst()) {
            guard first.maxY <= second.minY + 0.5 else { throw CheckFailure("Overlapping rows in \(name): \(first), \(second)") }
        }
        guard scroll.scrollerStyle == .overlay, scroll.verticalScroller?.controlSize == .small else { throw CheckFailure("Scrollbar style changed in \(name)") }
        print("CHECK \(name): rows=\(rects.count), viewport=\(scroll.contentView.bounds), document=\(scroll.documentView!.frame), first=\(rects[0])")
    }

    @MainActor static func clickCategory(x: Double, root: NSView) throws {
        guard let window = root.window else { throw CheckFailure("Missing popover window") }
        let y = root.isFlipped ? 62.5 : root.bounds.height - 62.5
        let point = root.convert(NSPoint(x: x, y: y), to: nil)
        click(point: point, window: window)
    }

    @MainActor static func click(point: NSPoint, window: NSWindow) {
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            let event = NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
            window.sendEvent(event)
        }
    }

    @MainActor static func screenshot(_ window: NSWindow, to url: URL) async throws {
        let content = try await SCShareableContent.currentProcess
        guard let target = content.windows.first(where: { $0.windowID == CGWindowID(window.windowNumber) }) else { throw CheckFailure("Missing own screenshot window") }
        let configuration = SCStreamConfiguration()
        configuration.width = Int(window.frame.width * 2)
        configuration.height = Int(window.frame.height * 2)
        configuration.showsCursor = false
        let image = try await SCScreenshotManager.captureImage(contentFilter: SCContentFilter(desktopIndependentWindow: target), configuration: configuration)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!.write(to: url)
    }
}
