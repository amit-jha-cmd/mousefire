import CoreGraphics

// MARK: - Click actions & modifiers

/// What kind of click a confirm produces.
public enum ClickAction: String, Codable, Equatable, Sendable {
    case left
    case right
    case double
}

/// The modifier keys held during a key press. Mapped from the OS event by the app.
public struct KeyModifiers: Equatable, Sendable, Codable {
    public var control: Bool
    public var option: Bool
    public var command: Bool
    public var shift: Bool

    public init(control: Bool = false, option: Bool = false, command: Bool = false, shift: Bool = false) {
        self.control = control
        self.option = option
        self.command = command
        self.shift = shift
    }

    public static let none = KeyModifiers()

    public var isEmpty: Bool { !control && !option && !command && !shift }

    /// Menu-style symbols in canonical order, e.g. "⌃⌥⌘".
    public var symbols: String {
        var result = ""
        if control { result += "⌃" }
        if option { result += "⌥" }
        if shift { result += "⇧" }
        if command { result += "⌘" }
        return result
    }

    /// The click action implied at confirm time: ⌃ → right-click, ⌥ → double-click, else
    /// left-click. (Mirrors macOS's native Control-click for right-click.)
    public var clickAction: ClickAction {
        if control { return .right }
        if option { return .double }
        return .left
    }
}

// MARK: - User settings

/// Persisted, user-editable configuration: which keys map to the grid cells and the colour
/// theme. Designed to round-trip through JSON and to fail safe — `sanitized()` repairs an
/// invalid key set rather than letting it crash a `GridSpec`.
public struct Settings: Codable, Equatable, Sendable {
    /// The nine grid keys, row-major from the top-left. Must be 9 with unique key codes.
    public var gridKeys: [KeyLabel]
    /// How many narrowing selections before a click. The `gridDepth`-th cell press clicks
    /// its center instead of narrowing further. Higher = finer targeting, more presses;
    /// `Space`/`Return` still clicks the current cell sooner. Clamped to `gridDepthRange`.
    public var gridDepth: Int
    /// Activation hotkeys for the three modes.
    public var hotkeys: HotkeySet
    /// Scroll-mode direction keys.
    public var scroll: ScrollBindings
    public var theme: Theme

    /// Allowed range for `gridDepth`. Below 2 the grid is uselessly coarse; above 8 the
    /// final cell is sub-pixel on any real display (screen ÷ 3⁸).
    public static let gridDepthRange = 2 ... 8

    public init(gridKeys: [KeyLabel], gridDepth: Int, hotkeys: HotkeySet, scroll: ScrollBindings, theme: Theme) {
        self.gridKeys = gridKeys
        self.gridDepth = gridDepth
        self.hotkeys = hotkeys
        self.scroll = scroll
        self.theme = theme
    }

    public static let standard = Settings(
        gridKeys: Keymaps.gridKeys,
        gridDepth: SelectionConfig.standard.maxDepth,
        hotkeys: .standard,
        scroll: .standard,
        theme: .standard
    )

    private enum CodingKeys: String, CodingKey {
        case gridKeys, gridDepth, hotkeys, scroll, theme
    }

    /// Tolerant decoding: any missing field (e.g. settings written by an earlier version,
    /// before hotkeys/scroll/gridDepth existed) falls back to its default instead of
    /// discarding the whole stored configuration.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        gridKeys = (try? container.decode([KeyLabel].self, forKey: .gridKeys)) ?? Settings.standard.gridKeys
        gridDepth = (try? container.decode(Int.self, forKey: .gridDepth)) ?? Settings.standard.gridDepth
        hotkeys = (try? container.decode(HotkeySet.self, forKey: .hotkeys)) ?? .standard
        scroll = (try? container.decode(ScrollBindings.self, forKey: .scroll)) ?? .standard
        theme = (try? container.decode(Theme.self, forKey: .theme)) ?? .standard
    }

    /// Returns a copy guaranteed valid: grid keys reset to defaults unless they're exactly
    /// 9 unique codes, and `gridDepth` clamped into `gridDepthRange` — so corrupt or
    /// out-of-range data can never crash the engine or produce a degenerate grid.
    public func sanitized() -> Settings {
        var result = self
        if gridKeys.count != 9 || Set(gridKeys.map(\.keyCode)).count != 9 {
            result.gridKeys = Settings.standard.gridKeys
        }
        result.gridDepth = min(max(gridDepth, Settings.gridDepthRange.lowerBound), Settings.gridDepthRange.upperBound)
        return result
    }

    /// The 3×3 grid spec built from the (sanitized) key bindings.
    public var gridSpec: GridSpec {
        GridSpec(rows: 3, cols: 3, keys: sanitized().gridKeys)
    }

    /// A selection config using these key bindings and the configured depth, with the
    /// standard action keys.
    public var selectionConfig: SelectionConfig {
        var config = SelectionConfig.standard
        config.grid = gridSpec
        config.maxDepth = sanitized().gridDepth
        return config
    }
}
