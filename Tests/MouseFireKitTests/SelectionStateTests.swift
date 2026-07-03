import XCTest
@testable import MouseFireKit

final class SelectionStateTests: XCTestCase {
    // 1620 divides by three four times (540 → 180 → 60 → 20), giving exact integer centers
    // for the four-level mechanics tests below.
    private let screen = CGScreenRect(x: 0, y: 0, width: 1620, height: 1620)

    private func makeState() -> SelectionState { SelectionState(screen: screen) }

    /// A state on the same screen but with an explicit depth, for tests that assert the
    /// exact click level (kept independent of the shipping default).
    private func makeState(maxDepth: Int) -> SelectionState {
        var config = SelectionConfig.standard
        config.maxDepth = maxDepth
        return SelectionState(screen: screen, config: config)
    }

    func testInitialStateShowsGrid() {
        let state = makeState()
        XCTAssertEqual(state.depth, 0)
        XCTAssertEqual(state.region, screen)
        XCTAssertEqual(state.cells.count, 9)
        XCTAssertFalse(state.canConfirm)
        XCTAssertFalse(state.canUndo)
        XCTAssertFalse(state.isFinalLevel) // the first selection always just narrows
    }

    func testDefaultDepthIsFive() {
        XCTAssertEqual(SelectionConfig.standard.maxDepth, 5)
        XCTAssertEqual(Settings.standard.gridDepth, 5)
    }

    func testFirstSelectionNarrows() {
        var state = makeState()
        let outcome = state.handle(keyCode: KeyCodes.q) // top-left cell
        XCTAssertEqual(outcome, .updated)
        XCTAssertEqual(state.depth, 1)
        XCTAssertEqual(state.region, CGScreenRect(x: 0, y: 0, width: 540, height: 540))
        XCTAssertTrue(state.canConfirm)
        XCTAssertTrue(state.canUndo)
    }

    func testFourthSelectionClicksAndStops() {
        var state = makeState(maxDepth: 4)
        XCTAssertEqual(state.handle(keyCode: KeyCodes.q), .updated) // depth 1: (0,0,540,540)
        XCTAssertEqual(state.handle(keyCode: KeyCodes.q), .updated) // depth 2: (0,0,180,180)
        XCTAssertEqual(state.handle(keyCode: KeyCodes.q), .updated) // depth 3: (0,0,60,60)
        XCTAssertTrue(state.isFinalLevel)

        // The fourth selection clicks the chosen sub-cell's center and does NOT narrow.
        let outcome = state.handle(keyCode: KeyCodes.q) // sub-cell (0,0,20,20)
        XCTAssertEqual(outcome, .click(CGScreenPoint(x: 10, y: 10), .left))
        XCTAssertEqual(state.depth, 3) // stopped after four
    }

    func testFifthSelectionClicksAtDefaultDepth() {
        // 1944 = 8·3⁵, so five narrowings land on exact integer centers (…→24→8, center 4,4).
        let big = CGScreenRect(x: 0, y: 0, width: 1944, height: 1944)
        var state = SelectionState(screen: big) // .standard → maxDepth 5
        XCTAssertEqual(state.handle(keyCode: KeyCodes.q), .updated) // depth 1: (0,0,648,648)
        XCTAssertEqual(state.handle(keyCode: KeyCodes.q), .updated) // depth 2: (0,0,216,216)
        XCTAssertEqual(state.handle(keyCode: KeyCodes.q), .updated) // depth 3: (0,0,72,72)
        XCTAssertEqual(state.handle(keyCode: KeyCodes.q), .updated) // depth 4: (0,0,24,24)
        XCTAssertTrue(state.isFinalLevel)

        let outcome = state.handle(keyCode: KeyCodes.q) // sub-cell (0,0,8,8)
        XCTAssertEqual(outcome, .click(CGScreenPoint(x: 4, y: 4), .left))
        XCTAssertEqual(state.depth, 4) // stopped after five
    }

    func testSpaceClicksCurrentCenterEarly() {
        var state = makeState()
        _ = state.handle(keyCode: KeyCodes.s) // center cell → (540,540,540,540)
        XCTAssertEqual(state.handle(keyCode: KeyCodes.space), .click(CGScreenPoint(x: 810, y: 810), .left))
    }

    func testConfirmIgnoredBeforeAnySelection() {
        var state = makeState()
        XCTAssertEqual(state.handle(keyCode: KeyCodes.space), .ignored)
        XCTAssertEqual(state.handle(keyCode: KeyCodes.returnKey), .ignored)
    }

    func testCancelFromAnyState() {
        var state = makeState()
        XCTAssertEqual(state.handle(keyCode: KeyCodes.escape), .cancelled)
        var deeper = makeState()
        _ = deeper.handle(keyCode: KeyCodes.q)
        XCTAssertEqual(deeper.handle(keyCode: KeyCodes.escape), .cancelled)
    }

    func testUndoPopsRegionsAndStopsAtRoot() {
        var state = makeState()
        _ = state.handle(keyCode: KeyCodes.q)
        let afterFirst = state.region
        _ = state.handle(keyCode: KeyCodes.q)
        XCTAssertEqual(state.depth, 2)

        XCTAssertEqual(state.handle(keyCode: KeyCodes.delete), .updated)
        XCTAssertEqual(state.depth, 1)
        XCTAssertEqual(state.region, afterFirst)

        XCTAssertEqual(state.handle(keyCode: KeyCodes.delete), .updated)
        XCTAssertEqual(state.depth, 0)
        XCTAssertEqual(state.region, screen)

        XCTAssertEqual(state.handle(keyCode: KeyCodes.delete), .ignored)
        XCTAssertEqual(state.depth, 0)
    }

    func testUnknownKeyIsIgnored() {
        var state = makeState()
        XCTAssertEqual(state.handle(keyCode: 200), .ignored)
        XCTAssertEqual(state.depth, 0)
    }

    func testMaxDepthOneClicksOnFirstSelection() {
        var config = SelectionConfig.standard
        config.maxDepth = 1
        var state = SelectionState(screen: screen, config: config)
        XCTAssertTrue(state.isFinalLevel)
        // Clicks the center of the chosen top-left cell (0,0,540,540).
        XCTAssertEqual(state.handle(keyCode: KeyCodes.q), .click(CGScreenPoint(x: 270, y: 270), .left))
    }

    func testRestartedResetsToTopLevel() {
        var state = makeState()
        _ = state.handle(keyCode: KeyCodes.q)
        _ = state.handle(keyCode: KeyCodes.q)
        XCTAssertEqual(state.depth, 2)

        let fresh = state.restarted()
        XCTAssertEqual(fresh.depth, 0)
        XCTAssertEqual(fresh.region, screen)
        XCTAssertFalse(fresh.canUndo)
        XCTAssertEqual(fresh.config, state.config)
    }

    func testSpaceAtFinalLevelClicksRegionCenterNotNextCell() {
        var state = makeState(maxDepth: 4)
        _ = state.handle(keyCode: KeyCodes.q) // (0,0,540,540)
        _ = state.handle(keyCode: KeyCodes.q) // (0,0,180,180)
        _ = state.handle(keyCode: KeyCodes.q) // (0,0,60,60) — final level
        XCTAssertTrue(state.isFinalLevel)
        // Space clicks the center of the CURRENT region, not a fourth sub-cell.
        XCTAssertEqual(state.handle(keyCode: KeyCodes.space), .click(CGScreenPoint(x: 30, y: 30), .left))
    }

    func testControlModifierProducesRightClick() {
        var state = makeState()
        _ = state.handle(keyCode: KeyCodes.q) // (0,0,540,540), center (270,270)
        XCTAssertEqual(
            state.handle(keyCode: KeyCodes.space, modifiers: KeyModifiers(control: true)),
            .click(CGScreenPoint(x: 270, y: 270), .right)
        )
    }

    func testOptionModifierProducesDoubleClick() {
        var state = makeState()
        _ = state.handle(keyCode: KeyCodes.q)
        XCTAssertEqual(
            state.handle(keyCode: KeyCodes.space, modifiers: KeyModifiers(option: true)),
            .click(CGScreenPoint(x: 270, y: 270), .double)
        )
    }

    func testFirstNarrowedRegionAnchorsLoupeAndStaysFixedWhileDrilling() {
        var state = makeState()
        XCTAssertNil(state.firstNarrowedRegion) // depth 0: no loupe, nothing to anchor

        _ = state.handle(keyCode: KeyCodes.q) // depth 1: (0,0,540,540)
        let firstCell = CGScreenRect(x: 0, y: 0, width: 540, height: 540)
        XCTAssertEqual(state.firstNarrowedRegion, firstCell)

        // Drilling deeper moves the active region but must NOT move the anchor.
        _ = state.handle(keyCode: KeyCodes.c) // depth 2: into a different sub-cell
        XCTAssertNotEqual(state.region, firstCell)
        XCTAssertEqual(state.firstNarrowedRegion, firstCell)

        _ = state.handle(keyCode: KeyCodes.z) // depth 3
        XCTAssertEqual(state.firstNarrowedRegion, firstCell)
    }

    func testFirstNarrowedRegionTracksUndoBackToTopLevel() {
        var state = makeState()
        _ = state.handle(keyCode: KeyCodes.q) // depth 1
        _ = state.handle(keyCode: KeyCodes.q) // depth 2
        let firstCell = CGScreenRect(x: 0, y: 0, width: 540, height: 540)
        XCTAssertEqual(state.firstNarrowedRegion, firstCell)

        _ = state.handle(keyCode: KeyCodes.delete) // back to depth 1
        XCTAssertEqual(state.firstNarrowedRegion, firstCell)

        _ = state.handle(keyCode: KeyCodes.delete) // back to depth 0
        XCTAssertNil(state.firstNarrowedRegion) // loupe gone; next drill re-anchors

        _ = state.handle(keyCode: KeyCodes.c) // narrow into a *different* first cell
        XCTAssertEqual(state.firstNarrowedRegion, state.region)
        XCTAssertNotEqual(state.firstNarrowedRegion, firstCell)
    }

    func testControlOnFinalSelectionRightClicks() {
        var state = makeState(maxDepth: 4)
        _ = state.handle(keyCode: KeyCodes.q) // depth 1
        _ = state.handle(keyCode: KeyCodes.q) // depth 2
        _ = state.handle(keyCode: KeyCodes.q) // depth 3 — final
        XCTAssertEqual(
            state.handle(keyCode: KeyCodes.q, modifiers: KeyModifiers(control: true)),
            .click(CGScreenPoint(x: 10, y: 10), .right)
        )
    }
}
