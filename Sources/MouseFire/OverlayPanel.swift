import AppKit
import CoreGraphics

/// A borderless, transparent, non-activating overlay window.
///
/// It floats above other apps — including full-screen Spaces — but never becomes key or
/// main, so showing it does not deactivate whatever the user is working in. All keyboard
/// input is handled out-of-band by the event tap, so the panel ignores mouse events and
/// stays out of the responder chain entirely.
final class OverlayPanel: NSPanel {
    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        // Sit at the assistive-technology level. MouseFire *is* an assistive pointer tool,
        // so this is the semantically correct home — and it sits above the `.screenSaver`
        // level used by ordinary always-on-top utilities, which otherwise tie with (and can
        // cover) us. It stays deliberately below secure system UI (password / login /
        // screen-lock prompts and the volume/brightness HUD), which must always remain able
        // to draw over the overlay.
        level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.assistiveTechHighWindow)))
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = true
        isFloatingPanel = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}
