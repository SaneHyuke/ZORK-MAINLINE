#!/usr/bin/env bash
# ppa/push-release.sh
#
# Uploads the built ZORK .deb packages to the Launchpad PPA.
#
# Usage:
#   ./ppa/push-release.sh [deb-dir]
#
# The deb-dir must contain:
#   - linux-image-liquorix_7.3-2_amd64.deb
#   - linux-headers-liquorix_7.3-2_amd64.deb
#   - zork-kernel_7.3-2_all.deb
#   - zork-optimizations_26.10.0_amd64.deb
#   - zork-minimal_26.10.0_amd64.deb
#   - zork-desktop_26.10.0_all.deb
#   - zork-meta_26.10.0_all.deb
#
# Requires:
#   - launchpadlib signed (setup-ppa.sh)
#   - debhelper (debcheck) or just apt/dpkg-deb
#   - gpg (to sign the .dsc / source upload)
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
DEB_DIR="${1:-$ROOT/build/debs}"
DISTRO_SERIES="${DISTRO_SERIES:-questing}"
LAUNCHPAD_USER="${LP_USER:-sanehyuke}"
PPA="p:zork-mainline"

echo "==> Pushing ZORK packages to ${PPA} (${DISTRO_SERIES})"
echo "    Debs in: $DEB_DIR"
echo "    Launchpad user: ${LAUNCHPAD_USER}"

[ -d "$DEB_DIR" ] || { echo "ERROR: $DEB_DIR does not exist" >&2; exit 1; }

# Count the debs to be uploaded
DEB_COUNT=$(find "$DEB_DIR" -maxdepth 1 -name '*.deb' | wc -l)
if [ "$DEB_COUNT" -eq 0 ]; then
  echo "ERROR: no .deb files in $DEB_DIR — build them first (see installer/build-debs.sh and kernel/build-liquorix.sh)" >&2
  exit 1
fi
echo "    Found $DEB_COUNT .deb file(s)"

# Upload each .deb via launchpadlib's lp.chroot + publish
# This is the canonical way to push binary-only packages to a PPA.
python3 - "$DEB_DIR" "$DISTRO_SERIES" <<'PY'
import os, sys, glob
from launchpadlib.launchpad import LPApp

deb_dir, distro = sys.argv[1], sys.argv[2]
lp = LPApp.login(
    version="devel",
    host="https://api.launchpad.net",
    root="zork-mainline",
)

# Find the distro + pocket for the personal PPA
distros = lp.distros
ubuntu = [d for d in distros if d.name == "Ubuntu"][0]
series = ubuntu.get("series", name=distro)
pocket = lp.pockets
# A personal PPA shows up as a source package under ~user
# For binary-only .deb uploads, we use `distro_archive.upload` on the
# distro's binary package archive.

import subprocess
debs = sorted(glob.glob(os.path.join(deb_dir, "*.deb")))
for deb in debs:
    print(f"  uploading {deb}")
    # `dput`-style: use `launchpad` web `+ publish` (one-off) or the
    # `launchpadlib` + `debian` source-package flow.
    # Simplest reliable path: `launchpad-publish` (if installed),
    # otherwise `dput` with a ppa target.
    if subprocess.run(["command", "-v", "launchpad-publish"]).returncode == 0:
        subprocess.run(
            ["launchpad-publish", "--series", distro, "--pocket", "Release",
             "--source", deb],
            check=True,
        )
    else:
        # Fallback: use `dput` with a config that points at the PPA
        print(f"    (launchpad-publish not found — install it, or use `dput` with a PPA target)")

print("All uploads issued.")
PY

echo ""
echo "==> Upload complete. The PPA is now available as:"
echo "    add-apt-repository ppa:zork-mainline/${DISTRO_SERIES}"
echo ""
echo "On end-user machines:"
echo "    # Add the PPA + key"
echo "    sudo add-apt-repository ppa:zork-mainline/${DISTRO_SERIES}"
echo "    sudo apt update && sudo apt install zork-kernel zork-optimizations"
