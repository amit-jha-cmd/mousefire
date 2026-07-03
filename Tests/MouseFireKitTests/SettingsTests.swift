import XCTest
@testable import MouseFireKit

final class SettingsTests: XCTestCase {

    func testRoundTripsThroughJSON() throws {
        let settings = Settings.standard
        let data = try JSONEncoder().encode(settings)
        let decoded = try JSONDecoder().decode(Settings.self, from: data)
        XCTAssertEqual(decoded, settings)
    }

    func testSanitizeRepairsWrongKeyCount() {
        var bad = Settings.standard
        bad.gridKeys = Array(bad.gridKeys.prefix(5))
        XCTAssertEqual(bad.sanitized().gridKeys, Settings.standard.gridKeys)
    }

    func testSanitizeRepairsDuplicateKeyCodes() {
        var bad = Settings.standard
        bad.gridKeys[1] = KeyLabel(bad.gridKeys[0].keyCode, "DUP")
        XCTAssertEqual(bad.sanitized().gridKeys, Settings.standard.gridKeys)
    }

    func testGridSpecNeverCrashesOnInvalidKeys() {
        var bad = Settings.standard
        bad.gridKeys = []
        XCTAssertEqual(bad.gridSpec.count, 9) // falls back to the default 3×3
    }

    func testValidCustomKeysSurviveAndMap() {
        var custom = Settings.standard
        // Remap the grid to the number row (a valid 9-unique set).
        custom.gridKeys = [
            KeyLabel(18, "1"), KeyLabel(19, "2"), KeyLabel(20, "3"),
            KeyLabel(21, "4"), KeyLabel(23, "5"), KeyLabel(22, "6"),
            KeyLabel(26, "7"), KeyLabel(28, "8"), KeyLabel(25, "9"),
        ]
        XCTAssertEqual(custom.sanitized().gridKeys, custom.gridKeys)
        XCTAssertEqual(custom.gridSpec.index(forKeyCode: 23), 4) // "5" is the centre cell
    }

    func testGridDepthDefaultsToStandardAndFeedsSelectionConfig() {
        XCTAssertEqual(Settings.standard.gridDepth, 5)
        XCTAssertEqual(Settings.standard.selectionConfig.maxDepth, 5)

        var custom = Settings.standard
        custom.gridDepth = 6
        XCTAssertEqual(custom.selectionConfig.maxDepth, 6)
    }

    func testSanitizeClampsGridDepthIntoRange() {
        var tooDeep = Settings.standard
        tooDeep.gridDepth = 99
        XCTAssertEqual(tooDeep.sanitized().gridDepth, Settings.gridDepthRange.upperBound)

        var tooShallow = Settings.standard
        tooShallow.gridDepth = 0
        XCTAssertEqual(tooShallow.sanitized().gridDepth, Settings.gridDepthRange.lowerBound)

        // An out-of-range depth is clamped before it reaches the engine.
        XCTAssertEqual(tooDeep.selectionConfig.maxDepth, Settings.gridDepthRange.upperBound)
    }

    func testDecodingToleratesMissingGridDepth() throws {
        // Settings written before gridDepth existed must decode to the default depth.
        let data = try JSONEncoder().encode(Settings.standard)
        var object = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        object.removeValue(forKey: "gridDepth")
        let trimmed = try JSONSerialization.data(withJSONObject: object)

        let decoded = try JSONDecoder().decode(Settings.self, from: trimmed)
        XCTAssertEqual(decoded.gridDepth, Settings.standard.gridDepth)
    }

    func testKeyModifiersClickAction() {
        XCTAssertEqual(KeyModifiers.none.clickAction, .left)
        XCTAssertEqual(KeyModifiers(control: true).clickAction, .right)
        XCTAssertEqual(KeyModifiers(option: true).clickAction, .double)
        XCTAssertEqual(KeyModifiers(control: true, option: true).clickAction, .right) // control wins
    }

    func testRGBAColorClampsComponents() {
        let color = RGBAColor(red: 2, green: -1, blue: 0.5, alpha: 9)
        XCTAssertEqual(color.red, 1)
        XCTAssertEqual(color.green, 0)
        XCTAssertEqual(color.blue, 0.5)
        XCTAssertEqual(color.alpha, 1)
    }

    func testDecodingToleratesMissingFields() throws {
        // An older store may lack `hotkeys`/`scroll`; those must fall back to defaults while
        // the fields that ARE present (grid keys, theme) are preserved.
        let data = try JSONEncoder().encode(Settings.standard)
        var object = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        object.removeValue(forKey: "hotkeys")
        object.removeValue(forKey: "scroll")
        let trimmed = try JSONSerialization.data(withJSONObject: object)

        let decoded = try JSONDecoder().decode(Settings.self, from: trimmed)
        XCTAssertEqual(decoded.hotkeys, .standard)
        XCTAssertEqual(decoded.scroll, .standard)
        XCTAssertEqual(decoded.gridKeys, Settings.standard.gridKeys)
        XCTAssertEqual(decoded.theme, Settings.standard.theme)
    }

    func testHotkeyDisplayAndModifierHelpers() {
        XCTAssertEqual(HotkeySet.standard.grid.display, "⌃⌥⌘M")
        XCTAssertEqual(HotkeySet.standard.scroll.display, "⌃⌥⌘S")
        XCTAssertTrue(KeyModifiers.none.isEmpty)
        XCTAssertFalse(KeyModifiers(control: true).isEmpty)
        XCTAssertEqual(KeyModifiers(control: true, command: true).symbols, "⌃⌘")
    }
}
