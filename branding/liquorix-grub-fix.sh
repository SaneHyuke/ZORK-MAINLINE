#!/bin/sh
# Run by Calamares (shellprocess, inside the installed target) after the
# bootloader step. Makes the Liquorix kernel the GRUB default entry when it
# is present in /boot; does nothing otherwise.
set -eu

ls /boot/vmlinuz-*-liquorix-* >/dev/null 2>&1 || exit 0
command -v update-grub >/dev/null 2>&1 || exit 0

update-grub >/dev/null

# Find the title of the first menu entry whose kernel is a Liquorix kernel.
title=$(awk '
  /^[[:space:]]*menuentry[[:space:]]+/ {
    rest = $0
    sub(/^[[:space:]]*menuentry[[:space:]]+/, "", rest)
    q = substr(rest, 1, 1)
    rest = substr(rest, 2)
    split(rest, parts, q)
    title = parts[1]
  }
  /^[[:space:]]*linux[[:space:]]/ && index($0, "liquorix") {
    print title
    exit
  }
' /boot/grub/grub.cfg || true)

if [ -n "$title" ] && command -v grub-set-default >/dev/null 2>&1; then
    grub-set-default "$title" >/dev/null
    update-grub >/dev/null
fi
