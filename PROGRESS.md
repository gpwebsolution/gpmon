# GPMON — Progresso

## F1 — Núcleo de animação por frames (concluída)

> Decisão: como nenhuma fase tinha sido executada ainda e o pedido não indicava
> um número, comecei pela **F1** (fundação). F3 depende de `FrameClock`,
> `Timeline` e `FxLayer`; executá-la antes exigiria reimplementar tudo isso
> escondido na própria F3.

### O que foi feito

- **`lib/ui/fx/timings.dart`**: todas as durações em frames a 60 FPS
  (`FxTimings`), incluindo velocidade de texto (1/2/3 frames por caractere),
  piscadas (3 on / 3 off), tremor curto/forte, passo do mundo e pausas de
  batalha. `framesForMs` apenas para adaptar código legado.
- **`lib/ui/fx/frame_clock.dart`**: `FrameClock` com acumulador de passo fixo
  (dt variável → frames de 1/60 s), limite de passos por tick, `speed`
  global (0.5×/1×/2×/4×), `skip()` para concluir timelines ativas, `advance()`
  para testes manuais e `dispose()` seguro (cancela listeners).
- **`lib/ui/fx/timeline.dart`**: `FxAction`, `FxTween`, `FxTrack` com
  keyframes, easings (linear/stepped/stepEnd/in-out), `sequence`, `parallel`,
  `wait`, `call`, `repeat`, `CancelToken` e `Timeline.play()` → `Future<void>`.
  Cancelar conclui o Future sem exceção; `skip` aplica o estado final.
- **`lib/ui/fx/palette.dart`**: `PaletteService` com 4 tons GB, conversão
  aproximada para GB, e `ColorFilter.matrix` para inversão, grayscale,
  escurecer 1–3 degraus, tonalizar por tipo e flash branco.
- **`lib/ui/fx/fx_layer.dart`**: `FxLayer` com `Ticker` + `CustomPainter`,
  `RepaintBoundary` na cena e efeitos: `screenShake` (linear/alternado/decay),
  flash, fade em tons (4 passos), máscara, scanline, inversão/tonalização,
  `paletteCycle`, partículas por `SpriteSheet` (line/arc/zigzag/spiral/fall/
  rise/radial/stationary) e `ScanlineImage.draw` (recorte por faixas).
  Nada disso aloca imagens por frame; o repaint é restrito à camada.
- **`lib/ui/battle_overlay.dart`**: removidos `_animate`, `_wait` e `_say`
  baseados em `Future.delayed`/`DateTime.now`. Todas as animações usam
  `FrameClock` + `Timeline`. Texto digita por frames conforme
  `options['textSpeed']`; A/B chama `clock.skip()`. `FxLayer` aplica o flash de
  entrada e o tremor de golpes fortes. `battleAnimations: false` pula apenas as
  animações decorativas (texto e HP continuam).
- **`test/fx_timeline_test.dart`**: duração exata em frames, ordem de
  `sequence`, duração de `parallel`, `skip`, cancelamento, `call()` de 0 frames,
  keyframes e velocidades de texto.

### Verificação

- `dart format .` sem mudanças pendentes.
- `flutter analyze`: **No issues found**.
- `flutter test`: **34 testes passando**.
- `grep -rn "Future.delayed|DateTime.now" lib/ui`: nenhum resultado.

### Pendências / próximos passos

- **F2**: gerar atlas de FX/treinadores/partículas/HUD em `tools/` (ainda não
  existe `assets/images/fx/`); `FxLayer` já consome `SpriteSheet`.
- **F3**: transições de entrada/saída e envio de criaturas usando o núcleo.
- O modo GB ainda é utilitário (`PaletteService`), sem chave global de opções;
  a integração visual fica para a F5/F13.
- `FxLayer` já desenha shake/filtros, mas o fundo de batalha ainda é o
  `battle_bg.png` atual (arte da F2/F3).

## P1 — Arquitetura de dados e fundações (concluída)

### O que foi feito

- **Conteúdo 100% em JSON** (nada de espécies/golpes/itens/mapas hardcoded em Dart):
  - `assets/data/types.json` — 15 tipos da Gen 1 + matriz completa.
  - `assets/data/moves.json` — 21 golpes (incluindo `struggle`) com `effects` declarativos e `anim`.
  - `assets/data/species.json` — 6 espécies com tipos duplos, Especial, taxa de captura, curva de XP, evoluções, learnset e dados de GPDex.
  - `assets/data/items.json` — itens com bolso, preço, categoria e efeito.
  - `assets/data/trainers.json` — rival, Caio e Líder Rocha, com times e falas.
  - `assets/data/encounters.json` — tabela de 10 slots da Rota 1 (pesos /256).
  - `assets/data/shops.json`, `tms.json`, `strings_pt.json`.
- **Loaders tipados** em `lib/game/data/`:
  - `models.dart`, `loader.dart`; validação falha alto com `DataException` (golpe/espécie/item/treinador inexistente, tile fora do tileset, largura inválida).
  - `lib/game/data.dart` virou fachada (`Data.load()`, `Data.moves`, `Data.species`, ...). O conteúdo é carregado antes de `runApp`.
- **Mapas em Tiled JSON**:
  - `assets/maps/*.json` com camadas `ground`, `collision`, `above` e `objects` (warp, npc, sign, item, trigger).
  - `lib/game/world/tiled_loader.dart`, `map_models.dart` e `Maps.load()`.
  - Os 5 mapas antigos migrados por `tools/build_maps.py` (ferramenta reprodutível).
- **Scripts de eventos**:
  - `assets/scripts/*.json` + `lib/game/script/script_engine.dart` e `scripts.dart`.
  - Validação de referências ao carregar: item/espécie/treinador/mapa inexistente falha alto.
  - Comandos: `text`, `choice`, `setFlag`, `clearFlag`, `ifFlag`, `giveItem`, `giveCreature`, `giveMoney`, `battle`, `warp`, `heal`, `playBgm`, `playSfx`, `emote`, `wait`, `shop`, `pc`, `dex`, `fadeOut`, `fadeIn`, `end`.
  - NPCs (mãe, moradores, professora/enfermeira, professor, rival, Caio, líder), placas e intro usam scripts.
  - Escolha do inicial, batalha de treinador e cura no Centro passam pelo motor de scripts.
- **GameState v2**:
  - `saveVersion`, `playerName`, `rivalName`, `trainerId`, `money`, `badges` (bitmask), `dexSeen`/`dexOwned`, `playTimeSeconds`, `flags`, itens (com `pockets`), `boxes[12][20]` + `currentBox`, `options`, `lastCenter`, `hallOfFame`.
  - Compatibilidade: `box`, `healMap/X/Y` continuam funcionando como getters/setters.
- **Save v2**:
  - 3 slots, envelope `{savedAt, state}`, listagem de slots.
  - `FileSaveStorage` grava em arquivo temporário e faz `rename` (atômico); fallback para `SharedPreferences`.
  - Migração automática de `gpmon_save_v1`/`lumina_quest_save_v1` para o slot 0.
- **Máquina de estados**: `lib/game/app_state.dart` (`AppScreen`, `ScreenStack`) integrada ao `GameController`.
- **PlatformInfo**: removido `dart:io Platform` do controller; `lib/game/platform_info.dart` com implementação IO e fake para testes.
- **Testes**: `test/data_test.dart` (matriz 15×15, integridade de dados/mapas/scripts, round-trip v2, 3 slots, migração v1) + testes antigos atualizados. `flutter analyze` limpo e `flutter test` verde.

### Decisões

- `Data.load()`, `Maps.load()` e `Scripts.load()` são chamados uma única vez em `main()`; testes chamam em `setUpAll`.
- Mapas usam índices de tile 0–15 do `tiles.png` atual, com `firstgid: 0` no JSON. O parser valida contra `tilecount`.
- O rival escolhe o inicial forte contra o do jogador (`Data.rivalPickFor` agora usa a matriz de tipos).
- Saves v1 são migrados apenas para o slot 0; slots 1/2 começam vazios.
- `options` já inclui `textSpeed`, `battleAnimations`, `sound`, `touchControls`, `colorMode`, `classicMode`; a UI completa dessas opções fica para P5/P10.
- Comandos `shop`, `pc` e `dex` existem no motor, mas as telas ainda mostram um aviso provisório (P5/P10).
- `fadeOut`/`fadeIn` de script são no-op por enquanto; o fade de warp já funciona no mundo.

### Pendências (para as próximas fases)

- P2: o motor de batalha ainda usa as fórmulas antigas (a matriz de 15 tipos já está carregada, mas dano/captura/status serão reescritos).
- P3: animações de batalha ainda usam `Future.delayed`; migrar para timeline/Ticker.
- P5/P10: telas reais de loja, PC, GPDex, opções e seleção de 3 slots.
- P7: apenas 6 espécies/21 golpes; conteúdo em escala ainda não iniciado.
- Strings de UI ainda estão em vários arquivos; `strings_pt.json` existe, mas a centralização total fica para P5.
- Build Android não pôde ser testado neste ambiente porque `JAVA_HOME`/`java` não estão disponíveis. `flutter analyze` e `flutter test` passam.

### Como testar manualmente

1. `flutter pub get`
2. `flutter run` (Android ou desktop com suporte)
3. Novo jogo → deve aparecer o diálogo de intro (script `intro_home`).
4. Falar com a mãe, sair de casa, entrar no laboratório e escolher o inicial (script `npc_prof`).
5. Ir à Rota 1, andar na grama alta, batalhar e tentar capturar.
6. Derrotar Caio/rival/Líder (scripts + `battle`).
7. Voltar ao Centro, curar (script `npc_nurse`).
8. Salvar pelo menu, voltar ao título e usar CONTINUAR.
9. Ler as placas da vila e da Rota 1 (scripts de placa).
