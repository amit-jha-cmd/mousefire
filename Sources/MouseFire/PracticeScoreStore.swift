import Foundation
import MouseFireKit

/// Persists the user's best targets-per-minute for each difficulty as JSON in `UserDefaults`, so
/// improvement is visible across sessions. Mirrors `SettingsStore`'s shape.
@MainActor
final class PracticeScoreStore: ObservableObject {
    /// Best targets/min keyed by `PracticeDifficulty.rawValue`.
    @Published private(set) var bests: [String: Double]

    private let defaults: UserDefaults
    private let storageKey = "practice.bests.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode([String: Double].self, from: data) {
            bests = decoded
        } else {
            bests = [:]
        }
    }

    func best(for difficulty: PracticeDifficulty) -> Double? { bests[difficulty.rawValue] }

    /// Record a completed timed run. Returns `true` only when it beat a previously stored best
    /// (a first-ever run is saved but not framed as breaking a record).
    @discardableResult
    func record(targetsPerMinute: Double, for difficulty: PracticeDifficulty) -> Bool {
        let key = difficulty.rawValue
        let prior = bests[key]
        guard targetsPerMinute > (prior ?? 0) else { return false }
        bests[key] = targetsPerMinute
        save()
        return prior != nil
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(bests) else { return }
        defaults.set(data, forKey: storageKey)
    }
}
