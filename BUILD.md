# Build do GSM Selector no GitHub

O repositório já inclui um workflow do GitHub Actions em `.github/workflows/build.yml`.

## Como compilar

1. Extraia este projeto e envie **todo o conteúdo da pasta `gsm-master`** para a raiz de um repositório GitHub.
2. Abra a aba **Actions** do repositório.
3. O workflow **Build GSM Selector** inicia automaticamente em cada `push` ou `pull request`. Também pode ser iniciado manualmente em **Actions → Build GSM Selector → Run workflow**.
4. Quando o job terminar com sucesso, abra a execução e baixe o artefato **GSM-Selector-PS2**.

O artefato contém:

- `GSM.ELF`: executável empacotado para uso no PS2.
- `uncompressed GSM.ELF`: executável sem o empacotador, útil para depuração.

O workflow usa a imagem de compilação `ghcr.io/ps2homebrew/ps2homebrew:main`, que fornece o PS2SDK/GSKIT usados pelo Makefile. O driver DS34USB do OPL é compilado como IRX e incorporado ao ELF; o `usbd_mini.irx` fornecido pelo PS2SDK também é incorporado. Assim, o GSM não depende de o OPL ter deixado o driver carregado antes de iniciar.

## Controles USB

Na inicialização, depois do reset do IOP e do carregamento de PADMAN, o GSM carrega a pilha USB e o driver DS34USB. O driver aceita controles Sony PS3 conectados por USB e também os modelos DS4 que o próprio driver reconhece (o driver de USB não habilita conexão Bluetooth). Os relatórios de botões e eixos são lidos pelo seletor. Se a inicialização USB falhar ou não houver controle compatível conectado, o GSM continua com os controles PS2 normais.

## Compilação local

Com PS2SDK e GSKIT configurados no ambiente, execute na raiz do projeto:

```sh
make clean
make all
```

## Compatibilidade do assembler

O arquivo `gsm_engine.S` inclui `as_reg_compat.h` com `ABI_EABI64`, seguindo a implementação do GSM integrada ao OPL. O Makefile inclui `$(PS2SDK)/common/include` para que o cabeçalho do PS2SDK seja encontrado pelo pré-processador. Isso corrige a interpretação dos registradores `$t0` a `$t7` pelo assembler atual.

## Notas sobre o toolchain atual (GCC 15 / PS2SDK com newlib)

- `-DNEWLIB_PORT_AWARE`: o código usa `fio*`/`fileXio*` de propósito (carregador de ELF); o PS2SDK atual exige essa declaração.
- `bin2s` não existe mais no PS2SDK: os binários (IRX e `loader.elf`) são embutidos com `.incbin` (regra `embed_bin` no `Makefile`), gerando os mesmos símbolos (`nome` e `size_nome`).
- `ee-strip`/`ee-objdump`/`ee-addr2line` foram trocados por `mips64r5900el-ps2-elf-*`.
- O link usa o `linkfile` do próprio SDK e o `crt0` padrão. Só a seção residente do motor (`.gsm_engine`, em `0x80000`) é adicionada por `gsm_engine.ld` (segundo `-T`, que o `ld` acumula).
- GCC 15 usa C23 por padrão: declarações de função no estilo K&R (`int f(x)`) viram erro.
