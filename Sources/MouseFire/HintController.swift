import AppKit
import ApplicationServices
import MouseFireKit

/// Smart mode: scan the frontmost app for actionable elements, label each with a typed hint,
/// and activate the chosen one (left via AX press, right/double via synthetic click). Reuses
/// the shared `OverlaySession`; colours come from the live `SettingsStore`.
///
/// v1.1 first cut activates one element then dismisses; persistent re-scan is a follow-up.
@MainActor
final class HintController {
    /// Invoked when a session can't start because Accessibility isn't granted.
    var onNeedsAccessibility: (() -> Void)?

    private let store: SettingsStore
    private let session = OverlaySession()
    private let scanner = AXElementScanner()

    /// `targets[i]` is labelled by `labels[i]` (index-aligned).
    private var targets: [AXHintTarget] = []
    private var labels: [String] = []
    private var typed: [Character] = []

    private var origin = CGScreenPoint(x: 0, y: 0)
    private var screenBounds = CGScreenRect(x: 0, y: 0, width: 0, height: 0)

    init(store: SettingsStore) {
        self.store = store
        session.keyHandler = { [weak self] keyCode, modifiers in self?.handleKey(keyCode, modifiers) ?? false }
        session.onAutoDismiss = { [weak self] in self?.reset() }
    }

    private var theme: Theme { store.settings.theme }

    var isShowing: Bool { session.isShowing }

    func hide() {
        session.stop()
        reset()
    }

    func show() {
        guard !session.isShowing else { return }
        guard AXIsProcessTrusted() else { onNeedsAccessibility?(); return }
        guard let active = session.start(theme: theme, content: .hints([])) else {
            onNeedsAccessibility?()
            return
        }

        origin = CGScreenPoint(x: active.cgBounds.minX, y: active.cgBounds.minY)
        screenBounds = active.cgBounds

        let found = scanner.scan(within: active.cgBounds)
        guard !found.isEmpty else {
            // Nothing actionable here — don't leave an empty overlay capturing the keyboard.
            DispatchQueue.main.async { [weak self] in self?.hide() }
            return
        }

        targets = found
        typed = []
        labels = HintGenerator.labels(count: found.count, alphabet: HintKeymap.alphabet)
        session.update(theme: theme, content: hintContent())
    }

    private func handleKey(_ keyCode: UInt16, _ modifiers: KeyModifiers) -> Bool {
        if keyCode == KeyCodes.escape {
            DispatchQueue.main.async { [weak self] in self?.hide() }
            return true
        }

        if keyCode == KeyCodes.delete {
            if !typed.isEmpty {
                typed.removeLast()
                session.update(theme: theme, content: hintContent())
            }
            session.bumpActivity()
            return true
        }

        guard let character = HintKeymap.character(for: keyCode) else {
            return true // consume unknown keys while active so nothing leaks through
        }

        let candidate = typed + [character]
        let prefix = String(candidate)
        let matches = targets.indices.filter { labels[$0].hasPrefix(prefix) }

        guard !matches.isEmpty else {
            session.bumpActivity()
            return true // no hint matches; ignore but consume
        }

        typed = candidate

        if matches.count == 1, labels[matches[0]] == prefix {
            activate(targetIndex: matches[0], action: modifiers.clickAction)
        } else {
            session.update(theme: theme, content: hintContent())
            session.bumpActivity()
        }
        return true
    }

    private func activate(targetIndex: Int, action: ClickAction) {
        let target = targets[targetIndex]
        let bounds = screenBounds
        // Tear down first, then act: an AX press needs no overlay, and a fallback synthetic
        // click would pass through the click-through panel regardless.
        DispatchQueue.main.async { [weak self] in
            self?.hide()
            AXActioner.activate(target, action: action, screenBounds: bounds)
        }
    }

    private func hintContent() -> OverlayContent {
        let prefix = String(typed)
        var hints: [RenderHint] = []
        hints.reserveCapacity(targets.count)

        for index in targets.indices {
            let label = labels[index]
            guard prefix.isEmpty || label.hasPrefix(prefix) else { continue }
            let frame = targets[index].frame
            let anchor = HintLayout.anchor(element: frame, screen: screenBounds, inset: 2)
            let point = CGPoint(x: anchor.x - origin.x, y: anchor.y - origin.y)
            hints.append(RenderHint(id: index, label: label, matched: typed.count, point: point))
        }
        return .hints(hints)
    }

    private func reset() {
        targets = []
        labels = []
        typed = []
    }
}
