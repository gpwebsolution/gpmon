# TESTES — estratégia e critérios de aceite

Atualizado em 2026-12-11 · Responsável: DeepSeek (opencode)

## Regras

- Bug = primeiro um teste que falha, depois a correção.
- Nunca "consertar" teste para passar sem entender a causa.
- Seeds fixas para todo RNG.
- Fim de fase: `dart format .` → `flutter analyze` → `flutter test
  --concurrency=1` → `docs/STATUS.md` → commit.

## Camadas de teste

| Tipo | Onde | Cobre |
|---|---|---|
| Unitário de regra (Dart puro) | `test/core/` | stats, dano, crítico, estágios, status, captura, exp, efeitos, IA |
| Paridade com pokered | `test/parity_test.dart` | tabelas geradas por `tools/verify_parity.py` |
| Dados | `test/gen1_data_test.dart` | schema, IDs únicos, referências cruzadas, paridade com `lib/core/` |
| Mapas | `test/world/` | warps bidirecionais, conexões, tiles, alcançabilidade (BFS) |
| Widgets/goldens | `test/ui/` | cada tela em 3 proporções (10:9, 9:16, 21:9) |
| Fluxo headless | `test/flow/` | "speedrun" até o Hall da Fama |
| Estresse/soak | `test/stress_soak_test.dart` | 2000 encontros, 200 mapas, 100 PCs |
| Monkey | `tools/monkey.sh` | 30 min de entrada aleatória no emulador |
| Docs | `test/docs_test.dart` | links relativos e arquivos obrigatórios |

Goldens só rodam em **Linux** (regra do projeto) e usam escala inteira.

## Matriz de responsividade

≥ 12 tamanhos (320×568 … 1440×3200, 4:3, 21:9, dobráveis) × 2 orientações ×
escala de fonte 0,8–2,0: zero overflow, zero elemento cortado, alvos ≥ 48 dp.

## Portões de cobertura (CI)

| Módulo | Mínimo |
|---|---|
| `lib/core/` | 95% |
| `lib/battle/` | 90% |
| `lib/game/save/` | 90% |
| `lib/game/script/` | 90% |
| global | 80% |

## Robustez

- Zero exceções não tratadas em 30 min de monkey test.
- Falha de áudio/arquivo ausente → log + fallback, nunca tela preta.
- Save corrompido → restaura `.bak`; se também corrompido, avisa e inicia novo.
- Fechar/rotacionar/pausar durante batalha, diálogo, loja e PC preserva estado.
- Sem vazamento de Tickers/Timers/Streams/AudioPlayers (soak).
