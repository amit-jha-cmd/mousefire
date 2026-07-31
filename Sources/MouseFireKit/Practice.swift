import CoreGraphics
import Foundation

// MARK: - Seeded RNG

/// A tiny, deterministic PRNG (SplitMix64). The practice core uses it so target placement is
/// reproducible: seed it the same way and you get the same sequence of targets every run,
/// which is what makes `PracticeSession` exhaustively unit-testable. State is a single
/// `UInt64`, so the whole session stays `Equatable` and `Sendable` with no reference types.
public struct SplitMix64: RandomNumberGenerator, Equatable, Sendable {
    public private(set) var state: UInt64

    public init(seed: UInt64) { state = seed }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// A uniform `Double` in `[0, 1)`. Uses the top 53 bits, which map exactly onto a double's
    /// mantissa, so the distribution has no gaps or bias.
    public mutating func nextUnit() -> Double {
        Double(next() >> 11) * (1.0 / 9_007_199_254_740_992.0)
    }
}

// MARK: - Difficulty & round

/// Practice difficulty, expressed as the on-screen target size. Smaller targets force deeper
/// grid drilling to hit, so they train precision; larger ones train speed.
public enum PracticeDifficulty: String, CaseIterable, Codable, Equatable, Sendable {
    case easy
    case medium
    case hard

    /// Target diameter in points.
    public var targetDiameter: CGFloat {
        switch self {
        case .easy: return 84
        case .medium: return 52
        case .hard: return 30
        }
    }

    public var label: String {
        switch self {
        case .easy: return "Easy"
        case .medium: return "Medium"
        case .hard: return "Hard"
        }
    }
}

/// A round's stopping rule.
public enum PracticeRound: Equatable, Sendable {
    /// Fixed wall-clock length in seconds; the round ends when it elapses.
    case timed(TimeInterval)
    /// No end — targets keep coming until the user stops.
    case freePlay

    public static let standardTimed = PracticeRound.timed(30)
}

/// Tunable behaviour for a practice session. Defaults live in `.standard`.
public struct PracticeConfig: Equatable, Sendable {
    public var difficulty: PracticeDifficulty
    public var round: PracticeRound
    /// Fraction of each arena edge kept clear so a target's circle never sits half-off-screen.
    /// Clamped to `0...0.45`.
    public var edgeInset: Double

    public init(
        difficulty: PracticeDifficulty = .medium,
        round: PracticeRound = .standardTimed,
        edgeInset: Double = 0.06
    ) {
        self.difficulty = difficulty
        self.round = round
        self.edgeInset = Swift.min(Swift.max(edgeInset, 0), 0.45)
    }

    public static let standard = PracticeConfig()
}

// MARK: - Target & stats

/// One target the user must click.
public struct PracticeTarget: Equatable, Sendable {
    public let id: Int
    /// Center in arena-normalized coordinates: `(0, 0)` top-left … `(1, 1)` bottom-right.
    public let centerUnit: CGPoint
    /// When it appeared, for reaction timing.
    public let spawnTime: TimeInterval

    public init(id: Int, centerUnit: CGPoint, spawnTime: TimeInterval) {
        self.id = id
        self.centerUnit = centerUnit
        self.spawnTime = spawnTime
    }
}

/// A snapshot of a session's score. Derived, never stored — see `PracticeSession.stats(at:)`.
public struct PracticeStats: Equatable, Sendable {
    public let hits: Int
    public let misses: Int
    public let bestStreak: Int
    /// `hits / (hits + misses)` in `0...1`; `0` before any click.
    public let accuracy: Double
    /// Successful targets per minute of elapsed play.
    public let targetsPerMinute: Double
    /// Mean time from spawn to hit, in milliseconds; `0` with no hits.
    public let averageReactionMs: Double

    public init(
        hits: Int,
        misses: Int,
        bestStreak: Int,
        accuracy: Double,
        targetsPerMinute: Double,
        averageReactionMs: Double
    ) {
        self.hits = hits
        self.misses = misses
        self.bestStreak = bestStreak
        self.accuracy = accuracy
        self.targetsPerMinute = targetsPerMinute
        self.averageReactionMs = averageReactionMs
    }

    public static let zero = PracticeStats(
        hits: 0, misses: 0, bestStreak: 0, accuracy: 0, targetsPerMinute: 0, averageReactionMs: 0
    )
}

// MARK: - Session

/// The practice state machine: a pure, value-type reducer that owns target placement, scoring,
/// streaks, and the round lifecycle. Like `SelectionState`, it holds no timers or I/O — the host
/// feeds it monotonic timestamps (`start`/`tick`/`registerHit`/`registerMiss`/`stop`) and reads
/// back geometry and stats — which keeps every transition deterministic and testable.
public struct PracticeSession: Equatable, Sendable {
    public let config: PracticeConfig

    /// The target to click now, or `nil` before start / after the round ends.
    public private(set) var current: PracticeTarget?
    public private(set) var hits: Int
    public private(set) var misses: Int
    /// Consecutive hits without a miss.
    public private(set) var streak: Int
    public private(set) var bestStreak: Int
    /// True once the round has ended (timed expiry or an explicit `stop`).
    public private(set) var finished: Bool

    private var reactions: [TimeInterval]
    private var startTime: TimeInterval
    private var elapsedAtFinish: TimeInterval
    private var rng: SplitMix64
    private var spawnCounter: Int
    private var started: Bool

    public init(config: PracticeConfig = .standard, seed: UInt64) {
        self.config = config
        current = nil
        hits = 0
        misses = 0
        streak = 0
        bestStreak = 0
        finished = false
        reactions = []
        startTime = 0
        elapsedAtFinish = 0
        rng = SplitMix64(seed: seed)
        spawnCounter = 0
        started = false
    }

    public var hasStarted: Bool { started }

    // MARK: Lifecycle

    /// Begin the round at `now`, placing the first target.
    public mutating func start(at now: TimeInterval) {
        startTime = now
        started = true
        finished = false
        spawnTarget(at: now)
    }

    /// End a round early (e.g. the free-play "Stop" button), freezing elapsed time at `now`.
    public mutating func stop(at now: TimeInterval) {
        guard started, !finished else { return }
        elapsedAtFinish = Swift.max(0, now - startTime)
        finished = true
        current = nil
    }

    /// Advance wall-clock. Returns `true` if this tick ended a timed round.
    @discardableResult
    public mutating func tick(now: TimeInterval) -> Bool {
        guard started, !finished, case let .timed(duration) = config.round else { return false }
        if now - startTime >= duration {
            elapsedAtFinish = duration
            finished = true
            current = nil
            return true
        }
        return false
    }

    // MARK: Clicks

    /// Record a successful click on the current target and spawn the next one.
    public mutating func registerHit(at now: TimeInterval) {
        guard started, !finished, let target = current else { return }
        reactions.append(Swift.max(0, now - target.spawnTime))
        hits += 1
        streak += 1
        bestStreak = Swift.max(bestStreak, streak)
        spawnTarget(at: now)
    }

    /// Record a click that missed the target. Resets the streak but keeps the same target, so a
    /// whiff doesn't move the goalposts — the user keeps aiming at it.
    public mutating func registerMiss(at now: TimeInterval) {
        guard started, !finished, current != nil else { return }
        misses += 1
        streak = 0
    }

    private mutating func spawnTarget(at now: TimeInterval) {
        spawnCounter += 1
        let lo = config.edgeInset
        let span = 1 - 2 * lo
        let x = lo + rng.nextUnit() * span
        let y = lo + rng.nextUnit() * span
        current = PracticeTarget(id: spawnCounter, centerUnit: CGPoint(x: x, y: y), spawnTime: now)
    }

    // MARK: Derived

    /// Seconds left in a timed round; `0` for free-play or once finished.
    public func remaining(at now: TimeInterval) -> TimeInterval {
        guard case let .timed(duration) = config.round else { return 0 }
        if finished { return 0 }
        guard started else { return duration }
        return Swift.max(0, duration - (now - startTime))
    }

    /// Wall-clock time played so far (frozen once finished).
    public func elapsed(at now: TimeInterval) -> TimeInterval {
        guard started else { return 0 }
        if finished { return elapsedAtFinish }
        return Swift.max(0, now - startTime)
    }

    public func stats(at now: TimeInterval) -> PracticeStats {
        let attempts = hits + misses
        let accuracy = attempts > 0 ? Double(hits) / Double(attempts) : 0
        let seconds = elapsed(at: now)
        let perMinute = seconds > 0 ? Double(hits) / seconds * 60 : 0
        let avgReactionMs = reactions.isEmpty
            ? 0
            : reactions.reduce(0, +) / Double(reactions.count) * 1000
        return PracticeStats(
            hits: hits,
            misses: misses,
            bestStreak: bestStreak,
            accuracy: accuracy,
            targetsPerMinute: perMinute,
            averageReactionMs: avgReactionMs
        )
    }
}
