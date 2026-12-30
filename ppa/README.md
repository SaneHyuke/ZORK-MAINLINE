# PPA — ZORK-MAINLINE (Launchpad)

O PPA é onde os pacotes `.deb` do kernel e dos metapacotes ZORK ficam
publicados. O repositório é **`p:zork-mainline`** no Launchpad,
disponível para a série **`questing`** (Ubuntu 26.10).

## Fluxo de publicação

```
build/debs/*.deb  ─►  ppa/push-release.sh  ─►  Launchpad p:zork-mainline/questing
                                                          │
                                                          ▼
                                              (usuários finais)
```

## Pacotes publicados

| Pacote | Arq. | Descrição |
|---|---|---|
| `linux-image-liquorix` | amd64 | Kernel Liquorix 7.3-2 |
| `linux-headers-liquorix` | amd64 | Headers para DKMS |
| `zork-kernel` | all | Metapacote do kernel |
| `zork-optimizations` | amd64 | Perfis tuned, sysctls, KWin |
| `zork-minimal` | amd64 | KDE 6.8 + otimizações |
| `zork-desktop` | all | ZORK desktop completo |
| `zork-meta` | all | Metapacote raiz |

## Uso — máquina do usuário final

```bash
# 1. Adiciona o PPA + chave de assinatura
sudo add-apt-repository ppa:zork-mainline/questing

# 2. Atualiza o índice
sudo apt update

# 3. Instala o kernel + otimizações
sudo apt install zork-kernel zork-optimizations

# 4. (Opcional) instala o desktop completo
sudo apt install zork-desktop
```

## Uso — publicar um release

```bash
# No host de build:
chmod +x ppa/setup-ppa.sh ppa/push-release.sh

# 1. Cria / autentica o PPA (one-time, requer conta Launchpad)
./ppa/setup-ppa.sh

# 2. Compila os debs
./installer/build-debs.sh build/debs
./kernel/build-liquorix.sh build/kernel
cp build/kernel/*.deb build/debs/

# 3. Publica
./ppa/push-release.sh build/debs/
```

## CI / GitHub Actions

O workflow `ppa-publish.yml` automatiza o push:

- **Gatilho**: tag `zork-*` **ou** `workflow_dispatch`
- **Steps**:
  1. `checkout`
  2. Build dos debs (kernel + metapacotes)
  3. Upload para o PPA usando `launchpad-publish`
     (autenticado via secrets: `LP_USER`, `LP_PASS`)
- **Secrets**:
  - `LP_USER` — usuário Launchpad
  - `LP_PASS` — senha do Launchpad (gerada em launchpad.net → *API Credentials*)

## Automação de PPA

Se você não quiser manter um PPA Launchpad, a alternativa
é servir os `.deb` direto do GitHub Releases + um script de
instalação (`add-apt-repository` via `debian repo` local).
O fluxo atual do repositório assume o PPA; se trocar,
basta apagar `ppa/` e os jobs de `ppa-publish.yml`.

## Notas

- **Assinatura**: os `.deb` publicados no PPA são assinados
  com a chave GPG do PPA — `add-apt-repository` importa
  essa chave automaticamente.
- **Atualizações**: o PPA não recebe os patches de segurança
  do mainline kernel automaticamente; o repositório publica
  versões novas manualmente via `push-release.sh`.
