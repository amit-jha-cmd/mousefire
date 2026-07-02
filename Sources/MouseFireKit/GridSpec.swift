// MARK: - Grid specification

/// A keyboard key paired with the label shown for it on the overlay.
public struct KeyLabel: Equatable, Sendable, Codable {
    public let keyCode: KeyCode
    public let label: String

    public init(_ keyCode: KeyCode, _ label: String) {
        self.keyCode = keyCode
        self.label = label
    }
}

/// Describes one level of subdivision: a `rows × cols` grid and the keys that select
/// its cells. `keys` is ordered **row-major from the top-left** and must contain exactly
/// `rows * cols` entries, so element *i* labels and selects cell `(i / cols, i % cols)`.
///
/// Bands are just the degenerate case `cols == 1`, which is why a single spec type and a
/// single subdivision engine serve both the initial band step and every recursive grid.
public struct GridSpec: Equatable, Sendable {
    public let rows: Int
    public let cols: Int
    public let keys: [KeyLabel]

    public init(rows: Int, cols: Int, keys: [KeyLabel]) {
        precondition(rows > 0 && cols > 0, "a grid must have at least one row and column")
        precondition(keys.count == rows * cols, "keys.count (\(keys.count)) must equal rows*cols (\(rows * cols))")
        precondition(Set(keys.map(\.keyCode)).count == keys.count, "duplicate key codes in a grid spec are ambiguous")
        self.rows = rows
        self.cols = cols
        self.keys = keys
    }

    /// Total number of cells.
    public var count: Int { rows * cols }

    /// The on-screen labels, in cell order.
    public var labels: [String] { keys.map(\.label) }

    /// Index of the cell selected by `keyCode`, or `nil` if no cell uses that key.
    public func index(forKeyCode keyCode: KeyCode) -> Int? {
        keys.firstIndex { $0.keyCode == keyCode }
    }

    /// The (row, col) position of a cell index.
    public func position(forIndex index: Int) -> (row: Int, col: Int) {
        precondition(index >= 0 && index < count, "cell index out of range")
        return (index / cols, index % cols)
    }
}
