# Changelog — ZORK-MAINLINE

## 26.10.0 (30/12/2026)

### Adicionado
- Base: Ubuntu 26.10 "Questing"
- Kernel: Liquorix 7.3-2 (generic x86_64)
- Desktop: KDE Plasma 6.8 (Wayland-first, com Xorg fallback)
- Otimizações ZORK:
  - Perfis `tuned`: `zork-performance` e `zork-balanced`
  - CPU governor (`performance` via systemd, fallback para `cpupower`)
  - sysctls de rede / I/O (`/etc/sysctl.d/99-zork.conf`)
  - KWin effects (blur, desktop-zoom, present-windows, slide)
  - Paleta Breeze Dark com acento ZORK teal
- Instalador: branding do subiquity com logo ZORK
- Website: publicado via GitHub Pages a partir do repositório
- Workflows GitHub Actions: `build-iso`, `deploy-website`, `auto-release`

### Pacotes
- `linux-image-liquorix` (7.3-2)
- `linux-headers-liquorix` (7.3-2)
- `zork-kernel` (metapacote)
- `zork-optimizations`
- `zork-minimal`
- `zork-desktop`
- `zork-meta`

### Arquivos principais
- `logo/logo.svg` — logo principal
- `logo/logo-installer.svg` — variante quadrada para grub/subiquity
- `installer/installer-branding.sh` — aplica o branding
- `installer/setup-kde68.sh` — instala o stack KDE 6.8
- `installer/build-debs.sh` — empacota os debs ZORK
- `kernel/build-liquorix.sh` — compila o kernel 7.3-2
- `build/zork-builder.sh` — constrói o ISO final
- `website/index.html` — site oficial

### Nota
Esta é a release **inicial** do repositório. O ISO ainda não foi
produzido — os workflows de build estão prontos e serão
executados no primeiro tag `zork-26.10.0`.
