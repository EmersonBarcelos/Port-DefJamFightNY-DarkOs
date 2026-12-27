# Def Jam R36S/dArkOSen — v1.6 (2026-12-22)

Teste v1.5: controles responderam (log `defjam__4.log`:
`SDL joysticks=1`, 'GO-Super Gamepad' gamecontroller=1 com mapping;
evdev também achou /dev/input/event2), menus normais; na partida,
imagem distorcida/cores erradas (fotos: gradiente arco-íris em volta
de retângulo escuro; tela lavada azul/rosa). Luta: 311 draws/frame,
118–137 ms/frame (~8 fps). Sem `[EXIT]` no fim do log.

## Diagnóstico (evidência no código)

Causa principal provável: atributo de cor D3DCOLOR (direct type 0)
era enviado como `glVertexAttribPointer(a, GL_BGRA, GL_UNSIGNED_BYTE,
GL_TRUE, ...)` — formato de vértice **desktop GL**. Em GLES o
`size` deve ser 1–4; `GL_BGRA` (0x80E1) é `GL_INVALID_VALUE` e o
ponteiro do atributo não é atualizado: fica o ponteiro de um draw
anterior ou o default constante. Menus (dados float/pré-transformados)
ficavam normais; a luta, que usa cor de vértice D3DCOLOR, lia lixo —
gradientes arco-íris e cores lavadas, exatamente as fotos. Nenhum
`glGetError` no caminho escondia o erro.

Readback do front buffer (linha 1206 do log, uma vez, antes do
loading da luta): snapshot para backdrop de transição
(`gl_read_front`), blit + `glReadPixels` BGRA com `state_dirty()`
depois. Único, não é por frame e não explica a luta distorcida;
não foi mexido.

## Mudanças (nv2a_gl.c / gl_api.h, só caminho GLES)

- D3DCOLOR: conversão BGRA→RGBA bytes na CPU para o ring de
  vértices, ponteiro `size=4, GL_UNSIGNED_BYTE, normalized`.
  Log único `[GL] D3DCOLOR vertex attrs converted... err 0x....`.
  `RECOMP_GL_BGRA_ATTR=1` restaura o caminho antigo (A/B).
- Alpha forçado opaco restrito aos formatos de filme YUV
  (0x24/0x25; log mostra fmt 0x24): textura linear grande 0x12 de
  cena 3D não perde mais o blending. `RECOMP_GL_MOVIE_ALPHA=0`
  desliga de vez.
- `GL_CLAMP_TO_BORDER` só com ES 3.2 ou
  `EXT_texture_border_clamp`; senão clamp-to-edge (wrap inválido
  deixa a textura incompleta/preta em driver estrito). Log único.
- Logs novos: limites GL na abertura (attribs/uniforms/varyings/
  texturas) e primeira aparição de cada formato de textura
  (`[GL] texture format 0x.. first seen WxH pitch frame`), para o
  log da luta identificar formatos/surfaces sem trace completo.

Performance: não mexida nesta rodada (imagem primeiro, uma
variável por vez). `RECOMP_GL_SCALE` segue 1 no launcher; testar
0.75 depois que a imagem estiver certa, pois escala muda o tamanho
das surfaces e confundiria o diagnóstico. A conversão D3DCOLOR
adiciona cópia por vértice colorido — custo a observar no hitch.

## Pacote

- `defjam-r36s-darkosen-v1.6.zip` (6.889.020 bytes,
  SHA-256 68ef38e294c7d51d7c4d9e23fa0c910b84ede7ee666cd2627f46000d2dc07e65)
- Binário 17.676.816 bytes,
  SHA-256 083e4ce16b8269d66a07de2a33d1df69b3c876eb7b5d523dcaae04ba0822776e
  (ELF aarch64, recompilação incremental limpa em `build-final`)
- Launcher inalterado vs v1.5: trocar só `defjam/defjam_recomp`,
  preservando `defjam/game/`. `bash -n`, JSON e `unzip -t` OK;
  sem assets/gen. Uso pessoal.

## Próximo teste deve mostrar

- Foto da luta (cores/geometria) e log da rodada: linhas
  `[GL] limits ...`, `[GL] D3DCOLOR ... err 0x0000`,
  `[GL] clamp-to-border ...`, formatos de textura novos na luta,
  hitch/draws na luta e `[EXIT]` ao sair com SELECT+START.
- Se persistir distorção: foto + log; próximos suspeitos seriam
  formato de textura específico da luta (paleta 0x0B/DXT decode),
  limites de uniforms/varyings e o present blit 1280x480→1024x768.
