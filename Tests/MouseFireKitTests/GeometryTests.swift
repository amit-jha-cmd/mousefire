import XCTest
@testable import MouseFireKit

final class GeometryTests: XCTestCase {

    func testCellRectExactDivision() {
        let region = CGScreenRect(x: 0, y: 0, width: 900, height: 300)
        XCTAssertEqual(
            Geometry.cellRect(region, rows: 3, cols: 3, row: 0, col: 0),
            CGScreenRect(x: 0, y: 0, width: 300, height: 100)
        )
        XCTAssertEqual(
            Geometry.cellRect(region, rows: 3, cols: 3, row: 1, col: 1),
            CGScreenRect(x: 300, y: 100, width: 300, height: 100)
        )
        XCTAssertEqual(
            Geometry.cellRect(region, rows: 3, cols: 3, row: 2, col: 2),
            CGScreenRect(x: 600, y: 200, width: 300, height: 100)
        )
    }

    func testCellRectSingleColumnStripes() {
        let region = CGScreenRect(x: 0, y: 0, width: 1800, height: 800)
        let top = Geometry.cellRect(region, rows: 8, cols: 1, row: 0, col: 0)
        let bottom = Geometry.cellRect(region, rows: 8, cols: 1, row: 7, col: 0)
        XCTAssertEqual(top, CGScreenRect(x: 0, y: 0, width: 1800, height: 100))
        XCTAssertEqual(bottom, CGScreenRect(x: 0, y: 700, width: 1800, height: 100))
    }

    func testCellsTileRegionExactlyWithFractionalEdges() {
        // Deliberately non-divisible dimensions to exercise fractional boundaries.
        let region = CGScreenRect(x: 10, y: 20, width: 100, height: 70)
        let cells = Geometry.subdivide(region, by: Keymaps.grid)
        XCTAssertEqual(cells.count, 9)

        // Columns are contiguous along the top row.
        for col in 0..<2 {
            XCTAssertEqual(cells[col].rect.maxX, cells[col + 1].rect.minX, accuracy: 1e-9)
        }
        // Rows are contiguous down the left column (indices 0, 3, 6).
        for row in 0..<2 {
            XCTAssertEqual(cells[row * 3].rect.maxY, cells[(row + 1) * 3].rect.minY, accuracy: 1e-9)
        }
        // Outer edges match the region with no cumulative drift.
        XCTAssertEqual(cells[0].rect.minX, region.minX, accuracy: 1e-9)
        XCTAssertEqual(cells[0].rect.minY, region.minY, accuracy: 1e-9)
        XCTAssertEqual(cells[8].rect.maxX, region.maxX, accuracy: 1e-9)
        XCTAssertEqual(cells[8].rect.maxY, region.maxY, accuracy: 1e-9)
    }

    func testSubdivideAssignsLabelsAndKeysSpatially() {
        let region = CGScreenRect(x: 0, y: 0, width: 9, height: 9)
        let cells = Geometry.subdivide(region, by: Keymaps.grid)
        XCTAssertEqual(cells.map(\.label), ["Q", "W", "E", "A", "S", "D", "Z", "X", "C"])
        XCTAssertEqual(cells[0].rect, CGScreenRect(x: 0, y: 0, width: 3, height: 3)) // Q top-left
        XCTAssertEqual(cells[4].rect, CGScreenRect(x: 3, y: 3, width: 3, height: 3)) // S center
        XCTAssertEqual(cells[8].rect, CGScreenRect(x: 6, y: 6, width: 3, height: 3)) // C bottom-right
    }

    func testPickByKeyCode() {
        let region = CGScreenRect(x: 0, y: 0, width: 9, height: 9)
        XCTAssertEqual(
            Geometry.pick(region, spec: Keymaps.grid, keyCode: KeyCodes.s),
            CGScreenRect(x: 3, y: 3, width: 3, height: 3)
        )
        // 99 is not one of the grid's keys.
        XCTAssertNil(Geometry.pick(region, spec: Keymaps.grid, keyCode: 99))
    }

    func testCenter() {
        XCTAssertEqual(
            CGScreenRect(x: 10, y: 20, width: 4, height: 6).center,
            CGScreenPoint(x: 12, y: 23)
        )
    }
}
