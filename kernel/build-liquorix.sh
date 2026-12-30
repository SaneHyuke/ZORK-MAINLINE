#!/usr/bin/env bash
# kernel/build-liquorix.sh
# Builds the Liquorix 7.3-2 kernel as Debian .deb packages.
#
# Usage:
#   ./kernel/build-liquorix.sh [output-dir]
#
# Requires:
#   - Ubuntu 24.04+ host (gcc, make, bc, flex, bison, libelf-dev,
#     libssl-dev, liblz4-dev, libzstd-dev, elfutils)
#   - ~8 GB RAM for a parallel build
#   - Network access to download kernel source from damentz/liquorix-package
#
# The script produces:
#   <out>/linux-image-7.3-2_amd64.deb
#   <out>/linux-headers-7.3-2_amd64.deb
#   <out>/zork-kernel_all.deb
#   <out>/zork-kernel_7.3-2_amd64.deb
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
OUT="${1:-$ROOT/build/kernel}"
LIQORIX_TAG="7.3-2"
LIQORIX_REPO="https://github.com/damentz/liquorix-package"
JOBS="$(nproc)"

mkdir -p "$OUT"
WORK="$(mktemp -d /tmp/zork-kernel-XXXXXX)"
trap 'rm -rf "$WORK"' EXIT

echo "==> Cloning Liquorix kernel source (tag $LIQORIX_TAG)"
git clone --depth 1 --branch "$LIQORIX_TAG" \
  "$LIQORIX_REPO" "$WORK/kernel"

cd "$WORK/kernel"

# The upstream repo provides a `make` wrapper that produces
# linux-image + linux-headers debs for Ubuntu.
# If the wrapper is missing, fall back to the classic kernel build.
if [ -f "build-debs.sh" ]; then
  echo "==> Using upstream build-debs.sh"
  bash build-debs.sh "$LIQORIX_TAG" 2>/dev/null || \
  {
    echo "==> Upstream wrapper failed; building manually"
    make -j"$JOBS" olddefconfig
    make -j"$JOBS"
    make -j"$JOBS" modules_prepare
    make bindeb-pkg KFLAVOR=amd64
  }
elif [ -f "Makefile" ]; then
  echo "==> Building manually with bindeb-pkg"
  make -j"$JOBS" olddefconfig
  make -j"$JOBS"
  make -j"$JOBS" modules_prepare
  make bindeb-pkg KFLAVOR=amd64
else
  echo "ERROR: no recognized build entry point in the Liquorix source tree" >&2
  exit 1
fi

# Collect the produced debs
echo "==> Collecting .deb artifacts"
find "$WORK" -maxdepth 2 -name '*.deb' -exec cp {} "$OUT/" \;

# Build the zork-kernel metapackage
echo "==> Building zork-kernel metapackage"
PKG="$WORK/zork-kernel-pkg"
mkdir -p "$PKG/DEBIAN"
cat > "$PKG/DEBIAN/control" <<EOF
Package: zork-kernel
Priority: required
Section: kernel
Maintainer: ZORK-MAINLINE Team <team@zork-mainline.dev>
Architecture: all
Version: 7.3-2
Depends:
  linux-image-liquorix=7.3-2
Description: ZORK-MAINLINE kernel metapackage
 Selects the Liquorix 7.3-2 kernel for ZORK-MAINLINE.
EOF
dpkg-deb --build --root-owner-group "$PKG" \
  "$OUT/zork-kernel_7.3-2_all.deb"

echo "==> Kernel debs written to $OUT"
ls -lh "$OUT"
