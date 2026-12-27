# Def Jam R36S/dArkOSen — v1.19 (2026-12-25)

## Experimento único: texturas leves

Ideia do usuário (comparando com o port de Fallout: New Vegas
para handheld): mexer nas texturas para ficar mais leve.
Base: v1.18 segura (padrões v1.15/v1.17, escala 0,75,
`MAP=1`, afinidade, sem frameskip, sombras presentes —
nada disso foi mexido).

- Novo `RECOMP_GL_TEX_HALF`, **ligado por padrão no
  launcher desta versão** (`=1`), rollback `=0` editando o
  launcher (A/B no mesmo mapa, sem trocar binário).
- Texturas decodificadas com **128px ou mais nos dois
  eixos** sobem para a GPU em **metade do tamanho** (filtro
  box 2×2 na CPU, no buffer de decode): upload e tráfego
  de amostragem/memória da GPU caem 4× nessas texturas.
  No aparelho o DXT é recusado comprimido e decodificado
  para RGBA8 (4–8× o tamanho no Xbox) — é esse custo que
  o experimento corta.
- **Preservados em tamanho cheio:** HUD/fontes/UI pequena
  (<128px), vídeo (linear 0x12 e YUV 0x24/0x25, semântica
  de alpha intacta). DXT comprimido, onde um driver
  aceita, continua como está (já é menor que RGBA metade).
- Sem mipmaps no renderer (filtro LINEAR) e UV
  normalizado: textura metade amostra igual, só mais
  suave — em 640×480 × escala 0,75 a perda é pequena.
  Alpha é mediado como qualquer canal.
- O decode continua em tamanho cheio; só upload + lado
  GPU encolhem. Cache de texturas é em memória e a
  contabilidade de bytes já usa o tamanho reduzido
  (orçamento de 256 MB rende mais). `progcache-v2.bin`
  intacto (não precisa apagar nada).
- Log: `[GL] tex-half on...` na primeira textura,
  `[GL] tex-half first: 256x256 -> 128x128 (saves N KB...)`
  e no `[perf] split` os campos novos `texhalf N
  NKB/f` (uploads reduzidos e KB economizados por frame).

## Expectativa honesta

Upload de textura é um bloco real nos logs, mas não o
maior (call ~18–24 ms, swap 16–20 ms); ganho esperado
pequeno a moderado, sem promessa de salto para 30 fps.
Se a imagem ficar suave demais ou sem ganho, `=0` volta
exatamente ao comportamento da v1.18.

## Pacote

- `defjam-r36s-darkosen-v1.19.zip` (7.350.442 bytes,
  SHA-256 a68fa9b79d9ba1110d650143e822bae751ad6e634697928502912e7aa270e37f)
- Binário 18.568.184 bytes,
  SHA-256 eac0e26aa1187999e20b0a38053ec6a014147ffcaf6bec3443f2cc68a5b08de1
  (aarch64, NEEDED só libSDL2/libm/libc).
- Fonte em `package-darkosen-v1.19/`; código em
  `build-r36s/xboxrecomp/src/nv2a_gl/nv2a_gl.c`
  (`tex_half_*`).
- **Troca: `defjam/defjam_recomp` E o launcher
  `Def Jam Fight for NY.sh`** na raiz de `ports/`,
  preservando `defjam/game/` — não reextrair o zip por
  cima.
- Testado localmente: build incremental limpo, filtro
  box in-place validado contra referência, `bash -n`,
  JSON válido, `unzip -t`, launcher sem gamedata (exit 1
  com log v1.19 + SHA). Sem assets/gen. Uso pessoal.
  NÃO testado no aparelho.

## Próximo teste

Mesmo mapa, padrão (tex-half ligado): fluidez contra
14,6–18 fps da base, nitidez aceitável, saída
SELECT+START. Log deve mostrar `v1.19`, `tex-half=1`,
`[GL] tex-half on` e `texhalf` no `[perf]`. A/B opcional:
`RECOMP_GL_TEX_HALF=0` no launcher, mesmo mapa.
