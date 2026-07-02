import CoreGraphics

/// Pure layout math for Smart-mode hint badges — kept here so the placement is unit-tested
/// independently of the AX scan and the SwiftUI overlay.
public enum HintLayout {
    /// The anchor point for a hint badge: just inside the element's top-left corner,
    /// clamped to `screen` so a badge never renders off the edge. Global Quartz (top-left)
    /// coordinates; the host converts to panel-local by subtracting the screen origin.
    public static func anchor(element: CGScreenRect, screen: CGScreenRect, inset: CGFloat) -> CGScreenPoint {
        screen.clamping(CGScreenPoint(x: element.minX + inset, y: element.minY + inset))
    }
}
