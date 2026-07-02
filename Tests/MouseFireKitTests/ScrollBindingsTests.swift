import XCTest
@testable import MouseFireKit

final class ScrollBindingsTests: XCTestCase {
    private let bindings = ScrollBindings.standard

    func testArrowKeys() {
        XCTAssertEqual(bindings.direction(for: 126), .up)
        XCTAssertEqual(bindings.direction(for: 125), .down)
        XCTAssertEqual(bindings.direction(for: 123), .left)
        XCTAssertEqual(bindings.direction(for: 124), .right)
    }

    func testVimKeys() {
        XCTAssertEqual(bindings.direction(for: 40), .up)    // K
        XCTAssertEqual(bindings.direction(for: 38), .down)  // J
        XCTAssertEqual(bindings.direction(for: 4), .left)   // H
        XCTAssertEqual(bindings.direction(for: 37), .right) // L
    }

    func testUnmappedKeysReturnNil() {
        XCTAssertNil(bindings.direction(for: 0))  // A
        XCTAssertNil(bindings.direction(for: 49)) // Space
    }

    func testCustomBindingReplacesDefaults() {
        let custom = ScrollBindings(up: [13], down: [1], left: [0], right: [2]) // W / S / A / D
        XCTAssertEqual(custom.direction(for: 13), .up)
        XCTAssertNil(custom.direction(for: 126)) // the arrow key is no longer bound
    }

    func testRoundTripsThroughJSON() throws {
        let data = try JSONEncoder().encode(ScrollBindings.standard)
        XCTAssertEqual(try JSONDecoder().decode(ScrollBindings.self, from: data), .standard)
    }
}
