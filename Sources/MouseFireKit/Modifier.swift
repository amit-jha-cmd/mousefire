/// A single modifier key — the unit a double-tap hotkey is built on.
public enum Modifier: String, Codable, Equatable, Sendable, CaseIterable {
    case control
    case option
    case command
    case shift

    public var symbol: String {
        switch self {
        case .control: return "⌃"
        case .option: return "⌥"
        case .command: return "⌘"
        case .shift: return "⇧"
        }
    }
}
