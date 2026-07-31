# Changelog

All notable changes to MouseFire are documented here. The format is based on
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- **Practice** — a scored target-practice trainer (open **Practice…** from the menu-bar
  menu). Targets spawn in an arena you click with real grid mode; choose **Timed** rounds
  (30 s, with an accuracy / targets-per-minute / reaction-time / best-streak summary and a
  remembered personal best per difficulty) or endless **Free play**, at Easy/Medium/Hard
  target sizes. The scoring core (`PracticeSession`) is a pure, unit-tested reducer.
- **Configurable grid depth** — set how many levels the grid narrows before it clicks
  (2–8) in **Settings → Grid depth**. Persisted with the rest of your settings.

### Changed

- The default grid depth is now **5 levels** (was 4), for more precise targeting out of
  the box. `Space`/`Return` still clicks the current cell sooner.

### Fixed

- The overlay no longer slips **behind other always-on-top windows**. It now sits at the
  assistive-technology window level (above the level ordinary utilities use) and re-asserts
  itself whenever another app activates while it is shown. Secure system UI (password /
  login prompts) still correctly draws above it, by design.



First public release.

### Added

- **Grid mode** (`⌃⌥⌘M`) — a recursive 3×3 grid overlays the active screen; press a
  cell key to zoom in and the fourth press clicks. A magnifier **loupe** keeps deep
  levels readable. Press `Space`/`Return` to click sooner.
- **Smart mode** (`⌃⌥⌘F`) — labels actionable elements discovered through the
  Accessibility tree; type a hint to activate, using the element's own press action
  when available and falling back to a synthetic click.
- **Scroll mode** (`⌃⌥⌘S`) — arrow keys or `H J K L` scroll the area under the pointer.
- Right-click (hold `⌃`), double-click (hold `⌥`), `Backspace` to undo one level,
  `Escape` to cancel.
- **Settings** — remap the grid keys, record activation hotkeys (a chord or a modifier
  double-tap), rebind the scroll keys, and customize the colour theme; persisted to
  `UserDefaults`.
- Native Swift 6 (AppKit + SwiftUI), **zero third-party dependencies**; signed with
  the Hardened Runtime and run without the App Sandbox by necessity.

[Unreleased]: https://github.com/amit-jha-cmd/mousefire/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/amit-jha-cmd/mousefire/releases/tag/v0.1.0
