# GSM Selector — DS3 USB support

Fork do Graphics Synthesizer Mode Selector com suporte ao controle Sony DualShock 3 por USB usando o driver DS34USB do Open PS2 Loader.

- O driver DS34USB e a pilha USB são incorporados ao ELF; o GSM os carrega novamente depois do reset do IOP.
- Botões e eixos analógicos do controle USB são integrados à mesma leitura do seletor usada pelos controles PS2.
- Se o driver USB não iniciar, a leitura dos controles PS2 continua disponível.
- O GitHub Actions compila o projeto e disponibiliza `GSM.ELF` e `uncompressed GSM.ELF` como artefato.

Consulte [`BUILD.md`](BUILD.md) para as instruções de compilação no GitHub.
