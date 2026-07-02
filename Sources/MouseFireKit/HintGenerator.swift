// MARK: - Hint label generation
//
// Smart mode labels each actionable on-screen element with a short keyboard "hint", which
// the user types to click it (Vimac / Homerow / Vimium style). The generator produces a
// **prefix-free** set of labels (no label is a prefix of another) so typing can resolve
// unambiguously, using the **shortest** labels possible for the given element count.

public enum HintGenerator {
    /// Generate `count` prefix-free labels over `alphabet`, shortest-first.
    ///
    /// Breadth-first construction (the Vimium algorithm): repeatedly take the oldest hint
    /// and extend it by every character, so the frontier always holds the shortest unused
    /// strings. Labels are built reversed (characters are prepended) and flipped at the end
    /// so that growth happens on a stable trailing character.
    public static func labels(count: Int, alphabet: [Character]) -> [String] {
        guard count > 0 else { return [] }
        precondition(alphabet.count >= 2, "hint alphabet needs at least two characters")

        var hints: [[Character]] = [[]]
        var offset = 0

        // Expand until enough leaf hints exist. The `hints.count == 1` guard forces at
        // least one expansion so a single element still gets a real (length-1) label.
        while (hints.count - offset) < count || hints.count == 1 {
            let prefix = hints[offset]
            offset += 1
            for character in alphabet {
                hints.append([character] + prefix)
            }
        }

        let chosen = hints[offset ..< (offset + count)]
        return chosen.map { String($0.reversed()) }.sorted()
    }
}
