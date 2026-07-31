import XCTest
@testable import MouseFireKit

final class PracticeSessionTests: XCTestCase {

    private func makeSession(
        difficulty: PracticeDifficulty = .medium,
        round: PracticeRound = .timed(30),
        seed: UInt64 = 42
    ) -> PracticeSession {
        PracticeSession(config: PracticeConfig(difficulty: difficulty, round: round), seed: seed)
    }

    // MARK: Seeded RNG

    func testSplitMix64IsDeterministicForASeed() {
        var a = SplitMix64(seed: 12345)
        var b = SplitMix64(seed: 12345)
        for _ in 0 ..< 100 {
            XCTAssertEqual(a.next(), b.next())
        }
    }

    func testSplitMix64UnitStaysInUnitInterval() {
        var rng = SplitMix64(seed: 999)
        for _ in 0 ..< 1000 {
            let u = rng.nextUnit()
            XCTAssertGreaterThanOrEqual(u, 0)
            XCTAssertLessThan(u, 1)
        }
    }

    // MARK: Lifecycle & placement

    func testStartSpawnsFirstTarget() {
        var session = makeSession()
        XCTAssertNil(session.current)
        XCTAssertFalse(session.hasStarted)

        session.start(at: 100)
        XCTAssertTrue(session.hasStarted)
        XCTAssertEqual(session.current?.id, 1)
        XCTAssertEqual(session.current?.spawnTime, 100)
    }

    func testTargetsAlwaysLandWithinEdgeInset() {
        let inset = 0.06
        var session = PracticeSession(config: PracticeConfig(round: .freePlay, edgeInset: inset), seed: 7)
        session.start(at: 0)
        for i in 1 ... 200 {
            guard let target = session.current else { return XCTFail("expected a target") }
            XCTAssertGreaterThanOrEqual(target.centerUnit.x, inset)
            XCTAssertLessThanOrEqual(target.centerUnit.x, 1 - inset)
            XCTAssertGreaterThanOrEqual(target.centerUnit.y, inset)
            XCTAssertLessThanOrEqual(target.centerUnit.y, 1 - inset)
            session.registerHit(at: Double(i))
        }
    }

    func testSameSeedProducesSameTargetSequence() {
        var a = makeSession(round: .freePlay, seed: 2024)
        var b = makeSession(round: .freePlay, seed: 2024)
        a.start(at: 0)
        b.start(at: 0)
        for i in 1 ... 50 {
            XCTAssertEqual(a.current?.centerUnit, b.current?.centerUnit, "target \(i) diverged")
            a.registerHit(at: Double(i))
            b.registerHit(at: Double(i))
        }
    }

    func testDifferentSeedsDiverge() {
        var a = makeSession(seed: 1)
        var b = makeSession(seed: 2)
        a.start(at: 0)
        b.start(at: 0)
        XCTAssertNotEqual(a.current?.centerUnit, b.current?.centerUnit)
    }

    // MARK: Hits & misses

    func testHitIncrementsScoreStreakAndSpawnsNewTarget() {
        var session = makeSession()
        session.start(at: 10)
        let firstID = session.current?.id

        session.registerHit(at: 10.4) // 400 ms reaction
        XCTAssertEqual(session.hits, 1)
        XCTAssertEqual(session.streak, 1)
        XCTAssertEqual(session.bestStreak, 1)
        XCTAssertEqual(session.current?.id, 2)
        XCTAssertNotEqual(session.current?.id, firstID)
        XCTAssertEqual(session.stats(at: 11).averageReactionMs, 400, accuracy: 1e-6)
    }

    func testMissIncrementsMissesResetsStreakButKeepsTarget() {
        var session = makeSession()
        session.start(at: 0)
        session.registerHit(at: 1) // streak 1
        session.registerHit(at: 2) // streak 2
        XCTAssertEqual(session.bestStreak, 2)

        let targetBeforeMiss = session.current?.id
        session.registerMiss(at: 3)
        XCTAssertEqual(session.misses, 1)
        XCTAssertEqual(session.streak, 0)
        XCTAssertEqual(session.bestStreak, 2) // preserved
        XCTAssertEqual(session.current?.id, targetBeforeMiss) // same target — retry
    }

    func testClicksIgnoredBeforeStartAndAfterFinish() {
        var session = makeSession(round: .timed(5))
        session.registerHit(at: 0) // before start
        XCTAssertEqual(session.hits, 0)

        session.start(at: 0)
        _ = session.tick(now: 5) // finish
        XCTAssertTrue(session.finished)

        session.registerHit(at: 6) // after finish
        XCTAssertEqual(session.hits, 0)
    }

    // MARK: Round lifecycle

    func testTimedRoundEndsAfterDuration() {
        var session = makeSession(round: .timed(30))
        session.start(at: 100)

        XCTAssertFalse(session.tick(now: 120))
        XCTAssertFalse(session.finished)
        XCTAssertEqual(session.remaining(at: 120), 10, accuracy: 1e-9)

        XCTAssertTrue(session.tick(now: 130))
        XCTAssertTrue(session.finished)
        XCTAssertNil(session.current)
        XCTAssertEqual(session.remaining(at: 130), 0)
    }

    func testRemainingBeforeStartIsFullDuration() {
        let session = makeSession(round: .timed(30))
        XCTAssertEqual(session.remaining(at: 999), 30)
    }

    func testFreePlayNeverEndsOnTick() {
        var session = makeSession(round: .freePlay)
        session.start(at: 0)
        XCTAssertFalse(session.tick(now: 10_000))
        XCTAssertFalse(session.finished)
        XCTAssertEqual(session.remaining(at: 10_000), 0) // not applicable to free-play
    }

    func testStopEndsFreePlayAndFreezesElapsed() {
        var session = makeSession(round: .freePlay)
        session.start(at: 100)
        session.registerHit(at: 101)
        session.stop(at: 160) // 60 s elapsed, 1 hit

        XCTAssertTrue(session.finished)
        XCTAssertNil(session.current)
        // Elapsed is frozen at 60 s regardless of the clock we pass now.
        XCTAssertEqual(session.stats(at: 9999).targetsPerMinute, 1, accuracy: 1e-9)
    }

    // MARK: Stats math

    func testAccuracyRateAndStreakMath() {
        var session = makeSession(round: .freePlay)
        session.start(at: 0)
        session.registerHit(at: 1)
        session.registerHit(at: 2)
        session.registerHit(at: 3)
        session.registerMiss(at: 4) // 3 hits, 1 miss

        let stats = session.stats(at: 60) // 60 s elapsed
        XCTAssertEqual(stats.hits, 3)
        XCTAssertEqual(stats.misses, 1)
        XCTAssertEqual(stats.accuracy, 0.75, accuracy: 1e-9)
        XCTAssertEqual(stats.targetsPerMinute, 3, accuracy: 1e-9) // 3 / 60 s × 60
        XCTAssertEqual(stats.averageReactionMs, 1000, accuracy: 1e-6) // each reaction was 1 s
        XCTAssertEqual(stats.bestStreak, 3)
    }

    func testStatsAreZeroBeforeAnyClick() {
        var session = makeSession()
        session.start(at: 0)
        XCTAssertEqual(session.stats(at: 0), .zero)
    }

    func testEqualSessionsWithSameHistoryCompareEqual() {
        var a = makeSession(round: .freePlay, seed: 5)
        var b = makeSession(round: .freePlay, seed: 5)
        a.start(at: 0)
        b.start(at: 0)
        a.registerHit(at: 1)
        b.registerHit(at: 1)
        XCTAssertEqual(a, b)
    }
}
