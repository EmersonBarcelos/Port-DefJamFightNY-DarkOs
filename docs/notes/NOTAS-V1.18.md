# Def Jam R36S/dArkOSen — v1.18 (2026-12-24)

## Volta ao dArkOSen

ArchR/ArcherOS 3.3.1 com Panfrost foi testado em 2026-12-24
(pacote archr-v3, após a correção do layout de memória):
o jogo rodou, mas **sem ganho de performance** contra o
dArkOSen/libmali (base: 14,6–18 fps na luta, mesmo mapa,
v1.15+`RECOMP_GL_MAP=1`). Decisão do usuário: voltar para
o dArkOSen como firmware principal do port.

## O que mudou

- **Binário atual** (`7d6dad6a…`, o mesmo do archr-v3):
  inclui a correção de layout de memória — reserva dos
  4 GiB do espaço guest em endereço baixo
  (`PROT_NONE`+`MAP_NORESERVE`), recorte de cada região
  (mirrors, contígua, NV2A/MCPX/flash/tiled) de dentro da
  reserva, e erro limpo em vez de segfault se uma aperture
  essencial não mapear. No dArkOSen o comportamento visível
  não muda; a correção só torna o binário robusto nos dois
  firmwares.
- **Launcher dArkOSen da v1.17**, padrões seguros mantidos:
  escala 0,75, `RECOMP_GL_MAP=1`, afinidade de threads,
  sem frameskip (`SKIP=0`), sombras presentes
  (`NOSHADOW=0`), `RECOMP_GL_UNI_FULL_AT=8` (agora
  exportado explicitamente), `QUEUE_FLIPS=2`, diff
  two-pass, sem chamada de swap interval. Experimentos da
  v1.16 seguem opt-in.
- Launcher agora loga versão (**v1.18**) e **SHA-256 +
  tamanho do binário** em todo log, como no archr-v3.

## Pacote

- `defjam-r36s-darkosen-v1.18.zip` (7.350.614 bytes,
  SHA-256 60b7d0b8d05055164405b876bcab20a2eb8c9eab56c9e9dd1a85e9700d06c51f)
- Binário 18.566.600 bytes,
  SHA-256 7d6dad6a012fa484e2e87fd9f912de4b79cb7c9d746d2e2eb1a57f810eb1c8b1
  (aarch64, NEEDED só libSDL2/libm/libc).
- Fonte em `package-darkosen-v1.18/`.
- **Troca: `defjam/defjam_recomp` E o launcher
  `Def Jam Fight for NY.sh`** na raiz de `ports/`,
  preservando `defjam/game/` — não reextrair o zip por
  cima. Se a pasta `defjam/` vier do cartão ArchR, apagar
  `progcache-v2.bin` (cache de shaders do Panfrost não
  serve no libmali; ele é recriado).
- Testado localmente: `bash -n`, JSON válido, `unzip -t`,
  launcher sem gamedata (exit 1 com log mostrando v1.18 e
  o SHA do binário). Sem assets/gen. Uso pessoal.
  NÃO testado no aparelho nesta combinação (binário já
  rodou no ArchR; launcher é o da v1.17).

## Próximo teste

Padrão, mesmo mapa: confirmar imagem/fluidez no nível da
v1.15+MAP=1 (14,6–18 fps) e saída SELECT+START. Log deve
mostrar `v1.18`, `binary sha256=7d6dad6a…` e
`GPU driver = libmali`. Fluidez daqui em diante: um
experimento por vez a partir deste ponto, sem frameskip
nem corte de sombras (rejeitados pelo usuário).

## Correção (2026-12-25, revisão pré-teste)

A instrução de apagar o `progcache-v2.bin` ao voltar do
cartão ArchR era desnecessária: o arquivo guarda
descritores dos programas de shader do guest (magic,
xform, pkey, programa VP), não binários compilados do
driver — `prog_cache_prewarm()` em `nv2a_gl.c` recompila
tudo com o driver atual na abertura, e não há uso de
`glProgramBinary`. Manter o cache entre Panfrost e
libmali é seguro; apagar só força recompilação sob
demanda na primeira luta e pode poluir a comparação de
fps no mesmo mapa (se apagou, a segunda execução é a
comparável). O marcador `.gpu-driver` do launcher ArchR
é inofensivo no dArkOSen (não é lido). Revisão do pacote
entregue: zip e binário conferem com os hashes acima,
binário idêntico ao do archr-v3, launcher difere do da
v1.17 só no rótulo v1.18, no log de SHA e no export
explícito de `RECOMP_GL_UNI_FULL_AT=8` (que já era o
padrão do binário desde a v1.15).
