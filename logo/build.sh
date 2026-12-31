#!/usr/bin/env bash
# logo/Makefile — builds PNG variants of the ZORK logo for:
#   installer  (grub2-theme, subiquity)   512x512
#   website    (favicon + hero)            1024x1024 / 32x32 / 180x180
#   plasma     (wallpaper placeholder)     1920x1080
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
OUT="$HERE/dist"
mkdir -p "$OUT"

# Prefer librsvg (best SVG->PNG), fall back to ImageMagick, then rsvg-convert
if command -v rsvg-convert >/dev/null; then
  convert() { rsvg-convert -o "$1" -w "${2:-512}" "$3"; }
elif command -v convert >/dev/null; then
  convert() { command convert -background none -density 300 -resize "${3:-512}x${3:-512}" "$3" "$1"; }
else
  echo "ERROR: install librsvg2-bin (rsvg-convert) or imagemagick" >&2
  exit 1
fi

echo "==> installer logo"
convert "$OUT/logo-installer.png" 512 "$HERE/logo-installer.svg"
cp "$OUT/logo-installer.png" "$OUT/logo-512.png"

echo "==> website favicon and hero logo"
convert "$OUT/favicon-32.png" 32 "$HERE/logo-installer.svg"
convert "$OUT/apple-touch-icon.png" 180 "$HERE/logo-installer.svg"
convert "$OUT/logo.png" 1024 "$HERE/logo.svg"

echo "==> plasma wallpaper placeholder"
# The real 1920x1080 wallpaper is generated in the workflow; here we
# only emit a square placeholder if one is not shipped.
[ -f "$OUT/wallpaper.png" ] || \
  convert "$OUT/wallpaper.png" 1080 "$HERE/logo.svg"

echo "OK -> $OUT"
