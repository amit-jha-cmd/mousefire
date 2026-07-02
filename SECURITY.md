# Security Policy

MouseFire reads keystrokes and posts synthetic mouse events while its overlay is
active, and it runs **without the App Sandbox** (a sandboxed process cannot create
the consuming event tap it depends on). That makes its security properties more
important than those of a typical menu-bar utility, so they are documented here in
full.

## Supported versions

MouseFire is distributed as notarized releases. Security fixes land in the latest
released version — always run the most recent release.

| Version        | Supported |
| -------------- | --------- |
| latest `0.x`   | ✅        |
| older releases | ❌        |

## Reporting a vulnerability

**Please do not open a public issue for a security vulnerability.**

Report privately through either channel:

1. **GitHub Private Vulnerability Reporting** (preferred) — on this repository, open
   the **Security** tab → **Report a vulnerability**.
2. **Email** — amit.jha6700@gmail.com with the subject line `MouseFire security`.

Please include the affected version, your macOS version, a description of the issue,
and reproduction steps or a proof of concept if you have one. You can expect an
acknowledgement within a few days. When a fix is released you'll be credited in the
release notes unless you'd prefer to remain anonymous.

## Security model

These are the guarantees the codebase is built to uphold. A deviation from any of
them is a security bug worth reporting.

- **Keystrokes are never logged or persisted.** While the overlay is up, the event
  tap reads only the virtual key code and feeds it to an in-memory state machine;
  key content goes nowhere else and is dropped when the overlay dismisses.
- **No network.** MouseFire makes zero network calls — no telemetry, no update
  check, no analytics.
- **The keyboard tap is consuming and short-lived** — installed only while an
  overlay is visible and removed on dismiss — so the app touches the keyboard only
  during an active selection.
- **Minimum privilege.** Disabling the App Sandbox is the *only* relaxed protection,
  and only because event taps and synthetic events require it. No other entitlement
  is requested, and the app is signed with the **Hardened Runtime**.
- **Accessibility data stays local.** Smart mode reads UI element roles and geometry
  through the system Accessibility API and acts on them locally; element data is
  never logged or transmitted.
- **Screen Recording is optional and never stored.** When granted, it is used only
  to grab a single frame for the grid loupe; the snapshot lives in memory for the
  session and is discarded on dismiss or after a click. Decline it and everything
  works except the loupe.
- **Zero third-party code in the input path.** The entire keystroke pipeline is
  first-party and auditable; the project has no third-party dependencies.

## Distribution integrity

Official builds are signed with a **Developer ID Application** certificate and
**notarized and stapled** by Apple. If macOS reports that an official MouseFire build
is damaged, unsigned, or from an unidentified developer, do not bypass the warning —
confirm you downloaded it from the official GitHub Releases page or the Homebrew cask,
and report it here.
