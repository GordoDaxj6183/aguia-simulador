# Águia

Simulador de águia-careca em 3D para Windows 10 e 11 (64 bits), feito com Godot.

![Voo sobre o lago](capturas/voo_no_lago.png)

## Como baixar e instalar

### [Baixar o jogo (instalador, 97 MB)](https://github.com/GordoDaxj6183/aguia-simulador/raw/main/dist/Aguia_Instalador.exe)

Depois de baixar, dê dois cliques no arquivo e siga o instalador. Ele cria o atalho na área de trabalho.

O Windows pode mostrar um aviso azul porque o instalador não tem assinatura digital.
Clique em "Mais informações" e depois em "Executar assim mesmo".

Para conferir se o arquivo chegou inteiro, o SHA-256 está em `dist/SHA256.txt`.

## Pastas

- `game/`: projeto do Godot 4.7.2 (scripts, shaders, dados, sons)
- `tools/`: geradores em Python do relevo, da águia, dos bichos, das texturas e dos sons
- `installer/`: instalador NSIS
- `build.sh`: gera o jogo e o instalador
