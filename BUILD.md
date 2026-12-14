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

## Compatibilidade com o PS2SDK atual

As operações comuns de arquivos no EE usam a camada POSIX/newlib (`open`, `read`, `lseek` e `close`). O código mantém `fileXioMount`/`fileXioUmount` apenas para montar e desmontar partições PFS; nesse arquivo, `NEWLIB_PORT_AWARE` é definido antes de incluir os cabeçalhos FileXio, conforme o padrão usado pelo OPL. Os cabeçalhos antigos de I/O que não eram usados foram removidos de `gsm_api.c`. A tabela `off_on` mantém o alinhamento de 16 bytes no início do array, sem impor alinhamento de 16 bytes a cada elemento de 5 bytes.


### PS2SDK toolchain compatibility

The standalone loader no longer passes `-fshort-double`, which is not accepted by
current PS2DEV GCC toolchains. The loader sources do not use `double`, so this
legacy ABI switch is unnecessary. The embedded loader and fakehost IRX are
declared as byte arrays (the representation emitted by `bin2s`), not pointers.
The embedded ELF loader now validates its header, program-header table, and
loadable segment bounds using `size_loader_elf` before copying any segment.


### Correção da ABI do loader standalone

O Makefile do loader não força mais `-mips3`, `-mlong64`, `-mhard-float`,
`-mno-abicalls` nem `-EL`. Essas opções antigas contradizem o ABI e o modelo
de registradores definidos pelo compilador EE do PS2SDK atual (o log mostrava
`-mabi=n32` junto de `-mlong64` e `-mgp64` junto de `-mno-odd-spreg`). O loader
agora herda a ABI padrão do PS2SDK e acrescenta somente `-ffreestanding` e
`-fno-builtin`, que são as opções específicas necessárias ao código residente.
