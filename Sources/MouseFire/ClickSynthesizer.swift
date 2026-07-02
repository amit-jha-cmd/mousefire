import CoreGraphics
import MouseFireKit

/// Posts a synthetic click of the requested kind at a global Quartz point (top-left, points).
///
/// v1 semantics: act at the surface under the point; it does not raise a background window
/// first (synthetic cross-app activation is unreliable on macOS 14+ — a v1.1 concern). The
/// point is clamped to the active screen as a safety net.
enum ClickSynthesizer {
    static func perform(_ action: ClickAction, at point: CGScreenPoint, within bounds: CGScreenRect) {
        let target = bounds.clamping(point).cgPoint
        guard let source = CGEventSource(stateID: .hidSystemState) else { return }

        move(source, to: target) // position the cursor first; some apps need the hover

        switch action {
        case .left:
            press(source, at: target, down: .leftMouseDown, up: .leftMouseUp, button: .left, clickState: 1)
        case .right:
            press(source, at: target, down: .rightMouseDown, up: .rightMouseUp, button: .right, clickState: 1)
        case .double:
            press(source, at: target, down: .leftMouseDown, up: .leftMouseUp, button: .left, clickState: 1)
            press(source, at: target, down: .leftMouseDown, up: .leftMouseUp, button: .left, clickState: 2)
        }
    }

    private static func move(_ source: CGEventSource, to point: CGPoint) {
        CGEvent(mouseEventSource: source, mouseType: .mouseMoved, mouseCursorPosition: point, mouseButton: .left)?
            .post(tap: .cghidEventTap)
    }

    /// Post one down/up pair. All-or-nothing: never posts a down without its matching up.
    private static func press(
        _ source: CGEventSource,
        at point: CGPoint,
        down: CGEventType,
        up: CGEventType,
        button: CGMouseButton,
        clickState: Int64
    ) {
        guard let downEvent = CGEvent(mouseEventSource: source, mouseType: down,
                                      mouseCursorPosition: point, mouseButton: button),
              let upEvent = CGEvent(mouseEventSource: source, mouseType: up,
                                    mouseCursorPosition: point, mouseButton: button) else { return }
        downEvent.setIntegerValueField(.mouseEventClickState, value: clickState)
        upEvent.setIntegerValueField(.mouseEventClickState, value: clickState)
        downEvent.post(tap: .cghidEventTap)
        upEvent.post(tap: .cghidEventTap)
    }
}
