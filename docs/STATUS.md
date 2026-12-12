# STATUS — GPMON 2.0 (réplica do Red)

Atualizado em 2026-12-11 · Responsável: DeepSeek (opencode)

**Branch:** `red-replica` · **Baseline:** tag `gpmon-v1.1.0-baseline` (f07de88)
**Versão:** 2.0.0+1 · **Fase atual:** Fase 1 — Documentação (concluída)
**PARADO EM:** Fase 1 concluída; próxima é a Fase 2 (núcleo Gen 1 + dados).

## Última verificação

| Comando | Resultado |
|---|---|
| `dart format .` | limpo |
| `flutter analyze` | 0 issues |
| `flutter test --concurrency=1` | 624 verdes |
| `python3 tools/check_assets.py` | 0 erros, 14 avisos (arte legada) |

## Próximos marcos

- Fase 2: `lib/core/` Gen 1 (stats, dano, captura, exp, status) + dados reais
  do pokered + paridade (`tools/verify_parity.py`).
- Fase 3: pipeline de arte (sprites 56×56/32×32), fonte bitmap e paletas.
- Fase 4: batalha fiel (UI + animações + áudio).
- Fase 5: Kanto completo.
- Fase 6: menus/título/save.
- Fase 7: responsividade, desempenho e Android.
- Fase 8: QA e entrega.

## Pendências

Ver [`PENDENCIAS.md`](PENDENCIAS.md).
