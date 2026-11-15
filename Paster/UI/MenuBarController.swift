import AppKit
import SwiftUI

@MainActor
class MenuBarController: NSObject {
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var settingsWindow: NSWindow?
    private var aboutWindow: NSWindow?

    let dataStore = DataStore()
    let clipboardMonitor = ClipboardMonitor()

    func setup() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem.button {
            button.image = NSImage(
                systemSymbolName: "clipboard.fill",
                accessibilityDescription: "Paster"
            )
            button.action = #selector(togglePopover)
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        popover = NSPopover()
        popover.contentSize = NSSize(width: 360, height: 340)
        popover.behavior = .transient
        popover.animates = true
        let contentView = ContentView(openSettings: { [weak self] in
            self?.openSettings()
        }, onCopy: { [weak self] item in
            self?.restoreItem(item)
        }).environmentObject(dataStore)

        popover.contentViewController = NSHostingController(rootView: contentView)

        clipboardMonitor.start(dataStore: dataStore)

        if let iconUrl = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
           let icon = NSImage(contentsOf: iconUrl) {
            NSApp.applicationIconImage = icon
        }

        HotkeyManager.shared.onHotkeyPressed = { [weak self] in
            self?.togglePopoverViaHotkey()
        }
        loadAndRegisterHotkey()
    }

    private func loadAndRegisterHotkey() {
        let preferences = AppPreferences(defaults: .standard, launchAtLogin: false)
        try? HotkeyManager.shared.register(preferences.shortcut)
    }

    private func restoreItem(_ item: ClipboardItem) {
        do {
            try clipboardMonitor.restore(item)
            popover.performClose(nil)
        } catch {
            popover.performClose(nil)
            let alert = NSAlert()
            alert.messageText = "Unable to Copy"
            alert.informativeText = error.localizedDescription
            alert.runModal()
        }
    }

    @objc private func togglePopoverViaHotkey() {
        guard let button = statusItem?.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            NSApp.activate()
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }

    @objc private func togglePopover(_ sender: NSStatusBarButton) {
        let event = NSApp.currentEvent

        if event?.type == .rightMouseUp {
            showMenu()
            return
        }

        if popover.isShown {
            popover.performClose(sender)
        } else {
            popover.show(relativeTo: sender.bounds, of: sender, preferredEdge: .minY)
        }
    }

    private func showMenu() {
        let menu = NSMenu()

        let settingsItem = NSMenuItem(
            title: "About Paster",
            action: #selector(openAbout),
            keyEquivalent: ""
        )
        settingsItem.target = self
        menu.addItem(settingsItem)

        menu.addItem(NSMenuItem.separator())

        let prefsItem = NSMenuItem(
            title: "Settings...",
            action: #selector(openSettings),
            keyEquivalent: ","
        )
        prefsItem.target = self
        menu.addItem(prefsItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(
            title: "Quit Paster",
            action: #selector(quitApp),
            keyEquivalent: "q"
        )
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func openAbout() {
        popover.performClose(nil)
        NSApp.activate()
        if let existing = aboutWindow {
            existing.makeKeyAndOrderFront(nil)
            return
        }

        let hostingView = NSHostingView(rootView: AboutView())
        hostingView.translatesAutoresizingMaskIntoConstraints = false

        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: hostingView.fittingSize),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "About Paster"
        window.contentView = hostingView
        window.center()
        window.isReleasedWhenClosed = false
        window.autorecalculatesKeyViewLoop = true
        window.makeKeyAndOrderFront(nil)
        aboutWindow = window
    }

    @objc private func openSettings() {
        popover.performClose(nil)
        NSApp.activate()
        if let existing = settingsWindow, existing.isVisible {
            existing.makeKeyAndOrderFront(nil)
            return
        }

        let settingsView = SettingsView().environmentObject(dataStore)

        let hostingView = NSHostingView(rootView: settingsView)
        hostingView.translatesAutoresizingMaskIntoConstraints = false

        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: hostingView.fittingSize),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Paster Settings"
        window.contentView = hostingView
        window.center()
        window.isReleasedWhenClosed = false
        window.autorecalculatesKeyViewLoop = true
        window.makeKeyAndOrderFront(nil)
        settingsWindow = window
    }

    @objc private func quitApp() {
        clipboardMonitor.stop()
        HotkeyManager.shared.unregister()
        NSApp.terminate(nil)
    }
}
