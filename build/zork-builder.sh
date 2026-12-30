#!/usr/bin/env bash
# build/zork-builder.sh — Master build script
#
# Produces a bootable ZORK-MAINLINE ISO based on:
#   - Ubuntu 26.10 (Questing) desktop-base
#   - Liquorix 7.3-2 kernel
#   - KDE Plasma 6.8
#   - ZORK optimizations
#
# Usage:
#   ./build/zork-builder.sh [output-dir]
#
# The script orchestrates:
#   1. Downloading the Ubuntu 26.10 desktop-base ISO
#   2. Mounting and preparing the squashfs root filesystem
#   3. Installing ZORK packages (kernel, KDE, optimizations)
#   4. Applying ZORK branding to the installer (subiquity)
#   5. Rebuilding the ISO with an appropriate GRUB menu
#
# Requirements:
#   - Ubuntu 24.04+ host (or a QEMU/KVM VM with the same base)
#   - ~50 GB free disk space
#   - Network access
#   - Tools: debootstrap, genisoimage, xorriso, squashfs-tools,
#     dosfstools, e2fsprogs
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
OUT="${1:-$ROOT/build/dist}"
WORK="$(mktemp -d /tmp/zork-build-XXXXXX)"
trap 'rm -rf "$WORK"' EXIT

UBUNTU_VERSION="26.10"
UBUNTU_CODENAME="questing"
UBUNTU_BASE="ubuntu-26.10-desktop-amd64.iso"
UBUNTU_MIRROR="https://releases.ubuntu.com"

echo "============================================================"
echo " ZORK-MAINLINE ISO builder"
echo " Base: Ubuntu ${UBUNTU_VERSION} (${UBUNTU_CODENAME})"
echo " Kernel: Liquorix 7.3-2"
echo " Desktop: KDE Plasma 6.8"
echo "============================================================"

mkdir -p "$OUT"
cd "$WORK"

# ----------------------------------------------------------------
# 1. Download the Ubuntu base ISO
# ----------------------------------------------------------------
echo "==> [1/6] Downloading ${UBUNTU_BASE}"
BASE_ISO="$WORK/${UBUNTU_BASE}"
curl -fL --retry 3 -o "$BASE_ISO" \
  "${UBUNTU_MIRROR}/${UBUNTU_VERSION}/${UBUNTU_BASE}"
echo "    Downloaded $(du -h "$BASE_ISO" | cut -f1)"

# ----------------------------------------------------------------
# 2. Mount and extract the ISO
# ----------------------------------------------------------------
echo "==> [2/6] Extracting ISO and preparing root filesystem"
mkdir -p "$WORK/iso"
mount -o loop "$BASE_ISO" "$WORK/iso" || {
  # Fallback: use xorriso if loop-mount is not permitted
  xorriso -osirrox on -indev "$BASE_ISO" -extract / "$WORK/iso" 2>/dev/null || {
    echo "ERROR: cannot mount or extract the base ISO" >&2
    exit 1
  }
}

mkdir -p "$WORK/rootfs"
# Extract the squashfs root filesystem
SQUASH_PATH=""
for cand in "$WORK/iso/casperovl" "$WORK/iso/live" "$WORK/iso"; do
  if [ -f "$cand/filesystem.squashfs" ]; then
    SQUASH_PATH="$cand/filesystem.squashfs"
    break
  fi
done
if [ -z "$SQUASH_PATH" ]; then
  echo "ERROR: filesystem.squashfs not found in the base ISO" >&2
  exit 1
fi

unsquashfs -d "$WORK/rootfs" "$SQUASH_PATH"
echo "    Unpacked $(du -sh "$WORK/rootfs" | cut -f1) of root filesystem"

# ----------------------------------------------------------------
# 3. chroot + install ZORK packages
# ----------------------------------------------------------------
echo "==> [3/6] chroot and install ZORK packages"

# Bind-mount essential /dev and /proc for apt inside the chroot
for p in dev dev/pts proc sys run; do
  mkdir -p "$WORK/chroot/$p"
  mount --bind "/$p" "$WORK/chroot/$p"
done

# Copy ZORK artifacts into the chroot
mkdir -p "$WORK/chroot/zork"
cp -r "$ROOT/kernel" "$WORK/chroot/zork/kernel"
cp -r "$ROOT/zork-optimizations" "$WORK/chroot/zork/zork-optimizations"
cp -r "$ROOT/installer" "$WORK/chroot/zork/installer"
cp -r "$ROOT/logo" "$WORK/chroot/zork/logo"

# Build the kernel debs first (this may take 20-40 minutes)
if [ ! -d "$ROOT/build/kernel" ] || [ -z "$(ls -A "$ROOT/build/kernel"/*.deb 2>/dev/null)" ]; then
  echo "    Building Liquorix 7.3-2 kernel debs (this may take a while)..."
  "$ROOT/kernel/build-liquorix.sh" "$ROOT/build/kernel"
fi
cp "$ROOT/build/kernel"/*.deb "$WORK/chroot/zork/packages/" 2>/dev/null || true

# Build the ZORK metapackage debs
if [ ! -d "$ROOT/build/debs" ] || [ -z "$(ls -A "$ROOT/build/debs"/*.deb 2>/dev/null)" ]; then
  "$ROOT/installer/build-debs.sh" "$ROOT/build/debs"
fi
cp "$ROOT/build/debs"/*.deb "$WORK/chroot/zork/packages/"

# chroot and run apt
echo "    chroot: apt-get update + install ZORK packages"
chroot "$WORK/chroot" /bin/bash -c '
  export DEBIAN_FRONTEND=noninteractive
  apt-get update
  apt-get install -y --no-install-recommends debootstrap
  cd /zork/packages
  dpkg -i *.deb 2>&1 || true
  apt-get install -y -f 2>&1 || true
  # Apply ZORK branding
  /zork/installer/installer-branding.sh
  # Install the Liquorix kernel
  apt-get install -y linux-image-liquorix 2>&1 || true
'
echo "    chroot: done"

# Clean up
for p in dev dev/pts proc sys run; do
  umount "$WORK/chroot/$p" 2>/dev/null || true
done

# ----------------------------------------------------------------
# 4. Re-pack the squashfs
# ----------------------------------------------------------------
echo "==> [4/6] Repacking the root filesystem"
mkdir -p "$WORK/iso/casper"
mksquashfs "$WORK/rootfs" "$WORK/iso/casper/filesystem.squashfs" -comp zstd
echo "    New squashfs: $(du -h "$WORK/iso/casper/filesystem.squashfs" | cut -f1)"

# ----------------------------------------------------------------
# 5. Add ZORK logo and GRUB entries to the ISO
# ----------------------------------------------------------------
echo "==> [5/6] Injecting ZORK branding"
# Logo for the installer
mkdir -p "$WORK/iso/EFI"
cp "$ROOT/logo/logo-installer.svg" "$WORK/iso/EFI/zork-logo.svg" 2>/dev/null || true

# Add a ZORK splash to the GRUB theme directory
if [ -d "$WORK/iso/grub" ]; then
  mkdir -p "$WORK/iso/grub/theme/zork"
  cp "$ROOT/logo/logo-installer.svg" "$WORK/iso/grub/theme/zork/logo.svg" 2>/dev/null || true
fi

# ----------------------------------------------------------------
# 6. Build the final ISO
# ----------------------------------------------------------------
echo "==> [6/6] Building the final ISO"

ISO_OUT="$OUT/zork-${UBUNTU_VERSION}-desktop-amd64.iso"

# Use genisoimage for a hybrid ISO (bootable on BIOS and UEFI)
genisoimage -o "$ISO_OUT" \
  -r -V "ZORK_26.10" \
  -J -joliet-long \
  -graft-points \
    "iso=$WORK/iso" \
    "boot.catalog=$WORK/iso/boot.catalog" \
    "boot.image:$WORK/iso/boot.img" \
    "boot.catalog:$WORK/iso/boot.catalog" \
  "$WORK/iso"

echo ""
echo "============================================================"
echo " ZORK-MAINLINE ISO build complete"
echo " Output: $ISO_OUT"
echo "============================================================"
ls -lh "$ISO_OUT"

# SHA256 checksum
( cd "$OUT" && sha256sum "zork-${UBUNTU_VERSION}-desktop-amd64.iso" > SHA256SUMS )
echo " SHA256:"
cat "$OUT/SHA256SUMS"
