# STATUS — GPMON 2.0 (réplica do Red)

Atualizado em 2026-12-11 · Responsável: DeepSeek (opencode)

**Branch:** `red-replica` · **Baseline:** tag `gpmon-v1.1.0-baseline` (f07de88)
**Versão:** 2.0.0+1 · **Fase atual:** Fase 2 — núcleo Gen 1 (em andamento)
**PARADO EM:** P2-T1 a P2-T4 (dano, captura, exp, status, ordem de turno e a
matemática dos efeitos dos 165 golpes). Próxima: P2-T5 (IA de treinador).

## Última verificação

| Comando | Resultado |
|---|---|
| `dart format .` | limpo |
| `flutter analyze` | 0 issues |
| `flutter test --concurrency=1` | **721 verdes** |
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
- `status_gen1.dart` — sono, veneno/tóxico, queimadura, congelamento,
  paralisia e confusão, com imunidades por tipo do golpe.
- `turn_order_gen1.dart` — Quick Attack primeiro, Counter por último, Velocidade
  com paralisia e desempate 128/256.
- `move_effect_gen1.dart` — status/stat/flinch/confusão, multi-hit, dano fixo
  (Super Fang, Psywave etc.), OHKO, recuo, dreno, cura, Pay Day e flags
  (Explosion, Hyper Beam, Swift, Splash). Os 20 efeitos que dependem de estado
  de batalha estão em `deferredEffects` (Fase 3).

Testes correspondentes em `test/core/` (66 testes).

### Dados reais (P2-T2)

- `tools/build_data_from_pokered.py` gera 6 JSON determinísticos em
  `assets/data/gen1/`: 151 espécies, 165 golpes, 15 tipos/82 matchups,
  83 itens + 55 máquinas, 47 treinadores e 58 áreas selvagens.
- `tools/verify_parity.py` regenera, compara e valida referências cruzadas.
- `test/gen1_data_test.dart` (11 testes) valida schema e paridade com
  `TypeChart`/`ExpGen1`.
- Dados antigos seguem intactos até P2-T7.

## Fase 2 — o que falta

- **P2-T2b** completar dados: lojas, falas de treinador, IA e texto de Pokédex
  em pt-BR.
- **P2-T4b** integrar os 20 efeitos adiados (Reflect, Leech Seed, Transform…)
  ao motor de batalha da Fase 3.
- **P2-T5** IA de treinador por classe.
- **P2-T6** `tools/verify_parity.py` + `test/parity_test.dart`.
- **P2-T7** remover Gen 3/habilidades/shiny/item segurado e migrar o save.

## Pendências

Ver [`PENDENCIAS.md`](PENDENCIAS.md).
