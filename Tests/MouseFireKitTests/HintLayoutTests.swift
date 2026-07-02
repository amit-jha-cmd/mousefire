import XCTest
@testable import MouseFireKit

final class HintLayoutTests: XCTestCase {
    private let screen = CGScreenRect(x: 0, y: 0, width: 1000, height: 800)

    func testAnchorSitsJustInsideTopLeft() {
        let element = CGScreenRect(x: 100, y: 200, width: 50, height: 30)
        XCTAssertEqual(
            HintLayout.anchor(element: element, screen: screen, inset: 2),
            CGScreenPoint(x: 102, y: 202)
        )
    }

    func testAnchorClampsAnOffscreenTopLeftElement() {
        let element = CGScreenRect(x: -40, y: -40, width: 50, height: 30)
        XCTAssertEqual(
            HintLayout.anchor(element: element, screen: screen, inset: 2),
            CGScreenPoint(x: 0, y: 0)
        )
    }

    func testAnchorClampsAFarElementInsideTheScreen() {
        let element = CGScreenRect(x: 5000, y: 5000, width: 50, height: 30)
        XCTAssertEqual(
            HintLayout.anchor(element: element, screen: screen, inset: 2),
            CGScreenPoint(x: 999, y: 799)
        )
    }
}
