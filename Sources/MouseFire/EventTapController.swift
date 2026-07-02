import CoreGraphics
import Foundation

/// A **consuming** keyboard event tap, installed only while the overlay is visible.
///
/// Security/privacy posture:
///   • Lives for the shortest possible window — started on overlay show, stopped on
///     dismiss — so MouseFire is not intercepting the keyboard at any other time.
///   • Key *content* is never logged or persisted; only the virtual key code is read and
///     handed to the selection state machine.
///   • Uses a session-level, head-insert, default (consuming) tap, which requires the
///     Accessibility grant and lets us swallow keys so they never reach the app beneath.
@MainActor
final class EventTapController {
    /// Returns `true` to consume (swallow) the key, `false` to let it pass through.
    private let onKeyDown: (UInt16, CGEventFlags) -> Bool

    private var tap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    init(onKeyDown: @escaping (UInt16, CGEventFlags) -> Bool) {
        self.onKeyDown = onKeyDown
    }

    var isRunning: Bool { tap != nil }

    /// Install and enable the tap on the current (main) run loop.
    /// Returns `false` if the tap could not be created — typically missing Accessibility.
    func start() -> Bool {
        guard tap == nil else { return true }

        let mask = CGEventMask(1 << CGEventType.keyDown.rawValue)
        let context = Unmanaged.passUnretained(self).toOpaque()

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: eventTapCallback,
            userInfo: context
        ) else {
            return false
        }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)

        self.tap = tap
        self.runLoopSource = source
        return true
    }

    func stop() {
        if let tap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
        }
        if let runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
        }
        tap = nil
        runLoopSource = nil
    }

    /// macOS disables a tap that takes too long or on certain user input; re-enable it.
    fileprivate func reEnable() {
        if let tap {
            CGEvent.tapEnable(tap: tap, enable: true)
        }
    }

    fileprivate func handleKeyDown(_ keyCode: UInt16, _ flags: CGEventFlags) -> Bool {
        onKeyDown(keyCode, flags)
    }
}

/// Top-level (captureless) C callback. `self` is recovered from the userInfo pointer.
/// The tap is attached to the main run loop, so the callback runs main-actor isolated —
/// we extract only Sendable values (the key code) before hopping, never the CGEvent.
private func eventTapCallback(
    proxy: CGEventTapProxy,
    type: CGEventType,
    event: CGEvent,
    userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    guard let userInfo else { return Unmanaged.passUnretained(event) }
    let controller = Unmanaged<EventTapController>.fromOpaque(userInfo).takeUnretainedValue()

    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        MainActor.assumeIsolated { controller.reEnable() }
        return Unmanaged.passUnretained(event)
    }

    guard type == .keyDown else { return Unmanaged.passUnretained(event) }

    let keyCode = UInt16(truncatingIfNeeded: event.getIntegerValueField(.keyboardEventKeycode))
    let flags = event.flags
    let consumed = MainActor.assumeIsolated { controller.handleKeyDown(keyCode, flags) }
    return consumed ? nil : Unmanaged.passUnretained(event)
}
