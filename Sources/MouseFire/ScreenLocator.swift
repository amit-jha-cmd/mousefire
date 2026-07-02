import AppKit
import ApplicationServices
import MouseFireKit

/// The screen MouseFire should operate on for a session, in both coordinate systems.
struct ActiveScreen {
    let nsScreen: NSScreen
    /// AppKit frame (bottom-left origin) — used to position the overlay panel.
    let cocoaFrame: NSRect
    /// Quartz bounds (top-left origin) — used for all geometry and clicks.
    let cgBounds: CGScreenRect
}

/// Finds the "active" screen without relying on the mouse, which is the whole point of a
/// keyboard-driven tool. Falls back gracefully so it always returns a screen when one
/// exists.
enum ScreenLocator {

    /// Resolution order:
    /// 1. The screen containing the frontmost app's focused window (via Accessibility).
    /// 2. The main screen (the one with the active/key window).
    /// 3. The first available screen.
    static func active() -> ActiveScreen? {
        let screen = focusedWindowScreen() ?? NSScreen.main ?? NSScreen.screens.first
        guard let screen else { return nil }
        return ActiveScreen(nsScreen: screen, cocoaFrame: screen.frame, cgBounds: cgBounds(of: screen))
    }

    // MARK: Quartz bounds for a screen

    /// The screen's bounds in Quartz top-left coordinates. Prefers `CGDisplayBounds`
    /// (already top-left) and only falls back to flipping the AppKit frame if the
    /// display id is somehow unavailable.
    static func cgBounds(of screen: NSScreen) -> CGScreenRect {
        if let id = displayID(of: screen) {
            return CGScreenRect(CGDisplayBounds(id))
        }
        let primaryHeight = NSScreen.screens.first(where: { $0.frame.origin == .zero })?.frame.height
            ?? screen.frame.height
        return CoordinateConverter(primaryHeight: primaryHeight).toCG(CocoaRect(screen.frame))
    }

    static func displayID(of screen: NSScreen) -> CGDirectDisplayID? {
        let key = NSDeviceDescriptionKey("NSScreenNumber")
        return (screen.deviceDescription[key] as? NSNumber)?.uint32Value
    }

    // MARK: Accessibility-based focused window lookup

    private static func focusedWindowScreen() -> NSScreen? {
        guard AXIsProcessTrusted(),
              let app = NSWorkspace.shared.frontmostApplication else { return nil }

        let axApp = AXUIElementCreateApplication(app.processIdentifier)
        // Bound every AX message so a hung/modal target app can't freeze the main actor.
        AXUIElementSetMessagingTimeout(axApp, 0.25)

        guard let window = copyAXObject(axApp, kAXFocusedWindowAttribute),
              CFGetTypeID(window) == AXUIElementGetTypeID() else { return nil }
        let axWindow = window as! AXUIElement // safe: type id checked above

        guard let position = copyAXPoint(axWindow, kAXPositionAttribute),
              let size = copyAXSize(axWindow, kAXSizeAttribute) else { return nil }

        // AX geometry is already in Quartz top-left coordinates.
        let center = CGScreenPoint(x: position.x + size.width / 2, y: position.y + size.height / 2)
        return NSScreen.screens.first { cgBounds(of: $0).contains(center) }
    }

    // MARK: AX helpers (robust against unexpected types — no blind force casts)

    private static func copyAXObject(_ element: AXUIElement, _ attribute: String) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return nil }
        return value
    }

    private static func copyAXPoint(_ element: AXUIElement, _ attribute: String) -> CGPoint? {
        guard let value = copyAXObject(element, attribute),
              CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
        var point = CGPoint.zero
        guard AXValueGetValue(value as! AXValue, .cgPoint, &point) else { return nil }
        return point
    }

    private static func copyAXSize(_ element: AXUIElement, _ attribute: String) -> CGSize? {
        guard let value = copyAXObject(element, attribute),
              CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
        var size = CGSize.zero
        guard AXValueGetValue(value as! AXValue, .cgSize, &size) else { return nil }
        return size
    }
}
