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
- [ ] F31-T2 Quebrar `battle_overlay.dart` (<400 linhas cada): `battle_scene`,
      `battle_hud`, `battle_menu`, `battle_dialogue`, `battle_bag`,
      `battle_team`, `battle_effects`; `BattleLayout` no lugar de magic numbers.
- [ ] F31-T3 Quadro lógico adaptativo: largura 160, altura 144–224 conforme
      proporção; arena no topo, diálogo/menu embaixo em largura total; fundos
      tall/wide gerados (sem cover cortando).
- [ ] F31-T4 Texto/HUD fiéis: HP verde/amarelo/vermelho, HP animado, EXP, nível,
      status, nome truncado, seta piscante, velocidade de texto.
- [ ] F31-T5 HUD na fonte bitmap com escala inteira (evitar borrão).
- [ ] F31-T6 VS/intro/captura/evolução/vitória também em 3 tamanhos.
- [ ] V (batalha coerente em qualquer aparelho; goldens aprovados).

## F32 — Matriz visual + Android UX (P0/P1)

- [ ] F32-T1 Matriz de telas (título, novo jogo, pausa, mochila, time, GPDex,
      loja, PC, diálogo, opções, tutorial, ending) × 3 tamanhos × textScale
      1.0/1.5 × PT/EN; corrigir overflow/exceções.
- [ ] F32-T2 SafeArea/notch: respeitar `viewPadding`; cutout `shortEdges`; botões
      fora da barra de gestos.
- [ ] F32-T3 Botão Voltar (PopScope): jogo → pausa/B; título → confirmar saída.
- [ ] F32-T4 Autosave em `paused`/`detached` (fora de batalha/cutscene), `.bak`
      atômico; oferecer CONTINUAR ao reabrir.
- [ ] F32-T5 D-Pad deslizante: uma região com `onPointerMove`, ângulo + zona
      morta, diagonal→eixo dominante, multitoque A/B; tamanho/posição opcionais.
- [ ] F32-T6 Haptics leve em A/B/D-Pad/colisão/captura; opção VIBRAÇÃO.
- [ ] F32-T7 Erros: `FlutterError.onError` + `runZonedGuarded` → `crash.log`;
      tela amigável com "copiar log".
- [ ] F32-T8 Higiene: remover `tools/__pycache__`, `.gitignore` (`__pycache__/`,
      `*.pyc`), format limpo, `analysis_options` mais estrito.
- [ ] V.

## F33 — Fidelidade FireRed (mecânicas) (P1)

D1 (registrar em DECISOES): padrão **B** — Ruleset Gen 3 ao lado do Gen 1.

- [ ] T1 Stats: IV 0–31, EV 0–255 (total 510), Natureza ±10%, fórmula Gen 3,
      Sp.Atk/Sp.Def separados.
- [ ] T2 Dano Gen 3: nível×2/5+2, STAB 1,5, roll 85–100%, crítico 1/16 ×2, burn
      corta físico, classe física/especial pelo tipo (D3).
- [ ] T3 Habilidades (~12 simples) e itens seguráveis básicos (bagas).
- [ ] T4 Status: sono 2–5, paralisia 25%, burn/poison 1/8, freeze 20%, confusão
      2–5, toxic escalonado.
- [ ] T5 Captura Gen 3: fórmula com bônus de bola/status, 4 checagens, 0–3
      balanços.
- [ ] T6 Fuga por velocidade/tentativas; EXP ao trocar (opcional); EXP treinador
      ×1,5.
- [ ] T7 Evolução, aprender golpes (esquecer com confirmação), PP Up, berries,
      PC por caixas.
- [ ] T8 (opcional D1=B) modo 240×160.
- [ ] UX: caixa estilo FireRed, cursor ▶, bolsa em bolsos, time com HP em barra,
      ficha do treinador, Dex com número/tipo/altura/peso.
- [ ] V.

## F34 — Conteúdo e progressão (P1/P2)

- [ ] T1 Nome do jogador/rival (teclado em grade) + intro do professor
      (gênero/sprite).
- [ ] T2 Encontros FireRed-like: 12 slots 20/20/10/10/10/10/5/5/4/4/1/1, faixas
      de nível, grama/caverna/surf/pesca, taxa por mapa, Repelente.
- [ ] T3 Golpes de campo: Corte, Surf, Força, Flash; Bicicleta, Vara, Corda de
      Fuga, Doce Raro.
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
