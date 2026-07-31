import AppKit
import Combine
import MouseFireKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let accessibility = AccessibilityAuthorizer()
    private let settings = SettingsStore()
    private let practiceScores = PracticeScoreStore()
    private lazy var grid = GridController(store: settings)
    private lazy var hints = HintController(store: settings)
    private lazy var scroll = ScrollController(store: settings)
    private lazy var preferences = PreferencesWindowController(store: settings)
    private lazy var practice = PracticeWindowController(scores: practiceScores)
    private let hotkeys = HotkeyManager()
    private let doubleTap = DoubleTapHotkeyMonitor()
    private var menuBar: MenuBarController?

    private var registeredHotkeys: HotkeySet?
    private var cancellables = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        menuBar = MenuBarController(accessibility: accessibility)
        menuBar?.onOpenSettings = { [weak self] in self?.preferences.show() }
        menuBar?.onOpenPractice = { [weak self] in self?.practice.show() }

        let prompt: () -> Void = { [weak self] in self?.accessibility.promptIfNeeded() }
        grid.onNeedsAccessibility = prompt
        hints.onNeedsAccessibility = prompt
        scroll.onNeedsAccessibility = prompt

        // Accessibility is required for every mode, so ask up front.
        accessibility.promptIfNeeded()

        // The double-tap monitor watches modifier taps globally (passive); it does nothing
        // until a double-tap hotkey is registered.
        doubleTap.start()

        // Register the activation hotkeys from settings now, and re-register whenever the
        // user changes them (the publisher delivers the current value on subscription).
        settings.$settings
            .sink { [weak self] newSettings in
                guard let self, newSettings.hotkeys != self.registeredHotkeys else { return }
                self.registerHotkeys(newSettings.hotkeys)
            }
            .store(in: &cancellables)
    }

    /// (Re)register the three activation hotkeys. Entering one mode dismisses the others so
    /// only one overlay is ever live.
    private func registerHotkeys(_ set: HotkeySet) {
        hotkeys.unregisterAll()
        doubleTap.unregisterAll()
        register(set.grid) { [weak self] in
            self?.hints.hide(); self?.scroll.hide(); self?.grid.show()
        }
        register(set.smart) { [weak self] in
            self?.grid.hide(); self?.scroll.hide(); self?.hints.show()
        }
        register(set.scroll) { [weak self] in
            self?.grid.hide(); self?.hints.hide(); self?.scroll.show()
        }
        registeredHotkeys = set
    }

    /// Route a hotkey to Carbon (chord) or the double-tap monitor, by its trigger.
    private func register(_ hotkey: Hotkey, action: @escaping () -> Void) {
        switch hotkey.trigger {
        case let .chord(keyCode, modifiers):
            hotkeys.register(keyCode: keyCode, modifiers: modifiers, action: action)
        case let .doubleTap(modifier):
            doubleTap.register(modifier, action: action)
        }
    }
}
