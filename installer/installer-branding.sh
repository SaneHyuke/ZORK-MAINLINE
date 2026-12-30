#!/usr/bin/env bash
# installer/installer-branding.sh
# Run inside a debootstrap/ubuntu chroot AFTER ubuntu-desktop is installed.
# Rebrands subiquity (the Ubuntu 24.04+ installer) with ZORK assets.
set -euo pipefail

LOGO_SRC="${LOGO_SRC:-/zork/logo/logo-installer.svg}"

echo "==> Installing ZORK branding into subiquity"

# 1. Copy the installer logo into the themes used by subiquity
install -d -m 0755 /usr/share/themes/Zork
install -m 0644 "$LOGO_SRC" /usr/share/themes/Zork/logo.svg
# subiquity picks up /usr/share/subiquity/subiquity-ui.png if present
install -d -m 0755 /usr/share/subiquity
if [ -f /usr/share/subiquity/subiquity-ui.png ]; then
  cp -f /usr/share/subiquity/subiquity-ui.png /usr/share/subiquity/subiquity-ui.png.bak
fi

# 2. Grub splash (used by the live-boot / casper path when a custom
#    grub theme is not available)
install -d -m 0755 /usr/share/grub/theme/zork
# grub themes use a .theme file + png assets; here we ship a minimal one
cat > /usr/share/grub/theme/zork/theme <<'EOF'
#title=ZORK-MAINLINE
title_bg="0.png" 0
EOF
cp "$LOGO_SRC" /usr/share/grub/theme/zork/logo.svg 2>/dev/null || true
update-grub 2>/dev/null || true

# 3. Desktop entry for the live session
cat > /usr/share/applications/zork-installer.desktop <<EOF
[Desktop Entry]
Name=ZORK Installer
Comment=Install ZORK-MAINLINE (Ubuntu 26.10 + Liquorix + KDE 6.8)
Exec=subiquity
Type=Application
Categories=System;Utility;
Icon=org.debian.subiquity
EOF

# 4. subiquity config (live session)
mkdir -p /etc/subiquity
cat > /etc/subiquity/zork-installer.cfg <<'EOF'
# ZORK-MAINLINE installer configuration
language: pt_BR
timezone: America/Sao_Paulo
desktop: KDE
EOF

echo "==> ZORK installer branding applied"
