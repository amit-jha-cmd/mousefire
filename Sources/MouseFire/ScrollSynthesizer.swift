import CoreGraphics
import MouseFireKit

/// Posts a line-based scroll-wheel event in the given direction. Scroll events route to the
/// view under the cursor, so position the pointer first (e.g. with a grid click). One call
/// per key press; the OS's key-repeat turns a held key into continuous scrolling.
enum ScrollSynthesizer {
    static func scroll(_ direction: ScrollDirection, lines: Int32 = 3) {
        guard let source = CGEventSource(stateID: .hidSystemState) else { return }

        let vertical: Int32
        let horizontal: Int32
        switch direction {
        case .up: (vertical, horizontal) = (lines, 0)
        case .down: (vertical, horizontal) = (-lines, 0)
        case .left: (vertical, horizontal) = (0, lines)
        case .right: (vertical, horizontal) = (0, -lines)
        }

        CGEvent(
            scrollWheelEvent2Source: source,
            units: .line,
            wheelCount: 2,
            wheel1: vertical,   // vertical axis
            wheel2: horizontal, // horizontal axis
            wheel3: 0
        )?.post(tap: .cghidEventTap)
    }
}
