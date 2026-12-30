# ZORK-MAINLINE

> **Distribuição Linux otimizada para desktop KDE e jogos, baseada em Ubuntu 26.10 "Questing", com kernel Liquorix 7.3-2 e KDE Plasma 6.8.**

ZORK-MAINLINE é uma distribuição *rolling*-flavored (releases pontuais) com foco em:

- 🐧 Base **Ubuntu 26.10 (codinome `questing`)**
- ⚡ Kernel **Liquorix 7.3-2** (latência baixa, foco em jogos/áudio)
- 🎨 Ambiente **KDE Plasma 6.8**
- 🚀 Otimizações de **CPU governor**, **power profile**, **KWin effects** e **I/O scheduler**
- 🔧 Instalador **subiquity** com branding ZORK
- 🌐 Site oficial publicado via GitHub Pages

## Estrutura do repositório

| Caminho | Descrição |
|---|---|
| [`logo/`](./logo/) | Logos (SVG/PNG) + variantes para instalador e website |
| [`installer/`](./installer/) | Scripts de branding do subiquity, tema, metapackages |
| [`kernel/`](./kernel/) | Pacotes `.deb` e `DEBIAN/changelog` do Liquorix 7.3-2 |
| [`zork-optimizations/`](./zork-optimizations/) | Units systemd, tuned profile, KWinrc, power profiles |
| [`website/`](./website/) | Site oficial (GitHub Pages) |
| [`ppa/`](./ppa/) | PPA Launchpad `p:zork-mainline` — publicação e instalação |
| [`build/`](./build/) | `zork-builder.sh` — constrói o ISO via debootstrap+subiquity |
| [`.github/workflows/`](./.github/workflows/) | CI: build ISO, site, release automática, PPA |

## Requisitos para construir o ISO

- Ubuntu 24.04+ como host (ou QEMU/KVM)
- `debootstrap`, `genisoimage`, `dosfstools`, `squashfs-tools`
- ~50 GB de espaço livre
- Conexão de rede para baixar o Ubuntu 26.10 base

## Roadmap (estágio atual)

- [x] Identidade visual + logo
- [x] Pacotes e estrutura do repositório
- [x] PPA `p:zork-mainline/questing`
- [ ] ISO `zork-26.10-desktop-amd64.iso` (em construção via workflows)
- [ ] Imagens live para VMs (QEMU/UTM/VirtualBox)

## Licença

MIT — veja [LICENSE](./LICENSE).

*ZORK-MAINLINE não é afiliada à Canonical ou à KDE e não é endossada por nenhuma delas.*
