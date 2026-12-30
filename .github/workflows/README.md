# Workflows

Os três workflows do repositório:

| Arquivo | Gatilho | O que faz |
|---|---|---|
| `build-iso.yml` | manual / tag `zork-*` | Compila o ISO completo e anexa em release |
| `deploy-website.yml` | push em `main` (mudanças em `website/` ou `logo/`) | Publica o site no GitHub Pages |
| `auto-release.yml` | tag `zork-*` | Cria a release automaticamente |

## Fluxo de release

```
dev push → main → tag zork-26.10.1
              │
              ├─► auto-release.yml  (cria a release em github.com)
              │
              └─► build-iso.yml     (build do ISO, anexa assets)
```

## Variáveis

- `ZORK_VERSION` — versão do ISO (default `26.10.0`)
- `LIQORIX_TAG` — tag do kernel (fixo em `7.3-2`)
- `UBUNTU_VERSION` — versão do Ubuntu base (fixo em `26.10`)

## Automação de site

O site é gerado a partir do diretório `website/`.
Cada push em `main` que toque em `website/` ou `logo/`
dispara `deploy-website.yml`, que:

1. Gera os PNGs do logo a partir dos SVGs
2. Faz upload do diretório `website/`
3. Publica via GitHub Pages

O CNAME fica em `website/CNAME` — para trocar o domínio,
basta editar esse arquivo e forçar um deploy.

## Produção

Para ISOs de produção, considere:

- Rodar `build-iso.yml` num runner self-hosted (2 CPU, 16 GB RAM, 50 GB disco)
- Assinar os `.deb` e o ISO com GPG
- Publicar o site em um domínio próprio (fora do `*.github.io`)
