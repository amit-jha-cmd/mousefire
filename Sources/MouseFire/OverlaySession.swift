import AppKit
import CoreGraphics
import SwiftUI
import MouseFireKit

/// Shared overlay plumbing used by both modes (grid and hints): it owns the non-activating
/// panel, the consuming event tap, the active-screen lookup, and the inactivity failsafe.
/// A mode controller drives it by supplying a `keyHandler` and pushing render content — it
/// is the "mode-pluggable" seam the architecture was designed around.
@MainActor
final class OverlaySession {
    let viewModel = OverlayViewModel(model: OverlayRenderModel(theme: .standard, content: .hints([])))

    private var panel: OverlayPanel?
    private(set) var screen: ActiveScreen?
    /// The single outstanding inactivity-failsafe; cancelled and replaced on each keypress
    /// so we never accumulate pending blocks.
    private var failsafe: DispatchWorkItem?
    /// Observes app activations so we can re-assert front ordering while the overlay is up.
    private var activationObserver: NSObjectProtocol?

    /// Seconds of total inactivity after which the overlay auto-dismisses (failsafe so a
    /// keyboard-consuming overlay can never get stuck). Resets on every `bumpActivity()`.
    var inactivityTimeout: TimeInterval = 60
    /// Routes a captured key (+ its modifiers) to the active mode; returns whether to consume.
    var keyHandler: ((UInt16, KeyModifiers) -> Bool)?
    /// Called when the overlay auto-dismisses due to inactivity, so the owner can reset.
    var onAutoDismiss: (() -> Void)?

    private lazy var tap = EventTapController(onKeyDown: { [weak self] keyCode, flags in
        guard let self, self.isShowing else { return false }
        return self.keyHandler?(keyCode, KeyModifiers(flags)) ?? false
    })

    var isShowing: Bool { panel != nil }

    /// Show the overlay on the active screen with initial `content`. Returns the screen, or
    /// `nil` if there is none or the event tap could not start (missing Accessibility).
    func start(theme: Theme, content: OverlayContent) -> ActiveScreen? {
        guard panel == nil, let active = ScreenLocator.active() else { return nil }

        viewModel.model = OverlayRenderModel(theme: theme, content: content)

        let panel = OverlayPanel(contentRect: active.cocoaFrame)
        let host = NSHostingView(rootView: OverlayView(viewModel: viewModel))
        host.autoresizingMask = [.width, .height]
        panel.contentView = host
        panel.setFrame(active.cocoaFrame, display: true)
        panel.orderFrontRegardless()

        self.panel = panel
        self.screen = active
        observeAppActivation()

        guard tap.start() else {
            teardown()
            return nil
        }
        bumpActivity()
        return active
    }

    /// While the overlay is up, another app activating (or re-stacking its own always-on-top
    /// window) can slip above us when it shares our window level. Re-assert front ordering on
    /// each activation so the overlay stays visible. `orderFrontRegardless` only re-stacks
    /// within the panel's own level, so a *higher*-level window (e.g. a secure password
    /// prompt) still correctly covers the overlay — we never fight system UI.
    private func observeAppActivation() {
        activationObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.isShowing else { return }
                self.panel?.orderFrontRegardless()
            }
        }
    }

    func update(theme: Theme, content: OverlayContent) {
        viewModel.model = OverlayRenderModel(theme: theme, content: content)
    }

    func stop() {
        teardown()
    }

    /// Reset the inactivity failsafe; if nothing happens within the timeout, auto-dismiss.
    func bumpActivity() {
        failsafe?.cancel()
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                guard let self, self.isShowing else { return }
                self.teardown()
                self.onAutoDismiss?()
            }
        }
        failsafe = work
        DispatchQueue.main.asyncAfter(deadline: .now() + inactivityTimeout, execute: work)
    }

    private func teardown() {
        failsafe?.cancel()
        failsafe = nil
        if let activationObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(activationObserver)
            self.activationObserver = nil
        }
        tap.stop()
        panel?.orderOut(nil)
        panel = nil
        screen = nil
    }
}

/// Maps the OS event modifier flags to the kit's `KeyModifiers`.
private extension KeyModifiers {
    init(_ flags: CGEventFlags) {
        self.init(
            control: flags.contains(.maskControl),
            option: flags.contains(.maskAlternate),
            command: flags.contains(.maskCommand),
            shift: flags.contains(.maskShift)
        )
    }
}
