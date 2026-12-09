# AUDITORIA VISUAL — GPMON

Auditoria de widgets, sprites, atlas e animações (Flutter/Flame, sem CSS).
Data: 2026-12-08. Método: leitura de código (`grep -n`/trechos), testes de
regressão, goldens e geração de atlas por script. Estado: P0/P1/P2 resolvidos
na F32; V-09 permanece como checklist manual. Severidade:

- **P0** — bug visível que quebra a leitura do jogo; corrigido nesta tarefa.
- **P1** — polimento relevante; entra como tarefa (F32-T5/T6/T9).
- **P2** — melhoria opcional de qualidade visual/robustez.

## P0 — corrigidos (teste falhando primeiro)

| ID | Local | Causa | Correção | Teste |
|----|-------|-------|----------|-------|
| V-01 | `lib/game/world_game.dart:94,790` | Porta usava `frame:null`, então `_drawWorldAnim` aplicava `(_time*fps)%frames`; a porta abria/fechava em loop global desde o início. | `doorFrame(entering, progress)` mantém frame 0 fora do warp e abre 0→1→2 conforme `_player.t` só ao avançar para o tile. | `test/world_visuals_test.dart` |
| V-02 | `tools/generate_battle_fx.py:1374,1512` + `world_game.dart:849` | `step_b = mirror(step_a)` em todas as direções trocava o lado do rosto em left/right; passo usava `_time*8` global. | Poses A/B próprias (pernas alternadas, olho/aba no mesmo lado) e `worldCharFrame` por `a.t`. Atlas regenerado pelo script. | `test/world_visuals_test.dart` (pixels do olho por frame) |
| V-03 | `lib/ui/battle_overlay.dart:144` + `lib/ui/battle/battle_hud.dart:22` | `_Blink` chamava `setState` do overlay inteiro a cada 30 frames, reconstruindo cena+HUD+menu+diálogo (cintilação). | `_arrowOn` virou `ValueNotifier<bool>`; `_BlinkSprite` com `ValueListenableBuilder` + `RepaintBoundary` repinta só a seta. | `test/battle_cursor_test.dart` (3 s sem input: builds/seleção/diálogo estáveis) |
| V-04 | `lib/game/input.dart:33-55` + `lib/ui/touch_controls.dart:26` | `_heldDirs`/timers sobreviviam ao empilhar/trocar handler; `pointerUp` perdido ao rebuildar deixava tecla presa; lifecycle não limpava. | `_clearHeld()` em `push`/`remove`/`reset`; `clearHeld()` no `AppLifecycleState`; `_HoldButton` guarda um `pointer` id e solta no `dispose`. | `test/input_stuck_test.dart`, `test/touch_controls_test.dart` |

## P1 — resolvido (V-09 em QA)

| ID | Local | Causa | Correção proposta | Verificação |
|----|-------|-------|-------------------|-------------|
| V-05 | `lib/ui/gb.dart:21` | ~~Menus fora da batalha usavam `Gb.text` (TTF) em tamanhos fracionários (6.5/7.5/8.5).~~ **Resolvido em F32-T9:** `Gb.text` arredonda para inteiro; goldens de tela regenerados. | — | `test/visual_polish_test.dart` |
| V-06 | `lib/ui/touch_controls.dart:97` | ~~D-Pad é 4 alvos fixos; sem deslizar, diagonal nem zona morta central.~~ **Resolvido em F32-T5:** `dpadButtonFor` + `DPad` com `onPointerMove`, zona morta e eixo dominante. | — | `test/dpad_slide_test.dart` |
| V-07 | `lib/ui/touch_controls.dart:26` | ~~Botões de toque não têm feedback visual de pressionado (só cor estática).~~ **Resolvido em F32-T9:** `_HoldButton` aplica escala 0.9 + opacidade 0.7 enquanto pressionado. | — | `test/touch_controls_test.dart` |
| V-08 | `lib/game/haptics.dart` | ~~Sem haptics em A/B/D-Pad/colisão/captura; opção VIBRAÇÃO inexistente.~~ **Resolvido em F32-T6:** gatilhos com backend testável e opção em ACESSO. | — | `test/haptics_test.dart` |
| V-09 | `lib/ui/fx/fx_layer.dart:433` | **Documentado em F32-T9:** item "REDUZIR FLASHES" adicionado ao `QA_DEVICE.md`; validação manual pendente em aparelho. | QA real | `QA_DEVICE.md` |

## P2 — resolvido

| ID | Local | Causa | Correção proposta |
|----|-------|-------|-------------------|
| V-10 | `lib/game/world_game.dart:42` | ~~Água/grama/flor/árvore/escada/torre/máquina compartilhavam o mesmo `_time`, animando em fase.~~ **Resolvido em F32-T9:** `worldAnimFrame` desloca a fase por `(x*7+y*13)%frames`; goldens de mapa regenerados. |
| V-11 | `tools/generate_battle_fx.py:108` | ~~`Packer` usava `margin=0` por padrão, sem gutter.~~ **Resolvido em F32-T9:** default agora `margin=1` (sheets já usavam 1–2 px). |
| V-12 | `lib/game/world_game.dart:166` | ~~Ordenação por `drawY` sem desempate; atores no mesmo Y trocavam de ordem.~~ **Resolvido em F32-T9:** desempate por `drawX` e depois `sprite`. |

## Verificado sem achado

- **Câmera/viewport (F30):** `BattleViewport` e mundo usam `BoxFit.contain` +
  centralização; fundos tall/wide com `BoxFit.fill` (sem `cover` cortando);
  warp = snap.
- **Profundidade:** atores ordenados por `drawY` antes dos tiles `above`
  (telhados), o que mantém o jogador sob o telhado.
- **Flashes:** `FxLayerController.reduceFlashes` limita alfa e remove inversões
  (`fx_layer.dart:217,636`); opção ligada em `main.dart:279`.
- **SafeArea/notch:** overlays, título e deck de toque respeitam `viewPadding`.
- **HP/HUD:** cor por faixa, HP animado, EXP/nível/status e seta isolada.
- **Paleta:** `Gb.bg/ink/mid/shade` e `WORLD_CHARS` geram jogador e NPCs com a
  mesma paleta curta; sem sprite ripado.
- **Cursor de menu:** seleção só muda por input real; `HudCursor(open)` é
  estático (sem animação ambiente).
