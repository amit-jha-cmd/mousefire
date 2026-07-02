// MARK: - Theme (colours)
//
// Colours are stored as plain RGBA components (not SwiftUI/AppKit `Color`) so the kit stays
// framework-free and the theme is `Codable` for persistence. The app converts to `Color`
// at the rendering boundary.

/// An RGBA colour with components clamped to 0...1.
public struct RGBAColor: Codable, Equatable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double
    public var alpha: Double

    public init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
        func clamp(_ v: Double) -> Double { Swift.min(Swift.max(v, 0), 1) }
        self.red = clamp(red)
        self.green = clamp(green)
        self.blue = clamp(blue)
        self.alpha = clamp(alpha)
    }
}

/// The overlay colour scheme. Every user-tunable colour lives here.
public struct Theme: Codable, Equatable, Sendable {
    /// Scrim darkness behind the grid (0 = clear, 1 = black).
    public var dim: Double
    /// Grid cell border at non-final levels.
    public var cellBorder: RGBAColor
    /// Grid cell border at the final level (signals the next press clicks).
    public var finalLevelTint: RGBAColor
    /// Cell label text and its background chip.
    public var labelText: RGBAColor
    public var labelBackground: RGBAColor
    /// Smart-mode hint badge text and background.
    public var hintText: RGBAColor
    public var hintBackground: RGBAColor
    /// Border around the magnifier loupe.
    public var loupeBorder: RGBAColor

    public init(
        dim: Double,
        cellBorder: RGBAColor,
        finalLevelTint: RGBAColor,
        labelText: RGBAColor,
        labelBackground: RGBAColor,
        hintText: RGBAColor,
        hintBackground: RGBAColor,
        loupeBorder: RGBAColor
    ) {
        self.dim = Swift.min(Swift.max(dim, 0), 1)
        self.cellBorder = cellBorder
        self.finalLevelTint = finalLevelTint
        self.labelText = labelText
        self.labelBackground = labelBackground
        self.hintText = hintText
        self.hintBackground = hintBackground
        self.loupeBorder = loupeBorder
    }

    public static let standard = Theme(
        dim: 0.25,
        cellBorder: RGBAColor(red: 1, green: 1, blue: 1, alpha: 0.28),
        finalLevelTint: RGBAColor(red: 0.30, green: 0.85, blue: 0.40, alpha: 0.75),
        labelText: RGBAColor(red: 1, green: 1, blue: 1),
        labelBackground: RGBAColor(red: 0, green: 0, blue: 0, alpha: 0.60),
        hintText: RGBAColor(red: 0, green: 0, blue: 0),
        hintBackground: RGBAColor(red: 1, green: 0.85, blue: 0.10),
        loupeBorder: RGBAColor(red: 1, green: 0.85, blue: 0.10, alpha: 0.90)
    )
}
