import AppKit
import CoreGraphics

/// Owns the status-bar item and its menu. The menu is rebuilt each time it opens so the
/// permission statuses are always current, with the shortest path to granting them.
@MainActor
final class MenuBarController: NSObject, NSMenuDelegate {
    private let statusItem: NSStatusItem
    private let accessibility: AccessibilityAuthorizer

    /// Called when the user picks "Settings…".
    var onOpenSettings: (() -> Void)?
    /// Called when the user picks "Practice…".
    var onOpenPractice: (() -> Void)?

    init(accessibility: AccessibilityAuthorizer) {
        self.accessibility = accessibility
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()
        configureButton()

        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        rebuild(menu)
    }

    private func configureButton() {
        guard let button = statusItem.button else { return }
        if let symbol = NSImage(systemSymbolName: "cursorarrow.click.2", accessibilityDescription: "MouseFire") {
            button.image = symbol
        } else {
            button.title = "MF"
        }
    }

    // MARK: NSMenuDelegate

    func menuNeedsUpdate(_ menu: NSMenu) {
        accessibility.refresh()
        rebuild(menu)
    }

    // MARK: Menu construction

    private func rebuild(_ menu: NSMenu) {
        menu.removeAllItems()

        let header = NSMenuItem(title: "MouseFire", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)

        let shortcuts = NSMenuItem(title: "Grid ⌃⌥⌘M   ·   Smart ⌃⌥⌘F   ·   Scroll ⌃⌥⌘S", action: nil, keyEquivalent: "")
        shortcuts.isEnabled = false
        menu.addItem(shortcuts)

        menu.addItem(.separator())

        let practiceItem = NSMenuItem(title: "Practice…", action: #selector(openPractice), keyEquivalent: "")
        practiceItem.target = self
        menu.addItem(practiceItem)

        let settingsItem = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        menu.addItem(.separator())

        // Accessibility (required).
        addStatusRow(
            to: menu,
            granted: accessibility.isTrusted,
            grantedTitle: "Accessibility: Granted",
            missingTitle: "Accessibility: Not granted (required)"
        )
        if !accessibility.isTrusted {
            addAction(to: menu, title: "Grant Accessibility…", selector: #selector(grantAccessibility))
        }
        addAction(to: menu, title: "Open Accessibility Settings…", selector: #selector(openAccessibilitySettings))

        menu.addItem(.separator())

        // Screen Recording (optional — only powers the grid loupe).
        addStatusRow(
            to: menu,
            granted: CGPreflightScreenCaptureAccess(),
            grantedTitle: "Screen Recording: Granted",
            missingTitle: "Screen Recording: Off (loupe disabled)"
        )
        addAction(to: menu, title: "Open Screen Recording Settings…", selector: #selector(openScreenRecordingSettings))

        menu.addItem(.separator())

        menu.addItem(
            NSMenuItem(title: "Quit MouseFire", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        )
    }

    private func addStatusRow(to menu: NSMenu, granted: Bool, grantedTitle: String, missingTitle: String) {
        let item = NSMenuItem(title: granted ? grantedTitle : missingTitle, action: nil, keyEquivalent: "")
        item.isEnabled = false
        if let symbol = NSImage(
            systemSymbolName: granted ? "checkmark.circle" : "exclamationmark.triangle",
            accessibilityDescription: nil
        ) {
            item.image = symbol
        }
        menu.addItem(item)
    }

    private func addAction(to menu: NSMenu, title: String, selector: Selector) {
        let item = NSMenuItem(title: title, action: selector, keyEquivalent: "")
        item.target = self
        menu.addItem(item)
    }

    // MARK: Actions

    @objc private func openSettings() {
        onOpenSettings?()
    }

    @objc private func openPractice() {
        onOpenPractice?()
    }

    @objc private func grantAccessibility() {
        accessibility.promptIfNeeded()
    }

    @objc private func openAccessibilitySettings() {
        open("x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
    }

    @objc private func openScreenRecordingSettings() {
        open("x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")
    }

    private func open(_ urlString: String) {
        guard let url = URL(string: urlString) else { return }
        NSWorkspace.shared.open(url)
    }
}
