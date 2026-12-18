# RETOMADA — Auditoria de limpeza em 9 fases (GPMON)

> Documento de handoff criado em **2026-12-17** para continuar em outra
> conversa. O prompt original do projeto V3 está preservado em
> [`PROMPT_GPMON_V3.md`](PROMPT_GPMON_V3.md); o estado detalhado do projeto
> está em [`STATUS.md`](STATUS.md) e [`PROGRESSO_V3.md`](PROGRESSO_V3.md).
> Este arquivo resume o prompt de auditoria/limpeza, o que foi feito e o que
> ainda falta.

## Regras da auditoria (resumo operacional)

- Repositório: `/home/gpweb/Documentos/github/gpmon`, branch **`red-replica`**.
- Uma fase por vez, um commit por fase; ao fim de cada fase:
  `dart format .` → `flutter analyze` → `flutter test --concurrency=1` →
  `python3 tools/check_assets.py` → `python3 tools/check_audio.py --pokered
  /tmp/pokered` → atualizar docs → commitar.
- Nunca editar manualmente PNG/OGG/JSON gerados: alterar scripts em `tools/`
  e regenerar. Nunca apagar testes: atualizar. Logo GPMON intocável fora de
  `tools/generate_brand.py`.
- Antes de remover arquivo, provar ausência de uso com grep em `lib/`, `test/`,
  `tools/`, `assets/data/`, `assets/maps/`, `assets/scripts/`,
  `pubspec.yaml`, `android/`, incluindo caminhos dinâmicos.
- Preservar a migração Gen 1 e o funcionamento do jogo; não deixar fase
  quebrada. Assets de terceiros derivados do pokered permanecem versionados
  no repo privado (D13); APK só por sideload.
- Exceções conscientes de duplicidade (sprites Gen 1 compartilhados, retratos
  gêmeos do Red, criaturas v1 legadas) ficam documentadas na allowlist de
  `tools/check_assets.py`.
- Ambiente: `/tmp/pokered` contém o disassembly usado pelos importadores;
  Java 17 em `JAVA_HOME=/home/gpweb/.jdks/jdk-17.0.21.1+2`.

## Estado atual (fim da sessão 2026-12-17)

- **Commits da auditoria:** Fase 1 `2ab4de1`; Fase 2 `afc95ea`; Fase 3
  `cd00243`; Fase 4 `9c0e428`; Fase 5 `7cef372`; Fase 6 `176b9db`;
  Fase 7 no commit imediatamente seguinte a este handoff (ver
  `git log --oneline`).
- **Qualidade:** **1030 testes verdes**, `flutter analyze` sem issues,
  `dart format .` limpo, `check_assets.py` **0 erros / 28 avisos** (somente
  duplicados legados intencionais já documentados);
  `check_audio.py --pokered /tmp/pokered` OK (443 OGGs, 11,73 MB, pico 0,900);
  `verify_parity.py --pokered /tmp/pokered` OK.
- **APK:** `build/app/outputs/flutter-apk/app-release.apk` universal release
  **37,7 MB** (37.696.271 bytes), regerado em 2026-12-17 21:38 após a Fase 7
  substituindo o anterior; não regerado na Fase C. SHA-256
  `27c514ff00d5cbd45c1080c396a0122efb81ce3e47dd2d38db7600a580eadc6e`.
  Assinado em debug para sideload (sem `android/key.properties`).
- **Baseline de tamanho do APK:** ainda não registrado formalmente; APK
  anterior à auditoria estava em ~36,4 MB (universal). Medir antes/depois se
  necessário para o relatório final.

### Fase 1 — concluída (`2ab4de1`)

- `assets/store/` → `store/` e `assets/brand/` → `brand/`.
- Remoção de assets duplicados sem referência; allowlist e relatório em
  `tools/check_assets.py`; CI com Pillow + auditoria de assets.
- Ícones TM/HM únicos; golden `cave1_deep`.

### Fase 2 — concluída (`afc95ea`)

- Paleta canônica Python em `tools/palette.py` (`DMG`, `PALETTES`,
  `PALETTE_GROUPS`, `DEFAULT_PALETTE`, `palette_for`) importada por
  `build_maps_from_pokered.py`, `colorize_gen1_tileset.py` e
  `import_assets.py`; `GbTones` em `lib/ui/fx/palette.dart` espelha
  `#9BBC0F/#8BAC0F/#306230/#0F380F`.
- Definições antigas de paleta removidas de `build_maps_from_pokered.py`.
- `dayNight`/`weather` agora opt-in (`false` por padrão); helpers
  `dayNightOptionEnabled`/`weatherOptionEnabled`, getters/toggles
  `dayNightEnabled`/`dynamicWeatherEnabled` no controller; mundo, encontros,
  clima, batalha e saves respeitam as flags; UI ACESSO com 7 linhas
  (DIA/NOITE e CLIMA) e strings PT/EN.
- Água com máscara de vizinhança 8 direções (bits N, NE, E, SE, S, SW, W, NW):
  `coast_mask_tile`/`gen_water_coast` em `tools/generate_battle_fx.py`,
  `assets/images/tilesets/water_coast.png` (256 tiles 16×16),
  `RenderCache.coastMasks/coastMask`, overlay animado `world_water` em
  `world_game.dart`.
- 18 goldens de mapas regenerados; testes de render/day-cycle; 990 testes
  verdes ao final da fase.

### Fase 3 — concluída (sprites nativos de NPC)

- Fonte `/tmp/pokered/gfx/sprites/`: 67 PNGs Red — 40 de 16×96 (6 quadros),
  18 de 16×48 (3 quadros), 9 de 16×16 (1 quadro). Mapa de tons: 255 fundo
  transparente, 0 contorno, 85 sombra, 170 claro.
- `tools/import_assets.py`: `CHARS_DIR`, `SPRITE_COLORS`,
  `native_world_sprite`, `import_world_sprites`; gera sheets RGBA 16×128
  (8 quadros: down idle/walk, up idle/walk, left, right) em
  `assets/images/chars/gen1/` + `manifest.json` para os 67 NPCs.
  `import_world_sprites` é chamado no fluxo `--pokered` do script.
- `pubspec.yaml`: declara `assets/images/chars/gen1/`.
- `lib/game/world_game.dart`: `originalSpriteSlug` (`SPRITE_GHOST` →
  `monster`), `npcSprite` resolve Gen 1 via `Data.isGen1` e
  `NpcDef.originalSprite` (exceto estáticos/boulder), carrega o manifest em
  `onLoad` e sobrepõe `_sprites`; render de NPC Gen 1 ignora `FxAtlas`.
- Teste novo: `test/gen1_npc_sprites_test.dart` (67 sprites e resolução de
  todos os NPCs Gen 1).
- Goldens de mapas v1 não mudaram (usam `Data.isGen1 == false`).
- Verificação final: **992 testes verdes**, analyze limpo, check_assets 0
  erros, APK release universal regerado.

### Fase 4 — concluída (151 Pokémon reais)

- Auditoria independente contra o `pret/pokered` das 151 espécies: stats,
  tipos, catch rate, EXP base, curva de crescimento, evoluções (52 por nível,
  16 por pedra em 5 pedras, 4 por troca), learnsets, TMs/HMs, e Pokédex
  (categoria, altura, peso e 2 páginas de texto) sem divergências.
- Sprites: 151 frentes 56×56, 151 costas 32×32 (exibidas em 64×64) e 151
  ícones 16×16 cruzados com `assets/data/gen1/species.json` e o manifesto;
  tamanho da arena travado em `test/battle_layout_test.dart` (56/64).
- `test/gen1_species_audit_test.dart` (2 testes) fixa as âncoras de dados
  (distribuição de crescimento/métodos/pedras, limites de stats e espécies
  conhecidas como Mewtwo, Snorlax, Magikarp, Eevee e as 4 evoluções por troca).
- Removido o resíduo v1 órfão `assets/data/abilities.json`. Criaturas, mapas e
  scripts v1 seguem versionados porque `Data.load()` legado e 48 testes v1
  ainda dependem deles; a aposentadoria da v1 fica para a Fase 9.
- Verificação final: **995 testes verdes**, analyze limpo, `check_assets.py` 0
  erros, `verify_parity.py --pokered /tmp/pokered` OK.

### Fase 5 — concluída (animações de golpe e captura)

- Os 165 golpes compilam com estímulo visual (`sprites` ou `atoms`) para
  jogador e inimigo; `_attackFx` passou a usar `Gen1AnimFrame.hasVisuals`, então
  golpes só de efeito de tela (`CONFUSION`, `LEER`, `AGILITY` etc.) seguem o
  caminho fiel do Red em vez do fallback declarativo.
- Teste de contrato cobre os 38 `SE_*` suportados no compilador (os 33 do JSON
  mais efeitos extras), validando duração e átomos; `SE_WAVY_SCREEN` segue com
  255 quadros.
- `reduceFlashes` unificado: `reducedFlashCap = 0.18` em
  `lib/game/options.dart`, `FxLayerController.limitFlash` aplicado ao flash dos
  sprites (`_creatureSprite`), `_FlashEffect` usando o mesmo cap e
  `EncounterTransition.flashColor(..., reduced: true)` usado por
  `world_game._drawEncounterFlash` (`ctrl.reduceFlashes`). Inversão de tela já
  era removida.
- Captura fiel: `shake(0, false)` reproduz só `TOSS_ANIM` + `POOF_ANIM` (sem
  `HIDEPIC`/`SHOWPIC`); `ballBreak` só toca `POOF_ANIM` + `SHOWPIC_ANIM` quando
  o mon estava escondido (`_enemyFxHidden`); `sfx_ball_throw` e
  `sfx_ball_break` duplicados saíram do caminho fiel e o bloqueio de treinador
  usa `sfx_faint_thud`; estouros de sucesso usam `_captureBallPos` no modo fiel.
- `_gen1AttackFx` verifica `mounted` entre quadros (evita usar `FxLayer`
  descartado). Testes novos: `accessibility_test` (cap de flash),
  `encounter_transition_test` (flash reduzido) e `gen1_battle_anims_test`
  (golpe só de efeito de tela, captura fiel com 0 e 1 balanço, contrato dos
  `SE_*`).
- Verificação final: **1001 testes verdes**, analyze limpo, `check_assets.py` 0
  erros, `verify_parity.py --pokered /tmp/pokered` OK; APK release regerado.

### Fase 6 — concluída (som fiel, sem clipping ou estouro de vozes)

- Auditoria contra `/tmp/pokered`: 151 gritos Gen 1 com duração calculada da
  `CryData` batendo com o manifesto e scripts presentes; 46 músicas cobrindo
  exatamente `audio/music/*.asm`; 94 SFX mapeados para símbolos presentes em
  `sfxheaders*.asm` (mais os 4 jingles SFX e os 3 jingles de música). Chave
  duplicada `sfx_move` removida de `tools/render_sfx.py`.
- Clipping corrigido na origem: `gb_sound.encode_ogg` codifica, mede o pico
  decodificado em float e reencoda com ganho menor até ≤ 0,90; adotado pelos
  quatro geradores. 443 OGGs regerados; 32 arquivos acima de 0,95 (pico 1,50)
  eliminados, pico máximo 0,900, pacote 11.732.254 bytes (11,73 MB, teto 12).
- Novo `tools/check_audio.py`: valida manifesto/órfãos/contagens/orçamento,
  sample rate/canais/picos via ffmpeg/ffprobe e, com `--pokered`, mapas de SFX,
  músicas e gritos; adicionado ao CI (instala ffmpeg se faltar).
- Runtime: `AudioService.playBgm` e retomada de jingle usam `entry.loop`
  (one-shot não loopa); token de geração por voz evita vazamento da voz 7 e
  conclusão atrasada de voz roubada liberando o som novo.
  `AudioplayersBackend` também usa token por voz (a voz roubada não descarta
  mais o SFX novo) e o Future de loops só conclui em `stopSfx`. Três testes
  novos em `audio_service_test.dart`; suíte em **1004 verdes**.
- Verificação final: **1004 testes verdes**, analyze limpo, `check_assets.py` 0
  erros, `check_audio.py --pokered` OK, `verify_parity.py --pokered` OK; APK
  release regerado.

### Fase 7 — concluída (consistência de save, opções, mapa→música e docs)

- Save v6: `_decodeState` confere a versão antes do checksum (v≤5 continuam
  registrando `lastDiscardedSaveVersion`), rejeita versão futura e exige
  envelope `state` + checksum FNV-1a; estado solto ou sem checksum é rejeitado.
- Opções: `options.dart` centraliza `defaultGameOptions()`,
  `normalizeOptions()`, `optionString()` e `normalizeVolume()`;
  `GameState._fresh`/`fromJson` compartilham os defaults completos (inclui
  acessibilidade, idioma, D-pad e ambiente); volumes ficam em 0..1 e valores de
  tipo inválido caem no fallback sem crash no controller, preservando opções
  desconhecidas.
- Mapa→música: 248 entradas de `songs.asm` e zero mapas sem entrada; 222 mapas
  usam 24 BGM, todas no manifesto de 404 entradas. Novo teste de contrato em
  `test/gen1_maps_test.dart`.
- Docs sincronizados: D4 (COR/GBC padrão; VERDE/GB), D5 (save v6; v≤5
  descartados), `ARTE.md`, `PENDENCIAS.md` D-03 e status/handoff.
- Verificação final: **1008 testes verdes**, analyze/format limpos,
  `check_assets.py` 0 erros/42 avisos, `check_audio.py --pokered` OK,
  `verify_parity.py --pokered` OK; APK release regerado (37.696.271 bytes,
  SHA-256 `27c514ff…`).

## O que ainda precisa fazer (Fases 8–9)

> A lista abaixo é o roteiro de continuação baseado no prompt de auditoria
> desta sessão (que não foi salvo literalmente; este resumo preserva suas
> regras e pendências). Confirmar detalhes ao retomar, se necessário.

1. **Fase 8 — QA em aparelho/release:** checklist Android real (MIUI/Xiaomi),
   estresse ≥600 encontros, 3 saves, pause/resume, rotação, botão Voltar,
   notch, pouca memória, crash.log vazio; desempenho 60 fps; acessibilidade
   1.5×; decidir se o APK final será universal ou split-per-ABI; medir tamanho
   por ABI e atualizar `RELEASE_ANDROID.md`.
2. **Fase 9 — documentação:** refazer docs em PT-BR sem duplicados,
   atualizar README, STATUS, ROADMAP, DECISOES, FONTES, CHANGELOG, versão
   `2.0.0+3` sincronizada (pubspec/CHANGELOG/Gradle, teste de versão),
   registrar remoções e fechar relatório das 9 fases.

## Próximo comando ao retomar

```bash
cd /home/gpweb/Documentos/github/gpmon
git status --short --branch
git log --oneline -5
dart format . && flutter analyze && flutter test --concurrency=1
python3 tools/check_assets.py
python3 tools/check_audio.py --pokered /tmp/pokered
python3 tools/verify_parity.py --pokered /tmp/pokered
```


## PROMPT V2 — Fase A concluída (2026-12-17)

- `tools/generate_palettes.py`: paletas SGB reais de `data/sgb/sgb_palettes.asm`
  + `MonsterPalettes` (151 espécies) com overrides `custom` para Eevee, Jynx e
  Mewtwo, paleta shiny derivada e validação de luminância decrescente; 47
  paletas manuais de treinador em `trainer_colors.json` (o Red não tem tabela
  por treinador).
- Runtime: `Species.palette/shinyPalette`, `TrainerDef.palette`,
  `PaletteImageCache`/`PaletteImage` (recolorização exata 4 tons com cache
  `asset+paleta`) e `PaletteModeScope`; no modo GB o PNG DMG é preservado.
  Cobertura: batalha, troca/captura, evolução, GPDex, time, resumo, PC, Hall
  da Fama, retratos de treinador e VS.
- Evidências: `docs/evidencia/paleta_antes_depois.png` e uma por espécie
  (Bulbasaur, Charmander, Squirtle, Pikachu, Gengar, Gyarados); galerias
  `docs/galeria/paletas_pokemon.png` e `paletas_treinadores.png`.
- 8 testes novos em `test/palette_species_test.dart`; suíte em **1016
  verdes**; analyze/format limpos, `check_assets.py` 0 erros/42 avisos, `check_audio.py --pokered` e `verify_parity.py --pokered` OK. Próxima fase: **B** (classificação semântica de tiles, colorização
  do mundo e galeria de mapas).

### Fase B — concluída

- 869 tiles classificados em 31 classes semânticas, atlas com 122 cores, 25 mapas em `docs/galeria/mapas_*.png`, 3 testes novos; suíte em **1019 verdes**.

### Fase C — concluída (2026-12-17)

- Itens 16×16 (Poké/Great/Ultra/Master/Safari e medicina/repéis/pedras) e
  `title_bg.png` regenerados; HUD/HP/status/partículas/`world_anim` (sombra em
  dithering) e esferas de golpe (`sphere_poke/safari/ultra/master/drop/ember/
  gale/leaf/volt`, 8×8 + ícones 16×16) regenerados com `fx_atlas.json`.
- UI/título/GPDex: Pokébolas e HUD coloridos no modo COR, `TypeBadge` nos
  tipos da ficha/time/resumo, Pikachu (dex 25) em destaque no título Gen 1;
  modo VERDE preserva o PNG DMG.
- `check_assets.py` sem allowlist de alpha parcial: 0 erros, 28 avisos de
  duplicados intencionais. Dívida A7/B6 registrada em `DECISOES.md`/
  `PENDENCIAS.md`: `PaletteService.gbFilter()` ainda usa filtro aproximado.
- Evidências `docs/evidencia/fase_c_*_antes_depois.png` e
  `docs/galeria/fase_c_ui.png` via `tools/render_phase_c_evidence.py`; testes
  novos/ampliados `golden_ui_c_test`, `phase_c_assets_test`,
  `title_featured_test`, `dex_overlay_test`, `fx_atlas_test`; goldens de UI,
  batalha e 6 mapas atualizados.
- Verificação final: **1030 testes verdes**, analyze/format limpos,
  `check_assets.py` 0 erros/28 avisos, `check_audio.py --pokered` e
  `verify_parity.py --pokered` OK. APK universal permanece o da Fase 7
  (37,7 MB; não regerado nesta fase). Próxima fase: **D** (aposentadoria da v1).
