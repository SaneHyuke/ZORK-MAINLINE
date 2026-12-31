#!/usr/bin/env bash
# Compatibility entry point for the ISO chroot.
set -euo pipefail
[ -x /zork/branding/install.sh ] || { echo "Execute pelo build/zork-builder.sh." >&2; exit 1; }
exec /zork/branding/install.sh
