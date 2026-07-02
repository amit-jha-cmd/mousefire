#!/usr/bin/env bash
#
# make-icon.sh — regenerate Resources/MouseFire.icns from Scripts/generate_icon.swift.
#
# Renders a 1024×1024 master with CoreGraphics, downsamples the standard iconset
# ladder with sips, then packs it with iconutil. Run it whenever the icon design
# changes; the produced .icns is committed so contributors don't need to rebuild it.
#
# Usage: Scripts/make-icon.sh
set -euo pipefail

cd "$(dirname "$0")/.."

OUT="Resources/MouseFire.icns"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

ICONSET="$WORK/MouseFire.iconset"
MASTER="$WORK/icon-1024.png"
mkdir -p "$ICONSET"

echo "Rendering master…"
swift Scripts/generate_icon.swift "$MASTER" 1024 >/dev/null

# Apple's required iconset ladder: <size>[@2x].
gen() { # size  filename
    sips -z "$1" "$1" "$MASTER" --out "$ICONSET/$2" >/dev/null
}
gen 16   icon_16x16.png
gen 32   icon_16x16@2x.png
gen 32   icon_32x32.png
gen 64   icon_32x32@2x.png
gen 128  icon_128x128.png
gen 256  icon_128x128@2x.png
gen 256  icon_256x256.png
gen 512  icon_256x256@2x.png
gen 512  icon_512x512.png
cp "$MASTER" "$ICONSET/icon_512x512@2x.png"

echo "Packing $OUT…"
iconutil -c icns "$ICONSET" -o "$OUT"
echo "Done: $OUT ($(du -h "$OUT" | cut -f1))"
