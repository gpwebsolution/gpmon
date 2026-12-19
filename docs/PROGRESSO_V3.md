# PROGRESSO — PROMPT GPMON V3

Atualizado em 2026-12-18 · Responsável: DeepSeek (opencode)
Fonte do plano: [`PROMPT_GPMON_V3.md`](PROMPT_GPMON_V3.md) (texto integral preservado).

Este documento marca, fase a fase (F40–F52), o que **já está feito**, o que
está **parcial** e o que **falta**, para retomar o trabalho sem reler o prompt
inteiro. O estado detalhado do dia continua em [`STATUS.md`](STATUS.md).

**Branch:** `red-replica` · **Versão:** `2.0.0+3` · **Testes:** 954 verdes
(`dart format .` limpo, `flutter analyze` 0 issues).

---

## Auditoria de limpeza 2026-12-17/18

- **Fases 1–7 e A–D concluídas:** limpeza de assets/allowlist (`2ab4de1`),
  paleta única + ambiente opt-in + água 8 direções (`afc95ea`), sprites nativos
  dos 67 NPCs (`assets/images/chars/gen1/`), 151 Pokémon, animações, áudio,
  consistência de save e aposentadoria completa da v1 (commit `b4e2cc7`).
- **Estado verde:** 954 testes, `flutter analyze` 0 issues, `dart format`
  limpo, `check_assets.py` 0 erros, `check_audio.py` OK e
  `verify_parity.py --pokered /tmp/pokered` OK (38 scripts); versão `2.0.0+3`.
- **Falta:** apenas F52 (QA em aparelho Android real e release assinado por
  ABI); checklist em [`QA_DEVICE.md`](QA_DEVICE.md) e roteiro em
  [`ROADMAP.md`](ROADMAP.md).

## Entregue nesta sessão (F48/F49 — Creche Pokémon da Rota 5)

- `lib/game/daycare_logic.dart` implementa a mecânica do Red: recusa com um só
  POKéMON ou golpe HM, +1 EXP por passo no overworld (teto no nível 100),
  taxa `(níveis ganhos + 1) × ¥100`, retirada só com espaço no time e dinheiro,
  nível recalculado pelo EXP, HP cheio e aprendizado silencioso dos golpes
  (esquecendo o primeiro com 4).
- `lib/game/controller.dart` integra o NPC `TEXT_DAYCARE_GENTLEMAN` (diálogo
  SIM/NÃO, seleção do time, recusas, cobrança com `sfx_buy` e grito da
  espécie); `lib/game/world_game.dart` incrementa o EXP em `_arrived`/`_crossTo`.
- Save **v8** adiciona `daycareMon`/`daycareStartLevel`; saves v6/v7 migram sem
  perder dados. Strings da creche em PT/EN (e chaves da Fase 5 recolocadas
  dentro do objeto `strings`).
- `test/daycare_test.dart` (9 testes) + casos de save v7→v8 e round-trip em
  `test/data_test.dart`; suíte em **951 verdes**, `dart format`/`flutter analyze`
  limpos, `check_assets.py` 0 erros, `check_audio.py` OK e paridade OK.

## Entregue nesta sessão (F48/F49 — insígnias e TMs dos líderes)

- `lib/game/gym_rewards.dart` mapeia os 8 mapas de ginásio para classe,
  insígnia e TM (TM34/11/24/21/06/46/38/27); a chave por mapa evita premiar
  Giovanni no Esconderijo Rocket ou na Silph Co.
- `gen1_loader.dart` preenche `TrainerDef.mapId` e `badge` (corrige o bug em
  que `badge` era sempre nulo e líderes não davam insígnia); o controller
  entrega a TM uma única vez, na primeira insígnia, com mensagem PT/EN.
- `test/gym_rewards_test.dart` (3 testes) cobre dados, Giovanni fora do
  ginásio e a vitória contra Brock sem duplicar a TM; **954 verdes**,
  `dart format`/`flutter analyze` limpos e `check_assets.py` 0 erros.

## Entregue nesta sessão (Fase 5 do red-replica — arte nativa de UI e overworld)

- **Importador:** `tools/import_assets.py --pokered` adiciona
  `import_phase5_assets`, gravando 38 arquivos em `assets/images/ui/` e 19 em
  `assets/images/overworld/` (título, splash, intro, créditos, Town Map
  expandido de `town_map.rle`, ficha, caça-níqueis Red/Blue/Green, troca/Game
  Boys/cabo, emotes, jogador/bicicleta/surf/pesca, sombra, fumaça, spinners,
  transição de batalha e cura), além de regenerar as galerias.
- **Runtime:** `PaletteImage` ganhou largura×altura, `NativeSheetImage`
  recorta sheets e `Phase5Palettes` aplica paletas SGB no COR (PNG DMG no
  VERDE). Título (logo nativo + versão + logo GPMON), splash, intro, créditos,
  ficha do treinador, mapa de VOAR, GPDex com AREA no Town Map, caça-níqueis
  (`AppScreen.slots`, apostas x1–x3), animação de troca/Cabo Link, sprites
  nativos do jogador/bicicleta/surf, pesca, sombra, fumaça, spinners, emotes,
  transição de encontro e máquina de cura.
- **Testes/verificação:** `test/phase5_ui_test.dart` (6), ajuste de
  `gen1_boot_test` para o overlay de slots e goldens de título/time/resumo
  regenerados; **939 verdes**, `dart format`/`flutter analyze` limpos,
  `check_assets.py` 0 erros (12 avisos legados) e `check_audio.py` OK.
- **Pendente:** commit fica a critério do autor (arquivos ainda locais).

## Situação por fase

| Fase | Tema | Situação | Observação |
|---|---|---|---|
| F40 | Preparação, limpeza e política de assets | **Feito (adaptado)** | Baseline verificado; D13 (repo privado, assets versionados) registrada. Passos destrutivos antigos (apagar `assets/images/pokemon/`) **não** foram executados: a pasta hoje é usada pelo runtime. |
| F41 | Pipeline de sprites nativos (frente/costas/ícone) | **Feito** | Frente (56×56), costas (32×32→64×64) e **151 ícones 16×16** nativos de `data/icon_pointers.asm`/`menu_icons.asm` (10 formas do Red) importados e ligados por `Species.dex`/`iconAsset`. |
| F42 | Dados das 151 espécies | **Feito** | `species.json` Gen 1, curvas EXP, evoluções, learnsets, dex, iniciais/rival. Evolução por troca via **Cabo Link** (D15). |
| F43 | Golpes (165) e efeitos de Gen 1 | **Feito** | 165 golpes + 20 efeitos adiados ligados ao `Battle` (ver `STATUS.md`). |
| F44 | Motor de batalha Gen 1 | **Feito** | `lib/core` Gen 1 jogável; Gen 3 isolado/fora do fluxo. Varredura de símbolos Gen 3 concluída na Fase D. |
| F45 | Itens, TMs/HMs, lojas | **Feito** | Itens/medicina/bolas data-driven; `link_cable` novo; 83 itens + 55 máquinas + 16 lojas validados. TMs/HMs checam `tmhm` da espécie; varas do Red pescam na tabela de água; golpes de campo exigem a insígnia do Red; Fly voa de mapa externo para cidades visitadas (flags `visited:<mapa>` + menu VOAR). |
| F46 | Treinadores e encontros selvagens | **Parcial** | 334 treinadores de mapa ligados a classe/party/evento; encontros Gen 1. **Retratos nativos de treinador prontos (P-04)**; falta revisar falas/eventos especiais. |
| F47 | Interface de batalha e GPDex fiéis | **Parcial** | Layout 56/64 e goldens regenerados; **tela de VS por classe** (rival/líder/Elite/Campeão); **HUD Red** (nível com sprite `:L`, rótulo `HP:`, barra flexível, HP/EXP do jogador); menu `LUTAR/PKMN/MOCHILA/FUGIR`; textos de batalha centralizados em `strings_pt.json`/`strings_en.json`; **GPDex** em ordem nacional, ícones 16×16 e ficha sem corte; **telas auxiliares** (time/resumo com status, OT/ID e especial; PC e enfermeira fiéis); **transições de batalha** com os 8 estilos do Red. Falta alinhamento fino das animações de golpe/captura. |
| F48/F49 | Mundo: Kanto do Red | **Parcial** | 222 mapas em `assets/maps/gen1/`, conexões contínuas (D16), campo (Corte/Força/Surf/Flash/barrancos/spinners), 38 scripts Gen 1. **Pacote do Carvalho → Pokédex**, **Vale-Bicicleta → Bicycle**, **Snorlax + Poké Flute**, **Eevee da Mansão**, **fósseis do Monte Lua**, **revival em Cinnabar**, **Dojô de Luta**, **Lapras da Silph Co**, **Magikarp do Monte Lua**, **Card Key nas 20 portas do Silph Co.**, **Lift Key no elevador Rocket**, **elevador da Silph Co.** e **Secret Key no Ginásio de Cinnabar**, **Zona do Safari** (portão, menu de batalha, isca/pedra, captura, passos e game over), as **9 trocas dentro do jogo** (trades.json com SIM/NÃO, nível preservado, apelido e flag) e os **prêmios do Cassino** (prizes.json, 3 bancas com COIN CASE, moedas e níveis do Red) os **guardas de Saffron** (4 portões bloqueados até receberem Fresh Water/Soda Pop/Lemonade), as **máquinas de bebidas do Terraço de Celadon** e a **troca de bebidas por TM13/TM48/TM49** com a menina implementadas, os **ajudantes do Prof. Carvalho** (HM05 com 10 espécies, LOCALIZADOR com 30 e PARTILHA EXP. com 50, flags únicas e SIM/NÃO), os **portões da Ciclovia** (Rota 16/18 exigem bicicleta), da **Rota 22** (Insígnia Rocha) e da **Rota 23** (7 faixas com as insígnias Onda→Liga); itens de chão têm flag única. Aposentadoria da v1 concluída na Fase D; faltam eventos de história e chamadas customizadas. |
| F50 | Áudio (gritos/efeitos/músicas) | **Parcial** | **151 gritos (F50-T1) + 46 músicas fiéis (F50-T2/T4/T5) + 94 SFX fiéis (F50-T3/T6)** e jingles de evento fiéis via `tools/gb_sound.py`, `tools/gb_music.py`, `tools/gb_sfx.py`, `tools/render_cries.py`, `tools/render_music.py` e `tools/render_sfx.py`; mapa → música exato de `songs.asm` (222 mapas); falta avaliar stems sincronizados (D14). |
| F51 | Animações de golpe e captura | **Feito** | Motor `Timeline/FxLayer` existe; **165 animações de golpe fiéis ao Red** (`battle_anims.json` + tilesets `move_anim_0/1` gerados do pokered e compilador de `DrawFrameBlock`), com fallback por tipo/subfamílias de status e SFX correto desde o frame 0; **efeitos especiais de mon** (slide/hide/show/blink, investida, squish, minimizar, quicar, transformar, substituir, tremor de HUD) com alvo correto e animação contínua; **partículas de tela** (gotas de Surf/Mist/Toxic, pétalas de Petal Dance, folhas de Razor Leaf, bolas espirais e pilares ascendentes) nos tilesets do Red; **captura fiel** com as animações auxiliares; **distorção por scanline** de `SE_WAVY_SCREEN` (Psychic/Psywave/Night Shade) com a tabela do Red por 255 quadros. Contratos `test/gen1_move_anims_test.dart` e `test/gen1_battle_anims_test.dart`. |
| F52 | Docs, QA final e release | **Parcial** | Versão `2.0.0+3` sincronizada, docs revisados e `ROADMAP.md`/`QA_DEVICE.md` criados; QA em aparelho e release assinado por ABI ainda pendentes (ver `STATUS.md`). |

---

## Decisões registradas (ver `DECISOES.md`)

- **D13** — Assets de terceiros (sprites/mapas/áudio derivados do pokered) ficam
  **versionados no repositório privado**; APK por sideload, sem loja.
- **D14** — Áudio por **síntese fiel** das 4 vozes do Game Boy a partir de
  `audio/` e `cries.asm`; nenhum arquivo de áudio de terceiros no repo.
- **D15** — Evolução por troca no single-player via item reutilizável
  **Cabo Link** (`link_cable`).
- **D16** — Conexões de mapa com **transição contínua** nas bordas (já
  implementado em `world_game.dart`).

---

## Entregue nesta sessão (F48/F49 — portões da Ciclovia, Rota 22 e Rota 23)

- **Portões da Ciclovia** (`Route16Gate1F`/`Route18Gate1F`): as faixas
  verticais (`4,7..10` e `4,3..6`) bloqueiam sem a **BICICLETA** na mochila e
  mostram o aviso do guarda; os guardas também respondem no diálogo direto
  (`No pedestrians`/`You need a BICYCLE` ou a explicação da ciclovia).
- **Portão da Rota 22**: as casas `(4,2)`/`(5,2)` exigem a **Insígnia Rocha**
  (Boulder Badge); sem ela o guarda manda o jogador de volta e explica as
  regras, com ela libera a passagem para a Rota 23.
- **Rota 23**: as 7 faixas (`y=35,56,85,96,105,119,136`) exigem, de sul para
  norte, as insígnias **Onda, Brasa, Folha, Faísca, Vento, Gelo e Liga**; os
  guardas e nadadores fazem a mesma checagem ao conversar, marcam as flags
  `event_passed_*badge_check` e a faixa `y=35,x>=14` fica livre como no Red.
- **Testes:** 4 em `test/route_gates_test.dart` e 3 de mundo em
  `test/gen1_boot_test.dart` (Rota 22, Rota 23 e Ciclovia). Suíte em
  **989 verdes**.

## Entregue nesta sessão (F48/F49 — ajudantes do Carvalho)

- **Os 3 ajudantes do Prof. Carvalho** (`OaksAideScript`): o cientista do
  portão da Rota 2 entrega **HM05 (CLARÃO)** com 10 espécies registradas, o da
  Rota 11 entrega o **LOCALIZADOR** com 30 e o da Rota 15 entrega a
  **PARTILHA EXP.** com 50. O diálogo do Red é preservado: oferta com SIM/NÃO,
  contagem de espécies capturadas (`dexOwned`), recusa com o número atual,
  entrega única com `event_got_hm05/itemfinder/exp_all` e explicação do item
  depois de recebido. Isso destrava o CLARÃO necessário para o Túnel Rochoso.
- **Testes:** 6 em `test/oaks_aide_test.dart` e 1 de mundo em
  `test/gen1_boot_test.dart` (interação com o cientista da Rota 2). Suíte em
  **982 verdes**.

## Entregue nesta sessão (F48/F49 — Terraço de Celadon)

- **Máquinas de bebidas:** as 3 placas `TEXT_CELADONMARTROOF_VENDING_MACHINE*`
  vendem Fresh Water (¥200), Soda Pop (¥300) e Lemonade (¥350), com menu,
  saldo, recusa por dinheiro insuficiente e cancelamento.
- **Menina do Terraço:** lista apenas as bebidas na mochila (ordem Red), pede
  SIM/NÃO, troca Fresh Water/Soda Pop/Lemonade por TM13/TM48/TM49 e marca
  `event_got_tm13/48/49`; repetir a mesma bebida não consome nem duplica a TM.
- **Testes:** 10 em `test/celadon_mart_roof_test.dart` e 1 de mundo em
  `test/gen1_boot_test.dart`. Suíte em **975 verdes**.

## Entregue nesta sessão (F48/F49 — guardas de Saffron)

- **Portões e flag global:** os quatro guardas (`TEXT_ROUTE5GATE_GUARD` ..
  `TEXT_ROUTE8GATE_GUARD`) bloqueiam a linha central do portão até a flag
  `BIT_GAVE_SAFFRON_GUARDS_DRINK`; sem bebida o jogador é recuado com o texto de
  sede/passagem bloqueada, com bebida a primeira da lista do Red
  (`fresh_water` > `soda_pop` > `lemonade`) é consumida, toca `jingle_key`, liga
  a flag e mostra a fala de liberação. Interagir com o guarda também entrega a
  bebida.
- **Testes:** 5 em `test/saffron_guards_test.dart` e 1 de mundo em
  `test/gen1_boot_test.dart` (bloqueio, recuo, entrega e passagem). Suíte em
  **964 verdes**.

## Entregue nesta sessão (F48/F49 — prêmios do Cassino)

- **Dados fiéis do pokered:** `assets/data/gen1/prizes.json` gerado por
  `build_data_from_pokered.py` a partir de `data/events/prizes.asm` e
  `prize_mon_levels.asm` (Red), com as 3 bancas ligadas aos `textId` das placas
  do Cassino: Abra 180/nv 9, Clefairy 500/nv 8, Nidorina 1200/nv 17; Dratini
  2800/nv 18, Scyther 5500/nv 25, Porygon 9999/nv 26; TM23 Dragon Rage 3300,
  TM15 Hyper Beam 5500, TM50 Substitute 7700. `verify_parity.py` valida as
  espécies, níveis, TMs e preços.
- **Runtime:** `GameController.openPrizeVendor` exige `coin_case`, mostra saldo
  e prêmios, pede confirmação SIM/NÃO, recusa saldo insuficiente, debita as
  moedas e entrega Pokémon no nível do Red ou TM; sem espaço na equipe/caixas
  não cobra. O mundo intercepta as placas `TEXT_GAMECORNERPRIZEROOM_PRIZE_VENDOR_*`.
- **Testes:** 9 novos em `test/game_corner_prizes_test.dart` (dados/placas, sem
  Coin Case, cancelamento, saldo insuficiente, compras de Abra/Porygon/TM23,
  espaço cheio e confirmação negada). Suíte em **958 verdes**.

## Entregue nesta sessão (F48/F49 — trocas dentro do jogo)

- **Dados fiéis do pokered:** novo `assets/data/gen1/trades.json` gerado por
  `tools/build_data_from_pokered.py` a partir de `data/events/trades.asm`,
  com as 10 entradas (9 usadas + ChikuChiku não usada), espécie dada/recebida,
  apelido, conjunto de diálogo (`casual`/`happy`/`evolution`) e `textId` do NPC
  extraído dos scripts que chamam `DoInGameTradeDialogue`; `verify_parity.py`
  valida as referências. `Data.tradeForTextId` liga o NPC à troca.
- **Runtime:** `GameController._interactTrade` oferece SIM/NÃO, confere a
  espécie na equipe (não na caixa), recusa sem a criatura certa, remove a
  criatura dada, cria a recebida no mesmo nível com o apelido do NPC, registra
  a Pokédex, toca `sfx_trade`, mostra cabo/troca/agradecimento e grava
  `event_traded_<id>`; depois da troca exibe a fala `after` do conjunto.
- **Textos e testes:** chaves `trade_*` em `strings_pt.json` e
  `strings_en.json`; 7 testes em `test/in_game_trades_test.dart` (dados, NPCs,
  recusa, espécie errada, caixa, sucesso, todas as 9 trocas e falas após).
  Suíte em **949 verdes**.

## Entregue nesta sessão (F48/F49 — Zona do Safari)

- **Portão e caçada:** o worker do portão cobra ¥500 (recusa sem saldo),
  entrega 30 ESFERAS DE SAFARI e 502 passos, marca `event_in_safari_zone` e
  leva a `safari_zone_center`; o warp de entrada sem pagar abre o diálogo em
  vez de atravessar. O worker 2 explica as regras; sair cedo pergunta SIM/NÃO
  e devolve as esferas só no SIM; o HUD (`lib/ui/safari_hud.dart`) mostra
  `passos/500` e `ESFERA×N` nos mapas da área; `tickSafariStep` consome um
  passo por casa e o game over toca `sfx_safari_pa`, marca
  `event_safari_game_over` e volta ao portão.
- **Batalha do Safari:** `Battle.isSafari` ativa o menu
  `ESFERA×N / ISCA / PEDRA / FUGIR`; a esfera usa a captura da Ultra/Safari
  Ball sem consumir item da mochila, a isca corta a taxa pela metade, a pedra
  dobra (teto 255), os fatores de isca/fuga decrescem por turno, o selvagem
  foge pela fórmula de velocidade do Red e FUGIR sempre funciona. No Safari a
  batalha não desenha sprite/plataforma/HUD do jogador, como no Red.
- `GameState` persiste `safariBalls`/`safariSteps`; 20 testes novos em
  `test/safari_zone_test.dart` cobrem portão, regras, batalha, HUD, encontro e
  passos no mundo real. Suíte em **942 verdes**.

## Entregue nesta sessão (continuação F48/F49 — chaves e elevadores)

- **Card Key e portas do Silph Co.:** `tools/build_maps_from_pokered.py`
  grava `cardKeyDoors` (20 portas em 2F–11F) e o runtime (`MapDef`,
  `world_game.dart`) abre o bloco 2×2 com o item `card_key`, ligando
  `EVENT_SILPH_CO_<N>_UNLOCKED_DOOR*`; sem o cartão mostra a fala de falha.
- **Lift Key e elevadores:** scripts de campanha `gen1_rockethideoutelevator`
  (exige `lift_key`, leva a B1F/B2F/B4F do Esconderijo Rocket) e
  `gen1_silphcoelevator` (1F–11F da Silph Co.) entram em
  `assets/scripts/gen1/` (39 scripts, 38 bindings).
- **Secret Key em Cinnabar:** o warp do Ginásio de Cinnabar exige o item e
  bloqueia com `"A porta está\ntrancada..."` sem ele.
- Atlas passou a **869 tiles** (bloco fechado `$20` do 11F) e todos os 222
  mapas foram regravados com `tilecount` 869, preservando os textos PT.
  Testes novos/atualizados em `test/gen1_maps_test.dart`,
  `test/gen1_scripts_test.dart` e `test/gen1_boot_test.dart`. Suíte em **922
  verdes**.

## Entregue nesta sessão (F48/F49 — campanha)

- **Pacote do Carvalho e Pokédex:** novo script de campanha
  `gen1_viridianmartclerk` (gerado por `tools/build_scripts_from_pokered.py`)
  vinculado a `TEXT_VIRIDIANMART_CLERK`. O atendente entrega `oaks_parcel` uma
  única vez (`event_got_oaks_parcel`), avisa enquanto o pacote está na mochila
  e só abre a loja depois de `event_got_pokedex`. O Oak de `oaks_lab` consome o
  pacote, liga `event_got_pokedex` e entrega `pokedex` ao conversar após a
  escolha do inicial; sem o pacote mantém o diálogo de dica. Testes em
  `test/gen1_scripts_test.dart` e `test/gen1_boot_test.dart`.
- **Vale-Bicicleta e Loja de Bicicletas:** `gen1_pokemonfanclubchairmantext`
  entrega `bike_voucher` uma vez no Fã Clube; `gen1_bikeshopclerk` troca o
  vale por `bicycle` (sem vale mostra o preço de 1.000.000). Suíte em **908
  verdes**.
- **Snorlax e Poké Flute:** `interactNpc` reconhece `SPRITE_SNORLAX` nas
  Rotas 12/16; sem `poke_flute` bloqueia com o texto original, com a flauta
  toca `sfx_pokeflute`, acorda e inicia batalha estática de Snorlax nível 30,
  removendo o NPC do mapa ao vencer ou capturar (`world_game.hideNpc`). Teste
  em `test/gen1_static_test.dart`.
- **Eevee e fósseis:** a Poké Bola do terraço da Mansão de Celadon dá `eevee`
  nível 25 uma vez e some do mapa; os fósseis Cupular/Espiral do Monte Lua
  usam escolha SIM/NÃO com flag compartilhada `event_got_fossil`, removendo
  ambos após a escolha. Itens de chão Gen 1 recebem `floor_item:<mapa>:<x>:<y>`
  no gerador de mapas e não podem ser coletados duas vezes. Testes em
  `test/gen1_scripts_test.dart` e `test/gen1_maps_test.dart`.
- **Fósseis, Dojô, Silph Co e Magikarp:** o cientista de Cinnabar recebe
  `helix_fossil`, `dome_fossil` ou `old_amber` e devolve `omanyte`, `kabuto` ou
  `aerodactyl` nível 30 na conversa seguinte; o Dojô de Luta entrega
  `hitmonlee` ou `hitmonchan` nível 30 uma única vez após vencer o mestre; o
  funcionário da Silph Co 7F dá `lapras` nível 25; o vendedor do Centro do
  Monte Lua vende `magikarp` nível 5 por ¥500 (novos comandos `ifMoney` e
  `takeMoney` no motor de scripts). Suíte em **915 verdes**.

## Entregue nesta sessão (F47 — parcial)

- `TrainerKind`/`trainerKindFor` em `encounter_transition.dart` classificam o
  treinador por **id, sprite e classe** (Gen 1: `brock`, `misty`, `lt_surge`,
  `erika`, `koga`, `sabrina`, `blaine`, `giovanni`, `lorelei`, `bruno`,
  `agatha`, `lance`, `rival1`…`rival3`, `chief`; v1: `Líder`, `Rival`, `Elite`,
  `Campeão` e sprites `trainer_*`).
- `TrainerVsBar` recebe `trainerClass`; `trainerVsBackdrop`/`trainerVsLabel`
  escolhem fundo e rótulo localizados (`battle_vs_{champion,elite,leader,
  rival,trainer}` em `strings_pt.json`/`strings_en.json`) mesmo quando o
  sprite é genérico (ex.: `SPRITE_SUPER_NERD` do Brock).
- `Battle.trainerClass` é preenchido pelo `GameController` e a tela de VS usa a
  classe mesmo com sprite genérico; a varredura de entrada, porém, segue os 3
  bits do Red (ver abaixo), não a classe.
- Testes em `test/trainer_vs_test.dart`, `test/encounter_transition_test.dart`
  e `test/hud_transition_test.dart`; suíte em **876 verdes**.

- **HUD do Red:** caixa inimiga com nome, nível via sprite `hud_level` (`:L`),
  `HP:` localizado (`stat_hp`) e barra flexível; caixa do jogador com nível,
  HP atual/máx e barra de EXP; `HudBar` acompanha a largura disponível.
  Cobertura em `test/battle_responsive_test.dart` (sprite `hud_level` e rótulos
  `HP:` nos dois lados).
- **Menu e textos:** quarto botão exibe `PKMN` (`battle_creature`); textos de
  dano/crítico/eficácia acertam o Red (`battle_super`, `battle_not_very`,
  `battle_critical`); `Battle` centraliza as mensagens em `battle_msg_*`
  (incluindo `resolveForget` e fallbacks de item/bola); teste PT/EN em
  `test/battle_intro_test.dart`.
- **GPDex:** lista ordenada pela Pokédex nacional (`Species.dex`), número
  nacional, ícone 16×16 da espécie (`iconAsset`) para vistas/capturadas e `?`
  para desconhecidas, marcador visto/capturado; ficha com sprite de frente,
  altura/peso/categoria/tipos via `AutoFitText` e descrição completa com
  `FittedBox` (sem corte). Testes em `test/dex_overlay_test.dart`.
- **Goldens:** batalha em 393×524, 540×780 e 873×393 regenerados em Linux;
  `test/ui_matrix_test.dart` verde; suíte em **886 verdes**.
- **Telas auxiliares ao Red:** lista do time mostra `OK`/`PSN`/`BRN`/`PAR`/
  `SLP`/`FRZ` (`statusLabel`, `Status.short`) abaixo de HP/máx; o resumo do
  time ganhou status, `OT: <nome>`/`IDNo.<id>` e o atributo **ESP** ao lado de
  ATQ/DEF/VEL; o PC segue a ordem do Red (`RETIRAR`, `DEPOSITAR`, `SOLTAR`,
  `TROCAR CAIXA`, `SAIR`); as falas da enfermeira ficaram localizadas em
  `nurse_*` (PT/EN) em vez de texto fixo. Testes em
  `test/party_summary_test.dart` e golden `goldens/party.png` regenerado.
- **Transições de batalha do Red:** `wipeStyleFor` agora reproduz
  `BattleTransitions` (`engine/battle/battle_transitions.asm`) com os três bits
  treinador, inimigo ≥ 3 níveis acima e mapa de masmorra, gerando os 8 estilos
  na ordem original (`DoubleCircle`, `Spiral` para dentro/fora, `Circle`,
  `HorizontalStripes`, `Shrink`, `VerticalStripes`, `Split`). A espiral inverte
  o sentido quando o inimigo é mais forte. `dungeonMapIds`/`isDungeonMap`
  replicam `dungeon_maps.asm`, inclusive os mapas que o Red **não** reconhece
  (Victory Road 2F/3F, Seafoam B1F–B4F, Silph 9F–11F, Mansão 1F). Testes em
  `test/hud_transition_test.dart`.
- **F51 — animações fiéis do Red (165 golpes):** `tools/build_data_from_pokered.py`
  gera `assets/data/gen1/battle_anims.json` a partir de
  `data/moves/animations.asm`, `data/battle_anims/{subanimations,frame_blocks,
  base_coords,special_effects}.asm` e dos constantes; `tools/import_assets.py`
  importa `gfx/battle/move_anim_0/1.png` para
  `assets/images/fx/gen1_move_anim_0/1.png` (tons 0/85/170 → paleta, 255 →
  transparente). `lib/ui/fx/gen1_battle_anim.dart` compila cada golpe
  reproduzindo `DrawFrameBlock` (NORMAL/HFLIP/HVFLIP/COORDFLIP/REVERSE/ENEMY,
  modos 0–4 com acúmulo/limpeza e atrasos), `Gen1AnimPainter` aplica o offset
  de OAM do GB e a batalha usa o caminho fiel (golpes só com efeitos de mon,
  como TACKLE, mantêm o fallback declarativo). Contrato em
  `test/gen1_battle_anims_test.dart` cobre 165 golpes, índices válidos,
  transformações, destino do OAM nos modos 2/4 e uma batalha real. Suíte em
  **898 verdes**. Faltam os efeitos especiais de mon (slide/hide/transform) e a
  captura fiéis.
- **F51 — base dos golpes da Gen 1:** `tools/build_data_from_pokered.py` passou
  a gravar `anim` em `moves.json` a partir de tipo/categoria
  (`move_anim_category`). Antes os 165 golpes herdavam `contact`; agora fogo,
  água, grama, veneno, gelo, elétrico, psíquico, fantasma, terra, pedra, voador
  e dragão caem nas famílias certas de `moveFxFor`, e os 57 golpes de status
  usam `status`. Contrato em `test/gen1_move_anims_test.dart`: 165 golpes,
  frames/impacto dentro dos limites e sprites válidos no atlas. Paridade do
  gerador segue OK.
- **F51 — subfamílias de status:** `status_anim_category(effect)` separa os 57
  golpes de status em `status_heal` (3), `status_sleep` (5), `status_poison`
  (3), `status_paralyze` (3), `status_confuse` (2), `status_up` (13),
  `status_down` (9) e `status` genérico (19). `moveFxFor` usa os sprites já
  existentes no atlas (`heal_shine`, `zzz_mid`, `poison_bubble`, `spark`,
  `confuse_star`, `arrow_up_l`/`arrow_down_l`), com caminhos e tempos próprios;
  contrato ampliado em `test/gen1_move_anims_test.dart`.
- **F51 — SFX por golpe:** `MoveFxSpec.sfx` mapeia cada família para o SFX do
  Red (`sfx_move_{contact,fire,water,grass,poison,ice,electric,psychic,ghost,
  ground,rock,flying,dragon,bug,fighting}`, `sfx_stat_up/down`, `sfx_heal` e
  `sfx_status*`). `MoveAnim.fromSpec` gera os átomos padrão (SFX no frame 0,
  tremor e flash no impacto) e substitui o fallback sem átomos, que deixava os
  golpes da Gen 1 mudos. O contrato agora exige SFX válido no manifesto para
  todos os 165 golpes. Suíte em **889 verdes**.
- **F51 — efeitos especiais de mon e captura fiéis:** `Gen1Atom` ganhou `target`
  (`Gen1MonTarget.attacker`/`defender`): as variantes `SE_*_MON_PIC` seguem
  `hWhoseTurn` e as `SE_*_ENEMY_MON_*` usam `CallWithTurnFlipped`
  (`Animation*MonPic` em `engine/battle/animations.asm`). O runtime aplica
  `monSlideOff/HalfOff/Up/Down/DownAndHide`, `monMoveHorizontally`/
  `monResetPosition`, `monSquish`, `monMinimize`, `monBounce`, `monTransform`,
  `monSubstitute`, `monBlink`, `monFlash`, `monShow`/`monHide` e
  `monShakeEnemyHud` ao sprite do lado certo, animando ao longo do quadro e
  persistindo entre quadros (investida de `TACKLE`/`BODY_SLAM`, sumiço de
  `FLY`/`SUBMISSION`, squish de `TELEPORT`/`SKY_ATTACK`, quique de `SPLASH` e
  tremor do HUD inimigo), com `_resetMonFx()` ao fim do golpe. A **captura**
  (`battle_capture.dart`) passou a usar `TOSS`/`GREATTOSS`/`ULTRATOSS`,
  `POOF`, `HIDEPIC`, `SHAKE`, `SHOWPIC` e `BLOCKBALL` do Red. Golpes só com
  efeitos de mon (sem sprites de tileset) também usam o caminho fiel. Contrato
  em `test/gen1_battle_anims_test.dart`; suíte em **900 verdes**.
- **F51 — distorção por scanline (concluída):** `SE_WAVY_SCREEN` passou a
  emitir o átomo `wavy` (255 quadros, `ld c, $ff`) e o novo
  `lib/ui/fx/gen1_wavy_screen.dart` reproduz `AnimationWavyScreen` com
  `WavyScreenLineOffsets` (32 linhas, -2..+2 px) descendo uma scanline por
  quadro. A cena é capturada uma vez via `RepaintBoundary` (chave de captura
  do `BattleViewport`) e repintada em faixas horizontais por
  `Gen1WavyScreenPainter`, cobrindo só a arena (o menu fica estável); golpes
  só com efeitos (`PSYCHIC_M`, `NIGHT_SHADE`) também entram no caminho fiel.
  Contrato em `test/gen1_battle_anims_test.dart` (tabela, duração, pintor e
  ativação em batalha); suíte em **904 verdes**.
- **F51 — partículas de tela fiéis:** novo `lib/ui/fx/gen1_particles.dart`
  (`Gen1ParticlePainter`) desenha os OAMs das rotinas de
  `engine/battle/animations.asm` nos tilesets `move_anim_0` (tile base `$31`):
  gotas de água (Surf/Mist/Toxic), pétalas (Petal Dance), folhas (Razor Leaf),
  3 bolas espirais (Focus Energy/Growth/Recover) e pilares de bolas subindo
  (Teleport/Sky Attack, incluindo a variante de vários pilares). `Gen1Atom`
  ganhou `isParticleEffect` (`fx*`) e o runtime anima `t` ao longo do quadro,
  escolhendo o lado (`playerAttacking`) para posicionar as partículas; golpes
  só com partículas também entram no caminho fiel. Contrato em
  `test/gen1_battle_anims_test.dart` (catálogo + pintor para todos os tipos);
  suíte em **902 verdes**.

## Entregue na sessão anterior (F45 — concluída)

- `Species.tmhm` lê a compatibilidade de máquinas de `species.json` (lista
  `null` só no conteúdo v1); `TmLogic.teach` recusa golpe fora de `tmhm` com
  `TmTeachStatus.incompatible` sem consumir o item, inclusive para espécies de
  lista vazia (Caterpie, Magikarp etc.).
- Full Restore (`effect.curesAll`) agora cura status no `Battle` e na mochila.
- `FieldMoves.bestRod`/`canFish` reconhecem `old_rod`, `good_rod` e
  `super_rod`; a pesca usa `fishingEncounterId ?? surfEncounterId` do mapa.
- Golpes de campo exigem a insígnia correspondente do Red (`requiredBadge`:
  Cut=Cascade, Fly=Thunder, Strength=Rainbow, Surf=Soul, Flash=Boulder) além
  do golpe conhecido; a flag antiga `surf` continua valendo para saves v1.
- **Fly** implementado: `flyWarps` com as 11 cidades e coordenadas de
  `special_warps.asm`; `markTownVisited` grava `visited:<mapa>` ao entrar no
  mapa; `FieldMoves.canFly` exige golpe + insígnia + mapa externo
  (`OVERWORLD`/`PLATEAU`) + destino visitado; `GameController.flyTo` toca
  `sfx_fly` e teleporta; a pausa mostra o item **VOAR** e a lista de cidades
  visitadas (`pause_fly*` em PT/EN).
- `test/tm_logic_test.dart`, `test/shop_logic_test.dart`,
  `test/medicine_test.dart` e `test/field_moves_test.dart` migrados para
  `Data.loadGen1()` (16 lojas, preços de TM de `tm_prices.asm`, 5 HMs), com
  testes de insígnia, Fly e widget da pausa VOAR. Suíte em **873 verdes**.

## Entregue na sessão anterior (F41)

- `tools/import_assets.py --pokered` agora lê `data/pokemon/menu_icons.asm`
  (151 nybbles) e `data/icon_pointers.asm` para gerar **151 ícones 16×16** em
  `assets/images/pokemon/icons/<dex>.png`, com fundo externo transparente e
  paleta DMG. São 10 formas do Red: `mon`, `ball`, `helix`, `fairy`, `bird`,
  `water`, `bug`, `grass`, `snake` e `quadruped`; as 9 simétricas espelham a
  metade esquerda (como o OAM com XFLIP) e `helix` usa o fóssil 16×16.
- Manifesto ganhou `iconSize: 16`, `icon`, `iconShape` e `iconSource`; galeria
  `docs/galeria/icons.png`. `Species.iconAsset` aponta para os novos ícones
  (fallback v1 continua usando `frontAsset`). Lista do time, PC, troca em
  batalha e Hall da Fama passaram a exibir os ícones nativos; golden `party`
  regenerado.
- Testes: `test/pokemon_assets_test.dart` valida 151 ícones, tamanho 16×16,
  tons/transparência e o mapa das 10 formas; `test/gen1_loader_test.dart`
  valida os caminhos. Suíte em **868 verdes**.

## Entregue na sessão anterior (F50-T6)

- `tools/render_sfx.py`: **94 SFX fiéis** (33 novos: colisão, barranco, Força,
  Corte, itens, insígnia, Pokédex, PC, troca, cura de status, teleporte/voo,
  Pokéflute, Safari, SS Anne, slots e fuga) mais `JINGLE_SFX_TARGETS`
  (`jingle_levelup`, `jingle_capture`, `jingle_key`, `jingle_badge` a partir
  dos SFX do Red em 16 kHz). `tools/gb_sfx.py` aceita o canal 3 do Pokéflute.
- Runtime: `world_game.dart` (colisão, barranco, Força, Corte, itens),
  `controller.dart` (PC on/off), `pc_overlay.dart` (exchange/swap/shrink) e
  `battle_menu.dart` (fuga com `sfx_run`).
- Manifesto com 404 entradas e áudio total **~11,73 MB**; testes garantem que
  todo literal `sfx_*`/`jingle_*` de `lib/` existe no manifesto. Suíte em
  **867 verdes**.

## Entregue na sessão anterior (F50-T5)

- `tools/render_music.py`: completa o catálogo de `audio/music/*.asm` com as
  **46 faixas fiéis**: bike, surf, Hall da Fama, encontros (`meet*`/`museumguy`),
  `introbattle`, `unusedsong`, jingle de cura (`pkmnhealed`), `jigglypuffsong`
  e `credits`; loops em par intro/loop, one-shots com `loop: false`, e jingles
  no canal `jingle`. Orçamento mantido em 12 MB; total atual **~11,42 MB**.
- Runtime: Bicicleta toca `bgm_bikeriding` e restaura a música do mapa
  (`lib/ui/pause_overlay.dart`); Hall da Fama usa `bgm_hall_of_fame` e
  créditos usam `jingle_credits` (`lib/game/controller.dart`); cura usa
  `jingle_heal` fiel (`Music_PkmnHealed`).
- Testes: contrato de áudio valida o catálogo completo das 46 músicas e a taxa
  de 16 kHz para jingles `pokered`; suíte em **865 verdes**.

## Entregue na sessão anterior (F50-T4)

- `tools/render_music.py`: `--all` renderiza **32 trilhas** fiéis (24 músicas
  de mapa de `songs.asm` + título/batalhas + 3 vitórias one-shot);
  `MUSIC_CONST_TARGETS` mapeia as constantes `MUSIC_*` do Red para os assets.
  As faixas antigas foram regeradas com a correção de `note_type`.
- `tools/build_maps_from_pokered.py`: `map_songs()` lê
  `data/maps/songs.asm` e os 222 mapas de `assets/maps/gen1/` passam a usar a
  música exata do Red (ex.: Pallet → `bgm_pallettown`, Game Corner →
  `bgm_gamecorner`, Silph Co. → `bgm_silphco`).
- `tools/generate_audio.py`: integra os novos alvos e preserva as trilhas
  fiéis; orçamento de áudio elevado de 6 MB para **12 MB** (~9,72 MB atuais).
- Testes: contrato de áudio valida as 24 músicas de mapa, os 3 temas de
  vitória e o orçamento ≤ 12 MB; `test/gen1_maps_test.dart` valida o bgm exato
  de mapas representativos. Suíte em **864 verdes**.

## Entregue na sessão anterior (F50-T3)

- `tools/gb_music.py`: suporte a `square_note`/`noise_note`, `pitch_sweep`
  (registro de sweep do DMG) e leitura correta de `note_type speed, volume,
  fade` (incluindo instrumento/volume do canal de onda).
- `tools/gb_sfx.py` + `tools/render_sfx.py --pokered --all`: renderizam **61**
  SFX de `audio/sfx/*.asm` (UI, mundo, batalha, status, captura e categorias
  de golpe usadas pelo `move_anims.json`) em `assets/audio/sfx_*.ogg` (16 kHz,
  mono, Vorbis), com `source: pokered` no manifesto.
- `tools/generate_audio.py --pokered` integra os SFX; sem pokered, preserva
  os OGGs/entradas Gen 1 existentes. Orçamento da época: **~5,70 MB** de 6 MB.
- Testes: contrato de áudio ganha verificação dos **61** SFX fiéis; suíte em
  **862 verdes**.

## Entregue na sessão anterior (F50-T2)

- `tools/gb_music.py`: parser de `audio/music/*.asm` (labels, chamadas, loops,
  tempo, notas, duty, envelope, vibrato, ondas, ruído/bateria) e renderizador
  das quatro vozes do APU, com semântica de `audio/engine_1.asm` e tabela de
  `audio/notes.asm`.
- `tools/render_music.py --pokered --all`: **11** trilhas representativas
  (Title, Routes1, Cities1, Dungeon2, Dungeon3, IndigoPlateau, FinalBattle,
  Pokecenter e batalhas selvagem/treinador/líder) em pares
  `bgm_*_intro.ogg`/`bgm_*_loop.ogg`, com `source: pokered` no manifesto.
- `tools/generate_audio.py --pokered` integra músicas e gritos; sem pokered,
  preserva os OGGs/entradas Gen 1. Orçamento: 2,5 → **6 MB** (~5,53 MB atuais).
- Limitação: o Red faz loop independente por canal; o mix único pode ter
  emenda de fase. Quatro stems sincronizados ficam para a próxima iteração.
- Testes: contrato de áudio atualizado (par intro/loop, órfãos, fonte
  `pokered` e ≤ 6 MB); suíte em **861 verdes**.

## Entregue na sessão anterior (F50-T1)

- `tools/gb_sound.py`: núcleo de síntese do APU do DMG — pulso (duty fixo e
  rotativo), ruído LFSR, envelope de volume, modificadores de pitch/tempo e
  `sound_loop`, seguindo `audio/engine_1.asm`.
- `tools/render_cries.py --pokered`: lê `data/pokemon/cries.asm` pelo
  `internalIndex`, renderiza os **151** gritos em
  `assets/audio/cry_<slug>.ogg` (16 kHz, mono, Vorbis) e mescla o manifesto
  com `source: pokered`.
- `tools/generate_audio.py --pokered` integra a geração; sem pokered, preserva
  os gritos Gen 1 existentes. Orçamento de áudio: 1,5 → **2,5 MB**
  (~2,42 MB atuais).
- Runtime: `AudioService.cry('cry_$speciesId')` passa a encontrar os 151 ids
  do Gen 1 (batalha, GPDex e mundo).
- Testes: 858 → **860** (`test/gen1_cries_test.dart`, 2).

## Entregue na sessão anterior (P-04)

- Importador nativo em `tools/import_assets.py` (`--pokered`) agora também grava
  os **47 retratos** de treinador de `gfx/trainers/` em
  `assets/images/trainers/<classe>.png` (56×56, 4 tons, fundo externo
  transparente), na ordem de `pic_pointers_money.asm`; manifesto com
  `pokeredCommit` e galeria `docs/galeria/trainers.png`.
- Runtime: `Gen1TrainerClass.portraitAsset` (por `number`),
  `TrainerDef.portrait`, `Battle.trainerPortrait` e `TrainerVsBar.portrait`;
  a tela de VS prefere o retrato nativo e cai no atlas FX quando ausente.
- Testes: 855 → **858** (`test/trainer_assets_test.dart` + VS nativo).

## Entregue na sessão anterior (commit `e1c1b19`)

- Importador nativo: 151 frentes + 151 costas em
  `assets/images/pokemon/{front,back}/`, manifesto com `pokeredCommit`, galeria
  regenerada.
- Runtime: `Species.dex`/`dexName`; getters `frontAsset`/`backAsset`/`iconAsset`
  por número da Dex (ícones nativos na F41); `Gen1Adapter` preenche `dex`.
- Batalha 56/64 (`BattleLayout`, `battle_overlay.dart`); goldens de batalha
  regenerados.
- D15: `Item.isLinkCable`, `Species.tradeEvolution`, `EvolutionLogic.useStone`
  generalizado, `Gen1DataLoader.linkCable`, item inicial, fluxo na mochila,
  strings PT/EN; `test/trade_evolution_test.dart` (6 testes).
- Testes: 847 → **855**. Docs: `STATUS.md`, `DECISOES.md` (D13–D16),
  `FONTES.md`, `PENDENCIAS.md`.
- Prompt integral salvo em `docs/PROMPT_GPMON_V3.md`.

## Arquivos alterados nesta sessão (não commitados)

P-04: `assets/images/trainers/` (47 retratos + manifesto),
`docs/galeria/trainers.png`, `tools/import_assets.py`, `pubspec.yaml`,
`lib/game/data/{models,gen1_adapter,gen1_loader}.dart`,
`lib/game/{battle,controller}.dart`, `lib/ui/battle_overlay.dart`,
`lib/ui/battle/{battle_scene,trainer_vs}.dart`,
`test/{trainer_assets,gen1_loader,gen1_adapter,battle_overlay}_test.dart`.

F50-T1: `tools/gb_sound.py`, `tools/render_cries.py`,
`tools/generate_audio.py`, `assets/audio/cry_<slug>.ogg` (151),
`assets/data/audio_manifest.json`, `test/audio_contract_test.dart`,
`test/gen1_cries_test.dart`, docs acima.

F50-T2: `tools/gb_music.py`, `tools/render_music.py`,
`tools/generate_audio.py`, `assets/audio/bgm_*_{intro,loop}.ogg` (22),
`assets/data/audio_manifest.json`, `test/audio_contract_test.dart`, docs acima.

F50-T3: `tools/gb_music.py`, `tools/gb_sfx.py`, `tools/render_sfx.py`,
`tools/generate_audio.py`, `assets/audio/sfx_*.ogg` (61),
`assets/data/audio_manifest.json`, `test/audio_contract_test.dart`, docs acima.

F50-T4: `tools/render_music.py`, `tools/build_maps_from_pokered.py`,
`tools/generate_audio.py`, `assets/maps/gen1/*.json` (222 bgm exatos),
`assets/audio/bgm_*.ogg` (32 trilhas), `assets/data/audio_manifest.json`,
`test/audio_contract_test.dart`, `test/gen1_maps_test.dart`, docs acima.

F50-T5: `tools/render_music.py`, `tools/generate_audio.py`,
`lib/game/controller.dart`, `lib/ui/pause_overlay.dart`,
`assets/audio/bgm_*.ogg` (10 loops + `bgm_intro_battle`),
`assets/audio/jingle_*.ogg` (3 fiéis), `assets/data/audio_manifest.json`,
`test/audio_contract_test.dart`, docs acima.

F51 mon/captura/partículas: `lib/ui/fx/gen1_battle_anim.dart`,
`lib/ui/fx/gen1_particles.dart`, `lib/ui/fx/gen1_wavy_screen.dart`,
`lib/ui/battle_overlay.dart`, `lib/ui/battle/battle_effects.dart`,
`lib/ui/battle/battle_scene.dart`, `lib/ui/battle/battle_capture.dart`,
`lib/ui/battle/battle_viewport.dart`, `test/gen1_battle_anims_test.dart`,
docs acima.

---

## Próximos passos sugeridos

1. **F48/F49** campanha do Red ponta a ponta e eventos especiais restantes
   (prêmios do Cassino/coins, chamadas customizadas e aposentadoria da v1).
2. **F50 áudio fiel — refinamento** (D14): avaliar stems independentes para
   loops polimétricos e stings restantes.
3. **F52** versão `2.0.0+3`, QA em aparelho e release por ABI.

> Regra combinada: uma tarefa por vez; `dart format .` → `flutter analyze` →
> `flutter test --concurrency=1`; atualizar `STATUS.md` (PARADO EM); **não
> commitar** sem pedido explícito.
