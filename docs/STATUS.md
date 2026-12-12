# STATUS — GPMON

**Branch de trabalho:** `red-replica`
**Baseline congelada:** tag `gpmon-v1.1.0-baseline` (commit `f07de88`)
**Data:** 2026-12-11
**Fase atual:** Fase 0 — Baseline, congelamento e higiene
**PARADO EM:** Fase 0 concluída (P0-T1 … P0-T6); próxima é a Fase 1 (documentação).

## Baseline (P0-T1)

Ambiente: Flutter 3.47.7 stable / Dart 3.13.5 / Linux.

| Comando | Resultado |
|---|---|
| `flutter pub get` | OK |
| `flutter analyze` | 0 issues |
| `flutter test --concurrency=1` | **620 verdes** (após Fase 0) |

Baseline bruta: 618 verdes / 1 vermelho (`golden: tela de título`), 619 total.
O diff era de 8864 px (38,47%) com diferença de 1–2 por canal RGB em um
gradiente de fundo animado — drift de renderização do toolchain, não bug de
regra. Golden regenerado em Linux (`--update-goldens`); só esse PNG mudou.
Com o novo teste de allowlist de pré-carga, o total foi a **620 verdes**.

## Entregas da Fase 0

1. **P0-T2:** tag anotada `gpmon-v1.1.0-baseline` + branch `red-replica`.
2. **P0-T3:** `coverage/lcov.info`, `test/failures/**` (52) e
   `tools/__pycache__` removidos do versionamento; `.gitignore` ampliado
   (coverage, failures, keystores, `key.properties`, `local.properties`,
   `assets_src/`, artefatos de build).
3. **P0-T4:** `assets/images/pokemon/` (780 arq., 42 MB) movida para
   `assets_src/pokemon_raw/` (fora do bundle, gitignored). Removidos 213
   arquivos de lixo (201 `.html`, `.svg`, `.gif`, `.txt`, logos e downloads).
   Restam **567 PNG**: 453 sprites RG de Pokémon (151 espécies × 3 tamanhos,
   **frente apenas**), 67 itens, 25 mapas, 22 retratos. Inventário completo em
   `docs/ARTE.md`.
4. **P0-T5:** `lib/game/preload.dart` não varre mais o `AssetManifest`.
   Aquece uma **allowlist explícita** de UI (`uiImages` + insígnias). Novo
   teste garante que nada de `pokemon/`, `creatures/` ou `trainers/` entra no
   boot.
5. **P0-T6:** `tools/check_assets.py` valida referências quebradas, assets de
   UI não referenciados, alpha parcial em pixel art e (para `pokemon/`) 4 tons.
   Hoje: 0 erros, 14 avisos de arte legada (`items/`, `fx/`) a refazer na Fase 3.

## Pendências conhecidas

Ver `docs/PENDENCIAS.md`: costas dos 151 Pokémon, sprites RB nativos 56×56,
músicas em OGG, etc.

## Regras rápidas

- Uma fase/tarefa por vez; bug = teste que falha primeiro.
- Fim de fase: `dart format .` → `flutter analyze` → `flutter test
  --concurrency=1` → este arquivo → commit.
