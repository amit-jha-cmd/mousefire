import XCTest
@testable import MouseFireKit

final class LoupeTests: XCTestCase {
    private let screen = CGScreenRect(x: 0, y: 0, width: 1000, height: 500)

    func testKeepsScreenAspect() {
        let frame = Loupe.frame(screen: screen, region: screen, maxSize: 300, margin: 10)
        // Landscape 2:1 → width is the long side (300), height 150.
        XCTAssertEqual(frame.width, 300)
        XCTAssertEqual(frame.height, 150)
    }

    func testPlacedInFarthestCornerFromRegion() {
        // Region in the top-left → loupe should land in the bottom-right corner.
        let region = CGScreenRect(x: 0, y: 0, width: 100, height: 50)
        let frame = Loupe.frame(screen: screen, region: region, maxSize: 300, margin: 10)
        XCTAssertEqual(frame, CGScreenRect(x: 690, y: 340, width: 300, height: 150))
    }

    func testFollowsRegionToOppositeCorner() {
        // Region in the bottom-right → loupe should land in the top-left corner.
        let region = CGScreenRect(x: 900, y: 450, width: 100, height: 50)
        let frame = Loupe.frame(screen: screen, region: region, maxSize: 300, margin: 10)
        XCTAssertEqual(frame, CGScreenRect(x: 10, y: 10, width: 300, height: 150))
    }

    func testMagnifiesOnlyWhenSmallerThanLoupe() {
        let frame = CGScreenRect(x: 0, y: 0, width: 300, height: 150)
        XCTAssertTrue(Loupe.magnifies(frame: frame, region: CGScreenRect(x: 0, y: 0, width: 168, height: 84)))
        XCTAssertFalse(Loupe.magnifies(frame: frame, region: CGScreenRect(x: 0, y: 0, width: 504, height: 252)))
    }

    func testCenteredRegionPlacesLoupeDeterministically() {
        // All four corners are equidistant; `max(by:)` keeps the first maximal element
        // (it only swaps on a strict increase), so placement is deterministic: top-left.
        let centered = CGScreenRect(x: 450, y: 225, width: 100, height: 50)
        let frame = Loupe.frame(screen: screen, region: centered, maxSize: 300, margin: 10)
        XCTAssertEqual(frame, CGScreenRect(x: 10, y: 10, width: 300, height: 150))
    }

    func testCropRectScalesToImagePixels() {
        let region = CGScreenRect(x: 100, y: 50, width: 200, height: 100)
        // 2× Retina image of the 1000×500 screen.
        let rect = Loupe.cropRect(region: region, screen: screen, imagePixelWidth: 2000, imagePixelHeight: 1000)
        XCTAssertEqual(rect, CGRect(x: 200, y: 100, width: 400, height: 200))
    }

    func testCropRectRoundsToEnclosingIntegerPixels() {
        let region = CGScreenRect(x: 1, y: 1, width: 1, height: 1)
        // 1.5× scale → (1.5, 1.5, 1.5, 1.5).integral == (1, 1, 2, 2).
        let rect = Loupe.cropRect(region: region, screen: screen, imagePixelWidth: 1500, imagePixelHeight: 750)
        XCTAssertEqual(rect, CGRect(x: 1, y: 1, width: 2, height: 2))
    }
}
