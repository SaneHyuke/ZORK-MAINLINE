#!/usr/bin/env bash
# Build a ZORK-MAINLINE live ISO from the Ubuntu 26.10 KDE edition.
set -euo pipefail

[ "$(id -u)" -eq 0 ] || { echo "Execute como root em um host Linux com permissão de mount/chroot." >&2; exit 1; }
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-$ROOT/build/dist}"
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"
for tool in curl sha256sum xorriso unsquashfs mksquashfs mount umount chroot \
            unmkinitramfs lsinitramfs python3 rsvg-convert dpkg-deb; do
    command -v "$tool" >/dev/null || { echo "Ferramenta ausente: $tool" >&2; exit 1; }
done
python3 -c 'import PIL' || { echo "Instale python3-pil." >&2; exit 1; }

WORK="$(mktemp -d "${ZORK_WORKDIR:-/tmp}/zork-build-XXXXXX")"
FS="$WORK/rootfs"
OVERLAY="$WORK/overlay"
cleanup() {
    local status=$?
    trap - EXIT
    for p in run sys proc dev; do
        if mountpoint -q "$FS/$p"; then
            umount -R "$FS/$p" || true
        fi
    done
    for p in run sys proc dev; do
        if mountpoint -q "$FS/$p"; then
            echo "Mount ainda ativo. Diretório preservado em $WORK" >&2
            exit 1
        fi
    done
    if [ "${ZORK_KEEP_WORK:-0}" = 1 ]; then
        echo "Workspace preservado: $WORK"
    else
        rm -rf -- "$WORK"
    fi
    exit "$status"
}
trap cleanup EXIT
mkdir -p "$FS" "$OVERLAY/boot/grub/theme/zork" "$OVERLAY/.disk" "$WORK/art"

BASE_NAME=kubuntu-26.10-desktop-amd64.iso
BASE_URL=https://cdimage.ubuntu.com/kubuntu/releases/26.10/release
BASE="${BASE_ISO:-$WORK/$BASE_NAME}"
echo "==> Verificando a base Ubuntu 26.10 KDE"
if [ -z "${BASE_ISO:-}" ]; then
    curl -fL --retry 3 -o "$BASE" "$BASE_URL/$BASE_NAME"
fi
if [ -n "${BASE_SHA256:-}" ]; then
    expected="$BASE_SHA256"
else
    curl -fsSL --retry 3 "$BASE_URL/SHA256SUMS" > "$WORK/base-SHA256SUMS"
    expected="$(awk -v name="$BASE_NAME" '$2 == name || $2 == "*" name {print $1}' "$WORK/base-SHA256SUMS")"
fi
[[ "$expected" =~ ^[a-fA-F0-9]{64}$ ]] || { echo "SHA256 da base ausente ou inválido." >&2; exit 1; }
printf '%s  %s\n' "$expected" "$BASE" | sha256sum -c -

extract_iso() {
    xorriso -osirrox on -indev "$BASE" -extract "$1" "$2" -end
}
echo "==> Extraindo o sistema live e os dados de boot"
extract_iso /casper/filesystem.squashfs "$WORK/base.squashfs"
extract_iso /casper/vmlinuz "$WORK/vmlinuz"
extract_iso /.disk/casper-uuid-generic "$WORK/base-uuid"
extract_iso /md5sum.txt "$WORK/base-md5sum.txt"
unsquashfs -no-progress -processors "${SQUASH_JOBS:-1}" -d "$FS" "$WORK/base.squashfs"
rm -f "$WORK/base.squashfs"

echo "==> Gerando arte e pacotes ZORK"
python3 "$ROOT/branding/render.py" "$WORK/art"
"$ROOT/installer/build-debs.sh" "$WORK/debs"
mkdir -p "$FS/zork/packages" "$FS/zork/art"
cp -a "$ROOT/branding" "$FS/zork/branding"
cp -a "$WORK/art/." "$FS/zork/art/"
cp "$WORK/vmlinuz" "$FS/zork/vmlinuz"
cp "$WORK/debs/"*.deb "$FS/zork/packages/"
if [ "${INSTALL_LIQUORIX:-auto}" = 1 ] || { [ "${INSTALL_LIQUORIX:-auto}" = auto ] && compgen -G "$ROOT/build/kernel/*.deb" >/dev/null; }; then
    compgen -G "$ROOT/build/kernel/*.deb" >/dev/null || { echo "Liquorix solicitado sem .deb em build/kernel." >&2; exit 1; }
    mkdir -p "$FS/zork/kernel"
    cp "$ROOT/build/kernel/"*.deb "$FS/zork/kernel/"
fi

echo "==> Preparando chroot"
for p in dev proc sys run; do mkdir -p "$FS/$p"; done
mount --rbind /dev "$FS/dev"
mount --make-rslave "$FS/dev"
mount -t proc proc "$FS/proc"
mount --rbind /sys "$FS/sys"
mount --make-rslave "$FS/sys"
mount -t tmpfs tmpfs "$FS/run"
# Preserve the base resolver (often a symlink to /run).
if [ -e "$FS/etc/resolv.conf" ] || [ -L "$FS/etc/resolv.conf" ]; then
    cp -a --no-dereference "$FS/etc/resolv.conf" "$FS/zork/resolv.conf.saved"
fi
rm -f "$FS/etc/resolv.conf"
cp -L /etc/resolv.conf "$FS/etc/resolv.conf"
if [ -e "$FS/usr/sbin/policy-rc.d" ]; then
    cp -a "$FS/usr/sbin/policy-rc.d" "$FS/zork/policy-rc.d.saved"
fi
printf '#!/bin/sh\nexit 101\n' > "$FS/usr/sbin/policy-rc.d"
chmod +x "$FS/usr/sbin/policy-rc.d"

echo "==> Instalando Plasma completo, Calamares e identidade ZORK"
chroot "$FS" /bin/bash -euo pipefail <<'CHROOT'
export DEBIAN_FRONTEND=noninteractive
# Replace the live image's apt sources: it may retain a CD-ROM entry that
# points to /cdrom, which is not mounted inside this chroot. Keep standard
# Ubuntu 26.10 mirrors for package installation and for the installed system.
rm -f /etc/apt/sources.list
mkdir -p /etc/apt/sources.list.d
find /etc/apt/sources.list.d -maxdepth 1 \( -type f -o -type l \) \
    \( -name '*.list' -o -name '*.sources' \) -delete
cat > /etc/apt/sources.list <<'SOURCES'
deb http://archive.ubuntu.com/ubuntu stonking main restricted universe multiverse
deb http://archive.ubuntu.com/ubuntu stonking-updates main restricted universe multiverse
deb http://archive.ubuntu.com/ubuntu stonking-backports main restricted universe multiverse
deb http://security.ubuntu.com/ubuntu stonking-security main restricted universe multiverse
SOURCES
apt-get update
apt-get install -y kubuntu-desktop calamares calamares-settings-kubuntu sddm
apt-get install -y /zork/packages/zork-*.deb
if [ -d /zork/kernel ]; then
    apt-get install -y /zork/kernel/*.deb
fi
/zork/branding/install.sh
# Use the kernel shipped in the ISO for the live initramfs, even if an
# additional kernel was installed for the target system.
kver=""
for image in /boot/vmlinuz-*; do
    if [ -f "$image" ] && cmp -s "$image" /zork/vmlinuz; then
        kver="${image#/boot/vmlinuz-}"
        break
    fi
done
[ -n "$kver" ] || { echo "Kernel live não encontrado em /boot." >&2; exit 1; }
update-initramfs -u -k all
CASPER_GENERATE_UUID=1 mkinitramfs -o /boot/zork-live-initrd "$kver"
# Also build a live initrd for the Liquorix kernel, when it was installed,
# so the pendrive GRUB menu can boot it directly from /casper.
if [ -d /zork/kernel ]; then
    liqkver=""
    for image in /boot/vmlinuz-*-liquorix-*; do
        if [ -f "$image" ]; then
            liqkver="${image#/boot/vmlinuz-}"
        fi
    done
    [ -n "$liqkver" ] || { echo "Kernel Liquorix não encontrado em /boot." >&2; exit 1; }
    CASPER_GENERATE_UUID=1 mkinitramfs -o /boot/zork-live-initrd-liquorix "$liqkver"
fi
apt-get clean
CHROOT

cp "$FS/boot/zork-live-initrd" "$OVERLAY/casper-initrd.tmp"
mkdir -p "$OVERLAY/casper"
mv "$OVERLAY/casper-initrd.tmp" "$OVERLAY/casper/initrd"
# Expose the Liquorix kernel on /casper so the pendrive GRUB menu shows it.
liqkver=""
for image in "$FS"/boot/vmlinuz-*-liquorix-*; do
    if [ -f "$image" ]; then
        liqkver="$(basename "$image")"
        liqkver="${liqkver#vmlinuz-}"
    fi
done
if [ -n "$liqkver" ]; then
    [ -d "$FS/lib/modules/$liqkver" ] || { echo "Módulos do Liquorix ausentes em lib/modules/$liqkver." >&2; exit 1; }
    [ -f "$FS/boot/zork-live-initrd-liquorix" ] || { echo "Initrd live do Liquorix não foi gerado." >&2; exit 1; }
    cp "$FS/boot/vmlinuz-$liqkver" "$OVERLAY/casper/vmlinuz-liquorix"
    cp "$FS/boot/zork-live-initrd-liquorix" "$OVERLAY/casper/initrd-liquorix"
    lsinitramfs "$OVERLAY/casper/initrd-liquorix" > "$WORK/initrd-liquorix-list"
    grep -x 'scripts/casper' "$WORK/initrd-liquorix-list" >/dev/null || { echo "Initrd do Liquorix sem casper." >&2; exit 1; }
    rm "$FS/boot/zork-live-initrd-liquorix"
elif [ "${INSTALL_LIQUORIX:-auto}" = 1 ]; then
    echo "Liquorix solicitado, mas o kernel não está no sistema construído." >&2
    exit 1
fi
lsinitramfs "$OVERLAY/casper/initrd" > "$WORK/initrd-list"
grep -x 'scripts/casper' "$WORK/initrd-list" >/dev/null || { echo "Initramfs sem casper." >&2; exit 1; }
unmkinitramfs "$OVERLAY/casper/initrd" "$WORK/initrd-inspect"
uuid_file="$(find "$WORK/initrd-inspect" -path '*/conf/uuid.conf' -print -quit)"
[ -n "$uuid_file" ] || { echo "Initramfs sem UUID casper." >&2; exit 1; }
cp "$uuid_file" "$OVERLAY/.disk/casper-uuid-generic"
rm "$FS/boot/zork-live-initrd"
rm "$FS/etc/resolv.conf"
if [ -e "$FS/zork/resolv.conf.saved" ] || [ -L "$FS/zork/resolv.conf.saved" ]; then
    mv "$FS/zork/resolv.conf.saved" "$FS/etc/resolv.conf"
fi
rm "$FS/usr/sbin/policy-rc.d"
if [ -e "$FS/zork/policy-rc.d.saved" ]; then
    mv "$FS/zork/policy-rc.d.saved" "$FS/usr/sbin/policy-rc.d"
fi
rm -rf "$FS/var/lib/apt/lists/"* "$FS/zork"
for p in run sys proc dev; do umount -R "$FS/$p"; done

echo "==> Compactando o sistema ZORK"
mksquashfs "$FS" "$OVERLAY/casper/filesystem.squashfs" -noappend -comp xz -Xbcj x86 -b 1M -processors "${SQUASH_JOBS:-1}"
install -m644 "$ROOT/branding/grub/grub.cfg" "$OVERLAY/boot/grub/grub.cfg"
install -m644 "$ROOT/branding/grub/loopback.cfg" "$OVERLAY/boot/grub/loopback.cfg"
install -m644 "$ROOT/branding/grub/theme.txt" "$OVERLAY/boot/grub/theme/zork/theme.txt"
install -m644 "$WORK/art/grub-background.png" "$OVERLAY/boot/grub/theme/zork/grub-background.png"
printf '%s' 'ZORK-MAINLINE 26.10 - amd64' > "$OVERLAY/.disk/info"
python3 "$ROOT/scripts/update-iso-checksums.py" "$WORK/base-md5sum.txt" "$OVERLAY"

echo "==> Recriando ISO híbrida com os dados de boot originais"
maps=()
while IFS= read -r -d '' file; do
    maps+=(-map "$file" "/${file#"$OVERLAY/"}")
done < <(find "$OVERLAY" -type f -print0)
ISO="$OUT/zork-26.10-desktop-amd64.iso"
TMP_ISO="$OUT/.zork-26.10-desktop-amd64.iso.partial"
[ ! -e "$ISO" ] || { echo "O arquivo $ISO já existe. Mova-o antes de gerar outro." >&2; exit 1; }
[ ! -e "$TMP_ISO" ] || { echo "Arquivo parcial existente: $TMP_ISO" >&2; exit 1; }
xorriso -indev "$BASE" -outdev "$TMP_ISO" -boot_image any replay \
    -compliance iso_9660_level=3 -volid ZORK_26_10 "${maps[@]}" -commit -end
xorriso -indev "$TMP_ISO" -report_el_torito plain -end
mv "$TMP_ISO" "$ISO"
(cd "$OUT" && sha256sum "$(basename "$ISO")" > SHA256SUMS)
echo "==> ISO: $ISO"
