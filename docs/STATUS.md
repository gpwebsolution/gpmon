# STATUS — GPMON

**Versão:** 1.0.0+1
**Testes reais:** 388 verdes (`flutter test`), `flutter analyze` limpo.
**Fase atual:** F31 — Batalha responsiva (P0).
**Tarefa atual:** F31-T3 — quadro lógico adaptativo e fundos tall/wide.

**PARADO EM:** F31-T3 — próximo passo exato: tornar o quadro lógico adaptativo
(altura 144–224 via `BattleLayout`), gerar fundos tall/wide em
`tools/generate_assets.py`, ancorar menu/diálogo embaixo em largura total e
remover o corte do `cover`. Validar com a matriz de batalha e goldens.

## Últimas 5 entregas (mais recentes primeiro)

1. F31-T2: `battle_overlay.dart` 399 linhas + 9 partes <400; `BattleLayout`;
   wrapper de `setState` e handler de input estável.
2. F31-T1: matriz de batalha 15 casos (3 tamanhos × 2 escalas × 2 idiomas +
   treinador/líder); limite de escala de texto e FittedBox nos golpes.
3. F30-T5: goldens de todos os 22 mapas em 393×524 (`test/goldens/maps/`).
4. F30-T4: auditoria de warps/spawn/chão em `test/map_warps_test.dart`.
5. F30-T3: opção TELA PADRÃO/AMPLA; janela 160x144 com escala inteira/bezel.
6. F30-T1/T2: câmera corrigida (setter real) + viewport determinística.

## Regras rápidas

- Uma fase/tarefa por vez; bug = teste que falha primeiro.
- Fechar tarefa: `dart format .` → `flutter analyze` → `flutter test` →
  marcar `[x] V` no ROADMAP → atualizar este STATUS.
- Se o contexto acabar: deixe a base verde e escreva a linha PARADO EM aqui.
- Não ler arquivos > 400 linhas inteiros; usar `grep -n`/`sed -n`.
