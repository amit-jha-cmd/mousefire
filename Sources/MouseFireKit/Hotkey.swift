/// How an activation hotkey is triggered.
public enum HotkeyTrigger: Codable, Equatable, Sendable {
    /// A key plus modifiers (a Carbon hotkey), e.g. ⌃⌥⌘M.
    case chord(keyCode: KeyCode, modifiers: KeyModifiers)
    /// A quick double-tap of a single modifier, e.g. ⌥⌥.
    case doubleTap(Modifier)
}

/// An activation hotkey: a trigger plus a human-readable display label.
public struct Hotkey: Codable, Equatable, Sendable {
    public var trigger: HotkeyTrigger
    public var label: String

    public init(trigger: HotkeyTrigger, label: String) {
        self.trigger = trigger
        self.label = label
    }

    public static func chord(keyCode: KeyCode, modifiers: KeyModifiers, key: String) -> Hotkey {
        Hotkey(trigger: .chord(keyCode: keyCode, modifiers: modifiers), label: modifiers.symbols + key)
    }

    public static func doubleTap(_ modifier: Modifier) -> Hotkey {
        Hotkey(trigger: .doubleTap(modifier), label: "Double " + modifier.symbol)
    }

    public var display: String { label }
}

/// The three activation hotkeys.
public struct HotkeySet: Codable, Equatable, Sendable {
    public var grid: Hotkey
    public var smart: Hotkey
    public var scroll: Hotkey

    public init(grid: Hotkey, smart: Hotkey, scroll: Hotkey) {
        self.grid = grid
        self.smart = smart
        self.scroll = scroll
    }

    /// Defaults: ⌃⌥⌘M (grid), ⌃⌥⌘F (Smart), ⌃⌥⌘S (scroll).
    public static let standard = HotkeySet(
        grid: .chord(keyCode: 46, modifiers: KeyModifiers(control: true, option: true, command: true), key: "M"),
        smart: .chord(keyCode: 3, modifiers: KeyModifiers(control: true, option: true, command: true), key: "F"),
        scroll: .chord(keyCode: 1, modifiers: KeyModifiers(control: true, option: true, command: true), key: "S")
    )
}
