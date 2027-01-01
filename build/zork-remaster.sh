#!/usr/bin/env bash
# Rootless ZORK visual remaster of the official Ubuntu 26.10 KDE edition.
# The chroot builder additionally installs ZORK packages and optional Liquorix.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-$ROOT/build/dist}"
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"
for tool in curl sha256sum xorriso unsquashfs mksquashfs python3 rsvg-convert cpio gzip lsinitramfs unmkinitramfs; do
    command -v "$tool" >/dev/null || { echo "Ferramenta ausente: $tool" >&2; exit 1; }
done
python3 -c 'import PIL'
WORK="${ZORK_REMIX_WORK:-$(mktemp -d "${TMPDIR:-/tmp}/zork-remaster-XXXXXX")}"
mkdir -p "$WORK"
WORK="$(cd "$WORK" && pwd)"
echo "Workspace: $WORK"
BASE_NAME=kubuntu-26.10-desktop-amd64.iso
URL=https://cdimage.ubuntu.com/kubuntu/releases/26.10/release
BASE="${BASE_ISO:-$WORK/$BASE_NAME}"
if [ -z "${BASE_ISO:-}" ] && [ ! -f "$BASE" ]; then
    curl -fL --retry 3 -o "$BASE" "$URL/$BASE_NAME"
fi
if [ -n "${BASE_SHA256:-}" ]; then
    expected="$BASE_SHA256"
else
    curl -fsSL --retry 3 "$URL/SHA256SUMS" > "$WORK/base-SHA256SUMS"
    expected="$(awk -v name="$BASE_NAME" '$2 == name || $2 == "*" name {print $1}' "$WORK/base-SHA256SUMS")"
fi
[[ "$expected" =~ ^[a-fA-F0-9]{64}$ ]] || { echo "SHA256 inválido." >&2; exit 1; }
printf '%s  %s\n' "$expected" "$BASE" | sha256sum -c -
mkdir -p "$WORK/overlay/boot/grub/theme/zork" "$WORK/overlay/.disk" "$WORK/overlay/casper" "$WORK/art" "$WORK/root-overlay"
extract() { xorriso -osirrox on -indev "$BASE" -extract "$1" "$2" -end; }
echo "==> Extraindo a base"
[ -f "$WORK/base.squashfs" ] || extract /casper/filesystem.squashfs "$WORK/base.squashfs"
[ -f "$WORK/base-initrd" ] || extract /casper/initrd "$WORK/base-initrd"
extract /md5sum.txt "$WORK/base-md5sum.txt"

echo "==> Preparando os arquivos ZORK"
python3 "$ROOT/branding/render.py" "$WORK/art"
R="$WORK/root-overlay"
mkdir -p "$R/etc/calamares/modules" "$R/usr/share/wayland-sessions"
touch "$R/usr/share/wayland-sessions/kubuntu-live-environment.desktop"
for file in etc/calamares/settings.conf etc/calamares/modules/welcome.conf etc/calamares/modules/partition.conf; do
    unsquashfs -cat "$WORK/base.squashfs" "$file" > "$R/$file"
done
ZORK_ROOT="$R" ZORK_SOURCE="$ROOT/branding" ZORK_ART="$WORK/art" "$ROOT/branding/install.sh"

# Casper mounts squashfs files in lexical order, with the last on top.
# Calamares copies the base first and this overlay second.
cat > "$R/etc/calamares/modules/unpackfs.conf" <<'CONFIG'
---
unpack:
    - source: "/cdrom/casper/filesystem.squashfs"
      sourcefs: "squashfs"
      destination: ""
    - source: "/cdrom/casper/zz-zork.squashfs"
      sourcefs: "squashfs"
      destination: ""
CONFIG
echo "==> Compactando a camada ZORK"
mksquashfs "$R" "$WORK/overlay/casper/zz-zork.squashfs" -noappend -all-root \
    -comp xz -b 1M -processors "${SQUASH_JOBS:-4}" -no-progress

echo "==> Aplicando a tela de inicialização ZORK ao initramfs"
INIT="$WORK/initrd-overlay"
mkdir -p "$INIT/usr/share/plymouth/themes/zork-mainline" "$INIT/usr/lib/x86_64-linux-gnu/plymouth"
cp "$ROOT/branding/plymouth/"* "$WORK/art/logo.png" "$WORK/art/loading-scene.png" \
    "$WORK/art/loading-glint.png" "$WORK/art/prompt-panel.png" "$INIT/usr/share/plymouth/themes/zork-mainline/"
ln -sfn zork-mainline/zork-mainline.plymouth "$INIT/usr/share/plymouth/themes/default.plymouth"
unsquashfs -cat "$WORK/base.squashfs" usr/lib/x86_64-linux-gnu/plymouth/script.so \
    > "$INIT/usr/lib/x86_64-linux-gnu/plymouth/script.so"
# The base image's casper hook may wait on network sources during boot.
# Restrict its cache generation to the CD-ROM source for offline startup.
if [ ! -d "$WORK/initrd-original" ]; then
    unmkinitramfs "$WORK/base-initrd" "$WORK/initrd-original"
fi
hook="$(find "$WORK/initrd-original" -path '*/scripts/casper-bottom/41apt_build_cache_cdrom' -print -quit)"
[ -n "$hook" ] || { echo "Hook casper de cache não encontrado." >&2; exit 1; }
mkdir -p "$INIT/scripts/casper-bottom"
sed 's@chroot /root apt-get update --no-list-cleanup@chroot /root apt-get -o Dir::Etc::sourcelist=/dev/null -o Acquire::Retries=0 -o Acquire::http::Timeout=3 update --no-list-cleanup@' \
    "$hook" > "$INIT/scripts/casper-bottom/41apt_build_cache_cdrom"
chmod 755 "$INIT/scripts/casper-bottom/41apt_build_cache_cdrom"
# Include the hook in the appended archive as well.
lsinitramfs "$WORK/base-initrd" > "$WORK/base-initrd-list"
grep -E '(^|/)plymouthd$' "$WORK/base-initrd-list" >/dev/null || { echo "Initramfs sem Plymouth." >&2; exit 1; }
(cd "$INIT" && find . -print0 | cpio --null -o -H newc --owner=0:0 | gzip -n -1) > "$WORK/initrd-extra.gz"
cp "$WORK/base-initrd" "$WORK/overlay/casper/initrd"
chmod u+w "$WORK/overlay/casper/initrd"
python3 - "$WORK/overlay/casper/initrd" <<'PY'
import os, sys
with open(sys.argv[1], "ab") as f:
    f.write(bytes(-f.tell() % 4))
PY
cat "$WORK/initrd-extra.gz" >> "$WORK/overlay/casper/initrd"

O="$WORK/overlay"
install -m644 "$ROOT/branding/grub/grub.cfg" "$O/boot/grub/grub.cfg"
install -m644 "$ROOT/branding/grub/loopback.cfg" "$O/boot/grub/loopback.cfg"
install -m644 "$ROOT/branding/grub/theme.txt" "$O/boot/grub/theme/zork/theme.txt"
install -m644 "$WORK/art/grub-background.png" "$O/boot/grub/theme/zork/grub-background.png"
printf '%s' 'ZORK-MAINLINE 26.10 - amd64' > "$O/.disk/info"
python3 "$ROOT/scripts/update-iso-checksums.py" "$WORK/base-md5sum.txt" "$O"

ISO="$OUT/zork-26.10-desktop-amd64.iso"
PART="$OUT/.zork-26.10-desktop-amd64.iso.partial"
[ ! -e "$ISO" ] && [ ! -e "$PART" ] || { echo "ISO ou arquivo parcial já existe em $OUT." >&2; exit 1; }
maps=()
while IFS= read -r -d '' file; do maps+=(-map "$file" "/${file#"$O/"}"); done < <(find "$O" -type f -print0)
xorriso -indev "$BASE" -outdev "$PART" -boot_image any replay \
    -compliance iso_9660_level=3 -volid ZORK_26_10 "${maps[@]}" -commit -end
xorriso -indev "$PART" -report_el_torito plain -end
mv "$PART" "$ISO"
(cd "$OUT" && sha256sum "$(basename "$ISO")" > SHA256SUMS)
echo "ISO: $ISO"
echo "Workspace preservado em $WORK"
