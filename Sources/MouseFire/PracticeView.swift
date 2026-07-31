import Combine
import CoreGraphics
import Foundation
import MouseFireKit
import SwiftUI

/// Drives a practice round: owns the pure `PracticeSession`, a display-rate clock, and the
/// published values the HUD renders. All timing comes from `ProcessInfo.systemUptime` (monotonic),
/// fed into the session so scoring stays deterministic and testable.
@MainActor
final class PracticeViewModel: ObservableObject {
    @Published var difficulty: PracticeDifficulty = .medium
    @Published var isTimed: Bool = true

    @Published private(set) var isRunning = false
    @Published private(set) var finishedStats: PracticeStats?
    @Published private(set) var isNewBest = false
    @Published private(set) var remaining: TimeInterval = 30
    @Published private(set) var liveStats: PracticeStats = .zero
    @Published private(set) var currentStreak = 0
    @Published private(set) var currentTargetUnit: CGPoint?

    private let scores: PracticeScoreStore
    private var session: PracticeSession?
    private var clock: AnyCancellable?
    private let roundLength: TimeInterval = 30

    /// Diameter of the target currently in play (falls back to the picked difficulty when idle).
    var activeTargetDiameter: CGFloat {
        (session?.config.difficulty ?? difficulty).targetDiameter
    }

    private var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    init(scores: PracticeScoreStore) { self.scores = scores }

    func best(for difficulty: PracticeDifficulty) -> Double? { scores.best(for: difficulty) }

    func start() {
        let round: PracticeRound = isTimed ? .timed(roundLength) : .freePlay
        var session = PracticeSession(
            config: PracticeConfig(difficulty: difficulty, round: round),
            seed: UInt64.random(in: .min ... .max)
        )
        session.start(at: now)
        self.session = session
        finishedStats = nil
        isNewBest = false
        isRunning = true
        currentTargetUnit = session.current?.centerUnit
        refresh()
        startClock()
    }

    /// The "Stop" button (mainly for free-play) — ends the round now.
    func stop() {
        guard var session, isRunning else { return }
        session.stop(at: now)
        self.session = session
        finishRound()
    }

    func handleClick(hit: Bool) {
        guard var session, isRunning else { return }
        let moment = now
        if hit { session.registerHit(at: moment) } else { session.registerMiss(at: moment) }
        self.session = session
        currentTargetUnit = session.current?.centerUnit
        refresh()
    }

    /// Stop the clock when the window closes.
    func teardown() {
        clock?.cancel()
        clock = nil
    }

    private func startClock() {
        clock = Timer.publish(every: 1.0 / 30.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in self?.frame() }
    }

    private func frame() {
        guard var session, isRunning else { return }
        if session.tick(now: now) {
            self.session = session
            finishRound()
        } else {
            refresh() // countdown + live stats; session state is unchanged
        }
    }

    private func refresh() {
        guard let session else { return }
        let moment = now
        remaining = session.remaining(at: moment)
        liveStats = session.stats(at: moment)
        currentStreak = session.streak
    }

    private func finishRound() {
        teardown()
        isRunning = false
        currentTargetUnit = nil
        guard let session else { return }
        let stats = session.stats(at: now)
        liveStats = stats
        currentStreak = session.streak
        remaining = 0
        finishedStats = stats
        if case .timed = session.config.round {
            isNewBest = scores.record(targetsPerMinute: stats.targetsPerMinute, for: session.config.difficulty)
        }
    }
}

/// The Practice window: a scored target-practice trainer. Open the grid (`⌃⌥⌘M`) while this window
/// is focused and drill onto the target — the synthetic click lands here like it would in any app.
struct PracticeView: View {
    @StateObject private var model: PracticeViewModel

    init(scores: PracticeScoreStore) {
        _model = StateObject(wrappedValue: PracticeViewModel(scores: scores))
    }

    var body: some View {
        VStack(spacing: 0) {
            controlBar
            Divider()
            ZStack {
                PracticeArena(
                    targetUnit: model.currentTargetUnit,
                    targetDiameter: model.activeTargetDiameter,
                    onClick: { model.handleClick(hit: $0) }
                )
                if !model.isRunning {
                    idleCard
                }
            }
        }
        .frame(minWidth: 660, minHeight: 500)
        .onDisappear { model.teardown() }
    }

    // MARK: Control bar

    private var controlBar: some View {
        HStack(spacing: 14) {
            Picker("Difficulty", selection: $model.difficulty) {
                ForEach(PracticeDifficulty.allCases, id: \.self) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
            .disabled(model.isRunning)

            Picker("Round", selection: $model.isTimed) {
                Text("Timed").tag(true)
                Text("Free play").tag(false)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
            .disabled(model.isRunning)

            Spacer()

            if model.isRunning || model.finishedStats != nil {
                scoreboard
            }

            if model.isTimed, model.isRunning {
                Text(timeString(model.remaining))
                    .font(.system(.title3, design: .rounded).monospacedDigit())
                    .foregroundStyle(model.remaining <= 5 ? Color.red : Color.primary)
                    .frame(minWidth: 48)
            }

            Button(model.isRunning ? "Stop" : "Start") {
                if model.isRunning { model.stop() } else { model.start() }
            }
            .keyboardShortcut(model.isRunning ? .cancelAction : .defaultAction)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private var scoreboard: some View {
        HStack(spacing: 14) {
            stat("Hits", "\(model.liveStats.hits)")
            stat("Miss", "\(model.liveStats.misses)")
            stat("Acc", percent(model.liveStats.accuracy))
            stat("Streak", "\(model.currentStreak)")
        }
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(spacing: 0) {
            Text(value)
                .font(.system(.body, design: .rounded).weight(.semibold))
                .monospacedDigit()
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: Idle / summary card

    private var idleCard: some View {
        VStack(spacing: 16) {
            if let stats = model.finishedStats {
                Text("Round complete")
                    .font(.title2.weight(.semibold))
                summaryGrid(stats)
                if model.isNewBest {
                    Label("New personal best!", systemImage: "trophy.fill")
                        .foregroundStyle(.orange)
                        .font(.callout.weight(.semibold))
                }
                Button("Play again") { model.start() }
                    .keyboardShortcut(.defaultAction)
                    .controlSize(.large)
            } else {
                Text("Practice")
                    .font(.largeTitle.weight(.bold))
                Text("Press ⌃⌥⌘M to open the grid, then drill onto the target to click it. Space clicks sooner. Aim for speed and accuracy.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: 400)
                if let best = model.best(for: model.difficulty) {
                    Text("Best (\(model.difficulty.label)): \(Int(best.rounded())) targets/min")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                Button("Start") { model.start() }
                    .keyboardShortcut(.defaultAction)
                    .controlSize(.large)
            }
        }
        .padding(28)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .shadow(radius: 24)
        .padding()
    }

    private func summaryGrid(_ s: PracticeStats) -> some View {
        Grid(horizontalSpacing: 28, verticalSpacing: 10) {
            GridRow {
                summaryCell("Hits", "\(s.hits)")
                summaryCell("Accuracy", percent(s.accuracy))
            }
            GridRow {
                summaryCell("Targets / min", "\(Int(s.targetsPerMinute.rounded()))")
                summaryCell("Best streak", "\(s.bestStreak)")
            }
            GridRow {
                summaryCell("Avg reaction", "\(Int(s.averageReactionMs.rounded())) ms")
                summaryCell("Misses", "\(s.misses)")
            }
        }
    }

    private func summaryCell(_ label: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(.title3, design: .rounded).weight(.semibold))
                .monospacedDigit()
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: Formatting

    private func percent(_ value: Double) -> String { "\(Int((value * 100).rounded()))%" }

    private func timeString(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded(.up)))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
