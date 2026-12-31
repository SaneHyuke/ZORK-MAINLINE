#!/usr/bin/env bash
# Apply ZORK appearance to the current Plasma user on request.
set -euo pipefail
[ "$(id -u)" -ne 0 ] || { echo "Execute como usuário da sessão Plasma." >&2; exit 1; }
command -v plasma-apply-lookandfeel >/dev/null || { echo "Plasma não está disponível." >&2; exit 1; }
plasma-apply-lookandfeel -a org.zork.mainline.desktop
if command -v plasma-apply-wallpaperimage >/dev/null; then
    plasma-apply-wallpaperimage /usr/share/wallpapers/ZorkMainline/contents/images/1920x1080.png
fi
