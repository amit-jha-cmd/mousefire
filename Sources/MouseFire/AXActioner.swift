import ApplicationServices
import MouseFireKit

/// Activates a hinted element with the requested click kind. For a plain left-click it
/// prefers the element's own AX "press" action (no cursor movement, works even when
/// occluded); for right/double — and as a fallback — it synthesizes a click at the element's
/// center.
enum AXActioner {
    static func activate(_ target: AXHintTarget, action: ClickAction, screenBounds: CGScreenRect) {
        // Bound the AX calls so a hung target app can't freeze the main actor for ~6s.
        AXUIElementSetMessagingTimeout(target.element, 1.0)

        if action == .left,
           supportsPress(target.element),
           AXUIElementPerformAction(target.element, "AXPress" as CFString) == .success {
            return
        }
        ClickSynthesizer.perform(action, at: target.frame.center, within: screenBounds)
    }

    private static func supportsPress(_ element: AXUIElement) -> Bool {
        var names: CFArray?
        guard AXUIElementCopyActionNames(element, &names) == .success,
              let actions = names as? [String] else { return false }
        return actions.contains("AXPress")
    }
}
