# STATUS — GPMON 2.0 (réplica do Red)

Atualizado em 2026-12-11 · Responsável: DeepSeek (opencode)

**Branch:** `red-replica` · **Baseline:** tag `gpmon-v1.1.0-baseline` (f07de88)
**Versão:** 2.0.0+1 · **Fase atual:** Fase 2 — núcleo Gen 1 (em andamento)
**PARADO EM:** P2-T1 e a primeira parte de P2-T3 concluídas (núcleo puro +
testes). Próxima: P2-T2 (`build_data_from_pokered.py` e JSON reais).

## Última verificação

| Comando | Resultado |
|---|---|
| `dart format .` | limpo |
| `flutter analyze` | 0 issues |
| `flutter test --concurrency=1` | **663 verdes** |
| `python3 tools/check_assets.py` | 0 erros, 14 avisos (arte legada) |

## Fase 2 — o que já existe (`lib/core/`, Dart puro)

- `rng.dart` — `GameRng` injetável (`SeededGameRng`, `FixedGameRng`).
- `type_chart.dart` — tabela 15×15 com as **82 entradas** de
  `data/types/type_matchups.asm`; físico/especial por tipo.
- `stat_stages.dart` — tabela fixa da Gen 1 e precisão/evasão refletida.
- `stats_gen1.dart` — DVs (inclui DV de HP e DVs de treinador), Stat Exp,
  fórmula de HP/stats, teto 999.
- `damage_gen1.dart` — fórmula, STAB, efetividade sequencial, rolagem
  217–255, crítico por Velocidade base.
- `capture_gen1.dart` — algoritmo completo de `ItemUseBall` (Rand1/Rand2,
  fatores por bola, status, balanços 10/30/70).
- `exp_gen1.dart` — **6** curvas de `data/growth_rates.asm`, nível por exp e
  ganho de exp com bônus/divisão.

Testes correspondentes em `test/core/` (39 testes).

## Fase 2 — o que falta

- **P2-T2** `tools/build_data_from_pokered.py` + JSON (151/165/treinadores/
  encontros/mapas) e remoção dos dados antigos.
- **P2-T4** efeitos dos 165 golpes (módulos pequenos + teste por efeito).
- **P2-T5** IA de treinador por classe.
- **P2-T6** `tools/verify_parity.py` + `test/parity_test.dart`.
- **P2-T7** remover Gen 3/habilidades/shiny/item segurado e migrar o save.

## Pendências

Ver [`PENDENCIAS.md`](PENDENCIAS.md).
