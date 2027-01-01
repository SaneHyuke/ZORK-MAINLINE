<p align="center">
  <img src="logo/logo.svg" width="180" alt="ZORK-MAINLINE logo">
</p>

# ZORK-MAINLINE

Distribuição desktop baseada no Ubuntu 26.10 Stonking, com KDE Plasma, Calamares e identidade visual ZORK-MAINLINE.

## Identidade e inicialização

- A base é a edição KDE do Ubuntu 26.10, que já fornece Plasma, SDDM e Calamares.
- O menu GRUB oferece a sessão live, gráficos seguros, teste de compatibilidade ACPI e diagnóstico.
- O tema inclui papel de parede, cores Plasma, tela de login, splash Plymouth e imagens do Calamares.
- O Plymouth mostra uma ilustração original de cidade costeira ao pôr do sol, com um indicador de carregamento animado.
- A sessão live inicia no Plasma e oferece o atalho **Instalar ZORK-MAINLINE**.
- O Calamares mantém a sequência de instalação e particionamento da base KDE, com a marca ZORK.

Erros `ACPI BIOS Error` podem vir das tabelas de firmware da máquina. O boot padrão mantém ACPI ativo. A opção de compatibilidade testa `acpi_osi=Linux` e a opção de diagnóstico mostra as mensagens do kernel. Uma correção definitiva depende do erro exato e do firmware. Consulte também `journalctl -b -k | grep -i acpi` após iniciar.

Na sessão live, o serviço `ldconfig` preserva o cache de bibliotecas da base para evitar a demora na inicialização observada no teste. No sistema instalado, o serviço mantém o comportamento padrão. Pressione Esc durante o boot para ver as mensagens caso a inicialização demore.

## Gerar a ISO

### Remasterização sem root

Este caminho mantém os pacotes e o kernel da edição KDE do Ubuntu e aplica a identidade ZORK ao sistema live e ao instalado. Ele não instala os metapacotes ZORK nem Liquorix.

Instale `xorriso squashfs-tools python3-pil librsvg2-bin fonts-dejavu-core cpio gzip initramfs-tools-core` e execute

```bash
./build/zork-remaster.sh build/dist
```

O script verifica o SHA256 da imagem oficial, preserva o sistema base e os dados de boot híbrido e adiciona uma camada ZORK. O Calamares instala a base e a camada em sequência. O resultado inclui a ISO e `SHA256SUMS`. Reserve cerca de 40 GB livres. O diretório temporário é preservado e seu caminho é exibido. Use `BASE_ISO` para uma cópia local já baixada e `ZORK_REMIX_WORK` para escolher o diretório de trabalho. `BASE_SHA256` permite informar o hash esperado.

O workflow `build-iso` gera um artifact ao receber alterações na construção ou nos temas na branch `main`. Ele baixa os pacotes Liquorix e usa a construção com chroot para incluí-los no sistema instalado; no pendrive, o menu GRUB inicia pelo Liquorix (com fallback para o kernel genérico) e, após a instalação, o Liquorix fica como kernel padrão do GRUB. Em **Actions**, abra a execução concluída e baixe `zork-iso-26.10.0`. Para publicar a release no armazenamento configurado, execute o workflow manualmente ou envie uma tag `zork-*`.

### Construção com chroot

Para instalar os metapacotes ZORK e, opcionalmente, o kernel Liquorix no sistema instalado, use um host Linux com root e permissão de montagem.

```bash
sudo ./build/zork-builder.sh build/dist
```

Quando o Liquorix é incluído, o pendrive inicia por ele (com entradas genéricas como fallback) e o sistema instalado também usa o Liquorix como padrão. Para incluir Liquorix no sistema instalado, coloque os pacotes compatíveis em `build/kernel/` e execute com `INSTALL_LIQUORIX=1`. Use `INSTALL_LIQUORIX=0` para desativá-lo. Extração e compactação usam 1 processador por padrão para reduzir o impacto no desktop; ajuste `SQUASH_JOBS` para aumentar o paralelismo. Não execute em um contêiner sem permissões de montagem.

## Verificação

```bash
python3 -m unittest discover -s tests -v
cd build/dist
sha256sum -c SHA256SUMS
```

Teste a ISO em uma máquina virtual com BIOS e UEFI antes de publicar. Para testar a instalação, use um disco virtual vazio.

## Estrutura

| Diretório | Conteúdo |
|---|---|
| `branding/` | Temas e arquivos visuais |
| `build/` | Scripts de construção |
| `installer/` | Metapacotes e utilitários |
| `zork-optimizations/` | Perfis e configurações |
| `logo/` | Logotipo original |
| `website/` | Site do projeto |

Licença MIT para os arquivos do projeto. Componentes Ubuntu e KDE mantêm suas respectivas licenças. ZORK-MAINLINE é independente da Canonical e da KDE.
