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
- [x] V F31-T3 Quadro lógico adaptativo: largura 160, altura 144–224 conforme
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
- [ ] V.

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
- [ ] T4 Expansão em fatias: 50→100 espécies, 80→130 golpes, 12→60 treinadores,
      22→~45 mapas, itens escondidos, NPCs, missões, Loja da Liga, Centro de Troca.
- [ ] T5 Revanche de líderes, Hall da Fama, área pós-jogo.
- [ ] T6 Balanceamento: curva de nível, preços, EXP; simulação de campanha.
- [ ] T7 Pendências: SFX moeda/item, jingles de insígnia/item-chave, animação de
      uso/cura, BGM (camadas/noite), título NOVO/CONTINUAR/OPÇÕES, apagar slot
      com confirmação dupla, resumo na pausa.
- [ ] V.

## F35 — Áudio e peso do APK (P1)

- [ ] T1 Converter 148 WAV (7 MB) para OGG/AAC, normalizar loudness; áudio
      ≤1,5 MB; atualizar manifesto e `audio_contract_test`.
- [ ] T2 SFX em `AudioPool` low-latency; BGM única com crossfade; foco de áudio
      e pausa ao minimizar.
- [ ] T3 Release enxuto: `--split-per-abi --obfuscate --split-debug-info`;
      minify/shrink; minSdk/targetSdk atuais; APK/ABI <20 MB.
- [ ] T4 `allowBackup` decidido/documentado; orientação/redimensionamento.
- [ ] V.

## F36 — Performance, QA e CI (P1)

- [ ] T1 60 fps em aparelho médio; `RepaintBoundary` em mundo/HUD/overlays/FX;
      batalha sem rebuild total por frame.
- [ ] T2 Pré-carregar imagens/atlas/áudio na splash; abertura <3 s.
- [ ] T3 Estresse: 30 min de encontros sem vazamento de memória/áudio.
- [ ] T4 CI: format + analyze + test + APK debug + artefato; goldens só Linux;
      cache do Flutter.
- [ ] T5 Cobertura mínima em battle/captura/save/script + migração de save.
- [ ] T6 Checklist em aparelho real (`docs/QA_DEVICE.md`).
- [ ] V.

## F37 — Release (P0 no fim)

- [ ] T1 Bump 1.1.0+2 (pubspec + CHANGELOG; `version_test` verde).
- [ ] T2 Logo/ícone/bola próprios, sem semelhança com marca registrada.
- [ ] T3 `build apk --release --split-per-abi` + `appbundle --release`; verificar
      assinatura; backup do keystore fora do repo.
- [ ] T4 Material de loja em `assets/store/`: capturas, descrição PT/EN, política
      de privacidade, classificação.
- [ ] T5 `docs/RELEASE_ANDROID.md` atualizado + sideload (MIUI).
- [ ] V.
