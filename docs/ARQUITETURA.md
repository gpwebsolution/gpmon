# ARQUITETURA-ALVO

Atualizado em 2026-12-11 · Responsável: DeepSeek (opencode)

## Princípios

1. **Red estrito:** um único ruleset (Gen 1). Sem flags `gen3`.
2. **Dados antes de código:** conteúdo em JSON gerado por `tools/`, carregado
   por uma fachada `Data`.
3. **Camadas:** regras puras (sem Flutter) → modelos/loaders → estado de jogo →
   mundo (Flame) → UI (overlays).
4. **Determinismo:** todo RNG atrás de `GameRng` com seed.
5. **Assets reais e reproduzíveis:** `assets_src/` (fora do APK) → `tools/` →
   `assets/` canônico.
6. **Sem arquivo-deus:** nenhum `.dart` em `lib/` acima de ~600 linhas ao final
   (exceções documentadas). Dividir por responsabilidade.

## Estrutura-alvo

```
lib/
  app/        bootstrap, rotas, tema, crash handler, lifecycle
  core/       rng, stats_gen1, damage_gen1, capture_gen1, exp_gen1,
              status, type_chart, move_effects/*, trainer_ai   (Dart puro)
  data/       models/*, loaders/*, data.dart (fachada)
  game/       game_state, save/*, party, pc_boxes, bag, pokedex,
              events (flags do Red), script/*, controller/*
  world/      world_game, map_loader, tilemap, player, npc, warps,
              ledges, grass, surf, bike, trainer_sight, camera, animated_tiles
  battle/     battle_engine, battle_view/*, battle_anim/*, battle_text
  ui/         gb_font, gb_palette, text_box, menus/*, start_menu,
              pokedex_ui, party_ui, bag_ui, shop_ui, pc_ui, title_screen,
              intro_oak, name_entry, options_ui, hall_of_fame, credits,
              touch_controls
  audio/      audio_service, bgm_player, sfx_player, cry_synth, mixer
```

`assets/` final contém **somente o usado**: `images/pokemon/front|back`,
`images/trainers`, `images/overworld`, `images/tilesets`, `images/ui`,
`images/items`, `images/brand`; `data/`, `maps/`, `audio/`, `fonts/`.

## Migração a partir do código herdado

| Hoje (v1) | Alvo (v2) |
|---|---|
| `lib/game/battle.dart` (1377 l.) | `core/*_gen1.dart` + `battle/engine.dart` + `battle/trainer_ai.dart` |
| `lib/game/models.dart` (1048 l.) | `data/models/{species,move,item,trainer}.dart` + `game/*` |
| `lib/game/controller.dart` (1247 l.) | controllers por feature em `game/controller/` |
| `lib/game/world_game.dart` (1078 l.) | `world/*.dart` |
| `lib/ui/pause_overlay.dart` (962 l.) | `ui/menus/*.dart` |
| `lib/game/ruleset.dart` (Gen1+Gen3) | só `core/` Gen 1; Gen 3 removido |
| `assets/images/creatures/` (100) | `assets/images/pokemon/front|back/001..151` |

Regra: cada divisão entra com testes verdes; nada de "big bang".

## Responsividade

Tela lógica **fixa 160×144**. Escala inteira com letterbox/pillarbox; opção
"preencher" usa escala fracionária **somente** com `FilterQuality.none`.
Retrato: jogo em cima, deck de controles embaixo. Paisagem: jogo central,
D-Pad à esquerda, A/B à direita. Respeitar `SafeArea`, notch e teclado virtual.

## Desempenho/memória

- Pré-carga **seletiva** (allowlist de UI; sprites de batalha/mapa sob demanda).
- Cache **LRU** para sprites de Pokémon (ex.: 24 imagens).
- `RepaintBoundary` por camada; `ValueNotifier` para HP/setas; nada de
  `setState` em loop de animação.
- PNG em 4 tons otimizado (alvo APK por ABI ≤ 25 MB).

## Erros

Proibido `catch (_) {}` silencioso: todo erro vai para `crash_log.dart`
(nível warning) com contexto, ou é tratado explicitamente.
