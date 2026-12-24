# Fase 3 V4 — verde do mundo antes/depois

Como o "tudo verde" era medido e corrigido:

- **Causa raiz:** `tools/build_maps_from_pokered.py` invertia os tons ao ler os
  tilesets do Red (`pixel * 3 // 255`), enquanto as paletas de
  `tools/tile_classes.py` esperam `0 = mais claro` e `3 = mais escuro`. O chão
  grama ficava verde-escuro chapado e as árvores viravam bolhas claras.
- **Correção:** leitura `(255 - gray) * 3 // 255`; o atlas base e todos os
  tilesets variantes saem pelo mesmo gerador.
- **Paletas por mapa:** `tools/build_map_palettes.py` lê
  `constants/map_constants.asm` e reproduz `SetPal_Overworld` (pokered):
  cidades com paleta própria, rotas em `route`, `CEMETERY` em `graymon`,
  `CAVERN` em `cave`, interiores pelo grupo externo. Saída em
  `assets/data/gen1/map_palettes.json` (222 mapas) e 14 atlas
  `assets/images/tilesets/gen1_<paleta>.png`.
- **Modo VERDE:** o mundo troca para `gen1_dmg.png` (4 tons DMG exatos) e
  ignora a paleta colorida; UI, sprites, mundo e FX resolvem os quatro tons
  exatos de `GbTones` (D57), sem filtro global aproximado.
- **Orçamento de verde:** `assets/data/gen1/green_budget.json` guarda a
  medição e o teto (`ceil((medido + 0,05) × 100) / 100`) dos 25 mapas
  principais; `test/world_palette_test.dart` recalcula a métrica em Dart
  (HSV, matiz 60–180°, S>0,12, V>0,10) e falha se o mapa exceder o teto.
- **Contraste:** o mesmo teste perde/verifica luminância mínima entre os tons
  de cada classe do atlas (≥100 para campo/estrutura, ≥60 nas demais) e
  confere os 4 tons DMG do `gen1_dmg.png`.

Evidências visuais: `fase3_verde_antes_depois.png` (comparativo) e
`../galeria/fase3_mapas_paletas.png` (galeria por paleta).

| Mapa | Paleta | Antes | Depois | Teto |
|---|---|---:|---:|---:|
| `pallet_town` | `pallet` | 64.3% | 18.8% | 24% |
| `viridian_city` | `viridian` | 72.0% | 34.4% | 40% |
| `pewter_city` | `pewter` | 78.0% | 24.6% | 30% |
| `cerulean_city` | `cerulean` | 61.6% | 20.2% | 26% |
| `vermilion_city` | `vermilion` | 8.6% | 7.5% | 13% |
| `lavender_town` | `lavender` | 21.1% | 18.1% | 24% |
| `celadon_city` | `celadon` | 34.5% | 26.7% | 32% |
| `fuchsia_city` | `fuchsia` | 52.7% | 30.1% | 36% |
| `saffron_city` | `saffron` | 18.3% | 5.3% | 11% |
| `cinnabar_island` | `cinnabar` | 13.9% | 11.8% | 17% |
| `route_1` | `route` | 73.0% | 22.9% | 28% |
| `route_2` | `route` | 71.1% | 37.0% | 42% |
| `route_3` | `route` | 83.5% | 52.6% | 58% |
| `route_4` | `route` | 70.7% | 34.4% | 40% |
| `route_8` | `route` | 63.8% | 32.5% | 38% |
| `route_9` | `route` | 57.4% | 34.2% | 40% |
| `route_12` | `route` | 31.9% | 24.0% | 30% |
| `route_17` | `route` | 23.9% | 11.4% | 17% |
| `route_22` | `route` | 45.7% | 29.3% | 35% |
| `route_23` | `route` | 1.5% | 0.6% | 6% |
| `viridian_forest` | `route` | 100.0% | 52.2% | 58% |
| `mt_moon_1f` | `cave` | 0.0% | 0.0% | 5% |
| `rock_tunnel_1f` | `cave` | 0.0% | 0.0% | 5% |
| `pokemon_tower_1f` | `graymon` | 0.0% | 0.0% | 5% |
| `indigo_plateau` | `indigo` | 0.0% | 0.0% | 5% |

Controle visual: `pallet_town` caiu de 64,3% para 18,8%, `route_1` de 73,0%
para 22,9%, `viridian_forest` de 100% para 52,2%; os mapas de caverna/torre
já eram 0% de verde e agora usam `cave`/`graymon` em vez de tons invertidos.

Reprodução: `python3 tools/build_map_palettes.py --pokered /tmp/pokered`,
`python3 tools/render_map_evidence.py`, `flutter test test/world_palette_test.dart`.
