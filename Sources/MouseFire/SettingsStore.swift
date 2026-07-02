import Foundation
import MouseFireKit

/// Loads, publishes, and persists user `Settings` (key bindings + colour theme) as JSON in
/// `UserDefaults`. Decoded settings are always sanitized, so corrupt or partial data falls
/// back to defaults rather than reaching the engine.
@MainActor
final class SettingsStore: ObservableObject {
    @Published var settings: Settings {
        didSet { save() }
    }

    private let defaults: UserDefaults
    private let storageKey = "settings.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode(Settings.self, from: data) {
            settings = decoded.sanitized()
        } else {
            settings = .standard
        }
    }

    /// Restore all defaults.
    func resetToDefaults() {
        settings = .standard
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        defaults.set(data, forKey: storageKey)
    }
}
