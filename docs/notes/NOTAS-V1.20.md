# Def Jam R36S/dArkOSen — v1.20 (2026-12-26)

## Experimento único: discard de alpha só quando pode rejeitar

Base: v1.19 segura (tex-half ligado, luta a 15,9–19,9 fps
no mesmo mapa; escala 0,75, `MAP=1`, afinidade, sem
frameskip, sombras presentes — nada disso foi mexido).
Descartados com evidência no aparelho e NÃO religados:
`QUEUE_FLIPS=3` (tela preta), `QUEUE_SINGLEPASS=1`
(congela a abertura), `SWAP_INTERVAL=-1` (ignorado pelo
libmali).

Auditoria dos blocos do log (call 17–22 ms, swap 17–19,
upload 6–9, uni 4–6, fila 5–6): UBO para c[192] exigiria
reescrever a geração de shaders (risco alto); merge de
draws é arriscado com estado por draw; present precisa
preencher 1024×768 (RGA escala depois). Melhor relação
ganho/risco: o discard do alpha-test.

- Até a v1.19 o launcher forçava
  `RECOMP_GL_ALPHA_DISCARD=1`: todo shader de fragmento
  carregava o `discard` do alpha-test, mesmo quando o
  teste estava desligado ou em ALWAYS (incapaz de
  rejeitar). Um discard no shader — mesmo inalcançável —
  desliga early-depth / hidden-surface removal na
  Mali-G31 (tile-based): fragmentos escondidos atrás de
  geometria opaca são sombreados à toa.
- v1.20: padrão `RECOMP_GL_ALPHA_DISCARD=0`. O discard
  só é emitido nos draws cujo alpha-test pode rejeitar
  de verdade (teste ligado e func != ALWAYS); geometria
  opaca da luta roda sem discard e com early-depth/HSR.
  Semântica idêntica: quem rejeitava continua rejeitando.
  Nenhum efeito/sombra removido.
- Rollback/A-B no mesmo mapa, sem trocar binário:
  `RECOMP_GL_ALPHA_DISCARD=1` no launcher = v1.19.
- Log: `[GL] alpha discard only when alpha test can
  reject...` na primeira compilação de programa e campo
  novo `nodiscard N` no `[perf] split` (draws/frame sem
  discard — na luta deve ser a maioria dos ~260-320).
- Primeira abertura pode recompilar programas (variantes
  sem discard são novas no progcache); comparar fps a
  partir da segunda luta/execução.

## Expectativa honesta

Ganho depende de quanto overdraw a arena tem; pode ser
pequeno ou moderado, sem promessa. Se houver qualquer
artefato de transparência, `=1` volta exatamente à v1.19.

## Pacote

- `defjam-r36s-darkosen-v1.20.zip` (7.349.903 bytes,
  SHA-256 41931a632e547c637fa53709fdf7c4dfd9b642eab6a557d6c76488cad12da284)
- Binário 18.568.488 bytes,
  SHA-256 24bf0f7628552455a96da57aefd272a0688d9c6b9876d5a81643ca66dd86b0e8
  (aarch64, build-v18/gen -O3, NEEDED só libSDL2/libm/libc).
- Fonte em `package-darkosen-v1.20/`; código em
  `build-r36s/xboxrecomp/src/nv2a_gl/nv2a_gl.c`
  (contador `nodiscard`, log do modo; a variante de
  shader já existia desde a v1.11).
- **Troca: `defjam/defjam_recomp` E o launcher
  `Def Jam Fight for NY.sh`** na raiz de `ports/`,
  preservando `defjam/game/` — não reextrair o zip por
  cima.
- Testado localmente: build incremental limpo (build-v18),
  `bash -n`, JSON válido, `unzip -t`, launcher sem
  gamedata (exit 1 com log v1.20 + SHA). Sem assets/gen.
  Uso pessoal. NÃO testado no aparelho.

## Próximo teste

Mesmo mapa, padrão: fluidez contra 15,9–19,9 fps da
v1.19, transparências corretas, saída SELECT+START. Log
deve mostrar `v1.20`, `alpha-discard=0`, `[GL] alpha
discard only when...` e `nodiscard` alto no `[perf]`.
A/B opcional: `RECOMP_GL_ALPHA_DISCARD=1`, mesmo mapa.
