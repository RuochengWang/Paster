import AppKit
import Carbon
import XCTest
@testable import PasterCore

final class AppPreferencesTests: XCTestCase {
    func testDefaultsAreEmptyAndDoNotChangeStorage() {
        let suite = "com.paster.tests.\(UUID())"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let draft = AppPreferences(defaults: defaults, launchAtLogin: false)
        XCTAssertEqual(draft.retentionDays, 3)
        XCTAssertTrue(draft.excludedApps.isEmpty)
        XCTAssertFalse(draft.shortcut.isConfigured)
        XCTAssertFalse(draft.launchAtLogin)
        XCTAssertNil(defaults.object(forKey: "com.paster.retentionDays"))
    }

    func testEditingAndResetDoNotPersistBeforeSave() {
        let suite = "com.paster.tests.\(UUID())"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(5, forKey: "com.paster.retentionDays")
        defaults.set(["Notes"], forKey: "com.paster.excludedApps")
        var draft = AppPreferences(defaults: defaults, launchAtLogin: true)
        draft.retentionDays = 1
        draft.excludedApps = ["Safari"]
        draft.shortcut = KeyboardShortcut(keyCode: 0, modifierFlags: .command)
        draft.launchAtLogin = false
        XCTAssertEqual(defaults.integer(forKey: "com.paster.retentionDays"), 5)
        XCTAssertEqual(defaults.stringArray(forKey: "com.paster.excludedApps"), ["Notes"])
        draft = AppPreferences()
        XCTAssertEqual(draft.retentionDays, 3)
        XCTAssertEqual(defaults.integer(forKey: "com.paster.retentionDays"), 5)
        XCTAssertNil(defaults.object(forKey: "com.paster.hotkeyModifiers"))
    }

    func testSaveAndReloadPreserveAKeyShortcut() {
        let suite = "com.paster.tests.\(UUID())"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        var draft = AppPreferences()
        draft.retentionDays = 1
        draft.excludedApps = ["Safari"]
        draft.shortcut = KeyboardShortcut(keyCode: 0, modifierFlags: [.command, .option])
        draft.save(to: defaults)
        let saved = AppPreferences(defaults: defaults, launchAtLogin: false)
        XCTAssertEqual(saved, draft)
        XCTAssertTrue(saved.shortcut.isConfigured)
        XCTAssertEqual(saved.shortcut.displayString, "⌥⌘A")
    }

    func testMalformedSavedPreferencesCannotOverflowKeyValues() {
        let suite = "com.paster.tests.\(UUID())"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(2, forKey: "com.paster.retentionDays")
        defaults.set(Int.max, forKey: "com.paster.hotkeyKeyCode")
        defaults.set(-1, forKey: "com.paster.hotkeyModifiers")
        let saved = AppPreferences(defaults: defaults, launchAtLogin: false)
        XCTAssertEqual(saved.retentionDays, 3)
        XCTAssertEqual(saved.shortcut.keyCode, UInt16.max)
        XCTAssertFalse(saved.shortcut.isConfigured)
    }

    func testShortcutModifiersAndUnsetState() {
        XCTAssertFalse(KeyboardShortcut().isConfigured)
        XCTAssertFalse(KeyboardShortcut(keyCode: 0, modifierFlags: [.capsLock, .numericPad]).isConfigured)
        let shortcut = KeyboardShortcut(keyCode: 0, modifierFlags: [.command, .control, .shift, .option, .capsLock])
        XCTAssertTrue(shortcut.isConfigured)
        XCTAssertEqual(shortcut.carbonModifiers, UInt32(cmdKey | controlKey | shiftKey | optionKey))
    }

    func testNumberKeysFollowSystemVirtualKeyCodes() {
        for (key, text) in [(kVK_ANSI_5, "5"), (kVK_ANSI_6, "6"), (kVK_ANSI_7, "7"), (kVK_ANSI_8, "8"), (kVK_ANSI_9, "9"), (kVK_ANSI_0, "0"), (kVK_ANSI_Equal, "=")] {
            XCTAssertEqual(KeyboardShortcut(keyCode: UInt16(key), modifierFlags: .command).displayString, "⌘" + text)
        }
    }

    func testNativeHotkeyRegistrationAndApplicationEventDelivery() async throws {
        let delivered = XCTestExpectation(description: "Registered hotkey callback")
        try await MainActor.run {
            _ = NSApplication.shared
            let manager = HotkeyManager.shared
            let shortcut = KeyboardShortcut(keyCode: UInt16(kVK_F20), modifierFlags: [.command, .control, .option, .shift])
            do {
                try manager.register(shortcut)
            } catch let error as NSError where error.code == Int(eventHotKeyExistsErr) {
                manager.unregister()
                throw XCTSkip("The isolated test shortcut is already registered by another application")
            }
            manager.suspend()
            try manager.resume()
            manager.onHotkeyPressed = { delivered.fulfill() }
            var event: EventRef?
            XCTAssertEqual(CreateEvent(nil, OSType(kEventClassKeyboard), UInt32(kEventHotKeyPressed), GetCurrentEventTime(), EventAttributes(kEventAttributeUserEvent), &event), noErr)
            guard let event else { manager.unregister(); return XCTFail("No event") }
            defer { ReleaseEvent(event) }
            var identifier = EventHotKeyID(signature: 0x50535452, id: 1)
            XCTAssertEqual(SetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), MemoryLayout<EventHotKeyID>.size, &identifier), noErr)
            XCTAssertEqual(SendEventToEventTarget(event, GetApplicationEventTarget()), noErr)
        }
        await fulfillment(of: [delivered], timeout: 2)
        await MainActor.run {
            HotkeyManager.shared.unregister()
            HotkeyManager.shared.onHotkeyPressed = nil
        }
    }
}
