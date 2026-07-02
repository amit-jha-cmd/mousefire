import CoreGraphics

/// One cell of a subdivided region: its grid position, the key/label that selects it,
/// and its rectangle in global Quartz coordinates.
public struct GridCell: Equatable, Sendable {
    public let index: Int
    public let row: Int
    public let col: Int
    public let label: String
    public let keyCode: KeyCode
    public let rect: CGScreenRect

    public init(index: Int, row: Int, col: Int, label: String, keyCode: KeyCode, rect: CGScreenRect) {
        self.index = index
        self.row = row
        self.col = col
        self.label = label
        self.keyCode = keyCode
        self.rect = rect
    }
}

/// Pure geometry for splitting a region into a grid and recursively narrowing it.
///
/// All rectangles are in global Quartz (top-left) coordinates. Cell boundaries are
/// computed from fractional edges (`width * i / cols`) rather than by accumulating a
/// fixed cell width, so the cells tile their region **exactly** with no cumulative gap
/// — the last cell's `maxX`/`maxY` equals the region's, to the floating-point limit.
public enum Geometry {

    /// The sub-rectangle for grid cell `(row, col)` within `region`.
    public static func cellRect(
        _ region: CGScreenRect,
        rows: Int,
        cols: Int,
        row: Int,
        col: Int
    ) -> CGScreenRect {
        precondition(rows > 0 && cols > 0, "grid must be non-empty")
        precondition(row >= 0 && row < rows, "row out of range")
        precondition(col >= 0 && col < cols, "col out of range")

        let left = region.minX + region.width * CGFloat(col) / CGFloat(cols)
        let right = region.minX + region.width * CGFloat(col + 1) / CGFloat(cols)
        let top = region.minY + region.height * CGFloat(row) / CGFloat(rows)
        let bottom = region.minY + region.height * CGFloat(row + 1) / CGFloat(rows)

        return CGScreenRect(x: left, y: top, width: right - left, height: bottom - top)
    }

    /// The sub-rectangle for the cell at `index` in `spec`.
    public static func cellRect(_ region: CGScreenRect, spec: GridSpec, index: Int) -> CGScreenRect {
        let (row, col) = spec.position(forIndex: index)
        return cellRect(region, rows: spec.rows, cols: spec.cols, row: row, col: col)
    }

    /// Every cell of `region` subdivided by `spec`, ready for rendering.
    public static func subdivide(_ region: CGScreenRect, by spec: GridSpec) -> [GridCell] {
        spec.keys.enumerated().map { index, keyLabel in
            let (row, col) = spec.position(forIndex: index)
            return GridCell(
                index: index,
                row: row,
                col: col,
                label: keyLabel.label,
                keyCode: keyLabel.keyCode,
                rect: cellRect(region, rows: spec.rows, cols: spec.cols, row: row, col: col)
            )
        }
    }

    /// The cell rectangle selected by `keyCode`, or `nil` if the key selects nothing.
    public static func pick(_ region: CGScreenRect, spec: GridSpec, keyCode: KeyCode) -> CGScreenRect? {
        guard let index = spec.index(forKeyCode: keyCode) else { return nil }
        return cellRect(region, spec: spec, index: index)
    }
}
