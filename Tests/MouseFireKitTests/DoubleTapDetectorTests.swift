import XCTest
@testable import MouseFireKit

final class DoubleTapDetectorTests: XCTestCase {
    func testDoubleTapFires() {
        var detector = DoubleTapDetector(window: 0.3)
        XCTAssertNil(detector.flagsChanged(pressed: [.option], at: 0.00)) // press
        XCTAssertNil(detector.flagsChanged(pressed: [], at: 0.05))        // release → tap 1
        XCTAssertNil(detector.flagsChanged(pressed: [.option], at: 0.10)) // press
        XCTAssertEqual(detector.flagsChanged(pressed: [], at: 0.15), .option) // release → double-tap
    }

    func testTooSlowDoesNotFire() {
        var detector = DoubleTapDetector(window: 0.3)
        _ = detector.flagsChanged(pressed: [.option], at: 0)
        _ = detector.flagsChanged(pressed: [], at: 0.05)
        _ = detector.flagsChanged(pressed: [.option], at: 1.0)
        XCTAssertNil(detector.flagsChanged(pressed: [], at: 1.05)) // gap > window
    }

    func testDifferentModifiersDoNotFire() {
        var detector = DoubleTapDetector(window: 0.3)
        _ = detector.flagsChanged(pressed: [.option], at: 0)
        _ = detector.flagsChanged(pressed: [], at: 0.05)
        _ = detector.flagsChanged(pressed: [.command], at: 0.10)
        XCTAssertNil(detector.flagsChanged(pressed: [], at: 0.15))
    }

    func testKeyPressCancelsTap() {
        var detector = DoubleTapDetector(window: 0.3)
        _ = detector.flagsChanged(pressed: [.option], at: 0) // hold option…
        detector.keyWasPressed()                              // …with a key → not a tap
        _ = detector.flagsChanged(pressed: [], at: 0.05)
        _ = detector.flagsChanged(pressed: [.option], at: 0.10)
        XCTAssertNil(detector.flagsChanged(pressed: [], at: 0.15)) // only one real tap
    }

    func testChordResets() {
        var detector = DoubleTapDetector(window: 0.3)
        _ = detector.flagsChanged(pressed: [.option], at: 0)
        _ = detector.flagsChanged(pressed: [], at: 0.05)              // tap 1
        _ = detector.flagsChanged(pressed: [.option, .shift], at: 0.10) // chord resets
        _ = detector.flagsChanged(pressed: [.option], at: 0.12)
        XCTAssertNil(detector.flagsChanged(pressed: [], at: 0.15))
    }

    func testTripleTapTreatsThirdAsFreshFirst() {
        var detector = DoubleTapDetector(window: 0.3)
        _ = detector.flagsChanged(pressed: [.option], at: 0.00)
        _ = detector.flagsChanged(pressed: [], at: 0.05)
        _ = detector.flagsChanged(pressed: [.option], at: 0.10)
        XCTAssertEqual(detector.flagsChanged(pressed: [], at: 0.15), .option) // double fires, resets
        _ = detector.flagsChanged(pressed: [.option], at: 0.20)
        XCTAssertNil(detector.flagsChanged(pressed: [], at: 0.25)) // third tap starts fresh
    }
}
