# Changelog

Todas as mudanças relevantes do GPMON. O formato segue o
[Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/) e o
[Versionamento Semântico](https://semver.org/lang/pt-BR/).

A versão canônica fica em `pubspec.yaml` (`version: X.Y.Z+build`): `X.Y.Z` vira
o `versionName` e o número após `+` vira o `versionCode` do Android.

## [2.0.0] — em desenvolvimento

Build Android: `1`

Reescrita do projeto como **réplica do Pokémon Red (Gen 1)**. A versão 1.x
(100 criaturas originais, regras Gen 3) fica congelada na tag
`gpmon-v1.1.0-baseline`.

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
  (~2,42 MB atuais).
- `AudioService.cry('cry_$speciesId')` passa a encontrar os 151 ids do Gen 1
  (batalha, GPDex e mundo).
- `test/gen1_cries_test.dart` (2) valida entradas, unicidade, estágio e forma;
  suíte em **857 verdes**.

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
