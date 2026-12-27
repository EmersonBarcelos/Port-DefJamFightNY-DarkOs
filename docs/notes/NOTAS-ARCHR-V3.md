# Def Jam R36S/ArchR-ArcherOS — archr-v3 (crash de aperture, 2026-12-24)

## Log real analisado

`~/workspace/user/files/defjam-45552cd0.log`: 2026-12-23 23:23,
ArchR CFW 20261219, Panfrost, launcher archr, segfault (139).
Usuário confirmou: **archr-v2 instalada** — e o log prova: ele já
traz o logging de errno que só existe no binário v2
(`62b9a9ce…`), e os offsets do backtrace estão deslocados
+0x40 vs v1.17. O "binary v1.17" do cabeçalho era só o rótulo
velho do launcher (corrigido na v3, ver abaixo).

Falhas: NV2A 16 MB, MCPX 8 MB, flash 1 MB, tiled 64 MB com
`errno=12 ENOMEM`; Extended VMA `errno=17 EEXIST`. Crash lendo
PTIMER em guest `0xFD009140`, dentro da aperture NV2A ausente.

## Causa real (não era commit)

O `MAP_NORESERVE` da v2 não bastou porque o problema não é
commit: é **overflow do espaço de endereçamento**.

- O span de mirrors (29 × 64 MB) era reservado com endereço
  escolhido pelo kernel. No ArchR ele caiu no topo do VA de
  48 bits: base `0xffff0fe00000`.
- Aperture NV2A = base + `0xFD000000` = `0x100000ce00000` —
  endereço acima de 2^48, que não existe. O kernel recusa com
  ENOMEM qualquer mmap ali, com ou sem NORESERVE, RW ou
  PROT_NONE. Idem MCPX/flash/tiled; a Extended VMA colidiu
  (EEXIST) com mapeamentos vizinhos no topo do VA.
- No dArkOSen a base é a identidade (`0x10000`), então tudo
  cabe e o defeito nunca apareceu. A janela contígua
  (base + `0x80000000`) ainda cabia no ArchR — por isso ela
  mapeou e as apertures não.

## Correção (runtime, vale para os dois firmwares)

Em `xboxrecomp/src/kernel/xbox_memory_layout.c`:

- Reserva os **4 GiB inteiros do espaço guest** de uma vez,
  `PROT_NONE` + `MAP_NORESERVE`, em hints baixos
  (`0x10000`, 256 MB, 4 GiB, 64 GiB, 1 TiB), com
  `MAP_FIXED_NOREPLACE` — nunca desloca mapeamento alheio.
  Log: `Guest space: reserved 4 GiB at …`. Se nenhum hint
  couber, volta ao span antigo de mirrors com aviso no log.
- `span_carve()`: cada view/aperture (base, mirrors, contígua,
  NV2A, MCPX, flash, Extended VMA, tiled) libera primeiro a
  fatia da própria reserva que vai ocupar, para o mapeamento
  de endereço exato não colidir com a reserva PROT_NONE.
- NV2A ou MCPX sem mapear agora é **fatal limpo** na
  inicialização (`FATAL … aperture unmapped`, exit 1) em vez
  de segfault segundos depois na thread do timer.
- Launcher loga `archr-v3` e o **SHA-256 + tamanho do
  binário** no cabeçalho de todo log.

No dArkOSen o layout resultante é o mesmo de hoje (base baixa,
apertures nos mesmos lugares); o binário novo deve substituir
também o do pacote dArkOSen na próxima versão.

## Pacote

- `defjam-r36s-archr-v3.zip` (7.351.592 bytes,
  SHA-256 `48805abb1ec467f9a8728afc63830af1771d849b002f96b62a817597b2ed9b2c`),
  fonte em `package-archr-v3/`. Binário 18.566.600 bytes,
  SHA-256 `7d6dad6a012fa484e2e87fd9f912de4b79cb7c9d746d2e2eb1a57f810eb1c8b1`
  (build incremental build-v18, NEEDED só libSDL2/libm/libc).
- Testado localmente: `bash -n`, JSON, `unzip -t`; launcher
  com stub sem gamedata (exit 1, log com hash do binário);
  teste nativo reproduzindo reserva de 4 GiB em `0x10000` +
  recorte e mapeamento de base/mirrors/Extended VMA/contígua/
  tiled/NV2A/MCPX/flash, todos OK. Sem assets/gen. Uso pessoal.
- **Não testado em ArchR real.** Prova no próximo log:
  `binary sha256=7d6dad6a…`, `Guest space: reserved 4 GiB at
  0x10000` (ou outro hint baixo), `NV2A register aperture:
  16 MB`, `MCPX device aperture: 8 MB`, `Extended VMA:
  reserved 191 MB`, `Tiled aperture: 64 MB`, nenhum
  `WARNING: … aperture … failed`, e o jogo passando do boot
  até contexto GL/`[perf]` no mesmo mapa.

## Instalação / troca

Quem instalou archr-v1/v2: trocar **dois** arquivos —
`defjam/defjam_recomp` e o launcher `Def Jam Fight for NY.sh`
na raiz de `ports/` — preservando `defjam/game/`. Não
reextrair o zip por cima. Instalação nova: extrair em
`/storage/roms/ports/`, copiar `game/` dele, abrir
Ports > Def Jam e aceitar Panfrost + reiniciar se oferecido.
