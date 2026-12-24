# Evidência — auditoria de escopo Red-only

Gerado por `python3 tools/audit_scope.py`.

- Resultado: **OK**
- Arquivos de runtime auditados: **518** (223 mapas)
- Artefatos proibidos verificados ausentes: **9**
- Strings PT/EN: **593/593**
- Ocorrências proibidas no runtime: **0**

## Regras verificadas

- Sem `rarity.json`, `wild_blue.json`, `prizes_blue.json`, `dex_sources.dart`, `shiny.dart` ou motores extras de dia/noite e clima.
- Sem `gameVersion`, seleção Azul/Verde, shiny, raridade, filtro RARAS, selos RARA/LEND., ONDE ENCONTRAR ou referências GBC no runtime.
- Sem evento pós-jogo de Mew (`event_mew`, `postgameOnly`, `rareEncounterId`); a rota de obtenção é coberta por `audit_obtainable.py` (Mew inalcançável no Red).
- Modo Teste restrito a `kDebugMode`/`GPMON_QA`, fora do menu de pausa e sem campo no save/modelo.

## Exceções documentadas

- `SPRITE_BLUE`, `blues_house.json`, `PAL_BLUEMON` e `PAL_GREENMON` são nomes do rival e paletas SGB do próprio Red, não conteúdo da versão Azul.
- `assets/data/gen1/green_budget.json` mede pixels verdes da auditoria visual; não é a versão Green.
- `POKéMON`/`Pokémon` e classes internas `PokemonType` são terminologia aceita (D31); não indicam versão Azul/Verde.
- As quatro linhas `merged.remove(...)` em `lib/game/options.dart` são limpeza de campos legados de saves antigos, não opções ativas.
- `testMode` só existe em `controller.dart`, `test_mode_logic.dart` e `test_panel_overlay.dart`, atrás de `kDebugMode`/`GPMON_QA`, sem UI de pausa e sem gravação no save.
- Textos do Red que usam “brilhante”, “raras” ou o diário sobre Mew são conteúdo original do jogo e permanecem permitidos.
- `docs/historico/`, docs de decisões e evidências antigas não são runtime.

## Ocorrências

Nenhuma ocorrência fora do escopo.
