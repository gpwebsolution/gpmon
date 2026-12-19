# STATUS — GPMON 2.0 (réplica do Red)

Atualizado em 2026-12-19 · Responsável: DeepSeek (opencode)

**Branch:** `red-replica` · **Baseline:** tag `gpmon-v1.1.0-baseline` (`f07de88`)
**Versão:** `2.0.0+5` · **Suíte:** **1008 testes verdes**
**Estado:** Fases V4 1–6 concluídas e commitadas; Fase 7 (QA em aparelho real)
bloqueada por ausência de dispositivo Android, com QA parcial em emulador
Android 15 registrado em [`QA_DEVICE.md`](QA_DEVICE.md); Fase 8
(documentação/versão) concluída localmente.

## Fases V4 no `red-replica`

| Fase | Estado | Commit / evidência |
|---|---|---|
| 1 — Modo Teste opt-in | Concluída | `12f3d28`; `docs/evidencia/fase1_modo_teste.png` |
| 2 — Raridade, GPDex, ONDE ENCONTRAR e brilhantes opt-in | Concluída | `824af74`; `docs/galeria/fase2_raros.png` |
| 3 — Paletas SGB por mapa e orçamento de verde | Concluída | `83e62b9`; `docs/evidencia/verde_antes_depois.md` |
| 4 — Batalha clássica sem verde e HUD neutro | Concluída | `bc0c5d0`; `docs/evidencia/fase4_batalha.md` |
| 5 — Paletas SGB do Red/Blue, jogador e NPCs | Concluída | `ca40183`; `docs/evidencia/fase5_v4.md` |
| 6 — Auditoria `audit_green.py` e paletas DMG | Concluída | `488e071`; `docs/evidencia/fase6_v4.md` |
| 7 — QA em aparelho real | Pendente (parcial em emulador) | `f11479f`, `32ce976`; [`QA_DEVICE.md`](QA_DEVICE.md) |
| 8 — Documentação e versão | Concluída | este commit; [`CHANGELOG.md`](../CHANGELOG.md) |

## O que está entregue

- **Dados e regras:** runtime Gen 1-only; 151 espécies, 165 golpes, 83 itens,
  55 máquinas, 47 classes de treinador, 222 mapas, 58 áreas selvagens Red/Blue,
  322 falas, 38 scripts de efeito e áudio sintetizado (295 entradas / 334 OGGs).
- **Arte e cor:** sprites DMG originais preservados no modo VERDE; no modo COR
  são recoloridos por paletas de espécie/treinador/UI/SGB. A Fase 6 audita 558
  PNGs DMG-only (557 recoloridos em runtime; `gen1_dmg.png` é exceção estática).
- **Mapas:** 25 mapas principais dentro de `green_budget.json`; 14 atlas
  `gen1_<paleta>.png`, `map_palettes.json` e cenário clássico de batalha.
- **UI:** título, splash, intro, créditos, GPDex com ONDE ENCONTRAR, ficha do
  treinador, mapa de VOAR, caça-níqueis, troca/Cabo Link e sprites nativos do
  jogador estão integrados.
- **Qualidade:** `tools/audit_green.py` roda no CI e gera
  [`evidencia/audit_green.md`](evidencia/audit_green.md); `audit_obtainable.py`
  comprova 151/151; `check_assets.py`, `check_audio.py` e `verify_parity.py`
  passam.

## Verificação executada (2026-12-19)

- `dart format .` — limpo.
- `flutter analyze` — 0 issues.
- `flutter test --concurrency=1` — **1008 testes verdes**.
- `python3 tools/audit_green.py` — 25 mapas, 36 telas/goldens COR e 558 assets
  DMG-only classificados, sem falhas.
- `python3 tools/audit_obtainable.py` — 151/151 com rota, 0 sem rota.
- `python3 tools/check_assets.py` — 0 erros; 13 avisos de duplicados
  intencionais.
- `python3 tools/check_audio.py --pokered /tmp/pokered` — 295 entradas, 334
  OGGs, 11,16 MB, pico 0,899.
- `python3 tools/verify_parity.py --pokered /tmp/pokered` — 151 espécies, 165
  golpes, 82 matchups, 47 treinadores, 38 scripts e demais dados OK.

## Pendências e bloqueios

1. **QA em aparelho Android real (Fase 7):** sem dispositivo real conectado.
   O QA parcial em emulador Android 15 validou título, opções (`MODO TESTE` e
   `BRILHANTES` como `SIM` persistidos no save), novo jogo até `REDS HOUSE
   2F`, save/carregamento do slot 1 após `force-stop`, painel `MODO TESTE`,
   `COMPLETAR GPDEX` (151/151, selos RARA), teleporte e captura dos 12 mapas
   em COR, e ausência de exceções no logcat; capturas em
   `docs/evidencia/fase7_emulador_*.png`. Continua pendente no aparelho real:
   auditoria visual final dos 12 mapas, telas COR/VERDE, FPS/memória, captura
   individual das 151 espécies, slots 2/3, release assinado e sideload.
   Checklist completo em [`QA_DEVICE.md`](QA_DEVICE.md).
2. **Release assinado por ABI:** depende de `android/key.properties` do autor,
   aparelho para sideload e medição dos APKs por ABI. Ver
   [`RELEASE_ANDROID.md`](RELEASE_ANDROID.md).
3. **Dívida A7/B6:** `PaletteService.gbFilter()` ainda usa filtro aproximado
   para elementos de UI que não passam por `PaletteImage`; documentada em
   [`DECISOES.md`](DECISOES.md) e [`PENDENCIAS.md`](PENDENCIAS.md).

## Comandos principais

```bash
flutter pub get
dart format .
flutter analyze
flutter test --concurrency=1
python3 tools/audit_green.py
python3 tools/audit_obtainable.py
python3 tools/check_assets.py
python3 tools/check_audio.py --pokered /tmp/pokered
python3 tools/verify_parity.py --pokered /tmp/pokered
```

Documentação de referência: [`ARTE.md`](ARTE.md), [`DADOS.md`](DADOS.md),
[`DECISOES.md`](DECISOES.md), [`PENDENCIAS.md`](PENDENCIAS.md),
[`TESTES.md`](TESTES.md) e [`ROADMAP.md`](ROADMAP.md).
