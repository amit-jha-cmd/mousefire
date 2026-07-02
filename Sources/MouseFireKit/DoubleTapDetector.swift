import Foundation

/// Detects a quick double-tap of a single modifier key from a stream of modifier-state
/// changes. Pure and value-typed so the timing logic is unit-tested without any event
/// plumbing; the app feeds it real `flagsChanged` events (and key presses).
///
/// A "tap" is: one modifier pressed *alone* and released, with no other modifier and no
/// regular key in between. Two taps of the same modifier within `window` seconds is a
/// double-tap.
public struct DoubleTapDetector: Equatable, Sendable {
    public let window: TimeInterval

    private var pending: Modifier?       // a modifier currently held alone
    private var lastTap: Modifier?       // the last completed clean tap
    private var lastTapTime: TimeInterval

    public init(window: TimeInterval = 0.3) {
        self.window = window
        self.pending = nil
        self.lastTap = nil
        self.lastTapTime = 0
    }

    /// Feed the set of modifiers currently held. Returns the modifier if this completes a
    /// double-tap.
    public mutating func flagsChanged(pressed: Set<Modifier>, at time: TimeInterval) -> Modifier? {
        if pressed.count == 1, let modifier = pressed.first {
            pending = modifier // a press of a lone modifier — candidate tap
            return nil
        }

        if pressed.isEmpty {
            let completed = pending
            pending = nil
            guard let modifier = completed else { return nil }
            if lastTap == modifier, time - lastTapTime <= window {
                lastTap = nil
                return modifier // double-tap!
            }
            lastTap = modifier
            lastTapTime = time
            return nil
        }

        // Two or more modifiers held → a chord, not a tap. Reset.
        pending = nil
        lastTap = nil
        return nil
    }

    /// A regular (non-modifier) key was pressed; cancel any pending tap so that using a
    /// modifier together with a key never counts as a tap.
    public mutating func keyWasPressed() {
        pending = nil
        lastTap = nil
    }
}
