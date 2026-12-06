# GPMON — Progresso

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
