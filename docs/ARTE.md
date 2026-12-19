# ARTE — pipeline e inventário

Atualizado em 2026-12-19 · Responsável: DeepSeek (opencode)

## Regra de ouro

Nada de arte gerada por script como asset final. Os sprites vêm do Red, em
4 tons, com alpha binário (0/255), renderizados com `FilterQuality.none` e
escala inteira. A antiga pasta `assets/images/creatures/` (100 criaturas
inventadas) será **removida**.

## Pipeline (`tools/import_assets.py`, iniciado)

1. Lê `assets_src/pokemon_front/` (RB nativo 56×56) e `assets_src/pokemon_back/`
   (32×32). Se ausentes, usa o fallback embutido no próprio
   `tools/import_assets.py` sobre `assets_src/pokemon_raw/` (miniaturas RG).
2. Corta margem transparente, estima o fator de escala, reduz com
   **vizinho-mais-próximo** para 56×56 (frente) e 32×32 (costas).
3. Quantiza a **exatamente 4 tons** (paleta DMG) e zera semitransparência.
4. Valida com `tools/check_assets.py` (≤4 cores opacas, alpha 0/255, dimensões
   múltiplas de 8).
5. Grava `assets/images/pokemon/front/001.png … 151.png` e
   `back/001.png … 151.png` (ID = número da Pokédex).
6. Gera `docs/galeria/front.png` e `back.png` com os 151 frente/costas para
   conferência humana e `assets/images/pokemon/manifest.json` com a origem.

Implementado em 2026-12-12: 151 frentes e costas nativas geradas pelo modo
`--pokered`; o manifesto e o teste `test/pokemon_assets_test.dart` garantem os
tamanhos.

Na F41 (2026-12-15) o importador passou a gerar também **151 ícones 16×16** em
`assets/images/pokemon/icons/` a partir de `data/icon_pointers.asm` e
`data/pokemon/menu_icons.asm`: 10 formas compartilhadas do Red (9 simétricas
com metade esquerda + XFLIP e o fóssil/helix assimétrico), com transparência,
paleta DMG, `iconShape` no manifesto e galeria `docs/galeria/icons.png`.

## Cores e paletas

- Modos em OPÇÃO → PALETA: **COR (GBC)** e **VERDE (DMG)**. No modo VERDE os
  sprites usam o PNG DMG original sem recolorir; o filtro global da UI mantém
  a aproximação verde dos elementos de interface.
- **Fase A:** `tools/generate_palettes.py` gera
  `assets/data/gen1/species_colors.json` a partir de
  `data/sgb/sgb_palettes.asm` + `data/pokemon/palettes.asm` (151 espécies,
  paleta de 4 tons com luminância decrescente, shiny derivado e 3 overrides
  `custom`: Eevee, Jynx e Mewtwo) e `assets/data/gen1/trainer_colors.json`
  (47 classes com paleta manual, pois o Red não tem tabela por treinador).
- No modo COR, `PaletteImageCache`/`PaletteImage` (`lib/ui/fx/palette_image.dart`)
  decodificam cada PNG DMG uma vez e trocam exatamente os 4 tons da paleta,
  com cache por `asset + paleta`. A paleta é aplicada em batalha, troca,
  captura, evolução, GPDex, time, resumo, PC, Hall da Fama e retratos/VS.
- Evidências antes/depois em `docs/evidencia/paleta_antes_depois.png` (e uma
  por espécie icônica); galerias em `docs/galeria/paletas_pokemon.png` e
  `docs/galeria/paletas_treinadores.png`, geradas por
  `tools/render_palette_evidence.py`.
- **Fase B:** `tools/tile_classes.py` classifica todos os 869 tiles do atlas em
  classes semânticas (grama, grama alta, água, árvore, flor, caminho, calçada,
  ponte, telhado, parede, janela, porta, placa, cerca, piso, carpete, máquina,
  rocha, caverna, metal, ginásio etc.), cada uma com paleta de 4 tons em ordem
  decrescente de luminância. O `build_maps_from_pokered.py` colore o atlas pelo
  índice do tile (tabela determinística) com fallback por tileset/pixels para
  que nenhum tile fique sem classe; `map_tileset.json` registra a contagem por
  classe. `tools/colorize_gen1_tileset.py` virou auditoria das cores permitidas.
  O atlas resultante tem **122 cores** (31 paletas de classe), contraste alto e
  o mundo mantém água, flores, grama alta, degraus, placas e portas animados no
  runtime. 25 mapas principais foram renderizados em
  `docs/galeria/mapas_<mapa>.png` por `tools/render_map_evidence.py`; modo GB
  continua usando o mesmo atlas através do mapeamento verde em runtime.
- **Fase 3 V4 (paletas do mundo):** o gerador lê os tons na ordem correta
  (`0 = mais claro .. 3 = mais escuro`), `tools/tile_classes.py` usa bases
  claras/quentes com detalhe semântico e `tools/build_map_palettes.py` gera
  14 variantes `assets/images/tilesets/gen1_<paleta>.png` (paleta SGB de cada
  mapa em `assets/data/gen1/map_palettes.json`), além de `gen1_dmg.png` para o
  modo VERDE e `assets/data/gen1/green_budget.json` (teto de verde dos 25
  mapas principais). O runtime escolhe o atlas em `lib/game/map_palettes.dart`
  sem alterar `MapDef.tilesetImage`. Evidências em
  `docs/evidencia/verde_antes_depois.md` e
  `docs/evidencia/fase3_verde_antes_depois.png`; galeria em
  `docs/galeria/fase3_mapas_paletas.png`.
- **Fase 4 V4 (batalha clássica):** `tools/generate_assets.py` removeu os 12
  fundos/plataformas temáticos (`grass/water/cave/gym`) e passou a gerar
  `assets/images/battle_bg_classic.png` (160×144),
  `battle_bg_classic_tall.png` (160×224) e `battle_platform_classic.png`
  (56×12) em creme claro `#FFF8E8` e plataforma neutra. `battle_viewport.dart`
  e `preload.dart` usam sempre esses assets (sem variação por bioma, D27).
  `tools/generate_battle_fx.py` recoloriu o HUD e ícones de status para tons
  neutros (contorno `#201C18`, fundo `#FFF8E8`, trilha `#E8DFC8`), a paleta
  global `Gb.*` ficou neutra (`bg #FFF8E8`, `ink #1E1B18`, `mid #6E655A`,
  `shade #F0E4CC`) e `TrainerVs`/`battle_menu`/`battle_team`/transições não
  usam mais verdes. `test/battle_goldens_test.dart` cobre selvagem, treinador,
  líder, campeão, captura, evolução e Pokédex em COR e VERDE, com orçamento de
  verde `<25%` na batalha COR de Charmander × Pidgey. Evidências em
  `docs/evidencia/fase4_batalha_antes_depois.png`,
  `fase4_ui_antes_depois.png` e `docs/evidencia/fase4_batalha.md`; galeria em
  `docs/galeria/fase4_batalha.png` (`tools/render_phase4_evidence.py`).
- **Fase 5 V4 (paletas SGB e auditoria de NPCs):** `lib/ui/fx/phase5_palettes.dart`
  foi conferido contra `data/sgb/sgb_palettes.asm` do Red: `title`/`titleBlue`
  (`PAL_LOGO1` por versão), `gameFreak` (`PAL_GAMEFREAK`), `mew`
  (`PAL_MEWMON`), `redMon`, `blueMon`, `badge`, `yellowMon`, `purpleMon` e as
  paletas `slotsBlue2/3/4` de `PAL_SLOTS2/3/4` da versão Azul. Slots usam
  sempre `slots1` no fundo e `slots2/3/4` do Red ou do Blue nos três rolos;
  título usa `mew` no jogador/copyright e `LOGO1` na etiqueta de versão;
  ficha do treinador usa `mew` nas molduras e as paletas de insígnia do
  `BlkPacket_TrainerCard` (`mew`/`badge`/`yellowMon`/`redMon`); troca usa
  `mew` nos Game Boys/cabo/bolhas/bola e a paleta da espécie nos monstrinhos;
  intro usa a paleta da espécie em Nidorino/Gengar/Jigglypuff.
  `tools/audit_npcs.py` audita os 67 sprites de `assets/images/chars/gen1/`
  (66 usados por 815 NPCs em 200 mapas, 140 repetições do mesmo sprite na
  mesma sala, tons fixos `#181818/#885030/#F8D8A8` como no Red) e gera
  `docs/evidencia/npcs.md`; o jogador é conferido em
  `docs/evidencia/jogador.png` (DMG x COR com `PAL_REDMON`), NPCs em
  `fase5_npcs.png` e as telas em `fase5_telas.png`. Goldens em
  `test/goldens/phase5/` (`test/phase5_v4_goldens_test.dart`) e paletas em
  `test/phase5_v4_palettes_test.dart`; galeria `docs/galeria/fase_c_ui.png`
  regenerada com as telas da Fase 5.
- **Fase 6 V4 (auditoria de verde e paletas DMG):** `tools/audit_green.py`
  mede a taxa de verde (mesma métrica de `build_map_palettes.py`) em todas as
  imagens de `docs/galeria/` e `test/goldens/`, confronta os 25 mapas com
  `green_budget.json` e aplica teto de 25% às demais imagens COR; exceções
  documentadas são o modo VERDE (`*_verde.png`), o Town Map nativo
  (`town_map_cor.png`, paleta `PAL_TOWNMAP`), os catálogos DMG
  (`front/back/trainers.png`) e a evidência histórica `fase2_raros.png`.
  O relatório fica em `docs/evidencia/audit_green.md` e roda no CI. São
  classificados 558 PNGs DMG-only: `pokemon` 453, `trainers` 47, `ui` 35 (após
  remover os três `slots_*_1.png` não usados), `overworld` 20, `fx_anim` 2 e a
  exceção estática `tilesets/gen1_dmg.png`; 557 são recoloridos em runtime.
  `gen1_move_anim_0/1` ganham variante COR neutra por `recolorDmgRgba`
  (`corPalette`), mantendo o PNG DMG no VERDE; `Gen1AnimPainter` e as
  partículas recebem o modo de cor, e o retrato de `TrainerVsBar` usa
  `PaletteImage`. O lint do script rejeita `Image.asset`/`PixelImage` de
  Pokémon/treinador sem `palette:`. Removidos também 48 goldens legados sem
  referência em `test/goldens/maps/`.
- **Fase C:** `tools/generate_assets.py` redesenha os itens de bolsa/mochila
  em 16×16 (4 tons, alpha binário), incluindo Poké/Great/Ultra/Master Ball e
  poções/repéis/pedras, e gera `assets/images/title_bg.png`;
  `tools/generate_battle_fx.py` regenera HUD, barra de HP, ícones de status,
  partículas, `world_anim.png` (sombra em dithering) e as esferas de golpe
  8×8/ícones 16×16 (`sphere_poke`, `sphere_safari`, `sphere_ultra`,
  `sphere_master` e efeitos drop/ember/gale/leaf/volt) com `fx_atlas.json`.
  `tools/check_assets.py` removeu a allowlist legada de alpha parcial; restam
  apenas 28 avisos de duplicados intencionais. `tools/render_phase_c_evidence.py`
  gera as comparações antes/depois e a galeria `docs/galeria/fase_c_ui.png`.
- **Fase 5 (red-replica):** `tools/import_assets.py --pokered` importa os
  gráficos nativos do Red para `assets/images/ui/` (título, splash, intro,
  créditos, Town Map 160×144 de `town_map.rle`, ficha do treinador,
  caça-níqueis, troca/Game Boys/cabo, emotes, moldura) e
  `assets/images/overworld/` (jogador, bicicleta, surf, pesca, sombra, fumaça,
  spinners, transição de batalha, máquina de cura e Pokédex). O runtime usa
  `PaletteImage` (largura×altura), `NativeSheetImage` e `Phase5Palettes` no
  modo COR, mantendo o PNG DMG no modo VERDE.

## Outros conjuntos

- **Personagens:** jogador (Red), NPCs, bicicleta, surf, pesca — 16×16,
  4 direções × 3 poses.
- **Treinadores:** retratos de batalha 56×56.
- **Itens:** ícones 16×16 de bolsa/mochila com alpha binário; Pokébolas
  redesenhadas Poké, Great, Ultra, Master e Safari (as esferas de efeito de
  golpe ficam em `assets/images/fx/sphere_*`).
- **Efeitos de UI/batalha:** HUD colorido, barra de HP, ícones de status
  (PAR/BRN/PSN/SLP/FRZ), partículas, Pokébolas de captura e esferas de golpe;
  no modo COR usam as cores da paleta e no VERDE o PNG DMG original.
- **Título/GPDex:** título Gen 1 destaca Pikachu (dex 25) com `PaletteImage`;
  GPDex, time e resumo exibem `TypeBadge` com os tipos da espécie.
- **Tilesets/blocksets** reais (Overworld, Cave, Forest, Gym, Interior,
  House, Mart, Pokécenter, Ship, Lab, Facility, Plateau, Lobby, Mansion,
  Cemetery, Underground), com água/flor animadas.
- **UI:** molduras de caixa/menu, barra de HP, ícones de status (PAR/BRN/PSN/
  SLP/FRZ), cursor ▶, seta ▼.
- **Fonte:** atlas de glifos 8×8 (18 colunas × 2 linhas), com á à â ã é ê í ó
  ô õ ú ç desenhados no mesmo estilo.

## Logo GPMON

`brand/gpmon.png` (1536×1024) é intocável. Derivados (ícone) só via
`tools/generate_brand.py` (LANCZOS, alpha preservado), sempre do original.

## Splash (espera)

A tela de espera (`BootSplash` e o launch screen do Android) **não** usa a
logo: mostra uma **Pokébola** no estilo do Red. A arte é desenhada em grade
32×32 e ampliada com vizinho-mais-próximo por `tools/make_pokeball.py`, que
gera `assets/images/pokeball.png` (512×512) e os `splash_logo.png` de cada
densidade Android (200/300/400/600/800 px). Metade vermelha, metade branca,
contorno/faixa pretos e botão central branco, como no sprite do jogo.

---

## Inventário da Fase 0 (`assets_src/pokemon_raw/`)


Gerado em 2026-12-11 a partir da triagem de `assets_src/pokemon_raw/` (movida para fora do bundle).

## Regras

- Nada desta pasta é empacotado no APK. Ela é fonte bruta para o pipeline `tools/import_assets.py` (Fase 3).

- Os arquivos são miniaturas *RG* (Red/Green japonês), em escala não inteira e com antialiasing; **não servem como asset final**. O pipeline deve recuperar o sprite nativo (56×56 frente) ou o autor deve fornecer os sprites RB nativos.

- Costas (back) **não existem** nesta pasta e estão registradas em `docs/PENDENCIAS.md`.

## Resumo

| Categoria | Arquivos |
|---|---:|
| pokemon | 453 |
| item | 67 |
| mapa | 25 |
| treinador | 22 |
| indefinido | 0 |
| **Total** | **567** |

Lixo removido (download de wiki): 201 `.html`, 1 `.svg` (346 KB), 1 `.gif`, 1 `.txt` vazio (204 arquivos).

## Pokémon (frente apenas)

| Dex | Nome (arquivo) | Tamanhos px | Frente | Costas | Status |
|---:|---|---|---|---|---|
| 001 | Bulbasaur | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 002 | Ivysaur | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 003 | Venusaur | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 004 | Charmander | 105, 158, 210 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 005 | Charmeleon | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 006 | Charizard | 104, 157, 209 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 007 | Squirtle | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 008 | Wartortle | 102, 153, 205 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 009 | Blastoise | 112, 168, 224 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 010 | Caterpie | 120, 180, 239 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 011 | Metapod | 95, 143, 190 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 012 | Butterfree | 112, 168, 224 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 013 | Weedle | 114, 171, 228 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 014 | Kakuna | 57, 86, 115 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 015 | Beedrill | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 016 | Pidgey | 115, 172, 229 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 017 | Pidgeotto | 116, 174, 232 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 018 | Pidgeot | 87, 131, 175 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 019 | Rattata | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 020 | Raticate | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 021 | Spearow | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 022 | Fearow | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 023 | Ekans | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 024 | Arbok | 108, 162, 216 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 025 | Pikachu | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 026 | Raichu | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 027 | Sandshrew | 111, 167, 223 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 028 | Sandslash | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 029 | Nidoran | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 030 | Nidorina | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 031 | Nidoqueen | 111, 167, 223 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 032 | Nidoran | 113, 170, 227 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 033 | Nidorino | 96, 145, 193 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 034 | Nidoking | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 035 | Clefairy | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 036 | Clefable | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 037 | Vulpix | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 038 | Ninetales | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 039 | Jigglypuff | 111, 167, 223 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 040 | Wigglytuff | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 041 | Zubat | 119, 178, 238 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 042 | Golbat | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 043 | Oddish | 115, 172, 230 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 044 | Gloom | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 045 | Vileplume | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 046 | Paras | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 047 | Parasect | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 048 | Venonat | 107, 161, 214 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 049 | Venomoth | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 050 | Diglett | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 051 | Dugtrio | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 052 | Meowth | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 053 | Persian | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 054 | Psyduck | 106, 159, 213 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 055 | Golduck | 111, 166, 222 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 056 | Mankey | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 057 | Primeape | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 058 | Growlithe | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 059 | Arcanine | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 060 | Poliwag | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 061 | Poliwhirl | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 062 | Poliwrath | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 063 | Abra | 115, 172, 230 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 064 | Kadabra | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 065 | Alakazam | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 066 | Machop | 83, 124, 166 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 067 | Machoke | 119, 178, 238 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 068 | Machamp | 112, 168, 223 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 069 | Bellsprout | 82, 124, 165 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 070 | Weepinbell | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 071 | Victreebel | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 072 | Tentacool | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 073 | Tentacruel | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 074 | Geodude | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 075 | Graveler | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 076 | Golem | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 077 | Ponyta | 100, 151, 201 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 078 | Rapidash | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 079 | Slowpoke | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 080 | Slowbro | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 081 | Magnemite | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 082 | Magneton | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 083 | Farfetch'd | 91, 137, 183 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 084 | Doduo | 84, 127, 169 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 085 | Dodrio | 105, 158, 210 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 086 | Seel | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 087 | Dewgong | 86, 129, 171 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 088 | Grimer | 110, 164, 219 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 089 | Muk | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 090 | Shellder | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 091 | Cloyster | 117, 175, 234 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 092 | Gastly | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 093 | Haunter | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 094 | Gengar | 103, 154, 206 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 095 | Onix | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 096 | Drowzee | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 097 | Hypno | 96, 144, 192 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 098 | Krabby | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 099 | Kingler | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 100 | Voltorb | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 101 | Electrode | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 102 | Exeggcute | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 103 | Exeggutor | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 104 | Cubone | 115, 172, 229 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 105 | Marowak | 102, 152, 203 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 106 | Hitmonlee | 115, 172, 229 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 107 | Hitmonchan | 86, 130, 173 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 108 | Lickitung | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 109 | Koffing | 113, 169, 225 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 110 | Weezing | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 111 | Rhyhorn | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 112 | Rhydon | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 113 | Chansey | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 114 | Tangela | 105, 158, 211 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 115 | Kangaskhan | 117, 175, 233 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 116 | Horsea | 96, 145, 193 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 117 | Seadra | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 118 | Goldeen | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 119 | Seaking | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 120 | Staryu | 110, 165, 220 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 121 | Starmie | 113, 169, 225 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 122 | Mr._Mime | 90, 136, 181 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 123 | Scyther | 111, 167, 223 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 124 | Jynx | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 125 | Electabuzz | 110, 165, 220 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 126 | Magmar | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 127 | Pinsir | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 128 | Tauros | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 129 | Magikarp | 116, 174, 232 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 130 | Gyarados | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 131 | Lapras | 115, 172, 230 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 132 | Ditto | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 133 | Eevee | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 134 | Vaporeon | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 135 | Jolteon | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 136 | Flareon | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 137 | Porygon | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 138 | Omanyte | 109, 163, 217 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 139 | Omastar | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 140 | Kabuto | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 141 | Kabutops | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 142 | Aerodactyl | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 143 | Snorlax | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 144 | Articuno | 82, 124, 165 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 145 | Zapdos | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 146 | Moltres | 99, 149, 199 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 147 | Dratini | 109, 164, 219 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 148 | Dragonair | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 149 | Dragonite | 109, 164, 219 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 150 | Mewtwo | 88, 132, 177 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |
| 151 | Mew | 120, 180, 240 | ✅ RG | ❌ | Converter p/ 56×56 4 tons |

## Itens / ícones (referência RG)

| Arquivo original | Destino planejado | Status |
|---|---|---|
| `102px-RG_Fresh_Water.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `120px-Antidote_RBY.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `120px-Poke_Ball_RG.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `120px-RG_Bicycle.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `120px-RG_Bike_Voucher.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `120px-RG_Card_Key.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `120px-RG_Dome_Fossil.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `120px-RG_Exp_All.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `120px-RG_Gold_Teeth.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `120px-RG_Good_Rod.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `120px-RG_HM.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `120px-RG_Helix_Fossil.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `120px-RG_Itemfinder.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `120px-RG_Moon_Stone.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `120px-RG_Old_Amber.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `120px-RG_Old_Rod.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `120px-RG_Poké_Doll.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `120px-RG_Poké_Flute.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `120px-RG_Pokédex.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `120px-RG_master_ball.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `120px-Rare_Candy_RG.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `148px-RG_Coin_Case.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `180px-Antidote_RBY.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `180px-Poke_Ball_RG.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `180px-RG_Bicycle.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `180px-RG_Bike_Voucher.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `180px-RG_Card_Key.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `180px-RG_Dome_Fossil.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `180px-RG_Exp_All.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `180px-RG_Gold_Teeth.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `180px-RG_Good_Rod.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `180px-RG_HM.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `180px-RG_Helix_Fossil.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `180px-RG_Itemfinder.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `180px-RG_Moon_Stone.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `180px-RG_Old_Amber.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `180px-RG_Old_Rod.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `180px-RG_Poké_Doll.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `180px-RG_Poké_Flute.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `180px-RG_Pokédex.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `180px-RG_master_ball.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `180px-Rare_Candy_RG.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `198px-RG_Coin_Case.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `240px-Antidote_RBY.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `240px-RG_Bicycle.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `240px-RG_Bike_Voucher.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `240px-RG_Card_Key.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `240px-RG_Dome_Fossil.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `240px-RG_Exp_All.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `240px-RG_HM.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `240px-RG_Helix_Fossil.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `240px-RG_Old_Amber.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `240px-RG_Poké_Flute.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `240px-RG_Pokédex.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `240px-RG_master_ball.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `240px-Rare_Candy_RG.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `98px-RG_Lemonade.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `99px-RG_Coin_Case.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `Poke_Ball_RG.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `RG_Fresh_Water.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `RG_Gold_Teeth.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `RG_Good_Rod.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `RG_Itemfinder.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `RG_Lemonade.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `RG_Moon_Stone.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `RG_Old_Rod.png` | `assets/images/items/` (redesenho 16×16) | referência |
| `RG_Poké_Doll.png` | `assets/images/items/` (redesenho 16×16) | referência |

## Mapas / retratos de mapa

| Arquivo original | Destino planejado | Status |
|---|---|---|
| `118px-RG_Pallet_Town_Map.png` | `assets/images/ui/kanto_map.png` | referência |
| `118px-RG_Route_16_Map.png` | `assets/images/ui/kanto_map.png` | referência |
| `120px-RG_Kanto.png` | `assets/images/ui/kanto_map.png` | referência |
| `180px-RG_Celadon_City_Map.png` | `assets/images/ui/kanto_map.png` | referência |
| `180px-RG_Fuchsia_City.png` | `assets/images/ui/kanto_map.png` | referência |
| `180px-RG_Kanto.png` | `assets/images/ui/kanto_map.png` | referência |
| `180px-RG_Lavender_Town_Map.png` | `assets/images/ui/kanto_map.png` | referência |
| `180px-RG_Route_10_Map.png` | `assets/images/ui/kanto_map.png` | referência |
| `180px-RG_Route_13_Map.png` | `assets/images/ui/kanto_map.png` | referência |
| `180px-RG_Route_14_15_Map.png` | `assets/images/ui/kanto_map.png` | referência |
| `180px-RG_Route_19_Map.png` | `assets/images/ui/kanto_map.png` | referência |
| `198px-RG_Cerulean_City_Map.png` | `assets/images/ui/kanto_map.png` | referência |
| `229px-RG_Pewter_City_Map.png` | `assets/images/ui/kanto_map.png` | referência |
| `240px-RG_Celadon_City_Map.png` | `assets/images/ui/kanto_map.png` | referência |
| `240px-RG_Fuchsia_City.png` | `assets/images/ui/kanto_map.png` | referência |
| `240px-RG_Kanto.png` | `assets/images/ui/kanto_map.png` | referência |
| `240px-RG_Lavender_Town_Map.png` | `assets/images/ui/kanto_map.png` | referência |
| `240px-RG_Route_10_Map.png` | `assets/images/ui/kanto_map.png` | referência |
| `240px-RG_Route_13_Map.png` | `assets/images/ui/kanto_map.png` | referência |
| `40px-RG_Route_12_Map.png` | `assets/images/ui/kanto_map.png` | referência |
| `43px-RG_Route_21_Map.png` | `assets/images/ui/kanto_map.png` | referência |
| `59px-RG_Route_16_Map.png` | `assets/images/ui/kanto_map.png` | referência |
| `60px-RG_Route_23_Map_2.png` | `assets/images/ui/kanto_map.png` | referência |
| `61px-RG_Route_12_Map.png` | `assets/images/ui/kanto_map.png` | referência |
| `63px-RG_Power_Plant_Map.png` | `assets/images/ui/kanto_map.png` | referência |

## Treinadores (retratos)

| Arquivo original | Destino planejado | Status |
|---|---|---|
| `101px-Red_Green_Prof_Oak.png` | `assets/images/trainers/` (56×56) | referência |
| `119px-RG_Lass_Bug_Catcher.png` | `assets/images/trainers/` (56×56) | referência |
| `120px-RG_Oak_Parcel.png` | `assets/images/trainers/` (56×56) | referência |
| `120px-RG_Rocket_Key.png` | `assets/images/trainers/` (56×56) | referência |
| `123px-Red_Blue_Bill.png` | `assets/images/trainers/` (56×56) | referência |
| `125px-Red_Green_Red.png` | `assets/images/trainers/` (56×56) | referência |
| `158px-RG_Lass_Bug_Catcher.png` | `assets/images/trainers/` (56×56) | referência |
| `165px-Red_Blue_Bill.png` | `assets/images/trainers/` (56×56) | referência |
| `180px-RG_Oak_Parcel.png` | `assets/images/trainers/` (56×56) | referência |
| `180px-RG_Rocket_Key.png` | `assets/images/trainers/` (56×56) | referência |
| `240px-RG_Oak_Parcel.png` | `assets/images/trainers/` (56×56) | referência |
| `34px-RG_Blue.png` | `assets/images/trainers/` (56×56) | referência |
| `50px-Red_Green_Prof_Oak.png` | `assets/images/trainers/` (56×56) | referência |
| `52px-RG_Blue.png` | `assets/images/trainers/` (56×56) | referência |
| `62px-Red_Green_Red.png` | `assets/images/trainers/` (56×56) | referência |
| `69px-RG_Blue.png` | `assets/images/trainers/` (56×56) | referência |
| `76px-Red_Green_Prof_Oak.png` | `assets/images/trainers/` (56×56) | referência |
| `79px-RG_Lass_Bug_Catcher.png` | `assets/images/trainers/` (56×56) | referência |
| `82px-Red_Blue_Bill.png` | `assets/images/trainers/` (56×56) | referência |
| `94px-Red_Green_Red.png` | `assets/images/trainers/` (56×56) | referência |
| `RG_Giovanni.png` | `assets/images/trainers/` (56×56) | referência |
| `RG_Rocket_Key.png` | `assets/images/trainers/` (56×56) | referência |

## Não classificados (decidir caso a caso)

