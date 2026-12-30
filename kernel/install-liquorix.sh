#!/usr/bin/env bash
# kernel/install-liquorix.sh
# Installs the Liquorix kernel on an already-built ZORK chroot.
# Run from the host, not inside the chroot:
#   ./kernel/install-liquorix.sh /path/to/chroot
#
# Expects the .deb files to be already copied to /zork/packages/
# inside the chroot.
set -euo pipefail

CHROOT="${1:?usage: install-liquorix.sh /path/to/chroot}"

[ -d "$CHROOT" ] || { echo "ERROR: chroot not found: $CHROOT" >&2; exit 1; }

PKGS="$CHROOT/zork/packages"
[ -d "$PKGS" ] || { echo "ERROR: $PKGS does not exist" >&2; exit 1; }

echo "==> Installing Liquorix kernel into $CHROOT"

chroot "$CHROOT" /bin/bash -c '
  set -e
  export DEBIAN_FRONTEND=noninteractive
  apt-get update
  cd /zork/packages
  # Install all debs we shipped; apt will resolve dependencies
  dpkg -i *.deb 2>/dev/null || true
  apt-get install -y -f
  # Default to the Liquorix kernel
  update-grub
  # Mark it as the default
  # /etc/default/grub is already configured by the metapackage
'

echo "==> Liquorix kernel installed."
