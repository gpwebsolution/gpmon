# Changelog

Todas as mudanças relevantes do GPMON. O formato segue o
[Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/) e o
[Versionamento Semântico](https://semver.org/lang/pt-BR/).

A versão canônica fica em `pubspec.yaml` (`version: X.Y.Z+build`): `X.Y.Z` vira
o `versionName` e o número após `+` vira o `versionCode` do Android.

## [2.0.0] — em desenvolvimento

Build Android: `5`

Reescrita do projeto como **réplica do Pokémon Red (Gen 1)**. A versão 1.x
(100 criaturas originais, regras Gen 3) fica congelada na tag
`gpmon-v1.1.0-baseline`.

### Fases V4 1–6 (concluídas)

- **Fase 1:** Modo Teste opt-in com save v9 para QA (151 espécies, mapas,
  itens, flags e reset de estáticos).
- **Fase 2:** raridade derivada do Red (`rarity.json`), GPDex com filtro RARAS,
  selo RARA/LEND. e página ONDE ENCONTRAR; brilhantes opt-in (1/512) com save
  v10.
- **Fase 3:** tons corrigidos no gerador, 14 atlas SGB por mapa
  (`map_palettes.json`), `green_budget.json` para os 25 mapas principais e
  orçamento de verde por mapa.
- **Fase 4:** cenário clássico de batalha em creme claro, HUD neutro sem verde
  e goldens de batalha em COR e VERDE com <25% de verde.
- **Fase 5:** paletas SGB do Red/Blue (`Phase5Palettes`), jogador e 67 sprites
  de NPCs auditados, telas nativas (título, intro, créditos, Town Map, ficha,
  Slots, troca/Cabo Link) e evidências `fase5_v4.md`, `jogador.png` e
  `fase5_npcs.png`.
- **Fase 6:** `tools/audit_green.py` com relatório
  `docs/evidencia/audit_green.md` e etapa no CI; recolorização COR dos
  tilesets `gen1_move_anim_0/1`, retrato de `TrainerVsBar` com `PaletteImage`
  e classificação dos 558 PNGs DMG-only; removidos 48 goldens legados e 3
  `slots_*_1.png`.
- **Fase 7 (pendente):** QA em aparelho Android real e release assinado por
  ABI; checklist em `docs/QA_DEVICE.md`. Nesta sessão não havia dispositivo
  conectado.
- **Fase 8:** documentação revista e versão `2.0.0+5` sincronizada em
  `pubspec.yaml`, `CHANGELOG.md` e Gradle; suíte com **1008 testes verdes**.

### F48/F49 — Creche Pokémon da Rota 5 (concluída)

- `DaycareLogic` modela a creche do Red: um POKéMON por vez, recusa com time de
  um ou golpe HM, +1 EXP por passo no overworld (teto no nível 100), taxa
  `(níveis ganhos + 1) × ¥100`, retirada condicionada a espaço no time e
  dinheiro, HP cheio e golpes aprendidos nos níveis ganhos (esquecendo o 1º
  com 4).
- O NPC `TEXT_DAYCARE_GENTLEMAN` da Rota 5 abre o fluxo completo (SIM/NÃO,
  seleção do time, recusas, cobrança com `sfx_buy` e grito da espécie) e o
  mundo soma o EXP em `_arrived`/`_crossTo`.
- Save **v8** persiste `daycareMon`/`daycareStartLevel` e migra saves v6/v7;
  textos em PT/EN.
- Verificação: 9 testes novos em `test/daycare_test.dart`, casos de save em
  `test/data_test.dart`; **951 testes verdes**, `dart format`/`analyze` limpos,
  assets/áudio/paridade OK.

### F48/F49 — Insígnias e TMs dos líderes de ginásio (concluída)

- `GymReward`/`gym_rewards.dart` relaciona os 8 ginásios (mapa → classe,
  insígnia e TM: TM34, TM11, TM24, TM21, TM06, TM46, TM38, TM27); a chave por
  mapa evita premiar Giovanni no Esconderijo Rocket/Silph Co.
- `TrainerDef` ganhou `mapId` e o loader preenche `badge` de verdade — antes
  era sempre nulo e vencer líder não concedia insígnia. Na primeira insígnia o
  controller entrega a TM correspondente (uma única vez) e mostra "Você recebeu
  TMxx!" em PT/EN.
- Novo `test/gym_rewards_test.dart` (3 testes); **954 testes verdes**,
  `dart format`/`analyze` limpos, `check_assets.py` 0 erros.

### Fase 5 — arte nativa de UI e overworld (concluída)

- `tools/import_assets.py --pokered` importa os gráficos nativos do Red para
  `assets/images/ui/` (título, splash, intro, créditos, Town Map 160×144 de
  `town_map.rle`, ficha do treinador, caça-níqueis Red/Blue/Green, troca/Game
  Boys/cabo, emotes e moldura) e `assets/images/overworld/` (jogador,
  bicicleta, surf, pesca, sombra, fumaça, spinners, transição, cura e
  Pokédex), com transparência externa e paleta DMG.
- `PaletteImage` aceita largura×altura, `NativeSheetImage` recorta sheets e
  `Phase5Palettes` aplica os 4 tons SGB no modo COR (no VERDE fica o PNG DMG).
- Título usa logo/versão nativos e preserva a logo GPMON; splash, intro,
  créditos (THE END + parada de sprites), ficha do treinador, mapa de VOAR,
  GPDex com AREA no Town Map e caça-níqueis (`AppScreen.slots`, apostas x1–x3,
  prêmios) foram integrados. Trocas e Cabo Link reproduzem a animação nativa;
  `TownMap.areaFor` localiza espécies por encontros e varas.
- Mundo: sprites nativos do jogador, bicicleta, surf, vara/peixe, sombra,
  fumaça, spinners, emotes, transição de batalha e máquina de cura.
- Verificação: **939 testes verdes**, `dart format` limpo, `flutter analyze`
  0 issues, `check_assets.py` 0 erros (12 avisos legados) e `check_audio.py`
  OK.

### Fases 1–4 do red-replica (concluídas)

- **Fase 1:** auditoria de obtenção das 151 espécies (`tools/audit_obtainable.py`,
  `docs/evidencia/obtencao.md`, `test/obtainable_test.dart`).
- **Fase 2:** pesca fiel ao Red (Old/Good/Super Rod em `fishing.json`,
  `lib/game/world/fishing.dart`, fluxo no controller e testes).
- **Fase 3:** versões Vermelha/Azul (`wild_blue.json`, `prizes_blue.json`,
  save v7 com `gameVersion`, escolha no Novo Jogo e testes).
- **Fase 4:** evento pós-jogo do Mew na Mansão Pokémon 3F (flag `event_mew`,
  `postgameOnly`) e auditoria estrita 151/151.

### F52 — documentação, QA e release (parcial)

- Versão sincronizada para **2.0.0+3** em `pubspec.yaml`, `CHANGELOG.md` e
  Gradle via `test/version_test.dart`.
- Documentação revisada para o estado Gen 1-only: README, STATUS, DADOS,
  MAPAS, DECISOES, AUDIO, PENDENCIAS, PROGRESSO_V3 e RELEASE_ANDROID;
  adicionados `docs/ROADMAP.md` (fases F40–F52) e `docs/QA_DEVICE.md`.
- QA automatizado verde: **911 testes**, `dart format` limpo,
  `flutter analyze` 0 issues, `check_assets.py` 0 erros (12 avisos legados),
  `check_audio.py --pokered` OK (295 entradas / 334 OGGs, 11,16 MB, pico
  0,899) e `verify_parity.py --pokered` OK.
- Pendente de aparelho/assinatura: checklist manual em `docs/QA_DEVICE.md` e
  build release assinado por ABI (o APK universal atual continua o da Fase 7,
  não regerado nesta fase).

### Fase D — aposentadoria do conteúdo v1 (concluída)

- `Data.load()`, `Maps.load()` e `Scripts.load()` passam a carregar somente a
  Gen 1; removidos o loader v1, os branches `Data.isGen1` e as bases de
  `assets/maps/`/`assets/scripts/`. Dados, 46 mapas, 100 scripts, criaturas,
  retratos e sprites v1 foram apagados, junto das referências no
  `pubspec.yaml`.
- Itens e mapas seguem os ids do Red: categoria `ball`, aliases de ícone
  (`poke_ball`, `great_ball`, `ultra_ball`, `master_ball`, `tm01`) e mapas
  em minúsculas (`pallet_town`, `route_1`, `reds_house_2f`,
  `viridian_pokecenter`, `viridian_gym`).
- Áudio v1 removido do manifesto e de `assets/audio/` (109 entradas): restam
  **295 entradas / 334 OGGs** (43 BGM, 7 jingles, 94 SFX, 151 gritos),
  11,16 MB, pico 0,899. Encontros tocam `sfx_encounter` (+ `sfx_alert` em
  treinador), evolução usa `sfx_evolve` e não há ambiências de batalha.
- Testes exclusivos da v1 foram removidos e os demais migrados para Gen 1.
  `move_anims.json` continua com chaves legadas, com fallback no runtime;
  `move_anims_test` cobre a resolução dos 165 golpes. Captura usa
  `'poke_ball'` por padrão.
- Corrigida a renderização de sprites/paletas nos goldens: `PaletteImageCache`
  é limpo por teste e aquecido em `runAsync`, e os goldens de título, time e
  batalha foram regenerados para os sprites Gen 1.
- Verificação: **911 testes verdes**, `dart format` limpo, `flutter analyze`
  0 issues, `check_assets.py` 0 erros (12 avisos de duplicados legados),
  `check_audio.py --pokered` OK e `verify_parity.py --pokered` OK.

### Fase C — UI, itens e efeitos (concluída)

- `tools/generate_assets.py` redesenha itens 16×16 (Poké/Great/Ultra/Master
  Ball, poções/repéis/pedras e demais itens de bolsa) em 4 tons com alpha
  binário e gera o novo `assets/images/title_bg.png`.
- `tools/generate_battle_fx.py` regenera HUD, barra de HP, ícones de status,
  partículas, `world_anim.png` com sombra em dithering e esferas de golpe
  8×8/ícones 16×16 (`sphere_poke`, `sphere_safari`, `sphere_ultra`,
  `sphere_master`, drop/ember/gale/leaf/volt) com `assets/data/fx_atlas.json`.
  `tools/check_assets.py` remove a allowlist legada de alpha parcial; ficam 28
  avisos de duplicados intencionais.
- Runtime: HUD/HP/menu de captura/Pokébolas coloridos no modo COR, `TypeBadge`
  nos tipos da GPDex/time/resumo, título Gen 1 destaca Pikachu (dex 25) com
  `PaletteImage`; no modo VERDE os PNGs DMG originais são preservados.
- Testes: `test/golden_ui_c_test.dart` (goldens de HUD, título, time e resumo
  em COR/VERDE), `test/phase_c_assets_test.dart`,
  `test/title_featured_test.dart`, ampliações em `test/dex_overlay_test.dart` e
  `test/fx_atlas_test.dart`; goldens de UI, batalha e 6 mapas atualizados;
  suíte em **1030 verdes**.
- Evidências: `docs/evidencia/fase_c_itens_antes_depois.png`,
  `fase_c_pokebolas_antes_depois.png`, `fase_c_titulo_antes_depois.png`,
  `fase_c_hud_antes_depois.png`, `fase_c_time_antes_depois.png` e
  `docs/galeria/fase_c_ui.png` via `tools/render_phase_c_evidence.py`.
- Dívida registrada (A7/B6): `PaletteService.gbFilter()` no modo VERDE ainda é
  uma matriz `ColorFilter` aproximada; o mapeamento exato via `mapToGb()` fica
  para decisão futura.

### Fase B — Cor semântica do mundo (concluída)

- Novo `tools/tile_classes.py`: 31 classes semânticas (grama, grama alta, água,
  árvore, flor, caminho, calçada, ponte, telhado, parede, janela, porta, placa,
  cerca, pisos, carpete, máquina, rocha, caverna, metal, ginásio, sombra) com
  paletas de 4 tons em luminância decrescente; tabela determinística por índice
  do atlas (tiles mais usados) e fallback por tileset/pixels para os 869 tiles.
- `tools/build_maps_from_pokered.py` colore cada tile pela classe e grava
  `classes` em `assets/data/gen1/map_tileset.json`; `assets/images/tilesets/
  gen1.png` regenerado com 122 cores e sem verde DMG dominante.
- `tools/colorize_gen1_tileset.py` virou auditoria (`atlas semântico OK`);
  `tools/render_map_evidence.py` gera 25 capturas em `docs/galeria/
  mapas_<mapa>.png`; 3 testes novos em `test/world_tileset_classes_test.dart`
  (classes completas, cores/hues dos tiles-chave, galeria); suíte em
  **1019 verdes**.

### Fase A — Paletas por espécie e treinador (concluída)

- `tools/generate_palettes.py` gera `assets/data/gen1/species_colors.json`
  (151 paletas SGB de `sgb_palettes.asm`/`MonsterPalettes`, 3 overrides
  `custom`, shiny derivado e 4 tons com luminância decrescente) e
  `assets/data/gen1/trainer_colors.json` (47 classes com paletas manuais).
- Runtime: `Species.palette/shinyPalette` e `TrainerDef.palette` carregados
  pelo `Gen1DataLoader`; `PaletteImageCache`/`PaletteImage` recolorizam
  exatamente os 4 tons DMG com cache por `asset + paleta` no modo COR e usam
  o PNG original no modo VERDE (`PaletteModeScope`). Aplicado em batalha,
  troca/captura, evolução, GPDex, time, resumo, PC, Hall da Fama, retratos e VS.
- Evidências antes/depois e galerias geradas por
  `tools/render_palette_evidence.py`; 8 testes novos em
  `test/palette_species_test.dart`; suíte em **1016 verdes**.

### Fase 7 — Consistência (concluída)

- Save v6: `SaveService._decodeState` valida a versão antes do checksum (saves
  antigos continuam registrando `lastDiscardedSaveVersion`), rejeita versões
  futuras e exige envelope `state` + checksum FNV-1a válido; remover o
  checksum ou gravar o estado solto não contorna mais a verificação.
- `options.dart` centraliza `defaultGameOptions`, `normalizeOptions`,
  `optionString` e `normalizeVolume`: `GameState` novo/fromJson e o controller
  completam defaults, limitam volumes a 0..1, descartam tipos inválidos sem
  crash e preservam opções válidas/desconhecidas. Defaults de acessibilidade,
  idioma, D-pad e ambiente agora ficam explícitos no estado inicial.
- Contrato de mapa→música: os 222 mapas usam 24 BGM de `songs.asm`, todas
  presentes no manifesto e no catálogo de 46 músicas; novo teste garante que
  todo `map.bgm` existe em `audio_manifest.json`.
- Docs sincronizados: D4 (COR/GBC padrão, VERDE/GB opcional), D5 (save v6),
  `ARTE.md`, `PENDENCIAS.md` (D-03 ≤ v5) e status/handoff.
- Quatro testes novos (`options_test`, `data_test` ×2, `gen1_maps_test`);
  suíte em **1008 verdes**, analyze limpo, auditorias de assets/áudio e
  paridade OK. APK release universal regerado (**37,7 MB**, 37.696.271 bytes,
  SHA-256 `27c514ff00d5cbd45c1080c396a0122efb81ce3e47dd2d38db7600a580eadc6e`).

### Fase 6 — Som (concluída)

- Novo `gb_sound.encode_ogg`: codifica em Vorbis, mede o pico real
  decodificado e reencoda com ganho menor até ficar em ≤ 0,90; usado por
  `render_cries`, `render_music`, `render_sfx` e `generate_audio`. Os 443 OGGs
  foram regerados e o pico máximo caiu de 1,50 (32 arquivos clipados) para
  **0,900**, mantendo o pacote em **11,73 MB** (limite 12 MB).
- Novo `tools/check_audio.py`: audita manifesto/arquivos, contagens (251
  gritos = 151 Gen 1 + 100 v1; 94 SFX; 48 BGM = 43 do Red + 5 v1; 11 jingles =
  7 do Red + 4 v1; 46 músicas do Red), orçamento, clipping, sample rate/canais
  e, com `--pokered`, os mapas dos 94 SFX, as 46 músicas de
  `audio/music/*.asm` e a `CryData`/151 gritos; roda no CI.
- `AudioService` agora respeita `entry.loop` na BGM e na retomada após jingle
  (temas de vitória e `bgm_intro_battle` não loopam) e usa geração por voz:
  corrige o vazamento da voz reservada 7 e a conclusão atrasada de voz
  roubada que liberava o som novo. `AudioplayersBackend` ganhou token por voz
  (preempção não descarta mais o SFX novo) e mantém o Future de loops pendente
  até `stopSfx`.
- `tools/render_sfx.py` sem a chave duplicada `sfx_move`; três testes novos de
  áudio; suíte em **1004 verdes**.

### Fase 5 — Animações de golpe e captura (concluída)

- Todos os 165 golpes com animação do Red usam o caminho fiel, inclusive os
  que têm só efeitos de tela (ex.: `CONFUSION`, `LEER`), via
  `Gen1AnimFrame.hasVisuals`; o contrato de compilação garante estímulo visual
  para jogador e inimigo em todos os golpes.
- Teste de contrato cobre os 38 códigos `SE_*` do compilador (33 presentes no
  JSON), com duração e átomos esperados; `_gen1AttackFx` ganhou guarda de
  `mounted` entre quadros.
- `reduceFlashes` agora limita também os clarões dos sprites (materialização,
  envio e transformação) e o flash de encontro no mundo: teto único
  `reducedFlashCap = 0.18` em `options.dart`, `FxLayerController.limitFlash` e
  `EncounterTransition.flashColor(..., reduced: true)`.
- Captura fiel corrigida: zero balanços toca apenas `TOSS_ANIM` + `POOF_ANIM`
  (sem esconder/mostrar o mon); fuga com balanços esconde (`HIDEPIC`) e mostra
  (`SHOWPIC`) ao quebrar; removidos os SFX duplicados de arremesso e bloqueio
  (treinador usa `sfx_faint_thud`, como no Red); os estouros da captura ficam
  centrados na esfera.
- Novos testes em `test/accessibility_test.dart`,
  `test/encounter_transition_test.dart` e `test/gen1_battle_anims_test.dart`
  (incluindo captura fiel com 0 e 1 balanço); suíte em **1001 verdes**.

### Fase 4 — Auditoria dos 151 Pokémon (concluída)

- Auditoria independente contra o `pret/pokered` confirmou as 151 espécies:
  sprites de frente (56×56), costas (32×32 exibidas em 64×64) e ícones (16×16)
  batem com o manifesto e os arquivos existem; stats, tipos, EXP, crescimento,
  evoluções (52 por nível, 16 por pedra, 4 por troca), learnsets, TMs/HMs e
  entradas de Pokédex (categoria, medidas e textos) estão completos e válidos.
- Novo `test/gen1_species_audit_test.dart` (2 testes) cruza espécies ×
  manifesto e fixa as âncoras de distribuição e espécies conhecidas (Mewtwo,
  Snorlax, Magikarp, Eevee e as 4 evoluções por troca); `battle_layout_test`
  ganhou a âncora de tamanho dos sprites da arena.
- Removido o resíduo v1 órfão `assets/data/abilities.json`. Criaturas, mapas e
  scripts v1 continuam versionados porque o `Data.load()` legado e os testes
  v1 ainda dependem deles; a aposentadoria fica para a limpeza final.

### Fase 0 — Baseline e higiene

- Baseline registrada: Flutter 3.47.7, 620 testes verdes, `flutter analyze`
  limpo.
- `assets/images/pokemon/` (42 MB) movida para `assets_src/pokemon_raw/`
  (fora do bundle) e 213 arquivos de lixo removidos; inventário em
  `docs/ARTE.md`.
- `lib/game/preload.dart` deixou de varrer o `AssetManifest`; agora usa uma
  allowlist explícita de UI.
- Novo `tools/check_assets.py`.
- `coverage/`, `test/failures/` e `tools/__pycache__` removidos do
  versionamento.

### Fase 2 — Núcleo Gen 1 (em andamento)

- **F48/F49 — portões da Ciclovia, Rota 22 e Rota 23:** os portões das Rotas
  16/18 bloqueiam a faixa central sem **BICICLETA**, o portão da Rota 22 exige a
  **Insígnia Rocha** e a Rota 23 aplica as 7 faixas de insígnias (Onda→Liga)
  tanto ao atravessar quanto ao conversar com guardas/nadadores, gravando as
  flags `event_passed_*badge_check`. Testes em `test/route_gates_test.dart` (4)
  e no mundo (`gen1_boot_test.dart`, 3); suíte em **989 verdes**.
- **F48/F49 — ajudantes do Prof. Carvalho:** os três cientistas dos portões
  (`TEXT_ROUTE2GATE_OAKS_AIDE`, `TEXT_ROUTE11GATE2F_OAKS_AIDE`,
  `TEXT_ROUTE15GATE2F_OAKS_AIDE`) agora usam o fluxo `OaksAideScript`: oferecem
  com SIM/NÃO e entregam uma vez **HM05 (FLASH)** com **10** espécies
  registradas, **ITEMFINDER** com **30** e **EXP.ALL** com **50**, recusando com
  a contagem atual e mostrando a explicação do item depois de recebido (flags
  `event_got_hm05`, `event_got_itemfinder`, `event_got_exp_all`). Testes em
  `test/oaks_aide_test.dart` (6) e no mundo (`gen1_boot_test.dart`); suíte em
  **982 verdes**.
- **F48/F49 — máquinas de bebidas e menina do Terraço de Celadon:** as três
  máquinas do Terraço (`TEXT_CELADONMARTROOF_VENDING_MACHINE1..3`) agora vendem
  **Fresh Water ¥200**, **Soda Pop ¥300** e **Lemonade ¥350**, debitando o
  dinheiro e tocando o som de item. A menina troca uma bebida por **TM13**
  (Fresh Water), **TM48** (Soda Pop) ou **TM49** (Lemonade), uma vez cada
  (`event_got_tm13/48/49`), listando só as bebidas que o jogador tem na ordem
  do Red e recusando sem consumir quando a TM já foi recebida. Testes em
  `test/celadon_mart_roof_test.dart` (10) e no mundo
  (`gen1_boot_test.dart`); suíte em **975 verdes**.
- **F48/F49 — guardas de Saffron (bebidas):** os quatro portões
  (`route_5_gate`..`route_8_gate`) agora bloqueiam a passagem até o jogador
  entregar **Fresh Water**, **Soda Pop** ou **Lemonade** (nessa ordem, como em
  `guard_drink_items.asm`). O guarda consome uma bebida, toca `jingle_key` e
  liga a flag global `BIT_GAVE_SAFFRON_GUARDS_DRINK`; depois disso agradece e
  libera todas as portas. Interagir com o guarda também entrega a bebida.
  Testes em `test/saffron_guards_test.dart` (5) e no mundo
  (`gen1_boot_test.dart`); suíte em **964 verdes**.
- **F48/F49 — prêmios do Cassino (moedas):** novo `assets/data/gen1/prizes.json`
  gerado por `build_data_from_pokered.py` a partir de `prizes.asm` e
  `prize_mon_levels.asm` (variante Red): as 3 placas do Cassino trocam moedas
  por Abra 180/nv 9, Clefairy 500/nv 8 e Nidorina 1200/nv 17; Dratini
  2800/nv 18, Scyther 5500/nv 25 e Porygon 9999/nv 26; TM23 Dragon Rage 3300,
  TM15 Hyper Beam 5500 e TM50 Substitute 7700. A troca exige a **COIN CASE**,
  confere saldo, debita moedas, dá o Pokémon/TM e bloqueia sem espaço na
  equipe/caixas. Testes em `test/game_corner_prizes_test.dart` (9); suíte em
  **958 verdes**.
- **F48/F49 — trocas dentro do jogo:** `assets/data/gen1/trades.json` (gerado
  por `build_data_from_pokered.py` de `data/events/trades.asm`) traz as 10
  trocas do Red, 9 ligadas ao `textId` do NPC pelos scripts
  (`DoInGameTradeDialogue`): Terry, Marcel, Sailor, Dux, Marc, Lola, Doris,
  Crinkles e Spot (ChikuChiku é a entrada não usada). O NPC oferece a troca com
  SIM/NÃO, exige a espécie na **equipe** (não aceita caixa), recusa sem a
  criatura certa, preserva o nível, aplica o apelido do NPC, registra a
  Pokédex, toca `sfx_trade`, repete falas por conjunto de diálogo
  (casual/feliz/evolução) e grava `event_traded_<id>` para não repetir. Textos
  localizados em `strings_pt.json`/`strings_en.json`. Testes em
  `test/in_game_trades_test.dart` (7); suíte em **949 verdes**.
- **F48/F49 — Zona do Safari (concluída):** o portão de Fuchsia cobra ¥500 e
  entrega **30 ESFERAS DE SAFARI** e **502 passos** (HUD `/500`, como no Red);
  a saída antecipada pergunta SIM/NÃO (devolvendo as esferas) e o fim do tempo
  ou das esferas toca `sfx_safari_pa`, marca `event_safari_game_over` e leva de
  volta ao portão. A batalha do Safari usa o menu
  `ESFERA×N / ISCA / PEDRA / FUGIR`, captura com a regra Ultra/Safari Ball,
  isca reduz a taxa pela metade, pedra dobra (limitada a 255), os fatores de
  isca/fuga decrescem por turno, o selvagem pode fugir pela fórmula de
  velocidade do Red, FUGIR sempre funciona e a batalha não envia criatura do
  jogador (sem sprite/HUD do jogador). Save ganhou `safariBalls`/
  `safariSteps`. Testes em `test/safari_zone_test.dart` (20); suíte em **942
  verdes**.
- **F48/F49 — eventos de campanha (Pacote do Carvalho, bicicleta, Snorlax, Eevee, fósseis e presentes):**
  novos scripts em `assets/scripts/gen1/` (36 no total, gerados por
  `tools/build_scripts_from_pokered.py`): `gen1_viridianmartclerk` entrega
  `oaks_parcel` uma vez e só abre a loja após `event_got_pokedex` (Oak consome
  o pacote e entrega `pokedex`); `gen1_pokemonfanclubchairmantext` entrega
  `bike_voucher` uma vez e `gen1_bikeshopclerk` troca pelo `bicycle`. O
  `SPRITE_SNORLAX` das Rotas 12/16 exige `poke_flute`, toca
  `sfx_pokeflute`, inicia batalha estática nível 30 e é removido do mapa ao
  vencer/capturar. Também entraram a Poké Bola de Eevee (nível 25) na Mansão
  de Celadon e a escolha exclusiva dos fósseis Cupular/Espiral do Monte Lua.
  Também entraram o revival dos três fósseis no laboratório de Cinnabar
  (nível 30), Hitmonlee/Hitmonchan no Dojô de Luta após vencer o mestre
  (nível 30), Lapras nível 25 na Silph Co 7F e o vendedor de Magikarp por
  ¥500 no Centro do Monte Lua, com os comandos `ifMoney`/`takeMoney` no motor
  de scripts. São 36 scripts no total, além de flags únicas
  `floor_item:<mapa>:<x>:<y>` para todos os itens de chão Gen 1. Testes em
  `test/gen1_scripts_test.dart`, `test/gen1_boot_test.dart`,
  `test/gen1_static_test.dart` e `test/gen1_maps_test.dart`; suíte em **915
  verdes**.
- **F51 — distorção por scanline (`SE_WAVY_SCREEN`) concluída:** `SE_WAVY_SCREEN`
  agora emite o átomo `wavy` (255 quadros, `ld c, $ff`) e o novo
  `lib/ui/fx/gen1_wavy_screen.dart` reproduz `AnimationWavyScreen` do Red com
  `WavyScreenLineOffsets` (32 linhas, -2..+2 px) descendo uma scanline por
  quadro. A cena é capturada uma vez (`RepaintBoundary` com chave no
  `BattleViewport`) e repintada em faixas horizontais por
  `Gen1WavyScreenPainter` sobre a arena; Psychic, Psywave e Night Shade usam o
  caminho fiel. Contrato em `test/gen1_battle_anims_test.dart` (tabela,
  duração, pintor e ativação em batalha); suíte em **904 verdes**.
- **F51 — partículas de tela fiéis:** novo `lib/ui/fx/gen1_particles.dart`
  (`Gen1ParticlePainter`) reproduz os OAMs de
  `engine/battle/animations.asm` nos tilesets `move_anim_0` (tile base `$31`):
  gotas de água (Surf/Mist/Toxic), pétalas (Petal Dance), folhas (Razor Leaf),
  bolas espirais (Focus Energy/Growth/Recover) e pilares de bolas subindo
  (Teleport/Sky Attack, inclusive vários pilares). `Gen1Atom.isParticleEffect`
  (`fx*`) alimenta o runtime, que anima `t` ao longo do quadro e escolhe o lado
  por `playerAttacking`; golpes só com partículas também usam o caminho fiel.
  Contrato em `test/gen1_battle_anims_test.dart` (catálogo + pintor de todos os
  tipos); suíte em **902 verdes**.
- **F51 — efeitos especiais de mon e captura fiéis:** `Gen1Atom` passou a
  carregar `Gen1MonTarget` (`attacker`/`defender`); os `SE_*_MON_PIC` seguem
  `hWhoseTurn` e os `SE_*_ENEMY_MON_*` usam `CallWithTurnFlipped`, como em
  `engine/battle/animations.asm`. O runtime anima
  `monSlideOff/HalfOff/Up/Down/DownAndHide`, investida (`monMoveHorizontally`/
  `monResetPosition`, usada por TACKLE/BODY_SLAM), `monSquish`, `monMinimize`,
  `monBounce` (SPLASH), `monTransform`, `monSubstitute`, `monBlink`,
  `monFlash`, `monShow`/`monHide` e `monShakeEnemyHud` no sprite do lado certo,
  mantendo o estado entre quadros e zerando com `_resetMonFx()` ao fim. A
  captura usa as animações auxiliares do Red (`TOSS`/`GREATTOSS`/`ULTRATOSS`,
  `POOF`, `HIDEPIC`, `SHAKE`, `SHOWPIC`, `BLOCKBALL`); golpes só com efeitos de
  mon também usam o caminho fiel. Contrato em
  `test/gen1_battle_anims_test.dart`; suíte em **900 verdes**.
- **F47 — HUD, menus, textos e GPDex (parcial):** HUD do Red com nível via
  sprite `hud_level` (`:L`), rótulo `HP:` localizado, barras flexíveis e
  HP atual/máx + EXP no jogador; menu `LUTAR/PKMN/MOCHILA/FUGIR`; textos de
  batalha centralizados em `battle_msg_*`/`strings_pt.json`/`strings_en.json`
  (eficácia, crítico, esquecimento de golpe e fallbacks de item/bola); GPDex
  em ordem da Pokédex nacional, ícones 16×16 de vistas/capturadas, `?` para
  desconhecidas e ficha sem corte (`AutoFitText`/`FittedBox`). Goldens de
  batalha regenerados em Linux nos 3 tamanhos (`test/goldens/battle/*.png`);
  `test/ui_matrix_test.dart` verde; suíte em **886 verdes**.
- **F47 — telas auxiliares ao Red:** a lista do time exibe o status
  (`OK/PSN/TOX/BRN/PAR/SLP/FRZ`) junto de HP/máx; o resumo ganhou status,
  `OT`/`IDNo.` e o atributo especial (`stat_special`); o PC segue a ordem do
  Red (`RETIRAR`, `DEPOSITAR`, `SOLTAR`, `TROCAR CAIXA`, `SAIR`); as falas da
  enfermeira passaram a usar `nurse_*` localizados em PT/EN. Testes em
  `test/party_summary_test.dart` e golden `goldens/party.png` regenerado.
- **F47 — transições de batalha do Red:** a varredura de entrada deixou de ser
  escolhida pela classe do treinador e passou a reproduzir
  `engine/battle/battle_transitions.asm`: três bits (treinador, inimigo ≥ 3
  níveis acima, mapa de masmorra) selecionam os 8 estilos originais
  (`DoubleCircle`, `Spiral` para dentro/fora, `Circle`, `HorizontalStripes`,
  `Shrink`, `VerticalStripes`, `Split`); a espiral abre para fora quando o
  inimigo é mais forte. Novo `dungeonMapIds`/`isDungeonMap` espelha
  `dungeon_maps.asm` (incluindo os mapas que o Red não reconhece). Testes em
  `test/hud_transition_test.dart`; suíte em **887 verdes**.
- **F51 — animações de golpe fiéis ao Red (165 golpes):** novo
  `assets/data/gen1/battle_anims.json` gerado de `animations.asm` +
  `data/battle_anims/*` (subanimações, frame blocks, base coords e tilesets) e
  tilesets `assets/images/fx/gen1_move_anim_0/1.png` importados de
  `gfx/battle/move_anim_0/1.png`. `lib/ui/fx/gen1_battle_anim.dart` reproduz
  `DrawFrameBlock` (transformações NORMAL/HFLIP/HVFLIP/COORDFLIP/REVERSE/ENEMY,
  modos 0–4, acúmulo de OAM e atrasos) e pinta com o offset de hardware do GB;
  a batalha usa o caminho fiel por golpe e mantém o fallback por tipo. Contrato
  em `test/gen1_battle_anims_test.dart`; suíte em **898 verdes**.
- **F51 — animação por golpe na Gen 1 (base):** o gerador passou a gravar `anim`
  em `assets/data/gen1/moves.json` a partir de tipo/categoria
  (`move_anim_category`). Antes os 165 golpes caíam todos em `contact`; agora
  fogo/água/grama/veneno/gelo e os tipos com reserva própria usam a família
  correta de `moveFxFor`; os 57 golpes de status passaram a ter subfamílias por
  efeito (`status_heal`, `status_sleep`, `status_poison`, `status_paralyze`,
  `status_confuse`, `status_up`, `status_down` e `status` genérico), usando
  `heal_shine`, `zzz_mid`, `poison_bubble`, `spark`, `confuse_star` e as setas
  do atlas. Todo golpe agora também toca o SFX correto desde o frame 0
  (`MoveFxSpec.sfx` + `MoveAnim.fromSpec`, incluindo `sfx_stat_up/down`,
  `sfx_heal` e `sfx_status*`), inclusive no modo sem animações. Novo contrato
  `test/gen1_move_anims_test.dart` valida os 165 golpes, SFX no manifesto,
  limites de frames/impacto e sprites do atlas; paridade do pokered continua
  OK. Suíte em **889 verdes**.
- **F47 — tela de VS por classe (parcial):** `TrainerKind`/`trainerKindFor`
  classificam por id, sprite e **classe** (`brock`, `lorelei`, `rival1`,
  `chief`, além de `Líder`/`Rival`/`Elite`/`Campeão` da v1);
  `TrainerVsBar` recebe `trainerClass` e escolhe fundo e rótulo localizados
  (`battle_vs_*` em PT/EN), inclusive com sprite genérico; `Battle.trainerClass`
  alimenta a tela de VS e a transição de encontro. Testes em
  `trainer_vs_test`, `encounter_transition_test` e `hud_transition_test`.
  Suíte em **876 verdes**.
- **F45 — itens, TMs/HMs e lojas (concluída):** ensino de TM/HM valida a
  compatibilidade da espécie por `tmhm` (`TmTeachStatus.incompatible`, sem
  consumir o item, inclusive espécies sem TMs); Full Restore (`curesAll`) cura
  status no `Battle` e na mochila; varas do Red (`old_rod`/`good_rod`/
  `super_rod`) habilitam a pesca e usam a tabela de água do mapa
  (`surfEncounterId`); golpes de campo exigem a insígnia certa do Red
  (Cut=Cascade, Fly=Thunder, Strength=Rainbow, Surf=Soul, Flash=Boulder);
  **Fly** só sai de mapa externo e leva às 11 cidades já visitadas, com flag
  `visited:<mapa>`, menu VOAR na pausa, `flyWarps` de `special_warps.asm` e
  strings PT/EN; testes de TM, loja, medicina e golpes de campo migrados para
  `Data.loadGen1()` (16 lojas e preços de TM de `tm_prices.asm`). Suíte em
  **873 verdes**.
- **F41 — ícones nativos 16×16 de party/PC:** `tools/import_assets.py --pokered`
  lê `data/pokemon/menu_icons.asm` e `data/icon_pointers.asm` e gera os 151
  ícones em `assets/images/pokemon/icons/` usando as 10 formas do Red (`mon`,
  `ball`, `helix`, `fairy`, `bird`, `water`, `bug`, `grass`, `snake`,
  `quadruped`), com transparência e paleta DMG; manifesto/`iconShape`/galeria
  atualizados. `Species.iconAsset`, lista do time, PC, troca em batalha e Hall
  da Fama usam os ícones nativos; golden `party` regenerado. Testes: **868
  verdes**.
- **F50-T6 — SFX expandidos e jingles de evento fiéis:** `tools/render_sfx.py`
  amplia para **94 SFX fiéis** (mundo, itens, insígnias, PC, cura de status,
  teleporte/voo, troca, Pokéflute, Safari, SS Anne, Pokédex, slots, fuga) e
  converte `jingle_badge`, `jingle_key`, `jingle_capture` e `jingle_levelup`
  nos SFX originais do Red (16 kHz); `tools/gb_sfx.py` aceita o canal 3 do
  Pokéflute. Runtime liga colisão/barranco/Força/Corte, itens, PC, ações de
  caixa e fuga. Áudio total **~11,73 MB** (404 entradas); contrato valida
  também todo literal `sfx_*`/`jingle_*` usado em `lib/`. Suíte em
  **867 verdes**.
- **F50-T5 — catálogo completo das músicas do Red:** `tools/render_music.py --all`
  passa a gerar as **46 faixas** de `audio/music/*.asm` — adicionadas bike, surf,
  Hall da Fama, encontros, `introbattle`, `unusedsong`, cura (`pkmnhealed`),
  `jigglypuffsong` e `credits` — com loops em par intro/loop, one-shots
  `loop: false` e jingles fiéis em 16 kHz. Runtime: Bicicleta toca
  `bgm_bikeriding` (e restaura o mapa), Hall da Fama usa `bgm_hall_of_fame`,
  créditos usam `jingle_credits`, cura usa `jingle_heal`. Áudio total
  **~11,42 MB** (orçamento de 12 MB). Testes: contrato de áudio valida o
  catálogo e a taxa dos jingles; suíte em **865 verdes**.
- **F50-T4 — músicas fiéis do Gen 1 por mapa:** `tools/render_music.py --all`
  agora gera **32 trilhas** de `audio/music/*.asm` — as 24 músicas de mapa de
  `data/maps/songs.asm`, título/batalhas e os 3 temas de vitória one-shot
  (`defeatedwildmon`/`defeatedtrainer`/`defeatedgymleader`) — reaproveitando a
  correção de `note_type` e `pitch_sweep` da F50-T3. `tools/build_maps_from_pokered.py`
  lê `data/maps/songs.asm` e atribui a música exata aos 222 mapas (Pallet,
  Cidades 1/2, Celadon, Cinnabar, Vermilion, Lavender, SS Anne, Safari Zone,
  Rotas 1–4, Ginásios, Game Corner, Oak's Lab, Torre Pokémon, Silph Co.,
  Masmorras etc.). Orçamento de áudio: 6 → **12 MB** (~9,72 MB atuais).
  Testes: contrato de áudio e `gen1_maps_test` cobrem as novas trilhas/bgm
  exato; suíte em **864 verdes**.

- `lib/core/`: RNG determinístico, tabela de tipos (82 entradas do pokered),
  estágios, stats/DVs/Stat Exp, dano, captura e as 6 curvas de experiência.
- 39 testes novos em `test/core/`.
- `tools/build_data_from_pokered.py`: gera `assets/data/gen1/` (151 espécies,
  165 golpes, tipos/matchups, 83 itens + 55 máquinas, 47 treinadores, 58 áreas
  selvagens) direto do pokered, de forma determinística.
- `tools/verify_parity.py`: regenera, compara e valida referências cruzadas.
- `test/gen1_data_test.dart` (11 testes): schema + paridade com `lib/core/`.
- `lib/core/status_gen1.dart`: sono, veneno/tóxico, queimadura, congelamento,
  paralisia e confusão conforme `core.asm`/`effects.asm`.
- `lib/core/turn_order_gen1.dart`: Quick Attack/Counter e desempate 128/256.
- 20 testes novos de status/ordem de turno.
- `lib/core/move_effect_gen1.dart`: matemática dos efeitos dos 165 golpes —
  status/stat/flinch/confusão com os limites exatos do pokered, multi-hit,
  dano fixo, OHKO, recuo/dreno/cura, Pay Day e flags. Efeitos dependentes de
  estado de batalha ficam em `deferredEffects` (Fase 3).
- 27 testes novos de efeitos; suíte em **721 verdes**.
- `lib/core/trainer_ai_gen1.dart`: escolha de golpe de
  `AIEnemyTrainerChooseMoves` (modificações 1–3 e penalidade do golpe
  desabilitado), `AIGetTypeEffectiveness` fiel ao Red (neutro 16 e só o
  primeiro par) e as 19 rotinas de classe de `ai_pointers.asm` (itens e troca,
  incluindo o bug do CooltrainerF).
- Dados: `moves.json` ganhou `effectId`; `trainers.json` ganhou
  `moveChoiceMods` e `ai` (rotina + usos), gerados de `move_choices.asm` e
  `ai_pointers.asm`, com validação em `verify_parity.py`.
- 20 testes novos de IA; suíte em **741 verdes**.
- `test/parity_test.dart`: âncoras do pokered (meta, matchups, `effectId` e IA
  por classe) e execução end-to-end de `tools/verify_parity.py` quando há
  checkout do pokered; o teste end-to-end é pulado sem ele. Suíte em
  **748 verdes**.

### P2-T7 — Remoção da Gen 3 (concluída)

- Gen 1 passa a ser o único ruleset ativo: `Controller` e `defaultRuleset`
  usam `gen1Ruleset`; a Gen 3 fica sem efeito até a remoção final.
- Shiny removido de `Creature`, eventos de batalha, `PixelImage` e das telas
  de pausa/PC.
- Item segurado removido: campo, serialização, `equipHeldItem`, bagas de fim
  de turno e a seleção de alvo no menu.
- Habilidades removidas: `Ability`, `Species.ability`, `GameData.abilities`,
  parser e validação de `abilities.json` e efeitos no motor de batalha.
- Naturezas, IV/EV Gen 3 e `Gen3Ruleset` removidos; o modelo usa só DVs e
  Stat Exp e `RulesetKind` só tem `gen1`.
- Save v5: `currentSaveVersion` vai a 5; saves v≤4 são descartados na leitura,
  apagados dos slots e avisados na tela inicial
  (`SaveService.lastDiscardedSaveVersion`); o envelope v5 leva `checksum`
  FNV-1a e saves adulterados são rejeitados.
- `species.json` passa a incluir `dex.textPages` com o texto original das 151
  entradas; `trainer_dialogue.json` traz 322 falas antes/fim/depois resolvidas
  de `text_far` e dos blocos locais de `scripts/`.
- `marts.json`: 16 lojas de `data/items/marts.asm` com o estoque resolvido para
  IDs de item/máquina, incluindo as 2 entradas não referenciadas; validação no
  `verify_parity.py` e âncora em `parity_test`.
- `trainer_instances.json`: 334 `object_event` com `OPP_*` dos mapas ligados à
  classe/party (`wTrainerNo`) e ao evento/falas via `dw_const` + `TrainerHeader`
  (310 regulares; 24 especiais sem header); validação no `verify_parity.py` e
  âncora em `parity_test`.
- Testes das features removidas saíram (`shiny_test`, `pause_held_item_test`,
  `abilities_test`, os quatro `*_gen3_test`) e `ruleset_test` foi reescrito
  para a Gen 1; suíte em **712 verdes**.
- `lib/game/battle.dart` passou a delegar dano a `DamageGen1` (piso 2/teto 999
  antes de STAB/tipo e rolagem só a partir de 2), estágios a `StatStages` e
  Velocidade/precisão às tabelas exatas do Red; o teste de teto foi corrigido
  para validar a ordem do pokered.

### P2-T2c — boot Gen 1 no app (concluído)

- `main.dart` passa a carregar `Data.loadGen1()`, `Maps.loadGen1()` e
  `Scripts.loadGen1()`: o build enviado já roda o conteúdo do Red.
- Novo início Gen 1: `GameState.newGen1Game()` abre em `reds_house_2f` com
  `potion`, `super_potion` e `poke_ball`, e retorno no quarto. `Controller`
  escolhe o início por `Data.isGen1`.
- O Oak de `oaks_lab` (`SPRITE_OAK`) entrega o inicial; `intro_home` só roda se
  existir na fonte ativa.
- Ícones de item reutilizam a arte v1 (`Item.iconFile`) para bolas/poções/TMs e
  o mundo/pré-carga caem em `items/potion.png` quando o id do Red não tem arte.
- Dicas novas para `pallet_town`, `oaks_lab`, `route_1` e mapas
  `*_pokecenter`.
- Encontros estáticos (`sprite: static`) voltam a aparecer: Poké Bola para
  `SPRITE_POKE_BALL` (Voltorb/Electrode) e aldeão para as aves/Mewtwo até a arte
  própria da Fase 3; o teste cobre `power_plant` e `cerulean_cave_b1f`.
- Save v6: `currentSaveVersion` vai a 6 e descarta os v5 de conteúdo v1.
- `test/gen1_boot_test.dart` (7 testes) cobre início, controller, Oak e ícones.
- Suíte em **809 verdes**.

### Conexões de borda (concluído)

- `world_game.dart` agora atravessa as conexões norte/sul/leste/oeste: ao tentar
  sair por uma borda, o jogador entra no mapa conectado no tile oposto, com o
  deslocamento em blocos do Red (`offset * 2`), e recusa a travessia quando o
  destino é sólido sem Surf.
- A troca usa `_crossTo` (sem o fade/SFX de warp das portas), carregando o
  mapa na hora e mantendo a direção do passo.
- `connectionEntry` centraliza a fórmula e é usada tanto pelo runtime quanto
  pelos testes; conexões simétricas (offset invertido no mapa de volta) são
  validadas sobre os 36 mapas com borda.
- `test/gen1_maps_test.dart` ganhou 3 testes: destino/offset de Pallet→Rota 1 e
  Cerúleo→Rota 4, simetria das 78 conexões (volta com offset invertido) e
  varredura garantindo entrada pisável (as 8 de água/correde ficam para
  Surf/tratamento próprio). `test/gen1_boot_test.dart` ganhou o teste de
  travessia real Pallet→Rota 1. Suíte em **813 verdes**.

### NPCs com movimento (concluído)

- Objetos com `movement: WALK` voltam a andar: a cada 1,2–3 s o NPC dá um passo
  na direção permitida pelo `range` (UP/DOWN/LEFT/RIGHT, UP_DOWN,
  LEFT_RIGHT ou ANY_DIR), limitado a 1 tile do ponto de origem.
- O passo respeita colisão, o jogador e outros NPCs; o movimento ambiente pausa
  em diálogo, batalha, cura e durante a perseguição de treinador.
- `RpgGame.wanderDirs` expõe o mapa de `range` → direções; teste em
  `test/world_visuals_test.dart`. Suíte em **814 verdes**.

### Linha de visão do treinador (concluído)

- `trainerSeesPlayer` reproduz `CheckSpriteCanSeePlayer` do Red: só engaja com
  o jogador na **mesma coluna** (cima/baixo) ou **mesma linha**
  (esquerda/direita), à frente e dentro do alcance. Antes uma tolerância de
  1 tile deixava treinadores verem na diagonal.
- Teste em `test/world_visuals_test.dart`. Suíte em **815 verdes**.

### Pedras de FORÇA (concluído)

- Objetos `SPRITE_BOULDER` passam a usar a arte própria
  (`assets/images/chars/boulder.png`) em vez do aldeão e não abrem diálogo
  normal. Com FORÇA, empurrar a pedra move pedra e jogador juntos uma casa,
  respeitando colisão, bordas e outros NPCs; sem FORÇA, a interação avisa que é
  preciso o golpe.
- `isBoulderNpc`, `npcSprite` e `boulderDestination` isolam a regra; o passo da
  pedra reaproveita a interpolação dos NPCs.
- `test/world_visuals_test.dart` cobre o reconhecimento, a arte e o destino; o
  teste de mapas confirma as pedras reais de Victory Road/Seafoam/Warden's
  House. Suíte em **817 verdes**.

### Caverna escura / FLASH (concluído)

- `MapDef.isDark` marca só `ROCK_TUNNEL_1F`/`ROCK_TUNNEL_B1F` (os únicos com
  `wMapPalOffset` no Red). O mundo aplica a paleta escura até o jogador ter
  FLASH; o Centro Pokémon interno da caverna continua iluminado.
- `test/gen1_maps_test.dart` valida as duas salas escuras, o centro e mapas
  abertos. Suíte em **819 verdes**.

### Barrancos (ledges) (concluído)

- O gerador lê `data/tilesets/ledge_tiles.asm`, marca cada tile 16×16 que
  contém um tile 8×8 de barranco e grava `ledges: [x, y, direção]` nas
  propriedades dos mapas `OVERWORLD` (26 mapas, 1688 barrancos).
- `MapDef.ledgeAt` expõe a direção; ao empurrar a direção de um barranco, o
  jogador pula o tile e cai duas casas à frente (os dois passos simulados do
  Red), desde que a queda seja andável. `ledgeHopOffset` desenha o arco.
- Testes: `world_visuals_test.dart` (arco e mapa real), `gen1_maps_test.dart`
  (barrancos só em OVERWORLD, sólidos e com queda andável) e
  `gen1_boot_test.dart` (salto real na Rota 1). Suíte em **823 verdes**.

### Árvores de CORTE (concluído)

- O gerador lê `data/tilesets/cut_tree_blocks.asm`, detecta os blocos
  `OVERWORLD` que contêm o tile 8×8 `$3D` (32 árvores em 15 mapas) e grava
  `cutTrees: [x, y, blocoX, blocoY, chão×4, colisão×4]`, já com o bloco
  substituto resolvido no atlas.
- `MapDef.cutTreeAt` encontra a árvore e `cutTree` troca o bloco 2×2 por chão,
  atualiza a colisão e remove a entrada. Com CORTE, a tecla A corta e mostra o
  aviso; sem o golpe, informa que é preciso CORTE.
- Os golpes de campo passaram a aceitar os ids do Red e da v1
  (`cut`/`corte`, `strength`/`forca`), corrigindo FORÇA/CORTE na Gen 1.
- Testes: `gen1_maps_test.dart` (só OVERWORLD, sólidas e casa da árvore vira
  chão), `field_moves_test.dart` (ids do Red) e `gen1_boot_test.dart` (corte
  real em Viridian). Suíte em **826 verdes**.

### Spinners (setas de movimento) (concluído)

- O gerador lê os `*ArrowTilePlayerMovement` de `scripts/*.asm`, resolve o
  mapa pelo header e grava `spinners: [x, y, "UUU..."]` com os passos forçados
  na ordem de execução. São 12 setas no Ginásio de Viridian e 43/16 nas bases
  da Equipe Rocket (B2F/B3F), todas validadas como andáveis.
- Ao pisar numa seta, `RpgGame` ignora o direcional, segue o caminho forçado e
  só volta a aceitar input no fim; cada passo respeita colisão/NPCs. O caminho
  é limpo ao trocar de mapa.
- Testes: `gen1_maps_test.dart` valida que só os 3 mapas do Red têm spinners e
  que todo passo é andável; `gen1_boot_test.dart` percorre a seta real de
  Viridian. Suíte em **828 verdes**.

### Eventos ocultos / itens escondidos (concluído)

- O gerador passou a ler `data/events/hidden_events.asm` e grava
  `hiddenEvents: [x, y, função, argumento]` nas propriedades dos 78 mapas que
  têm eventos ocultos (207 no total). Coordenadas fora do mapa (o item
  inacessível do Safari Gate) são descartadas.
- `MapDef.hiddenEventAt`/`HiddenEvent` expõem os eventos e a tecla A no tile à
  frente dispara `HiddenItems`: entrega o item, toca o SFX e grava a flag
  `hidden_item:<mapa>:<x>:<y>`, sem repetir depois. `hiddenItemFlag` centraliza
  a chave usada pelo runtime e pelos testes.
- O item oculto de Viridian (Potion) fica sob a árvore de CORTE, então o
  primeiro A pega o item e o segundo corta — como no Red, onde o evento oculto
  é checado antes da interação comum.
- PCs, bancos, caça-níqueis, moedas escondidas, interruptores da Mansão e o
  quiz de Cinnabar também já são tratados pelo runtime (ver seção seguinte).
- Testes: `gen1_maps_test.dart` valida os 52 itens ocultos, as 15 lixeiras, os
  limites e os ids em `Data.items`; `gen1_boot_test.dart` pega o Potion de
  Viridian uma única vez.

### Lixeiras, porta e estátuas do Ginásio (concluído)

- `GymTrashScript` implementado: a 1ª trava sorteia uma lixeira (0–14) e a 2ª
  usa a tabela `GymTrashCans` com o `AND`/`DEC` do Red, preservando o bug que
  pode apontar para a lixeira 0. Acertar as duas grava
  `EVENT_1ST_LOCK_OPENED`/`EVENT_2ND_LOCK_OPENED`; errar a 2ª reinicia tudo.
  A lógica pura ficou em `trashSecondCan`/`trashCanTarget`/`setTrashCanTarget`.
- O gerador resolve os blocos `$24` (fechado) e `$05` (aberto) da porta
  motorizada de Vermilion e grava `door: [x, y, fechado, aberto]`; os dois
  blocos entraram no atlas (866→868), sem novos tiles por mapa.
  `MapDef.setDoor` aplica chão/colisão e `_loadMap` reaplica pela flag do save.
- O gerador lê `data/maps/badge_maps.asm` e `LoadGymLeaderAndCityName` e grava
  `gym: {city, leader, badge}` nos 8 ginásios; a estátua responde só encarando
  para cima e lista o rival (e o jogador, se a insígnia já foi ganha).
- 6 testes novos (2 de mapa, 4 de runtime) cobrem tabela/bug, 1ª trava, porta e
  estátua. Suíte em **836 verdes**.

### PCs, moedas e caça-níqueis; Mansão e quiz (concluído)

- Os eventos ocultos restantes passaram a ter efeito no mundo:
  `OpenPokemonCenterPC`/`OpenRedsPC`/`BillsHousePC` abrem a tela do PC;
  `HiddenCoins` exige a COIN CASE, credita 10/20/100 (mantendo o bug do Red em
  que `coin_40` vale 20) e grava `hidden_coin:<mapa>:<x>:<y>`;
  `StartSlotMachine` gasta 1 moeda, gira as três roletas
  (`slot_machine_wheels.asm`) e paga o prêmio, além das mensagens de máquina
  quebrada/reservada/chaves de alguém.
- `PrintBenchGuyText` usa a tabela `BenchGuyTextPointers` (fala por mapa e
  direção LEFT, inclusive o caso da Silph já derrotada); `PrintCinnabarQuiz`
  abre o portão certo só na resposta correta e libera a luta em caso de erro;
  os interruptores da Mansão alternam os blocos 2×2 de `switchDoors` e gravam
  `EVENT_MANSION_SWITCH_ON`.
- O runtime cobre ainda os textos estáticos (livros, revistas, SNES, cartazes
  do laboratório, Dojô, Platô Indigo), os fósseis, os binóculos da Rota 15 e os
  Game Boys do Cable Club.
- `GameState` ganhou `coins` (teto 9999), `addCoins`/`spendCoins` e
  `hasCoinCase`; as listas puras `hiddenCoinAmount`, `slotMatchedSymbol` e
  `slotReward` ficam em `world_game.dart`.
- **Correção de colisão dos interiores:** o gerador passou a marcar cada tile
  16×16 pelo subtile 8×8 inferior esquerdo (o que o Red consulta nos pés), em
  vez de exigir os quatro subtiles passáveis. Isso destrava o piso de Centros
  Pokémon, Lojas, Cassino, Laboratório, Museu e Portões (143 mapas tiveram a
  colisão corrigida), sem alterar barrancos, árvores de CORTE ou spinners.
- Testes: 11 novos em `gen1_boot_test.dart` (PCs, moedas, caça-níqueis,
  Mansão, quiz, textos e banco) e os de mapa para portões e colisão. Suíte em
  **847 verdes**.

### P2-T2b — dados de itens (em andamento)

- `items.json` gerado ganhou `use` (rotina de `ItemUsePtrTable`), `category`,
  `pocket` e `effect` derivados de `engine/items/item_effects.asm`; as 55
  máquinas ganharam `teach`. `verify_parity.py` valida os campos e âncoras
  (Poção 20, Full Restore cura status, Max Revive 100%, Max Repel 250 passos).
- `test/gen1_data_test.dart` cobre uso, categorias, bolsos, efeitos e máquinas.
- `moves.json` ganhou `category`, `priority` (Quick Attack +1, Counter -1),
  `highCrit` (Karate Chop, Razor Leaf, Crabhammer, Slash) e `effects`
  declarativos derivados do efeito do pokered; os 20 efeitos de estado viram
  `deferred` e `verify_parity.py` garante a cobertura exata dessa lista.
- Corrigido `species.json`: o asm repete o tipo em monstros de tipo único
  (`FIRE, FIRE`); o gerador agora remove a duplicata (89 mono, 62 duais), pois
  o motor aplica a tabela em sequência e dobraria a efetividade. Paridade e
  testes garantem tipos únicos.
- `Growth` do runtime passou de 3 para as **6** curvas do Red
  (`medium_slow`, `slightly_fast`, `slightly_slow` incluídas); `Data.xpForLevel`
  delega a `ExpGen1` e mantém os ids v1 (`medium` = Medium Fast).
- Novo `Gen1DataAdapter` (`lib/game/data/gen1_adapter.dart`): converte os JSON
  crus de tipos, golpes, itens/máquinas e espécies para o runtime (snake_case,
  stats planos, evoluções, altura/peso em m e kg) e valida referências
  cruzadas. Também gera encontros (pesos de `probabilities.asm`, dex→slug),
  lojas (resolvendo TMs por id numérico), as 55 `TmDef`, as 47 classes de
  treinador (parties em slug, `moveChoiceMods` e IA), os 322 eventos de
  treinador e os 334 treinadores de mapa (`trainer_instances.json`: posição,
  classe/party e evento). Quatorze testes em `test/gen1_adapter_test.dart`; o
  carregador atual segue intocado.
- Esferas e medicina ficaram data-driven: `items.json` da Gen 1 traz
  `effect.ball` (poke/great/ultra/master/safari), `Item.ballKind` aceita tanto
  esse campo quanto os ids v1 (`ball_great`), e batalha/captura derivam
  `BallType`/sprite do item. Fora de batalha, `useMedicineOutside` trata
  cura/status/revive pelo `effect.kind`, em vez do id fixo `potion`
  (`pause_overlay.dart`). Testes em `test/data_test.dart` e
  `test/gen1_adapter_test.dart`; suíte em **737 verdes**.
- `lib/game/data/gen1_loader.dart`: monta um `GameData` completo a partir de
  `assets/data/gen1/` (com `text_pt.json`/`items_pt.json` e o novo
  `starters.json` gerado de `STARTER1..3`), incluindo os 334 treinadores de
  mapa chaveados pelo id do objeto (`event_beat_*` ou `trainer_<mapa>_<x>_<y>`).
  `Data.load(gen1: true)`/`Data.loadGen1()` habilitam a fonte Gen 1; o padrão
  segue na v1 até a migração dos mapas/scripts, que ainda apontam para ids
  antigos. Seis testes em `test/gen1_loader_test.dart`.
- `tools/build_maps_from_pokered.py`: gera os **222 mapas** do Red em
  `assets/maps/gen1/` (+ `index.json`) e o atlas `assets/images/tilesets/
  gen1.png` (hoje 868 tiles, 64 colunas, 16 px), com warps, conexões, objetos,
  itens
  (TMs/HMs resolvidas para `tmNN`/`hmNN`) e áreas selvagens. Os 12 encontros
  estáticos saem como NPC com `staticSpecies`/`staticLevel`; `--check` compara
  os 223 arquivos e o atlas.
- Clerks de loja viram `role: shop` + `shopId` (14 NPCs) e `SPRITE_NURSE` vira
  `role: nurse` (13); `Controller.startStatic` inicia a batalha dos 12
  encontros estáticos e marca `static:<npc>` ao vencer.
- `build_maps --ptbr /tmp/pokeazul-ptbr` usa a tradução pt-BR nos textos de
  NPCs/placas (393 NPCs com fala), decodificando os acentos do pokeazul.
- `MapDef` ganhou `tilesetImage`/`tilesetColumns`/`tilesetTileSize`; o loader
  Tiled aceita `base`, o `MapRenderCache` corta por coluna e `world_game.dart`
  pré-carrega/seleciona tilesets. `Maps.loadGen1()` carrega a fonte nova; 4
  testes em `test/gen1_maps_test.dart` + 1 em `test/gen1_static_test.dart`.
  Suíte em **749 verdes**.

### Fase 3 — arte (início)

- `tools/import_assets.py` converte as miniaturas RG em 151 frentes 56×56 e
  151 costas 32×32 com alpha binário e 4 tons DMG, usando o fallback
  `assets_src/pokemon_raw/` e marcando tudo como placeholder.
- `assets/images/pokemon/manifest.json` e as folhas `docs/galeria/front.png` e
  `back.png` documentam a conversão; `test/pokemon_assets_test.dart` valida os
  pares e dimensões.
- Batalha jogável: crítico ignora insígnias; tóxico usa o contador crescente
  1/16, 2/16…; paralisia total usa 63/256; captura usa BallFactor2 200 da
  Grande Esfera. Testes novos para os quatro casos; suíte em **731 verdes**.

### Retratos nativos de treinador (P-04, concluído)

- `tools/import_assets.py --pokered` importa os 45 PNGs de `gfx/trainers/` e
  grava os 47 retratos de classe em `assets/images/trainers/<número>.png`
  (56×56, 4 tons, fundo externo transparente), na ordem de
  `data/trainers/pic_pointers_money.asm`; `CHIEF` herda `SCIENTIST` e
  `UNUSED_JUGGLER` repete `JUGGLER`, como no Red.
- `assets/images/trainers/manifest.json` registra commit, classe e origem;
  `docs/galeria/trainers.png` serve de conferência.
- Runtime: `Gen1TrainerClass.portraitAsset`, `TrainerDef.portrait`,
  `Battle.trainerPortrait` e `TrainerVsBar.portrait`; a tela de VS prefere o
  retrato nativo (nearest neighbor) e cai no atlas FX quando ausente.
- `test/trainer_assets_test.dart` valida manifesto, tamanho, tons e
  transparência; suíte em **858 verdes**.

### SFX fiéis do Gen 1 (F50-T3, concluído)

- `tools/gb_music.py` ganha `square_note`/`noise_note`, `pitch_sweep` e
  leitura correta de `note_type speed, volume, fade` (incluindo onda).
- `tools/gb_sfx.py` + `tools/render_sfx.py --pokered --all` renderizam os
  **61** SFX do Red (UI, mundo, batalha, status, captura e categorias de golpe)
  em `assets/audio/sfx_*.ogg` (16 kHz, mono, Vorbis) com `source: pokered`.
- `tools/generate_audio.py --pokered` integra os SFX; sem pokered, preserva o
  áudio Gen 1. Áudio total: **~5,70 MB** (orçamento de 6 MB).
- Testes: contrato de áudio valida os 61 SFX fiéis; suíte em **862 verdes**.

### Músicas fiéis do Gen 1 (F50-T2, concluído)

- `tools/gb_music.py` lê `audio/music/*.asm` e sintetiza as quatro vozes do
  APU (pulso, onda e ruído), com `sound_call`/`sound_ret`/`sound_loop`,
  tempo, duty, envelope, vibrato e instrumentos de bateria; frequências de
  `audio/notes.asm` e semântica de `audio/engine_1.asm`.
- `tools/render_music.py --pokered --all` renderiza 11 trilhas representativas
  em pares `bgm_*_intro.ogg`/`bgm_*_loop.ogg` e substitui as faixas genéricas
  da v1: título, Rotas 1, Cidades 1, Floresta, Caverna, Planalto Índigo,
  batalha final, Pokécenter e batalhas selvagem/treinador/líder.
- `tools/generate_audio.py --pokered` integra músicas e gritos; sem pokered,
  preserva o áudio Gen 1. Orçamento de áudio: 2,5 → **6 MB** (~5,53 MB atuais).
- Limitação registrada: loop independente por canal no Red; o mix único pode
  ter emenda de fase. Quatro stems sincronizados ficam para a próxima
  iteração.
- Testes: contrato de áudio atualizado (intro/loop, órfãos, fonte `pokered` e
  ≤ 6 MB); suíte em **861 verdes**.

### Gritos fiéis do Gen 1 (F50-T1, concluído)

- `tools/gb_sound.py` sintetiza as quatro vozes do APU do DMG (pulso e ruído
  LFSR), com duty cycle fixo/rotativo, envelope de volume, modificadores de
  pitch/tempo e `sound_loop`, seguindo `audio/engine_1.asm`.
- `tools/render_cries.py --pokered` lê `data/pokemon/cries.asm` pelo
  `internalIndex`, renderiza os **151** gritos em
  `assets/audio/cry_<slug>.ogg` (16 kHz, mono, Vorbis) e mescla o
  `audio_manifest.json` com `source: pokered`.
- `tools/generate_audio.py --pokered` regenera os gritos; sem pokered,
  preserva os arquivos e entradas Gen 1. Orçamento de áudio: 1,5 → **2,5 MB**
  (~2,42 MB atuais; a F50-T2 elevou para 6 MB).
- `AudioService.cry('cry_$speciesId')` passa a encontrar os 151 ids do Gen 1
  (batalha, GPDex e mundo).
- `test/gen1_cries_test.dart` (2) valida entradas, unicidade, estágio e forma;
  suíte em **860 verdes**.

### P2-T2b — scripts de interação (início)

- `tools/build_scripts_from_pokered.py` traduz as rotinas de texto com efeito
  (`GiveItem`, `SetEvent`, `ResetEvent`, `RemoveItemByID`) para o formato do
  runtime. O CFG quebra rótulos em blocos básicos, segue desvios/`goto`,
  resolve texto pendente através dos pontos de junção e só gera quando todo o
  fluxo é reconhecido; instruções cosméticas (caixas de texto, toggles de NPC,
  som) são descartadas e o restante faz a rotina ser ignorada.
- 25 scripts gerados em `assets/scripts/gen1/` + `script_bindings.json`
  (`textId` → script), incluindo o jovem da Rota 1 (Poção), TM18, TM36, HM02,
  Master Ball, SS Ticket, Copycat (TM31), Mr. Fuji, Fuji da Torre, os fãs do
  clube e as três varas de pesca. `--check` e `verify_parity.py` comparam tudo
  byte a byte.
- `Scripts.loadGen1()` carrega os scripts e os vínculos; `Scripts.scriptForTextId`
  e `GameController._npcScript` executam o script de um NPC quando o `textId`
  tem efeito, mantendo `lines` como fallback. Placas também guardam o `textId`
  e executam o script vinculado antes do texto simples. Testes em
  `test/gen1_scripts_test.dart` (Poção e Vara Velha entregues uma única vez,
  inclusive recusa no “NÃO”).
- `YesNoChoice` virou um comando `choice` (SIM/NÃO) com os dois ramos
  compilados até o fim; rotinas sem objeto/signo nos mapas (como os
  interruptores da Mansão) não geram script. Trocas, coins, chamadas
  customizadas, `CheckEitherEventSet`, `GivePokemon` e leitura de coordenadas
  continuam descartados até serem modelados. Suíte em **754 verdes**.

### P2-T4b — Efeitos adiados no motor (em andamento)

- `Move.effectId` agora carrega o nome do efeito do pokered (`moves.json →
  effect`), tanto no loader v1 quanto no `Gen1DataLoader`.
- Novo `lib/core/volatile_gen1.dart`: Leech Seed (1/8), Substitute (1/4),
  barreiras (dano pela metade), bug B-02 do Focus Energy e sorteio/duração do
  Disable.
- `Battle` mantém estado volátil por lado e limpa na troca/desmaio. Já ligados:
  Reflect, Light Screen, Mist, Focus Energy, Haze, Leech Seed, Disable,
  Substitute e Rage. Rage trava o golpe e sobe o Ataque ao ser atingido; o menu
  de batalha desabilita golpes afetados por Disable.
- 7 testes em `test/core/volatile_gen1_test.dart` e 10 end-to-end em
  `test/battle_deferred_test.dart`.
- Segunda leva: **Charge** (Razor Wind, Solar Beam, Skull Bash, Sky Attack),
  **Fly/Dig** fora de alcance no turno de carga (só Swift acerta) e
  **Thrash/Petal Dance** repetindo 3–4 turnos e terminando em confusão. A IA
  também carrega/solta e repete. 5 testes em `test/battle_charge_test.dart`.
  Suíte em **775 verdes**.

### Splash — Pokébola estilo Red

- A tela de espera (Flutter e launch screen Android) deixa de mostrar a logo e
  passa a exibir uma **Pokébola** pixelada no estilo do Red, com
  `FilterQuality.none`.
- Novo `tools/make_pokeball.py` gera `assets/images/pokeball.png` (512×512) e
  os `splash_logo.png` das cinco densidades Android (200–800 px).

### Fase 1 — Documentação

- Documentação antiga apagada e reescrita do zero, orientada ao Pokémon Red.
- Cabeçalho de plano (`docs/PLANO.md`), decisões, fontes, glossário e
  pendências.
- Versão do projeto elevada para 2.0.0+1.
