# Workflows

| Arquivo | Gatilho | O que faz |
|---|---|---|
| `build-iso.yml` | manual / tag `zork-*` | Baixa o Liquorix, compila o sistema com chroot e anexa a ISO com Liquorix instalado como kernel padrão do sistema instalado |
| `publish-iso-gofile.yml` | manual | Baixa um artifact ISO já pronto, sobe para o Gofile e atualiza a release com o link |
| `ppa-publish.yml` | manual / tag `zork-*` | Baixa o kernel Liquorix, compila os metapacotes e publica os `.deb` na Release |
| `auto-release.yml` | tag `zork-*` | Cria a release automaticamente |
| `deploy-website.yml` | push em `main` (mudanças em `website/` ou `logo/`) | Publica o site no GitHub Pages |
| `gpg-sign.yml` | manual | Assina artefatos de release |

## Fluxo de release

```
dev push → main → tag zork-26.10.0
              │
              ├─► auto-release.yml  (cria a release em github.com)
              ├─► build-iso.yml     (build do ISO, anexa assets)
              └─► ppa-publish.yml   (build/publica os .deb, anexa assets)
```

## Variáveis

- `ZORK_VERSION` — versão do ISO (default `26.10.0`)
- `UBUNTU_VERSION` — `26.10` ("Stonking")
- `LIQUORIX_VERSION` — `7.3-17ubuntu1~stonking` (repositório `liquorix.net/ubuntu`); usado tanto no build da ISO quanto na publicação dos `.deb`

A ISO instala o kernel Liquorix no sistema destinado ao disco. O kernel da sessão live continua sendo o Ubuntu generic fornecido pela ISO base.

## Automação de site

O site é gerado a partir do diretório `website/`.
Cada push em `main` que toque em `website/` ou `logo/`
dispara `deploy-website.yml`, que:

1. Gera os PNGs do logo a partir dos SVGs
2. Faz upload do diretório `website/`
3. Publica via GitHub Pages

O CNAME fica em `website/CNAME` — para trocar o domínio,
basta editar esse arquivo e forçar um deploy.

## Espelhamento do ISO (armazenamento externo)

GitHub Releases limita assets a **2 GB**, então o ISO (~6,7 GB) é
publicado em armazenamento externo no job `release` do `build-iso.yml`.
O Release recebe apenas `SHA256SUMS` e o link externo; o site usa
`ISO_PUBLIC_URL` no botão **Download**.

### Opção 1: Gofile (grátis, sem cartão)

Ative com `USE_GOFILE=true` (Variable). O script `scripts/upload-gofile.sh`
envia o ISO para `https://<server>.gofile.io/uploadFile` e publica o link
`https://gofile.io/d/<CODE>` automaticamente no Release e no resumo do job.

| Nome | Tipo | Descrição |
|---|---|---|
| `USE_GOFILE` | Variable | `true` para enviar o ISO ao Gofile (ignora `rclone`) |
| `GOFILE_TOKEN` | Secret | Opcional — API token da sua conta Gofile para vincular os uploads |
| `ISO_PUBLIC_URL` | Variable | URL pública usada pelo site (`deploy-website.yml`) no botão **Download** |

> Uploads anônimos no Gofile são temporários se não tiverem downloads
> frequentes; informe `GOFILE_TOKEN` ou atualize `ISO_PUBLIC_URL` após cada release.

### Opção 2: `rclone` (R2, B2, S3, SFTP/SourceForge, etc.)

Quando `USE_GOFILE` não é `true`:

| Nome | Tipo | Descrição |
|---|---|---|
| `RCLONE_CONFIG` | Secret | Conteúdo do `rclone.conf` em texto puro (INI), sem base64 |
| `RCLONE_REMOTE` | Variable | Nome do remote no `rclone.conf` (ex.: `r2`, `b2`, `sourceforge`) |
| `RCLONE_PATH` | Variable | Caminho no remote (ex.: `zork-mainline/26.10`) |
| `ISO_PUBLIC_URL` | Variable | URL pública do ISO (ex.: `https://downloads.zork-mainline.dev/zork-26.10-desktop-amd64.iso`) |

Sem essas configurações, o workflow avisa e pula o upload externo;
o ISO continua disponível como artifact do job `build` por 30 dias.

## Produção

Para ISOs de produção, considere:

- Rodar `build-iso.yml` num runner self-hosted (2 CPU, 16 GB RAM, 50 GB disco)
- Assinar os `.deb` e o ISO com GPG
- Publicar o site em um domínio próprio (para trocar, edite `website/CNAME`)
