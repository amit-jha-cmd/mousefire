import AppKit
import SwiftUI

/// Owns the Settings window. Because MouseFire is a menu-bar agent (no Dock icon), it must
/// briefly activate itself so the window can become key — required for the grid-key recorder
/// to receive key presses.
@MainActor
final class PreferencesWindowController {
    private let store: SettingsStore
    private var window: NSWindow?

    init(store: SettingsStore) {
        self.store = store
    }

    func show() {
        if window == nil {
            let hosting = NSHostingController(rootView: PreferencesView(store: store))
            let window = NSWindow(contentViewController: hosting)
            window.title = "MouseFire Settings"
            window.styleMask = [.titled, .closable, .miniaturizable]
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}
