# ARTE — pipeline e inventário

Atualizado em 2026-12-23 · Responsável: DeepSeek (opencode)

## Regra de ouro

Arte final vem do Pokémon Red (`pret/pokered`), em 4 tons, alpha binário
(0/255), `FilterQuality.none` e escala inteira. Scripts apenas importam,
recoloram ou organizam assets; não inventam sprites de criaturas/mapas.
A marca GPMON é a única identidade própria do app.

## Pipeline

- `tools/import_assets.py --pokered`: importa sprites de frente 56×56, costas
  32×32 (exibidas em 64×64), ícones 16×16, retratos 56×56, UI nativa de
  título/splash/intro/créditos/ficha/troca/caça-níqueis/Town Map, emotes e
  sprites de overworld; gera manifestos de origem.
- `tools/generate_palettes.py`: gera paletas de 4 tons das 151 espécies a partir
  de `sgb_palettes.asm`/`palettes.asm` e 47 classes de treinador.
- `tools/build_maps_from_pokered.py` + `tile_classes.py` +
  `build_map_palettes.py`: geram os 222 mapas, o atlas de tiles e 14 variantes
  `gen1_<paleta>.png` conforme `SetPal_Overworld`; `gen1_dmg.png` é o atlas DMG.
- `tools/generate_battle_fx.py` e `generate_battle_fx.py`: atlas/partículas de
  golpes, HUD neutro e animações compiladas do Red.
- `tools/build_red_font.py --pokered`: atlas 8×8 da fonte do Red + acentos PT-BR
  em `assets/images/ui/font_red.png` e `assets/data/font_red.json` (173 glifos).
- `tools/generate_brand.py`: derivados da marca GPMON e ícone do app.
- `tools/render_*` e `tools/render_map_evidence.py`: galerias/evidências em
  `docs/galeria/` e `docs/evidencia/`; não entram no bundle.

## Inventário atual

| Conjunto | Conteúdo | Formato |
|---|---|---|
| `pokemon/front` | 151 sprites do Red | 56×56 PNG, 4 tons |
| `pokemon/back` | 151 sprites do Red | 32×32 PNG, 4 tons |
| `pokemon/icons` | 151 ícones de menu | 16×16 PNG, 4 tons |
| `trainers` | 47 retratos de classe | 56×56 PNG, 4 tons |
| `items` | ícones de itens/máquinas | 16×16 PNG; aliases em `Item` |
| `tilesets` | atlas `gen1.png`, 14 paletas `gen1_<paleta>.png`, `gen1_dmg.png` | PNG por mapa |
| `ui` | fonte, logo, título, intro, créditos, ficha, troca, Town Map, caça-níqueis | PNG/manifestos |
| `overworld` | jogador, bicicleta, surf, pesca, sombra, fumaça, emotes | PNG |
| `fx` | animações compiladas de golpes/captura/transições | PNG + JSON |
| `audio` | 151 gritos, 46 músicas, 94 SFX e jingles | OGG/JSON |

## Cores e modos

- **COR / SUPER GAME BOY (SGB):** `PaletteImage`/`PaletteImageCache` trocam
  exatamente os 4 tons DMG por paleta de espécie/treinador; o mundo usa a paleta
  SGB do mapa. `test/audit_green_test.dart` e `tools/audit_green.py` limitam
  verde por engano em mapas, telas e goldens COR.
- **VERDE / GAME BOY (GB):** tons exatos de `GbTones` em UI/textos, sprites,
  mundo e FX; `PaletteImage`/`ModeImage` e `PaletteService.resolveColor`
  convertem para os quatro tons DMG sem filtro global aproximado, e os PNGs DMG
  originais preservam exatamente a mesma paleta.
- **Fonte:** `RedText`/`RedFont` são a única fonte bitmap do jogo, inclusive na
  batalha; `PixelifySans` fica só como fallback fora do jogo (testes sem atlas e
  tela de crash).
- **Remoções relevantes:** 16 ícones de itens órfãos e o gerador
  `generate_berries.py` saíram na Etapa 1; sprites dinâmicos, aliases de itens e
  arquivos usados por testes/overrides foram preservados.

## Regras de validação

- `python3 tools/check_assets.py`: referências, órfãos, alpha binário, limites
  de cores e duplicatas intencionais.
- `python3 tools/audit_green.py`: classificação DMG-only e orçamento de verde.
- `python3 tools/audit_scope.py`: garante runtime Red-only sem arte/conteúdo de
  outras gerações.
- `flutter test test/pokemon_assets_test.dart test/item_icons_test.dart
  test/trainer_assets_test.dart test/red_font_test.dart
  test/phase5_ui_test.dart`: contratos de dimensões, fontes e manifests.
