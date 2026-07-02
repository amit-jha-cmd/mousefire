import XCTest
@testable import MouseFireKit

final class CoordinateTests: XCTestCase {
    private let converter = CoordinateConverter(primaryHeight: 1000)

    func testPointRoundTrip() {
        let point = CGScreenPoint(x: 123, y: 456)
        XCTAssertEqual(converter.toCG(converter.toCocoa(point)), point)
    }

    func testKnownPointFlip() {
        XCTAssertEqual(converter.toCG(CocoaPoint(x: 10, y: 900)), CGScreenPoint(x: 10, y: 100))
        XCTAssertEqual(converter.toCocoa(CGScreenPoint(x: 10, y: 100)), CocoaPoint(x: 10, y: 900))
    }

    func testRectFlipToTopOfPrimary() {
        // A Cocoa rect whose top edge (maxY) touches the top of the 1000pt primary
        // display maps to a Quartz rect at y = 0.
        let cocoa = CocoaRect(x: 0, y: 800, width: 100, height: 200)
        XCTAssertEqual(converter.toCG(cocoa), CGScreenRect(x: 0, y: 0, width: 100, height: 200))
    }

    func testRectRoundTrip() {
        let rect = CGScreenRect(x: 5, y: 15, width: 40, height: 60)
        XCTAssertEqual(converter.toCG(converter.toCocoa(rect)), rect)
    }

    func testSecondaryDisplayAbovePrimaryHasNegativeQuartzY() {
        // A display stacked above the primary has Cocoa y > primaryHeight, which is
        // negative in Quartz (above the top-left origin). x is unchanged.
        XCTAssertEqual(converter.toCG(CocoaPoint(x: 0, y: 1100)), CGScreenPoint(x: 0, y: -100))
    }

    func testSecondaryDisplayLeftPreservesNegativeX() {
        XCTAssertEqual(converter.toCG(CocoaPoint(x: -500, y: 1000)), CGScreenPoint(x: -500, y: 0))
    }

    func testLocalMappingSubtractsScreenOrigin() {
        // Mapping a global Quartz rect into a panel whose top-left is the screen origin.
        let global = CGScreenRect(x: 1050, y: 60, width: 30, height: 20)
        let screenOrigin = CGScreenPoint(x: 1000, y: 0)
        XCTAssertEqual(global.local(to: screenOrigin), CGScreenRect(x: 50, y: 60, width: 30, height: 20))
    }

    func testContains() {
        let rect = CGScreenRect(x: 0, y: 0, width: 100, height: 50)
        XCTAssertTrue(rect.contains(CGScreenPoint(x: 0, y: 0)))
        XCTAssertTrue(rect.contains(CGScreenPoint(x: 99, y: 49)))
        XCTAssertFalse(rect.contains(CGScreenPoint(x: 100, y: 50))) // max-exclusive
        XCTAssertFalse(rect.contains(CGScreenPoint(x: -1, y: 10)))
    }

    func testClamping() {
        let rect = CGScreenRect(x: 0, y: 0, width: 100, height: 50)
        XCTAssertEqual(rect.clamping(CGScreenPoint(x: 50, y: 25)), CGScreenPoint(x: 50, y: 25))
        XCTAssertEqual(rect.clamping(CGScreenPoint(x: -10, y: -10)), CGScreenPoint(x: 0, y: 0))
        XCTAssertEqual(rect.clamping(CGScreenPoint(x: 999, y: 999)), CGScreenPoint(x: 99, y: 49))
    }

    func testIntersects() {
        let screen = CGScreenRect(x: 0, y: 0, width: 100, height: 100)
        XCTAssertTrue(screen.intersects(CGScreenRect(x: 50, y: 50, width: 80, height: 80)))   // overlaps
        XCTAssertTrue(screen.intersects(CGScreenRect(x: 10, y: 10, width: 5, height: 5)))      // inside
        XCTAssertFalse(screen.intersects(CGScreenRect(x: 200, y: 0, width: 10, height: 10)))   // right of
        XCTAssertFalse(screen.intersects(CGScreenRect(x: 0, y: -20, width: 10, height: 10)))   // above (touching edge)
    }

    func testRectRoundTripOnNegativeOriginDisplay() {
        // A rect on a display left of / above the primary (negative Quartz coordinates).
        let rect = CGScreenRect(x: -800, y: -200, width: 300, height: 150)
        XCTAssertEqual(converter.toCG(converter.toCocoa(rect)), rect)
    }
}
