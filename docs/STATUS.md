# STATUS — GPMON 2.0 (réplica do Red)

Atualizado em 2026-12-13 · Responsável: DeepSeek (opencode)

**Branch:** `red-replica` · **Baseline:** tag `gpmon-v1.1.0-baseline` (f07de88)
**Versão:** 2.0.0+1 · **Fase atual:** Fase 2 — núcleo Gen 1 (em andamento)
**PARADO EM:** P2-T1 a P2-T7 concluídas e dados Gen 1 extraídos, incluindo os
334 treinadores de mapa ligados a classe/party/evento. Bolas e medicina fora de
batalha agora são data-driven. O motor jogável já
delega dano, estágios, Velocidade e precisão a `lib/core`. Iniciado o pipeline
de sprites da Fase 3. A tradução pt-BR foi gerada (`text_pt.json`,
`items_pt.json`) e o `Gen1DataLoader` monta um `GameData` completo de
`assets/data/gen1/`. Os 222 mapas do Red também já são gerados em
`assets/maps/gen1/` com atlas próprio (`gen1.png`, 866 tiles) e o
`Maps.loadGen1()` os carrega. Os 20 efeitos adiados já estão ligados ao
motor de batalha (`deferredEffects` → `Battle`).
**Novo:** o app (`main.dart`) passou a **subir na fonte Gen 1** (dados, mapas e
scripts), começa no quarto do Red (`reds_house_2f`) e o Oak do laboratório
entrega o inicial; itens sem ícone caem num fallback em vez de derrubar o boot.
O save v6 descarta os v5 antigos (conteúdo v1) para não carregar mapas que não
existem mais. Os testes legados de conteúdo v1 continuam verdes via
`Data.load()` (padrão v1) até a aposentadoria da v1.

## Última verificação

| Comando | Resultado |
|---|---|
| `dart format .` | limpo |
| `flutter analyze` | 0 issues |
| `flutter test --concurrency=1` | **809 verdes** |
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
  tilesets/gen1.png` (866 tiles, 64 colunas, 16 px). Warps, conexões, objetos,
  itens (TMs resolvidas para `tmNN`) e áreas selvagens são extraídos do Red;
  os 12 encontros estáticos (Voltorb/Electrode/Zapdos, Mewtwo, Articuno,
  Moltres) saem como NPC com `staticSpecies`/`staticLevel` em vez de treinador.
  Lojas (14) e enfermeiras (13) são inferidas pelo label do script/`SPRITE_NURSE`
  e já abrem loja/cura; o `Controller.startStatic` inicia a batalha do encontro
  estático e marca `static:<npc>` ao vencer. `Maps.loadGen1()` carrega essa
  fonte; `MapRenderCache` e `world_game.dart` já usam as colunas/tileset por
  mapa. NPCs e placas usam a tradução pt-BR de `pokeazul-ptbr` (393 NPCs com
  fala). 5 testes em `test/gen1_maps_test.dart` + 1 em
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

### Fase 3 — arte (início)

- `tools/import_assets.py` gera 151 frentes 56×56 e 151 costas 32×32 a partir
  das miniaturas RG (`assets_src/pokemon_raw/`), com alpha binário, redução
  vizinho-mais-próximo e quantização nos 4 tons DMG.
- Cada sprite é marcado como placeholder (`frontPlaceholder`/`backPlaceholder`)
  até o autor fornecer os originais RB; costas são frente espelhada/escurecida.
- `assets/images/pokemon/manifest.json` liga dex → arquivos → fonte original;
  `docs/galeria/front.png` e `back.png` são folhas de conferência.
- `test/pokemon_assets_test.dart` valida os 151 pares, dimensões e placeholders.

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
