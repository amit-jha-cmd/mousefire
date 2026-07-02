import CoreGraphics

// MARK: - Typed coordinate spaces
//
// macOS exposes two *global* coordinate systems that look identical (both are CGFloat
// x/y pairs) but disagree about where the origin is and which way y grows. Mixing them
// is the single most common source of "click landed in the wrong place" bugs, so we
// give each its own type and never convert implicitly.

/// A point in **Quartz global display coordinates**: origin at the top-left of the
/// primary display, +x to the right, +y **downward**, measured in points (not pixels).
///
/// This is the space used by `CGEvent` mouse positions and `CGDisplayBounds`, so every
/// geometry and click calculation lives here and can be posted to the event system
/// with no further conversion. Retina scale never enters this space — points only.
public struct CGScreenPoint: Equatable, Sendable {
    public var x: CGFloat
    public var y: CGFloat

    public init(x: CGFloat, y: CGFloat) {
        self.x = x
        self.y = y
    }

    /// Bridge to a raw `CGPoint` for the AppKit/CoreGraphics boundary only.
    public var cgPoint: CGPoint { CGPoint(x: x, y: y) }
}

/// A rectangle in Quartz global display coordinates (see `CGScreenPoint`).
public struct CGScreenRect: Equatable, Sendable {
    public var x: CGFloat
    public var y: CGFloat
    public var width: CGFloat
    public var height: CGFloat

    public init(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public init(_ rect: CGRect) {
        self.init(x: rect.origin.x, y: rect.origin.y, width: rect.size.width, height: rect.size.height)
    }

    public var minX: CGFloat { x }
    public var minY: CGFloat { y }
    public var maxX: CGFloat { x + width }
    public var maxY: CGFloat { y + height }
    public var midX: CGFloat { x + width / 2 }
    public var midY: CGFloat { y + height / 2 }

    /// Geometric center — the point we click when the user confirms a selection.
    public var center: CGScreenPoint { CGScreenPoint(x: midX, y: midY) }

    /// Bridge to a raw `CGRect` for the AppKit/CoreGraphics boundary only.
    public var cgRect: CGRect { CGRect(x: x, y: y, width: width, height: height) }

    /// Translate by an offset (used to map a global rect into a panel's local space).
    public func offsetBy(dx: CGFloat, dy: CGFloat) -> CGScreenRect {
        CGScreenRect(x: x + dx, y: y + dy, width: width, height: height)
    }

    /// Express this rect relative to `origin` (e.g. an enclosing screen's top-left).
    /// Both this rect and `origin` are in the same top-left Quartz space, so the result
    /// is a top-left-origin local rect — exactly what SwiftUI drawing expects.
    public func local(to origin: CGScreenPoint) -> CGScreenRect {
        offsetBy(dx: -origin.x, dy: -origin.y)
    }

    /// Whether `point` lies within this rect (min-inclusive, max-exclusive).
    public func contains(_ point: CGScreenPoint) -> Bool {
        point.x >= minX && point.x < maxX && point.y >= minY && point.y < maxY
    }

    /// Clamp `point` to lie within this rect, keeping it one point inside the far edges
    /// so a resulting click never lands on the exclusive screen boundary.
    public func clamping(_ point: CGScreenPoint) -> CGScreenPoint {
        CGScreenPoint(
            x: Swift.min(Swift.max(point.x, minX), maxX - 1),
            y: Swift.min(Swift.max(point.y, minY), maxY - 1)
        )
    }

    /// Whether this rect overlaps `other` (used to keep only on-screen AX elements).
    public func intersects(_ other: CGScreenRect) -> Bool {
        minX < other.maxX && maxX > other.minX && minY < other.maxY && maxY > other.minY
    }
}

/// A point in **AppKit global coordinates**: origin at the bottom-left of the primary
/// display, +y **upward**. Used only to position `NSWindow`s, which speak this space.
public struct CocoaPoint: Equatable, Sendable {
    public var x: CGFloat
    public var y: CGFloat

    public init(x: CGFloat, y: CGFloat) {
        self.x = x
        self.y = y
    }

    public var cgPoint: CGPoint { CGPoint(x: x, y: y) }
}

/// A rectangle in AppKit global coordinates (see `CocoaPoint`).
public struct CocoaRect: Equatable, Sendable {
    public var x: CGFloat
    public var y: CGFloat
    public var width: CGFloat
    public var height: CGFloat

    public init(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public init(_ rect: CGRect) {
        self.init(x: rect.origin.x, y: rect.origin.y, width: rect.size.width, height: rect.size.height)
    }

    public var maxY: CGFloat { y + height }
    public var cgRect: CGRect { CGRect(x: x, y: y, width: width, height: height) }
}

// MARK: - Converter

/// Converts between AppKit (bottom-left) and Quartz (top-left) global spaces.
///
/// The transform is a single vertical reflection about the primary display's height:
/// the two spaces share their x-axis and the primary display's origin, so flipping y
/// by `primaryHeight` maps any global point — including points on secondary displays
/// with negative or large coordinates — between the two systems.
///
/// `primaryHeight` is the height in points of the *primary* display: the one whose
/// AppKit frame origin is (0, 0) and whose `CGDisplayBounds` origin is (0, 0).
///
/// > Note: The hot path (drawing + clicking) pairs `CGDisplayBounds` with
/// > `NSScreen.frame` directly and never needs this converter. It exists as a verified,
/// > tested fallback for deriving a display's Quartz bounds from its AppKit frame.
public struct CoordinateConverter: Sendable {
    public let primaryHeight: CGFloat

    public init(primaryHeight: CGFloat) {
        precondition(primaryHeight > 0, "primary display height must be positive")
        self.primaryHeight = primaryHeight
    }

    public func toCG(_ point: CocoaPoint) -> CGScreenPoint {
        CGScreenPoint(x: point.x, y: primaryHeight - point.y)
    }

    public func toCocoa(_ point: CGScreenPoint) -> CocoaPoint {
        CocoaPoint(x: point.x, y: primaryHeight - point.y)
    }

    public func toCG(_ rect: CocoaRect) -> CGScreenRect {
        // The rect's top edge in Cocoa is maxY; in Quartz that becomes the origin.
        CGScreenRect(x: rect.x, y: primaryHeight - rect.maxY, width: rect.width, height: rect.height)
    }

    public func toCocoa(_ rect: CGScreenRect) -> CocoaRect {
        CocoaRect(x: rect.x, y: primaryHeight - rect.maxY, width: rect.width, height: rect.height)
    }
}
