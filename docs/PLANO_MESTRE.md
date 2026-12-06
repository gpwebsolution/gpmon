# GPMON — PLANO MESTRE DE RETOMADA (documento vivo)

> Objetivo deste arquivo: ser a **fonte única de verdade** do que já está pronto,
> do que falta e da ordem exata de execução. Toda nova conversa deve começar
> lendo este arquivo, marcar `[x] V` no que foi concluído e seguir a próxima
> fase pendente. Nada de "loucura": uma tarefa por vez, com teste e commit.

## Legenda de status

| Marca | Significado |
|---|---|
| `[x] V` | Concluído e verificado (`flutter analyze` + `flutter test` verdes) |
| `[~]` | Em andamento nesta conversa |
| `[ ]` | Pendente |
| `[!]` | Bug confirmado / bloqueante |
| `(P0)` | Prioridade máxima (quebra o jogo) |
| `(P1)` | Prioridade alta (experiência principal) |
| `(P2)` | Prioridade média (polimento) |
| `(P3)` | Prioridade baixa (extra) |

---

## 0. COMO RETOMAR EM UMA NOVA CONVERSA (leia isto primeiro)

Cole no início da próxima conversa:

```text
Continue o GPMON. Leia docs/PLANO_MESTRE.md e PROGRESS.md.
Regras: (1) execute UMA tarefa por vez na ordem das fases pendentes;
(2) rode `dart format .`, `flutter analyze` e `flutter test` antes de concluir;
(3) marque `[x] V` no PLANO_MESTRE e registre a tarefa no PROGRESS.md;
(4) se algo já estiver feito, confira e marque, não reescreva;
(5) não quebre assets gerados por tools/ — a fonte é o script Python.
Estado atual: FASE 13 completa (porta/escada, START/SELECT, áudio de encontro,
layout e 3 slots de save). F14-T0/T1 (fundo full-bleed e viewport imersivo em
`BattleViewport`) e F15-T0/T1/T3/T5 (encontros raros pós-campeão, raridade por
espécie, lendário Dracoluz e aviso "CRIATURA RARA!"), F15-T2 (encontros por
raridade e `requiresBadges`), F16-T1 (Elite 4 + Campeão em dados/scripts) e
F16-T2/T3 (mapa da Liga, portão por insígnias e sala do Campeão), F16-T4/T5
(final na vitória sobre o Campeão, Hall da Fama expandido e pós-jogo), F15-T4
(variante rara "brilho" com paleta em runtime e SFX próprio), F14-T2 (fundo de
batalha por contexto) e F14-T3 (moldura/parallax leve e ambiente por contexto)
estão prontos. Próxima tarefa = F14-T4 (tela "VS treinador").
```

Checklist de retomada rápida:

- [ ] `git status` limpo (ou só com o que a conversa anterior deixou)
- [ ] `flutter analyze` → `No issues found!`
- [ ] `flutter test` → todos verdes (contagem atual em PROGRESS.md)
- [ ] Ler a seção **Registro de progresso** no fim deste arquivo
- [ ] Escolher a primeira tarefa `[ ]` da fase mais baixa ainda aberta
- [ ] Implementar, testar, marcar `[x] V`, atualizar PROGRESS.md

---

## 1. RETRATO ATUAL DO PROJETO

**Stack:** Dart + Flutter + Flame. Tela lógica Game Boy **160×144** (10:9),
pixel art, áudio chiptune procedural, mapas estilo Tiled em JSON.

**Alvos:** Android (APK), Windows, Linux. `applicationId` `com.gpwebsolution.gpmon`.

**Números atuais (baseline verde):**

| Item | Quantidade | Observação |
|---|---|---|
| Espécies | 22 (7 linhas × 3 estágios + 1 lendário) | `assets/data/species.json` |
| Golpes | 45 + `struggle` | `assets/data/moves.json` + `move_anims.json` |
| Mapas | 15 | 9 da jornada + portão, 4 salas de Elite e sala do Campeão |
| Ginásios / insígnias | 2 (Rocha e Maré) | Liga com 4 Elites + Campeão nos dados |
| Treinadores | 11 | 6 da jornada + 4 Elites + Campeão Aurélio |
| Scripts | 29 | inclui `league_gate`, `league_heal` e NPCs da Liga |
| Áudio | 110 WAV / ~6,91 MB / 103 entradas | `assets/audio` + manifesto |
| Sprites criatura | 44 PNG (22 frente + 22 costas) | `assets/images/creatures` |
| Fundos de batalha | 4 (grama, água, caverna, ginásio) | `assets/images/battle_bg_*.png` |
| Testes | 188 | `test/` |
| Save | 3 slots, envelope `{savedAt,state}`, v1→v2 | `lib/game/save_storage.dart` |
| Controles | teclado + D-Pad + A/B + START/SELECT (toque) | `lib/main.dart` |

**Arquitetura relevante:**

```
lib/main.dart                shell, teclado, layout responsivo, overlays
lib/game/controller.dart     estado, scripts, batalha, menus, save/listar
lib/game/world_game.dart     render do mundo, warps, encontros, NPCs, fade
lib/game/battle.dart         motor de batalha (fórmulas Gen 1)
lib/game/input.dart          enum Btn + InputRouter (teclado/toque)
lib/game/audio.dart/audio/   serviço, backend, manifesto/prioridades
lib/ui/touch_controls.dart   D-Pad e A/B na tela
lib/ui/battle_overlay.dart   tela de batalha (intro, golpes, captura)
lib/ui/fx/                   atlas, frame clock, timeline, HUD, fonte pixel
assets/data/*.json           conteúdo 100% em JSON
assets/maps/*.json           mapas Tiled
tools/*.py                   geradores reprodutíveis (arte, áudio, mapas)
docs/                        auditoria, manual, este plano
```

---

## 2. DIAGNÓSTICO — BUGS E LACUNAS CONFIRMADOS

### 2.1 Problemas relatados pelo jogador

| # | Relato | Causa técnica | Status |
|---|---|---|---|
| B1 | "Jogo sem porta / não vejo saída" | O quarto (`home_up`) usava `=` (tile 11 = cerca, **sólido**) como escada em `(6,5)`; a casa também tinha a "escada" em piso comum invisível em `(6,2)`. O jogador começava no quarto e **não conseguia descer**. | `[x] V` corrigido em F13-T1 |
| B2 | "Não tem controle START/SELECT de Game Boy" | `Btn` só tem `up/down/left/right/a/b`; `touch_controls.dart` só desenha D-Pad + A/B; `main.dart` mapeia só Z/Enter/Espaço e X/Esc. | `[x] V` F13-T2 |
| B3 | "Não ouço áudio quando um Pokémon é encontrado" | `startWild()` chamava `sfx_encounter` e trocava a BGM na hora; agora há jingle + cry + flash antes da batalha. | `[x] V` F13-T3 |
| B4 | "Batalha deve preencher a tela toda e ter áudio" | `BattleOverlay` desenha dentro de `GbScaled` 160×144; em telas grandes sobra moldura preta. F14-T0 cobriu a moldura com `battle_bg` full-bleed; falta o viewport imersivo real (F14-T1). | `[~]` F14-T0 feito / F14-T1 |
| B5 | "Pokémon raros só aparecem depois das ligas" | `requiresFlag`/`requiresBadges`, tabelas `rare_route1/2` e raridade por espécie; raros/lendário liberados por `champion` e aviso "CRIATURA RARA!" na intro. | `[x] V` F15/F16 |
| B6 | "Faltam imagens no jogo, ligas, pokémons raros" | 22 espécies (inclui o lendário Dracoluz), 2 ginásios, Elite 4 + Campeão, raridade e raro pós-campeão. | `[x] V` F15/F16 |
| B7 | "Áudios/animações nível muito superior" | Mixagem e animações são procedurais boas, mas curtas; falta camada de polimento (cries únicos por espécie, transições, reverb fake, camadas). | `[ ]` F17/F18 |

### 2.2 Dívidas técnicas observadas no código

- [x] V `main.dart` — layout (`screen` + `Expanded`) commitado e validado em retrato/paisagem na F13-T4; fundo full-bleed na F14-T0.
- [ ] `world_game.renderWorld` desenha a porta (tile 7) com `world_door`, mas o quarto/casa não tinham porta real (corrigido parcialmente; ver F13-T1 e F19 para tile de escada dedicado).
- [ ] Teste `test/data_test.dart` fixa `range(0,15)` para tiles — ao adicionar tile novo, atualizar para derivar do tileset.
- [ ] `BattleOverlay` depende de `GbScaled`; para tela cheia é preciso separar "frame lógico" de "viewport".
- [ ] Encontros não têm tabela por horário/raridade/shininess.
- [ ] Não há menu de opções de teclado/remap nem tela de seleção de 3 slots (só usa `selectedSlot`).
- [ ] `startWild` não registra "seen" antes da animação de encontro; ideal tocar cry/jingle durante a transição.

---

## 3. MATRIZ DE REFERÊNCIA — POKÉMON RED × GPMON

Serve para guiar o escopo "igual ao game, mas original".

| Sistema do Red | GPMON hoje | Falta | Fase |
|---|---|---|---|
| 151 criaturas, 8 ginásios + Elite 4 | 22 criaturas (1 lendário), 2 ginásios | volume, liga, campeão | F16/F19 |
| Encontros por rota/raridade | comum + raro pós-campeão, `rarity` por espécie | lendários condicionais e aviso | F15 |
| Intro de batalha (flash + jingle + cry) | flash/jingle + cry sincronizado | refinamento por contexto | F13-T3/F17 |
| Batalha em tela cheia | fundo full-bleed atrás do frame | viewport imersivo real | F14 |
| Menu START (time, mochila, save) | B abre pausa | START dedicado + SELECT | F13-T2 |
| Save no menu + 3 slots na UI | save/pause pronto | tela de slots | F13-T5 |
| BGM por área + loop | pronto (intro/loop) | mais trilhas e mixagem | F18 |
| Cry distinto por espécie | pronto (procedural) | variação/qualidade | F18 |
| Animação de golpe por tipo | pronto (declarativo) | mais frames, câmera | F17 |
| Evolução/captura/level-up | pronto | polir tempos | F17 |
| Rival, líderes, insígnias | parcial | liga e pós-jogo | F16 |
| PC/Dex/loja/TM | pronto | UX e ícones | F20 |
| Opções (texto, som, controles) | parcial | tela cheia de opções | F21 |

---

## 4. FASES CONCLUÍDAS (histórico com V)

> Extraído de `PROGRESS.md`. Não reimplementar; apenas conferir se continua verde.

- [x] V **F1** — Núcleo de animação por frames (`FrameClock`, `Timeline`, `FxLayer`, `PaletteService`).
- [x] V **F2** — Pipeline de arte de FX (atlas, esferas, partículas, treinadores, HUD, fonte pixel, mundo animado).
- [x] V **F3** — Transições de batalha e introdução de criaturas.
- [x] V **F4–F7** — Áudio v2, golpes declarativos, batalha fiel ao Red, captura/evolução.
- [x] V **F8** — Mecânica Gen 1 e estabilização (crítico, stat exp, esfera bloqueada, sono, insígnias, save).
- [x] V **F9** — Volume na UI e BGM com intro + loop.
- [x] V **F10** — Transições por contexto, mundo animado e HUD fiel.
- [x] V **F11/T1–T7** — Testes, animação por golpe, dano, ducking, transição forte, mundo animado, peso do áudio.
- [x] V **F12/T0–T7** — Loja, GPDex, PC, fade, conteúdo/TMs, final/CI, duas salas iniciais, SFX por tipo.
- [x] V **P1** — Arquitetura de dados em JSON, loaders, scripts, save v2, 3 slots, migração v1.

---

## 5. ROADMAP — PRÓXIMAS FASES (uma tarefa por vez)

### FASE 13 — Correções críticas de jogabilidade (P0)
Objetivo: o jogo precisa ser jogável de ponta a ponta sem travar.

- [x] V **F13-T1** — Porta/escada visível e funcional entre quarto e casa.
  - **Feito:** `tools/build_maps.py` — quarto (`home_up`) e casa (`home`) usam
    porta (`D`/tile 7) em `(6,5)`; warps simétricos `home_up(6,5)↔home(6,5)`.
    Mapas regenerados; `test/data_test.dart` verde (10 testes).
  - **Arquivos:** `tools/build_maps.py`, `assets/maps/home.json`, `assets/maps/home_up.json`.
  - **Aceite:** ao começar, o jogador vê uma porta/escada e desce para a casa.
- [x] V **F13-T2 (P0) — START/SELECT no controle de toque e no teclado.**
  - **Feito:** `Btn` ganhou `start`/`select`; novo widget `StartSelect` (pílulas)
    em retrato e paisagem; teclado `P` = START e `Shift` = SELECT; START abre a
    pausa, SELECT alterna o som. `test/input_test.dart` adicionado.
  - `touch_controls.dart` mantém D-Pad/A/B; layout com `FittedBox` evita overflow.
  - **Aceite:** START abre menu; SELECT executa ação; toque e teclado funcionam.
- [x] V **F13-T3 (P0) — Transição de encontro com áudio audível.**
  - **Feito:** novo `jingle_encounter` gerado por `tools/generate_audio.py`
    (manifesto com 97 entradas). `RpgGame.startEncounter` congela o jogador,
    toca jingle + cry, pisca a tela (~0,85 s) e só então inicia a batalha;
    `controller.startWild` usa `encounterPending` para não duplicar.
  - **Arquivos:** `lib/game/world_game.dart`, `lib/game/controller.dart`,
    `tools/generate_audio.py`, `assets/audio/jingle_encounter.wav`,
    `assets/data/audio_manifest.json`.
  - **Aceite:** encontro toca jingle + cry de forma clara antes da BGM; jogador
    não anda durante a transição. Áudio continua reprodutível e < 7 MB.
- [x] V **F13-T4 (P1) — Layout responsivo (retrato/paisagem).**
  - **Feito:** retrato agora limita a altura do deck (`min(30% da tela, 260)`) e
    reserva o restante para a tela 10:9, eliminando overflow; `StartSelect` fica
    em `FittedBox` nos dois modos. Teste de widget do controle em tela estreita.
  - **Aceite:** sem overflow; tela inteira visível; controles acessíveis.
  - **Pendência:** conferir em aparelho real (visual).
- [x] V **F13-T5 (P1) — Seleção visual de 3 slots de save.**
  - **Feito:** CONTINUAR no título abre a lista dos 3 slots com nome, tempo e
    insígnias; A carrega o slot escolhido, B volta; slots vazios dão erro.
    `VolumeRow` virou `Expanded` para não estourar com fontes largas.
  - **Arquivos:** `lib/ui/title_screen.dart`, `lib/ui/gb.dart`,
    `test/title_slot_test.dart`.
  - **Aceite:** escolher entre os 3 slots; vazio não carrega; B cancela.

### FASE 14 — Batalha em tela cheia e imersiva (P0/P1)
Objetivo: batalha preenchendo a tela toda, como pedido.

- [x] V **F14-T0** — Fundo de batalha full-bleed sem moldura preta.
  - **Feito:** em `lib/main.dart`, quando `ctrl.battle != null`, o fundo do
    viewport usa `battle_bg.png` em `BoxFit.cover` (pixel nítido), cobrindo as
    faixas pretas ao redor do frame 160×144. Controles de toque seguem ativos.
  - **Aceite:** sem moldura preta ao redor da batalha em retrato/paisagem.
- [x] V **F14-T1** — Separar viewport de batalha do frame 160×144.
  - **Feito:** novo `lib/ui/battle/battle_viewport.dart` isola o frame lógico
    160×144 do viewport. `BattleOverlay` usa `BattleViewport` (modo imersivo):
    `Stack` com `battle_bg` em `BoxFit.cover` cobrindo a área toda e a cena
    160×144 centralizada em `FittedBox` (`BoxFit.contain`, pixels nítidos).
    `main.dart` deixa de forçar `AspectRatio` durante a batalha, então o
    viewport ocupa a área disponível em retrato e paisagem; controles seguem no
    deck/colunas, fora da cena. `battle_bg` externo removido (agora no viewport).
  - **Arquivos:** `lib/ui/battle/battle_viewport.dart`, `lib/ui/battle_overlay.dart`,
    `lib/main.dart`, `test/battle_viewport_test.dart`.
  - **Teste:** widget em 360×800, 800×360 e 1280×720 sem overflow; suíte → 167.
  - **Aceite:** em celular a batalha ocupa a tela; nada cortado; texto legível.
- [x] V **F14-T2** — Fundo de batalha por bioma/contexto (grama, água, caverna, ginásio).
  - **Feito:** `tools/generate_assets.py` gera 4 fundos (grama, água, caverna,
    ginásio) a partir do mesmo desenho com paletas e detalhes por tema. Cada
    mapa ganhou a propriedade `battleBg` no `build_maps.py`; `MapDef`/loader
    expõem o valor, `Battle.battleBg` carrega o contexto e o
    `BattleViewport`/`BattleOverlay` usam o asset certo no full-bleed e na cena
    160×144 (fallback grama). Rota 2 = água, ginásio/Liga = ginásio, Elite 4 e
    sala do Campeão = caverna.
  - **Arquivos:** `tools/generate_assets.py`, `tools/build_maps.py`,
    `assets/maps/*.json` (regenerados), `lib/game/world/map_models.dart`,
    `lib/game/world/tiled_loader.dart`, `lib/game/battle.dart`,
    `lib/game/controller.dart`, `lib/ui/battle/battle_viewport.dart`,
    `lib/ui/battle_overlay.dart`.
  - **Teste:** todo mapa tem `battleBg` válido e asset existente; Rota 2/Ginásio/
    Campeão conferidos; `battleBgAsset` cobre os 4 temas e faz fallback;
    batalha carrega o contexto. `flutter test` → 187.
  - **Aceite:** batalhas usam fundo coerente com o mapa/contexto, sem moldura
    preta e com pixel nítido.
- [x] V **F14-T3** — Moldura/parallax leve e som ambiente por contexto.
  - **Feito:** `BattleViewport` ganhou uma camada `_BattleAtmosphere` com
    `FrameClock`/`Ticker` (sem timers) que desenha moldura de cantos e partículas
    à deriva com cor por tema. O áudio gerou 4 loops ambientes de 1,5 s (grama,
    água, caverna, ginásio) em 22050 Hz/8-bit; `AudioService.playAmbient` usa um
    canal reservado (voz 6), mix baixo, é idempotente e não é roubado por SFX.
    `BattleOverlay` inicia/para o ambiente conforme `battleBg`.
  - **Arquivos:** `lib/ui/battle/battle_viewport.dart`,
    `lib/ui/battle_overlay.dart`, `lib/game/audio.dart`,
    `tools/generate_audio.py`, `test/audio_service_test.dart`,
    `test/audio_contract_test.dart`.
  - **Teste:** ambiente toca em loop no canal reservado e para; contrato de áudio
    aceita `amb_*` em 22050/8-bit; total 6,91 MB (teto 7 MB). `flutter test` → 188.
  - **Aceite:** fundo tem moldura/parallax leve sem moldura preta e ambiente
    discreto por contexto, sem competir com BGM/SFX.
- [ ] **F14-T4** — Barra de "vs treinador" com sprite grande e nome.

### FASE 15 — Raridade, raros e lendários (P1)
Objetivo: raros só após as ligas, como no Red.

- [x] V **F15-T0** — Encontros raros condicionados à flag `champion`.
  - **Feito:** `EncounterTable.requiresFlag` + `unlockedBy`; `MapDef.rareEncounterId`;
    `tools/build_maps.py` emite `rareEncounterId` em `route1`/`route2`;
    `encounters.json` ganhou `rare_route1`/`rare_route2` (formas evoluídas)
    liberadas só com a flag `champion`. `world_game` rola o raro antes do normal.
  - **Arquivos:** `lib/game/data/models.dart`, `lib/game/data/loader.dart`,
    `lib/game/world/map_models.dart`, `lib/game/world/tiled_loader.dart`,
    `lib/game/world_game.dart`, `lib/game/controller.dart`,
    `tools/build_maps.py`, `assets/data/encounters.json`,
    `test/rare_encounter_test.dart`.
  - **Aceite:** antes do campeão, nenhum raro aparece; depois, chance por passo.
- [x] V **F15-T1** — Campo `rarity` em espécies (`common/uncommon/rare/legendary`).
  - **Feito:** enum `Rarity` + `Species.rarity`/`isRare`; loader valida o campo;
    `species.json` marca 7 comuns (iniciais), 7 incomuns (formas intermediárias)
    e 7 raras (formas finais).
  - **Arquivos:** `lib/game/data/models.dart`, `lib/game/data/loader.dart`,
    `assets/data/species.json`, `test/rare_encounter_test.dart`.
  - **Aceite:** toda espécie tem raridade válida; formas finais são raras.
- [x] V **F15-T2** — Tabelas de encontro por raridade + `requiresBadges`/`requiresFlag`.
  - **Feito:** `EncounterTable.requiresBadges` (mínimo de insígnias) somado ao
    `requiresFlag` em `unlockedBy(flags, {badges})`; `totalWeight`; pesos padrão
    por `Rarity.baseWeight` quando o slot omite `weight`; loader valida espécie,
    níveis, peso > 0, soma > 0 e faixa 0–8 de insígnias. `GameState.badgeCount`
    (popcount) alimenta `world_game`; `startWild` marca `rareWild` também para
    tabelas por insígnia. `rare_route1/2` exigem 2 insígnias + `champion`.
  - **Arquivos:** `lib/game/data/models.dart`, `lib/game/data/loader.dart`,
    `lib/game/models.dart`, `lib/game/world_game.dart`, `lib/game/controller.dart`,
    `assets/data/encounters.json`, `test/rare_encounter_test.dart`.
  - **Teste:** bloqueio/liberação por insígnias, soma de pesos > 0, espécies
    resolvem, pesos por raridade decrescentes; suíte → 170.
  - **Aceite:** tabelas só entram quando flag + insígnias satisfeitas; dados
    inválidos falham no loader.
- [x] V **F15-T3** — Lendário com gatilho pós-campeão.
  - **Feito:** nova espécie **Dracoluz** (`dragon/electric`, raridade
    `legendary`, 2,4 m) com front/back gerados por `tools/generate_assets.py` e
    cry próprio (manifesto com 98 entradas). Entra só em `rare_route2`, com peso
    baixo, liberada pela flag `champion`.
  - **Arquivos:** `assets/data/species.json`, `assets/data/encounters.json`,
    `tools/generate_assets.py`, `assets/images/creatures/dracoluz_*.png`,
    `assets/audio/cry_dracoluz.wav`, `test/rare_encounter_test.dart`.
  - **Aceite:** antes do campeão é impossível encontrá-lo; depois, raro na Rota 2.
- [x] V **F15-T4** — "Brilho"/variante rara (shiny original) com SFX e paleta.
  - **Feito:** `PixelImage` aceita `shiny` e aplica uma rotação de matiz (140°)
    em runtime, sem PNG extra; a batalha mostra a paleta no sprite inimigo,
    no time/resumo e nos boxes do PC. `BattleEvent.shiny` toca o novo
    `sfx_shiny` (arpejo cristalino) antes de "CRIATURA BRILHANTE!", com flash
    curto. A flag `shiny` já persistia no save e foi coberta por teste.
  - **Arquivos:** `lib/ui/gb.dart`, `lib/game/battle.dart`,
    `lib/ui/battle_overlay.dart`, `lib/ui/pause_overlay.dart`,
    `lib/ui/pc_overlay.dart`, `tools/generate_audio.py`, `test/shiny_test.dart`,
    `test/battle_intro_test.dart`.
  - **Teste:** shiny sobrevive ao save; `PixelImage` só filtra quando shiny;
    intro emite `EvKind.shiny` + mensagem e `sendOut` carrega `shiny`.
    Áudio em 99 entradas/106 WAVs (~6,78 MB); `flutter test` → 184.
  - **Aceite:** variante rara tem paleta distinta, som próprio e continua
    aparecendo após capturada.
- [x] V **F15-T5** — UI de aviso "Criatura rara!" na transição.
  - **Feito:** `Battle.rareWild` + mensagem "CRIATURA RARA!" antes do texto de
    entrada; `startWild` marca `rareWild` quando a tabela forçada tem
    `requiresFlag`. O cry da espécie continua sendo tocado no envio.
  - **Arquivos:** `lib/game/battle.dart`, `lib/game/controller.dart`,
    `test/battle_intro_test.dart`.
  - **Pendência:** SFX/cry exclusivo de raro fica para a fase de áudio (F18-T2).
- **Aceite:** antes das ligas os raros/lendários estão bloqueados; depois aparecem.

### FASE 16 — Ligas, Elite e pós-jogo (P1)
- [x] V **F16-T1** — Estrutura de Liga (4 elites + campeão) em `trainers.json`/scripts.
  - **Feito:** `elite1`–`elite4` (níveis 16–24) e `champion` (26–28) em
    `trainers.json`, todos acima do `lider2` (14), com sprites `trainer_elite`/
    `trainer_champion` já existentes. Scripts `npc_elite1..4`, `npc_champion`,
    `league_gate` e `league_heal` no índice. Novo comando `ifBadge` no
    `ScriptEngine` + `ScriptHost.badgeCount`; o portão exige 2 insígnias.
    `_battleBgm`/`_victoryJingle` tratam `elite*` e `champion` com as trilhas de
    líder existentes (sem áudio novo, dentro do teto).
  - **Arquivos:** `assets/data/trainers.json`, `assets/scripts/*`,
    `lib/game/script/script_engine.dart`, `lib/game/script/scripts.dart`,
    `lib/game/controller.dart`, `test/league_data_test.dart`,
    `test/script_engine_test.dart`.
  - **Teste:** times acima do `lider2`, espécies/golpes/scripts resolvem, portão
    exige 2 insígnias; suíte → 175.
  - **Aceite:** dados da Liga completos e validados; mapa/portão ficam na F16-T2.
- [x] V **F16-T2** — Mapa da Liga + sala do campeão.
  - **Feito:** `tools/build_maps.py` ganhou o helper `league_room` e os mapas
    `league_gate`, `league_elite1..4` e `champion_room`, com portas ao sul/norte,
    warps bidirecionais e atendente de cura (`league_heal`) em cada sala. A
    Cidade Brisa ganhou a saída norte para o portão da Liga.
  - **Arquivos:** `tools/build_maps.py`, `assets/maps/*.json` (regenerados),
    `assets/maps/index.json`, `test/map_warps_test.dart`.
  - **Teste:** todos os warps com destino válido, caminho de volta e destino não
    sólido; suíte → 178.
- [x] V **F16-T3** — Insígnias 8 (ou conjunto final) e portão de entrada.
  - **Feito:** o conjunto final atual é 2 insígnias; `league_gate` usa `ifBadge`
    (count 2) e, ao reconhecer, grava a flag `league_open`; as portas do portão
    para a Elite 1 exigem `league_open` (texto de bloqueio quando faltam
    insígnias). O guarda da Liga roda o script por interação.
  - **Aceite:** sem as 2 insígnias o portão não abre; com elas, a Liga fica
    acessível.
- [x] V **F16-T4** — Hall da Fama expandido + times salvos.
  - **Feito:** o gatilho do final saiu de "2 insígnias" para a vitória sobre o
    `champion` (`finishLeague`, idempotente por `ending`), que grava a flag
    `champion` e um Hall com nome, data, tempo, insígnias e equipe com
    espécie/nível. `EndingOverlay` lê o formato novo e o antigo (lista de ids) e
    mostra nível/data; créditos exibem o Campeão e a data.
  - **Arquivos:** `lib/game/controller.dart`, `lib/ui/ending_overlay.dart`,
    `test/ending_test.dart`.
- [x] V **F16-T5** — Pós-jogo: encontros raros liberados, rematches, lendário.
  - **Feito:** `champion` só nasce do Campeão (raros/lendário continuam
    liberados por ele); saves antigos com `champion` seguem válidos. O script
    `npc_champion` oferece revanche opcional após a vitória; `finishLeague` não
    duplica o Hall em revanches.
  - **Teste:** `finishLeague` idempotente e Hall rico; save antigo com
    `champion`/Hall legado carrega e libera raros; script do Campeão tem batalha
    inicial + revanche. `flutter test` → 181.

### FASE 17 — Animações nível superior (P1)
- [ ] **F17-T1** — Transições de batalha por contexto com flash/jingle/cry.
- [ ] **F17-T2** — Golpes com câmera (zoom/shake/parallax) e mais frames.
- [ ] **F17-T3** — Animações de status/atributo/recall/send-out refinadas.
- [ ] **F17-T4** — Animações de mundo (portas, escadas, água, clima: chuva/neve).
- [ ] **F17-T5** — Clima e ciclo dia/noite leve (paleta) afetando encontros.

### FASE 18 — Áudio nível superior (P1)
- [ ] **F18-T1** — Mais trilhas (cidade, floresta, caverna, liga, lendário).
- [ ] **F18-T2** — Cries únicos/variação por espécie e estágio (pitch/forma).
- [ ] **F18-T3** — Mixagem: loudness por grupo, ducking, fade de área.
- [ ] **F18-T4** — SFX de UI completos (cursor, select, cancel, erro, save).
- [ ] **F18-T5** — Jingle de encontro e de criatura rara.

### FASE 19 — Conteúdo e mapas (P2)
- [ ] **F19-T1** — Tile de escada dedicado (substituir porta como escada).
- [ ] **F19-T2** — Mais rotas/cidades e interiores com portas visíveis.
- [ ] **F19-T3** — Cavernas, água (Surf), obstáculos e puzzles simples.
- [ ] **F19-T4** — NPCs com scripts, itens escondidos e placas.
- [ ] **F19-T5** — Expansão de espécies/golpes/itens (metas: 50+ espécies, 80+ golpes).

### FASE 20 — Arte e imagens (P2)
- [ ] **F20-T1** — Revisar tileset (mais tiles, transições, sombras).
- [ ] **F20-T2** — Ícones de item/insígnia/TM no HUD e menus.
- [ ] **F20-T3** — Retratos de treinadores e telas de VS.
- [ ] **F20-T4** — Fundos de batalha por bioma e clima.
- [ ] **F20-T5** — Polir sprites de criaturas e animação de idle.
- [ ] **F20-T6** — Ícone/splash/loja Android finais.

### FASE 21 — UX/UI e opções (P2)
- [ ] **F21-T1** — Tela de opções completa (texto, som, animações, paleta, controles).
- [ ] **F21-T2** — Remapeamento de teclas e sensibilidade do D-Pad.
- [ ] **F21-T3** — Acessibilidade (contraste, tamanho de texto, sem flashes fortes).
- [ ] **F21-T4** — Internacionalização PT/EN via `strings_pt.json`.
- [ ] **F21-T5** — Tutorial inicial curto e dicas contextuais.

### FASE 22 — Qualidade, performance e testes (P1)
- [ ] **F22-T1** — Testes de fluxo: começar → sair de casa → capturar → 2 insígnias.
- [ ] **F22-T2** — Testes de encontro (áudio disparado, raridade, bloqueio pré-liga).
- [ ] **F22-T3** — Testes de input START/SELECT.
- [ ] **F22-T4** — Profile de memória/CPU; reduzir alocações por frame.
- [ ] **F22-T5** — Golden tests de HUD/telas principais.

### FASE 23 — APK e release (P0 para entrega)
- [ ] **F23-T1** — Build debug e release assinado (`flutter build apk --release`).
- [ ] **F23-T2** — Versionamento (`pubspec.yaml` build number) e changelog.
- [ ] **F23-T3** — AAB para Play Store + APK sideload documentado.
- [ ] **F23-T4** — Splash, ícones adaptativos e orientação (retrato/paisagem).
- [ ] **F23-T5** — Checklist de dispositivo real (MIUI/Xiaomi, áudio, toque).
- [ ] **F23-T6** — CI publica artefato do APK.

---

## 6. BACKLOG POR SISTEMA (referência rápida de arquivos)

### Controles
- `lib/game/input.dart` — enum `Btn`, `InputRouter`.
- `lib/ui/touch_controls.dart` — `DPad`, `ActionButtons` (adicionar `StartSelect`).
- `lib/main.dart` — `_map()`, `_MobileDeck`, layout.
- `README.md` — tabela de controles.

### Mundo e portas
- `lib/game/world_game.dart` — `_arrived`, `_canWalk`, `renderWorld`, `_drawWorldAnim`.
- `lib/game/world/map_models.dart` — `Warp`, `isSolid`, `warpAt`.
- `tools/build_maps.py` — fonte dos mapas (`TILE`, `SOLID`, layout, warps).
- `assets/maps/*.json` — saída gerada (não editar à mão).

### Encontros e raridade
- `lib/game/controller.dart` — `startWild`, `startTrainer`, `_beginBattle`.
- `assets/data/encounters.json` — tabelas por rota.
- `assets/data/species.json` — espécies/evoluções; adicionar `rarity`.
- `lib/game/data/models.dart` / `loader.dart` — carregar novos campos.

### Batalha
- `lib/game/battle.dart` — motor/eventos.
- `lib/ui/battle_overlay.dart` — UI/intro/animações (tela cheia em F14).
- `assets/data/move_anims.json` — animações declarativas.
- `tools/generate_battle_fx.py` — atlas de FX/partículas/treinadores.

### Áudio
- `lib/game/audio.dart`, `lib/game/audio/audio_backend.dart`.
- `tools/generate_audio.py` — trilhas, jingles, SFX, cries.
- `assets/data/audio_manifest.json` — manifesto gerado.
- `test/audio_contract_test.dart` — formato/tamanho.

### Arte
- `tools/generate_assets.py` — tiles, chars, criaturas, logo/ícone.
- `assets/images/**` — saída gerada.

### Save/menus
- `lib/game/models.dart` (`GameState`), `lib/game/save_storage.dart`.
- `lib/ui/pause_overlay.dart`, `lib/ui/title_screen.dart`, `lib/ui/gb.dart`.

---

## 7. CRITÉRIOS GLOBAIS DE ACEITE

Toda tarefa só fecha quando:

1. `dart format .` sem diffs pendentes.
2. `flutter analyze` → `No issues found!`.
3. `flutter test` → todos verdes (nunca reduzir a contagem sem justificar).
4. Assets alterados continuam **reprodutíveis** por `tools/*.py`.
5. `[x] V` marcado aqui e entrada adicionada em `PROGRESS.md`.
6. Sem `Future.delayed`/`DateTime.now` em animações de UI (`lib/ui`), usar `FrameClock`.
7. Sem regressão de save (v1→v2, 3 slots).

---

## 8. RISCOS E DECISÕES

- **PI (propriedade intelectual):** manter criaturas/nomes/arte originais; não copiar
  sprites/música do Pokémon. "Referência" = mecânica e sensação, não assets.
- **Tamanho do APK:** áudio é o maior peso (~6,7 MB). Se passar do alvo, converter
  SFX/cries para OGG ou reduzir taxa (validar suporte no alvo).
- **Tela cheia:** priorizar legibilidade e proporção 10:9; não esticar pixel art.
- **Raros pós-liga:** implementar por flags persistentes (`champion`, insígnias)
  para não quebrar saves antigos.
- **Mapas:** sempre editar `tools/build_maps.py` e regenerar; nunca só o JSON.

---

## 9. REGISTRO DE PROGRESSO (append-only)

> Formato: `data — tarefa — resumo — testes`.

- **2026-12-06 — F13-T1 (V)** — Porta/escada visível e funcional entre quarto e
  casa; `build_maps.py` agora usa porta em `(6,5)` nas duas salas e warps
  simétricos. Mapas regenerados. `flutter test test/data_test.dart` → 10 verdes.
- **2026-12-06 — F13-T2 (V)** — START/SELECT no toque e teclado (`P`/`Shift`),
  widget `StartSelect`, START abre a pausa e SELECT alterna o som. Novo
  `test/input_test.dart`. `flutter analyze` limpo; `flutter test` → 155 verdes.
- **2026-12-06 — F13-T3 (V)** — `jingle_encounter` gerado; transição de encontro
  com flash, jingle + cry, jogador congelado e `encounterPending` contra duplicata.
  Áudio em 97 entradas e < 7 MB.
- **2026-12-06 — F13-T4 (V)** — Layout retrato com deck limitado a 30%/260 px e
  tela 10:9 sem overflow; `test/touch_controls_test.dart`; `flutter test` → 157.
- **2026-12-06 — F13-T5 (V)** — CONTINUAR abre a lista dos 3 slots (nome, tempo,
  insígnias); A carrega, B volta, vazio dá erro. `VolumeRow` sem overflow com
  `Expanded`. `test/title_slot_test.dart`; `flutter test` → 158.
- **2026-12-06 — F14-T0 (V)** — Fundo de batalha full-bleed: `battle_bg.png` em
  `BoxFit.cover` atrás do viewport quando há batalha, removendo a moldura preta.
  `lib/main.dart`; `flutter analyze` limpo; `flutter test` → 161.
- **2026-12-06 — F15-T0 (V)** — `requiresFlag` em encontros + `rareEncounterId`
  em mapas; tabelas `rare_route1/2` com evoluídos liberadas pela flag `champion`.
  `test/rare_encounter_test.dart`; `flutter test` → 161.
- **2026-12-06 — F15-T1 (V)** — `Rarity` por espécie (7 comuns, 7 incomuns,
  7 raras) com `Species.isRare`; loader valida `rarity`. `flutter test` → 162.
- **2026-12-06 — F15-T5 (V)** — `Battle.rareWild` anuncia "CRIATURA RARA!" na
  intro de encontros raros; `startWild` propaga a origem. `flutter test` → 163.
- **2026-12-06 — F15-T3 (V)** — Lendário **Dracoluz** (dragon/electric) com
  sprites front/back e cry gerados; entra só em `rare_route2` pós-`champion`.
  Áudio em 98 entradas; `flutter test` → 164.
- **2026-12-06 — Docs (V)** — Criados `docs/PLANO_MESTRE.md` e
  `docs/PROMPT_APK.md`; plano fase-a-fase com checkpoints.
- **2026-12-06 — F14-T3 (V)** — moldura/parallax leve com `FrameClock` no
  viewport e 4 loops ambientes por contexto no canal reservado do áudio
  (110 WAVs/103 entradas, ~6,91 MB). `flutter test` → 188.
- **2026-12-06 — F14-T2 (V)** — 4 fundos de batalha por contexto (grama,
  água, caverna, ginásio) via `generate_assets.py`; propriedade `battleBg` nos
  mapas, `Battle.battleBg` e viewport/cena usando o asset do contexto.
  `flutter test` → 187.
- **2026-12-06 — F15-T4 (V)** — variante rara "brilho" com paleta em runtime
  (`PixelImage.shiny`), evento `EvKind.shiny`, flash e SFX `sfx_shiny`; sprite
  alternativo no time/PC. Áudio em 99 entradas/106 WAVs (~6,78 MB).
  `flutter test` → 184.
- **2026-12-06 — F16-T4/T5 (V)** — final movido para a vitória sobre o
  `champion` (`finishLeague` idempotente), Hall da Fama com data/tempo e equipe
  (espécie/nível), créditos com Campeão/data, revanche opcional e saves antigos
  compatíveis. `flutter test` → 181.
- **2026-12-06 — F16-T2/T3 (V)** — 6 mapas da Liga via `build_maps.py`
  (portão, 4 salas e sala do Campeão), warps bidirecionais, cura por sala e
  portão `ifBadge`/`league_open`. `flutter test` → 178.
- **2026-12-06 — F16-T1 (V)** — Elite 4 + Campeão em `trainers.json`, scripts
  de batalha e portão, comando `ifBadge`/`badgeCount` e BGM de líder para
  `elite*`/`champion`. `flutter test` → 175.
- **2026-12-06 — F15-T2 (V)** — `EncounterTable.requiresBadges` +
  `unlockedBy(flags, badges)`; pesos padrão por `Rarity.baseWeight`; loader
  valida espécie/nível/peso/soma/insígnias; `GameState.badgeCount` no sorteio.
  `rare_route1/2` exigem 2 insígnias + `champion`. `flutter test` → 170.
- **2026-12-06 — F14-T1 (V)** — `BattleViewport` separa o frame 160×144 do
  viewport imersivo; `battle_bg` cobre a área e a cena escala em `FittedBox`
  sem esticar pixel. `main.dart` não força mais 10:9 em batalha. Teste em três
  tamanhos; `flutter test` → 167.
- **2026-12-06 — T0 (V)** — Sincronia de documentação com o código real:
  controles P/Shift/Enter, 164 testes, 98 entradas/105 WAVs/6,76 MB, líder Maré,
  F15 concluída no retrato, dívida do `main.dart` resolvida, seção F13 do
  PROGRESS preenchida e manual com START/SELECT, 3 slots, raro e final.

---

## 10. PROMPT CURTO PARA A PRÓXIMA CONVERSA

```text
GPMON. Leia docs/PLANO_MESTRE.md e PROGRESS.md. Siga a primeira tarefa `[ ]`
da fase mais baixa. Faça só ela, teste (format/analyze/test), marque `[x] V`
e registre no PROGRESS.md. Próxima prevista: F14-T4 (tela "VS treinador").
```
