# Kernel Liquorix 7.3-2

ZORK-MAINLINE ships with the **Liquorix 7.3-2** kernel — a low-latency
kernel fork that is the de-facto standard for gaming and real-time
audio on Linux.

## Upstream source

- Repository: `damentz/liquorix-package` (archived `CaiusML/Linux-liquorix` mirror)
- Tag used: `7.3-2` (commit `9f69647`, released 17/12/2026)
- Build flavour: `generic x86_64`
- Source: https://github.com/damentz/liquorix-package

## What ships

| Package | Contents |
|---|---|
| `linux-image-liquorix-7.3-2` | `/boot/vmlinuz-7.3-2` + `initrd.img` |
| `linux-headers-liquorix-7.3-2` | Header files for DKMS builds |
| `zork-kernel` | metapackage that selects `liquorix` by default |

## Boot menu

When building the ISO, `build/zork-builder.sh` adds a GRUB entry:

```
ZORK Mainline (Liquorix 7.3-2)
ZORK Mainline (Ubuntu generic kernel, fallback)
```

## DKMS

To keep the kernel in sync with the user's hardware after an upgrade:

```bash
sudo apt install dkms
sudo dkms install liquorix/7.3-2
```

## Security note

Liquorix is a performance fork; it receives patches less frequently
than mainline. For a desktop, the risk is acceptable. For
security-sensitive workloads, switch to the Ubuntu generic kernel
(available in the same boot menu).
