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
  `python3 tools/check_assets.py` → atualizar docs → commitar.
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
  `cd00243`; Fase 4 `9c0e428`; Fase 5 no commit imediatamente seguinte a este
  handoff (ver `git log --oneline`).
- **Qualidade:** **1001 testes verdes**, `flutter analyze` sem issues,
  `dart format .` limpo, `check_assets.py` **0 erros / 42 avisos** (avisos são
  arte legada/duplicados intencionais já documentados);
  `verify_parity.py --pokered /tmp/pokered` OK.
- **APK:** `build/app/outputs/flutter-apk/app-release.apk` universal release
  **37,7 MB** (36 MB no `ls`), regerado em 2026-12-17 20:48 após a Fase 5
  substituindo o anterior. SHA-256
  `ead8ca6746201630f7b7aa4f9777b9eab553515199ae06f7734f2f595ee15e2a`.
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

## O que ainda precisa fazer (Fases 6–9)

> A lista abaixo é o roteiro de continuação baseado no prompt de auditoria
> desta sessão (que não foi salvo literalmente; este resumo preserva suas
> regras e pendências). Confirmar detalhes ao retomar, se necessário.

1. **Fase 6 — som:** conferir 151 gritos, músicas e 94 SFX fiéis, orçamento
   de áudio (≤12 MB), sem clipping/estouro de vozes.
2. **Fase 7 — sincronização/consistência:** revisar save v6/checksum,
   assets/manifestos, mapa→música, estado de opções e eventuais divergências
   entre runtime, dados e docs.
3. **Fase 8 — QA em aparelho/release:** checklist Android real (MIUI/Xiaomi),
   estresse ≥600 encontros, 3 saves, pause/resume, rotação, botão Voltar,
   notch, pouca memória, crash.log vazio; desempenho 60 fps; acessibilidade
   1.5×; decidir se o APK final será universal ou split-per-ABI; medir tamanho
   por ABI e atualizar `RELEASE_ANDROID.md`.
4. **Fase 9 — documentação:** refazer docs em PT-BR sem duplicados,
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
python3 tools/verify_parity.py --pokered /tmp/pokered
```
