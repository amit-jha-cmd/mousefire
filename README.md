# MouseFire

[![CI](https://github.com/amit-jha-cmd/mousefire/actions/workflows/ci.yml/badge.svg)](https://github.com/amit-jha-cmd/mousefire/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/amit-jha-cmd/mousefire?sort=semver)](https://github.com/amit-jha-cmd/mousefire/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
![Platform: macOS 14+](https://img.shields.io/badge/platform-macOS%2014%2B-blue)

Click anywhere on your Mac without touching the mouse.

Press a global hotkey and a **3×3 grid** appears over the active screen. Press a cell's key
to zoom into it — a finer grid appears — and after a few presses (5 by default,
**configurable**) it clicks. A magnifier **loupe** keeps the deep levels readable. Press
**Space** any time to click sooner. It's a fast, keyboard-only pointer built for people who
want to stop reaching for the trackpad. Inspired by [mouseless.click](https://mouseless.click).

> **Status:** v0.1.0 — grid + Smart mode + scroll mode; left / right / double-click;
> configurable keys, hotkeys & colours; active screen. Built natively in Swift (AppKit + SwiftUI),
> zero third-party dependencies.

## Install

**[Download the latest DMG →](https://github.com/amit-jha-cmd/mousefire/releases/latest)**

1. Open `MouseFire-<version>.dmg` and **drag MouseFire into Applications**.
2. Launch **MouseFire** from Applications. It's a menu-bar app — look for the cursor
   icon in the menu bar (no Dock icon, no window).
3. Grant **Accessibility** when prompted (see [below](#grant-accessibility-required)).

Official releases are **signed with a Developer ID and notarized by Apple**, so they
open with no Gatekeeper warning. You can verify a download against its published
checksum:

```sh
shasum -a 256 -c MouseFire-<version>.dmg.sha256
```

Prefer to build it yourself? See [Build & run](#build--run).

## How a click works

1. **`⌃⌥⌘M`** (default) — a 3×3 grid appears over the screen with the focused window.
2. **Narrow** — press a cell key (`Q W E / A S D / Z X C`, laid out to match each cell's
   on-screen position) to zoom into that cell; it becomes a new 3×3 grid.
3. **Read deep levels** — once cells get small, a **loupe** (magnified inset) appears in a
   corner showing the current cell enlarged with a big, readable grid (needs Screen
   Recording; see below).
4. **Click** — the grid stops after a set number of levels (**5 by default**, adjustable
   from 2 to 8 in Settings; the final grid is tinted green to signal the next press will
   click): the last selection clicks the chosen cell's center. Or press **Space** /
   **Return** any time to click the current cell's center.

| Key | Action |
| --- | --- |
| `Q W E / A S D / Z X C` | Pick a grid cell (spatial — matches on-screen position) |
| Final cell key | Clicks the chosen cell's center (grid stops after the configured number of levels) |
| `Space` / `Return` | Left-click the current cell's center now (stop early) |
| Hold `⌃` while clicking | Right-click instead (the macOS Control-click convention) |
| Hold `⌥` while clicking | Double-click instead |
| `Backspace` | Undo one level |
| `Escape` | Cancel without clicking |

While the overlay is up it owns the keyboard (every key is captured so nothing leaks to
the app underneath). `Escape` is always your way out.

## Smart mode (click by label)

Grid mode works on *anything* (it's pure geometry), but when an app exposes its controls to
Accessibility you can jump straight to them.

1. **`⌃⌥⌘F`** — MouseFire scans the focused window and drops a yellow **hint label** on each
   actionable element (buttons, links, fields, menu items, …).
2. **Type the hint** — non-matching hints disappear as you type and the entered characters
   grey out. When a hint is uniquely matched, that element is activated.
3. Activation uses the element's own Accessibility *press* action when available (no cursor
   movement, works even if occluded), falling back to a synthetic click at its center.

`Backspace` clears a character, `Escape` cancels. Apps that don't expose Accessibility
(games, some canvases) show no hints — use grid mode there.

## Scroll mode

Press **`⌃⌥⌘S`** to enter scroll mode: the arrow keys (or **H J K L**) scroll the area under
the pointer, repeating while held; **Esc** exits. Scroll events go to whatever is under the
cursor, so position it first with grid or Smart mode if needed.

## Practice

Grid mode has a real learning curve — the `Q W E / A S D / Z X C` layout and how many levels
it takes to land precisely only click after a bit of practice. **Practice…** in the menu-bar
menu opens a trainer to build that muscle memory without poking at live apps.

A target appears in the arena; open the grid (`⌃⌥⌘M`) and drill onto it — the click lands in
the arena just like it would anywhere else, and the trainer scores it.

- **Timed** rounds run for 30 seconds and end with a summary: accuracy, targets/min, average
  reaction time, and best streak. Your best targets/min per difficulty is remembered.
- **Free play** keeps spawning targets with a live scoreboard until you press **Stop**.
- **Easy / Medium / Hard** set the target size — smaller targets force deeper drilling, so
  they train precision. A missed click (one that lands off the target) breaks your streak but
  keeps the same target, so you can line the next attempt back up.

## Settings

Open **Settings…** from the menu-bar menu to:

- **Remap the grid keys** — click a cell, then press the key to bind it; if that key is
  already used, the two cells swap.
- **Set the grid depth** — how many levels the grid narrows before it clicks (2–8; 5 by
  default). Fewer levels click faster; more levels target more precisely.
- **Change the activation hotkeys** — record a new chord (e.g. `⌃⌥⌘M`) **or a modifier
  double-tap** (e.g. `⌥⌥`) for the grid, Smart, and scroll hotkeys; they re-register instantly.
- **Rebind the scroll keys** — set the key for each of up / down / left / right (defaults:
  the arrows + `H J K L`).
- **Change the colour theme** — pickers for cell borders, labels, hint badges and the loupe
  border, plus a scrim-dim slider.

Changes save immediately (to `UserDefaults`); "Restore Defaults" resets everything.

## Requirements

**To run** the released app: macOS 14 or later. Nothing else — the DMG is notarized.

**To build from source**, additionally:

- Xcode / Swift toolchain (Swift 6.0+)
- A code-signing identity is optional — `make app` signs **ad-hoc** by default so you
  can build with no Apple account.

## Build & run

```sh
make app     # compile + assemble + codesign build/MouseFire.app (ad-hoc)
make run     # the above, then (re)launch it
make test    # run the unit test suite
make dmg     # package a release build into dist/MouseFire-<version>.dmg
make clean   # remove build artifacts
make help    # list all targets
```

Sign with your own identity if needed (keeps the Accessibility grant stable across
rebuilds):

```sh
make app CODESIGN_IDENTITY="Apple Development: you@example.com (TEAMID)"
make identities   # list available identities
```

Cutting a signed + notarized release is documented in [RELEASING.md](RELEASING.md).

The app is a menu-bar agent — look for the cursor icon in the menu bar; there is no Dock
icon and no main window.

## Grant Accessibility (required)

MouseFire needs the **Accessibility** permission to capture keys while the overlay is up
and to post the click. On first launch it prompts you; or grant it manually:

**System Settings → Privacy & Security → Accessibility → enable MouseFire.**

The menu-bar menu shows the current status and has shortcuts to grant it / open Settings.
The only other permission is the **optional** Screen Recording below; no Input Monitoring,
no network.

If you rebuild and the permission seems lost, reset and re-grant:

```sh
make reset-tcc   # tccutil reset Accessibility app.mousefire.MouseFire
```

Using the same signing identity each build keeps the grant stable.

## Grant Screen Recording (optional — for the loupe)

The grid **loupe** (the magnified inset at deep levels) needs Screen Recording to capture
what it magnifies. The first time you drill into the grid, macOS prompts for it; enable
**MouseFire** under **System Settings → Privacy & Security → Screen Recording**, then
**relaunch** the app (Screen Recording grants only take effect after a restart).

Without it, grid and Smart mode still work — you just don't get the loupe.

## How it works

```
Sources/
  MouseFireKit/        Pure, Sendable, fully unit-tested core — no AppKit, no I/O
    CoordinateSpace      Typed Quartz (top-left) vs AppKit (bottom-left) spaces + converter
    GridSpec / Keymaps   Grid definitions; single source of truth for keys ↔ labels
    Geometry             Exact gap-free subdivision + recursion
    SelectionState       The interaction state machine (recursive 3×3 grid, stops after N levels → click)
    HintGenerator        Prefix-free shortest-label generator for Smart mode
    Loupe                Magnifier placement (corner farthest from the target)
    PracticeSession      The practice reducer (seeded target placement, scoring, round lifecycle)
  MouseFire/           The AppKit/SwiftUI agent app
    AppDelegate / MenuBarController / AccessibilityAuthorizer
    HotkeyManager        Native Carbon global hotkeys (grid ⌃⌥⌘M, Smart ⌃⌥⌘F)
    ScreenLocator        Active-screen detection (focused window → main → first)
    OverlaySession       Shared panel + event tap + inactivity failsafe (the mode seam)
    GridController        Grid mode: drives SelectionState
    HintController        Smart mode: drives the AX scan + hints
    AXElementScanner     Walks the frontmost app's AX tree for actionable elements
    AXActioner           AX press action with synthetic-click fallback
    HintKeymap           Smart-mode hint alphabet + keycode→character
    ScreenCapturer       One-shot ScreenCaptureKit grab for the loupe
    OverlayPanel / OverlayView / OverlayViewModel   Non-activating overlay + SwiftUI
    EventTapController   Consuming CGEvent keyboard tap (installed only while visible)
    ClickSynthesizer     CGEvent left-click in global Quartz points
    PracticeWindow* / PracticeView / PracticeArenaView   The scored practice trainer window
```

Key design choices:

- **All geometry and clicks live in one coordinate space** — global Quartz points,
  top-left origin (what `CGEvent` and `CGDisplayBounds` use). The AppKit frame is only
  touched to position the panel. This avoids the classic "click lands in the wrong spot"
  bug; the conversion is type-checked and unit-tested.
- **A non-activating panel** floats over other apps (and full-screen Spaces) without
  stealing focus, so invoking MouseFire never deactivates what you're working in.
- **The keyboard tap is consuming and short-lived** — installed on show, removed on
  dismiss — so the app only ever touches the keyboard during an active selection.

## Security & privacy

- **Keystrokes are never logged or persisted.** The tap reads only the virtual key code
  and feeds it to the state machine; key content goes nowhere.
- **No network.** The app makes zero network calls.
- **Minimum privilege.** App Sandbox is off only because event taps / synthetic events
  require it; no other entitlement is requested. Signed with **Hardened Runtime**.
- **Zero third-party code in the input path** — the entire keystroke pipeline is
  first-party and auditable.
- **Smart mode adds no permission and no exfiltration** — it reads UI element roles and
  geometry through the same Accessibility grant and acts locally; element data is never
  logged or sent anywhere.
- **Screen Recording is optional and never stored** — used only to grab one frame for the
  grid loupe; the snapshot stays in memory for the session and is dropped on dismiss or
  after a click. Decline it and everything still works, minus the loupe.

## Testing

```sh
make test   # 95 unit tests: geometry, coordinates, state machine, settings, hotkeys, double-tap, hints, loupe, scroll, practice
```

The interaction core is isolated in `MouseFireKit` so it can be exhaustively tested with
no permissions or UI. Live behavior (overlay, tap, click) is verified manually after
granting Accessibility — see the steps in the project notes.

## Configuration

Grid keys, grid depth, activation hotkeys, scroll keys, and colours are all editable in the
**Settings** window (above) and persist in `UserDefaults`. Code defaults / other knobs:

- Defaults — `Settings.standard`, `HotkeySet.standard`, `ScrollBindings.standard`, `Theme.standard`
- Grid depth — `Settings.gridDepth` (user-set, clamped to `Settings.gridDepthRange`; default
  from `SelectionConfig.standard.maxDepth`); Smart-mode hint alphabet — `HintKeymap`
- Scanned element roles — `AXElementScanner`; scroll step — `ScrollSynthesizer`
- Inactivity failsafe — `OverlaySession`

## Roadmap

- **Persistent Smart mode** — re-scan and re-hint after each activation (like grid's sticky
  multi-click) instead of dismissing.
- **Scanner depth** — detect actionability by press-action (not just role), include menus
  and popovers, and add batched/background AX traversal for large windows.
- Click-and-drag mode (right-click, double-click, and scroll now shipped)
- Multi-monitor screen picker; raise target window before clicking (AX `kAXRaiseAction`)
- Layout-aware labels (non-QWERTY); preferences window, launch at login, hotkey recorder
