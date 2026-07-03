import CoreGraphics

/// What the host app should do in response to a key, returned by `SelectionState.handle`.
public enum SelectionOutcome: Equatable, Sendable {
    /// State changed; redraw the overlay.
    case updated
    /// Confirmed — perform the `ClickAction` at this global Quartz point, then end.
    case click(CGScreenPoint, ClickAction)
    /// Cancelled — end the session without clicking.
    case cancelled
    /// Key was not meaningful in the current state; do nothing.
    case ignored
}

/// Tunable behaviour for a selection session. All defaults live in `.standard`.
public struct SelectionConfig: Equatable, Sendable {
    /// The grid used at every level (Mouseless-style — no separate band step).
    public var grid: GridSpec
    /// Maximum number of narrowing selections. The selection that *reaches* this depth
    /// clicks the chosen cell's center instead of narrowing further — i.e. the grid
    /// "stops after `maxDepth` clicks".
    public var maxDepth: Int
    public var confirmKeyCodes: Set<KeyCode>
    public var cancelKeyCodes: Set<KeyCode>
    public var undoKeyCodes: Set<KeyCode>

    public init(
        grid: GridSpec,
        maxDepth: Int,
        confirmKeyCodes: Set<KeyCode>,
        cancelKeyCodes: Set<KeyCode>,
        undoKeyCodes: Set<KeyCode>
    ) {
        precondition(maxDepth >= 1, "maxDepth must be at least 1")
        self.grid = grid
        self.maxDepth = maxDepth
        self.confirmKeyCodes = confirmKeyCodes
        self.cancelKeyCodes = cancelKeyCodes
        self.undoKeyCodes = undoKeyCodes
    }

    public static let standard = SelectionConfig(
        grid: Keymaps.grid,
        maxDepth: 5,
        confirmKeyCodes: [KeyCodes.space, KeyCodes.returnKey],
        cancelKeyCodes: [KeyCodes.escape],
        undoKeyCodes: [KeyCodes.delete]
    )
}

/// The selection state machine: a pure, value-type reducer driving the whole overlay
/// interaction. The host feeds it key codes and renders from its published geometry; it
/// owns no UI, timers, or I/O, which makes every transition exhaustively testable.
///
/// Every level is the same 3×3 grid. Each cell key narrows into that cell and shows a finer
/// grid, until the `maxDepth`-th selection, which clicks the chosen cell's center. `Space`
/// clicks the current center at any depth ≥ 1, so you can stop early.
public struct SelectionState: Equatable, Sendable {
    /// The full active-screen region (global Quartz coordinates), fixed for the session.
    public let screen: CGScreenRect
    public let config: SelectionConfig

    /// The currently highlighted region — what the grid subdivides and what we'd click.
    public private(set) var region: CGScreenRect
    /// 0 = grid over the whole screen, increments with each narrowing.
    public private(set) var depth: Int
    /// Previous regions, for `Backspace` undo.
    private var history: [CGScreenRect]

    public init(screen: CGScreenRect, config: SelectionConfig = .standard) {
        self.screen = screen
        self.config = config
        self.region = screen
        self.depth = 0
        self.history = []
    }

    /// The cells to draw for the current level.
    public var cells: [GridCell] { Geometry.subdivide(region, by: config.grid) }

    /// Confirm is only meaningful once at least one cell has been chosen.
    public var canConfirm: Bool { depth >= 1 }

    public var canUndo: Bool { !history.isEmpty }

    /// True when the next cell selection will click (final level) rather than narrow.
    public var isFinalLevel: Bool { depth + 1 >= config.maxDepth }

    /// The region chosen by the *first* narrowing (the depth-1 cell), or `nil` at depth 0.
    /// Every deeper region nests inside it, so it's invariant for the whole drill-down. The
    /// loupe anchors its on-screen placement to this, keeping it in one corner instead of
    /// hopping between corners as deeper selections move the active region.
    public var firstNarrowedRegion: CGScreenRect? {
        guard depth >= 1 else { return nil }
        // history is [screen, cell1, cell2, …]; cell1 is the first narrowing. At depth 1 it
        // hasn't been pushed yet, so the current region *is* the first narrowing.
        return history.count >= 2 ? history[1] : region
    }

    /// A fresh selection over the same screen and config. Used to keep the overlay up for
    /// another click after one completes (multi-click mode) instead of dismissing it.
    public func restarted() -> SelectionState {
        SelectionState(screen: screen, config: config)
    }

    /// Advance the machine by one key press. Pure: mutates `self` and returns the action
    /// the host should take. Never logs or inspects key *content* beyond the code itself.
    public mutating func handle(keyCode: KeyCode, modifiers: KeyModifiers = .none) -> SelectionOutcome {
        if config.cancelKeyCodes.contains(keyCode) {
            return .cancelled
        }

        if config.undoKeyCodes.contains(keyCode) {
            guard let previous = history.popLast() else { return .ignored }
            region = previous
            depth -= 1
            return .updated
        }

        if config.confirmKeyCodes.contains(keyCode) {
            guard canConfirm else { return .ignored }
            return .click(region.center, modifiers.clickAction)
        }

        guard let index = config.grid.index(forKeyCode: keyCode) else { return .ignored }
        let next = Geometry.cellRect(region, spec: config.grid, index: index)

        // The selection that reaches maxDepth clicks instead of narrowing further.
        if depth + 1 >= config.maxDepth {
            return .click(next.center, modifiers.clickAction)
        }

        history.append(region)
        region = next
        depth += 1
        return .updated
    }
}
