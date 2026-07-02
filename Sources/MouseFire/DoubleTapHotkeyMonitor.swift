import AppKit
import MouseFireKit

/// Watches modifier keys globally (passively) and fires an action when a registered modifier
/// is double-tapped. This is the mechanism Carbon hotkeys can't provide. The global monitor
/// needs the Accessibility grant (which MouseFire already requires); it never consumes events.
@MainActor
final class DoubleTapHotkeyMonitor {
    private var monitor: Any?
    private var detector = DoubleTapDetector()
    private var actions: [Modifier: () -> Void] = [:]

    func register(_ modifier: Modifier, action: @escaping () -> Void) {
        actions[modifier] = action
    }

    func unregisterAll() {
        actions.removeAll()
    }

    func start() {
        guard monitor == nil else { return }
        // Global monitors fire on the main thread; extract Sendable values before hopping.
        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.flagsChanged, .keyDown]) { [weak self] event in
            let type = event.type
            let pressed = Modifier.pressed(in: event.modifierFlags)
            let timestamp = event.timestamp
            MainActor.assumeIsolated { self?.handle(type: type, pressed: pressed, timestamp: timestamp) }
        }
    }

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }

    private func handle(type: NSEvent.EventType, pressed: Set<Modifier>, timestamp: TimeInterval) {
        guard !actions.isEmpty else { return }
        if type == .keyDown {
            detector.keyWasPressed()
            return
        }
        if let modifier = detector.flagsChanged(pressed: pressed, at: timestamp) {
            actions[modifier]?()
        }
    }
}

extension Modifier {
    /// The set of standard modifiers currently held in Cocoa event flags.
    static func pressed(in flags: NSEvent.ModifierFlags) -> Set<Modifier> {
        var result = Set<Modifier>()
        if flags.contains(.control) { result.insert(.control) }
        if flags.contains(.option) { result.insert(.option) }
        if flags.contains(.command) { result.insert(.command) }
        if flags.contains(.shift) { result.insert(.shift) }
        return result
    }
}
