import XCTest
@testable import MouseFireKit

final class GridSpecTests: XCTestCase {

    func testGridSpecSpatialLayout() {
        let grid = Keymaps.grid
        XCTAssertEqual(grid.rows, 3)
        XCTAssertEqual(grid.cols, 3)
        XCTAssertEqual(grid.count, 9)
        XCTAssertEqual(grid.labels, ["Q", "W", "E", "A", "S", "D", "Z", "X", "C"])

        // Q top-left, S center, C bottom-right.
        XCTAssertEqual(grid.index(forKeyCode: KeyCodes.q), 0)
        XCTAssertEqual(grid.position(forIndex: 0).row, 0)
        XCTAssertEqual(grid.position(forIndex: 0).col, 0)

        XCTAssertEqual(grid.index(forKeyCode: KeyCodes.s), 4)
        XCTAssertEqual(grid.position(forIndex: 4).row, 1)
        XCTAssertEqual(grid.position(forIndex: 4).col, 1)

        XCTAssertEqual(grid.index(forKeyCode: KeyCodes.c), 8)
        XCTAssertEqual(grid.position(forIndex: 8).row, 2)
        XCTAssertEqual(grid.position(forIndex: 8).col, 2)
    }

    func testNoDuplicateKeyCodesInGrid() {
        XCTAssertEqual(Set(Keymaps.grid.keys.map(\.keyCode)).count, Keymaps.grid.count)
    }

    func testStandardConfigBindings() {
        let config = SelectionConfig.standard
        XCTAssertEqual(config.maxDepth, 5)
        XCTAssertTrue(config.confirmKeyCodes.contains(KeyCodes.space))
        XCTAssertTrue(config.confirmKeyCodes.contains(KeyCodes.returnKey))
        XCTAssertTrue(config.cancelKeyCodes.contains(KeyCodes.escape))
        XCTAssertTrue(config.undoKeyCodes.contains(KeyCodes.delete))
    }
}
