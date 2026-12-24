# DADOS — origem e regeneração

Atualizado em 2026-12-22 · Responsável: DeepSeek (opencode)

## Fonte

Todos os JSON de `assets/data/gen1/` são **gerados** a partir do disassembly
`pret/pokered` por `tools/build_data_from_pokered.py`. Nunca editar os JSON à
mão: ajuste o gerador e regenere.

A Fase D aposentou os dados v1 (`assets/data/*.json`): o runtime, mapas e
scripts são exclusivamente Gen 1 e `Data.load()`, `Maps.load()` e
`Scripts.load()` leem apenas `assets/data/gen1/`, `assets/maps/gen1/` e
`assets/scripts/gen1/`.

## Arquivos gerados (Fase 2, P2-T2)

| Arquivo | Conteúdo | Origem no pokered |
|---|---|---|
| `species.json` | 151 espécies: nº da Pokédex, índice interno, tipos, base stats, catch rate, base exp, curva, learnset, TM/HM, evoluções, altura/peso/categoria e `dex.textPages` (texto original da Pokédex) | `data/pokemon/base_stats/*.asm`, `evos_moves.asm`, `dex_entries.asm`, `dex_text.asm`, `names.asm`, `dex_order.asm` |
| `moves.json` | 165 golpes: tipo, poder, precisão, PP, efeito (nome + `effectId`), categoria, prioridade, `highCrit`, `anim` (família visual derivada de tipo/categoria; nos golpes de status, subfamília derivada do efeito) e `effects` declarativos | `data/moves/moves.asm`, `data/moves/names.asm`, `constants/move_effect_constants.asm`, `data/battle/critical_hit_moves.asm` |
| `types.json` | 15 tipos + 82 matchups e categoria físico/especial | `constants/type_constants.asm`, `data/types/type_matchups.asm` |
| `items.json` | 83 itens (id, nome, preço, rotina `use`, categoria, bolso e efeito — esferas trazem `effect.ball`: poke/great/ultra/master/safari) + 55 máquinas (HM01–HM05, TM01–TM50, com `teach`) | `constants/item_constants.asm`, `data/items/names.asm`, `prices.asm`, `tm_prices.asm`, `engine/items/item_effects.asm` |
| `marts.json` | 16 lojas com estoque resolvido para item/máquina | `data/items/marts.asm` |
| `trainers.json` | 47 classes: nome, dinheiro base, parties, `moveChoiceMods` e `ai` (rotina + usos) | `data/trainers/parties.asm`, `names.asm`, `pic_pointers_money.asm`, `move_choices.asm`, `ai_pointers.asm` |
| `trainer_dialogue.json` | 322 falas antes/fim/depois por evento de treinador | `scripts/*.asm`, `text/*.asm`, `data/pokemon/dex_text.asm` |
| `trainer_instances.json` | 340 treinadores de mapa: posição, sprite, classe, `wTrainerNo`, evento e falas; 8 objetos de rival com classes/parties explícitas e IDs dos dois rivais da Rota 22 | `data/maps/objects/*.asm`, `scripts/*.asm`, `data/trainers/parties.asm` |
| `wild.json` | 58 áreas: grama/água, taxa e 10 slots | `data/wild/grass_water.asm`, `data/wild/maps/*.asm` |
| `starters.json` | os 3 iniciais na ordem das Poké Bolas do laboratório | `constants/pokemon_constants.asm` (`STARTER1..3`), `scripts/OaksLab.asm` |
| `text_pt.json` / `items_pt.json` | tradução pt-BR das falas, Pokédex, golpes, classes e itens | `pokeazul-ptbr` (`--ptbr`) |
| `map_tileset.json` | manifesto dos mapas gerados (dimensões, tileset, conexões e contagem de tiles por classe semântica) usado pelo `--check` | `tools/build_maps_from_pokered.py` |
| `species_colors.json` | 151 paletas de 4 tons (0 claro → 3 escuro), fonte `sgb`/`custom`, paleta shiny derivada e paletas nomeadas | `data/sgb/sgb_palettes.asm`, `data/pokemon/palettes.asm` + overrides em `tools/generate_palettes.py` |
| `trainer_colors.json` | 47 paletas manuais de retrato de treinador (o Red não tem tabela própria) | `tools/generate_palettes.py` (mapeamento manual por classe) |
| `map_palettes.json` | paleta SGB/Town Map de cada um dos 25 mapas principais e atlas `gen1_<paleta>.png` correspondente | `tools/build_map_palettes.py` (`SetPal_Overworld`/`sgb_palettes.asm`) |
| `green_budget.json` | teto de pixels verdes (`maxGreen`) para cada um dos 25 mapas principais; tolerância `0.05` | `tools/build_map_palettes.py`; validado por `tools/audit_green.py` |

## Mapas gerados (P2-T2b)

`tools/build_maps_from_pokered.py --pokered /tmp/pokered` recria **222 mapas**
em `assets/maps/gen1/` (+ `index.json`) e o atlas
`assets/images/tilesets/gen1.png` (869 tiles, 64 colunas, 16 px), além de
`map_tileset.json`. O schema é o mesmo do loader Tiled (`ground`, `collision`,
`above`, `shadow`, `objects`) e cada mapa carrega `tilesetImage`,
`tilesetColumns` e `tilesetTileSize`. Warps/conexões, placas, NPCs, itens,
treinadores e áreas selvagens vêm do Red; itens `TM_*`/`HM_*` são resolvidos
para `tmNN`/`hmNN`. Os 12 encontros estáticos (Voltorb/Electrode/Zapdos,
Mewtwo, Articuno, Moltres) saem como NPC com `staticSpecies`/`staticLevel`.
Clerks de loja viram `role: shop` + `shopId` (14 NPCs) e `SPRITE_NURSE` vira
`role: nurse` (13). Com `--ptbr`, NPCs/placas usam os textos traduzidos de
`pokeazul-ptbr` (acentos decodificados); `--check` compara os 223 arquivos e o
atlas byte a byte.

## Adaptador de runtime

`lib/game/data/gen1_adapter.dart` lê os JSON crus (sem alterá-los) e monta os
tipos do runtime:

- ids em `snake_case` (`pikachu`, `ember`, `thunder_stone`, `tm01`);
- tabela de tipos com fatores 2/1/0.5/0 (o asm usa 20/10/5/0);
- espécies com stats planos, tipos minúsculos, as 6 curvas de `Growth` e
  evoluções `level`/`stone`/`trade` apontando para slugs;
- altura em metros e peso em kg a partir de `dex.heightFeet/Inches` e
  `weightTenthsLb`;
- itens e máquinas com `effect` no formato do runtime;
- encontros por área (grama e `_water`) com os pesos 51/39/25/13/11/3 de
  `data/wild/probabilities.asm` e níveis fixos por slot;
- lojas de `marts.json` com preços de `items.json` (TMs do asm resolvidas pelo
  id numérico) e as 55 máquinas como `TmDef`;
- trocas de NPC em `trades.json` e as 3 bancas de prêmios do Cassino em
  `prizes.json` (espécies/níveis e TMs do Red, ligados aos `textId` das placas);
- classes de `trainers.json` (`Gen1TrainerClass`: parties em slug ordenadas pelo
  `wTrainerNo`, `moveChoiceMods` e IA) e os 322 eventos de
  `trainer_dialogue.json` (`Gen1TrainerEvent`, páginas unidas por `\n`);
- os 340 treinadores de `trainer_instances.json` (`Gen1TrainerInstance`:
  mapa/posição/sprite, classe e party 1-based, evento e falas quando usam
  `TrainerHeader`; os 30 especiais — líderes e rivais — ficam com evento nulo;
  os rivais aceitam `trainerId` explícito, como os dois objetos da Rota 22).

O adaptador valida learnsets, alvos de evolução, itens de pedra, espécies das
parties, a IA dos treinadores e a ligação classe/party/evento de cada instância.

`lib/game/data/gen1_loader.dart` usa o adaptador + `text_pt.json`/`items_pt.json`
+ `starters.json` para montar um `GameData` completo, com os 340 `TrainerDef`
chaveados pelo id do objeto de mapa (`event_beat_*` nos regulares,
`trainer_<mapa>_<x>_<y>` nos especiais e o ID explícito dos dois rivais da Rota
22). Classes `RIVAL1/2/3` ganham `rivalTeams` por inicial do jogador, com
`teamFor(starter)` escolhendo a variante que vence o inicial escolhido. `Data.load()` e `Data.loadGen1()`
selecionam essa fonte; o app (`main.dart`) sobe em `reds_house_2f` e a v1 foi
removida na Fase D.

Os scripts têm uma fonte real: `tools/build_scripts_from_pokered.py` gera 24
scripts automáticos traduzidos e 53 scripts de campanha (77 no total) em
`assets/scripts/gen1/` e o mapa `textId` → script em
`assets/data/gen1/script_bindings.json`; o runtime os carrega com
`Scripts.load()` e os usa quando o `textId` do NPC ou da placa tem efeito.
O Avaliador de Apelidos (`TEXT_NAMERATERSHOUSE_NAME_RATER`) é evento de
runtime em `GameController._interactNameRater` + `NameRaterOverlay`, com
`Creature.otName`/`otId` opcionais para distinguir POKéMON recebidos em troca.

## Pendências conhecidas

| Item | Estado |
|---|---|
| Scripts Gen 1 restantes | 145 scripts e 145 vínculos (1002 comandos em 30 tipos; 1210 entradas de cobertura) em `assets/scripts/gen1/` e `script_bindings.json`; trocas de NPC em `trades.json`, prêmios do Cassino em `prizes.json`. Eventos de história e chamadas customizadas restantes seguem o tradutor conservador. |

A tradução pt-BR já está em `text_pt.json` (322 falas, 151 textos de Pokédex,
nomes de golpes e classes) e `items_pt.json` (nomes/descrições dos 83 itens).

## Schema e validação

- IDs contíguos: espécies 1–151, golpes 1–165, itens 1–83, máquinas 196–250,
  treinadores 1–47.
- Referências cruzadas válidas: tipo→golpe, golpe→learnset/TM, evolução→espécie/
  item, party/selvagem→espécie.
- `meta.source = pret/pokered` e `meta.formatVersion = 1` em cada arquivo.
- Saída determinística (sem timestamp): `--check` compara byte a byte.
- **Versão:** quando o asm tem `IF DEF(_RED)`/`IF DEF(_BLUE)`, o gerador usa a
  variante do **Pokémon Red** (ex.: slots de `Route2`/`Route22`).

## Reprodução e CI

```bash
python3 tools/build_data_from_pokered.py --pokered /tmp/pokered
python3 tools/build_maps_from_pokered.py --pokered /tmp/pokered --ptbr /tmp/pokeazul-ptbr
python3 tools/verify_parity.py --pokered /tmp/pokered
flutter test test/gen1_data_test.dart test/gen1_maps_test.dart test/parity_test.dart
```

O checkout do pokered fica **fora** do repositório (ou em `assets_src/`, que é
gitignored). `verify_parity.py` regenera e compara, além de checar as
invariantes; `test/gen1_data_test.dart` valida o schema e a paridade com
`lib/core/` (tabela de tipos e curvas de exp).
