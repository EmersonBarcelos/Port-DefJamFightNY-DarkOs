# Def Jam: Fight for NY — Port para R36S / R36S Port

**[Português (Brasil)](#português-brasil) · [English](#english)**

---

## Português (Brasil)

Port de **Def Jam: Fight for NY** (Xbox clássico, 2004) para o **R36S** rodando **dArkOSen**, via **recompilação estática**: o executável do Xbox é traduzido para C e compilado para ARM64 nativo. Sem emulador, sem Wine — o jogo roda direto no processador do aparelho, com renderização em OpenGL ES 3.0 no driver libmali e controles mapeados por rótulo, como no controle original do Xbox.

> ⚠️ **Este repositório não contém nenhum arquivo do jogo, nem binário pronto.** Você precisa do dump do seu próprio disco original de Xbox e compila o binário você mesmo, a partir do seu `default.xbe`. O código gerado (`gen/`) e o binário resultante contêm o código do jogo traduzido: são só para o seu aparelho e **não devem ser redistribuídos**.

### Sobre o jogo

Nova York, guerra de gangues pelo controle da cidade. Depois de salvar D-Mob da prisão, você entra para a crew dele e sobe no circuito de lutas de rua para tomar os clubes e territórios do rival Crow. É um jogo de luta corpo a corpo com o sistema de grappling da AKI: socos, chutes, agarrões, uso do cenário e da multidão, blazin' moves e um elenco enorme de artistas do hip-hop da época, com criação de personagem e modo história completo.

### O que foi feito neste port

Base: [R-drg/defjam-sw](https://github.com/R-drg/defjam-sw) (MIT), sobre o [xboxrecomp](https://github.com/sp00nznet/xboxrecomp) (MIT, com partes LGPL-2.1 do xemu). O trabalho específico para o R36S, resumido em `r36s.patch`:

- **Renderer adaptado de OpenGL 3.3 para OpenGL ES 3.0** (libmali/KMSDRM), incluindo correção de upload de texturas BGRA, atributo de cor de vértice D3DCOLOR, alpha dos vídeos de abertura e clamp de textura.
- **Input completo no aparelho**: controle embutido mapeado por rótulo, com fallback lendo o kernel direto (evdev) e **saída segurando SELECT+START**, que funciona em qualquer tela, inclusive nos vídeos.
- **Otimizações medidas em aparelho real**, uma de cada vez, sempre comparando no mesmo mapa: escala de render 0,75, afinidade de threads (jogo, executor e GPU em núcleos separados), texturas grandes em metade do tamanho, uniforms em chamada única, present nearest e instrumentação `[perf]` no log. Sem frameskip e sem corte de sombras — os dois foram testados e rejeitados.
- **Launcher PortMaster para dArkOSen** em `portmaster/`, com log desde o início e detecção dos dados do jogo direto ou aninhados.
- Correção do layout de memória do Xbox para kernels estritos, que também permitiu rodar no ArchR/ArcherOS — testado sem ganho de performance contra o dArkOSen, que segue o alvo principal.

### Performance honesta

Na luta, no mesmo mapa de teste: **15–20 fps** (menus perto de 60 fps). Jogável, com imagem correta, aberturas e vídeos funcionando, mas longe dos 30 fps — o teto é o RK3326. Não há promessa de fluidez de Xbox aqui.

### Requisitos

- R36S com **dArkOSen** (kernel 4.4, libmali/KMSDRM) e PortMaster. Nenhuma troca de driver é necessária.
- O dump do **seu disco original USA (NTSC-U)**, title ID `45410049`. Outras regiões não funcionam. O `default.xbe` esperado tem 3.284.992 bytes, SHA-256 `31cc0d11f7c656b1a6f337fdf7d9bbaac9df11c324a2fb881f7eb639d4be00c2`.
- Um PC Linux para compilar: clang/LLD, CMake, Python 3 com capstone e um sysroot aarch64 (Debian Trixie arm64) com SDL2.

### Build (a partir do seu `default.xbe`)

1. Se o seu dump está em ISO, extraia com o [extract-xiso](https://github.com/XboxDev/extract-xiso): `extract-xiso -s -d defjam defjam.iso`. Guarde a pasta extraída (~3 GB) — ela vai para o cartão depois.
2. Compile:

   ```sh
   mkdir -p game && cp /caminho/do/seu/default.xbe game/
   python3 -m venv .venv && .venv/bin/pip install capstone
   tools/regen.sh            # gera gen/ a partir do SEU default.xbe
   cmake -B build -DCMAKE_TOOLCHAIN_FILE=toolchain-r36s.cmake -DCMAKE_BUILD_TYPE=Release
   cmake --build build -j2   # gera build/defjam_recomp
   ```

   Ajuste os caminhos do sysroot em `toolchain-r36s.cmake` para a sua máquina.

### Instalação no R36S

1. Copie `portmaster/Def Jam Fight for NY.sh` para a pasta `ports/` do cartão EASYROMS (`/roms/ports` no SD1 ou `/roms2/ports` no SD2).
2. Crie `ports/defjam/` e coloque dentro o seu `defjam_recomp` compilado, o `portmaster/port.json` e a pasta `licenses/`.
3. Copie o **conteúdo** do seu dump extraído para `ports/defjam/game/`:

   ```
   ports/defjam/game/
   ├── default.xbe
   ├── assets/
   ├── audio/
   └── movies/
   ```

   Se copiar a pasta do dump inteira para dentro de `game/` (um nível a mais), o launcher também encontra os arquivos.
4. No aparelho, abra **Ports › Def Jam: Fight for NY**.

> **Atualizações:** nunca extraia um pacote novo por cima da instalação existente. Troque apenas os arquivos indicados nas notas da versão, para preservar `defjam/game/` e suas configurações.

### Controles

O controle embutido é mapeado por rótulo, como no Xbox original — as ações dentro do jogo são as do próprio jogo:

| Botão | Equivalente no Xbox |
|---|---|
| Analógico esquerdo | Analógico esquerdo — mover o lutador / navegar |
| Analógico direito | Analógico direito |
| D-pad | D-pad — provocar / navegar |
| **A** | A |
| **B** | B |
| **X** | X |
| **Y** | Y |
| **L1** | Black |
| **R1** | White |
| **L2 / R2** | Gatilhos esquerdo / direito |
| **L3 / R3** | Clique dos analógicos |
| **SELECT** | Back |
| **START** | Start — pausa / pular vídeos |
| **SELECT + START** (segurado ~0,5 s) | Sair do jogo (reserva: L1 + R1 + START) |

### Observações

- A primeira abertura pode demorar um pouco mais (compilação de shaders); compare performance a partir da segunda luta.
- Ajustes finos ficam no launcher (`Def Jam Fight for NY.sh`): por exemplo, `RECOMP_GL_SCALE=0.5` renderiza mais leve com imagem mais suave, e `RECOMP_GL_TEX_HALF=0` volta as texturas ao tamanho cheio.
- Projeto de fã, sem fins lucrativos e sem afiliação com EA, AKI Corporation, Def Jam Recordings ou Microsoft. Use apenas com o seu dump legítimo.

### Se não abrir

Confira o arquivo `ports/defjam/defjam.log` — ele registra a versão do pacote, a assinatura do binário, o driver detectado, os dados do jogo encontrados, o controle e as medições `[perf]`. Ao reportar um problema, anexe esse log.

### Créditos e licença

- Base: [R-drg/defjam-sw](https://github.com/R-drg/defjam-sw) e [xboxrecomp](https://github.com/sp00nznet/xboxrecomp), licença MIT, com partes LGPL-2.1 do xemu — textos completos em `LICENSE`, `NOTICE.md` e `licenses/`. Obrigado a todos os autores!
- Port para o R36S por **JayWarp**.
- Def Jam: Fight for NY é © 2004 Electronic Arts. Este é um projeto de fã, sem afiliação com os detentores dos direitos.

---

## English

A port of **Def Jam: Fight for NY** (original Xbox, 2004) for the **R36S** running **dArkOSen**, via **static recompilation**: the Xbox executable is lifted to C and compiled as native ARM64. No emulator, no Wine — the game runs directly on the handheld's CPU, rendering with OpenGL ES 3.0 on the libmali driver, with controls mapped by label as on the original Xbox pad.

> ⚠️ **This repository contains no game files and no ready-made binary.** You need a dump of your own original Xbox disc and you build the binary yourself from your `default.xbe`. The generated code (`gen/`) and the resulting binary contain the translated game code: they are for your device only and **must not be redistributed**.

### About the game

New York City, a gang war for control of the streets. After springing D-Mob from prison, you join his crew and fight your way up the street-fighting circuit to take clubs and territory from the rival Crow. It's a brawler built on AKI's grappling system: strikes, kicks, grapples, using the environment and the crowd, blazin' moves, and a huge roster of hip-hop artists of the era, with character creation and a full story mode.

### What was done for this port

Based on [R-drg/defjam-sw](https://github.com/R-drg/defjam-sw) (MIT), on top of [xboxrecomp](https://github.com/sp00nznet/xboxrecomp) (MIT, with LGPL-2.1 parts from xemu). The R36S-specific work, summarised in `r36s.patch`:

- **Renderer adapted from OpenGL 3.3 to OpenGL ES 3.0** (libmali/KMSDRM), including BGRA texture upload, D3DCOLOR vertex colour attribute, movie alpha, and texture clamp fixes.
- **Full on-device input**: built-in pad mapped by label, with a fallback reading the kernel directly (evdev) and **hold SELECT+START to exit**, working on every screen including the movies.
- **Optimisations measured on real hardware**, one at a time, always compared on the same map: 0.75 render scale, thread affinity (game, executor and GPU on separate cores), half-size large textures, single-call uniforms, nearest present, and `[perf]` instrumentation in the log. No frameskip and no shadow removal — both were tested and rejected.
- **dArkOSen PortMaster launcher** in `portmaster/`, logging from the start and detecting game data placed directly or nested.
- Xbox memory-layout fix for strict kernels, which also let it run on ArchR/ArcherOS — tested with no performance gain over dArkOSen, which remains the main target.

### Honest performance

In a fight, on the same test map: **15–20 fps** (menus near 60 fps). Playable, with correct visuals, intros and movies working, but far from 30 fps — the RK3326 is the ceiling. No Xbox-level smoothness is promised here.

### Requirements

- R36S running **dArkOSen** (kernel 4.4, libmali/KMSDRM) with PortMaster. No driver switch required.
- A dump of **your own USA (NTSC-U) disc**, title ID `45410049`. Other regions do not work. The expected `default.xbe` is 3,284,992 bytes, SHA-256 `31cc0d11f7c656b1a6f337fdf7d9bbaac9df11c324a2fb881f7eb639d4be00c2`.
- A Linux PC to build: clang/LLD, CMake, Python 3 with capstone, and an aarch64 sysroot (Debian Trixie arm64) with SDL2.

### Build (from your `default.xbe`)

1. If your dump is an ISO, extract it with [extract-xiso](https://github.com/XboxDev/extract-xiso): `extract-xiso -s -d defjam defjam.iso`. Keep the extracted folder (~3 GB) — it goes on the card later.
2. Build:

   ```sh
   mkdir -p game && cp /path/to/your/default.xbe game/
   python3 -m venv .venv && .venv/bin/pip install capstone
   tools/regen.sh            # generates gen/ from YOUR default.xbe
   cmake -B build -DCMAKE_TOOLCHAIN_FILE=toolchain-r36s.cmake -DCMAKE_BUILD_TYPE=Release
   cmake --build build -j2   # produces build/defjam_recomp
   ```

   Adjust the sysroot paths in `toolchain-r36s.cmake` for your machine.

### Installation on the R36S

1. Copy `portmaster/Def Jam Fight for NY.sh` into the `ports/` folder of the EASYROMS card (`/roms/ports` on SD1 or `/roms2/ports` on SD2).
2. Create `ports/defjam/` and put your compiled `defjam_recomp`, `portmaster/port.json`, and the `licenses/` folder inside.
3. Copy the **contents** of your extracted dump into `ports/defjam/game/`:

   ```
   ports/defjam/game/
   ├── default.xbe
   ├── assets/
   ├── audio/
   └── movies/
   ```

   If you copy the whole dump folder into `game/` (one level deeper), the launcher will still find the files.
4. On the device, open **Ports › Def Jam: Fight for NY**.

> **Updating:** never extract a new package over an existing install. Replace only the files named in the release notes, so `defjam/game/` and your settings are preserved.

### Controls

The built-in pad is mapped by label, as on the original Xbox — in-game actions are the game's own:

| Button | Xbox equivalent |
|---|---|
| Left stick | Left stick — move your fighter / navigate |
| Right stick | Right stick |
| D-pad | D-pad — taunt / navigate |
| **A** | A |
| **B** | B |
| **X** | X |
| **Y** | Y |
| **L1** | Black |
| **R1** | White |
| **L2 / R2** | Left / right triggers |
| **L3 / R3** | Stick clicks |
| **SELECT** | Back |
| **START** | Start — pause / skip movies |
| **SELECT + START** (held ~0.5 s) | Exit the game (fallback: L1 + R1 + START) |

### Notes

- The first launch may take a little longer (shader compilation); compare performance from the second fight on.
- Fine-tuning lives in the launcher (`Def Jam Fight for NY.sh`): for example, `RECOMP_GL_SCALE=0.5` renders lighter with a softer image, and `RECOMP_GL_TEX_HALF=0` restores full-size textures.
- Non-profit fan project, not affiliated with EA, AKI Corporation, Def Jam Recordings, or Microsoft. Use it only with your own legitimate dump.

### If it doesn't start

Check `ports/defjam/defjam.log` — it records the package version, binary signature, detected driver, game data found, controller, and `[perf]` measurements. Please attach that log when reporting an issue.

### Credits and license

- Base: [R-drg/defjam-sw](https://github.com/R-drg/defjam-sw) and [xboxrecomp](https://github.com/sp00nznet/xboxrecomp), MIT license, with LGPL-2.1 parts from xemu — full texts in `LICENSE`, `NOTICE.md`, and `licenses/`. Thank you to all the authors!
- R36S port by **JayWarp**.
- Def Jam: Fight for NY is © 2004 Electronic Arts. This is a fan project, not affiliated with the rights holders.
