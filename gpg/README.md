# GPG — ZORK-MAINLINE (assinatura dos .deb e do ISO)

O repositório mantém um keyring próprio `zork.gpg` para
assinar os pacotes e o ISO, **além** do keyring do PPA
Launchpad. Assim, quem consome o repositório direto
(GitHub Releases) consegue validar a autenticidade dos
arquivos.

## Keyring atual

| Campo | Valor |
|---|---|
| Arquivo | `gpg/zork-release.gpg` |
| Nome do usuário | `ZORK-MAINLINE Release <team@zork-mainline.dev>` |
| Tipo | RSA 4096, sig + cert |
| Validade | 10 anos (longo prazo, típico de release key) |
| Fingerprint | ver em `gpg/zork-release.fpr` |

> O keyring de release é **segredo** — o arquivo
> `zork-release-secret.gpg` **não está versionado**
> (está no `.gitignore`). Só o keyring público
> `zork-release.gpg` e o fingerprint ficam no repositório.

## Fluxo de assinatura

```
build/*.deb, build/dist/*.iso
        │
        ▼
gpg/sign.sh  ──►  .asc  +  SHA256SUMS.gpg
        │
        ▼
GitHub Releases (assets assinados)
```

O script `gpg/sign.sh` assina:

- cada `.deb` (detached signature `*.deb.asc`)
- o ISO (detached signature `*.iso.asc`)
- o `SHA256SUMS` (`SHA256SUMS.asc`)
- o `Packages` index (se o repositório `zork-repo/` existir)

## Uso no CI

O workflow `gpg-sign.yml` (ou o job `release` do `build-iso.yml`)
usa os segredos:

- `ZORK_GPG_SECRET` — keyring secreto em formato binário
  (base64 ou arquivo raw, conforme como você salvar)
- `ZORK_GPG_PASSPHRASE` — passphrase da key

O job restaura a key, importa para `gpg-agent` e roda
`gpg/sign.sh`. Sem `ZORK_GPG_SECRET`, o workflow emite um aviso
e pula a assinatura (sem falhar por falta de keyring público).

Para assinar os artefatos de um run anterior, dispare
`gpg-sign` informando `source_run_id` — o job baixa os artifacts
desse run, assina e verifica cada `.asc` (recursivamente).

## Verificação pelo usuário final

```bash
# baixar os assets da release + zork-release.gpg (chaves públicas)
gpg --keyserver keys.openpgp.net --recv-keys $(cat gpg/zork-release.fpr)

# ou importar direto do repositório:
gpg --import zork-release.gpg

# verificar um .deb
gpg --verify zork-kernel_7.3-2_all.deb.asc zork-kernel_7.3-2_all.deb

# verificar o ISO
gpg --verify zork-26.10-desktop-amd64.iso.asc zork-26.10-desktop-amd64.iso
```

## Rotativa da chave

Se a chave de release for comprometida:

1. Gere uma nova chave (`gpg/sign-generate.sh` no `gpg/`)
2. Publique a nova `zork-release.gpg` + `zork-release.fpr`
3. Reassine todos os assets da release
4. Anote no `CHANGELOG.md` a revogação da chave antiga
