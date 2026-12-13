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
  gen1.png` (866 tiles, 64 colunas, 16 px), com warps, conexões, objetos, itens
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
