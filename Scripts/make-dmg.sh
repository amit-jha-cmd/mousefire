#!/usr/bin/env bash
#
# make-dmg.sh — package a built MouseFire.app into a drag-to-Applications DMG.
#
# Produces a compressed, read-only .dmg whose window shows MouseFire.app next to an
# /Applications symlink, so installing is a single drag. Kept headless-friendly (no
# Finder/AppleScript window styling) so it runs identically on a laptop and in CI.
#
# Usage: Scripts/make-dmg.sh <path-to.app> <output.dmg> [volume-name]
set -euo pipefail

APP="${1:?usage: make-dmg.sh <app> <output.dmg> [volume-name]}"
DMG="${2:?usage: make-dmg.sh <app> <output.dmg> [volume-name]}"
VOL="${3:-MouseFire}"

[ -d "$APP" ] || { echo "error: app not found: $APP" >&2; exit 1; }

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

echo "Staging $APP…"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"

rm -f "$DMG"
echo "Building $DMG…"
hdiutil create \
    -volname "$VOL" \
    -srcfolder "$STAGE" \
    -fs HFS+ \
    -format UDZO \
    -imagekey zlib-level=9 \
    -quiet \
    "$DMG"

echo "Done: $DMG ($(du -h "$DMG" | cut -f1))"
