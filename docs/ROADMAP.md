# ROADMAP — GPMON

## Concluído

F1–F29 = **V (concluídas)**: fundação Flutter/Flame, mundo 160×144, mapas,
movimento, NPCs, diálogos/scripts, motor de batalha Gen 1, tipos/status/crítico,
captura e evolução, time/mochila/GPDex, loja/dinheiro, TMs/PC, save v1→v2 em 3
slots, título/pausa/opções, áudio/BGM/SFX/cries, acessibilidade e i18n PT/EN,
ginásios/Liga/Elite/Campeão, Hall da Fama/pós-jogo, variante shiny, fundos de
batalha por contexto e moldura/parallax.

## F30 — Mundo: câmera e viewport (P0)

- [x] V F30-T1 Reproduzir em teste: `home_up`, `center`, `house_porto`, `gym`,
      `village` em 540×780, 393×524 e 873×393; câmera centraliza mapa menor que
      a visão e jogador dentro de `visibleWorldRect`.
- [x] V F30-T2 Correção determinística: calcular scale/viewRect/offset a partir
      de `size` + política; aplicar em `renderWorld`; recalcular em
      `onGameResize`/`onMount`/`_loadMap`/warp/`onGameReady`; warp = snap.
- [x] V F30-T3 Política de viewport (D2): janela lógica fixa escalada por inteiro,
      centralizada; mapas menores centralizados sobre preto; opção
      OPÇÕES > TELA: PADRÃO / AMPLA.
- [x] V F30-T4 Auditar interiores pequenos: porta/escada visível, spawn correto,
      sem tiles -1 como buraco; corrigir em `tools/build_maps.py`.
- [x] V F30-T5 Golden por mapa de `assets/maps/index.json` em 393×524 (CI Linux).
- [x] V (Definition of Done: sem área preta assimétrica/corte; teste falhava
      antes e passa depois).

## F31 — Batalha responsiva (P0)

- [x] V F31-T1 Rede de segurança: goldens/widget de selvagem, treinador, líder,
      menu LUTAR, golpes, mochila e troca em 540×780, 393×524, 873×393;
      textScale 1.0/1.5; PT/EN; sem overflow/exceção.
- [x] V F31-T2 Quebrar `battle_overlay.dart` (<400 linhas cada): `battle_scene`,
      `battle_hud`, `battle_menu`, `battle_dialogue`, `battle_bag`,
      `battle_team`, `battle_effects`; `BattleLayout` no lugar de magic numbers.
- [x] V F31-T3 Quadro lógico adaptativo: cresce a partir de 160×144 conforme
      proporção; arena no topo, diálogo/menu embaixo em largura total; fundos
      tall/wide gerados (sem cover cortando).
- [x] V F31-T4 Texto/HUD fiéis: HP verde/amarelo/vermelho, HP animado, EXP, nível,
      status, nome truncado, seta piscante, velocidade de texto.
- [x] V F31-T5 HUD na fonte bitmap com escala inteira (evitar borrão).
- [x] V F31-T6 VS/intro/captura/evolução/vitória também em 3 tamanhos.
- [x] V (batalha coerente em qualquer aparelho; goldens gerados em 3 tamanhos).

## F32 — Matriz visual + Android UX (P0/P1)

- [x] V F32-T0 Auditoria visual P0 (pós-F31): porta animando sem causa,
      personagem espelhado ao andar, cursor da batalha reconstruindo o overlay,
      tecla presa ao trocar de handler; `docs/AUDITORIA_VISUAL.md` com P0/P1/P2.
      Corrigidos V-01..V-04 em `test/world_visuals_test.dart`,
      `test/battle_cursor_test.dart`, `test/input_stuck_test.dart` e
      `test/touch_controls_test.dart`.
- [x] V F32-T1 Matriz de telas (título, novo jogo, pausa, mochila, time, GPDex,
      loja, PC, diálogo, opções, tutorial, ending) × 3 tamanhos × textScale
      1.0/1.5 × PT/EN; corrigir overflow/exceções.
- [x] V F32-T2 SafeArea/notch: respeitar `viewPadding`; cutout `shortEdges`;
      botões fora da barra de gestos.
- [x] V F32-T3 Botão Voltar (PopScope): jogo → pausa/B; título → confirmar
      saída.
- [x] V F32-T4 Autosave em `paused`/`detached` (fora de batalha/cutscene),
      `.bak` atômico; oferecer CONTINUAR ao reabrir.
- [x] V F32-T5 D-Pad deslizante: uma região com `onPointerMove`, ângulo + zona
      morta, diagonal→eixo dominante, multitoque A/B; tamanho/posição opcionais
      (`test/dpad_slide_test.dart`).
- [x] V F32-T6 Haptics leve em A/B/D-Pad/colisão/captura; opção VIBRAÇÃO em
      ACESSO (padrão ligada) e backend testável (`test/haptics_test.dart`).
- [x] V F32-T7 Erros: `FlutterError.onError` + `runZonedGuarded` → `crash.log`
      (rotativo, 64 KB); tela amigável com "copiar log" (`test/crash_log_test.dart`,
      `test/crash_screen_test.dart`).
- [x] V F32-T8 Higiene: `tools/__pycache__` removido do git, `.gitignore`
      (`__pycache__/`, `*.pyc`), format limpo e lints extras no
      `analysis_options.yaml` (retorno, campos finais, coleções, interpolação,
      `new`/`this` e `super` parâmetros).
- [x] V F32-T9 Polimento visual P1/P2 da auditoria: `Gb.text` em tamanho
      inteiro (V-05), feedback de pressionado no toque (V-07), fase de animação
      por tile (V-10), gutter default no `Packer` (V-11) e ordem estável de
      atores (V-12); V-09 documentado no QA. Goldens atualizados; 478 testes.
- [x] V F32 concluída.

## F33 — Fidelidade FireRed (mecânicas) (P1)

D1 (registrar em DECISOES): padrão **B** — Ruleset Gen 3 ao lado do Gen 1.

- [x] V T1 Stats: IV 0–31, EV 0–255 (total 510), Natureza ±10%, fórmula Gen 3,
      Sp.Atk/Sp.Def separados, interface `Ruleset` (Gen 1 ao lado da Gen 3) e
      save v4 (`test/ruleset_test.dart`).
- [x] V T2 Dano Gen 3: nível×2/5+2, STAB 1,5, roll 85–100%, crítico 1/16 ×2,
      burn corta físico, classe física/especial pelo tipo (D3); `Ruleset` no
      `Battle` (Gen 1 preservado nos testes) e categoria declarada com override
      (`test/battle_gen3_test.dart`).
- [x] V T3 Habilidades (~12 simples) e itens seguráveis básicos (bagas):
      `abilities.json` declarativo, hooks Gen 3 (pinch, contato, intimidação,
      levitação, redução, guts, absorção), seis bagas com efeito no fim do
      turno, `heldItem` no save v4 e equipar pela mochila
      (`test/abilities_test.dart`, `test/pause_held_item_test.dart`).
- [x] V T4 Status: sono 2–5 (acorda agindo), paralisia 25%, burn/poison 1/8,
      freeze 20%, confusão 2–5 com auto-dano e toxic escalonado 1/16..15/16;
      Gen 1 preservado (`test/status_gen3_test.dart`).
- [x] V T5 Captura Gen 3: `a` com bônus de esfera/status, 4 checagens de
      0–65535 e 0–3 balanços; Gen 1 preservado
      (`test/capture_gen3_test.dart`).
- [x] V T6 Fuga por velocidade/tentativas e EXP (participantes dividem;
      treinador ×1,5), com cobertura Gen 3 (`test/escape_exp_gen3_test.dart`).
- [x] V T7 Evolução, aprender golpes (esquecer com confirmação), PP Up, PC por
      caixas: evolução por nível já coberta por teste, PP Up eleva o máximo em
      até 3 vezes (persistido por golpe, usado pela mochila) e o PC mantém
      12 caixas × 20 (`test/evolution_test.dart`, `test/pp_up_test.dart`,
      `test/battle_engine_test.dart`, `test/pc_logic_test.dart`).
- [ ] T8 (opcional D1=B) modo 240×160 — adiado; D4 segue pendente porque
      trocar a tela lógica afeta toda a UI/goldens.
- [x] V UX: caixa estilo FireRed, cursor ▶, bolsa em bolsos (esquerda/direita
      troca ITENS/ESFERAS/MÁQUINAS/CHAVE), time com HP em barra, ficha do
      treinador (nome/ID/tempo/GPDex/insígnias/Hall) e Dex com
      número/tipo/altura/peso (`test/pause_bag_card_test.dart`).
- [x] V (T1–T7 + UX; T8 opcional fica para decisão D4).

## F34 — Conteúdo e progressão (P1/P2)

- [x] V T1 Nome do jogador/rival (teclado em grade) + intro do professor
      (gênero/sprite): `NewGameIntro` após NOVO JOGO, `NameEntry` 6×5 com
      ABC/abc/símbolos, limite 7, gênero no save (`boy`/`girl`) e sprite
      `player_f` no mundo/Surf (`test/name_entry_test.dart`,
      `test/new_game_intro_test.dart`).
- [x] V T2 Encontros FireRed-like: tabelas de 12 slots com pesos
      20/20/10/10/10/10/5/5/4/4/1/1 (soma 100), faixas de nível por slot,
      métodos grama/caverna/surf/pesca (`EncounterMethod`,
      `cave/surf/fishingEncounterId` no mapa), taxa por tabela/mapa e
      Repelente/Super/Máximo (100/200/250 passos, bloqueia selvagens abaixo do
      líder e persiste no save) (`test/encounters_firered_test.dart`).
- [x] V T3 Golpes de campo: Corte, Surf, Força, Flash; Bicicleta, Vara, Corda de
      Fuga, Doce Raro. `FieldMoves` lê a equipe e flags (Corte/Surf/Força/Flash),
      Surf libera água, Vara pesca com A e Bicicleta dobra o passo; mochila usa
      Corda de Fuga e Doce Raro (nível/golpe/evolução); HMs não são consumidas.
      Novos golpes têm animação e ícones (`test/field_moves_test.dart`).
- [x] V T4 Expansão em fatias: 100 espécies, 130 golpes com animações únicas,
      60 treinadores e 45 mapas; 8 ginásios (badge declarativa), itens escondidos
      (`hidden`), missões e trocas via `ifItem/ifSpecies/takeItem/takeSpecies`,
      Loja da Liga, Centro de Troca e ilha pós-Liga liberada pela flag
      `champion` (`test/world_map_golden_test.dart`, `test/audio_contract_test.dart`,
      `test/script_engine_test.dart`).
- [x] V T5 Revanche de líderes, Hall da Fama, área pós-jogo: os 8 líderes
      oferecem revanche (`rev_lider`–`rev_lider8`) após a vitória; ilha pós-Liga
      conecta `league_shop`, `trade_center`, `route4` e `route11` a
      `cave1_deep` com a flag `champion`; Hall/créditos sem duplicação
      (`test/rematch_test.dart`, `test/ending_test.dart`).
- [x] V T6 Balanceamento: curva de nível, preços, EXP e simulação de campanha.
      `tools/simulate_campaign.py` usa a fórmula real de EXP e as tabelas de
      encontro; rotas pós-jogo 4–11 reescalonadas (+5 níveis/rota), treinadores
      alinhados, Liga em 15–25 e itens essenciais acessíveis
      (`test/campaign_balance_test.dart`).
- [x] V T7 Pendências: SFX moeda/item, jingles de insígnia/item-chave
      (`jingle_badge`, `jingle_key`), animação de uso/cura, BGM intro/loop,
      título NOVO/CONTINUAR/OPÇÕES, APAGAR SAVE com confirmação dupla e resumo
      na pausa (`test/title_slot_test.dart`, `test/audio_contract_test.dart`).
- [x] V F34 concluída (T1–T7).

## F35 — Áudio e peso do APK (P1)

- [x] V T1 Converter WAV (7 MB) para OGG/Vorbis mono, normalizar loudness;
      áudio em **1,47 MB**; manifesto v2 com codec/duração e
      `audio_contract_test` no novo teto.
- [x] V T2 Pool de 8 vozes SFX pré-carregadas em `PlayerMode.lowLatency`;
      BGM com intro/loop e crossfade; foco de áudio (`AudioContextConfig`) e
      pausa/retomada ao minimizar.
- [x] V T3 Release enxuto: `--split-per-abi --obfuscate --split-debug-info`;
      minify/shrink ativos; nativas comprimidas no APK
      (`packaging.jniLibs.useLegacyPackaging=true`); arte-fonte da marca em
      `assets/brand/` (fora do bundle). APKs: **11,2 MB** (armeabi-v7a),
      **11,8 MB** (arm64-v8a) e **11,9 MB** (x86_64), todos <20 MB.
- [x] V T4 Backup desligado (`allowBackup=false`, `fullBackupContent=false`,
      `data_extraction_rules.xml`); manifest livre de `screenOrientation` e
      layout validado em retrato/paisagem (`test/android_assets_test.dart`).
- [x] V F35 concluída (T1–T4).

## F36 — Performance, QA e CI (P1)

- [x] V T1 60 fps em aparelho médio; `RepaintBoundary` no mundo, overlays, HUD,
      FX e clima; batalha sem rebuild total por frame (notificadores isolados
      para cena/diálogo; regressão em `test/battle_flows_responsive_test.dart`;
      medição real no T6).
- [x] V T2 Pré-carregar imagens/atlas/áudio na splash: `BootSplash` cobre o
      boot, `_boot` carrega atlas/fonte/áudio antes do `runApp` e
      `GamePreloader` aquece imagens de UI, sprites do mundo e ícones em lotes
      (`test/preload_test.dart`); abertura <3 s verificada no checklist F36-T6.
- [x] V T3 Estresse: 30 min de encontros sem vazamento de memória/áudio.
      `test/stress_soak_test.dart` roda 600 encontros acelerados e verifica
      pilha de telas/batalha liberadas, pool de 8 vozes criado uma vez e loops
      de HP baixo/ambiência sem presilha; memória em aparelho real no checklist
      F36-T6.
- [x] V T4 CI: `.github/workflows/ci.yml` roda format, analyze, testes com
      cobertura e portão `tools/check_coverage.dart` em Linux (goldens só
      Linux), além de `flutter build apk --debug` com artefato; cache do
      Flutter via `subosito/flutter-action`.
- [x] V T5 Cobertura mínima em battle/captura/save/script + migração de save:
      `test/script_engine_test.dart` cobre todos os comandos e o `ScriptLoader`,
      `test/save_storage_test.dart` cobre os três armazenamentos e o portão
      exige batalha ≥90%, modelos ≥85%, save ≥80% e scripts ≥85%.
- [x] V T6 Checklist em aparelho real em `docs/QA_DEVICE.md` (registro do
      aparelho/versão, migração de save, marca, áudio e desempenho); execução
      física é manual e fica registrada no próprio checklist.
- [x] V F36 concluída (T1–T6).

## F37 — Release (P0 no fim)

- [x] V T1 Bump 1.1.0+2 (`pubspec.yaml`, `CHANGELOG.md` com Build `2`;
      `test/version_test.dart` verde).
- [x] V T2 Marca GPMON oficial (`assets/brand/gpmon.png`); logo, ícone
      adaptativo/monochrome, splash e material de loja gerados por
      `tools/generate_brand.py`.
- [x] V T3 `build apk --release --split-per-abi` (9,7/10,3/10,5 MB) e
      `appbundle --release`; `apksigner`/`jarsigner` verificados (CN=GPMON,
      `GP Web Solution`); keystore permanece fora do git.
- [x] V T4 Material de loja em `assets/store/`: capturas 1080×1920, descrições
      PT/EN, política de privacidade PT/EN, classificação IARC/ClassInd e
      `README.md` (`tools/generate_store.py`).
- [x] V T5 `docs/RELEASE_ANDROID.md` atualizado (versão 1.1.0+2, tamanhos,
      versionCode por ABI, marca, material de loja) e sideload/MIUI revisados.
- [x] V F37 concluída (T1–T5).

## F38 — Polimento visual (P1)

- [x] V T1 Arte individual para todas as espécies (frente/costas), ícones de
      itens/insígnias e plataformas de batalha por contexto em
      `tools/generate_assets.py` (`assets/images/battle_platform_*`).
- [x] V T2 Batalha com plataforma ancorada nos pés da criatura, separada do
      fundo; fundo em `BoxFit.cover` e caixas de HP/nível reorganizadas
      (`lib/ui/battle/battle_layout.dart`, `battle_hud.dart`,
      `battle_viewport.dart`, `battle_scene.dart`).
- [x] V T3 `AutoFitText` e `PixelCursor` em HUD/menus (batalha, mochila, PC,
      GPDex, loja, opções, pausa e intro) para nunca cortar nomes nem depender
      do glifo `»`.
- [x] V T4 Regressões `test/battle_scene_bounds_test.dart` e
      `test/name_clipping_test.dart`; goldens de mapas regenerados para a nova
      arte de itens; 619 testes verdes e `flutter analyze` limpo.
- [x] V F38 concluída (T1–T4).
