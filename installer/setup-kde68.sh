#!/usr/bin/env bash
# Install the KDE desktop available in Ubuntu 26.10.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y kubuntu-desktop sddm calamares calamares-settings-kubuntu
