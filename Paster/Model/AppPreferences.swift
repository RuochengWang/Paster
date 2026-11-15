import Foundation
import AppKit

struct AppPreferences: Equatable {
    var retentionDays = 3
    var excludedApps: [String] = []
    var shortcut = KeyboardShortcut()
    var launchAtLogin = false

    init() {}

    init(defaults: UserDefaults, launchAtLogin: Bool) {
        let rawRetention = defaults.integer(forKey: "com.paster.retentionDays")
        retentionDays = [1, 3, 5].contains(rawRetention) ? rawRetention : 3
        excludedApps = defaults.stringArray(forKey: "com.paster.excludedApps") ?? []
        let rawKey = defaults.integer(forKey: "com.paster.hotkeyKeyCode")
        let rawModifiers = defaults.integer(forKey: "com.paster.hotkeyModifiers")
        shortcut = KeyboardShortcut(keyCode: UInt16(clamping: rawKey), modifierFlags: NSEvent.ModifierFlags(rawValue: UInt(clamping: rawModifiers)))
        self.launchAtLogin = launchAtLogin
    }

    func save(to defaults: UserDefaults) {
        defaults.set([1, 3, 5].contains(retentionDays) ? retentionDays : 3, forKey: "com.paster.retentionDays")
        defaults.set(excludedApps, forKey: "com.paster.excludedApps")
        defaults.set(Int(shortcut.keyCode), forKey: "com.paster.hotkeyKeyCode")
        defaults.set(Int(shortcut.normalizedModifiers.rawValue), forKey: "com.paster.hotkeyModifiers")
    }
}
