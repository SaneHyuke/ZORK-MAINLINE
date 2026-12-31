#!/usr/bin/env bash
# ppa/push-release.sh
#
# Uploads the built ZORK .deb packages to a GitHub Release.
#
# Usage:
#   GH_TOKEN=<token> ./ppa/push-release.sh [deb-dir]
#
# Environment:
#   GH_TOKEN      — GitHub token with `contents: write` (required)
#   RELEASE_TAG   — tag to publish to (default: newest `zork-*` tag)
#
# NOTE: Launchpad PPAs do not accept binary-only .deb uploads; they
# require signed source packages built on Launchpad. This repository
# publishes its binary debs via GitHub Releases instead.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
DEB_DIR="${1:-$ROOT/build/debs}"

echo "==> Publishing ZORK packages to GitHub Releases"
echo "    Debs in: $DEB_DIR"

[ -d "$DEB_DIR" ] || { echo "ERROR: $DEB_DIR does not exist" >&2; exit 1; }
command -v gh >/dev/null || { echo "ERROR: gh CLI is required" >&2; exit 1; }
[ -n "${GH_TOKEN:-${GITHUB_TOKEN:-}}" ] || {
  echo "ERROR: GH_TOKEN (or GITHUB_TOKEN) is required" >&2
  exit 1
}

shopt -s nullglob
DEBS=("$DEB_DIR"/*.deb)
if [ "${#DEBS[@]}" -eq 0 ]; then
  echo "ERROR: no .deb files in $DEB_DIR — build them first" >&2
  exit 1
fi
echo "    Found ${#DEBS[@]} .deb file(s)"

TAG="${RELEASE_TAG:-}"
if [ -z "$TAG" ]; then
  TAG="$(git -C "$ROOT" tag --list 'zork-*' --sort=-creatordate | head -n1)"
fi
if [ -z "$TAG" ]; then
  echo "ERROR: no zork-* tag found; set RELEASE_TAG explicitly" >&2
  exit 1
fi
echo "    Release tag: $TAG"

if ! gh release view "$TAG" --repo SaneHyuke/ZORK-MAINLINE >/dev/null 2>&1; then
  gh release create "$TAG" \
    --repo SaneHyuke/ZORK-MAINLINE \
    --title "ZORK-MAINLINE $TAG" \
    --generate-notes
fi

gh release upload "$TAG" "${DEBS[@]}" \
  --repo SaneHyuke/ZORK-MAINLINE --clobber

echo ""
echo "==> Upload complete. Download the .deb files from:"
echo "    https://github.com/SaneHyuke/ZORK-MAINLINE/releases/tag/${TAG}"
echo ""
echo "On end-user machines:"
echo "    sudo apt install ./zork-optimizations_26.10.0_amd64.deb"
echo "    sudo apt install ./zork-minimal_26.10.0_amd64.deb"
