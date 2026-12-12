# DADOS — origem e regeneração

Atualizado em 2026-12-11 · Responsável: DeepSeek (opencode)

## Fonte

Todos os JSON de `assets/data/` são **gerados** a partir do disassembly
`pret/pokered` por `tools/build_data_from_pokered.py` (Fase 2). Nunca editar os
JSON à mão: ajuste o gerador e regenere.

## Arquivos-alvo

| Arquivo | Conteúdo | Origem no pokered |
|---|---|---|
| `species.json` | 151 espécies: tipos, base stats, catch rate, base exp, curva, learnset, TM/HM, evoluções | `data/pokemon/base_stats/*.asm`, `evos_moves.asm` |
| `moves.json` | 165 golpes: tipo, poder, precisão, PP, efeito, prioridade | `data/moves/moves.asm` |
| `types.json` | tabela 15×15 | `data/types/type_matchups.asm` |
| `items.json` | itens, preços, descrição pt-BR | `data/items/` |
| `marts.json` | lojas por cidade | `data/items/mart_*` |
| `trainers.json` | classes, times, níveis, dinheiro, falas, IA | `data/trainers/parties.asm`, `ai_pointers.asm` |
| `wild.json` | grama/água, 10 slots, probabilidades, taxa por mapa | `data/wild/maps/*.asm` |
| `tms_hms.json` | TMs/HMs e compatibilidade | `data/pokemon/tmhm.asm` |
| `evolutions.json` | nível/pedra/troca | `evos_moves.asm` |
| `pokedex_text.json` | altura, peso, categoria, texto Red em pt-BR | `data/pokemon/dex_entries.asm` |

## Removidos da v1

`abilities.json`, bagas, natureza, shiny, item segurado, `encounters.json`
(FireRed), as 100 espécies e 130 golpes próprios, TMs inventados, clones de
ginásio, `postgame_isle`, `trade_center`, `league_shop`.

## Schema e validação

- IDs únicos; referências cruzadas válidas (espécie→golpe→animação→som).
- Textos ≤ 18 colunas por linha (fonte do Red).
- `tools/verify_parity.py` gera CSVs de referência do pokered e compara com os
  JSON; o CI falha em qualquer divergência (Fase 2).

## Reprodução

```bash
python3 tools/build_data_from_pokered.py --src <checkout-do-pokered>
python3 tools/verify_parity.py
```

O checkout do pokered fica **fora** do repositório (ou em `assets_src/`, que é
gitignored).
