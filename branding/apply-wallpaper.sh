#!/usr/bin/env bash
# Apply the wallpaper once per Plasma user, after the shell has started.
set -u
[ "${XDG_CURRENT_DESKTOP:-}" = KDE ] || exit 0
state="${XDG_STATE_HOME:-$HOME/.local/state}/zork-mainline"
[ ! -e "$state/wallpaper-applied" ] || exit 0
command -v plasma-apply-wallpaperimage >/dev/null || exit 0
for attempt in $(seq 1 30); do
    if plasma-apply-wallpaperimage /usr/share/wallpapers/ZorkMainline/contents/images/1920x1080.png >/dev/null 2>&1; then
        mkdir -p "$state"
        touch "$state/wallpaper-applied"
        exit 0
    fi
    sleep 2
done
