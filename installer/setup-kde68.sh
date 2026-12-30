#!/usr/bin/env bash
# installer/setup-kde68.sh
# Installs the KDE Plasma 6.8 stack on Ubuntu 26.10 (questing).
# Intended to run inside a chroot after base + KDE packages are installed.
set -euo pipefail

echo "==> Installing KDE Plasma 6.8 stack (Ubuntu 26.10 / questing)"
DEBIAN_FRONTEND=noninteractive apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  plasma-desktop \
  plasma-workspace \
  plasma-pa \
  plasma-integration \
  plasma-workspace-widgets \
  kwin \
  kwin-wayland \
  konsole \
  dolphin \
  kate \
  systemsettings \
  plasma-discover \
  kscreen \
  powerdevil \
  khelpcenter \
  kinfocenter \
  spectacle \
  kmix \
  okular \
  ark \
  kcalc \
  kwrite \
  kdeconnect

# GPU drivers (common)
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  mesa-va-drivers \
  mesa-vdpau-drivers \
  mesa-vulkan-drivers \
  libgl1-mesa-dri \
  libglx-mesa0 \
  libegl-mesa0

# Wayland / DRM helpers
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  libdrm-amdgpu1 \
  libdrm-intel1 \
  libdrm2 \
  libgbm1 \
  libxrandr2

# Xorg fallback session
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  xserver-xorg \
  xserver-xorg-core

echo "==> Installing ZORK desktop defaults"
if [ -f /usr/share/zork/zork-kde.sh ]; then
  /usr/share/zork/zork-kde.sh || true
fi

echo "==> KDE 6.8 setup complete. Choose 'KDE Plasma (Wayland)' at login."
