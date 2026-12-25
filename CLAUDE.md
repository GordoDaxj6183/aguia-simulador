# Águia: notas para o Claude

- O instalador é entregue por este repositório: `dist/Aguia_Instalador.exe`, com link direto no README.
  Sessões na nuvem podem não ter como baixar um `.exe` pelo chat, então não trate o envio pelo chat como entrega.
- O GitHub recusa arquivos acima de 100 MiB. Confira o tamanho do instalador antes do commit.
- Build: `./build.sh` (Godot 4.7.2 com templates do Windows, e `makensis`). Para regerar o relevo, compile antes
  `tools/erosion.c` com `gcc -O3 -march=native -ffast-math -fopenmp -shared -fPIC erosion.c -o erosion.so -lm`.
- Teste de jogabilidade sem vídeo: `godot --headless --path game -- logic`.
