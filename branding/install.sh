#!/usr/bin/env bash
# Install the ZORK appearance in a chroot or a prepared overlay directory.
set -euo pipefail
src="${ZORK_SOURCE:-/zork/branding}"
art="${ZORK_ART:-/zork/art}"
R="${ZORK_ROOT:-}"
test -f "$R/etc/calamares/settings.conf"
test -f "$R/usr/share/wayland-sessions/kubuntu-live-environment.desktop"

install -d "$R/usr/share/zork/branding" "$R/usr/share/wallpapers/ZorkMainline/contents/images"
install -m644 "$art/logo.png" "$R/usr/share/zork/branding/logo.png"
install -m644 "$art/zork-wallpaper.png" "$R/usr/share/wallpapers/ZorkMainline/contents/images/1920x1080.png"
install -Dm644 "$src/plasma/ZorkMainline.colors" "$R/usr/share/color-schemes/ZorkMainline.colors"
lf="$R/usr/share/plasma/look-and-feel/org.zork.mainline.desktop"
install -Dm644 "$src/plasma/metadata.json" "$lf/metadata.json"
install -Dm644 "$src/plasma/defaults" "$lf/contents/defaults"
install -Dm644 "$src/plasma/desktop-layout.js" "$lf/contents/layouts/org.kde.plasma.desktop-layout.js"
install -Dm644 "$art/welcome.png" "$lf/contents/previews/preview.png"
install -Dm644 "$src/plasma/Splash.qml" "$lf/contents/splash/Splash.qml"

install -d "$R/etc/xdg/autostart" "$R/etc/skel/.config"
for dir in "$R/etc/xdg" "$R/etc/skel/.config"; do
    cp "$src/plasma/ZorkMainline.colors" "$dir/kdeglobals"
    cat > "$dir/plasmarc" <<'CONFIG'
[Theme]
name=breeze-dark
CONFIG
    cat > "$dir/ksplashrc" <<'CONFIG'
[KSplash]
Theme=org.zork.mainline.desktop
Engine=KSplashQML
CONFIG
    cat >> "$dir/kdeglobals" <<'CONFIG'

[KDE]
LookAndFeelPackage=org.zork.mainline.desktop
AutomaticLookAndFeel=false
DefaultLightLookAndFeel=org.zork.mainline.desktop
DefaultDarkLookAndFeel=org.zork.mainline.desktop
widgetStyle=Breeze
CONFIG
done
install -Dm755 "$src/apply-wallpaper.sh" "$R/usr/lib/zork/apply-wallpaper"
install -Dm755 "$src/liquorix-grub-fix.sh" "$R/usr/lib/zork/liquorix-grub-fix.sh"
cat > "$R/etc/xdg/autostart/zork-wallpaper.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=ZORK-MAINLINE wallpaper
Exec=/usr/lib/zork/apply-wallpaper
OnlyShowIn=KDE;
X-KDE-autostart-phase=2
NoDisplay=true
DESKTOP

# Preserve the Kubuntu Calamares installation sequence.
install -d "$R/etc/calamares/branding/zork-mainline"
install -m644 "$src/calamares/"* "$art/logo.png" "$art/icon.png" "$art/welcome.png" "$art/slide.png" "$R/etc/calamares/branding/zork-mainline/"
sed -i 's/^branding: .*/branding: zork-mainline/' "$R/etc/calamares/settings.conf"
test "$(grep -c '^branding: zork-mainline$' "$R/etc/calamares/settings.conf")" -eq 1
sed -i 's/showSupportUrl:.*true/showSupportUrl: false/; s/showKnownIssuesUrl:.*true/showKnownIssuesUrl: false/; s/showReleaseNotesUrl:.*true/showReleaseNotesUrl: false/; /showDonateUrl:/d' "$R/etc/calamares/modules/welcome.conf"
sed -i 's/kubuntu_boot/zork_boot/g; s/kubuntu_2610/zork_2610/g' "$R/etc/calamares/modules/partition.conf"
# After Calamares installs the bootloader, make the Liquorix kernel (when
# present in the target /boot) the GRUB default of the installed system.
install -d "$R/etc/calamares/modules"
cat > "$R/etc/calamares/modules/shellprocess_zork_liquorix_grub.conf" <<'CONFIG'
---
dontChroot: false
timeout: 300
script:
    - "/usr/lib/zork/liquorix-grub-fix.sh"
CONFIG
python3 - "$R/etc/calamares/settings.conf" <<'PY'
import re
import sys
from pathlib import Path

path = Path(sys.argv[1])
lines = path.read_text().splitlines(keepends=True)

bootloader = [
    i for i, line in enumerate(lines)
    if re.match(r"^\s*-\s*bootloader\s*$", line.rstrip("\n"))
]
if not bootloader:
    sys.exit(0)

text = "".join(lines)
instance = [
    "- id: zork_liquorix_grub\n",
    "  module: shellprocess\n",
    "  config: shellprocess_zork_liquorix_grub.conf\n",
]
if "zork_liquorix_grub" not in text:
    index = next(
        (i for i, line in enumerate(lines) if re.match(r"^instances:\s*$", line.rstrip("\n"))),
        None,
    )
    if index is None:
        index = next(
            i for i, line in enumerate(lines) if re.match(r"^sequence:\s*$", line.rstrip("\n"))
        )
        lines[index:index] = ["instances:\n", *instance, "\n"]
    else:
        lines[index + 1:index + 1] = instance

if "shellprocess@zork_liquorix_grub" not in "".join(lines):
    updated = []
    for line in lines:
        updated.append(line)
        match = re.match(r"^(\s*)-\s*bootloader\s*$", line.rstrip("\n"))
        if match:
            updated.append(f"{match.group(1)}- shellprocess@zork_liquorix_grub\n")
    lines = updated

path.write_text("".join(lines))
PY
install -Dm644 "$src/zork-installer.desktop" "$R/usr/share/applications/zork-installer.desktop"
install -Dm644 "$src/zork-installer.desktop" "$R/usr/share/applications/kubuntu-calamares.desktop"
install -Dm644 "$art/icon.png" "$R/usr/share/icons/hicolor/128x128/apps/zork-mainline.png"
install -Dm755 "$src/live-session.sh" "$R/usr/libexec/zork-live-session"
cat > "$R/usr/share/wayland-sessions/kubuntu-live-environment.desktop" <<'DESKTOP'
[Desktop Entry]
Exec=/usr/libexec/zork-live-session
Name=ZORK-MAINLINE Live
Comment=ZORK-MAINLINE live desktop
Type=Application
DESKTOP

install -d "$R/usr/share/sddm/themes/zork-mainline" "$R/etc/sddm.conf.d"
install -m644 "$src/sddm/"* "$art/zork-wallpaper.png" "$R/usr/share/sddm/themes/zork-mainline/"
cat > "$R/etc/sddm.conf.d/99-zork-theme.conf" <<'CONFIG'
[Theme]
Current=zork-mainline
CONFIG

rm -f "$R/etc/os-release"
cat > "$R/etc/os-release" <<'RELEASE'
NAME="ZORK-MAINLINE"
PRETTY_NAME="ZORK-MAINLINE 26.10"
ID=zork-mainline
ID_LIKE="ubuntu debian"
VERSION="26.10"
VERSION_ID="26.10"
VERSION_CODENAME=stonking
UBUNTU_CODENAME=stonking
LOGO=zork-mainline
RELEASE
cat > "$R/etc/lsb-release" <<'RELEASE'
DISTRIB_ID=ZORK-MAINLINE
DISTRIB_RELEASE=26.10
DISTRIB_CODENAME=stonking
DISTRIB_DESCRIPTION="ZORK-MAINLINE 26.10"
RELEASE
cat > "$R/etc/xdg/kcm-about-distrorc" <<'CONFIG'
[General]
LogoPath=/usr/share/zork/branding/logo.png
Name=ZORK-MAINLINE
UseOSReleaseVersion=true
Version=26.10
CONFIG

install -d "$R/usr/share/plymouth/themes/zork-mainline" "$R/etc/default/grub.d" "$R/usr/share/grub/themes/zork"
install -m644 "$src/plymouth/"* "$art/logo.png" "$R/usr/share/plymouth/themes/zork-mainline/"
install -m644 "$art/loading-scene.png" "$art/loading-glint.png" "$art/prompt-panel.png" "$R/usr/share/plymouth/themes/zork-mainline/"
install -Dm644 "$src/ldconfig-live.conf" "$R/etc/systemd/system/ldconfig.service.d/10-zork-live.conf"
if [ -z "$R" ]; then
    update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth /usr/share/plymouth/themes/zork-mainline/zork-mainline.plymouth 200
    update-alternatives --set default.plymouth /usr/share/plymouth/themes/zork-mainline/zork-mainline.plymouth
else
    install -d "$R/etc/alternatives"
    ln -sfn /usr/share/plymouth/themes/zork-mainline/zork-mainline.plymouth "$R/etc/alternatives/default.plymouth"
fi
install -m644 "$src/grub/theme.txt" "$art/grub-background.png" "$R/usr/share/grub/themes/zork/"
cat > "$R/etc/default/grub.d/99-zork-mainline.cfg" <<'CONFIG'
GRUB_DISTRIBUTOR="ZORK-MAINLINE"
GRUB_THEME="/usr/share/grub/themes/zork/theme.txt"
GRUB_GFXMODE=auto
CONFIG
