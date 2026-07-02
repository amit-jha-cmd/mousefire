import AppKit
import MouseFireKit

/// Human-readable labels for hardware key codes — used by the Preferences recorders to show
/// what a binding is. Assumes an ANSI/QWERTY layout (matching the position-based design).
enum KeyName {
    /// Label for a key press event (prefers the typed character, with named special keys).
    static func label(for event: NSEvent) -> String {
        if let special = specialByCode[event.keyCode] { return special }
        if let chars = event.charactersIgnoringModifiers?.uppercased(), !chars.isEmpty, chars != " " {
            return chars
        }
        return ansiByCode[event.keyCode] ?? "•"
    }

    /// Label for a stored key code (no event available, e.g. showing scroll bindings).
    static func label(forKeyCode keyCode: UInt16) -> String {
        specialByCode[keyCode] ?? ansiByCode[keyCode] ?? "•"
    }

    private static let specialByCode: [UInt16: String] = [
        126: "↑", 125: "↓", 123: "←", 124: "→",
        49: "Space", 36: "↩", 48: "⇥", 51: "⌫", 53: "Esc", 117: "⌦",
    ]

    private static let ansiByCode: [UInt16: String] = [
        0: "A", 1: "S", 2: "D", 3: "F", 4: "H", 5: "G", 6: "Z", 7: "X", 8: "C", 9: "V", 11: "B",
        12: "Q", 13: "W", 14: "E", 15: "R", 16: "Y", 17: "T", 31: "O", 32: "U", 34: "I", 35: "P",
        37: "L", 38: "J", 40: "K", 45: "N", 46: "M",
        18: "1", 19: "2", 20: "3", 21: "4", 23: "5", 22: "6", 26: "7", 28: "8", 25: "9", 29: "0",
    ]
}

/// Maps Cocoa event modifier flags to the kit's `KeyModifiers` (for the hotkey recorder).
extension KeyModifiers {
    init(_ flags: NSEvent.ModifierFlags) {
        self.init(
            control: flags.contains(.control),
            option: flags.contains(.option),
            command: flags.contains(.command),
            shift: flags.contains(.shift)
        )
    }
}
