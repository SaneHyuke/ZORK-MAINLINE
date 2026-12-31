# Pacotes — ZORK-MAINLINE (GitHub Releases + Liquorix)

Os pacotes `.deb` do ZORK são publicados como **assets de GitHub Release**;
o kernel Liquorix vem do repositório oficial do projeto (Ubuntu 26.10
"stonking").

> **Nota**: Launchpad PPAs não aceitam upload binário de `.deb` — exigem
> um *source package* assinado (`.dsc`/`.changes`) para o Launchpad
> compilar. Como não há credenciais Launchpad nem chave GPG configuradas
> neste repositório, a publicação acontece via GitHub Releases.

## Fluxo de publicação

```
build/debs/*.deb  ─►  ppa/push-release.sh  ─►  GitHub Release (tag zork-*)
build/kernel/*.deb ─────────────────────────────────────────┘
```

## Pacotes publicados

| Pacote | Arq. | Origem |
|---|---|---|
| `linux-image-7.3.11-1-liquorix-amd64` | amd64 | Liquorix (`liquorix.net/ubuntu`, `stonking`) |
| `linux-headers-7.3.11-1-liquorix-amd64` | amd64 | Liquorix (`liquorix.net/ubuntu`, `stonking`) |
| `linux-image-liquorix-amd64` | amd64 | Metapacote Liquorix |
| `linux-headers-liquorix-amd64` | amd64 | Metapacote Liquorix |
| `zork-optimizations` | amd64 | `installer/build-debs.sh` |
| `zork-minimal` | amd64 | `installer/build-debs.sh` |
| `zork-desktop` | all | `installer/build-debs.sh` |
| `zork-meta` | all | `installer/build-debs.sh` |

## Uso — máquina do usuário final

```bash
# 1. Adiciona o repositório do kernel Liquorix
sudo ./ppa/setup-ppa.sh

# 2. Baixa os .deb do último release e instala
sudo apt install ./linux-image-liquorix-amd64_*.deb \
                 ./linux-headers-liquorix-amd64_*.deb \
                 ./zork-optimizations_*.deb \
                 ./zork-minimal_*.deb \
                 ./zork-desktop_*.deb
```

## Uso — publicar um release

```bash
chmod +x ppa/push-release.sh

# 1. Compila os metapacotes
./installer/build-debs.sh build/debs

# 2. Baixa os debs do kernel (ver .github/workflows/ppa-publish.yml)
#    ou aponta para build/kernel/

# 3. Publica todos os .deb na Release da tag mais recente
GH_TOKEN=<token> RELEASE_TAG=zork-26.10.0 ./ppa/push-release.sh build/debs/
```

## CI / GitHub Actions

O workflow `ppa-publish.yml` automatiza o push:

- **Gatilho**: tag `zork-*` **ou** `workflow_dispatch`
- **Steps**:
  1. `checkout` e instalação de `curl`, `ca-certificates`, `dpkg-dev`
  2. Download dos debs binários do Liquorix (`7.3-17ubuntu1~stonking`,
     incluindo `linux-image-7.3.11-1-liquorix-amd64`)
  3. Build dos quatro metapacotes ZORK
  4. Upload dos `.deb` como artifact e como assets da Release (em tags)
- **Permissão**: `contents: write` (built-in `GITHUB_TOKEN`); nenhum secret
  externo é necessário.
