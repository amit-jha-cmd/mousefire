import ApplicationServices
import Foundation

/// Tracks the app's **Accessibility (TCC)** trust — the single runtime permission
/// MouseFire needs. It gates both the consuming event tap and synthetic clicks; without
/// it, those APIs silently fail. macOS does not notify us when the user toggles the
/// grant, so we poll briefly after prompting and also refresh on demand (e.g. when the
/// menu opens).
@MainActor
final class AccessibilityAuthorizer {
    /// Latest known trust state. Updated by `refresh()` / polling.
    private(set) var isTrusted: Bool

    /// Called on the main actor whenever the trust state changes.
    var onChange: ((Bool) -> Void)?

    private var polling = false

    init() {
        isTrusted = AXIsProcessTrusted()
    }

    /// Re-read the current trust state, notifying `onChange` if it changed.
    @discardableResult
    func refresh() -> Bool {
        let current = AXIsProcessTrusted()
        if current != isTrusted {
            isTrusted = current
            onChange?(current)
        }
        return current
    }

    /// If not yet trusted, show the system prompt that deep-links to
    /// System Settings → Privacy & Security → Accessibility, then poll for the grant.
    func promptIfNeeded() {
        guard !isTrusted else { return }
        // `kAXTrustedCheckOptionPrompt` is imported as a mutable C global, which Swift 6
        // rejects as not concurrency-safe. Its documented, stable value is this string.
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
        startPolling()
    }

    /// Poll once per second until the grant is detected (TCC sends no notification).
    /// Implemented as a self-rescheduling main-queue hop to stay free of the
    /// non-Sendable `Timer` type under Swift 6 strict concurrency.
    private func startPolling() {
        guard !polling else { return }
        polling = true
        schedulePoll()
    }

    private func schedulePoll() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            // Runs on the main queue, i.e. the main actor's executor.
            MainActor.assumeIsolated {
                guard let self, self.polling else { return }
                if self.refresh() {
                    self.polling = false
                } else {
                    self.schedulePoll()
                }
            }
        }
    }
}
