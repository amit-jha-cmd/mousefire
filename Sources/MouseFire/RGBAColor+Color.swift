import AppKit
import MouseFireKit
import SwiftUI

/// Bridges the kit's framework-free `RGBAColor` to SwiftUI `Color` (for rendering and the
/// Preferences colour pickers).
extension Color {
    init(_ rgba: RGBAColor) {
        self.init(.sRGB, red: rgba.red, green: rgba.green, blue: rgba.blue, opacity: rgba.alpha)
    }

    /// The colour's sRGB components. Falls back to opaque black if conversion fails.
    var rgba: RGBAColor {
        guard let resolved = NSColor(self).usingColorSpace(.sRGB) else {
            return RGBAColor(red: 0, green: 0, blue: 0, alpha: 1)
        }
        return RGBAColor(
            red: Double(resolved.redComponent),
            green: Double(resolved.greenComponent),
            blue: Double(resolved.blueComponent),
            alpha: Double(resolved.alphaComponent)
        )
    }
}
