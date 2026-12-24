# Auditoria de indexação e casts inseguros (Fase 0.4)

Gerado por `python3 tools/audit_unsafe_index.py`.

- Linhas verificadas em `lib/`: **37461**.
- Achados: **283** — seguros **187**, aceitos com motivo **96**, pendentes **0**.
- Regras: `.first/.last/.single/.reduce`, `Data.*[...]!` e `!` em `NpcDef`/`DialogRequest`, casts `as`, e indexação por cursor em listas de dados.

## Por regra

| Regra | Seguros | Aceitos | Pendentes |
|---|---:|---:|---:|
| `.first/.last/.single/.reduce` | 37 | 8 | 0 |
| `!` em Data./NpcDef/DialogRequest | 5 | 4 | 0 |
| casts `as` | 124 | 84 | 0 |
| índice por cursor | 21 | 0 | 0 |

## Exceções aceitas com justificativa

| Arquivo | Linha | Motivo | Trecho |
|---|---:|---|---|
| `lib/game/app_state.dart` | 30 | ScreenStack nasce com uma tela e pop() nunca remove a última | `AppScreen get top => _screens.last;` |
| `lib/game/audio/audio_backend.dart` | 145 | Stream onPlayerComplete emite um evento por reprodução; .first aguarda o fim | `await introPlayer.onPlayerComplete.first;` |
| `lib/game/audio/audio_backend.dart` | 244 | Stream onPlayerComplete emite um evento por reprodução; .first aguarda o fim | `await p.onPlayerComplete.first;` |
| `lib/game/audio/audio_manifest.dart` | 49 | cast anulável sobre campo opcional de mapa controlado | `final asset = (json['asset'] as String?) ?? '$id.ogg';` |
| `lib/game/audio/audio_manifest.dart` | 53 | cast anulável sobre campo opcional de mapa controlado | `kind: AudioKindX.fromId(json['kind'] as String?),` |
| `lib/game/audio/audio_manifest.dart` | 55 | cast anulável sobre campo opcional de mapa controlado | `intro: json['intro'] as String?,` |
| `lib/game/audio/audio_manifest.dart` | 56 | cast anulável sobre campo opcional de mapa controlado | `volume: (json['volume'] as num?)?.toDouble() ?? 1.0,` |
| `lib/game/audio/audio_manifest.dart` | 57 | cast anulável sobre campo opcional de mapa controlado | `priority: (json['priority'] as num?)?.toInt() ?? 0,` |
| `lib/game/audio/audio_manifest.dart` | 58 | cast anulável sobre campo opcional de mapa controlado | `channel: (json['channel'] as String?) ?? 'sfx',` |
| `lib/game/battle.dart` | 702 | cast anulável sobre campo opcional de mapa controlado | `final kind = item?.effect['kind'] as String? ?? 'heal';` |
| `lib/game/battle.dart` | 735 | cast anulável sobre campo opcional de mapa controlado | `final cures = (item?.effect['cures'] as List?)?.cast<String>() ??` |
| `lib/game/battle.dart` | 757 | cast anulável sobre campo opcional de mapa controlado | `final frac = (item?.effect['fraction'] as num?)?.toDouble() ?? 0.5;` |
| `lib/game/battle.dart` | 1713 | Transform copia ids de golpes existentes na própria batalha | `{'name': _label(side), 'move': Data.moves[copied]!.name}));` |
| `lib/game/battle.dart` | 2399 | learnset validado contra moves.json na carga dos dados | `final m = Data.moves[id]!;` |
| `lib/game/controller.dart` | 325 | cast anulável sobre campo opcional de mapa controlado | `normalizeBattleStyle(state.options['battleStyle'] as String?);` |
| `lib/game/controller.dart` | 3965 | cast anulável sobre campo opcional de mapa controlado | `(item.effect['cures'] as List?)?.cast<String>() ?? const <String>[];` |
| `lib/game/controller.dart` | 3978 | cast anulável sobre campo opcional de mapa controlado | `final frac = (item.effect['fraction'] as num?)?.toDouble() ?? 0.5;` |
| `lib/game/data/gen1_adapter.dart` | 264 | cast anulável sobre campo opcional de mapa controlado | `power: (entry['power'] as num?)?.toInt() ?? 0,` |
| `lib/game/data/gen1_adapter.dart` | 265 | cast anulável sobre campo opcional de mapa controlado | `accuracy: (entry['accuracy'] as num?)?.toInt() ?? 100,` |
| `lib/game/data/gen1_adapter.dart` | 266 | cast anulável sobre campo opcional de mapa controlado | `pp: (entry['pp'] as num?)?.toInt() ?? 1,` |
| `lib/game/data/gen1_adapter.dart` | 267 | cast anulável sobre campo opcional de mapa controlado | `priority: (entry['priority'] as num?)?.toInt() ?? 0,` |
| `lib/game/data/gen1_adapter.dart` | 269 | cast anulável sobre campo opcional de mapa controlado | `anim: (entry['anim'] as String?) ?? 'contact',` |
| `lib/game/data/gen1_adapter.dart` | 278 | cast anulável sobre campo opcional de mapa controlado | `highCrit: (entry['highCrit'] as bool?) ?? false,` |
| `lib/game/data/gen1_adapter.dart` | 345 | cast anulável sobre campo opcional de mapa controlado | `pocket: (entry['pocket'] as String?) ?? 'tms',` |
| `lib/game/data/gen1_adapter.dart` | 346 | cast anulável sobre campo opcional de mapa controlado | `price: (entry['price'] as num?)?.toInt() ?? 0,` |
| `lib/game/data/gen1_adapter.dart` | 485 | cast anulável sobre campo opcional de mapa controlado | `level: (evo['level'] as num?)?.toInt() ?? 0,` |
| `lib/game/data/gen1_adapter.dart` | 519 | cast anulável sobre campo opcional de mapa controlado | `atk: (stats['attack'] as num?)?.toInt() ?? 1,` |
| `lib/game/data/gen1_adapter.dart` | 520 | cast anulável sobre campo opcional de mapa controlado | `def: (stats['defense'] as num?)?.toInt() ?? 1,` |
| `lib/game/data/gen1_adapter.dart` | 521 | cast anulável sobre campo opcional de mapa controlado | `spd: (stats['speed'] as num?)?.toInt() ?? 1,` |
| `lib/game/data/gen1_adapter.dart` | 522 | cast anulável sobre campo opcional de mapa controlado | `special: (stats['special'] as num?)?.toInt() ?? 1,` |
| `lib/game/data/gen1_adapter.dart` | 523 | cast anulável sobre campo opcional de mapa controlado | `xpYield: (entry['baseExp'] as num?)?.toInt() ?? 1,` |
| `lib/game/data/gen1_adapter.dart` | 524 | cast anulável sobre campo opcional de mapa controlado | `captureRate: (entry['catchRate'] as num?)?.toInt() ?? 255,` |
| `lib/game/data/gen1_adapter.dart` | 526 | cast anulável sobre campo opcional de mapa controlado | `((entry['growthRate'] as String?) ?? 'MEDIUM_FAST').toLowerCase(),` |
| `lib/game/data/gen1_adapter.dart` | 531 | cast anulável sobre campo opcional de mapa controlado | `dex: (entry['dexNumber'] as num?)?.toInt() ?? 0,` |
| `lib/game/data/gen1_adapter.dart` | 534 | cast anulável sobre campo opcional de mapa controlado | `category: (dex['category'] as String?) ?? '',` |
| `lib/game/data/gen1_adapter.dart` | 737 | cast anulável sobre campo opcional de mapa controlado | `(sold['price'] as num?)?.toInt() ?? item.price,` |
| `lib/game/data/gen1_adapter.dart` | 743 | cast anulável sobre campo opcional de mapa controlado | `name: (entry['name'] as String?) ?? key,` |
| `lib/game/data/gen1_adapter.dart` | 844 | cast anulável sobre campo opcional de mapa controlado | `aiUses: (ai['uses'] as num?)?.toInt() ?? 0,` |
| `lib/game/data/gen1_adapter.dart` | 889 | cast anulável sobre campo opcional de mapa controlado | `sight: (entry['sight'] as num?)?.toInt() ?? 0,` |
| `lib/game/data/gen1_adapter.dart` | 916 | cast anulável sobre campo opcional de mapa controlado | `final classKey = (entry['class'] as String?)?.toLowerCase();` |
| `lib/game/data/gen1_adapter.dart` | 950 | cast anulável sobre campo opcional de mapa controlado | `mapId: (entry['mapId'] as String?) ?? _snake(map),` |
| `lib/game/data/gen1_adapter.dart` | 951 | cast anulável sobre campo opcional de mapa controlado | `x: (entry['x'] as num?)?.toInt() ?? 0,` |
| `lib/game/data/gen1_adapter.dart` | 952 | cast anulável sobre campo opcional de mapa controlado | `y: (entry['y'] as num?)?.toInt() ?? 0,` |
| `lib/game/data/gen1_adapter.dart` | 957 | cast anulável sobre campo opcional de mapa controlado | `trainerId: entry['id'] as String?,` |
| `lib/game/data/gen1_adapter.dart` | 959 | cast anulável sobre campo opcional de mapa controlado | `sight: (entry['sight'] as num?)?.toInt(),` |
| `lib/game/data/models.dart` | 305 | gen1_adapter rejeita espécie sem tipos na carga | `ElementType get type => types.first;` |
| `lib/game/field_moves.dart` | 19 | cada FieldMove tem conjunto constante não vazio de ids | `String get moveId => moveIds.first;` |
| `lib/game/models.dart` | 56 | id de golpe vem de learnsets/TMs do dataset Gen 1 validado na carga | `Move get move => Data.moves[id]!;` |
| `lib/game/models.dart` | 154 | Creature.create rejeita espécie desconhecida; dataset validado | `Species get species => Data.species[speciesId]!;` |
| `lib/game/world/fishing.dart` | 39 | fishing.json versionado garante slot na vara antiga (testes de dados) | `final slot = rod.slots.first;` |
| `lib/game/world/map_models.dart` | 358 | modelos de mapa carregados de Tiled JSON gerado e validado por gen1_maps_test | `blockX: (entry[2] as num).toInt(),` |
| `lib/game/world/map_models.dart` | 359 | modelos de mapa carregados de Tiled JSON gerado e validado por gen1_maps_test | `blockY: (entry[3] as num).toInt(),` |
| `lib/game/world/map_models.dart` | 420 | modelos de mapa carregados de Tiled JSON gerado e validado por gen1_maps_test | `int at(List e, int i) => (e[i] as num).toInt();` |
| `lib/game/world/map_models.dart` | 452 | modelos de mapa carregados de Tiled JSON gerado e validado por gen1_maps_test | `int at(List e, int i) => (e[i] as num).toInt();` |
| `lib/game/world/map_models.dart` | 486 | modelos de mapa carregados de Tiled JSON gerado e validado por gen1_maps_test | `int at(List e, int i) => (e[i] as num).toInt();` |
| `lib/game/world/tiled_loader.dart` | 79 | cast anulável sobre campo opcional de mapa controlado | `final width = (json['width'] as num?)?.toInt() ?? 0;` |
| `lib/game/world/tiled_loader.dart` | 80 | cast anulável sobre campo opcional de mapa controlado | `final height = (json['height'] as num?)?.toInt() ?? 0;` |
| `lib/game/world/tiled_loader.dart` | 192 | cast anulável sobre campo opcional de mapa controlado | `(props['toX'] as num?)?.toInt() ?? 0,` |
| `lib/game/world/tiled_loader.dart` | 193 | cast anulável sobre campo opcional de mapa controlado | `(props['toY'] as num?)?.toInt() ?? 0,` |
| `lib/game/world/tiled_loader.dart` | 216 | cast anulável sobre campo opcional de mapa controlado | `sight: (props['sight'] as num?)?.toInt() ?? 0,` |
| `lib/game/world/tiled_loader.dart` | 219 | cast anulável sobre campo opcional de mapa controlado | `starterIndex: (props['starterIndex'] as num?)?.toInt(),` |
| `lib/game/world/tiled_loader.dart` | 242 | cast anulável sobre campo opcional de mapa controlado | `count: (props['count'] as num?)?.toInt() ?? 1,` |
| `lib/game/world/tiled_loader.dart` | 256 | cast anulável sobre campo opcional de mapa controlado | `height: (o['height'] as num?)?.toInt() ?? 1,` |
| `lib/game/world/tiled_loader.dart` | 288 | cast anulável sobre campo opcional de mapa controlado | `wildMin: (mapProps['wildMin'] as num?)?.toInt() ?? 3,` |
| `lib/game/world/tiled_loader.dart` | 289 | cast anulável sobre campo opcional de mapa controlado | `wildMax: (mapProps['wildMax'] as num?)?.toInt() ?? 5,` |
| `lib/game/world/tiled_loader.dart` | 290 | cast anulável sobre campo opcional de mapa controlado | `encounterRate: (mapProps['encounterRate'] as num?)?.toInt() ?? 0,` |
| `lib/game/world_game.dart` | 2185 | cast anulável sobre campo opcional de mapa controlado | `_useTrashCan((hidden.arg as num?)?.toInt() ?? 0);` |
| `lib/ui/battle/battle_effects.dart` | 599 | wavy só é true quando wavyAtoms.isNotEmpty (checagem na mesma função) | `? (wavyAtoms.first.frames > 0 ? wavyAtoms.first.frames : frame.hold)` |
| `lib/ui/ending_overlay.dart` | 79 | cast anulável sobre campo opcional de mapa controlado | `final raw = (hall?['team'] as List?) ?? const [];` |
| `lib/ui/fx/atlas.dart` | 80 | FxSprite só é criado com frames >= 1; _frameRects nasce com um retângulo | `frames <= 0 ? _frameRects.first : _frameRects[frame % frames];` |
| `lib/ui/fx/atlas.dart` | 123 | cast anulável sobre campo opcional de mapa controlado | `final image = value['image'] as String?;` |
| `lib/ui/fx/gen1_battle_anim.dart` | 575 | lê animações geradas e validadas por gen1_battle_anims_test | `final type = (json['type'] as num).toInt();` |
| `lib/ui/fx/gen1_battle_anim.dart` | 623 | lê animações geradas e validadas por gen1_battle_anims_test | `subanim: (rawStep['subanim'] as num).toInt(),` |
| `lib/ui/fx/gen1_battle_anim.dart` | 624 | lê animações geradas e validadas por gen1_battle_anims_test | `tileset: (rawStep['tileset'] as num).toInt(),` |
| `lib/ui/fx/gen1_battle_anim.dart` | 625 | lê animações geradas e validadas por gen1_battle_anims_test | `delay: (rawStep['delay'] as num).toInt(),` |
| `lib/ui/fx/move_anims.dart` | 185 | cast anulável sobre campo opcional de mapa controlado | `final frames = (json['frames'] as num?)?.toInt() ?? 0;` |
| `lib/ui/fx/move_anims.dart` | 237 | cast anulável sobre campo opcional de mapa controlado | `sprite: atom['sprite'] as String?,` |
| `lib/ui/fx/move_anims.dart` | 239 | cast anulável sobre campo opcional de mapa controlado | `amount: (atom['amount'] as num?)?.toDouble() ?? 0,` |
| `lib/ui/fx/move_anims.dart` | 240 | cast anulável sobre campo opcional de mapa controlado | `frames: (atom['frames'] as num?)?.toInt() ?? 0,` |
| `lib/ui/fx/move_anims.dart` | 249 | cast anulável sobre campo opcional de mapa controlado | `color: (json['color'] as String?) ?? 'type',` |
| `lib/ui/fx/move_anims.dart` | 250 | cast anulável sobre campo opcional de mapa controlado | `path: _pathOf(json['path'] as String?),` |
| `lib/ui/fx/move_anims.dart` | 252 | cast anulável sobre campo opcional de mapa controlado | `projectiles: (json['projectiles'] as num?)?.toInt() ?? 1,` |
| `lib/ui/fx/move_anims.dart` | 253 | cast anulável sobre campo opcional de mapa controlado | `arc: (json['arc'] as num?)?.toDouble() ?? 16,` |
| `lib/ui/fx/move_anims.dart` | 254 | cast anulável sobre campo opcional de mapa controlado | `trail: (json['trail'] as num?)?.toInt() ?? 0,` |
| `lib/ui/fx/move_anims.dart` | 259 | cast anulável sobre campo opcional de mapa controlado | `impactCount: (json['impactCount'] as num?)?.toInt() ?? 4,` |
| `lib/ui/fx/red_font.dart` | 50 | cast anulável sobre campo opcional de mapa controlado | `cellW = (decoded['cellW'] as num?)?.toInt() ?? 8;` |
| `lib/ui/fx/red_font.dart` | 51 | cast anulável sobre campo opcional de mapa controlado | `cellH = (decoded['cellH'] as num?)?.toInt() ?? 8;` |
| `lib/ui/fx/red_font.dart` | 52 | cast anulável sobre campo opcional de mapa controlado | `lineHeight = (decoded['lineHeight'] as num?)?.toInt() ?? cellH;` |
| `lib/ui/fx/red_font.dart` | 54 | lê red_font.json gerado e validado por fx_atlas_test/red_font_test | `final glyphs = decoded['glyphs'] as Map<String, dynamic>? ?? const {};` |
| `lib/ui/fx/red_font.dart` | 56 | lê red_font.json gerado e validado por fx_atlas_test/red_font_test | `final m = value as Map<String, dynamic>;` |
| `lib/ui/fx/red_font.dart` | 58 | lê red_font.json gerado e validado por fx_atlas_test/red_font_test | `(m['x'] as num).toInt(),` |
| `lib/ui/fx/red_font.dart` | 59 | lê red_font.json gerado e validado por fx_atlas_test/red_font_test | `(m['y'] as num).toInt(),` |
| `lib/ui/fx/red_font.dart` | 60 | cast anulável sobre campo opcional de mapa controlado | `(m['w'] as num?)?.toInt() ?? cellW,` |
| `lib/ui/fx/red_font.dart` | 61 | cast anulável sobre campo opcional de mapa controlado | `(m['h'] as num?)?.toInt() ?? cellH,` |
| `lib/ui/fx/red_font.dart` | 62 | cast anulável sobre campo opcional de mapa controlado | `(m['advance'] as num?)?.toInt() ?? cellW,` |
| `lib/ui/fx/red_font.dart` | 66 | cast anulável sobre campo opcional de mapa controlado | `decoded['image'] as String? ?? 'assets/images/ui/font_red.png';` |
