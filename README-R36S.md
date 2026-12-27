# Def Jam: Fight for NY — port R36S (dArkOSen)

[Português](#português) · [English](#english)

> Projeto de fã, sem fins lucrativos, sem afiliação com EA, AKI Corporation,
> Def Jam Recordings ou Microsoft. **Nenhum dado do jogo está incluído.**
> Você precisa do seu próprio dump do disco original de Xbox.
> Non-profit fan project, not affiliated with EA, AKI Corporation,
> Def Jam Recordings or Microsoft. **No game data is included.**
> You need your own dump of your original Xbox disc.

---

## Português

Port do *Def Jam: Fight for NY* (Xbox clássico) para o handheld **R36S**
(RK3326, Mali-G31, 640×480) rodando **dArkOSen** (kernel 4.4, libmali,
PortMaster), via recompilação estática: o executável do Xbox é traduzido
para C e compilado para ARM64, sem emulador.

Base: [R-drg/defjam-sw](https://github.com/R-drg/defjam-sw) (MIT), sobre o
[xboxrecomp](https://github.com/sp00nznet/xboxrecomp) (MIT, com partes
LGPL-2.1 do xemu — ver `NOTICE.md` e `licenses/`). O que este repositório
adiciona (`r36s.patch` resume o diff contra o upstream):

- Renderer adaptado de OpenGL 3.3 para **OpenGL ES 3.0** (libmali/KMSDRM),
  incluindo correção de upload BGRA, atributo de cor D3DCOLOR, alpha de
  vídeo e clamp de textura.
- Input com fallback evdev e **saída segurando SELECT+START** (thread
  dedicada lendo o kernel).
- Otimizações medidas no aparelho: escala de render 0,75, afinidade de
  threads, texturas grandes em metade do tamanho, uniforms em chamada
  única, present nearest, instrumentação `[perf]` no log.
- Launcher PortMaster para dArkOSen em `portmaster/`.

### Performance honesta

Na luta, no mesmo mapa de teste: **15–20 fps** (menus perto de 60).
Jogável e com imagem correta, mas longe dos 30 fps — o teto é o RK3326.
Sem frameskip e sem corte de sombras (testados e rejeitados).

### O que você precisa

- Seu dump do disco **USA (NTSC-U)**, title ID `45410049`. Outras regiões
  não funcionam. `default.xbe` esperado: 3.284.992 bytes,
  SHA-256 `31cc0d11f7c656b1a6f337fdf7d9bbaac9df11c324a2fb881f7eb639d4be00c2`.
- Para extrair a ISO: [extract-xiso](https://github.com/XboxDev/extract-xiso)
  (`extract-xiso -s -d defjam defjam.iso`).
- PC Linux com clang/LLD, CMake, Python 3 + capstone
  (`pip install capstone`) e um sysroot aarch64 (Debian Trixie arm64)
  com SDL2 — ajuste os caminhos em `toolchain-r36s.cmake`.

### Build

```sh
mkdir -p game && cp /caminho/do/seu/default.xbe game/
python3 -m venv .venv && .venv/bin/pip install capstone
tools/regen.sh            # gera gen/ a partir do SEU default.xbe
cmake -B build -DCMAKE_TOOLCHAIN_FILE=toolchain-r36s.cmake -DCMAKE_BUILD_TYPE=Release
cmake --build build -j2   # gera build/defjam_recomp
```

O `gen/` gerado contém o código do jogo traduzido: **não redistribua**
nem o `gen/` nem o binário resultante. Eles são só para o seu aparelho.

### Instalação no R36S (dArkOSen)

1. Copie `portmaster/Def Jam Fight for NY.sh` para `ports/` do EASYROMS.
2. Crie `ports/defjam/`, coloque o seu `defjam_recomp` compilado,
   `portmaster/port.json` e a pasta `licenses/`.
3. Copie o conteúdo extraído do seu dump para `ports/defjam/game/`
   (`default.xbe`, `assets/`, `audio/`, `movies/` etc.).
4. Abra Ports › Def Jam: Fight for NY. Log em `ports/defjam/defjam.log`.

### Controles

Controle embutido mapeado por rótulo (A/B/X/Y, ombros, gatilhos,
analógicos, D-pad, SELECT/START) como no Xbox. **Sair: segurar
SELECT+START** por ~0,5 s (reserva: L1+R1+START).

### Licenças

MIT (defjam-sw, xboxrecomp) e LGPL-2.1 (partes do xemu) — textos em
`LICENSE`, `NOTICE.md` e `licenses/`. O jogo é © 2004 Electronic Arts.

---

## English

Port of *Def Jam: Fight for NY* (original Xbox) to the **R36S** handheld
(RK3326, Mali-G31, 640×480) running **dArkOSen** (kernel 4.4, libmali,
PortMaster), via static recompilation: the Xbox executable is lifted to C
and compiled for ARM64, no emulator.

Based on [R-drg/defjam-sw](https://github.com/R-drg/defjam-sw) (MIT), on
top of [xboxrecomp](https://github.com/sp00nznet/xboxrecomp) (MIT, with
LGPL-2.1 parts from xemu — see `NOTICE.md` and `licenses/`). What this
repository adds (`r36s.patch` summarises the diff against upstream):

- Renderer adapted from OpenGL 3.3 to **OpenGL ES 3.0** (libmali/KMSDRM),
  including BGRA upload, D3DCOLOR vertex attribute, movie alpha and
  texture clamp fixes.
- Input with evdev fallback and **hold SELECT+START to exit** (dedicated
  thread reading the kernel directly).
- On-device measured optimisations: 0.75 render scale, thread affinity,
  half-size large textures, single-call uniforms, nearest present,
  `[perf]` instrumentation in the log.
- dArkOSen PortMaster launcher in `portmaster/`.

### Honest performance

In a fight, on the same test map: **15–20 fps** (menus near 60). Playable
with correct visuals, but far from 30 fps — the RK3326 is the ceiling.
No frameskip and no shadow removal (both tested and rejected).

### What you need

- Your own dump of the **USA (NTSC-U)** disc, title ID `45410049`. Other
  regions do not work. Expected `default.xbe`: 3,284,992 bytes,
  SHA-256 `31cc0d11f7c656b1a6f337fdf7d9bbaac9df11c324a2fb881f7eb639d4be00c2`.
- To extract the ISO: [extract-xiso](https://github.com/XboxDev/extract-xiso)
  (`extract-xiso -s -d defjam defjam.iso`).
- A Linux PC with clang/LLD, CMake, Python 3 + capstone
  (`pip install capstone`) and an aarch64 sysroot (Debian Trixie arm64)
  with SDL2 — adjust the paths in `toolchain-r36s.cmake`.

### Build

```sh
mkdir -p game && cp /path/to/your/default.xbe game/
python3 -m venv .venv && .venv/bin/pip install capstone
tools/regen.sh            # generates gen/ from YOUR default.xbe
cmake -B build -DCMAKE_TOOLCHAIN_FILE=toolchain-r36s.cmake -DCMAKE_BUILD_TYPE=Release
cmake --build build -j2   # produces build/defjam_recomp
```

The generated `gen/` contains the translated game code: **do not
redistribute** `gen/` or the resulting binary. They are for your device only.

### Install on the R36S (dArkOSen)

1. Copy `portmaster/Def Jam Fight for NY.sh` to `ports/` on EASYROMS.
2. Create `ports/defjam/` with your compiled `defjam_recomp`,
   `portmaster/port.json` and the `licenses/` folder.
3. Copy your extracted dump contents to `ports/defjam/game/`
   (`default.xbe`, `assets/`, `audio/`, `movies/`, etc.).
4. Launch Ports › Def Jam: Fight for NY. Log at `ports/defjam/defjam.log`.

### Controls

Built-in pad mapped by label (A/B/X/Y, shoulders, triggers, sticks, D-pad,
SELECT/START) as on Xbox. **Exit: hold SELECT+START** for ~0.5 s
(fallback: L1+R1+START).

### Licences

MIT (defjam-sw, xboxrecomp) and LGPL-2.1 (xemu parts) — texts in
`LICENSE`, `NOTICE.md` and `licenses/`. The game is © 2004 Electronic Arts.
