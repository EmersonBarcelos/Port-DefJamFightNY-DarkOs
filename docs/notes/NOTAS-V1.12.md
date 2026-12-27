# Def Jam R36S/dArkOSen — v1.12 (2026-12-23)

Usuário confirmou: **todos os testes no mesmo mapa**. Então a queda da
v1.11 é regressão real, não diferença de cena. Saída provada e intocada.
Frameskip segue desligado (rejeitado pelo usuário).

## Diagnóstico (logs defjam__5/6/7, luta ~240–340 draws)

| versão | config | fps | frame | gl-draw | flip/swap | gl-idle | exec-wait |
|---|---|---|---|---|---|---|---|
| v1.7.1 (__5) | escala 1, gen -O2 | 15,1 (máx 17,2) | 66,7 ms | 37,6 ms | 28,2/27,1 | 0% | 42% |
| v1.8 | escala 0.75, MEDP, gen -O3 | ~17 (relato, sem log) | — | — | — | — | — |
| v1.10 (__6) | escala 0.5 + skip | 23,5 apresentado (49/120 pulados) | 42,6 ms | 20,6 ms | 7,5/6,7 | — | — |
| v1.11 (__7) | escala 0.5, sem skip, alpha discard, binds | 10,6 | 95,0 ms | 50,0 ms | 10,5/9,3 | 35% | 0% |

Leitura: o present melhorou (swap 27→9 ms, escala 0.5), mas o frame
piorou. gl-draw por draw subiu 125→171 µs (+37%) e, decisivo,
exec-wait caiu de 42% para 0% com gl-idle 35%: o produtor
(guest+executor) virou o teto a ~95 ms/frame. Nenhuma mudança
v1.9–v1.11 toca guest/executor diretamente — suspeitos restantes:
custo novo na thread GL disputando núcleo com guest/executor (threads
flutuavam livres nos 4 A35; o spread era no-op no Linux), variantes de
programa do alpha discard (prog-sw igual, ~30), present nearest,
bind cache, uniform diff, escala 0.5, e thermal throttling ao longo
da noite de testes (não descartável sem A/B na mesma sessão).

## O que a v1.12 faz: restaura o melhor conhecido + bisseção

Padrões do launcher voltam à config da v1.8 (~17 fps, mesmo mapa):
**escala 0.75, present linear, shader alpha antigo**
(`RECOMP_GL_ALPHA_DISCARD=1`). Bind cache e uniform diff ficam (devem
ajudar), mas agora têm toggle. Cada mudança v1.9–v1.11 é um env de
distância, A/B um por vez na mesma arena:

- `RECOMP_GL_SCALE=0.5` / `0.75` / `1`
- `RECOMP_GL_PRESENT_NEAREST=1` (v1.9)
- `RECOMP_GL_ALPHA_DISCARD=0` (v1.11, discard só quando rejeita)
- `RECOMP_GL_BIND_CACHE=0` (pré-v1.11, rebind por draw) — novo
- `RECOMP_GL_UNI_DIFF=0` (pré-v1.9, upload cheio de uniforms) — novo
- `RECOMP_GL_MAP=0` (SubData em vez de map/unmap por draw)
- `RECOMP_AFFINITY=0` + `RECOMP_GUEST_ONE_CORE=0` (pré-v1.12)

## Afinidade de threads (novo, padrão ligado)

No Linux o spread de threads era no-op: guest, executor, GL e áudio
migravam livres e podiam cair no mesmo núcleo. Agora
(`RECOMP_AFFINITY=1`, `RECOMP_GUEST_ONE_CORE=2`): guest no núcleo 3
(serializado pelo GIL de qualquer forma, como no Xbox de 1 CPU),
thread GL no núcleo 1, executor/ack no núcleo 2, demais threads de
runtime confinadas aos núcleos 0–2. Ganho esperado rotulado: 0–20% se
havia contenção/migração; zero se o escalonador já separava bem.

## Instrumentação nova no [perf]

Segunda linha por relatório: split do gl-draw (prog/tex/uni/state/
upload/call — `call` absorve backpressure do driver/GPU), exec-busy%
do executor de pushbuffer, tempo/bytes de fila do executor
(`queue ms KB/f`) e proc-cpu% (% de um núcleo; ~300% = guest+executor
+GL saturados, ~200% com frame lento = alguém esperando algo não
medido). É o que separa guest × executor × GL na próxima rodada.

## Honestidade sobre os 30 fps

30 fps = 33 ms/frame. Melhor medido: 66,7 ms (v1.7.1) e ~59 ms
implícitos nos ~17 fps da v1.8. Mesmo restaurando o melhor conhecido
e ganhando afinidade, 30 fps exige cortar ~45% do frame restante —
o teto do RK3326 pode estar perto. A v1.12 mira recuperar os ~17 e
medir onde o resto está; promessa de 30, nenhuma.

## Pacote

- `defjam-r36s-darkosen-v1.12.zip` (7.344.766 bytes,
  SHA-256 24b4b710c976a1c71815445d14141b7325f53b647b13bdc42a441ce4506fb8eb)
- Binário 18.558.208 bytes,
  SHA-256 74f130e5840532fbd9b8ddc74c7c5e3372d6a30c7f07bcf278ad55131fce9da6
  (ELF aarch64, NEEDED só libSDL2/libm/libc; strings novas conferidas;
  hash difere da v1.11). Gen segue -O3 (config da v1.8).
- **Troca: `defjam/defjam_recomp` E o launcher**, preservando
  `defjam/game/` — não reextrair o zip por cima.
- Testado localmente: build incremental limpo, `bash -n`, JSON,
  `unzip -t`, launcher sem gamedata (exit 1 com log). Sem assets/gen.
  Uso pessoal. NÃO testado no aparelho.

## Próximo teste (mesma arena, uma variável por vez)

1. Padrão v1.12: fps volta a ~17? Log com as duas linhas [perf].
2. Se sim, religar um por vez: `RECOMP_GL_SCALE=0.5`,
   `RECOMP_GL_ALPHA_DISCARD=0`, `RECOMP_GL_PRESENT_NEAREST=1` —
   o que derrubar é o culpado.
3. Se não voltar: `RECOMP_AFFINITY=0` + `RECOMP_GUEST_ONE_CORE=0`
   (isola afinidade) e o split/proc-cpu dizem onde o frame está.
