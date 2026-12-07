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
Estado atual: FASES 13–19 completas. F19-T5 fechou a expansão para **50
espécies / 80 golpes / 11 TMs**; F20-T1 ampliou o tileset para **39 tiles**
(areia, caverna, madeira, costa, sombra e 16 transições de caminho), F20-T2
gerou **32 ícones de item** + **8 insígnias** usados na loja/mochila/batalha/
recompensa, F20-T3 fez a **tela de VS** com retrato 96×96 e fundo próprio por
tipo de treinador e F20-T4 trouxe **clima e fase do dia à batalha**; F24-T1
adiantou as **4 Esferas** (Esfera fator 12, Grande 8, Ultra 6 e Mestra
garantida), a F24-T2 trouxe **13 itens de cura/status/revive**, a F24-T3 fechou
o **HUD `¥`** com teto de 999.999 e prêmio por insígnia, e a F24-T4 deixou o
**sortimento das lojas progressivo** por insígnias, a F20-T6 fechou a arte Android
(ícone adaptativo/monochrome, splash e loja) e a F20-T7 deu sprites próprios a
NPCs, placas, itens no chão e sinais, a F21-T1 entregou a **tela de opções**
(texto, animações, paleta GBC/GB, controles e volumes), a F21-T2 adicionou
**remapeamento de teclas** e **sensibilidade do D-Pad**, a F21-T3 trouxe
**contraste alto, fonte grande e redução de flashes**, a F21-T4 adicionou
**i18n PT/EN** com opção **IDIOMA**, `strings_en.json` e tradução da interface,
e a F21-T5 trouxe **tutorial inicial** e **dicas contextuais** localizadas; a
F22-T1 adicionou o **teste de fluxo crítico** (casa → laboratório → rotas →
ginásios → Liga), a F22-T2 cobriu **áudio, raridade e bloqueio pré-liga**
nos encontros, a F22-T3 fechou os **testes de input START/SELECT** (teclado,
pausa e som), a F22-T4 reduziu as **alocações por frame** do mundo e do clima
(caches de `Rect`/listas/paints e buffer de chuva) e a F22-T5 adicionou
**golden tests** de HUD, título e criaturas; suíte em **328 testes** verdes.
Dinheiro e loja **já existem** (`GameState.money`, `giveMoney`,
`ShopLogic` com comprar/vender, `shops.json` e `¥` na loja). As lacunas vs.
Pokémon Red foram auditadas e viraram as Fases 24 (economia/lojas/Pokébolas) e
25 (áudio/animações restantes), além de ampliar a Fase 20 (arte e imagens).
Próxima tarefa = **F23-T5** (checklist de dispositivo real).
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
| Espécies | 50 (16 linhas evolutivas + isoladas e lendário) | `assets/data/species.json` |
| Golpes | 80 + `struggle` | `assets/data/moves.json` + `move_anims.json` |
| Mapas | 22 | jornada, rotas 1–3, marítima, cavernas, lojas/casas e Liga |
| Ginásios / insígnias | 2 (Rocha e Maré) | Liga com 4 Elites + Campeão nos dados |
| Treinadores | 12 | jornada + Pescador Tino + 4 Elites + Campeão Aurélio |
| Scripts | 44 | NPCs, placas, triggers e Liga |
| Itens | 32 (4 Esferas, 13 medicina, 3 pedras, 1 chave, 11 TMs) | cura/status/revive em batalha |
| Lojas | 3 (`village`, `porto`, `tm`) | compra/venda com `¥` |
| Áudio | 147 WAV / ~6,94 MB / 136 entradas | 19 BGM, 7 jingles, 60 SFX, 50 cries |
| Sprites criatura | 100 PNG (50 frente + 50 costas) | `assets/images/creatures` |
| Fundos de batalha | 4 (grama, água, caverna, ginásio) | `assets/images/battle_bg_*.png` |
| Testes | 333 | `test/` |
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
| B6 | "Faltam imagens no jogo, ligas, pokémons raros" | 50 espécies (inclui o lendário Dracoluz), 2 ginásios, Elite 4 + Campeão, raridade e raro pós-campeão. | `[x] V` F15/F16/F19 |
| B7 | "Áudios/animações nível muito superior" | Mixagem e animações são procedurais boas, mas curtas; falta camada de polimento (cries únicos por espécie, transições, reverb fake, camadas). | `[~]` F17/F18 prontos; polimento final em F25 |

### 2.2 Dívidas técnicas observadas no código

- [x] V `main.dart` — layout (`screen` + `Expanded`) commitado e validado em retrato/paisagem na F13-T4; fundo full-bleed na F14-T0.
- [ ] `world_game.renderWorld` desenha a porta (tile 7) com `world_door`, mas o quarto/casa não tinham porta real (corrigido parcialmente; ver F13-T1 e F19 para tile de escada dedicado).
- [ ] Teste `test/data_test.dart` fixa `range(0,15)` para tiles — ao adicionar tile novo, atualizar para derivar do tileset.
- [ ] `BattleOverlay` depende de `GbScaled`; para tela cheia é preciso separar "frame lógico" de "viewport".
- [ ] Encontros não têm tabela por horário/raridade/shininess.
- [ ] Não há menu de opções de teclado/remap nem tela de seleção de 3 slots (só usa `selectedSlot`).
- [ ] `startWild` não registra "seen" antes da animação de encontro; ideal tocar cry/jingle durante a transição.

### 2.3 Lacunas auditadas contra o Pokémon Red (2026-12-07)

> Levantamento feito a partir de `assets/data/*.json`, `lib/` e `docs/`. Serve
> para não "reinventar" o que já existe e deixar explícito o que falta para a
> sensação de Pokémon Red. Nada aqui está implementado ainda, salvo indicação.

| Sistema do Red | Estado no GPMON | Lacuna confirmada | Tarefa |
|---|---|---|---|
| Dinheiro (₽/¥) | **Existe**: `GameState.money` (inicial 3000, teto ¥999.999), `giveMoney`, `addMoney/spendMoney`, recompensa por treinador, +¥500 na 1ª insígnia, `¥` na pausa/mochila/slots/loja | Sem SFX de moeda | F24-T3 `[x]` / F24-T5 |
| Poké Mart (loja) | **Existe**: `ShopLogic` (comprar/vender/sair, quantidade, falta de dinheiro, item-chave não vendável, venda pela metade), 3 lojas e sortimento por insígnia (`minBadges`), com ícones na lista/quantidade/confirmação | Sem paginação; loja da Liga exige NPC novo | F24-T4 `[x]` / F20-T2 `[x]` |
| Pokébolas | **4**: Esfera (fator 12), Grande (8), Ultra (6) e Mestra (garantida), com arte própria e ícone próprio na loja/mochila | Mestra ainda não é recompensa de mapa | F24-T1 `[x]` / F20-T2 `[x]` |
| Itens de cura/status | **13**: 3 poções, Restaurador Total, 5 curas de status, Restaurador, Revive/Max Revive | Nenhuma lacuna de efeito; só falta usá-los fora da batalha | F24-T2 `[x]` |
| Itens de campo | Nenhum | Repelente, Corda de Fuga, Doce Raro, Pedras (existem), Bicicleta, vara de pesca | F24-T6 |
| Insígnias/medalhas | Bitmask + `ifBadge`; ícone na pausa/save | Animação/jingle ao receber | F20-T2 `[x]` / F25-T2 |
| Ícones de item | **32** ícones 16×16 + **8** insígnias; usados na loja, mochila da pausa/batalha, diálogo de recompensa, pausa e slots | Só falta usar fora dessas telas (PC guarda criaturas) | F20-T2 `[x]` |
| BGM por área/batalha | Pronto (19 BGM, fade, ducking, ambiente) | Tema de loja/ginásio/pesca e variação noturna; reverb fake/camadas | F25-T5 |
| SFX | 60 SFX (UI, golpes, status, captura) | Moeda (compra/venda/prêmio), uso de item/cura, subir nível de insígnia | F25-T1 |
| Animações de batalha | Golpes/câmera/status/recall/envio prontos | Uso de item/cura na batalha, captura registrada na GPDex | F25-T3 / F25-T4 |
| Animações de mundo | Água, flores, árvores, portas, escadas, clima, dia/noite, idle das criaturas, NPCs/itens/placas/sinais | Idle de NPCs e transições de menu | F25-T3 |
| Retratos/VS | `TrainerVsBar` com retrato 96×96, rótulo de classe, nome, "VS" grande e fundo próprio por tipo (rival/líder/Elite/Campeão) | Retratos exclusivos por personagem | F20-T3 `[x]` |
| Sprites de criaturas | 50 frente + 50 costas, contorno validado, sombra padronizada e idle de 2 frames (`FrameClock`), shiny em runtime | Arte exclusiva por criatura (sem reuso de base) | F20-T5 `[x]` |
| Tileset | 17 tiles (0–16), sem variações por bioma | Mais pisos/transições/sombras (areia, caverna, água, interiores) | F20-T1 |
| Menu inicial/opções | Título/pausa com OPÇÕES (texto, animações, paleta, controles, volumes, remap, D-Pad, acessibilidade e idioma PT/EN) | — | F21-T1–T4 `[x]` |

---

## 3. MATRIZ DE REFERÊNCIA — POKÉMON RED × GPMON

Serve para guiar o escopo "igual ao game, mas original".

| Sistema do Red | GPMON hoje | Falta | Fase |
|---|---|---|---|
| 151 criaturas, 8 ginásios + Elite 4 | 50 criaturas (1 lendário), 2 ginásios | volume, 6 ginásios, liga completa | F16/F19 |
| Encontros por rota/raridade | comum + raro pós-campeão, `rarity` por espécie | lendários condicionais e aviso | F15 `[x]` |
| Ícone/splash/loja Android | adaptive icon + monochrome, splash dedicado por densidade e arte 512/1024×500 da loja | assinatura/AAB (F23-T3) | F20-T6 `[x]` |
| Intro de batalha (flash + jingle + cry) | flash/jingle + cry por contexto | — | F13-T3/F17 `[x]` |
| Batalha em tela cheia | viewport imersivo + fundo por bioma + tinta de dia/noite e chuva/neve animadas | — | F14 `[x]` / F20-T4 `[x]` |
| Menu START (time, mochila, save) | START dedicado + SELECT | — | F13-T2 `[x]` |
| Save no menu + 3 slots na UI | lista dos 3 slots | apagar slot com confirmação | F13-T5 `[x]` / F21 |
| Dinheiro / Poké Mart | moeda, loja com compra/venda, HUD `¥`, teto e sortimento por insígnia | loja da Liga (NPC novo) | F24-T3/T4 `[x]` |
| Pokébolas (5 tipos) | 4 (Esfera/Grande/Ultra/Mestra) com fator, arte e ícones | Safari Ball | F24-T1 `[x]` / F20-T2 `[x]` |
| Itens (cura/status/campo) | 13 de cura/status/revive (batalha) + 3 pedras + 11 TMs | itens de campo (F24-T6) | F24-T2 `[x]` |
| BGM por área + loop | pronto (intro/loop + fade de área) | loja/ginásio/pesca, variação noturna | F18 `[x]` / F25-T5 |
| Cry distinto por espécie | pronto (forma por tipo + estágio) | — | F18 `[x]` |
| Animação de golpe por tipo | pronto (declarativo + câmera) | — | F17 `[x]` |
| Evolução/captura/level-up | pronto | animação de uso de item/insígnia | F17 `[x]` / F25 |
| Rival, líderes, insígnias | Liga com 4 Elites + Campeão | ícones de insígnia na pausa/save | F16 `[x]` / F20-T2 `[x]` |
| PC/Dex/loja/TM | pronto (loja com ícones) | UX do PC/Dex | F20-T2 `[x]` |
| Ícones de item/insígnia/TM | 32 de item + 8 de insígnia | — | F20-T2 `[x]` |
| Retratos/VS de treinador | retrato 96×96 + fundo próprio + classe + nome | retratos exclusivos por personagem | F20-T3 `[x]` |
| Animações de mundo | água/clima/dia-noite/portas/idle de criaturas, NPCs/itens/placas/sinais | idle de NPCs e menus | F25-T3 |
| Opções (texto, animações, paleta, som e controles) | tela cheia no título/pausa, volumes 0–8, paleta aplicada no app, remap, sensibilidade do D-Pad, contraste, fonte, flashes e idioma PT/EN | — | F21-T1–T4 `[x]` |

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
- [x] V **F14-T4** — Barra de "vs treinador" com sprite grande e nome.
  - **Feito:** novo `TrainerVsBar` (`lib/ui/battle/trainer_vs.dart`) mostra um
    painel `HudBox` com "VS" e o nome do treinador (`Battle.trainerName`) ao lado
    de um sprite ampliado de 80×80 (sem suavização). `BattleOverlay` alimenta a
    barra com a animação de entrada/saída já existente (`trainerSlide`/
    `trainerExit`, via `FrameClock`), revelando painel e sprite juntos.
  - **Arquivos:** `lib/ui/battle/trainer_vs.dart`, `lib/ui/battle_overlay.dart`,
    `test/trainer_vs_test.dart`.
  - **Teste:** barra desenha sprite 80×80, painel `HudBox` e dois `PixelText`
    (VS + nome); revelação zero e deslocamento não estouram. `flutter test` → 190.
  - **Aceite:** batalhas de treinador exibem "VS", nome e sprite grande na
    entrada, sem quebrar a transição nem a saída para o envio da criatura.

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
- [x] V **F17-T1** — Transições de batalha por contexto com flash/jingle/cry.
  - **Feito:** novo `encounter_transition.dart` classifica o encontro em
    selvagem por bioma (`grass`, `water`, `cave`, `gym`) e treinador por tipo
    (comum, rival, líder, Elite, Campeão), com duração, paleta de flash em 4
    fases e aviso `sfx_alert`. `RpgGame.startEncounter` recebe o `EncounterKind`,
    usa a duração/paleta do contexto, toca jingle + cry (`species`) e desenha o
    flash correspondente. `GameController` aplica a transição também em
    `startTrainer` e `runBattle` (batalhas de script/Liga), com o cry da
    criatura inicial do treinador.
  - **Arquivos:** `lib/game/encounter_transition.dart`,
    `lib/game/world_game.dart`, `lib/game/controller.dart`,
    `test/encounter_transition_test.dart`.
  - **Teste:** contexto por bioma/treinador, jingle e flash de 4 fases para
    todos os tipos, durações crescentes e cores diferentes; suíte → 195.
  - **Aceite:** selvagens e treinadores entram na batalha com flash, jingle e
    cry coerentes com o contexto, sem quebrar a transição existente.
- [x] V **F17-T2** — Golpes com câmera (zoom/shake/parallax) e mais frames.
  - **Feito:** `FxLayerController` ganhou `zoom(amount, frames)` e
    `pan(dx, dy, frames)`, com getters `cameraScale`/`cameraOffset`; o `FxLayer`
    aplica escala centralizada e deslocamento somado ao shake. Cada golpe dispara
    a câmera no frame de impacto (`anim.impactAt`), com zoom proporcional à força
    e pan na direção do alvo; golpes em si mesmo só aproximam. As animações de
    `move_anims.json` foram alongadas em ~25% (novo intervalo 23–69 frames),
    mantendo os átomos no mesmo tempo relativo.
  - **Arquivos:** `lib/ui/fx/fx_layer.dart`, `lib/ui/fx/timings.dart`,
    `lib/ui/battle_overlay.dart`, `assets/data/move_anims.json`,
    `test/fx_camera_test.dart`.
  - **Teste:** zoom aproxima/expira, pan com ease-out/expira, zooms simultâneos
    se multiplicam e câmera não interfere no shake; `flutter analyze` limpo;
    `flutter test` → 199.
  - **Aceite:** golpes têm impacto com câmera (zoom + parallax) e durações mais
    longas, sem quebrar shake, filtros ou a suíte existente.
- [x] V **F17-T3** — Animações de status/atributo/recall/send-out refinadas.
  - **Feito:** novo `status_fx.dart` com perfis por condição (veneno sobe,
    queimadura em brasas, paralisia em faíscas, sono orbitando, gelo caindo) e
    `StatusFxPainter`; aplicação/tick/bloqueio usam cor, flash, tint, zoom curto
    e partículas próprias. `StatFxPainter` ganhou segunda onda de setas + anel,
    com flash/zoom e `FxTimings.statChange` (24). Recall usa `RecallFxPainter`
    (feixe vermelho + faíscas convergindo) + tint e burst; send-out usa
    `SpawnFxPainter` (anel + faíscas) e zoom de materialização.
  - **Arquivos:** `lib/ui/battle/status_fx.dart`, `lib/ui/battle_overlay.dart`,
    `lib/ui/fx/move_fx.dart`, `lib/ui/fx/timings.dart`,
    `test/status_fx_test.dart`.
  - **Teste:** perfis únicos por status com sprite válido, partículas coerentes,
    painters de status/recall/spawn/stat sem exceção; `flutter analyze` limpo;
    `flutter test` → 203.
  - **Aceite:** status, atributos, recall e envio têm animações distintas e
    legíveis, sem quebrar o fluxo da batalha nem a suíte.
- [x] V **F17-T4** — Animações de mundo (portas, escadas, água, clima: chuva/neve).
  - **Feito:** novo `world/weather.dart` com `weatherForMap` (campo `weather`
    do mapa com fallback por bioma) e partículas determinísticas de chuva/neve
    desenhadas em coordenadas de mundo (tinta + 48 gotas / 36 flocos), sem
    timers. `build_maps.py` passa a exportar `weather`; Rota 1 = neve e Rota 2 =
    chuva (mapas de água caem em chuva). Portas usam o frame aberto quando o
    jogador está sobre o tile; água já animava `world_water`/`world_coast`.
    Escadas dedicadas permanecem em F19-T1 (hoje usam porta/warp).
  - **Arquivos:** `lib/game/world/weather.dart`, `lib/game/world_game.dart`,
    `tools/build_maps.py`, `assets/maps/route1.json`, `assets/maps/route2.json`,
    `test/weather_test.dart`.
  - **Teste:** clima explícito/bioema, contagem de partículas, fase/posição
    determinística dentro da área e desenho de chuva/neve sem exceção;
    `flutter analyze` limpo; `flutter test` → 208.
  - **Aceite:** mapas externos mostram clima coerente, portas reagem ao
    jogador e a água continua animada, sem pausar o gameplay.
- [x] V **F17-T5** — Clima e ciclo dia/noite leve (paleta) afetando encontros.
  - **Feito:** novo `world/day_cycle.dart` (fases amanhecer/dia/crepúsculo/
    noite, hora do jogo com 1 min real = 1 h começando 08:00, paleta por fase e
    multiplicadores de encontro). `GameController.tickPlayTime` acumula
    `playTimeSeconds`; `RpgGame` aplica a tinta da fase sobre o mundo e usa
    fase + clima para a taxa de encontro (noite 1,30×, crepúsculo 1,15×,
    amanhecer 1,10×; chuva 1,15×, neve 1,10×). FASE 17 concluída.
  - **Arquivos:** `lib/game/world/day_cycle.dart`, `lib/game/controller.dart`,
    `lib/game/world_game.dart`, `test/day_cycle_test.dart`.
  - **Teste:** hora/fases nas fronteiras, multiplicadores de fase e clima,
    taxa clampada, alfa da paleta e acúmulo de `playTimeSeconds`;
    `flutter analyze` limpo; `flutter test` → 213.
  - **Aceite:** o mundo escurece/colore conforme a hora e encontros ficam mais
    frequentes à noite e com chuva/neve, sem timers de UI.

### FASE 18 — Áudio nível superior (P1)
- [x] V **F18-T1** — Mais trilhas (cidade, floresta, caverna, liga, lendário).
  - **Feito:** `generate_audio.py` gera `bgm_city`, `bgm_forest`, `bgm_cave`,
    `bgm_league` e `bgm_legendary` (intro+loop, 22050 Hz mono 8-bit) e remove
    `bgm_route`/`bgm_battle`; `build_maps.py` mapeia cada área e a batalha
    selvagem lendária usa `bgm_legendary`. Áudio em 106 entradas/117 WAVs
    (~6,73 MB).
  - **Arquivos:** `tools/generate_audio.py`, `tools/build_maps.py`,
    `assets/data/audio_manifest.json`, `assets/maps/*.json`,
    `lib/game/controller.dart`, `test/audio_contract_test.dart`,
    `test/map_warps_test.dart`.
  - **Teste:** contrato exige os novos ids e cada mapa referencia uma trilha do
    manifesto; `flutter analyze` limpo; `flutter test` → 214.
  - **Aceite:** cada bioma/liga tem trilha própria e lendários trocam a BGM de
    batalha, dentro do teto de 7 MB.
- [x] V **F18-T2** — Cries únicos/variação por espécie e estágio (pitch/forma).
  - **Feito:** `TYPE_FORMS` dá onda/formante/ruído por tipo primário; estágio
    derivado das evoluções inclina pitch (1,06×/1,00×/0,94×) e duração
    (0,92×/1,00×/1,10×); formante ganha corpo nos estágios finais; lendário sem
    linha soa como forma final. Manifesto de cry ganhou `stage` e `form`.
    Áudio em 106 entradas/117 WAVs (~6,74 MB).
  - **Arquivos:** `tools/generate_audio.py`, `assets/data/audio_manifest.json`,
    `assets/audio/cry_*.wav`, `test/audio_contract_test.dart`.
  - **Teste:** estágio/forma das 22 espécies, ≥4 timbres, cries únicos e
    duração crescente por estágio; `flutter analyze` limpo; `flutter test` → 215.
  - **Aceite:** cada espécie tem cry com identidade própria e a evolução muda o
    porte do som conforme o estágio.
- [x] V **F18-T3** — Mixagem: loudness por grupo, ducking, fade de área.
  - **Feito:** enum `MixGroup` (bgm/jingle/sfx/cry/ambient) com ganho fixo
    (cry 1,08×, jingle 0,90×, ambiência 0,35×) aplicado em toda reprodução;
    ducking usa o ganho do grupo de BGM. `playMap` faz fade-out (1/3) + fade-in
    de 260 ms na troca de trilha via `playBgm(crossfade:)`; `RpgGame` usa
    `playMap` e a mesma trilha não reinicia.
  - **Arquivos:** `lib/game/audio.dart`, `lib/game/world_game.dart`,
    `test/audio_service_test.dart`.
  - **Teste:** ordem de loudness dos grupos, fade-out/fade-in de área, no-op na
    mesma trilha e `playBgm` comum sem fade-out; `flutter analyze` limpo;
    `flutter test` → 218.
  - **Aceite:** grupos equilibrados, jingles/cries abaixam a BGM e a troca de
    área tem transição suave.
- [x] V **F18-T4** — SFX de UI completos (cursor, select, cancel, erro, save).
  - **Feito:** novo `sfx_save` (confirmação + clique) e `sfx_cancel`
    descendente; a UI usa `sfx_cursor` para navegar, `sfx_select` para
    confirmar, `sfx_cancel` para voltar, `sfx_menu_error` para inválido e
    `sfx_save` para salvar. `sfx_move` não é mais usado na UI. Áudio em 107
    entradas/118 WAVs (~6,75 MB).
  - **Arquivos:** `tools/generate_audio.py`, `assets/data/audio_manifest.json`,
    `assets/audio/sfx_save.wav`, `lib/ui/*.dart`,
    `test/audio_contract_test.dart`.
  - **Teste:** manifesto tem os cinco ids e `lib/ui` referencia todos sem
    `sfx_move`; `flutter analyze` limpo; `flutter test` → 219.
  - **Aceite:** todas as ações de menu têm som próprio e consistente.
- [x] V **F18-T5** — Jingle de encontro e de criatura rara.
  - **Feito:** novo `jingle_rare` (arpejo D maior + acorde com brilho) e
    `EncounterKind.rare` (1,25 s, flash dourado). `startWild` usa `rare` quando
    `rareWild` ou lendário; encontro comum segue em `jingle_encounter`. Áudio em
    108 entradas/119 WAVs (~6,80 MB).
  - **Arquivos:** `tools/generate_audio.py`, `assets/data/audio_manifest.json`,
    `assets/audio/jingle_rare.wav`, `lib/game/encounter_transition.dart`,
    `lib/game/controller.dart`, `test/encounter_transition_test.dart`,
    `test/audio_contract_test.dart`.
  - **Teste:** transição rara difere do selvagem comum (jingle, flash, duração);
    manifesto tem os dois jingles; `flutter analyze` limpo; `flutter test` → 221.
  - **Aceite:** raros/lendários soam diferentes de encontros comuns.

### FASE 19 — Conteúdo e mapas (P2)
- [x] V **F19-T1** — Tile de escada dedicado (substituir porta como escada).
  - **Feito:** tile `stairs` (índice 16) em `tiles.png` (17 tiles, 272 px) com
    animação `world_stairs`; `home_up`/`home` usam `X`→16 em `(6,5)` e mantêm a
    porta externa da casa em `(3,6)`. `build_maps.py` calcula o metadata do
    tileset por `len(TILE)`.
  - **Arquivos:** `tools/generate_assets.py`, `tools/generate_battle_fx.py`,
    `tools/build_maps.py`, `assets/images/tiles.png`,
    `assets/images/fx/world_anim.png`, `assets/data/fx_atlas.json`,
    `assets/maps/*.json`, `lib/game/world_game.dart`, `test/data_test.dart`,
    `test/world_anim_test.dart`, `test/fx_atlas_test.dart`.
  - **Teste:** mapas aceitam tiles 0–16; quarto/casa usam escada e a porta
    externa segue em 7; atlas tem `world_stairs`; `flutter analyze` limpo;
    `flutter test` → 222.
  - **Aceite:** escadas entre andares têm tile próprio e continuam funcionais.
- [x] V **F19-T2** — Mais rotas/cidades e interiores com portas visíveis.
  - **Feito:** `route3` liga `town2` (borda oeste aberta) a `town3` (Cidade
    Porto); `town3` tem prédios com telhado/parede/porta e dois interiores
    (`store`, `house_porto`) com porta visível e warp simétrico. Entraram o
    treinador `tino` (`trainer_class_sailor`), a loja `porto`, os encontros
    `route3`/`rare_route3` e scripts de NPCs/placas das novas áreas.
  - **Arquivos:** `tools/build_maps.py`, `assets/maps/*.json`,
    `assets/data/trainers.json`, `assets/data/encounters.json`,
    `assets/data/shops.json`, `assets/scripts/*.json`,
    `test/area19_test.dart`, `test/data_test.dart`,
    `test/rare_encounter_test.dart`.
  - **Teste:** portas visíveis dos dois lados, warps de ida/volta, treinador,
    loja, encontros e scripts; `flutter analyze` limpo; `flutter test` → 225.
  - **Aceite:** novas rotas/cidades e interiores navegáveis por portas visíveis.
- [x] V **F19-T3** — Cavernas, água (Surf), obstáculos e puzzles simples.
  - **Feito:** flag `surf` ensinada pelo Pescador libera andar na água e ativa
    encontros aquáticos (sprite de Surf sobre a água); mapas `sea_route`
    (Rota Marítima), `cave1` (Caverna Costeira) e `cave1_deep` (Fundo da
    Caverna); placa de pressão com `trigger` abre a passagem com `cave_open` e o
    Explorador entrega `water_stone` uma única vez (`cave_reward`).
    `tools/build_maps.py` passou a emitir objetos `trigger`.
  - **Arquivos:** `tools/build_maps.py`, `assets/maps/*.json`,
    `assets/data/encounters.json`, `assets/scripts/*.json`,
    `lib/game/world_game.dart`, `test/cave_surf_test.dart`,
    `test/data_test.dart`.
  - **Teste:** helpers de água/encontros, conexões das três novas áreas,
    bloqueio por `cave_open` e recompensas únicas; `flutter analyze` limpo;
    `flutter test` → 230.
  - **Aceite:** Surf atravessa a água, cavernas conectam as áreas e o puzzle da
    placa libera a passagem bloqueada.
- [x] V **F19-T4** — NPCs com scripts, itens escondidos e placas.
  - **Feito:** `build_maps.py` emite objetos `item` com `itemId`, `count`,
    `flag` e `script`; oito itens escondidos (Poção, Esfera, Super Poção,
    Pedra da Folha e TM03) em casa/vila/rotas/cavernas; novos NPCs com scripts
    (`npc_menino`, `npc_cliente_porto`, `npc_marujo`, `npc_minerador`) e a placa
    `sign_deep` no Fundo da Caverna.
  - **Arquivos:** `tools/build_maps.py`, `assets/maps/*.json`,
    `assets/scripts/*.json`, `test/area19_t4_test.dart`.
  - **Teste:** itens acessíveis, ids válidos, flags únicas, NPCs com scripts e
    placa com script; `flutter analyze` limpo; `flutter test` → 234.
  - **Aceite:** itens podem ser achados por interação e novos NPCs/placas dão
    dicas e conteúdo às áreas.
- [x] V **F19-T5** — Expansão de espécies/golpes/itens (metas: 50+ espécies, 80+ golpes).
  - **Feito:** catálogo cresceu de 22 para 50 espécies (+28, com linhas
    inseto/psíquico/fantasma/lutador/veneno e novas linhas de voador/pedra/
    terra/gelo, além de cinco espécies isoladas) e de 45 para 80 golpes (+35).
    Entraram 3 TMs (`tm09` Ferroada, `tm10` Onda Mental, `tm11` Golpe Marcial)
    com itens e entrada na loja `tm`, sprites/cries para as novas espécies e
    encontros nas rotas, Rota Marítima, caverna e tabelas raras.
    `generate_audio.py` ganhou formas bug/psychic/ghost/fighting/poison;
    `generate_assets.py` ganhou as 28 criaturas.
  - **Arquivos:** `assets/data/species.json`, `assets/data/moves.json`,
    `assets/data/move_anims.json`, `assets/data/items.json`,
    `assets/data/tms.json`, `assets/data/shops.json`,
    `assets/data/encounters.json`, `tools/generate_assets.py`,
    `tools/generate_audio.py`, `assets/images/creatures/*`,
    `assets/audio/*`, `test/area19_t5_test.dart`, `test/content_t5_test.dart`,
    `test/rare_encounter_test.dart`.
  - **Teste:** sprites/cries existem, golpes têm efeitos conhecidos, TMs
    ensinam os golpes e estão na loja, novas espécies são encontradas ou vêm de
    evolução; `flutter analyze` limpo; `flutter test` → 238.
  - **Aceite:** catálogo atinge 50 espécies/80 golpes, com TMs, sprites, cries,
    encontros e animações completos.

### FASE 20 — Arte e imagens (P2)
- [x] V **F20-T1** — Revisar tileset: mais tiles (areia, caverna, interiores), transições entre pisos e sombras de objetos.
  - **Feito:** `tools/tileset.py` virou a fonte única dos 39 tiles; entraram `sand`, `cave`, `cave_wall`, `wood`, `shore` e `shadow`, mais 16 variantes `path_edge_*` de transição. `build_maps.py` escolhe a variante do caminho pela máscara N/S/W/E dos vizinhos, emite a camada `shadow` (projetada por árvores e telhados) e usa areia/caverna/madeira nos mapas (Cidade Porto, Rota 3, cavernas e interiores). O loader/mapa agora expõem `tileCount` e `shadowAt`; `world_game` desenha a sombra antes dos atores.
  - **Arquivos:** `tools/tileset.py`, `tools/generate_assets.py`, `tools/build_maps.py`, `lib/game/world/tiles.dart`, `lib/game/world/map_models.dart`, `lib/game/world/tiled_loader.dart`, `lib/game/world_game.dart`, `assets/images/tiles.png`, `assets/maps/*.json`, `test/tileset_test.dart`, `test/data_test.dart`.
  - **Teste:** `test/tileset_test.dart` cobre os índices, os pisos por mapa, a transição de caminho e a sombra; `data_test` deriva o range de `map.tileCount`; `flutter analyze` limpo; `flutter test` → 257.
  - **Aceite:** novos tiles chegam via `tools/generate_assets.py` + `tools/build_maps.py`, `test/data_test.dart` deriva o range do tileset, nada quebra.
- [x] V **F20-T2** — Ícones de item/Esfera/insígnia/TM no HUD, mochila, loja e PC.
  - **Feito:** `tools/generate_assets.py` gera **32 ícones 16×16** em `assets/images/items/<id>.png` (poções, status, revive, 4 Esferas, 3 pedras, chave e 11 TMs) e **8 insígnias** em `assets/images/badges/badge_<i>.png`. `Item.iconAsset` e `badgeIconAsset(i)` centralizam os caminhos. A mochila da pausa virou uma lista real de itens com ícone, quantidade, descrição e rolagem; a loja mostra ícone na lista/quantidade/confirmação/resultado; a mochila da batalha mostra o ícone do item selecionado; a recompensa por item no mapa aparece no diálogo com ícone; a pausa e os slots do CONTINUAR mostram as insígnias.
  - **Arquivos:** `tools/generate_assets.py`, `pubspec.yaml`, `lib/game/data/models.dart`, `lib/game/models.dart`, `lib/ui/pause_overlay.dart`, `lib/ui/shop_overlay.dart`, `lib/ui/battle_overlay.dart`, `lib/ui/dialog_overlay.dart`, `lib/ui/title_screen.dart`, `lib/game/controller.dart`, `lib/game/world_game.dart`, `assets/images/items/*`, `assets/images/badges/*`, `test/item_icons_test.dart`.
  - **Teste:** `test/item_icons_test.dart` confere os 32 ícones no bundle, os 8 das insígnias, as categorias e a contagem de insígnias do save (bitmask); `flutter analyze` limpo; `flutter test` → 261.
  - **Aceite:** todo item tem ícone próprio e ele aparece no HUD/mochila/loja/recompensa; insígnias têm ícone na pausa/save.
- [x] V **F20-T3** — Retratos de treinadores e telas de VS completas.
  - **Feito:** `tools/generate_assets.py` gera **5 fundos de VS 160×144** (`vs_bg_rival/leader/elite/champion/default`) com gradiente, faixa diagonal, linhas de velocidade, aura/emblema atrás do retrato e palco na base. `trainerVsBackdrop(sprite)` e `trainerVsLabel(sprite)` classificam rival/líder/Elite/Campeão pelo sprite. A `TrainerVsBar` agora desenha o fundo próprio, um "VS" grande, o **retrato ampliado de 96×96** e um painel inferior com a classe + nome; a animação de entrada (`reveal`, `dx`, `dy`, opacidade) continua a mesma.
  - **Arquivos:** `tools/generate_assets.py`, `assets/images/vs_bg_*.png`, `lib/ui/battle/battle_viewport.dart`, `lib/ui/battle/trainer_vs.dart`, `test/trainer_vs_test.dart`.
  - **Teste:** `test/trainer_vs_test.dart` cobre fundo/rótulo por tipo, retrato de 96 px, painel/nome e revelação zero; `flutter analyze` limpo; `flutter test` → 262.
  - **Aceite:** entrada de líder/Elite/Campeão mostra retrato ampliado e fundo próprio.
- [x] V **F20-T4** — Fundos de batalha por bioma **e clima** (noite/chuva/neve).
  - **Feito:** `Battle` agora carrega `battleWeather` e `battleDayPhase`, preenchidos no início da batalha a partir do mapa (`weatherForMap`) e de `dayPhaseForSeconds`. A `BattleViewport` recebe clima/fase e a cena tem uma camada `BattleClimateOverlay` animada (FrameClock) que aplica `dayTint` + `drawWeather`; os fundos por bioma (grama/água/caverna/ginásio) continuam os mesmos e passam a combinar com noite/amanhecer/entardecer e chuva/neve. O clima também aparece nas margens do viewport imersivo.
  - **Arquivos:** `lib/game/battle.dart`, `lib/game/controller.dart`, `lib/ui/battle/battle_climate.dart`, `lib/ui/battle/battle_viewport.dart`, `lib/ui/battle_overlay.dart`, `test/battle_viewport_test.dart`.
  - **Teste:** `test/battle_viewport_test.dart` cobre o mapeamento clima/fase, fallback e uma batalha noturna com neve; `flutter analyze` limpo; `flutter test` → 264.
  - **Aceite:** fundo da batalha combina bioma + fase do dia/clima do mapa.
- [x] V **F20-T5** — Polir sprites de criaturas: sombra/contorno padronizados e idle de 2 frames.
  - **Feito:** `CreatureSprite` desenha uma sombra elíptica padronizada sob o sprite e alterna o idle em **2 frames** (base e respiração de −1 px) usando `FrameClock` + `ValueNotifier`; a árvore só é reconstruída quando a fase muda (a cada 45 frames), sem alocação por frame. O `PixelImage` continua aplicando a paleta shiny. O widget é usado na batalha, na ficha da GPDex e no resumo da pausa. `test/creature_sprite_test.dart` valida os 50 sprites frente/costas em 32×32 com o contorno padrão `#1b241a`.
  - **Arquivos:** `lib/ui/fx/creature_sprite.dart`, `lib/ui/fx/timings.dart`, `lib/ui/battle_overlay.dart`, `lib/ui/dex_overlay.dart`, `lib/ui/pause_overlay.dart`, `test/creature_sprite_test.dart`.
  - **Teste:** idle alterna 2 fases, 100 sprites com tamanho/contorno corretos e widget com sombra sem exceções; `flutter analyze` limpo; `flutter test` → 267.
  - **Aceite:** idle de 2 frames por `FrameClock` sem alocar por frame e shiny continua funcionando.
- [x] V **F20-T6** — Ícone/splash/loja Android finais (adaptativo, orientação retrato/paisagem).
  - **Feito:** `tools/generate_assets.py` agora gera a camada **monochrome** do ícone adaptativo (5 densidades), um **splash logo** transparente próprio (200 dp em mdpi até 800 px em xxxhdpi), `assets/store/icon_512.png` e `assets/store/feature_1024x500.png` (logo + criatura sobre gradiente). O manifest ganhou `roundIcon`; os XMLs `mipmap-anydpi-v26`/`v33` cobrem ícone normal e redondo, com monochrome no Android 13+; `launch_background` passou a usar `@drawable/splash_logo` (centralizado em retrato e paisagem).
  - **Arquivos:** `tools/generate_assets.py`, `android/app/src/main/AndroidManifest.xml`, `android/app/src/main/res/drawable*/launch_background.xml`, `android/app/src/main/res/drawable-*/splash_logo.png`, `android/app/src/main/res/mipmap-*/ic_launcher_monochrome.png`, `android/app/src/main/res/mipmap-anydpi-v26/*`, `android/app/src/main/res/mipmap-anydpi-v33/*`, `assets/store/*`, `test/android_assets_test.dart`.
  - **Teste:** `test/android_assets_test.dart` valida tamanhos dos assets da loja, splash nas 5 densidades, monochrome, XML redondo e referência ao splash; `flutter analyze` limpo; `flutter test` → 271.
  - **Aceite:** ícone adaptativo/redondo, splash por densidade e arte de loja prontos para AAB/Play Store.
- [x] V **F20-T7** — Sprites de NPCs e objetos de mapa que faltam.
  - **Feito:** `tools/generate_battle_fx.py` ganhou 13 paletas novas de NPC (lojista, marinheiro, minerador, explorador, guia, mãe, criança, guarda, pescador, viajante, líder, elite e campeão) e duas animações de mundo: `world_plate` (4 frames; solta/pressionada) e `world_sign` (3 frames com brilho). `tools/build_maps.py` troca o sprite por identidade via `NPC_SPRITES` e marca o gatilho da caverna com `visual: plate`. O mundo agora desenha sinais em qualquer posição, itens ainda não coletados com ícone real + sombra + flutuação, e a placa afunda/pisca quando o jogador está sobre ela. `TriggerDef.visual` foi adicionado ao modelo/loader.
  - **Arquivos:** `tools/generate_battle_fx.py`, `tools/build_maps.py`, `assets/maps/*.json`, `assets/images/fx/world_anim.png`, `assets/images/fx/world_chars.png`, `assets/data/fx_atlas.json`, `lib/game/world/map_models.dart`, `lib/game/world/tiled_loader.dart`, `lib/game/world_game.dart`, `test/fx_atlas_test.dart`, `test/map_objects_test.dart`.
  - **Teste:** `test/map_objects_test.dart` confere sprite de todo NPC no atlas, ícone/flag de cada item de mapa, frames da placa e arte de placa/sinal; `flutter analyze` limpo; `flutter test` → 275.
  - **Aceite:** itens escondidos aparecem no chão, placa reage e NPCs têm pose/paleta própria.

### FASE 21 — UX/UI e opções (P2)
- [x] V **F21-T1** — Tela de opções completa (texto, som, animações, paleta, controles).
  - **Feito:** novo `OptionsPanel` em tela cheia, acessível pelo título e pela pausa, com **texto** (lento/médio/rápido), **animações de batalha**, **paleta GBC/GB**, **controles de toque**, **SOM**, volumes de **geral/música/efeitos** (8 passos) e VOLTAR. `lib/game/options.dart` centraliza normalização/ciclos; o controlador ganhou getters/setters, preserva todas as opções ao iniciar um novo jogo e mantém `touchControls` sincronizado. `PaletteService.apply` agora envolve a tela no `Shell`, então a paleta verde GB vale para título, mundo, batalha e menus. A caixa de diálogo passou a usar `FxTimings.textTypeDelay` (17/33/50 ms) em vez de 28 ms fixos.
  - **Arquivos:** `lib/ui/options_panel.dart`, `lib/game/options.dart`, `lib/game/controller.dart`, `lib/main.dart`, `lib/ui/title_screen.dart`, `lib/ui/pause_overlay.dart`, `lib/ui/dialog_overlay.dart`, `lib/ui/fx/timings.dart`, `test/options_test.dart`.
  - **Teste:** `test/options_test.dart` cobre normalização/ciclos, mapeamento de volume, atraso do texto, setters do controlador e o painel (layout + input); `flutter analyze` limpo; `flutter test` → 281.
  - **Aceite:** opções completas acessíveis no título/pausa, com feedback imediato e persistência no save.
- [x] V **F21-T2** — Remapeamento de teclas e sensibilidade do D-Pad.
  - **Feito:** novo `KeyBindings` com padrões (setas/WASD, Z/Enter/Espaço, X/Esc/Backspace, P e Shift), overrides persistidos em `options['keyBindings']`, reset e rótulos legíveis. O `InputRouter` ganhou auto-repeat configurável para menus (delay + intervalo), cancelado ao soltar ou ao remover a tela. O `Shell` passou a consultar os bindings dinâmicos (M só alterna mudo se não estiver remapeado), ignora repeats do SO e respeita a captura. A tela de OPÇÕES ganhou **D-PAD** (lento/normal/rápido) e **TECLAS** com captura de tecla bruta (ESC cancela) e RESTAURAR.
  - **Arquivos:** `lib/game/key_bindings.dart`, `lib/game/options.dart`, `lib/game/controller.dart`, `lib/game/input.dart`, `lib/main.dart`, `lib/ui/options_panel.dart`, `test/key_bindings_test.dart`, `test/options_test.dart`, `test/title_slot_test.dart`.
  - **Teste:** `test/key_bindings_test.dart` cobre defaults/overrides/persistência, rótulos, sensibilidade e repeat; `options_test` cobre captura de tecla no painel; `flutter analyze` limpo; `flutter test` → 287.
  - **Aceite:** teclas remapeáveis com persistência e D-Pad com repetição ajustável em menus.
- [x] V **F21-T3** — Acessibilidade (contraste, tamanho de texto, sem flashes fortes).
  - **Feito:** novo submenu **ACESSO** no painel de opções com **CONTRASTE** (normal/alto), **FONTE** (normal/grande) e **FLASHES** (normais/reduzidos). O contraste alto aplica um filtro de matriz sobre a paleta ativa; a fonte grande usa `TextScaler` composto com a escala do sistema e foi validada nas telas de título, opções, pausa e diálogo. A redução de flashes limita o alpha de clarões a 0.18, remove inversões de tela e mantém tremores/partículas. Todas as escolhas persistem no save e são preservadas em novo jogo.
  - **Arquivos:** `lib/game/options.dart`, `lib/game/controller.dart`, `lib/ui/options_panel.dart`, `lib/main.dart`, `lib/ui/fx/palette.dart`, `lib/ui/fx/fx_layer.dart`, `lib/ui/gb.dart`, `test/options_test.dart`, `test/accessibility_test.dart`.
  - **Teste:** `test/options_test.dart` cobre ciclos/valores, controlador e o submenu ACESSO; `test/accessibility_test.dart` cobre filtro de contraste, inversão suprimida e layout com fonte grande; `flutter analyze` limpo; `flutter test` → 293.
  - **Aceite:** contraste, fonte e redução de flashes ajustáveis no jogo, com persistência e sem estourar as telas principais.
- [x] V **F21-T4** — Internacionalização PT/EN via `strings_pt.json`.
  - **Feito:** `strings_pt.json` foi ampliado para **208 chaves** e ganhou um `strings_en.json` equivalente. O loader passou a carregar os dois locales; `GameData.stringsEn` guarda o EN e `Data.string`/`Data.format` aplicam o idioma ativo com fallback para PT. A opção **IDIOMA** (PORTUGUÊS/INGLÊS) foi adicionada ao painel, persiste em `options['language']` e alterna na hora. Título, pausa, loja, PC, GPDEX, Hall da Fama, HUD e menus/ações de batalha usam as strings localizadas.
  - **Arquivos:** `assets/data/strings_pt.json`, `assets/data/strings_en.json`, `lib/game/data/models.dart`, `lib/game/data/loader.dart`, `lib/game/data.dart`, `lib/game/options.dart`, `lib/game/controller.dart`, `lib/ui/options_panel.dart`, `lib/ui/title_screen.dart`, `lib/ui/pause_overlay.dart`, `lib/ui/shop_overlay.dart`, `lib/ui/pc_overlay.dart`, `lib/ui/dex_overlay.dart`, `lib/ui/ending_overlay.dart`, `lib/ui/battle_overlay.dart`, `lib/ui/gb.dart`, `test/i18n_test.dart`.
  - **Teste:** `test/i18n_test.dart` valida paridade das chaves PT/EN, fallback, interpolação, normalização/ciclo do idioma e a linha IDIOMA no painel; `flutter analyze` limpo; `flutter test` → 298.
  - **Aceite:** trocar PT/EN no painel atualiza a interface sem reiniciar e a preferência permanece no save.
- [x] V **F21-T5** — Tutorial inicial curto e dicas contextuais.
  - **Feito:** o script `intro_home` agora ensina movimentação, confirmação/interação e abertura do menu. Novo `lib/game/tutorial.dart` define dicas por mapa/progresso (laboratório, compra de Esferas, grama alta, cura, ginásios, Liga e caverna), com flags `hint:*` persistidas no save para mostrar cada uma só uma vez. O controlador expõe `onMapEntered`/`clearHint`, e o novo `TutorialHintOverlay` mostra um banner não bloqueante por 7 s no mundo.
  - **Arquivos:** `assets/scripts/intro_home.json`, `lib/game/tutorial.dart`, `lib/game/controller.dart`, `lib/game/world_game.dart`, `lib/ui/tutorial_hint.dart`, `lib/main.dart`, `assets/data/strings_pt.json`, `assets/data/strings_en.json`, `test/tutorial_test.dart`.
  - **Teste:** `test/tutorial_test.dart` cobre progressão das dicas, flags de “uma vez”, localização PT/EN, tutorial no script e banner; `flutter analyze` limpo; `flutter test` → 305.
  - **Aceite:** o jogador recebe instruções básicas no início e dicas curtas ao entrar em mapas-chave, sem repetição.

### FASE 22 — Qualidade, performance e testes (P1)
- [x] V **F22-T1** — Testes de fluxo: começar → sair de casa → capturar → 2 insígnias.
  - **Feito:** novo `test/flow_test.dart` percorre o caminho crítico dos mapas (casa, laboratório, Rota 1, Rota 2, cidade, Ginásio e Liga), confere o bloqueio da Rota 1 sem inicial, valida encontros/espécies, os três iniciais do professor, os líderes dos dois ginásios, a captura/registro na GPDEX e a liberação da Liga com duas insígnias.
  - **Arquivos:** `test/flow_test.dart`, `docs/PLANO_MESTRE.md`, `PROGRESS.md`.
  - **Teste:** `flutter test test/flow_test.dart` → 5 verdes; suíte completa **310 testes**; `flutter analyze` limpo.
  - **Aceite:** o caminho jogável até as duas insígnias e a Liga está coberto contra regressões de mapa, script e progressão.
- [x] V **F22-T2** — Testes de encontro (áudio disparado, raridade, bloqueio pré-liga).
  - **Feito:** novo `test/encounter_flow_test.dart` cobre o jingle/cry da transição, o alerta de treinador, a BGM de batalha e lendária, a tabela rara com `rareWild`, a GPDEX e o bloqueio da tabela rara antes da Liga. `AudioService.init` passou a aceitar `backend` para injeção em testes sem alterar o singleton em produção.
  - **Arquivos:** `test/encounter_flow_test.dart`, `lib/game/audio.dart`, `docs/PLANO_MESTRE.md`, `PROGRESS.md`.
  - **Teste:** `flutter test test/encounter_flow_test.dart` → 6 verdes; suíte completa **316 testes**; `flutter analyze` limpo.
  - **Aceite:** encontros disparam o áudio correto, respeitam raridade/shiny e não sorteiam tabelas raras antes da Liga.
- [x] V **F22-T3** — Testes de input START/SELECT.
  - **Feito:** `test/input_test.dart` cobre o mapeamento de teclado (`P` → START, `Shift` → SELECT), START abrindo a pausa (e não empilhando enquanto modal), SELECT alternando o som e persistindo `sound` em `options`, além dos casos existentes de `InputRouter` (sem repetição e com prioridade da UI) e do widget de toque `StartSelect`.
  - **Arquivos:** `test/input_test.dart`.
  - **Teste:** `flutter test test/input_test.dart` → 8 verdes; suíte completa **321 testes**; `flutter analyze` limpo.
  - **Aceite:** START abre o menu, SELECT executa a ação de som e os caminhos de teclado e toque são verificados sem regressão.
- [x] V **F22-T4** — Profile de memória/CPU; reduzir alocações por frame.
  - **Feito:** novo `MapRenderCache` pré-computa por mapa os `Rect` de origem/destino dos tiles, a máscara de costa, as posições de sinais, os gatilhos de placa e o clima. O laço do mundo reutiliza buffer/comparador de atores e `Paint`s fixos, sem reconstruir `Set` de sinais nem reconsultar clima. `FxSprite.frameRect`/`SpriteSheet.drawFrame` cacheiam retângulos por frame, a câmera muta o `Vector2` e a chuva desenha com `Float32List` + `drawRawPoints`.
  - **Arquivos:** `lib/game/world/render_cache.dart`, `lib/game/world_game.dart`, `lib/game/world/weather.dart`, `lib/ui/fx/atlas.dart`, `lib/ui/fx/fx_layer.dart`, `lib/ui/battle/battle_climate.dart`, `test/render_cache_test.dart`, `test/fx_atlas_test.dart`.
  - **Teste:** `flutter test test/render_cache_test.dart test/fx_atlas_test.dart` → 8 verdes; suíte completa **325 testes**; `flutter analyze` limpo.
  - **Aceite:** o render do mundo/clima reutiliza retângulos, paints e listas entre frames, com caches validados em todos os mapas reais.
- [x] V **F22-T5** — Golden tests de HUD/telas principais.
  - **Feito:** `test/golden_screens_test.dart` renderiza em 160x144 e compara HUD de batalha, tela de título e lista de criaturas da pausa. Carrega dados, mapas, atlas, fonte bitmap e PixelifySans, pré-cacheia imagens e usa `Random(7)` para HP determinístico. Goldens em `test/goldens/`.
  - **Arquivos:** `test/golden_screens_test.dart`, `test/goldens/hud.png`, `test/goldens/title_screen.png`, `test/goldens/party.png`.
  - **Teste:** `flutter test test/golden_screens_test.dart` → 3 verdes; suíte completa **328 testes**; `flutter analyze` limpo.
  - **Aceite:** HUD e telas principais têm baseline visual versionada e o teste falha em regressões de pixel.

### FASE 23 — APK e release (P0 para entrega)
- [x] V **F23-T1** — Build debug e release assinado (`flutter build apk --release`).
  - **Feito:** keystore PKCS12 local (`android/gpmon-release.jks`, RSA 4096, alias `gpmon`) + `android/key.properties`, ignorados pelo git. `android/app/build.gradle.kts` lê o keystore e assina o release, com fallback para debug quando ausente. README documenta geração, `JAVA_HOME` e verificação.
  - **Arquivos:** `android/app/build.gradle.kts`, `README.md`; artefatos locais ignorados `android/gpmon-release.jks` e `android/key.properties`.
  - **Teste:** `flutter build apk --debug` e `flutter build apk --release` → `app-debug.apk` e `app-release.apk`; `apksigner verify --print-certs` mostra `CN=GPMON, O=GP Web Solution` no release.
  - **Aceite:** APK release assinado com chave própria e APK debug gerados; sem segredos versionados.
- [x] V **F23-T2** — Versionamento (`pubspec.yaml` build number) e changelog.
  - **Feito:** versão canônica `1.0.0+1` mantida (`versionName=1.0.0`, `versionCode=1`), `CHANGELOG.md` criado com notas da 1.0.0 e README com a política de versionamento (minor/patch + build incremental). `test/version_test.dart` valida pubspec, changelog e Gradle.
  - **Arquivos:** `CHANGELOG.md`, `README.md`, `test/version_test.dart`.
  - **Teste:** `flutter test test/version_test.dart` → 2 verdes; suíte completa **330 testes**; `flutter analyze` limpo; `aapt2 dump badging` mostra `versionCode='1'`/`versionName='1.0.0'`.
  - **Aceite:** versão e build number documentados e verificáveis, com changelog versionado e teste de sincronia.
- [x] V **F23-T3** — AAB para Play Store + APK sideload documentado.
  - **Feito:** AAB de release assinado em `build/app/outputs/bundle/release/app-release.aab` (57,7 MB). Novo `docs/RELEASE_ANDROID.md` cobre build APK/AAB, verificação, sideload via `adb`/arquivo, MIUI/Xiaomi, Play App Signing, upload no Play Console e checklist; README aponta para o guia.
  - **Arquivos:** `docs/RELEASE_ANDROID.md`, `README.md`.
  - **Teste:** `jarsigner -verify -certs` → `jar verified`; `keytool -printcert` → `CN=GPMON, O=GP Web Solution`; `aapt2 dump badging` confirma `versionCode='1'`/`versionName='1.0.0'`.
  - **Aceite:** AAB assinado gerado e caminho de distribuição/sideload documentado para Android e Play Store.
- [x] V **F23-T4** — Splash, ícones adaptativos e orientação (retrato/paisagem).
  - **Feito:** auditoria da arte Android da F20-T6 (ícone adaptativo/redondo/monochrome, splash 5 densidades e tema Android 12+). Testes novos cobrem splash v31/night, logo centralizado, manifest sem `screenOrientation` e `configChanges` com `orientation`/`screenSize`. `docs/RELEASE_ANDROID.md` tem seção de splash/ícones/orientação e checklist.
  - **Arquivos:** `test/android_assets_test.dart`, `docs/RELEASE_ANDROID.md`.
  - **Teste:** `flutter test test/android_assets_test.dart` → 6 verdes; suíte completa **332 testes**; `flutter analyze` limpo.
  - **Aceite:** splash/ícones conferidos por teste e retrato/paisagem suportados sem travar orientação; validação física na F23-T5.
- [ ] **F23-T5** — Checklist de dispositivo real (MIUI/Xiaomi, áudio, toque).
  - **Andamento:** layout mobile ajustado no Poco X4 5G Pro — o mundo ocupa toda a área acima do deck (câmera revela mais cenário em vez de tarjas), deck em 40% da altura e controles maiores (`MobileDeck`), com testes de viewport/deck. Falta validar no aparelho: instalação, áudio, toque, rotação e saves.
- [ ] **F23-T6** — CI publica artefato do APK.

### FASE 24 — Economia, lojas e Pokébolas (P1)
> Dinheiro e loja **já existem** (`GameState.money`, `ShopLogic`, `shops.json`);
> esta fase fecha a fidelidade ao sistema de compra/venda e captura do Red.

- [x] V **F24-T1** — Múltiplos tipos de Esfera (Poké/Great/Ultra/Master).
  - **Feito:** `items.json` tem `ball` (fator 12, ¥200), `ball_great` (fator 8, ¥600), `ball_ultra` (fator 6, ¥1200) e `ball_master` (fator 1 + `guaranteed`, ¥0/não vendável). `Battle.useBall([ballId])` usa o divisor do item na fórmula Gen 1, expõe `ballUsed` e consome o item; a Mestra captura sempre.
  - A MOCHILA da batalha virou lista dinâmica (poções de cura + esferas possuídas + VOLTAR) com janela de 4 linhas; `usePotion(idx, itemId)` usa o `amount` do JSON. A arte do arremesso escolhe `sphere_great`/`sphere_ultra`/`sphere_master`; o gerador ganhou as 3 paletas (22 imagens/203 sprites).
  - Lojas: Vila vende Grande; Porto vende Grande + Ultra. A Mestra fica como recompensa futura (F24-T4).
  - **Arquivos:** `assets/data/items.json`, `assets/data/shops.json`, `lib/game/battle.dart`, `lib/ui/battle_overlay.dart`, `tools/generate_battle_fx.py`, `assets/images/fx/sphere_*.png`, `test/battle_engine_test.dart`.
  - **Teste:** Mestra captura/consome, esfera especial aplica fator/arte e poção usa `amount`; suíte → 241; `flutter analyze` limpo.
- [x] V **F24-T2** — Itens de cura/status/revive completos.
  - Cura: Hiper Poção (200), Poção Máxima (HP cheio), Restaurador Total (HP + status); status: Antídoto, Cura Paralisia, Despertar, Cura Queimadura, Cura Gelo, Restaurador (todos); revive: Revive (metade) e Revive Máximo (cheio).
  - `Battle.useMedicine(idx, itemId)` trata `effect.kind` = `heal` (`amount`/`cureStatus`), `status` (`cures`/`curesAll`) e `revive` (`fraction`), consome só quando há efeito e passa o turno; `usePotion` virou atalho. A mochila da batalha lista toda medicina possuída e o alvo permite criaturas desmaiadas (para revive).
  - Lojas: Vila ganhou Antídoto/Cura Paralisia; Porto ganhou Hiper Poção/Restaurador/Revive. Itens-chave seguem não vendáveis.
  - **Arquivos:** `assets/data/items.json`, `assets/data/shops.json`, `lib/game/battle.dart`, `lib/ui/battle_overlay.dart`, `test/medicine_test.dart`.
  - **Teste:** 7 casos (status certo/errado, revive metade/cheio, poção máxima, hiper, restaurador total, poção não revive); suíte → 248; `flutter analyze` limpo.
- [ ] **F24-T6** — Itens de campo: Repelente, Corda de Fuga e Doce Raro.
  - Repelente (encontros aleatórios suspensos por N passos), Corda de Fuga (volta ao último Centro de Cura) e Doce Raro (+1 nível) com uso pela mochila/pausa; Bicicleta e vara ficam para F20/F26 se houver mapa compatível.
- [x] V **F24-T3** — Dinheiro no HUD e economia de treinadores.
  - `GameState.maxMoney = 999999`: `addMoney` limita teto/piso e o load de save também. O saldo `¥` aparece na pausa, na MOCHILA e em cada slot do CONTINUAR (`SaveSlotInfo.money`).
  - Vitória contra treinador mostra `Você recebeu ¥N!` antes das falas do NPC; a primeira insígnia de cada líder soma +¥500 e aparece na mensagem. Campeão mantém o diálogo de final (sem sobrescrever o `onDone`).
  - **Arquivos:** `lib/game/models.dart`, `lib/game/controller.dart`, `lib/ui/pause_overlay.dart`, `lib/ui/title_screen.dart`, `test/shop_logic_test.dart`, `test/data_test.dart`, `test/title_slot_test.dart`.
  - **Teste:** teto/piso, load acima do teto e `money` no slot; suíte → 250; `flutter analyze` limpo.
- [x] V **F24-T4** — Sortimento progressivo de lojas por cidade.
  - `ShopEntry` ganhou `minBadges` e `flag`; `ShopLogic.availableEntries` filtra pelo progresso e a UI só lista o que está liberado (comprar item bloqueado falha como "não está à venda").
  - Vila: Grande Esfera após 1 insígnia. Brisa (TMs): TMs 6–11 + Hiper Poção/Restaurador após 1. Porto: Ultra Esfera/Hiper Poção/Revive após 1; Poção Máxima/Restaurador Total/Revive Máximo/Pedra d'Água após 2.
  - Compra em lote já tinha ↑↓ ±1 e ←→ ±10; **SELECT** agora define o máximo (equivale a "vender tudo"/"comprar tudo"), mantendo o teto de 99 e a confirmação.
  - **Arquivos:** `assets/data/shops.json`, `lib/game/data/models.dart`, `lib/game/data/loader.dart`, `lib/game/shop_logic.dart`, `lib/ui/shop_overlay.dart`, `test/shop_logic_test.dart`.
  - **Teste:** sortimento da Vila com 1 insígnia e itens finais do Porto com 2; suíte → 252; `flutter analyze` limpo.
  - **Pendência:** loja exclusiva da Liga exige NPC/mapa novo (extensão da F24-T4).
- [ ] **F24-T5** — Feedback de compra/venda/prêmio.
  - SFX de moeda (`sfx_coin`), mensagem de saldo e flash curto no valor; som de erro ao faltar dinheiro (reaproveita `sfx_menu_error`).

### FASE 25 — Áudio e animações restantes (P2)
> Complementa F17/F18; tudo em `FrameClock`, sem `Future.delayed`/`DateTime.now` em `lib/ui`.

- [ ] **F25-T1** — SFX de moeda e de uso de item/cura.
  - `sfx_coin` (compra/venda/prêmio), `sfx_item` (usar poção/revive) e variante de cura no campo; prioridades no manifesto.
- [ ] **F25-T2** — Jingles de insígnia e de item-chave.
  - `jingle_badge` ao receber insígnia e `jingle_item` ao ganhar item-chave; ligados a `giveItem`/novo comando de insígnia.
- [ ] **F25-T3** — Animação de uso de item/cura no mundo e na batalha.
  - No campo: brilho/partículas sobre o jogador; na batalha: `HealFxPainter` no alvo, com som e barra de HP subindo.
- [ ] **F25-T4** — Animação de obtenção de insígnia e de registro na GPDex.
  - Selo da insígnia crescendo + flash; na captura, ícone "NOVO" na GPDex com jingle.
- [ ] **F25-T5** — Polimento de BGM: reverb/eco fake, camadas e variação noturna.
  - Camada de eco no loop, variação de instrumento à noite e tema de loja/ginásio/pesca (mantendo o teto de ~7 MB).

### FASE 26 — Fidelidade de menus e save (P3)
- [ ] **F26-T1** — Título com "NOVO JOGO / CONTINUAR / OPÇÕES" e saldo/insígnias no slot.
- [ ] **F26-T2** — Apagar slot com confirmação dupla (hoje só carrega/ignora vazio).
- [ ] **F26-T3** — Resumo do time com dinheiro, tempo de jogo e insígnias na pausa.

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

### Economia, itens e Pokébolas
- `lib/game/models.dart` — `GameState.money`, `addMoney/spendMoney`, `items`.
- `lib/game/shop_logic.dart` — compra/venda, teto 99, item-chave não vendável.
- `assets/data/items.json` — itens (`category`, `pocket`, `price`, `effect`).
- `assets/data/shops.json` — sortimento por loja.
- `lib/ui/shop_overlay.dart`, `lib/ui/pause_overlay.dart` — UI (ícones, `¥`).
- `lib/game/battle.dart` — `captureRate`/captura (combinar item × espécie).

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
- **2026-12-06 — F17-T5 (V)** — ciclo dia/noite com paleta (amanhecer/dia/
  crepúsculo/noite) e taxa de encontro por fase + clima; `playTimeSeconds`
  agora avança com o mundo. `flutter analyze` limpo; `flutter test` → 213.
- **2026-12-06 — F17-T4 (V)** — clima determinístico de chuva/neve por mapa
  (Rota 1 neve, Rota 2 chuva), portas abrindo quando o jogador pisa e água viva.
  `flutter analyze` limpo; `flutter test` → 208.
- **2026-12-06 — F17-T3 (V)** — status por condição (partículas + flash/tint/
  zoom), setas de atributo com anel e segunda onda, recall com feixe/faíscas e
  send-out com anel de materialização. `flutter analyze` limpo; `flutter test`
  → 203.
- **2026-12-06 — F17-T2 (V)** — câmera de golpe: `zoom`/`pan` no
  `FxLayerController`, disparo no impacto com zoom por força e parallax na
  direção do alvo; animações de `move_anims.json` ~25% mais longas. `flutter
  analyze` limpo; `flutter test` → 199.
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
- **2026-12-06 — F17-T1 (V)** — transições de encontro por contexto (bioma
  selvagem e tipo de treinador) com paleta de flash em 4 fases, jingle + cry e
  `sfx_alert` para treinadores; aplicado também em `startTrainer`/`runBattle`.
  `flutter analyze` limpo; `flutter test` → 195.
- **2026-12-06 — F14-T4 (V)** — barra "VS treinador" (`TrainerVsBar`) com
  painel "VS" + nome e sprite grande de 80×80 animado pela entrada/saída de
  treinador. `flutter analyze` limpo; `flutter test` → 190.
- **2026-12-06 — T0 (V)** — Sincronia de documentação com o código real:
  controles P/Shift/Enter, 164 testes, 98 entradas/105 WAVs/6,76 MB, líder Maré,
  F15 concluída no retrato, dívida do `main.dart` resolvida, seção F13 do
  PROGRESS preenchida e manual com START/SELECT, 3 slots, raro e final.
- **2026-12-06 — F18-T1 (V)** — cinco trilhas novas (cidade, floresta, caverna,
  liga, lendário) com intro+loop; `bgm_route`/`bgm_battle` removidas e mapas
  remapeados; lendário usa `bgm_legendary` na batalha selvagem. Áudio em
  106 entradas/117 WAVs (~6,73 MB). `flutter analyze` limpo; `flutter test`
  → 214.
- **2026-12-06 — F18-T2 (V)** — cries com forma por tipo (onda/formante/ruído),
  estágio evolutivo inclinando pitch/duração e camada de formante nos estágios
  finais; manifesto de cry com `stage` e `form`. `flutter analyze` limpo;
  `flutter test` → 215.
- **2026-12-06 — F18-T3 (V)** — mixagem por grupo (`MixGroup` com ganhos de
  cry/jingle/ambiente), ducking usando o ganho de BGM e fade de área no
  `playMap` (fade-out + fade-in de 260 ms) via `playBgm(crossfade:)`.
  `flutter analyze` limpo; `flutter test` → 218.
- **2026-12-06 — F18-T4 (V)** — SFX de UI completos: `sfx_save` novo,
  `sfx_cancel` descendente e UI usando cursor/select/cancel/erro/save (sem
  `sfx_move`). Áudio em 107 entradas/118 WAVs (~6,75 MB). `flutter analyze`
  limpo; `flutter test` → 219.
- **2026-12-06 — F18-T5 (V)** — jingle de criatura rara (`jingle_rare`) e
  `EncounterKind.rare` com fanfarra/flash próprios para raros e lendários.
  Áudio em 108 entradas/119 WAVs (~6,80 MB). `flutter analyze` limpo;
  `flutter test` → 221.
- **2026-12-07 — F19-T1 (V)** — tile de escada dedicado (`X`→16) com animação
  `world_stairs` no quarto/casa, mantendo a porta externa; metadata do tileset
  calculado por `len(TILE)` (17 tiles/272 px) e assets regenerados por tools.
  `flutter analyze` limpo; `flutter test` → 222.
- **2026-12-07 — F19-T2 (V)** — Rota 3 ligando Cidade Brisa à Cidade Porto,
  prédios com portas visíveis e interiores (Loja Porto e Casa do Pescador),
  treinador `tino`, loja `porto`, encontros `route3`/`rare_route3` e scripts
  novos; `flutter analyze` limpo; `flutter test` → 225.
- **2026-12-07 — F19-T3 (V)** — flag `surf` (Pescador) libera água e encontros
  aquáticos; Rota Marítima (`sea_route`), Caverna Costeira (`cave1`) e Fundo da
  Caverna (`cave1_deep`); triggers no `build_maps.py`, placa que abre
  `cave_open` e recompensa única de `water_stone`; `flutter analyze` limpo;
  `flutter test` → 230.
- **2026-12-07 — F19-T4 (V)** — itens escondidos via `item` no `build_maps.py`
  (oito itens com flag única), NPCs com scripts (`npc_menino`,
  `npc_cliente_porto`, `npc_marujo`, `npc_minerador`) e placa `sign_deep` no
  Fundo da Caverna; `flutter analyze` limpo; `flutter test` → 234.
- **2026-12-07 — F19-T5 (V)** — expansão para 50 espécies e 80 golpes (+28/+35),
  TMs 09–11, sprites/cries novos, formas de áudio bug/psíquico/fantasma/
  lutador/veneno e encontros nas rotas/caverna/tabelas raras; áudio em 136
  entradas/147 WAVs (~6,94 MB); `flutter analyze` limpo; `flutter test` → 238.
- **2026-12-07 — F20-T0 (V, docs)** — auditoria de lacunas contra o Pokémon Red:
  confirmado que dinheiro (`¥`, `GameState.money`, recompensa de treinador) e
  loja (comprar/vender) **já existem**; registrado que há só uma Esfera e poucos
  itens. Adicionadas as Fases 24 (economia/lojas/Pokébolas), 25 (áudio/animações
  restantes) e 26 (menus/save), ampliada a Fase 20 (tileset, ícones, retratos,
  fundo por clima, idle, objetos de mapa) e atualizados o retrato atual, a matriz
  de referência e a tabela de lacunas (seção 2.3).
- **2026-12-07 — F24-T1 (V)** — quatro esferas com fator Gen 1 (Esfera 12,
  Grande 8, Ultra 6, Mestra garantida) em `items.json`, lojas da Vila/Porto,
  valor de item na fórmula de captura, `ballUsed` e lista dinâmica na mochila de
  batalha (poções + esferas + voltar); arte `sphere_great/ultra/master` gerada.
  `flutter analyze` limpo; `flutter test` → 241.
- **2026-12-07 — F20-T1 (V)** — tileset de 17 para 39 tiles: areia, caverna,
  parede de caverna, madeira, costa, sombra e 16 transições de caminho geradas
  por máscara de vizinhança. `build_maps.py` emite a camada `shadow`, escolhe as
  bordas de caminho e usa os novos pisos; loader/mapa expõem `tileCount` e
  `shadowAt`; `data_test` deriva o range do tileset. `flutter analyze` limpo;
  `flutter test` → 257.
- **2026-12-07 — F20-T2 (V)** — 32 ícones de item e 8 insígnias gerados por
  `generate_assets.py`; `Item.iconAsset` e `badgeIconAsset` centralizam os
  caminhos. Ícones na mochila real da pausa (lista rolável com quantidade e
  descrição), loja (lista/quantidade/confirmação/resultado), mochila da batalha,
  diálogo de recompensa e insígnias na pausa/slots do CONTINUAR.
  `flutter analyze` limpo; `flutter test` → 261.
- **2026-12-07 — F20-T3 (V)** — tela de VS completa: 5 fundos 160×144 por tipo
  de treinador (rival/líder/Elite/Campeão/padrão), retrato ampliado para 96×96,
  "VS" grande e painel inferior com classe + nome. `trainerVsBackdrop` e
  `trainerVsLabel` classificam pelo sprite. `flutter analyze` limpo;
  `flutter test` → 262.
- **2026-12-07 — F20-T4 (V)** — batalha combina bioma + fase do dia + clima.
  `Battle` guarda `battleWeather`/`battleDayPhase`; `BattleClimateOverlay`
  anima `dayTint` + `drawWeather` sobre a cena e nas margens do viewport.
  `flutter analyze` limpo; `flutter test` → 264.
- **2026-12-07 — F20-T5 (V)** — sprites de criaturas com sombra padronizada e
  idle de 2 frames via `CreatureSprite`/`FrameClock` (só reconstrói quando a
  fase muda); usado na batalha, GPDex e resumo da pausa. Teste valida os 100
  PNGs 32×32 e o contorno padrão. `flutter analyze` limpo; `flutter test` → 267.
- **2026-12-07 — F20-T6 (V)** — arte final Android: monochrome em 5 densidades,
  splash logo dedicado, ícone redondo, `icon_512` e `feature_1024x500` da loja.
  `flutter analyze` limpo; `flutter test` → 271.
- **2026-12-07 — F20-T7 (V)** — 13 paletas de NPC, `world_plate`/`world_sign`,
  itens no chão com ícone real e placa que reage ao jogador. `flutter analyze`
  limpo; `flutter test` → 275.
- **2026-12-07 — F21-T1 (V)** — tela de opções no título/pausa (texto,
  animações, paleta GBC/GB, toque e volumes), paleta aplicada no app e texto
  com velocidade configurável. `flutter analyze` limpo; `flutter test` → 281.
- **2026-12-07 — F21-T2 (V)** — remapeamento de teclas persistido, captura no
  painel e sensibilidade do D-Pad (lento/normal/rápido) com auto-repeat em
  menus. `flutter analyze` limpo; `flutter test` → 287.
- **2026-12-07 — F21-T3 (V)** — submenu ACESSO (contraste alto, fonte grande e
  flashes reduzidos), com persistência e layout validado nas telas principais.
  `flutter analyze` limpo; `flutter test` → 293.
- **2026-12-07 — F21-T4 (V)** — i18n PT/EN com `strings_en.json`, loader por
  locale, `Data.string`/`Data.format` com fallback, opção IDIOMA persistida e
  interface traduzida (menus, loja, PC, GPDEX, Hall da Fama, HUD e batalha).
  `flutter analyze` limpo; `flutter test` → 298.
- **2026-12-07 — F21-T5 (V)** — tutorial inicial com controles no script de
  abertura e dicas contextuais localizadas por mapa, mostradas uma vez e
  persistidas em flags. `flutter analyze` limpo; `flutter test` → 305.
- **2026-12-07 — F22-T1 (V)** — teste de fluxo crítico cobre mapas, inicial,
  encontros, captura, líderes, insígnias e liberação da Liga. `flutter analyze`
  limpo; `flutter test` → 310.
- **2026-12-07 — F22-T2 (V)** — testes de encontro cobrem jingle/cry, alerta de
  treinador, BGM selvagem/lendária, tabela rara, GPDEX e bloqueio pré-Liga;
  `AudioService.init` aceita backend fake em testes. `flutter analyze` limpo;
  `flutter test` → 316.
- **2026-12-07 — F22-T3 (V)** — testes de input START/SELECT cobrem teclado
  (`P`/`Shift`), abertura da pausa, não empilhamento em modal e alternância do
  som com persistência da opção. `flutter analyze` limpo; `flutter test` → 321.
- **2026-12-07 — F22-T4 (V)** — `MapRenderCache` pré-computa retângulos,
  costa, sinais, placas e clima; o render reutiliza buffers/paints e a chuva usa
  `Float32List` + `drawRawPoints`. Testes de cache em todos os mapas.
  `flutter analyze` limpo; `flutter test` → 325.
- **2026-12-07 — F22-T5 (V)** — golden tests de HUD de batalha, tela de título
  e lista de criaturas da pausa em 160x144, com imagens pré-cacheadas e RNG
  fixo. `flutter analyze` limpo; `flutter test` → 328.
- **2026-12-07 — F23-T1 (V)** — keystore local + `key.properties` (ignorados)
  assinam o release via Gradle, com fallback debug; `app-debug.apk` e
  `app-release.apk` (62,6 MB) gerados e a assinatura conferida com `apksigner`.
- **2026-12-07 — F23-T2 (V)** — versão `1.0.0+1` documentada, `CHANGELOG.md`
  criado e `test/version_test.dart` mantém pubspec/changelog/Gradle em sincronia.
  `flutter analyze` limpo; `flutter test` → 330.
- **2026-12-07 — F23-T3 (V)** — AAB release assinado (57,7 MB) e guia
  `docs/RELEASE_ANDROID.md` com sideload, MIUI, verificação e Play Store.
  `jarsigner`/`keytool` confirmam a assinatura GPMON.
- **2026-12-07 — F23-T4 (V)** — splash Android 12+, ícone adaptativo e
  orientação retrato/paisagem verificados por `test/android_assets_test.dart`;
  documentação de release atualizada. `flutter analyze` limpo; testes → 332.
- **2026-12-07 — F23-T5 (andamento)** — layout mobile do Poco X4 5G Pro: mundo
  preenche a área acima do deck via `visibleGameSize` (mais cenário em retrato e
  paisagem), deck em 40% e controles maiores. APK/AAB recompilados; testes → 333.

---

## 10. PROMPT CURTO PARA A PRÓXIMA CONVERSA

```text
GPMON. Leia docs/PLANO_MESTRE.md e PROGRESS.md. Siga a primeira tarefa `[ ]`
da fase mais baixa. Faça só ela, teste (format/analyze/test), marque `[x] V`
e registre no PROGRESS.md. Próxima prevista: F23-T5 (checklist de dispositivo real).
As
lacunas vs. Pokémon Red (dinheiro/loja, Pokébolas, itens, ícones, áudio e
animações) estão nas Fases 24 e 25 e na seção 2.3.
```
