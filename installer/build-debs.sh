#!/usr/bin/env bash
# installer/build-debs.sh
# Builds the four ZORK metapackage .deb files and the zork-optimizations
# content package from the source tree.
#
# Usage: ./installer/build-debs.sh [output-dir]
#
# Produces:
#   <out>/zork-optimizations_26.10.0_amd64.deb
#   <out>/zork-minimal_26.10.0_amd64.deb
#   <out>/zork-desktop_26.10.0_all.deb
#   <out>/zork-meta_26.10.0_all.deb
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
OUT="${1:-$ROOT/build/debs}"
VERSION="26.10.0"

mkdir -p "$OUT"

# 1. zork-optimizations (content package)
#    Payload: /usr/share/tuned/zork-*, /usr/share/zork/*, /etc/sysctl.d/99-zork.conf
#    The source files live in ../zork-optimizations/.
PKG_DIR="$(mktemp -d)"
trap 'rm -rf "$PKG_DIR"' EXIT

# --- zork-optimizations ---
OPT_DIR="$PKG_DIR/zork-optimizations"
mkdir -p "$OPT_DIR/usr/share/tuned/zork-performance" \
         "$OPT_DIR/usr/share/tuned/zork-balanced" \
         "$OPT_DIR/usr/share/zork" \
         "$OPT_DIR/etc/sysctl.d"

# tuned profiles
cp "$ROOT/zork-optimizations/tuned/zork-performance.conf" \
   "$OPT_DIR/usr/share/tuned/zork-performance/tuned.conf" 2>/dev/null || \
  install -d "$OPT_DIR/usr/share/tuned/zork-performance"
cp "$ROOT/zork-optimizations/tuned/zork-balanced.conf" \
   "$OPT_DIR/usr/share/tuned/zork-balanced/tuned.conf" 2>/dev/null || \
  install -d "$OPT_DIR/usr/share/tuned/zork-balanced"

# zork-kde.sh
if [ -f "$ROOT/zork-optimizations/zork-kde.sh" ]; then
  cp "$ROOT/zork-optimizations/zork-kde.sh" "$OPT_DIR/usr/share/zork/"
  chmod +x "$OPT_DIR/usr/share/zork/zork-kde.sh"
fi

# sysctl
if [ -f "$ROOT/zork-optimizations/sysctl/99-zork.conf" ]; then
  cp "$ROOT/zork-optimizations/sysctl/99-zork.conf" \
     "$OPT_DIR/etc/sysctl.d/"
fi

# systemd unit
if [ -f "$ROOT/zork-optimizations/systemd/zork-cpu-governor.service" ]; then
  mkdir -p "$OPT_DIR/etc/systemd/system"
  cp "$ROOT/zork-optimizations/systemd/zork-cpu-governor.service" \
     "$OPT_DIR/etc/systemd/system/"
fi

# control file
install -d "$OPT_DIR/DEBIAN"
cp "$HERE/deb-src/zork-optimizations/DEBIAN/control" "$OPT_DIR/DEBIAN/control"

echo "==> Building zork-optimizations deb"
dpkg-deb --build --root-owner-group \
  "$OPT_DIR" \
  "$OUT/zork-optimizations_${VERSION}_amd64.deb"

# --- zork-minimal (metapackage, no payload) ---
MIN_DIR="$PKG_DIR/zork-minimal"
mkdir -p "$MIN_DIR/DEBIAN"
cp "$HERE/deb-src/zork-minimal/DEBIAN/control" "$MIN_DIR/DEBIAN/control"
echo "==> Building zork-minimal deb"
dpkg-deb --build --root-owner-group \
  "$MIN_DIR" \
  "$OUT/zork-minimal_${VERSION}_amd64.deb"

# --- zork-desktop (metapackage) ---
DESK_DIR="$PKG_DIR/zork-desktop"
mkdir -p "$DESK_DIR/DEBIAN"
cp "$HERE/deb-src/zork-desktop/DEBIAN/control" "$DESK_DIR/DEBIAN/control"
echo "==> Building zork-desktop deb"
dpkg-deb --build --root-owner-group \
  "$DESK_DIR" \
  "$OUT/zork-desktop_${VERSION}_all.deb"

# --- zork-meta (top-level metapackage) ---
META_DIR="$PKG_DIR/zork-meta"
mkdir -p "$META_DIR/DEBIAN"
cp "$HERE/deb-src/zork-meta/DEBIAN/control" "$META_DIR/DEBIAN/control"
echo "==> Building zork-meta deb"
dpkg-deb --build --root-owner-group \
  "$META_DIR" \
  "$OUT/zork-meta_${VERSION}_all.deb"

echo "==> All debs written to $OUT"
ls -lh "$OUT"
