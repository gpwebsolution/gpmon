# STATUS — GPMON 2.0 (réplica do Red)

Atualizado em 2026-12-17 · Responsável: DeepSeek (opencode)

**Branch:** `red-replica` · **Baseline:** tag `gpmon-v1.1.0-baseline` (f07de88)
**Nota de baseline:** `main` permanece em `f07de88`; o trabalho Gen 1 está em
`red-replica`. O checkout atual segue em `red-replica`.
**Versão:** 2.0.0+1 · **Fase atual:** PROMPT V2 — Fase B concluída; próxima é a Fase C
**PARADO EM:** **PROMPT V2 — Fase B (cor semântica do mundo) concluída** (branch `red-replica`), com **1019 testes verdes**, `flutter analyze` 0 issues, `dart format` limpo, `check_assets.py` 0 erros (42 avisos legados), `check_audio.py` OK (11,73 MB, pico 0,900) e `verify_parity.py` OK. A Fase A (paletas de espécies/treinadores) segue concluída e commitada. As Fases 1–7 da auditoria anterior seguem concluídas e commitadas. APK release universal regerado em `build/app/outputs/flutter-apk/app-release.apk` (**37,7 MB**, 37.696.271 bytes, 2026-12-17 21:38, SHA-256 `27c514ff00d5cbd45c1080c396a0122efb81ce3e47dd2d38db7600a580eadc6e`). O handoff completo está em [`RETOMADA_AUDITORIA.md`](RETOMADA_AUDITORIA.md). Contexto anterior do projeto Gen 1: **F51 concluída** e **campanha F48/F49 em andamento** — a
**Zona do Safari** está completa (portão com cobrança de ¥500, 30 esferas e
502 passos, menu de batalha ESFERA/ISCA/PEDRA/FUGIR, captura e fuga fiéis,
saída antecipada SIM/NÃO e game over pelo alto-falante), as **9 trocas dentro
do jogo** (Terry, Marcel, Sailor, Dux, Marc, Lola, Doris, Crinkles e Spot)
estão ligadas aos NPCs com oferta SIM/NÃO, preservação de nível, apelido e
flag única, as **3 bancas de prêmios do Cassino** já trocam moedas por
Pokémon (nível do Red) ou TMs exigindo a COIN CASE, e os **guardas de Saffron**
bloqueiam os quatro portões até receberem uma bebida, as **máquinas de bebidas
do Terraço de Celadon** vendem Fresh Water/Soda Pop/Lemonade e a menina troca
cada bebida por TM13/TM48/TM49, os **ajudantes do Prof. Carvalho** entregam HM05 (10 espécies), LOCALIZADOR (30) e PARTILHA EXP. (50), os **portões da Ciclovia** exigem bicicleta, o da **Rota 22** exige a Insígnia Rocha e a **Rota 23** cobra as 7 insígnias, além de a campanha cobrir: o
balcão de Viridian entrega o **Pacote do Carvalho** e só abre a loja depois
que o Oak entrega a **Pokédex**; o presidente do Fã Clube entrega o
**Vale-Bicicleta**, a loja de Cerulean troca pelo **Bicycle**, e o **Snorlax**
das Rotas 12/16 exige a **Poké Flute**, acorda e luta no nível 30; a Poké Bola
da Mansão de Celadon entrega **Eevee** nível 25 e os fósseis do Monte Lua
oferecem escolha única entre **Dome** e **Helix**; o laboratório de Cinnabar
revive os três fósseis, o Dojô de Luta entrega Hitmonlee/Hitmonchan após vencer
o mestre, a Silph Co dá Lapras e o vendedor do Centro do Monte Lua vende
Magikarp por ¥500. As chaves de campanha entraram: as **20 portas do Silph
Co.** abrem com a **Card Key** (`cardKeyDoors` nos mapas, flag
`EVENT_SILPH_CO_<N>_UNLOCKED_DOOR*`), o **elevador do Esconderijo Rocket**
exige a **Lift Key** e leva a B1F/B2F/B4F, o **elevador da Silph Co.** leva
aos 11 andares, e a **porta do Ginásio de Cinnabar** exige a **Secret Key**
(`requiresItem` nos warps). Itens de chão Gen 1 agora têm flag única e não
repetem a coleta (suíte **1004 verdes** após a auditoria, `flutter analyze` 0 issues,
`dart format` limpo). Silph Scope/fantasma e insígnias já estão implementados.
**Próximo passo:** fechar a campanha F48/F49 (eventos restantes e aposentadoria
da v1) e seguir para a F52 (QA final e release).
APK release em
`build/app/outputs/flutter-apk/app-release.apk` (37,7 MB, universal, assinado
em debug para sideload). Auditoria das Fases 1–7 commitada.
Contexto acumulado: a **F47 (interface de batalha e GPDex fiéis)** em andamento,
agora com **HUD do Red** (nível `:L`, `HP:`, HP/EXP do jogador), menu
`LUTAR/PKMN/MOCHILA/FUGIR`, textos de batalha centralizados em
`strings_pt.json`/`strings_en.json`, **GPDex** em ordem nacional com ícones
16×16 e ficha sem corte, **tela de VS por classe**, **telas auxiliares
alinhadas ao Red** (time com status `OK/PSN/…`, resumo com status/OT/ID e
atributo especial, PC na ordem `RETIRAR/DEPOSITAR/SOLTAR/TROCAR CAIXA` e falas
da enfermeira localizadas) e **transições de batalha fiéis ao Red** (8 estilos
escolhidos pelos bits treinador/inimigo mais forte/masmorra, com espiral para
fora quando o inimigo é mais forte). Na **F51**, os golpes de status ganharam
subfamílias visuais por efeito (cura, sono, veneno, paralisia, confusão e
atributos ↑/↓), além da categoria por tipo, e todo golpe passou a tocar o SFX
certo desde o primeiro frame (também no modo sem animações). Agora as **165
animações de golpe são fiéis ao Red**: `battle_anims.json` (subanimações, frame
blocks, base coords e tilesets) e os tilesets `move_anim_0/1` são gerados do
pokered, o compilador reproduz transformações/modos/atrasos de
`DrawFrameBlock` e o `Gen1AnimPainter` desenha os OAMs com o offset de hardware
do GB, mantendo o fallback por tipo. Os **efeitos especiais de mon** agora são
fiéis: deslize para fora/meio/baixo/cima, investida horizontal (`TACKLE`,
`BODY_SLAM`), squish (`TELEPORT`/`SKY_ATTACK`), minimizar, quicar (`SPLASH`),
transformar, substituir, piscar/ocultar/mostrar e tremor do HUD inimigo, com
alvo correto (`hWhoseTurn` para o atacante e `CallWithTurnFlipped` para o
defensor) e animação contínua ao longo do quadro; as **partículas de tela**
(gotas de Surf/Mist/Toxic, pétalas, folhas, bolas espirais e pilares
ascendentes) saem do tileset do Red via `Gen1ParticlePainter`; a **captura**
usa as animações auxiliares do Red (`TOSS`/`SHAKE`/`POOF`/`HIDEPIC`/`SHOWPIC`);
e `SE_WAVY_SCREEN` distorce a arena por scanline com `WavyScreenLineOffsets`
do Red (255 quadros, tabela descendo uma linha por quadro) em
`Gen1WavyScreenPainter`. Goldens de batalha e do time regenerados em Linux e
`test/ui_matrix_test.dart` verde; suíte em **904 verdes**. Próximo: revisão da
campanha F48/F49. Na campanha, o **Pacote do Carvalho** e a **Pokédex** já
fecham o primeiro evento obrigatório: o atendente do Viridian Mart entrega o
pacote uma vez e só vende após a entrega ao Oak, que registra a Pokédex e a
flag `event_got_pokedex`. Completando o ciclo, o presidente do Fã Clube dá o
Vale-Bicicleta, a Loja de Bicicletas troca pelo Bicycle e o Snorlax das Rotas
12/16 toca a Poké Flauta, acorda e inicia batalha estática no nível 30. A
Poké Bola do terraço da Mansão de Celadon dá Eevee nível 25, e os fósseis do
Monte Lua permitem escolher uma única vez entre Fóssil Cupular e Espiral
(ambos somem do mapa depois). O cientista de Cinnabar revive Helix, Dome e
Old Amber no nível 30 após a entrega, e os Poké Balls do Dojô dão Hitmonlee ou
Hitmonchan (nível 30) após derrotar o mestre; a Silph Co dá Lapras nível 25 e o
vendedor do Centro do Monte Lua cobra ¥500 por Magikarp nível 5. Itens de chão
Gen 1 recebem flag `floor_item:<mapa>:<x>:<y>`, impedindo coleta repetida;
suíte em **915 verdes**.
Antes: a F45 ficou concluída (insígnias nos golpes de campo + Fly para cidades
visitadas), com testes de TM, loja, medicina, golpes de campo e widget VOAR.
Antes: os **151 ícones 16×16 nativos de party/PC** (F41 concluída): as 10
formas compartilhadas do Red (`mon`, `ball`, `helix`, `fairy`, `bird`, `water`,
`bug`, `grass`, `snake`, `quadruped`) extraídas de
`data/icon_pointers.asm`/`menu_icons.asm`, gravadas em
`assets/images/pokemon/icons/` e ligadas em `Species.iconAsset`, lista do time,
PC, troca em batalha e Hall da Fama. Antes: os **94 SFX fiéis do Gen 1** (61
da F50-T3 + 33 de mundo, itens, PC, batalha e slots), mais os jingles de evento
`jingle_badge`, `jingle_key`, `jingle_capture` e `jingle_levelup` sintetizados
dos SFX originais do Red em 16 kHz, com hooks de runtime para colisão,
barrancos, Força, Corte, itens, PC e fuga (F50-T6 concluída). Antes: o
**catálogo completo das 46 músicas fiéis do Gen 1** e as integrações de bike,
Hall da Fama, créditos e cura (F50-T5). Antes: as 32 trilhas e o bgm exato dos
**222 mapas** (F50-T4), os 61 SFX (F50-T3), as 11 trilhas representativas
(F50-T2) e os 151 gritos fiéis (F50-T1). Antes: retratos nativos dos
treinadores importados de `gfx/trainers/` (47 classes, 56×56) e ligados à tela
de VS pela ordem de `pic_pointers_money.asm` (P-04 concluída). Antes: sprites
nativos do Red nas 151 espécies (`Species.dex`) e evolução por troca via **Cabo
Link** (D15). As decisões de assets/áudio/troca/conexões estão registradas
(D13–D16). Antes: P2-T1 a P2-T7 concluídas e dados Gen 1 extraídos, incluindo os
334 treinadores de mapa ligados a classe/party/evento. Bolas e medicina fora de
batalha agora são data-driven. O motor jogável já delega dano, estágios,
Velocidade e precisão a `lib/core`. Iniciado o pipeline de sprites da Fase 3. A
tradução pt-BR foi gerada (`text_pt.json`, `items_pt.json`) e o
`Gen1DataLoader` monta um `GameData` completo de `assets/data/gen1/`. Os 222
mapas do Red também já são gerados em `assets/maps/gen1/` com atlas próprio
(`gen1.png`, 869 tiles) e o `Maps.loadGen1()` os carrega. Os 20 efeitos adiados
já estão ligados ao motor de batalha (`deferredEffects` → `Battle`).
**Novo:** o app (`main.dart`) passou a **subir na fonte Gen 1** (dados, mapas e
scripts), começa no quarto do Red (`reds_house_2f`) e o Oak do laboratório
entrega o inicial; itens sem ícone caem num fallback em vez de derrubar o boot.
O save v6 descarta os v5 antigos (conteúdo v1) para não carregar mapas que não
existem mais. O mundo agora **atravessa as conexões de borda** dos mapas com o
deslocamento em blocos do Red, entrando no tile oposto do mapa conectado, e
**pedras de FORÇA** se movem com o jogador; a Caverna de Pedra fica escura até
FLASH, os **barrancos** são pulados duas casas à frente, as **árvores de CORTE**
viram chão com o golpe e as **setas de movimento (spinners)** dos
ginásios/base Rocket forçam o caminho; os **itens ocultos** do Red são pegos
com A no tile certo e ficam gravados no save, as **lixeiras do Surge** abrem a
porta motorizada do ginásio e as **estátuas** mostram cidade/líder/insígnia;
PCs, **moedas e caça-níqueis**, bancos, interruptores da Mansão e o **quiz de
Cinnabar** já respondem no mundo. Os testes legados de conteúdo v1
continuam verdes via `Data.load()`
(padrão v1) até a aposentadoria da v1.

### Fase 1 — limpeza de assets e auditoria (2026-12-17)

- `store/` e `brand/` saíram de `assets/` (não entravam no APK); ferramentas e
  testes atualizados para os novos caminhos.
- Removido `assets/images/battle_bg.png`, cópia MD5 exata de
  `battle_bg_grass.png`; `generate_assets.py` não gera mais o duplicado e o
  preload deixou de citá-lo.
- `tools/check_assets.py` agora também falha para arquivo fora do `pubspec` e
  para mídia duplicada fora da allowlist documentada (ícones Gen 1
  compartilhados, retratos gêmeos do Red e criaturas v1 legadas), e roda no CI
  antes de format/analyze/test.
- Ícones de TM/HM ganharam contatos únicos via `tm_card_icon` (sem edição
  manual): `item_hm01/03/04` e os pares de TMs do mesmo tipo deixam de ser
  bytes idênticos; golden de `cave1_deep` regenerado.

### Fase 2 — paleta única, ambiente opcional e água 8-direções (2026-12-17)

- Paleta Python centralizada em `tools/palette.py` (`DMG`, `PALETTES`,
  `PALETTE_GROUPS`, `palette_for`); `build_maps_from_pokered.py`,
  `colorize_gen1_tileset.py` e `import_assets.py` importam a mesma fonte.
  `GbTones` em `lib/ui/fx/palette.dart` espelha os tons DMG canônicos.
- Ciclo dia/noite (`dayNight`) e clima (`weather`) agora começam **desligados**
  no estado novo/save; a seção ACESSO das opções permite ativar ambos. Mundo,
  encontros e batalha só aplicam tinta/clima e bônus quando a opção está ativa.
- Água ganhou máscara de costa de **8 direções** (N/NE/E/SE/S/SW/W/NW):
  `tools/generate_battle_fx.py` gera `assets/images/tilesets/water_coast.png`
  (256 tiles) e `MapRenderCache` pré-computa a máscara por tile; o runtime
  desenha a animação de água + borda de areia/espuma correta.
- Goldens de mapa regenerados (18 mapas afetados por clima desligado/costas) e
  novos testes para opções ambientais e máscara 8-direções.

### Fase 7 — consistência de save, opções, mapa→música e docs (2026-12-17)

- Save v6: `_decodeState` verifica a versão antes do checksum (saves ≤ v5
  ainda registram `lastDiscardedSaveVersion`), rejeita versões futuras e exige
  envelope com `state` + checksum FNV-1a válido; remover o checksum ou gravar
  o estado solto é rejeitado.
- Opções: `options.dart` centraliza `defaultGameOptions`/`normalizeOptions`/
  `optionString`/`normalizeVolume`; `GameState` novo e `fromJson` usam os
  defaults completos; volumes são limitados a 0..1 e tipos inválidos caem no
  fallback sem quebra de cast no controller. Opções válidas/desconhecidas são
  preservadas.
- Mapa→música: auditoria confirmou 248 entradas de `data/maps/songs.asm` e
  zero mapas sem música; os 222 mapas usam 24 BGM presentes no manifesto.
  Novo teste valida `map.bgm` contra `audio_manifest.json`.
- Docs: D4 corrigido para os dois modos reais (COR/GBC padrão, VERDE/GB
  opcional), D5 para save v6 (v≤5 descartados), `ARTE.md` e `PENDENCIAS.md`
  D-03 sincronizados com o runtime.
- Quatro testes novos; **1008 verdes**, analyze/format limpos,
  `check_assets.py` 0 erros (42 avisos legados), `check_audio.py --pokered` e
  `verify_parity.py --pokered` OK; APK release universal regerado
  (37.696.271 bytes, SHA-256 `27c514ff…`).

## Última verificação

| Comando | Resultado |
|---|---|
| `dart format .` | limpo |
| `flutter analyze` | 0 issues |
| `flutter test --concurrency=1` | **1019 verdes** |
| `python3 tools/check_assets.py` | 0 erros, 42 avisos (arte legada) |
| `python3 tools/check_audio.py --pokered /tmp/pokered` | OK (443 OGGs, 11,73 MB, pico 0,900) |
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
  tilesets/gen1.png` (869 tiles, 64 colunas, 16 px). Warps, conexões, objetos,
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
- `tools/build_scripts_from_pokered.py` gera 36 scripts de efeito em
  `assets/scripts/gen1/` (+ `script_bindings.json`, `textId` → script) para
  itens, TMs/HMs, flags (Poção da Rota 1, TM18/TM31/TM36, HM02, Master Ball,
  SS Ticket, Mr. Fuji etc.) e eventos de campanha (Pacote do Carvalho no
  balcão de Viridian, presidente do Fã Clube com o Vale-Bicicleta e a troca
  pelo Bicycle na Loja de Bicicletas, Eevee na Mansão de Celadon, escolha dos
  fósseis do Monte Lua, revival em Cinnabar, Dojô de Luta, Lapras da Silph Co
  e vendedor de Magikarp), com `--check` e validação no `verify_parity.py`.
  `Scripts.loadGen1()` carrega scripts + vínculos e o `Controller` executa o
  script quando o `textId` do NPC ou da placa tem efeito; escolhas SIM/NÃO já
  são traduzidas para `choice`; as trocas de NPC vivem em `trades.json` e os
  scripts com coins continuam fora do tradutor, mas os prêmios do Cassino já
  são modelados em `prizes.json` + `GameController.openPrizeVendor`.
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
- `assets/data/abilities.json` ficou órfão e foi removido na Fase 4 da
  auditoria.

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
  apontam para `assets/images/pokemon/{front,back}/<dex>.png` (ícones nativos
  em `icons/` desde a F41); o conteúdo v1 (`dex = 0`) continua usando
  `assets/images/creatures/`.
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
  **858 verdes**.

### Retratos nativos de treinador (P-04, concluído)

- `tools/import_assets.py --pokered` importa os 45 PNGs de `gfx/trainers/` e
  grava os **47 retratos** em `assets/images/trainers/<classe>.png` (56×56,
  4 tons, fundo externo transparente), na ordem de
  `data/trainers/pic_pointers_money.asm`; `CHIEF` herda o retrato de
  `SCIENTIST` e `UNUSED_JUGGLER` repete `JUGGLER`, como no Red.
- O manifesto `assets/images/trainers/manifest.json` registra o commit do
  pokered, a classe e a origem de cada retrato; a galeria vai para
  `docs/galeria/trainers.png`.
- Runtime: `Gen1TrainerClass.portraitAsset` (por `number`),
  `TrainerDef.portrait`, `Battle.trainerPortrait` e `TrainerVsBar.portrait`; a
  tela de VS usa `Image.asset` com `FilterQuality.none` e cai no atlas FX se o
  retrato não existir. `test/trainer_assets_test.dart` (2) valida manifesto,
  tamanho, tons e transparência.

### Ícones nativos 16×16 de party/PC (F41, concluído)

- `tools/import_assets.py --pokered` lê `data/pokemon/menu_icons.asm` (151
  nybbles na ordem da Pokédex) e `data/icon_pointers.asm` para gerar **151
  ícones 16×16** em `assets/images/pokemon/icons/<dex>.png`, com fundo externo
  transparente e 4 tons da paleta DMG.
- São as 10 formas do Red: `mon` (MonsterSprite), `ball` (PokeBallSprite),
  `helix` (FossilSprite), `fairy`, `bird`, `water` (Seel), `bug`, `grass`
  (plant), `snake` e `quadruped`. As 9 simétricas usam metade esquerda +
  espelhamento horizontal (como o OAM com XFLIP); `helix` usa o fóssil 16×16.
- Manifesto ganhou `iconSize: 16`, `icon`, `iconShape` e `iconSource`; galeria
  em `docs/galeria/icons.png`. `Species.iconAsset` aponta para os novos ícones
  (conteúdo v1 com `dex = 0` cai em `frontAsset`). Lista do time, PC, troca em
  batalha e Hall da Fama usam os ícones; golden `party` regenerado.
- `test/pokemon_assets_test.dart` valida os 151 ícones, dimensões, tons,
  transparência e o mapa das formas; `test/gen1_loader_test.dart` valida os
  caminhos das 151 espécies. Suíte em **868 verdes**.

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
  batalha, GPDex e mundo tocam o grito correto. Orçamento de áudio elevado de
  1,5 MB para 2,5 MB na F50-T1 e para **6 MB** na F50-T2 (total ~5,53 MB).
- `test/gen1_cries_test.dart` (2) valida as 151 entradas, unicidade, estágio e
  forma; suíte em **860 verdes**.

### SFX expandidos e jingles de evento fiéis (F50-T6, concluído)

- `tools/render_sfx.py`: `SFX_TARGETS` sobe de 61 para **94** SFX fiéis
  (`sfx_collision`, `sfx_ledge`, `sfx_strength`, `sfx_cut`, `sfx_item`,
  `sfx_key_item`, `sfx_badge`, `sfx_dex_added`, `sfx_pc_on/off/enter/exchange`,
  `sfx_swap`, `sfx_heal_ailment`, `sfx_healing_machine`, teleporte/voo, troca,
  Pokéflute, Safari, SS Anne, Pokédex, slots e `sfx_run`). Novo
  `JINGLE_SFX_TARGETS` converte `jingle_levelup`, `jingle_capture`,
  `jingle_key` e `jingle_badge` nos SFX originais do Red (16 kHz, canal de
  jingle). `tools/gb_sfx.py` passou a aceitar o canal 3 do Pokéflute.
- Runtime: colisão e barranco tocam `sfx_collision`/`sfx_ledge`; Força e Corte
  usam `sfx_strength`/`sfx_cut`; itens comuns usam `sfx_item` (itens-chave
  mantêm `jingle_key`); abrir/fechar o PC usa `sfx_pc_on`/`sfx_pc_off`, e o
  PC usa `sfx_pc_exchange`, `sfx_swap` e `sfx_shrink` para depositar/retirar,
  trocar caixa e soltar; fuga em batalha usa `sfx_run`.
- Áudio total: **~11,73 MB** de 12 MB (404 entradas; sem órfãos ou entradas
  faltando). Manifesto ganhou testes que garantem que todo literal
  `sfx_*`/`jingle_*` usado em `lib/` existe no manifesto. Suíte em
  **867 verdes**.

### SFX fiéis do Gen 1 (F50-T3, concluído)

- `tools/gb_music.py` agora suporta `square_note`/`noise_note`, `pitch_sweep`
  e `note_type speed, volume, fade` com os três argumentos (canal de onda
  incluído).
- `tools/gb_sfx.py` lê os cabeçalhos e scripts de `audio/sfx`; `tools/render_sfx.py
  --pokered --all` gera os **61** SFX do runtime em `assets/audio/sfx_*.ogg`
  (16 kHz, mono, Vorbis), com `source: pokered` no manifesto (UI, mundo,
  batalha, status, captura e categorias de golpe do `move_anims.json`).
- `tools/generate_audio.py --pokered` integra os SFX; sem pokered, preserva os
  OGGs/entradas Gen 1. Áudio total da época: **~5,70 MB** de 6 MB.
- `test/audio_contract_test.dart` valida os 61 SFX com fonte `pokered`;
  suíte em **862 verdes**.

### Músicas fiéis do Gen 1 — catálogo completo (F50-T5, concluído)

- `tools/render_music.py --pokered --all` completa as **46 faixas** de
  `audio/music/*.asm`: bike, surf, Hall da Fama, encontros (`meet*`/
  `museumguy`), `introbattle`, `unusedsong`, jingle de cura (`pkmnhealed`),
  `jigglypuffsong` e `credits`. Loops usam par intro/loop; one-shots e jingles
  `pokered` usam `loop: false` (16 kHz mono Vorbis).
- Runtime: Bicicleta toca `bgm_bikeriding` e restaura a trilha do mapa; Hall
  da Fama toca `bgm_hall_of_fame`; créditos tocam `jingle_credits`; cura usa
  `jingle_heal` fiel.
- Áudio total: **~11,42 MB** de 12 MB (8,95 MB BGM, 0,60 MB jingles, 0,42 MB
  SFX, 1,44 MB gritos). Sem órfãos ou entradas faltando no manifesto.
- `test/audio_contract_test.dart` valida o catálogo completo de 46 músicas,
  jingles fiéis em 16 kHz e o teto de 12 MB. Suíte em **865 verdes**.

### Músicas fiéis do Gen 1 — mapa exato e vitórias (F50-T4, concluído)

- `tools/render_music.py --pokered --all` gera **32 trilhas fiéis**: as 24
  músicas de mapa de `data/maps/songs.asm`, título/batalha final/batalhas
  selvagem-treinador-líder (F50-T2) e os 3 temas de vitória (`defeated*.asm`,
  one-shot com `loop: false`). As faixas antigas foram regeradas com a correção
  de `note_type speed, volume, fade`.
- `tools/build_maps_from_pokered.py` lê `data/maps/songs.asm` e mapeia as 222
  constantes de mapa para o asset exato (`bgm_pallettown`, `bgm_gamecorner`,
  `bgm_silphco`, `bgm_cinnabarmansion`, etc.).
- `tools/generate_audio.py` preserva/integra os novos alvos. Orçamento de áudio
  elevado de 6 MB para **12 MB**; total atual **~9,72 MB** (7,79 MB de BGM +
  ambiências, 1,38 MB de gritos, 0,41 MB de SFX e 0,06 MB de jingles).
- `test/audio_contract_test.dart` valida as 24 músicas de mapa, os 3 temas de
  vitória e o teto de 12 MB; `test/gen1_maps_test.dart` valida o bgm exato de
  mapas representativos. Suíte em **864 verdes**.

### Músicas fiéis do Gen 1 (F50-T2, concluído)

- `tools/gb_music.py` parseia `audio/music/*.asm` (labels, `sound_call`,
  `sound_ret`, `sound_loop`, tempo, notas, duty, envelope, vibrato, ondas e
  bateria) e sintetiza as quatro vozes do APU. Frequências seguem
  `audio/notes.asm`; semântica de tempo/loop segue `audio/engine_1.asm`.
- `tools/render_music.py --pokered --all` renderiza **11** trilhas
  representativas (Title, Routes1, Cities1, Dungeon2, Dungeon3,
  IndigoPlateau, FinalBattle, Pokecenter, Wild/Trainer/GymLeader battle) em
  pares `bgm_*_intro.ogg` + `bgm_*_loop.ogg` e atualiza o manifesto com
  `source: pokered`. As faixas genéricas da v1 foram substituídas; as músicas
  restantes continuam da v1 (os SFX foram substituídos na F50-T3).
- `tools/generate_audio.py --pokered` integra a regeração de gritos e músicas;
  sem pokered, preserva os OGGs/entradas Gen 1 já existentes.
- Limitação: o Red faz loop independente por canal; o asset único usa o maior
  ponto de loop e pode ter emenda de fase. A alternativa fiel (quatro stems
  sincronizados) fica para uma iteração futura.
- `test/audio_contract_test.dart` valida par intro/loop, ausência de órfãos e
  orçamento ≤ 6 MB. Suíte em **861 verdes**.

## Fase 2 — o que falta

- **P2-T2b** tradução pt-BR, loader Gen 1 e mapas (`assets/maps/gen1/`) prontos;
  scripts de efeito já gerados (31) com vínculos `textId` → script; o app já
  sobe na Gen 1 (P2-T2c). Falta **aposentar a v1**: migrar os 57 arquivos de
  teste legados e `assets/maps/`/`assets/scripts/` para os ids do Red, completar
  os scripts (trocas/coins/chamadas customizadas) e gerar a arte de itens.
- **P2-T4b concluída:** os 20 efeitos adiados já estão no motor (Reflect, Light
  Screen, Mist, Focus Energy, Leech Seed, Haze, Disable, Substitute, Rage,
  Charge, Fly, Thrash/Petal Dance, Bide, Metronome, Mimic, Mirror Move,
  Whirlwind/Roar/Teleport, Conversion, Transform e trapping).

## Pendências

Ver [`PENDENCIAS.md`](PENDENCIAS.md).


## Auditoria de limpeza em 9 fases (2026-12-17)

- **Fase 1 — limpeza de assets/repositório (concluída, `2ab4de1`):**
  `assets/store/`→`store/`, `assets/brand/`→`brand/`, remoção de duplicados
  comprovadamente sem uso, allowlist documentada em `tools/check_assets.py`
  (mantendo duplicados Gen 1 intencionais, retratos gêmeos do Red e criaturas
  v1 legadas), ícones TM/HM únicos, golden `cave1_deep`, CI executando
  auditoria de assets com Pillow.
- **Fase 2 — paleta única, ambiente opcional e água 8-direções (concluída,
  `afc95ea`):** `tools/palette.py` como fonte canônica Python; `build_maps`,
  `colorize_gen1_tileset` e `import_assets` importam dele; `GbTones` alinhado
  ao DMG. `dayNight`/`weather` passam a ser opt-in (default `false`),
  configuráveis na página ACESSO; mundo/encontros/batalha respeitam as flags.
  Costa de água em 8 direções via `water_coast.png` (256 tiles) e
  `RenderCache.coastMasks/coastMask`, overlay no mundo. 18 goldens de mapa
  regenerados e novos testes de render/day-cycle.
- **Fase 3 — sprites nativos de NPC (concluída nesta sessão):**
  `tools/import_assets.py` importa os 67 PNGs de `/tmp/pokered/gfx/sprites/`
  para sheets RGBA 16×128 (8 frames) em `assets/images/chars/gen1/` +
  `manifest.json`; `world_game.dart` resolve `originalSprite` via
  `originalSpriteSlug` (`SPRITE_GHOST`→`monster`) e carrega o manifest no
  boot; NPCs Gen 1 deixam de usar o `FxAtlas`. Novo
  `test/gen1_npc_sprites_test.dart`; APK universal regerado (37,7 MB).
- **Fase 4 — 151 Pokémon reais (concluída nesta sessão):** auditoria
  independente contra o `pret/pokered` confirmou sprites nativos (151 frentes
  56×56, costas 32×32 exibidas em 64×64, ícones 16×16) e dados completos
  (stats, tipos, EXP, crescimento, 52 evoluções por nível + 16 por pedra + 4
  por troca, learnsets, TMs/HMs e Pokédex). Novo
  `test/gen1_species_audit_test.dart` (2) e âncora 56/64 em
  `battle_layout_test`; removido o órfão v1 `assets/data/abilities.json`.
  Criaturas/mapas/scripts v1 ficam para a aposentadoria na Fase 9; suíte em
  **995 verdes**.
- **Fase 5 — animações de golpe e captura (concluída nesta sessão):** os 165
  golpes compilam com estímulo visual e usam o caminho fiel do Red, inclusive
  os só de efeito de tela (`CONFUSION`, `LEER` etc.) via
  `Gen1AnimFrame.hasVisuals`; contrato cobre os 38 `SE_*` do compilador;
  `reduceFlashes` limita também sprites e o flash de encontro no mundo com
  teto comum de 0,18; captura fiel com 0 balanços toca só TOSS+POOF, fuga com
  balanços esconde/mostra o mon, sons duplicados removidos e estouros
  centrados na esfera; guarda de `mounted` em `_gen1AttackFx`. Novos testes em
  `accessibility_test`, `encounter_transition_test` e
  `gen1_battle_anims_test`; suíte em **1001 verdes**, APK release regerado.
- **Fase 6 — som (concluída nesta sessão):** `gb_sound.encode_ogg` mede o pico
  decodificado e reencoda até ≤ 0,90; 443 OGGs regerados (pico máximo 1,50 →
  0,900, pacote 11,73 MB), `tools/check_audio.py` audita clipping/orçamento e
  fidelidade dos 151 gritos, 46 músicas e 94 SFX (no CI); `AudioService`
  respeita `loop` de BGM one-shot/resumo e usa geração por voz contra vazamento
  e corrida de conclusão (também no backend, que mantém loops pendentes até o
  `stopSfx`); 3 testes novos; suíte em **1004 verdes**, APK release regerado.
- **Fase 7 — consistência (concluída nesta sessão):** save v6 exige envelope +
  checksum (versão antiga ainda registra descarte; versão futura rejeitada);
  `options.dart` centraliza defaults/normalização e evita casts inválidos no
  controller; 222 mapas validados contra as BGM do manifesto; D4/D5/ARTE/
  PENDENCIAS sincronizados; 4 testes novos; suíte em **1008 verdes**, APK
  release regerado.
- **Pendente (Fases 8–9):** QA em aparelho/release e refazer documentação sem
  duplicados. Ver [`RETOMADA_AUDITORIA.md`](RETOMADA_AUDITORIA.md).
