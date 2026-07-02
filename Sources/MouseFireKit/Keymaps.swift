// MARK: - Key codes
//
// A `KeyCode` is a hardware virtual key code as reported by the keyboard. We use the raw
// `UInt16` type (identical to CoreGraphics' `CGKeyCode`) so the kit stays free of any
// framework dependency and remains trivially unit-testable.
//
// Selection is intentionally **position-based**, not character-based: the 3×3 grid maps to
// the physical Q/W/E – A/S/D – Z/X/C key cluster so the keys mirror cell positions on
// screen. That makes navigation layout-robust (the same physical triangle of keys always
// means the same spatial region). Displayed labels assume an ANSI/QWERTY layout; per-layout
// label translation is a future enhancement.
public typealias KeyCode = UInt16

/// Named ANSI virtual key codes for every key MouseFire reacts to.
public enum KeyCodes {
    // 3×3 grid cluster.
    public static let a: KeyCode = 0
    public static let s: KeyCode = 1
    public static let d: KeyCode = 2
    public static let z: KeyCode = 6
    public static let x: KeyCode = 7
    public static let c: KeyCode = 8
    public static let q: KeyCode = 12
    public static let w: KeyCode = 13
    public static let e: KeyCode = 14

    // Control keys.
    public static let returnKey: KeyCode = 36
    public static let space: KeyCode = 49
    public static let delete: KeyCode = 51 // Backspace
    public static let escape: KeyCode = 53
}

/// The default key/label set and the grid spec derived from it.
///
/// `gridKeys` is the *single source of truth*: the on-screen labels and the keycode→cell
/// mapping both come from this array, so they can never drift apart.
public enum Keymaps {
    /// 3×3 grid, row-major from the top-left, mapped to the spatial key cluster.
    public static let gridKeys: [KeyLabel] = [
        KeyLabel(KeyCodes.q, "Q"), KeyLabel(KeyCodes.w, "W"), KeyLabel(KeyCodes.e, "E"),
        KeyLabel(KeyCodes.a, "A"), KeyLabel(KeyCodes.s, "S"), KeyLabel(KeyCodes.d, "D"),
        KeyLabel(KeyCodes.z, "Z"), KeyLabel(KeyCodes.x, "X"), KeyLabel(KeyCodes.c, "C"),
    ]

    /// Every level is the same recursive 3×3 grid.
    public static let grid = GridSpec(rows: 3, cols: 3, keys: gridKeys)
}
