import AppKit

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
        level = .screenSaver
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
