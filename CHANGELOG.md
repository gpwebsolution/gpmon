# Changelog

Todas as mudanças relevantes do GPMON. O formato segue o
[Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/) e o
[Versionamento Semântico](https://semver.org/lang/pt-BR/).

A versão canônica fica em `pubspec.yaml` (`version: X.Y.Z+build`): `X.Y.Z` vira
o `versionName` e o número após `+` vira o `versionCode` do Android.

## [Não lançado]

### Adicionado

- F38-T1: arte individual para todas as espécies (frente/costas), ícones de
  itens/insígnias e plataformas de batalha por contexto
  (`assets/images/battle_platform_*`), gerados por `tools/generate_assets.py`.
- F38-T3: `AutoFitText` (o texto encolhe só o necessário, sem cortar letras) e
  `PixelCursor` (seta de menu em pixel art, sem depender do glifo `»`) no HUD de
  batalha, mochila, PC, GPDex, loja, opções, pausa e intro.

### Alterado

- F38-T2: batalha desenha a plataforma ancorada nos pés de cada criatura, fora
  do fundo; o fundo usa `BoxFit.cover` (não deforma a paisagem em telas
  largas) e as caixas de HP/nível foram reorganizadas.
- Distribuição: o jogo é **sideload por APK** (uma variante por ABI). Play
  Store, AAB e material de loja saíram da documentação; `docs/RELEASE_ANDROID.md`
  cobre apenas build, assinatura e sideload.

### Técnico

- F38-T4: regressões em `test/battle_scene_bounds_test.dart` (moldura, HUD,
  plataformas e menu dentro da tela em 5 resoluções) e
  `test/name_clipping_test.dart` (nomes longos sem corte); goldens de mapas
  regenerados para a nova arte de itens; 619 testes verdes e `flutter analyze`
  limpo.

## [1.1.0] - 2026-12-10

Build Android: `2`

### Corrigido

- F32-T0: porta animava sozinha (agora só abre no warp), personagem espelhado ao
  andar (poses A/B próprias no atlas), cursor da batalha reconstruindo o overlay
  (seta isolada por `ValueNotifier`/`RepaintBoundary`) e tecla presa ao trocar de
  tela (limpeza de direções/timers + `pointer` id no toque).
- `docs/AUDITORIA_VISUAL.md` com inventário P0/P1/P2 e regressões em
  `test/world_visuals_test.dart`, `test/battle_cursor_test.dart`,
  `test/input_stuck_test.dart` e `test/touch_controls_test.dart`.

### Adicionado

- F37: marca **GPMON** com a logo oficial do autor (`assets/brand/gpmon.png`);
  logo, ícone adaptativo/monochrome, splash, ícones Android e de loja
  regenerados por `tools/generate_brand.py`. O emblema do ícone adaptativo fica
  dentro da zona segura de 66dp para não ser cortado pela máscara do launcher,
  com teste de regressão em `test/android_assets_test.dart`.
- F37: material de loja em `assets/store/` com capturas 1080×1920
  (`tools/generate_store.py`), descrições PT/EN, política de privacidade PT/EN e
  questionário de classificação.
- F36-T4: CI no GitHub Actions com formatação, análise, testes com cobertura,
  portão de cobertura e APK debug como artefato (goldens apenas em Linux).
- F36-T5: portão de cobertura em `tools/check_coverage.dart` (batalha/captura,
  estado/save, armazenamento e scripts) e testes de todos os comandos do
  `ScriptEngine`; save v1→v4 e backup `.bak` cobertos.
- F36-T3: estresse acelerado de 600 encontros (`test/stress_soak_test.dart`)
  sem vazamento de telas, batalhas, vozes de áudio ou loops.
- F36-T2: splash de boot com pré-carga de imagens, sprites do mundo, ícones e
  áudio antes de liberar o jogo (`lib/game/preload.dart`,
  `lib/ui/boot_splash.dart`).
- F36-T1: `RepaintBoundary` no mundo, overlays, HUD, FX e clima; batalha sem
  rebuild total por frame.
- F35: áudio WAV→OGG/Vorbis mono (1,47 MB), pool low-latency, BGM intro/loop,
  foco/pausa de áudio, release enxuto por ABI (<20 MB) e backup desligado.
- F34-T3: golpes de campo Corte/Surf/Força/Flash com `FieldMoves` (equipe +
  flags), Surf liberando água, Bicicleta com passo duplo, Vara pescando com A,
  Corda de Fuga retornando ao centro de cura e Doce Raro subindo
  nível/golpe/evolução pela mochila. HMs ensinam sem serem consumidas; novos
  golpes têm animação própria e itens têm ícones
  (`test/field_moves_test.dart`).
- F34-T1: intro do professor após NOVO JOGO, com três falas, escolha de gênero
  (MENINO/MENINA) e teclado em grade 6×5 (ABC/abc/símbolos, ESPAÇO, APAGAR,
  PÁGINA e OK, limite de 7) para os nomes do jogador e do rival. O gênero
  persiste no save (fallback `boy`) e escolhe o novo sprite `player_f` no mundo
  e no Surf (`test/name_entry_test.dart`, `test/new_game_intro_test.dart`).
- F34-T2: encontros FireRed-like com 12 slots e pesos
  20/20/10/10/10/10/5/5/4/4/1/1 (soma 100), faixas de nível por slot e métodos
  grama/caverna/surf/pesca (`EncounterMethod`; mapas aceitam
  `cave/surf/fishingEncounterId`). Adiciona Repelente, Super Repelente e
  Repelente Máximo (100/200/250 passos) que bloqueiam selvagens abaixo do
  líder, são usados pela mochila e persistem no save
  (`test/encounters_firered_test.dart`).
- F33 UX: mochila por bolsos (ITENS/ESFERAS/MÁQUINAS/CHAVE com esquerda/direita),
  ficha do treinador (nome/ID/tempo/GPDex/insígnias/Hall) e evolução por pedra
  fora da batalha (Braseiro, Folhaço e Marulho reagem a fire/leaf/water stone),
  com cries por linhagem preparados para ramificação
  (`test/pause_bag_card_test.dart`, `test/stone_evolution_test.dart`).
- F33-T7: PP Up (`pp_up`) eleva o PP máximo de um golpe até três vezes, com
  `ppUps` persistido por golpe, PP restaurado até o novo máximo no centro e uso
  pela mochila; evolução por nível ganhou teste de regressão
  (`test/pp_up_test.dart`, `test/evolution_test.dart`).
- F33-T6: cobertura Gen 3 de fuga por velocidade/tentativas e EXP de
  treinador ×1,5 com divisão entre participantes
  (`test/escape_exp_gen3_test.dart`).
- F33-T5: captura Gen 3 com bônus de esfera/status, `b` em 65536 e 4
  checagens (0–3 balanços); Gen 1 preservado (`test/capture_gen3_test.dart`).
- F33-T4: status Gen 3 — burn/poison 1/8, toxic escalonado, sono 2–5,
  congelamento com 20% de descongelar, confusão 2–5 com auto-dano e paralisia
  a 25%; Gen 1 preservado (`test/status_gen3_test.dart`).
- F33-T3: 12 habilidades declarativas em `abilities.json`, hooks Gen 3 no
  `Battle` (pinch, contato, intimidação, levitação, redução de dano, guts e
  absorção) e seis bagas seguradas com cura/status no fim do turno; `heldItem`
  persiste no save v4, a mochila equipa bagas e a ficha mostra habilidade/item
  (`test/abilities_test.dart`).
- F33-T2: dano Gen 3 no `Battle` — `Ruleset` injetável, atributos Gen 3,
  crítico 1/16 (alto 1/4) ×2, roll 85–100%, burn corta físico e categoria
  declarada por golpe (D3), preservando a Gen 1 nos testes
  (`test/battle_gen3_test.dart`).
- F33-T1: base do ruleset Gen 3 — IV 0–31, EV 0–255 (total 510), 25 Naturezas
  (±10%), Sp.Atk/Sp.Def separados e interface `Ruleset` ao lado da Gen 1
  (save v4; saves antigos caem em IV 15/natureza neutra e sem item).
- F32-T7: log de falhas em `crash.log` (append rotativo de 64 KB) ligado a
  `FlutterError.onError`/`runZonedGuarded`, com tela amigável e COPIAR LOG.

### Alterado

- F32-T9: menus com fonte em tamanho inteiro, feedback de pressionado nos
  controles de toque, animação de tile com fase por posição, gutter default no
  empacotador de atlas e ordem estável de atores; goldens regenerados.

### Técnico

- F32-T8: `tools/__pycache__` fora do git, `.gitignore` cobre caches Python e
  `analysis_options` ganhou lints extras (retorno, campos finais, coleções,
  interpolação, `new`/`this`, `super` parâmetros).
- `flutter analyze` limpo e 536 testes verdes.

## [1.0.0] - 2026-12-07

Build Android: `1`

Primeira versão completa e assinada para Android.

### Adicionado

- Exploração em pixel art 160x144 com mapas, NPCs, sinais, portas, grama alta,
  clima e ciclo dia/noite.
- Batalhas por turnos com tipos, status, críticos, captura por Esferas,
  evolução, variante rara (shiny), treinadores, ginásios, Liga, Elite e Campeão.
- GPDex, time, mochila, loja, TMs, PC, itens de cura/status, dinheiro e insígnias.
- Save em 3 slots com migração de formato v1→v2 e tela de título com resumo.
- Áudio original com BGM, SFX, cries e jingles, mixagem e volumes separados.
- Opções e acessibilidade: paletas GBC/GB, remapeamento de teclas, D-Pad,
  contraste alto, fonte grande, redução de flashes, i18n PT/EN e tutorial.
- Controles de toque e teclado com START/SELECT (P/Shift).
- Android com ícone adaptativo, splash, orientação e APK release assinado.

### Técnico

- `flutter analyze` limpo e 333 testes verdes na 1.0.0, incluindo fluxo crítico,
  encontros, input, performance e goldens de HUD/telas.
- Assets de arte, áudio e mapas gerados por scripts em `tools/`.
