# Dependências da v1 — inventário para a Fase D

Data: 2026-12-17 · Branch: `red-replica` · Commit base: `b49f193` (Fase C)

Este inventário prova, antes da remoção, onde o conteúdo legado da v1 ainda é
referenciado. A fonte oficial do jogo é `assets/data/gen1/` mais os assets
compartilhados (`assets/data/audio_manifest.json`, `fx_atlas.json`,
`move_anims.json`, `pixel_font.json`, `strings_pt.json` e `strings_en.json`).

## Conteúdo v1 versionado antes da Fase D

| Grupo | Caminho | Volume |
|---|---|---:|
| Dados | `assets/data/{species,moves,items,trainers,encounters,shops,tms,types}.json` | 8 JSONs |
| Mapas | `assets/maps/*.json` (fora de `gen1/`) | 46 JSONs |
| Scripts | `assets/scripts/*.json` (fora de `gen1/`) | 100 JSONs |
| Criaturas | `assets/images/creatures/*.png` | 200 PNGs |
| Retratos | `assets/images/chars/*.png` | 8 PNGs |
| Áudio | `assets/audio/*.ogg` + `audio_manifest.json` | 443 OGGs / 404 entradas |
| Manifesto de áudio | entradas sem `source: pokered` | 109 (100 cries, 5 bgm, 4 jingles) |

Dependências nativas preservadas: `assets/maps/gen1/` (223 arquivos),
`assets/scripts/gen1/` (41 arquivos), `assets/images/chars/gen1/` (67 PNGs +
`manifest.json`), `assets/images/pokemon/` e `assets/data/gen1/`.

## Referências no runtime (`lib/`)

| Arquivo | Dependência v1 |
|---|---|
| `lib/game/data.dart` | `Data._isGen1`, `Data.load({gen1})`, `GameDataLoader` e `Data.isGen1`; `load()` ainda aponta para a v1 por padrão |
| `lib/game/data/loader.dart` | `GameDataLoader` e parsers dos 8 JSONs v1 |
| `lib/game/maps.dart` | `Maps.load()` usando `TiledMapLoader(base: 'assets/maps')` |
| `lib/game/world/tiled_loader.dart` | base padrão `assets/maps` |
| `lib/game/script/scripts.dart` | base padrão `assets/scripts` e bindings opcionais |
| `lib/game/preload.dart` | `chars/*.png` v1 em `worldSprites` |
| `lib/game/world_game.dart` | branches `Data.isGen1` (sprites, prêmios, ator) e carregamento de `chars/$n.png` |
| `lib/game/controller.dart` | branches `Data.isGen1` em estado inicial, Safari, NPCs, vending, prêmios e batalha |
| `lib/game/data/models.dart` | fallbacks `assets/images/creatures/*` quando `dex == 0` |
| `lib/ui/new_game_intro.dart` | retratos `assets/images/chars/*.png` (`prof`, `player`, `player_f`, `rival`) |
| `pubspec.yaml` | declara `assets/images/chars/`, `assets/images/creatures/`, `assets/maps/` e `assets/scripts/` v1 |

Chamadas de carregamento no boot (`lib/main.dart`) já usam `Data.loadGen1()`,
`Maps.loadGen1()` e `Scripts.loadGen1()`.

## Referências em ferramentas (`tools/`)

- `tools/generate_audio.py`: ainda contém geração v1 de cries/músicas/jingles e
  atualiza o manifesto compartilhado.
- `tools/render_cries.py`, `tools/render_music.py`, `tools/render_sfx.py`:
  geram o áudio nativo Gen 1 no mesmo manifesto; precisam continuar funcionando
  depois da limpeza.
- `tools/check_audio.py`: contagens esperadas ainda incluem v1
  (`cry 251`, `bgm 48`, `jingle 11`, `sfx 94`).
- `tools/check_assets.py`: allowlist de duplicados ainda cita criaturas v1.
- `tools/build_maps.py` e scripts auxiliares: referências textuais a
  `assets/maps/*.json` v1.

## Referências em testes (`test/`)

- **49 arquivos** chamam `Data.load()` (sem `gen1: true`) e por isso dependem
  do loader v1. Entre eles estão testes de dados/conteúdo v1
  (`data_test`, `league_data_test`, `area19*`, `content_t5_test`,
  `encounters_firered_test`, `campaign_balance_test`, `flow_test`,
  `map_warps_test`) e testes de engine/UI que só precisam dos dados Gen 1
  (`battle_engine_test`, `battle_*_test`, `world_*_test`, `widget_test` etc.).
- Testes com caminhos v1 explícitos: `test/script_engine_test.dart`,
  `test/tutorial_test.dart`, `test/flow_test.dart`,
  `test/world_map_golden_test.dart`, `test/creature_sprite_test.dart`,
  `test/preload_test.dart`, `test/audio_contract_test.dart` e
  `test/area19_t5_test.dart`.
- Testes já migrados para `Data.load(gen1: true)` em `test/trade_evolution_test.dart`
  e `test/gen1_loader_test.dart` servem de referência para a migração.

## Plano de retirada (Fase D)

1. Tornar `Data.load()`/`Maps.load()`/`Scripts.load()` exclusivamente Gen 1,
   remover `GameDataLoader`, branches `Data.isGen1` e bases v1.
2. Migrar `new_game_intro.dart` e `preload.dart` para `chars/gen1/`; remover
   fallbacks de criaturas v1 de `Species`.
3. Apagar JSONs/mapas/scripts/criaturas/retratos v1, limpar `pubspec.yaml` e
   remover 109 entradas v1 do manifesto de áudio (e os OGGs correspondentes).
4. Ajustar geradores/checadores (`generate_audio.py`, `check_audio.py`,
   `check_assets.py`, docs de paridade).
5. Migrar os 49 testes para a fonte Gen 1 ou remover apenas os que testam
   conteúdo v1, registrando as remoções no `CHANGELOG.md` e mantendo a suíte
   verde.
