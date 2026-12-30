#!/bin/bash
# zork-kde.sh — apply ZORK KDE Plasma 6.8 defaults
# Runs as the first user (UID 1000) during first login or via postinst.
#
# This script is intentionally idempotent: re-running it does not harm
# a user who has already customized their plasma config.

set -u

HOME_DIR="${HOME:-/home/$(id -un)}"
PLASMA_CFG="$HOME_DIR/.config/plasmarc"
KWIN_CFG="$HOME_DIR/.config/kwinrc"
POWER_CFG="$HOME_DIR/.config/powerdevilrc"
COLORS="$HOME_DIR/.config/kdeglobals"

# --- Plasma general ---
mkdir -p "$(dirname "$PLASMA_CFG")"
cat > "$PLASMA_CFG" <<EOF
[General]
Theme=BreezeDark
ColorScheme=Breeze

[PlasmaView]
SingleTasking=true
EOF

# --- KWin effects (enable blur, shadows, animations) ---
[ -f "$KWIN_CFG" ] || cat > "$KWIN_CFG" <<EOF
[Effect-Blur]
Enabled=true

[Effect-DesktopZoom]
Enabled=true

[Effect-PresentWindows]
Enabled=true

[Effect-Slide]
Enabled=true

[Script]
Enabled=true
EOF

# --- Powerdevil: prefer performance on AC, battery on DC ---
[ -f "$POWER_CFG" ] || cat > "$POWER_CFG" <<EOF
[General]
Active=0

[Profile]
0=AC
1=DC
2=Battery

[Profile.AC]
Name=Zork AC (Performance)
Description=Performance profile on AC
PowerMode=performance

[Profile.DC]
Name=Zork DC (Balanced)
Description=Balanced profile on DC
PowerMode=balanced
EOF

# --- Default color palette ---
[ -f "$COLORS" ] || cat > "$COLORS" <<EOF
[ColorEffects]
Enable=false

[Colors:ContrastAdjustments]
DEFAULT@BLUE=74,144,226
DEFAULT@BACKGROUND=26,38,54
DEFAULT@TEXT=224,229,240

[Icons]
Theme=BreezeDark

[General]
Name=Breeze Dark
Description=Breeze Dark color scheme with ZORK accent
Color=38,51,66
EOF

# --- Desktop background (ZORK wallpaper) ---
if [ -f /usr/share/zork/wallpapers/zork-default.png ]; then
  mkdir -p "$HOME_DIR/.local/share/backgrounds"
  cp /usr/share/zork/wallpapers/zork-default.png \
     "$HOME_DIR/.local/share/backgrounds/"
  cat >> "$PLASMA_CFG" <<EOF

[Wallpapers]
Current=$HOME_DIR/.local/share/backgrounds/zork-default.png
EOF
fi

# --- System settings: ZORK tuned profile ---
if command -v tuned-adm &>/dev/null; then
  tuned-adm profile zork-balanced &>/dev/null || true
fi

# --- CPU governor fallback (tuned not available) ---
if command -v cpupower &>/dev/null; then
  cpupower frequency-set -g performance &>/dev/null || true
fi

echo "ZORK KDE defaults applied to $HOME_DIR"
