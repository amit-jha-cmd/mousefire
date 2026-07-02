# Contributing to MouseFire

Thanks for your interest in improving MouseFire! It's a native macOS app written in
Swift 6 with **no third-party dependencies**, and it intends to stay that way.

## Requirements

- macOS 14 (Sonoma) or later
- A Swift 6 toolchain (Xcode 16+ or a matching standalone Swift toolchain)

No Apple Developer account is needed to build and run locally.

## Build and run

```sh
make app      # compile + assemble + ad-hoc-sign build/MouseFire.app
make run      # the above, then (re)launch it
make test     # run the unit test suite
make clean    # remove build artifacts
```

`make app` signs **ad-hoc** by default (`CODESIGN_IDENTITY=-`), so it works with no
signing identity. The app still needs the **Accessibility** permission at runtime —
grant it under System Settings → Privacy & Security → Accessibility on first launch.

Ad-hoc-signed rebuilds can reset that grant, so you may need to re-enable MouseFire
after rebuilding, or run `make reset-tcc` for a clean slate. If you have a stable
signing identity, pass it to keep the grant across rebuilds:

```sh
make app CODESIGN_IDENTITY="Apple Development: you@example.com (TEAMID)"
make identities   # list identities available on your machine
```

## Architecture rule: keep the core pure

The package is split in two on purpose (see `Package.swift`):

- **`MouseFireKit`** — pure, `Sendable` value types: geometry, coordinate spaces,
  key maps, the selection state machine. **No AppKit, no I/O, no system calls.**
- **`MouseFire`** — the AppKit/SwiftUI agent that wires the kit to the system
  (overlay panel, event tap, synthetic clicks, permissions).

Any interaction logic that *can* live in `MouseFireKit` *should*, so it can be
exhaustively unit-tested with no permissions and no UI. **New logic belongs in the
kit with tests; the app target stays a thin integration layer.** PRs that add
testable logic without tests, or that pull AppKit into `MouseFireKit`, will be asked
to refactor.

## Tests

`make test` must pass before you open a PR, and new or changed `MouseFireKit` logic
needs unit tests. Live behavior (overlay, event tap, click) is verified manually
after granting Accessibility — note what you tested, and on which macOS version, in
the PR.

## Style

- Match the surrounding code and the Swift API Design Guidelines. Avoid force-unwraps
  outside tests; keep kit types `Sendable`.
- Keep the **zero-dependency** rule. If you believe a dependency is unavoidable, open
  an issue to discuss it before adding it.
- Don't commit build output — `.build/` and `build/` are gitignored.

## Pull requests

- Keep PRs focused: one logical change each.
- Reference any related issue.
- Update `CHANGELOG.md` under the `## [Unreleased]` heading for user-facing changes.

By contributing, you agree that your contributions are licensed under the project's
[MIT License](LICENSE).
