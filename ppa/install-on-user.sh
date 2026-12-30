#!/usr/bin/env bash
# ppa/install-on-user.sh
#
# End-user helper: adds the ZORK PPA to a clean Ubuntu 26.10
# (questing) machine and installs the full ZORK stack.
#
# Usage:
#   ./ppa/install-on-user.sh
#
# This script is also bundled inside the ZORK ISO (it is
# copied to /usr/share/zork/ by the installer) so users
# who build from source can run it with a single line.
set -euo pipefail

DISTRO_SERIES="questing"
PPA="zork-mainline"

echo "==> ZORK-MAINLINE user install (PPA: ppa:${PPA}/${DISTRO_SERIES})"

# 1. Sanity: this is a questing (Ubuntu 26.10) box
CURRENT=$(lsb_release -cs 2>/dev/null || echo unknown)
if [ "$CURRENT" != "$DISTRO_SERIES" ] && [ "$CURRENT" != "unknown" ]; then
  echo "WARN: expected $DISTRO_SERIES (Ubuntu 26.10), found $CURRENT"
  read -r -p "Continue anyway? [y/N] " ans
  [ "$ans" = "y" ] || exit 1
fi

# 2. Add the PPA
sudo add-apt-repository -y "ppa:${PPA}/${DISTRO_SERIES}"
sudo apt-get update

# 3. Install the full ZORK stack
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y \
  zork-kernel \
  zork-optimizations \
  zork-desktop

# 4. Pick the Liquorix kernel as default
if [ -d /boot/config-*liquorix* ] || [ -f /boot/vmlinuz-7.3-2 ]; then
  echo "==> Setting Liquorix kernel as default (grub)"
  sudo sed -i 's/^GRUB_DEFAULT=.*/GRUB_DEFAULT="ZORK Mainline (Liquorix)"/' /etc/default/grub
  sudo update-grub
fi

# 5. Enable the tuned profile
sudo tuned-adm profile zork-balanced || true

echo ""
echo "==> ZORK-MAINLINE installed."
echo "    Reboot to start with the Liquorix kernel:"
echo "      sudo reboot"
