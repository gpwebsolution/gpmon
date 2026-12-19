# PENDÊNCIAS — o que só o autor pode fornecer / decisões em aberto

Atualizado em 2026-12-19 · Responsável: DeepSeek (opencode)

## Recursos que só o autor pode fornecer (Fase 3+)

| # | Item | Caminho esperado | Fallback enquanto não chega |
|---|---|---|---|
| P-01 | Sprites **frente** Red/Blue nativos (56×56, 4 tons) | `assets_src/pokemon_front/001.png … 151.png` | **Resolvido:** `tools/import_assets.py --pokered` importa os 151 originais de `gfx/pokemon/front/` (fundo externo transparente, base alinhada em 56×56). |
| P-02 | Sprites **costas** (32×32, 4 tons) | `assets_src/pokemon_back/001.png … 151.png` | **Resolvido:** costas nativas de `gfx/pokemon/back/` (32×32), exibidas em 64×64. |
| P-03 | Músicas do Red em OGG/MP3 | `assets_src/audio/<nome>.ogg` | **Resolvido:** **46/46** faixas de `audio/music/*.asm` sintetizadas (F50-T2/F50-T4/F50-T5: 24 músicas de mapa exatas, batalhas/título, vitórias, bike, surf, Hall da Fama, encontros, créditos, jigglypuff e `introbattle`), além de 151 gritos (F50-T1) e **94 SFX** (F50-T3/F50-T6) de `cries.asm`/`audio/sfx`/`audio/music`. |
| P-04 | Retratos de treinador nativos (56×56) | `assets_src/trainers/` | **Resolvido:** `tools/import_assets.py --pokered` importa os 47 retratos de `gfx/trainers/` (ordem de `pic_pointers_money.asm`) para `assets/images/trainers/`. |
| P-05 | Ícones 16×16 de party/PC | `assets_src/pokemon_icons/` | **Resolvido:** `tools/import_assets.py --pokered` gera os 151 ícones nativos de `gfx/sprites/` + `gfx/icons/` (10 formas do Red, ordem de `menu_icons.asm`) em `assets/images/pokemon/icons/`. |

Regra: o pipeline **precisa** que os arquivos existam no caminho acima, com o
nome exato. Enquanto não existirem, o jogo roda com placeholders sem quebrar.

## Fase A — paletas por espécie e treinador (2026-12-17)

- **Resolvido:** 151 espécies com paleta SGB do Red + 3 overrides próprios
  (`custom`) em `assets/data/gen1/species_colors.json`, shiny derivado e
  luminância decrescente; 47 classes de treinador com paletas manuais em
  `assets/data/gen1/trainer_colors.json` (o Red não define paleta por
  treinador). O modo COR aplica os 4 tons exatos em sprites, ícones, retratos
  e VS; o modo VERDE mantém o PNG DMG original. Evidências em
  `docs/evidencia/paleta_*_antes_depois.png` e galerias
  `docs/galeria/paletas_pokemon.png` / `paletas_treinadores.png`.

## Fase B — cor do mundo (2026-12-17)

- **Resolvido:** 869 tiles classificados em classes semânticas por
  `tools/tile_classes.py` (31 paletas de 4 tons, 122 cores no atlas), coloring
  determinística por índice com fallback por tileset/pixels; atlas e manifesto
  `map_tileset.json` regenerados; 25 mapas principais em
  `docs/galeria/mapas_<mapa>.png` via `tools/render_map_evidence.py`;
  `tools/colorize_gen1_tileset.py` audita as cores permitidas; 3 testes novos
  em `test/world_tileset_classes_test.dart`. Nenhum tile sem classe.

## Fase C — UI, itens e efeitos (2026-12-17)

- **Resolvido:** itens 16×16 e Pokébolas (Poké/Great/Ultra/Master/Safari)
  redesenhados em 4 tons com alpha binário; HUD/HP/menu de batalha, ícones de
  status, partículas, `world_anim.png` e esferas de golpe 8×8/ícones 16×16
  regenerados; `assets/images/title_bg.png` novo. Título Gen 1 destaca Pikachu
  (dex 25) com `PaletteImage`; GPDex/time/resumo mostram `TypeBadge`; no modo
  VERDE os PNGs DMG originais são preservados. Evidências
  `docs/evidencia/fase_c_*_antes_depois.png` e galeria
  `docs/galeria/fase_c_ui.png` via `tools/render_phase_c_evidence.py`.
  `test/golden_ui_c_test.dart`, `test/phase_c_assets_test.dart`,
  `test/title_featured_test.dart`, `test/dex_overlay_test.dart` e
  `test/fx_atlas_test.dart` cobrem a fase; goldens de UI/batalha/mapas
  atualizados. `check_assets.py` agora reporta 0 erros e 28 avisos (somente
  duplicados legados intencionais).

## Fase D — aposentadoria do conteúdo v1 (2026-12-18)

- **Resolvido:** runtime, dados, mapas, scripts, áudio e testes agora são
  exclusivamente Gen 1; 109 entradas de áudio v1 e os assets legados foram
  removidos. O manifesto tem 295 entradas / 334 OGGs (11,16 MB, pico 0,899) e
  a suíte tem 939 testes verdes. Ver `CHANGELOG.md` e
  `docs/evidencia/v1_dependencias.md`.

## Fase 5 (red-replica) — arte nativa de UI e overworld (2026-12-18)

- **Resolvido:** `tools/import_assets.py --pokered` importa os gráficos
  nativos do Red para `assets/images/ui/` e `assets/images/overworld/`
  (título, splash, intro, créditos, Town Map 160×144 de `town_map.rle`, ficha
  do treinador, caça-níqueis, troca, emotes, jogador/bicicleta/surf/pesca,
  sombra, fumaça, spinners, transição, cura e Pokédex). O runtime aplica
  `PaletteImage`/`NativeSheetImage`/`Phase5Palettes` no modo COR e mantém o
  PNG DMG no VERDE. Slots, troca/Cabo Link, GPDex AREA, mapa de VOAR, ficha
  do treinador e sprites de mundo estão integrados; `test/phase5_ui_test.dart`
  e goldens atualizados (**939 verdes**). Alterações ainda locais (sem commit).

## Fase 5 V4 — paletas SGB, jogador e NPCs (2026-12-19)

- **Resolvido:** `Phase5Palettes` corrigidas contra `sgb_palettes.asm` (título
  Red/Blue, `gameFreak`, `blueMon`, insígnias, `slots*` Blue e `purpleMon`);
  papéis de `PalPacket_Titlescreen`/`PalPacket_TrainerCard`/troca aplicados;
  `tools/audit_npcs.py` audita 67 sprites (66 usados por 815 NPCs em 200
  mapas; 140 repetições do mesmo sprite na mesma sala, todas com os tons fixos
  do Red), gerando `docs/evidencia/npcs.md`; evidências
  `docs/evidencia/jogador.png` (DMG x `PAL_REDMON`), `fase5_npcs.png`,
  `fase5_telas.png` e `docs/evidencia/fase5_v4.md`; goldens em
  `test/goldens/phase5/`; galeria `docs/galeria/fase_c_ui.png` regenerada.
  `test/phase5_v4_palettes_test.dart` e `test/phase5_v4_goldens_test.dart`
  cobrem as regressões; não há pendência de arte da Fase 5 V4.

## Fase 6 V4 — auditoria de verde e paletas DMG (2026-12-19)

- **Resolvido:** `tools/audit_green.py` mede o verde em `docs/galeria/` e
  `test/goldens/`, valida os 25 mapas contra `green_budget.json` e aplica teto
  de 25% às demais imagens COR, com exceções documentadas (modo VERDE, Town
  Map nativo, catálogos DMG e `fase2_raros.png`). Relatório versionado em
  `docs/evidencia/audit_green.md` e etapa nova no CI. O lint do script valida
  `Image.asset`/`PixelImage` de sprites e a recolorização dos 558 PNGs
  DMG-only (557 em runtime; 1 exceção estática, `gen1_dmg.png`).
  `gen1_move_anim_0/1` passam a ter variante COR neutra em runtime e DMG no
  VERDE; `TrainerVsBar` usa `PaletteImage`; `tools/import_assets.py` deixou de
  listar os três `slots_*_1.png` removidos e 48 goldens legados sem referência
  de `test/goldens/maps/` foram apagados. Testes em
  `test/audit_green_test.dart`, `test/gen1_battle_anims_test.dart` e
  `test/battle_overlay_test.dart`; evidência em `docs/evidencia/fase6_v4.md`.

## Fase 7 V4 — QA parcial em emulador (2026-12-19)

- **Parcial (não substitui aparelho real):** APK debug `2.0.0+5` instalado em
  AVD Android 15 x86_64; título, OPÇÕES com `MODO TESTE` e `BRILHANTES` em
  `SIM` persistidos no save, novo jogo nomeado até `REDS HOUSE 2F` em COR,
  `SALVAR`/`CONTINUAR` do slot 1 mantendo estado e `MODO TESTE ATIVO` após
  `force-stop`, painel `MODO TESTE` com `COMPLETAR GPDEX` (`GPDex completa:
  151.`), GPDEX em `VISTOS 151 CAPT. 151` com selos `RARA` e carregamento
  dos 12 mapas do checklist via `TELEPORTE` em COR; logcat sem `FATAL
  EXCEPTION`/`E/flutter` nos trechos consultados. Evidências em
  `docs/evidencia/fase7_emulador_*.png` e em [`QA_DEVICE.md`](QA_DEVICE.md).
  Continuam pendentes dispositivo Android real, release assinado, slots 2/3
  e sobrescrita, captura individual das 151 espécies, auditoria visual final
  dos 12 mapas, telas COR/VERDE, FPS/memória e sideload MIUI.

## Decisões em aberto

Ver [`PLANO.md`](PLANO.md) e [`DECISOES.md`](DECISOES.md).

## Dívida técnica rastreada

- **D-18 — F47 parcial:** HUD do Red, menu `LUTAR/PKMN/MOCHILA/FUGIR`, textos
  de batalha centralizados e GPDex (ordem nacional, ícones 16×16, ficha sem
  corte) já refinados com goldens de batalha regenerados em Linux; as telas
  auxiliares (time/resumo com status, OT/ID e especial; PC na ordem do Red;
  falas da enfermeira localizadas) também foram alinhadas, e as transições de
  batalha seguem os 8 estilos do Red. A Fase C renovou itens/Pokébolas, HUD,
  partículas/esferas, título com Pikachu e `TypeBadge`; falta o alinhamento fino
  das animações de golpe/captura e das demais telas auxiliares ao Red. A F51
  refina as animações de golpe/captura.

- **A7/B6 — dívida de fidelidade do modo VERDE:** `PaletteService.gbFilter()`
  em `lib/ui/fx/palette.dart` ainda aplica uma matriz `ColorFilter` aproximada
  para converter elementos de UI/outros desenhos aos 4 tons verdes, embora
  `PaletteService.mapToGb()` exista para mapeamento exato. Sprites e retratos
  Gen 1 já usam o PNG DMG original no modo VERDE. Decidir se substitui o filtro
  aproximado pelo mapeamento exato em fase futura.

- **D-01 — resolvido na Fase C:** os 14 PNGs de `assets/images/items/` e
  `assets/images/fx/` com alpha parcial foram refeitos em 4 tons com alpha
  binário; a allowlist legada de alpha foi removida de
  `tools/check_assets.py` e não há mais avisos de alpha parcial.
- **D-02** — Fantasma→Psíquico: **confirmado 0×** em
  `data/types/type_matchups.asm` (`GHOST, PSYCHIC_TYPE, NO_EFFECT`). Não é
  mais pendência; implementado em `lib/core/type_chart.dart` e testado.
- **D-03 — resolvido:** saves ≤ v5 não são migrados; são apagados na leitura e
  a tela inicial avisa, deixando o jogador começar um save novo sem crash.
- **D-10** — O gerador usa a variante do **Pokémon Red** quando o asm tem
  `IF DEF(_RED)`/`IF DEF(_BLUE)` (Route 2/22 etc.). Blue pode virar opção depois.
- **D-11 — extração feita:** as 151 entradas estão em
  `species.json → dex.textPages` e as 322 falas de treinador em
  `trainer_dialogue.json`. A tradução pt-BR fica para P3.
- **D-13 — resolvido:** NPCs e placas dos mapas Gen 1 usam os textos de
  `pokeazul-ptbr` quando o gerador roda com `--ptbr` (393 NPCs com fala).
- **D-14 — resolvido em parte:** lojas (14) e enfermeiras (13) já têm papel e
  os 12 encontros estáticos (`staticSpecies`) já iniciam batalha. Os scripts de
  efeito ganharam fonte real (**36** rotinas em `assets/scripts/gen1/` com
  `script_bindings.json`), incluindo escolhas SIM/NÃO, placas e eventos de
  campanha (Pacote do Carvalho → Pokédex, com a loja de Viridian bloqueada até
  a entrega; Vale-Bicicleta → Bicycle; Snorlax/Poké Flute no runtime; Eevee da
  Mansão; fósseis do Monte Lua; revival em Cinnabar, Dojô de Luta, Lapras da
  Silph Co e vendedor de Magikarp); itens de chão Gen 1 agora têm flag
  `floor_item:<mapa>:<x>:<y>` e não repetem a coleta. A **Zona do Safari**
  está completa (portão, menu de batalha, isca/pedra, captura, passos e game
  over) e as chaves **Card Key**, **Secret Key** e **Lift Key** também foram
  ligadas ao mundo; Silph Scope/fantasma e insígnias já estavam implementados.
  As **9 trocas dentro do jogo** (Terry, Marcel, Sailor, Dux, Marc, Lola,
  Doris, Crinkles e Spot) estão em `assets/data/gen1/trades.json` e ligadas aos
  NPCs com SIM/NÃO, nível preservado, apelido e flag única. Os **prêmios do
  Cassino** também estão modelados em `prizes.json` + `openPrizeVendor` (3
  bancas, COIN CASE, níveis do Red), e os **guardas de Saffron** liberam os
  quatro portões após receberem uma bebida; as máquinas do Terraço de Celadon
  vendem as bebidas e a menina troca cada uma por TM13/TM48/TM49. Os **ajudantes do Prof. Carvalho** entregam HM05 com 10 espécies, LOCALIZADOR
  com 30 e PARTILHA EXP. com 50, em `test/oaks_aide_test.dart`. Os **portões da
  Ciclovia** (bicicleta), da **Rota 22** (Insígnia Rocha) e da **Rota 23** (7
  insígnias) bloqueiam a passagem, em `test/route_gates_test.dart`. A **Creche
  Pokémon** da Rota 5 foi modelada em `daycare_logic.dart` + save v8 (depósito,
  EXP por passo, taxa e golpes). Faltam demais eventos de história e chamadas
  customizadas.
  **P2-T2c:** o app já sobe na Gen 1 (`main.dart`),
  começa em `reds_house_2f` e o Oak entrega o inicial; a arte de itens foi
  regenerada na Fase C e o conteúdo v1 foi aposentado na Fase D.
- **D-15** — Scripts com trocas de itens/Pokémon, coins, `CheckEitherEventSet`,
  `GivePokemon` dinâmico, leitura de coordenadas ou chamadas customizadas são
  descartados de propósito (o tradutor é conservador) até serem modelados no
  runtime. As trocas de NPC do Red já são modeladas fora do tradutor em
  `trades.json` + `GameController._interactTrade`, e os prêmios do Cassino em
  `prizes.json` + `GameController.openPrizeVendor`.
- **D-17 — F45 concluída; legado v1 aposentado na Fase D:** Cut/Surf/Strength/Flash/Fly
  exigem a insígnia correspondente do Red (Fly=Thunder, etc.) além do golpe
  conhecido; Fly só funciona em mapa externo e leva às cidades já visitadas
  (flags `visited:<mapa>`, menu VOAR na pausa, `flyWarps` de
  `special_warps.asm`, `sfx_fly`). O conteúdo v1 (com bagas e itens de Gen 2/3)
  foi removido; o boot usa `assets/data/gen1/`.
- **D-19 — F51 concluída:** os 165 golpes têm animação fiel compilada de
  `data/moves/animations.asm` + tilesets `move_anim_0/1`, SFX desde o frame 0,
  **efeitos especiais de mon** (slide/hide/show/blink, investida, squish,
  minimizar, quicar, transformar, substituir, tremor de HUD) com alvo correto
  (atacante `hWhoseTurn` x defensor `CallWithTurnFlipped`), **partículas de
  tela** (gotas, pétalas, folhas, bolas espirais/ascendentes), **captura** com
  as animações auxiliares do Red e **distorção por scanline** de
  `SE_WAVY_SCREEN` (Psychic/Psywave/Night Shade) com a tabela
  `WavyScreenLineOffsets` em 255 quadros. Contratos em
  `test/gen1_move_anims_test.dart` e `test/gen1_battle_anims_test.dart`.
- **D-12 — resolvido:** os 20 efeitos de golpe que dependiam de estado de
  batalha estão ligados ao `Battle`: Charge (dois turnos), Disable, Fly (fora
  de alcance), Focus Energy, Haze, Leech Seed, Light Screen, Mist, Rage,
  Reflect, Substitute, Thrash/Petal Dance, Bide, Conversion, Metronome, Mimic,
  Mirror Move, Whirlwind/Roar/Teleport, Transform e trapping. A matemática
  pura fica em `lib/core/volatile_gen1.dart` e `move_effect_gen1.dart`. Os
  efeitos declarativos simples também foram ligados ao motor: dano fixo, OHKO,
  Explosion/Selfdestruct, Hyper Beam (recarga), Jump Kick, Swift, flinch,
  Recover/Softboiled/Rest e Pay Day.
