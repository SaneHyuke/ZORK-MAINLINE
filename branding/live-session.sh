#!/usr/bin/env bash
# Start Plasma directly from the live session and expose the installer.
export XDG_SESSION_CLASS=user XDG_SESSION_DESKTOP=KDE DESKTOP_SESSION=plasma
export QT_QPA_PLATFORMTHEME=kde
desktop_dir="$(xdg-user-dir DESKTOP 2>/dev/null || true)"
[ -n "$desktop_dir" ] || desktop_dir="$HOME/Desktop"
mkdir -p "$desktop_dir"
cp /usr/share/applications/zork-installer.desktop "$desktop_dir/ZORK-Installer.desktop"
chmod +x "$desktop_dir/ZORK-Installer.desktop"
exec startplasma-wayland
