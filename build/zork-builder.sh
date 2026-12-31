#!/usr/bin/env bash
# build/zork-builder.sh — Master build script
#
# Produces a bootable ZORK-MAINLINE ISO based on:
#   - Ubuntu 26.10 (Stonking) desktop-base
#   - Liquorix kernel (binary debs pre-downloaded into build/kernel/)
#   - KDE Plasma 6.8
#   - ZORK optimizations
#
# Usage:
#   sudo ./build/zork-builder.sh [output-dir]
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
#   - Network access, root privileges (sudo)
#   - Tools: xorriso, squashfs-tools, dosfstools, e2fsprogs, curl, dpkg-deb
set -euo pipefail

[ "$(id -u)" -eq 0 ] || {
  echo "ERROR: this script must be run as root (sudo ./build/zork-builder.sh)" >&2
  exit 1
}

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
OUT="${1:-$ROOT/build/dist}"
case "$OUT" in
  /*) ;;
  *) OUT="$(pwd)/$OUT" ;;
esac
WORK="$(mktemp -d /tmp/zork-build-XXXXXX)"
trap 'rm -rf "$WORK"' EXIT

UBUNTU_VERSION="26.10"
UBUNTU_CODENAME="stonking"
UBUNTU_BASE="ubuntu-26.10-desktop-amd64.iso"
UBUNTU_MIRROR="https://releases.ubuntu.com"

echo "============================================================"
echo " ZORK-MAINLINE ISO builder"
echo " Base: Ubuntu ${UBUNTU_VERSION} (${UBUNTU_CODENAME})"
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
# 2. Extract the ISO and prepare the root filesystem
# ----------------------------------------------------------------
echo "==> [2/6] Extracting ISO and preparing root filesystem"
mkdir -p "$WORK/iso"
xorriso -osirrox on -indev "$BASE_ISO" -extract / "$WORK/iso"

mkdir -p "$WORK/rootfs"
# Extract the squashfs root filesystem
# Ubuntu 26.10 uses casper/minimal.squashfs; older bases use filesystem.squashfs.
SQUASH_PATH=""
for cand in \
  "$WORK/iso/casper/filesystem.squashfs" \
  "$WORK/iso/casper/minimal.squashfs" \
  "$WORK/iso/live/filesystem.squashfs" \
  "$WORK/iso/filesystem.squashfs"; do
  if [ -f "$cand" ]; then
    SQUASH_PATH="$cand"
    break
  fi
done
if [ -z "$SQUASH_PATH" ]; then
  SQUASH_PATH="$(find "$WORK/iso" -maxdepth 3 -name '*.squashfs' -print -quit)"
fi
if [ -z "$SQUASH_PATH" ]; then
  echo "ERROR: no squashfs root filesystem found in the base ISO" >&2
  exit 1
fi
SQUASH_REL="${SQUASH_PATH#"$WORK/iso/"}"
SQUASH_SIZE_FILE="${SQUASH_PATH%.squashfs}.size"
echo "    Root filesystem: ${SQUASH_REL}"

unsquashfs -d "$WORK/rootfs" "$SQUASH_PATH"
echo "    Unpacked $(du -sh "$WORK/rootfs" | cut -f1) of root filesystem"

# ----------------------------------------------------------------
# 3. chroot + install ZORK packages
# ----------------------------------------------------------------
echo "==> [3/6] chroot and install ZORK packages"

# Bind-mount essential /dev and /proc for apt inside the chroot
for p in dev dev/pts proc sys run; do
  mkdir -p "$WORK/rootfs/$p"
  mount --bind "/$p" "$WORK/rootfs/$p"
done

# Copy ZORK artifacts into the chroot
mkdir -p "$WORK/rootfs/zork/packages"
cp -r "$ROOT/installer" "$WORK/rootfs/zork/installer"
cp -r "$ROOT/logo" "$WORK/rootfs/zork/logo"

# Kernel debs are pre-downloaded (see build-iso.yml / ppa-publish.yml)
if ! compgen -G "$ROOT/build/kernel/*.deb" >/dev/null; then
  echo "ERROR: no kernel .deb in $ROOT/build/kernel — download the Liquorix debs first" >&2
  exit 1
fi
cp "$ROOT/build/kernel"/*.deb "$WORK/rootfs/zork/packages/"

# Build the ZORK metapackage debs
if [ ! -d "$ROOT/build/debs" ] || [ -z "$(ls -A "$ROOT/build/debs"/*.deb 2>/dev/null)" ]; then
  "$ROOT/installer/build-debs.sh" "$ROOT/build/debs"
fi
cp "$ROOT/build/debs"/*.deb "$WORK/rootfs/zork/packages/"

# chroot and run apt
echo "    chroot: apt-get update + install ZORK packages"
chroot "$WORK/rootfs" /bin/bash -c '
  export DEBIAN_FRONTEND=noninteractive
  apt-get update
  cd /zork/packages
  dpkg -i *.deb 2>&1 || true
  apt-get install -y -f 2>&1
  # Apply ZORK branding
  /zork/installer/installer-branding.sh
  # Drop installer caches so the repacked squashfs stays below the
  # 4 GiB ISO9660 single-file limit
  apt-get clean
  rm -rf /var/lib/apt/lists/* /var/cache/apt/archives/* /zork /tmp/*
'
echo "    chroot: done"

# Clean up
for p in run sys proc dev/pts dev; do
  umount "$WORK/rootfs/$p" 2>/dev/null || true
done

# ----------------------------------------------------------------
# 4. Re-pack the squashfs
# ----------------------------------------------------------------
echo "==> [4/6] Repacking the root filesystem"
# ISO9660 limits a single file to 4 GiB; xz + x86 BCJ keeps the squashfs
# below that limit (the Ubuntu 26.10 base uses xz as well).
# -noappend is required: the extracted ISO already contains a squashfs,
# and mksquashfs would otherwise append to it and ignore all options.
rm -f "$WORK/iso/$SQUASH_REL"
mksquashfs "$WORK/rootfs" "$WORK/iso/$SQUASH_REL" \
  -noappend -comp xz -Xbcj x86 -b 1M
SQUASH_BYTES="$(stat -c %s "$WORK/iso/$SQUASH_REL")"
echo "    New squashfs: $(du -h "$WORK/iso/$SQUASH_REL" | cut -f1)"
if [ "$SQUASH_BYTES" -ge 4294967296 ]; then
  echo "ERROR: squashfs exceeds the 4 GiB ISO9660 file limit" >&2
  exit 1
fi
if [ -f "$SQUASH_SIZE_FILE" ]; then
  echo "$SQUASH_BYTES" > "$SQUASH_SIZE_FILE"
fi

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

BOOT_ARGS=()
if [ -f "$WORK/iso/boot/grub/i386-pc/eltorito.img" ]; then
  BOOT_ARGS+=(-b boot/grub/i386-pc/eltorito.img -no-emul-boot -boot-load-size 4 -boot-info-table)
fi
if [ -f "$WORK/iso/EFI/boot/bootx64.efi" ]; then
  if [ "${#BOOT_ARGS[@]}" -eq 0 ]; then
    BOOT_ARGS+=(-b EFI/boot/bootx64.efi -no-emul-boot)
  else
    BOOT_ARGS+=(-eltorito-alt-boot -e EFI/boot/bootx64.efi -no-emul-boot)
  fi
fi

# Hybrid ISO (bootable on BIOS and UEFI)
xorriso -as genisoimage -o "$ISO_OUT" \
  -r -V "ZORK_26_10" \
  -J -joliet-long \
  "${BOOT_ARGS[@]}" \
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
