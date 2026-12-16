# STATUS — GPMON 2.0 (réplica do Red)

Atualizado em 2026-12-15 · Responsável: DeepSeek (opencode)

**Branch:** `red-replica` · **Baseline:** tag `gpmon-v1.1.0-baseline` (f07de88)
**Versão:** 2.0.0+1 · **Fase atual:** Fase 2 — núcleo Gen 1 (em andamento)
**PARADO EM:** os **151 gritos fiéis do Gen 1** renderizados a partir de
`data/pokemon/cries.asm` + `audio/sfx/cry*.asm` e ligados ao manifesto/runtime
(F50-T1 concluída). Antes: sprites nativos do Red nas
151 espécies (`Species.dex`) e evolução por troca via **Cabo Link** (D15). As
decisões de assets/áudio/troca/conexões estão registradas (D13–D16). Antes: P2-T1 a P2-T7
concluídas e dados Gen 1 extraídos, incluindo os
334 treinadores de mapa ligados a classe/party/evento. Bolas e medicina fora de
batalha agora são data-driven. O motor jogável já
delega dano, estágios, Velocidade e precisão a `lib/core`. Iniciado o pipeline
de sprites da Fase 3. A tradução pt-BR foi gerada (`text_pt.json`,
`items_pt.json`) e o `Gen1DataLoader` monta um `GameData` completo de
`assets/data/gen1/`. Os 222 mapas do Red também já são gerados em
`assets/maps/gen1/` com atlas próprio (`gen1.png`, 868 tiles) e o
`Maps.loadGen1()` os carrega. Os 20 efeitos adiados já estão ligados ao
motor de batalha (`deferredEffects` → `Battle`).
**Novo:** o app (`main.dart`) passou a **subir na fonte Gen 1** (dados, mapas e
scripts), começa no quarto do Red (`reds_house_2f`) e o Oak do laboratório
entrega o inicial; itens sem ícone caem num fallback em vez de derrubar o boot.
O save v6 descarta os v5 antigos (conteúdo v1) para não carregar mapas que não
existem mais. O mundo agora **atravessa as conexões de borda** dos mapas com o
deslocamento em blocos do Red, entrando no tile oposto do mapa conectado, e
**pedras de FORÇA** se movem com o jogador; a Caverna de Pedra fica escura até
FLASH, os **barrancos** são pulados duas casas à frente, as **árvores de
CORTE** viram chão com o golpe e as **setas de movimento (spinners)** dos
ginásios/base Rocket forçam o caminho; os **itens ocultos** do Red são pegos
com A no tile certo e ficam gravados no save, as **lixeiras do Surge** abrem a
porta motorizada do ginásio e as **estátuas** mostram cidade/líder/insígnia;
PCs, **moedas e caça-níqueis**, bancos, interruptores da Mansão e o **quiz de
Cinnabar** já respondem no mundo. Os testes legados de conteúdo v1
continuam verdes via `Data.load()`
(padrão v1) até a aposentadoria da v1.

## Última verificação

| Comando | Resultado |
|---|---|
| `dart format .` | limpo |
| `flutter analyze` | 0 issues |
| `flutter test --concurrency=1` | **857 verdes** |
| `python3 tools/check_assets.py` | 0 erros, 14 avisos (arte legada) |
| `python3 tools/verify_parity.py --pokered /tmp/pokered` | OK |

## Fase 2 — o que já existe (`lib/core/`, Dart puro)

- `rng.dart` — `GameRng` injetável (`SeededGameRng`, `FixedGameRng`).
- `type_chart.dart` — tabela 15×15 com as **82 entradas** de
  `data/types/type_matchups.asm`; físico/especial por tipo.
- `stat_stages.dart` — tabela fixa da Gen 1 e precisão/evasão refletida.
- `stats_gen1.dart` — DVs (inclui DV de HP e DVs de treinador), Stat Exp,
  fórmula de HP/stats, teto 999.
- `damage_gen1.dart` — fórmula, STAB, efetividade sequencial, rolagem
  217–255, crítico por Velocidade base.
- `capture_gen1.dart` — algoritmo completo de `ItemUseBall` (Rand1/Rand2,
  fatores por bola, status, balanços 10/30/70).
- `exp_gen1.dart` — **6** curvas de `data/growth_rates.asm`, nível por exp e
  ganho de exp com bônus/divisão.
- `status_gen1.dart` — sono, veneno/tóxico, queimadura, congelamento,
  paralisia e confusão, com imunidades por tipo do golpe.
- `turn_order_gen1.dart` — Quick Attack primeiro, Counter por último, Velocidade
  com paralisia e desempate 128/256.
- `move_effect_gen1.dart` — status/stat/flinch/confusão, multi-hit, dano fixo
  (Super Fang, Psywave etc.), OHKO, recuo, dreno, cura, Pay Day e flags
  (Explosion, Hyper Beam, Swift, Splash). Os 20 efeitos que dependem de estado
  de batalha já estão ligados ao `Battle` (ver P2-T4b).
- `trainer_ai_gen1.dart` — `AIEnemyTrainerChooseMoves` com as modificações
  1–3, `AIGetTypeEffectiveness` (neutro 16 e só o primeiro par) e as 19 rotinas
  de classe de `ai_pointers.asm` (itens e troca, incluindo os bugs do Red).
- `volatile_gen1.dart` — matemática dos efeitos voláteis (Leech Seed 1/8,
  Substitute 1/4, barreiras cortando pela metade, bug B-02 do Focus Energy e
  duração/utilização do Disable).

Testes correspondentes em `test/core/` (113 testes).

### P2-T4b — efeitos adiados no motor (concluído)

- `Move.effectId` passa a guardar o nome do efeito do pokered (`moves.json →
  effect`), tanto no loader v1 quanto no `Gen1DataLoader`.
- O `Battle` mantém um estado volátil por lado (`_Volatile`): Reflect, Light
  Screen, Mist, Focus Energy, Leech Seed, Rage, Disable e Substitute. O estado
  é limpo ao trocar/desmaiar, como no Red.
- Já ligados: **Reflect**, **Light Screen** (dano físico/especial pela metade,
  ignorado por crítico), **Mist** (bloqueia quedas de atributo), **Focus
  Energy** (bug B-02), **Leech Seed** (drena 1/8 e cura o oponente; imune a
  Planta; bloqueado por Substitute; B-08 incrementa o contador de Toxic),
  **Haze** (limpa estágios/barreiras),
  **Disable** (1–7 turnos, menu desabilita o golpe), **Substitute** (custo de
  1/4, absorve dano/status) e **Rage** (trava o golpe e sobe o Ataque ao ser
  atingido).
- Golpes de dois turnos: **Charge** (Razor Wind, Solar Beam, Skull Bash e Sky
  Attack carregam e batem no turno seguinte, sem gastar PP de novo) e **Fly**
  (Fly/Dig saem de alcance no turno de carga; só Swift acerta). O estado é
  limpo na troca/desmaio.
- **Thrash/Petal Dance**: repete automaticamente por 3–4 turnos e termina em
  confusão. A IA também respeita carga e repetição.
- **Bide** acumula o dano por 2–3 turnos e devolve o dobro; **Metronome** sorteia
  qualquer golpe do jogo; **Mimic** copia um golpe do alvo para a própria lista;
  **Mirror Move** repete o último golpe do alvo.
- **Whirlwind/Roar/Teleport** encerram a batalha selvagem (falham contra
  treinador). **Conversion** troca o tipo do usuário por um dos seus golpes.
- **Transform** copia tipos, golpes (5 PP cada), atributos, estágios e nome do
  alvo até a troca; **Trapping** (Wrap/Bind/Fire Spin/Clamp) prende as duas
  partes por 2–5 turnos e repete o dano do primeiro golpe após o dano recorrente.
- Efeitos declarativos simples também estão no `Battle`: **dano fixo**
  (Sonic Boom, Dragon Rage, Seismic Toss, Night Shade, Psywave e Super Fang),
  **OHKO** (checagem de Velocidade), **Explosion/Selfdestruct** (usuário
  desmaia), **Hyper Beam** (recarga no turno seguinte, respeitando B-03),
  **Jump Kick** (1 de dano ao errar), **Swift** (nunca erra), **flinch**,
  **Recover/Softboiled/Rest** (cura e sono de 2 turnos) e **Pay Day** (moedas
  = nível × 2).
- `test/core/volatile_gen1_test.dart` (8), `test/battle_deferred_test.dart`
  (15), `test/battle_charge_test.dart` (5) e `test/battle_utility_test.dart`
  (21) end-to-end com dados Gen 1.

### Dados reais (P2-T2)

- `tools/build_data_from_pokered.py` gera 9 JSON determinísticos em
  `assets/data/gen1/`: 151 espécies, 165 golpes, 15 tipos/82 matchups,
  83 itens + 55 máquinas, 16 lojas, 47 treinadores, 322 falas de treinador,
  334 treinadores de mapa e 58 áreas selvagens.
- `moves.json` inclui `effectId`, categoria, prioridade (Quick Attack/Counter),
  `highCrit` (os 4 de `critical_hit_moves.asm`) e `effects` declarativos no
  formato do runtime (status, stat, multi-hit, recuo, dreno, dano fixo, OHKO e
  os 20 adiados); `trainers.json` inclui `moveChoiceMods` e `ai` (rotina +
  usos) por classe, lidos de `move_choices.asm` e `ai_pointers.asm`.
- `items.json` traz `use` (rotina de `ItemUsePtrTable`), `category`, `pocket`
  e `effect` (cura, status, revive, repelente, pedra, PP, captura etc.), além
  do `teach` das 55 máquinas. Falta só a descrição pt-BR para a troca de
  runtime.
- `species.json` colapsa o tipo repetido de monstros de tipo único (89 mono,
  62 duais); antes o motor aplicaria a efetividade duas vezes.
- `Growth` do runtime cobre as 6 curvas do Red e `Data.xpForLevel` delega a
  `ExpGen1`, sem mudar os ids v1 (`medium` = Medium Fast).
- `lib/game/data/gen1_adapter.dart` converte tipos, golpes, itens/máquinas,
  espécies, encontros (pesos 51/39/25/13/11/3), lojas, TMs, as 47 classes de
  treinador (parties em slug, `moveChoiceMods` e IA) e os 334 treinadores de
  mapa (classe/party/evento e falas) dos JSON crus para os tipos do runtime
  (ids `snake_case`, 6 curvas, evoluções e stats planos), expõe os 322 eventos
  de treinador com as páginas de fala achatadas e valida referências cruzadas;
  14 testes em `test/gen1_adapter_test.dart`, ainda sem trocar o carregador.
- `lib/game/data/gen1_loader.dart` monta o `GameData` completo de
  `assets/data/gen1/` (com `text_pt.json`/`items_pt.json` e o `starters.json`
  gerado de `STARTER1..3`): 151 espécies, 165 golpes, 83 itens + 55 máquinas,
  58 encontros, 16 lojas, 322 eventos e 334 `TrainerDef` chaveados pelo id do
  objeto de mapa; `Data.load(gen1: true)`/`Data.loadGen1()` selecionam a fonte.
  6 testes em `test/gen1_loader_test.dart`.
- `tools/build_maps_from_pokered.py` gera **222 mapas** em `assets/maps/gen1/`
  (+ `index.json`), no mesmo schema do loader Tiled, com `assets/images/
  tilesets/gen1.png` (868 tiles, 64 colunas, 16 px). Warps, conexões, objetos,
  itens (TMs resolvidas para `tmNN`) e áreas selvagens são extraídos do Red;
  os 12 encontros estáticos (Voltorb/Electrode/Zapdos, Mewtwo, Articuno,
  Moltres) saem como NPC com `staticSpecies`/`staticLevel` em vez de treinador.
  Lojas (14) e enfermeiras (13) são inferidas pelo label do script/`SPRITE_NURSE`
  e já abrem loja/cura; o `Controller.startStatic` inicia a batalha do encontro
  estático e marca `static:<npc>` ao vencer. `Maps.loadGen1()` carrega essa
  fonte; `MapRenderCache` e `world_game.dart` já usam as colunas/tileset por
  mapa. NPCs e placas usam a tradução pt-BR de `pokeazul-ptbr` (393 NPCs com
  fala). 8 testes em `test/gen1_maps_test.dart` + 1 em
  `test/gen1_static_test.dart`.
- `tools/verify_parity.py` regenera, compara e valida referências cruzadas.
- `tools/build_scripts_from_pokered.py` gera 25 scripts de efeito em
  `assets/scripts/gen1/` (+ `script_bindings.json`, `textId` → script) para
  itens, TMs/HMs e flags (Poção da Rota 1, TM18/TM31/TM36, HM02, Master Ball,
  SS Ticket, Mr. Fuji etc.), com `--check` e validação no `verify_parity.py`.
  `Scripts.loadGen1()` carrega scripts + vínculos e o `Controller` executa o
  script quando o `textId` do NPC ou da placa tem efeito; escolhas SIM/NÃO já
  são traduzidas para `choice`, enquanto trocas e coins ainda são descartados.
- `trainer_instances.json` liga cada `object_event` com `OPP_*` dos mapas à
  classe/party do `wTrainerNo` e ao evento de treinador (310 regulares com
  header; 24 especiais como líderes e rivais sem `TrainerHeader`).
- `species.json` agora traz o texto original das 151 entradas de Pokédex em
  `dex.textPages`; `trainer_dialogue.json` traz as falas antes/fim/depois das
  322 batalhas de treinador, resolvendo `text_far` e blocos locais dos scripts.
- `test/parity_test.dart` (9 testes): âncoras do pokered que rodam sempre
  (meta, matchups, `effectId`, IA por classe, lojas, falas/Pokédex e
  instâncias de treinador) e execução end-to-end do
  `verify_parity.py` quando há um checkout do pokered (`POKERED`, `/tmp/pokered`
  ou `assets_src/pokered`); sem ele o teste end-to-end é pulado.
- `test/gen1_data_test.dart` (11 testes) valida schema e paridade com
  `TypeChart`/`ExpGen1`.
- O runtime padrão ainda lê os JSON v1 em `assets/data/*.json`; a fonte Gen 1
  já carrega via `Data.load(gen1: true)`. Virar o padrão e remover a v1 exige
  migrar `assets/maps/` e `assets/scripts/`, que ainda referenciam espécies e
  treinadores da v1 (`brasito`, `caio`), para os ids do Red (P2-T2b/Fase 3).

### P2-T7 — remoção da Gen 3 (concluída)

- Gen 1 é o único ruleset ativo: `Controller` e `defaultRuleset` não usam mais
  `gen3Ruleset`; testes que dependiam do padrão foram ajustados.
- Shiny removido de modelo, batalha, UI (paleta alternativa) e save.
- Item segurado e bagas de fim de turno removidos do modelo, da batalha e do
  menu; `equipHeldItem` e os testes correspondentes saíram.
- Habilidades removidas: `Ability`, `Species.ability`, `GameData.abilities`,
  o parser de `abilities.json`, os efeitos no motor e a ficha do menu.
- Naturezas, IV/EV Gen 3 e `Gen3Ruleset` removidos: o modelo guarda apenas DVs
  e Stat Exp, `RulesetKind` só tem `gen1` e o save fica enxuto.
- Save v6: `GameState.currentSaveVersion = 6`; saves v≤5 (incluindo o formato
  v1, as chaves legadas e os v5 de conteúdo v1) são descartados na leitura,
  apagados dos slots e avisados na tela inicial
  (`lastDiscardedSaveVersion`). O envelope leva `checksum` FNV-1a e saves
  adulterados são rejeitados.
- `assets/data/abilities.json` ficou órfão; será apagado junto com a limpeza
  final dos dados antigos.

### Fase 3 — sprites nativos (concluído)

- `tools/import_assets.py --pokered /tmp/pokered` importa os 151 originais de
  `gfx/pokemon/front/` (40/48/56) e `gfx/pokemon/back/` (32×32) **sem**
  reamostragem: fundo externo vira transparente por flood fill a partir das
  bordas (brancos internos preservados), frente centralizada na horizontal e
  alinhada pela base em 56×56, costas em 32×32, 4 tons mapeados para a paleta
  DMG canônica.
- `assets/images/pokemon/manifest.json` registra o commit do pokered
  (`1982c0c…`), a fonte de cada arquivo e `frontPlaceholder`/`backPlaceholder`
  = false. O modo fallback RG do script continua disponível.
- `Species` ganhou `dex` (1..151) e `frontAsset`/`backAsset`/`iconAsset`
  passam a apontar para `assets/images/pokemon/{front,back}/<dex>.png`; o
  conteúdo v1 (`dex = 0`) continua usando `assets/images/creatures/`.
- `Gen1Adapter.parseSpecies` preenche `dex` com `dexNumber`; batalha, GPDex,
  PC, time e final usam os sprites novos sem mudança de layout.
- `test/pokemon_assets_test.dart` valida os 151 pares, dimensões, ≤4 tons
  opacos, alfa binário e transparência; `test/gen1_loader_test.dart` valida que
  as 151 espécies apontam para arquivos existentes.
### Evolução por troca — Cabo Link (D15, concluído)

- `Item.isLinkCable`/`Species.tradeEvolution` e `EvolutionLogic.useStone`
  aceitam o item-chave reutilizável **Cabo Link** (`link_cable`), que evolui
  Kadabra→Alakazam, Machoke→Machamp, Graveler→Golem e Haunter→Gengar
  preservando a fração de HP e aprendendo os golpes do nível.
- O item é injetado pelo `Gen1DataLoader` (não altera os JSON gerados) e o
  novo jogo Gen 1 começa com 1 unidade; a mochila usa a fase de pedra sem
  consumir o cabo. Textos `pause_cable_who` em PT/EN.
- `test/trade_evolution_test.dart` (6 testes) cobre o item, as quatro espécies
  e a recusa em quem não evolui por troca.

- Layout de batalha: frente inimiga desenhada em **56×56** e costas do jogador
  em **64×64** (32×32 nativo em 2×). `BattleLayout.enemySpriteSize/
  playerSpriteSize`, as posições em `battle_overlay.dart` e a plataforma
  (ancorada nos pés) acompanham; goldens de batalha dos 3 tamanhos regenerados
  em Linux (`test/goldens/battle/*.png`).

### P2-T2c — boot Gen 1 no app (concluído)

- `main.dart` carrega `Data.loadGen1()`, `Maps.loadGen1()` e
  `Scripts.loadGen1()`: o jogo enviado já é o Red.
- `GameState.newGen1Game()` inicia em `reds_house_2f` (x 3, y 2) com os itens do
  Red (`potion`, `super_potion`, `poke_ball`) e ponto de retorno no quarto.
- `Controller` escolhe o início por `Data.isGen1`; `onGameReady` pula
  `intro_home` quando o script não existe na fonte ativa.
- O Oak de `oaks_lab` (`SPRITE_OAK`) é tratado como `prof` e entrega o inicial
  pelo menu de `Data.starters`.
- Ícones: `Item.iconFile` reusa a arte v1 para bolas/poções/TMs/HMs; o mundo e a
  pré-carga caem em `items/potion.png` quando o id do Red não tem arte, em vez
  de abortar o boot.
- Dicas contextuais cobrem `pallet_town`, `oaks_lab`, `route_1` e qualquer mapa
  `*_pokecenter`.
- Encontros estáticos (`sprite: static`) voltam a ser desenhados: Poké Bola para
  `SPRITE_POKE_BALL` (Voltorb/Electrode) e aldeão para aves/Mewtwo como
  placeholder até a Fase 3; o teste cobre `power_plant` e `cerulean_cave_b1f`.
- Save v6: saves v≤5 (conteúdo v1) são descartados na leitura para não tentar
  abrir mapas v1 que não existem na fonte Gen 1.

### Conexões de borda (concluído)

- `world_game.dart` detecta a saída pela borda e carrega o mapa conectado,
  posicionando o jogador no tile oposto com o deslocamento em blocos do Red
  (`offset * 2`). A travessia é imediata (`_crossTo`, sem fade/SFX de warp) e
  recusada se o tile de entrada for sólido sem Surf.
- `connectionEntry` (função pura) centraliza a fórmula e serve de base para os
  testes; as 78 conexões são simétricas (mapa de volta com offset invertido).
- `test/gen1_maps_test.dart` cobre Pallet→Rota 1, Cerúleo→Rota 4 (offset),
  simetria ida/volta e varre as 36 bordas garantindo destino existente e
  entrada pisável; `test/gen1_boot_test.dart` atravessa a borda no mundo real.
  As 8 conexões sobre água/correde continuam dependendo de Surf/tratamento
  próprio.

### NPCs em movimento (concluído)

- Objetos `movement: WALK` dão passos curtos (1 tile em torno da origem) nas
  direções do `range`, respeitando colisão, jogador e outros NPCs; o movimento
  pausa em diálogo/batalha/cura e durante a perseguição de treinador.
- `RpgGame.wanderDirs` mapeia `range` (UP/DOWN/LEFT/RIGHT, `UP_DOWN`,
  `LEFT_RIGHT`, `ANY_DIR`) para direções e é coberto por
  `test/world_visuals_test.dart`.

### Linha de visão do treinador (concluído)

- `trainerSeesPlayer` segue `CheckSpriteCanSeePlayer`: mesma coluna/linha, à
  frente e dentro do alcance (sem visão diagonal), coberto por
  `test/world_visuals_test.dart`.

### Pedras de FORÇA (concluído)

- Objetos `SPRITE_BOULDER` usam `chars/boulder.png`, não abrem diálogo comum e,
  com FORÇA, são empurrados junto com o jogador uma casa por vez, respeitando
  colisão, bordas e outros NPCs. Sem o golpe, a interação avisa que é preciso
  FORÇA.
- `isBoulderNpc`, `npcSprite` e `boulderDestination` isolam a regra;
  `test/world_visuals_test.dart` e o teste de mapas cobrem as pedras reais de
  Victory Road/Seafoam/Warden's House.

### Caverna escura / FLASH (concluído)

- `MapDef.isDark` marca só `ROCK_TUNNEL_1F`/`ROCK_TUNNEL_B1F`; o mundo escurece
  a tela até o jogador ter FLASH, mantendo iluminado o Centro Pokémon interno.
  Coberto pelo teste de mapas.

### Barrancos (ledges) (concluído)

- O gerador lê `ledge_tiles.asm` e grava `ledges: [x, y, direção]` nos 26 mapas
  `OVERWORLD` (1688 tiles). `MapDef.ledgeAt` expõe a direção e o jogador pula o
  barranco caindo duas casas à frente quando a queda é andável; o arco do salto
  vem de `ledgeHopOffset`.
- Coberto por `world_visuals_test.dart`, `gen1_maps_test.dart` (só OVERWORLD,
  sólidos e com queda andável) e `gen1_boot_test.dart` (salto na Rota 1).

### Árvores de CORTE (concluído)

- O gerador lê `cut_tree_blocks.asm` e grava `cutTrees` nos 15 mapas
  `OVERWORLD` afetados (32 árvores). `MapDef.cutTreeAt` localiza a árvore e
  `cutTree` troca o bloco 2×2 por chão e libera a passagem; sem CORTE a
  interação avisa. Os golpes de campo aceitam `cut`/`corte` e
  `strength`/`forca` (ids do Red e da v1).
- Coberto por `gen1_maps_test.dart`, `field_moves_test.dart` e
  `gen1_boot_test.dart` (corte real em Viridian).

### Spinners (setas de movimento) (concluído)

- O gerador lê os `*ArrowTilePlayerMovement` dos scripts e grava
  `spinners: [x, y, sequência]` nos três mapas do Red que usam setas (Ginásio
  de Viridian e bases Rocket B2F/B3F). Ao pisar na seta, o jogador percorre o
  caminho forçado sem input até o fim.
- Coberto por `gen1_maps_test.dart` (só os 3 mapas, caminho andável) e
  `gen1_boot_test.dart` (seta real de Viridian).

### Eventos ocultos / itens escondidos (concluído)

- O gerador lê `data/events/hidden_events.asm` e grava
  `hiddenEvents: [x, y, função, argumento]` nos 78 mapas do Red que os usam
  (207 eventos, já sem os fora dos limites do mapa). O argumento vira id de
  item, índice de lixeira ou direção, conforme a função.
- `MapDef.hiddenEventAt` e `HiddenEvent` expõem os eventos; a tecla A no tile à
  frente dispara `HiddenItems`, entrega o item e grava a flag
  `hidden_item:<mapa>:<x>:<y>` no save (52 itens, sem repetir).
- `hiddenItemFlag` isola a chave da flag; `gen1_maps_test.dart` valida os 52
  itens/15 lixeiras, limites e ids em `Data.items`, e `gen1_boot_test.dart`
  pega o Potion oculto de Viridian (que fica sob a árvore de CORTE) uma vez.
- As demais funções têm efeito no mundo: `OpenPokemonCenterPC`/`OpenRedsPC`/
  `BillsHousePC` abrem o PC; `HiddenCoins` usa a COIN CASE e credita
  10/20/100 (mantendo `coin_40` valendo 20); `StartSlotMachine` gasta 1 moeda,
  gira as três roletas e paga o prêmio, além das máquinas especiais;
  `PrintBenchGuyText` fala pela tabela do mapa; `PrintCinnabarQuiz` abre o
  portão correspondente; os interruptores da Mansão alternam `switchDoors`
  (`EVENT_MANSION_SWITCH_ON`). Livros, revistas, SNES, fósseis, binóculos e
  Game Boys também respondem.
- `GameState.coins` (teto 9999) com `addCoins`/`spendCoins`/`hasCoinCase`;
  `hiddenCoinAmount`, `slotMatchedSymbol` e `slotReward` isolam as regras.
- **Colisão dos interiores:** o gerador passou a usar o subtile 8×8 inferior
  esquerdo de cada tile 16×16 (o consultado nos pés pelo Red) em vez de exigir
  os quatro subtiles passáveis. Isso corrigiu o piso de Centros Pokémon,
  Lojas, Cassino, Laboratório, Museu e Portões (143 mapas), sem mexer em
  barrancos, árvores de CORTE ou spinners.

### Portões do quiz de Cinnabar (concluído)

- `gymGates` guarda os quatro tiles do bloco trancado e do bloco aberto; o
  teste valida que todo bloco trancado tem ao menos uma casa sólida e que o
  acerto grava `EVENT_CINNABAR_GYM_GATE<n>_UNLOCKED` e abre as quatro.
- A porta de Vermilion, os interruptores da Mansão e os portões de Cinnabar
  usam a mesma regra de colisão do mapa base.
- Testes: 11 em `gen1_boot_test.dart` (PCs, moedas, caça-níqueis, Mansão,
  quiz, textos e banco) e o teste de portões em `gen1_maps_test.dart`. Suíte em
  **855 verdes**.

### Lixeiras, porta e estátuas do Ginásio (concluído)

- `GymTrashScript`: a 1ª trava sorteia 0–14 na primeira lixeira usada, a 2ª sai
  da tabela `GymTrashCans` com o `AND`/`DEC` do Red — inclusive o bug que faz
  `random & mask == 0` apontar para a lixeira 0. Acertar grava
  `EVENT_1ST_LOCK_OPENED`; acertar a 2ª grava `EVENT_2ND_LOCK_OPENED`; errar a
  2ª reinicia as travas. `trashSecondCan`/`trashCanTarget` isolam a lógica pura
  testada com valores fixos.
- O gerador resolve os blocos `$24` (fechado) e `$05` (aberto) da porta
  motorizada de Vermilion e grava `door: [x, y, fechado, aberto]`; os dois
  blocos entraram no atlas (866→868), sem novos tiles por mapa.
  `MapDef.setDoor` troca o chão e a colisão; `_loadMap` reaplica o estado a
  partir da flag do save.
- O gerador lê `data/maps/badge_maps.asm` e `LoadGymLeaderAndCityName` dos
  scripts e grava `gym: {city, leader, badge}` nos 8 ginásios. A estátua só
  responde encarando para cima e mostra o rival (e o jogador, se já venceu).
- Testes: 2 em `gen1_maps_test.dart` (ginásios e porta) e 4 em
  `gen1_boot_test.dart` (tabela/bug, 1ª trava, porta, estátua). Suíte em
  **855 verdes**.

### Gritos fiéis do Gen 1 (F50-T1, concluído)

- `tools/gb_sound.py` sintetiza as quatro vozes do APU do DMG (pulso e ruído):
  duty cycle fixo e rotativo, envelope de volume, modificadores de pitch/tempo,
  loop e tabela de notas dos scripts `audio/sfx/cry*.asm`.
- `tools/render_cries.py --pokered` lê `data/pokemon/cries.asm` pelo
  `internalIndex` de `assets/data/gen1/species.json`, renderiza os **151**
  gritos em `assets/audio/cry_<slug>.ogg` (16 kHz, mono, Vorbis) e mescla as
  entradas no `audio_manifest.json` com `source: pokered`.
- `tools/generate_audio.py --pokered` também regenera os gritos; sem o
  parâmetro, preserva os OGGs e entradas Gen 1 em vez de apagá-los.
- O runtime já pedia `cry_$speciesId`: os 151 ids do Gen 1 agora existem, então
  batalha, GPDex e mundo tocam o grito correto. Orçamento de áudio ajustado de
  1,5 MB para **2,5 MB** (total atual ~2,42 MB).
- `test/gen1_cries_test.dart` (2) valida as 151 entradas, unicidade, estágio e
  forma; suíte em **857 verdes**.

## Fase 2 — o que falta

- **P2-T2b** tradução pt-BR, loader Gen 1 e mapas (`assets/maps/gen1/`) prontos;
  scripts de efeito já gerados (25) com vínculos `textId` → script; o app já
  sobe na Gen 1 (P2-T2c). Falta **aposentar a v1**: migrar os 57 arquivos de
  teste legados e `assets/maps/`/`assets/scripts/` para os ids do Red, completar
  os scripts (trocas/coins/chamadas customizadas) e gerar a arte de itens.
- **P2-T4b concluída:** os 20 efeitos adiados já estão no motor (Reflect, Light
  Screen, Mist, Focus Energy, Leech Seed, Haze, Disable, Substitute, Rage,
  Charge, Fly, Thrash/Petal Dance, Bide, Metronome, Mimic, Mirror Move,
  Whirlwind/Roar/Teleport, Conversion, Transform e trapping).

## Pendências

Ver [`PENDENCIAS.md`](PENDENCIAS.md).
