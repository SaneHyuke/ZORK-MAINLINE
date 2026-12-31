#!/usr/bin/env bash
# ppa/setup-ppa.sh
#
# Configures the external Liquorix Ubuntu repository (26.10 "stonking")
# so that the ZORK kernel packages can be installed and updated via apt.
#
# ZORK's own .deb packages are published as GitHub Release assets —
# see ppa/push-release.sh and ppa/README.md.
#
# Usage:
#   sudo ./ppa/setup-ppa.sh
set -euo pipefail

[ "$(id -u)" -eq 0 ] || {
  echo "ERROR: run as root (sudo ./ppa/setup-ppa.sh)" >&2
  exit 1
}

DISTRO_CODENAME="${DISTRO_CODENAME:-stonking}"
KEYRING="/usr/share/keyrings/liquorix-archive-keyring.gpg"
SOURCES="/etc/apt/sources.list.d/liquorix.list"

echo "==> Setting up Liquorix repository for Ubuntu ${DISTRO_CODENAME}"

apt-get update
apt-get install -y --no-install-recommends curl ca-certificates gpg

echo "==> Importing Liquorix GPG key"
curl -fL "https://liquorix.net/liquorix-keyring.gpg" \
  | gpg --dearmor -o "$KEYRING"
chmod 644 "$KEYRING"

echo "==> Adding ${SOURCES}"
cat > "$SOURCES" <<EOF
deb [signed-by=${KEYRING}] https://liquorix.net/ubuntu ${DISTRO_CODENAME} main
EOF

apt-get update
echo "==> Liquorix kernel packages available:"
apt-cache policy linux-image-liquorix-amd64 | head -n 6
echo ""
echo "ZORK packages are distributed via GitHub Releases:"
echo "  https://github.com/SaneHyuke/ZORK-MAINLINE/releases"
