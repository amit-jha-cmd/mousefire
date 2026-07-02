/// The alphabet used for Smart-mode hint labels and the mapping from physical key codes
/// back to those characters. Like grid mode this is position-based (ANSI/QWERTY layout
/// assumed for display); per-layout translation is a future enhancement.
enum HintKeymap {
    /// Hint characters, ordered home-row-first so the shortest labels are the easiest reaches.
    static let alphabet: [Character] = [
        "a", "s", "d", "f", "g", "h", "j", "k", "l",
        "q", "w", "e", "r", "u", "i", "o", "p",
    ]

    private static let keyCodeToCharacter: [UInt16: Character] = [
        0: "a", 1: "s", 2: "d", 3: "f", 5: "g", 4: "h", 38: "j", 40: "k", 37: "l",
        12: "q", 13: "w", 14: "e", 15: "r", 32: "u", 34: "i", 31: "o", 35: "p",
    ]

    static func character(for keyCode: UInt16) -> Character? {
        keyCodeToCharacter[keyCode]
    }
}
