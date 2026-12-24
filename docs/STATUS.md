# STATUS — GPMON 2.0 (réplica do Red)

Atualizado em 2026-12-23 · Responsável: DeepSeek (opencode)

**Branch:** `red-replica` · **Baseline:** tag `gpmon-v1.1.0-baseline` (`f07de88`)
**Versão:** `2.0.0+6` · **Suíte:** **1209 testes verdes** (0 skip)
**Estado:** escopo Gen 1 estrito (Red) concluído; QA em aparelho real parcial,
limpeza de código/assets, revisão documental e paridade de experiência Red
concluídas.

## Concluído

- **Dados e regras:** runtime Gen 1-only; 151 espécies, 165 golpes, 83 itens,
  55 máquinas, 47 classes de treinador, 222 mapas, 340 treinadores de mapa,
  58 áreas selvagens, 16 lojas, 322 falas de treinador, 10 trocas, 3 bancas de
  prêmios, 33 mapas de pesca, 145 scripts (145 vínculos, 1002 comandos em 30
  tipos, 1210 entradas de cobertura) e áudio com 293 entradas / 331 OGGs.
- **Fases concluídas:** F40–F52 (com F46 e F48/F49 parciais em eventos de
  história), Fases V4 1–8 (QA real parcial) e V5 1–4; histórico em
  [`PROGRESSO_V3.md`](PROGRESSO_V3.md) e [`CHANGELOG.md`](../CHANGELOG.md).
- **Interface e mundo:** fonte bitmap do Red, batalha clássica, paletas SGB/DMG,
  25 mapas com orçamento de verde, 14 atlas `gen1_<paleta>.png`, título/splash/
  intro/créditos, GPDex, Town Map/VOAR, ficha, caça-níqueis, troca/Cabo Link,
  animações de overworld e de golpe/captura.
- **Limpeza de código/assets e docs (2026-12-23):** removidos 16 ícones de itens
  órfãos, `tools/generate_berries.py`, `lib/game/world/tiles.dart`, getters e
  constantes sem referências, `PaletteService.mapToGb()` e entradas correlatas
  em `tools/generate_assets.py`; preservados assets dinâmicos e helpers usados
  por testes/overrides. Documentos históricos (`PROGRESSO_V3`, `ARTE`,
  `CHANGELOG`, `QA_DEVICE`) foram condensados sem perder decisões nem
  checklists. Escopo atual: **518 arquivos**, strings **593/593**.
- **Paridade de experiência Red (2026-12-23):** faixa temporária de 2 s com o
  nome da área no canto superior esquerdo, START também confirma no título,
  SELECT troca páginas nos nomes e START leva o cursor para OK.
- **Modo VERDE (A7/B6, 2026-12-23):** removido o filtro global aproximado
  `PaletteService.gbFilter()`; UI, sprites, mundo e FX resolvem os quatro tons
  exatos de `GbTones` sem recolorir PNGs DMG além dos tons originais. O
  resolvedor cobre cores de widgets/textos, `PaletteImage`/`ModeImage`,
  `FxAtlas`, caches duais SGB/GB do mundo e filtros de FX (inverter/escurecer/
  tonalizar) via matriz afim exata.
- **Mapas sincronizados (2026-12-23):** 24 mapas regenerados do `pokered` com
  `--ptbr /tmp/pokeazul-ptbr`; paridade byte a byte de 223 arquivos + atlas e
  manifesto OK.
- **Release local:** APKs release assinados por ABI recompilados após A7/B6 em
  `build/app/outputs/flutter-apk/` — arm64-v8a 22.678.670 bytes, armeabi-v7a
  22.177.958 bytes e x86_64 22.859.770 bytes.
- **QA:** parcial em Xiaomi Android 13 real e emulador Android 15; release
  x86_64 instalado limpo no emulador Android 15 com título/ajustes COR e GB
  conferidos (`fase7_release_emulador_*.png`), cold start 2,911 s e logcat
  limpo no smoke; evidências e checklist em [`QA_DEVICE.md`](QA_DEVICE.md).

## O que falta

1. **QA em aparelho Android real:** completar o checklist de
   [`QA_DEVICE.md`](QA_DEVICE.md) — 12 mapas, telas COR/VERDE, slots 2/3,
   campanha inicial, batalha completa, pause/resume, notch/botão Voltar,
   acessibilidade, estresse, FPS/memória de release e sideload do release.
2. **Release por ABI:** faltam sideload e medição/validação em aparelho real;
   os APKs assinados já foram gerados localmente.
3. **Escopo de assets:** confirmar a intenção de “sem nada da Nintendo” frente
   ao uso atual de dados/arte/música derivados de `pret/pokered`
   (ver [`FONTES.md`](FONTES.md) e D13 em [`DECISOES.md`](DECISOES.md)).

## Última validação (2026-12-23)

- `dart format .` — limpo.
- `flutter analyze` — 0 issues.
- `flutter test --concurrency=1` — **1209 testes verdes** (0 skip).
- `flutter test --coverage --concurrency=1` + `dart run tools/check_coverage.dart`
  — 1209 testes verdes; `battle.dart` 94,7%, `models.dart` 91,6%,
  `data/models.dart` 89,3%, `save_storage.dart` 90,8% e
  `script_engine.dart` 94,7% (todos acima do mínimo).
- `python3 tools/audit_scope.py` — 518 arquivos, 593/593 strings, 0 falhas.
- `python3 tools/build_maps_from_pokered.py --pokered /tmp/pokered
  --ptbr /tmp/pokeazul-ptbr --check` — 223 arquivos, atlas e manifesto OK.
- `python3 tools/audit_script_parity.py --pokered /tmp/pokered` — 145 scripts,
  145 vínculos, 1002 comandos, 0 divergências.
- `python3 tools/audit_script_coverage.py --pokered /tmp/pokered --check` —
  1210 entradas, 0 ausentes.
- `python3 tools/audit_hardcoded_strings.py` — 883 literais PT, 438 fallbacks
  localizados, 237 técnicos, 208 na baseline, 0 novos, 0 termos v1.
- `audit_npc_text.py` (222 mapas, 814 NPCs, 201 placas),
  `audit_progress_gates.py` (222 mapas, 800 warps), `audit_green.py` (25 mapas,
  43 telas COR, 543 assets), `audit_obtainable.py` (151/151),
  `audit_unsafe_index.py` (283 achados: 187 seguros, 96 aceitos, 0 pendentes).
- `flutter build apk --debug` — OK; `flutter build apk --release
  --split-per-abi --obfuscate --split-debug-info=build/symbols` — 3 APKs
  recompilados (22,2/22,7/22,9 MB); x86_64 instalado limpo no emulador Android
  15 e smoke COR/GB OK.
- `check_assets.py` — 0 erros, 13 avisos legados de duplicados intencionais;
  `check_audio.py --pokered /tmp/pokered` — 293 entradas, 331 OGGs, OK;
  `verify_parity.py --pokered /tmp/pokered` e
  `audit_world_parity.py --pokered /tmp/pokered` — OK (222 mapas, 814 NPCs,
  104 itens, 201 placas, 800 warps, 94860 tiles).
- `flutter build apk --release --split-per-abi --obfuscate
  --split-debug-info=build/symbols` — 3 APKs gerados (22,2/22,7/22,9 MB).

## Comandos principais

```bash
flutter pub get
dart format .
flutter analyze
flutter test --concurrency=1
python3 tools/audit_scope.py
python3 tools/audit_npc_text.py
python3 tools/audit_progress_gates.py
python3 tools/audit_green.py
python3 tools/audit_obtainable.py
python3 tools/audit_unsafe_index.py
python3 tools/check_assets.py
python3 tools/check_audio.py --pokered /tmp/pokered
python3 tools/verify_parity.py --pokered /tmp/pokered
python3 tools/audit_world_parity.py --pokered /tmp/pokered
python3 tools/audit_script_parity.py --pokered /tmp/pokered
python3 tools/audit_script_coverage.py --pokered /tmp/pokered --check
```

Documentação de referência: [`ROADMAP.md`](ROADMAP.md),
[`REGRAS_GEN1.md`](REGRAS_GEN1.md), [`DADOS.md`](DADOS.md),
[`ARTE.md`](ARTE.md), [`AUDIO.md`](AUDIO.md),
[`DECISOES.md`](DECISOES.md), [`PENDENCIAS.md`](PENDENCIAS.md),
[`TESTES.md`](TESTES.md), [`QA_DEVICE.md`](QA_DEVICE.md) e
[`RELEASE_ANDROID.md`](RELEASE_ANDROID.md).
