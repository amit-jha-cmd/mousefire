import AppKit
import SwiftUI

/// Owns the Practice window. Like the Settings window, MouseFire is a menu-bar agent, so it
/// activates itself briefly so the window can become key and receive the practice clicks.
@MainActor
final class PracticeWindowController {
    private let scores: PracticeScoreStore
    private var window: NSWindow?

    init(scores: PracticeScoreStore) {
        self.scores = scores
    }

    func show() {
        if window == nil {
            let hosting = NSHostingController(rootView: PracticeView(scores: scores))
            let window = NSWindow(contentViewController: hosting)
            window.title = "MouseFire Practice"
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            window.isReleasedWhenClosed = false
            window.setContentSize(NSSize(width: 760, height: 580))
            window.center()
            self.window = window
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}
