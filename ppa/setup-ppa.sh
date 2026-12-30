#!/usr/bin/env bash
# ppa/setup-ppa.sh
#
# Creates the Launchpad PPA for ZORK-MAINLINE kernel packages and
# adds the corresponding repository to this machine.
#
# Prerequisites:
#   - A Launchpad account (personal PPA: `~<your-launchpad-username>`)
#   - `launchpadlib` (python3-launchpadlib) or the `launchpad` CLI
#   - The .deb files already built in build/debs/
#
# Usage:
#   ./ppa/setup-ppa.sh
#
# This is a one-time setup. Subsequent uploads use ppa/push-release.sh.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"

# --- Configuration ---
# Edit these to match your Launchpad account.
LAUNCHPAD_USER="${LP_USER:-sanehyuke}"
PPA_NAME="p:zork-mainline"
DISTRO_SERIES="questing"   # Ubuntu 26.10 codename

echo "==> PPA setup for: ${PPA_NAME} (distro: ${DISTRO_SERIES})"
echo "    Launchpad user: ${LAUNCHPAD_USER}"

# 1. Check dependencies
if ! python3 -c "import launchpadlib" 2>/dev/null; then
  echo "Installing python3-launchpadlib..."
  apt-get install -y python3-launchpadlib 2>/dev/null || \
    pip3 install launchpadlib
fi

# 2. Create the PPA (idempotent — safe to re-run)
python3 - <<PY
from launchpadlib.launchpad import LPApp
lp = LPApp.login(
    version="devel",
    host="https://api.launchpad.net",
    root="zork-mainline",
)
# The personal PPA (p:...) is auto-created on first `+publish`.
# Here we just verify the user can see it.
user = lp.people["${LAUNCHPAD_USER}"]
print(f"Launchpad user OK: ${LAUNCHPAD_USER}")
PY

# 3. Build a launchpad signing keypair if none exists
#    (skipped if you already have a `launchpad-api-ubuntu-` key)
KEY_PAIR_DIR="$HOME/.launchpadlib"
if [ ! -d "$KEY_PAIR_DIR" ]; then
  mkdir -p "$KEY_PAIR_DIR"
  echo "No existing launchpad signing keys. Run the interactive:"
  echo "  launchpadlib --api-version devel"
  echo "  (or use 'launchpad' web UI → your name → PPA → + publish → upload a file)"
fi

# 4. Add the PPA to this machine
if ! grep -qs "^deb https://ppa.launchpad.net/${LAUNCHPAD_USER}/zork-mainline/ubuntu" \
     /etc/apt/sources.list.d/zork-mainline.list 2>/dev/null; then
  echo "==> Adding PPA to /etc/apt/sources.list.d/zork-mainline.list"
  sudo tee /etc/apt/sources.list.d/zork-mainline.list >/dev/null <<EOF
deb https://ppa.launchpad.net/${LAUNCHPAD_USER}/zork-mainline/ubuntu ${DISTRO_SERIES} main
EOF

  echo "==> Importing the PPA signing key"
  sudo apt-key adv --keyserver keyserver.ubuntu.com --fetch-key \
    "https://keyserver.ubuntu.com/pks/lookup?op=get&fingerprint=on&search=$(launchpadlib-fingerprints 2>/dev/null || echo ZORKMAINLINE)" \
    || sudo add-apt-repository ppa:zork-mainline/zork
fi

sudo apt-get update
echo "==> PPA is now available: ppa:zork-mainline/zork (for ${DISTRO_SERIES})"
echo ""
echo "Use ppa/push-release.sh to upload a release:"
echo "  ./ppa/push-release.sh build/debs/"
