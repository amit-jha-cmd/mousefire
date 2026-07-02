import AppKit
import ApplicationServices
import MouseFireKit

/// Scroll mode: shows a small no-dim HUD and turns the arrow / H-J-K-L keys into scroll-wheel
/// events at the cursor (the OS's key-repeat gives continuous scrolling). Esc exits. Reuses
/// the shared `OverlaySession` for the panel + consuming event tap.
@MainActor
final class ScrollController {
    /// Invoked when scroll mode can't start because Accessibility isn't granted.
    var onNeedsAccessibility: (() -> Void)?

    private let store: SettingsStore
    private let session = OverlaySession()

    init(store: SettingsStore) {
        self.store = store
        session.keyHandler = { [weak self] keyCode, _ in self?.handleKey(keyCode) ?? false }
    }

    var isShowing: Bool { session.isShowing }

    func hide() {
        session.stop()
    }

    func show() {
        guard !session.isShowing else { return }
        // The consuming tap and the synthetic scroll events both need Accessibility.
        guard AXIsProcessTrusted() else { onNeedsAccessibility?(); return }

        var theme = store.settings.theme
        theme.dim = 0 // don't obscure what you're scrolling
        guard session.start(theme: theme, content: .scroll) != nil else {
            onNeedsAccessibility?()
            return
        }
    }

    private func handleKey(_ keyCode: UInt16) -> Bool {
        if keyCode == KeyCodes.escape {
            DispatchQueue.main.async { [weak self] in self?.hide() }
            return true
        }
        if let direction = store.settings.scroll.direction(for: keyCode) {
            ScrollSynthesizer.scroll(direction)
            session.bumpActivity()
        }
        return true // modal: consume every key while scrolling, Esc to exit
    }
}
