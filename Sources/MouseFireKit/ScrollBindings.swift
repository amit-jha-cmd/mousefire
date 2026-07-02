/// A scroll direction for scroll mode.
public enum ScrollDirection: Equatable, Sendable {
    case up
    case down
    case left
    case right
}

/// User-configurable key bindings for scroll mode. Each direction lists the key codes that
/// trigger it (position-based, like the rest of MouseFire).
public struct ScrollBindings: Codable, Equatable, Sendable {
    public var up: [KeyCode]
    public var down: [KeyCode]
    public var left: [KeyCode]
    public var right: [KeyCode]

    public init(up: [KeyCode], down: [KeyCode], left: [KeyCode], right: [KeyCode]) {
        self.up = up
        self.down = down
        self.left = left
        self.right = right
    }

    public func direction(for keyCode: KeyCode) -> ScrollDirection? {
        if up.contains(keyCode) { return .up }
        if down.contains(keyCode) { return .down }
        if left.contains(keyCode) { return .left }
        if right.contains(keyCode) { return .right }
        return nil
    }

    /// Defaults: the arrow keys plus the Vim-style H/J/K/L cluster.
    public static let standard = ScrollBindings(
        up: [126, 40],   // ↑ / K
        down: [125, 38], // ↓ / J
        left: [123, 4],  // ← / H
        right: [124, 37] // → / L
    )
}
