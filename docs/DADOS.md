# DADOS — origem e regeneração

Atualizado em 2026-12-11 · Responsável: DeepSeek (opencode)

## Fonte

Todos os JSON de `assets/data/gen1/` são **gerados** a partir do disassembly
`pret/pokered` por `tools/build_data_from_pokered.py`. Nunca editar os JSON à
mão: ajuste o gerador e regenere.

Durante a Fase 2, os dados novos ficam em **`assets/data/gen1/`** (namespace
paralelo) para não quebrar o motor antigo. A remoção de `assets/data/*.json`
(v1/Gen 3) acontece em **P2-T7**, junto com a migração do save.

## Arquivos gerados (Fase 2, P2-T2)

| Arquivo | Conteúdo | Origem no pokered |
|---|---|---|
| `species.json` | 151 espécies: nº da Pokédex, índice interno, tipos, base stats, catch rate, base exp, curva, learnset, TM/HM, evoluções, altura/peso/categoria | `data/pokemon/base_stats/*.asm`, `evos_moves.asm`, `dex_entries.asm`, `names.asm`, `dex_order.asm` |
| `moves.json` | 165 golpes: tipo, poder, precisão, PP, efeito | `data/moves/moves.asm`, `data/moves/names.asm` |
| `types.json` | 15 tipos + 82 matchups e categoria físico/especial | `constants/type_constants.asm`, `data/types/type_matchups.asm` |
| `items.json` | 83 itens (id, nome, preço) + 55 máquinas (HM01–HM05, TM01–TM50) | `constants/item_constants.asm`, `data/items/names.asm`, `prices.asm`, `tm_prices.asm` |
| `trainers.json` | 47 classes: nome, dinheiro base e todas as parties | `data/trainers/parties.asm`, `names.asm`, `pic_pointers_money.asm` |
| `wild.json` | 58 áreas: grama/água, taxa e 10 slots | `data/wild/grass_water.asm`, `data/wild/maps/*.asm` |

## Ainda não gerado (fases seguintes)

| Arquivo | Conteúdo | Fase |
|---|---|---|
| `marts.json` | estoque das lojas | P2/P4 |
| `trainers_dialogue.json` | falas antes/depois da batalha | P2/P4 |
| `trainer_ai.json` | ponteiros de IA por classe | P2-T5 |
| `pokedex_text.json` | texto da Pokédex traduzido para pt-BR | P3 |
| sprites | caminho/recorte dos sprites por espécie | P3 |

## Schema e validação

- IDs contíguos: espécies 1–151, golpes 1–165, itens 1–83, máquinas 196–250,
  treinadores 1–47.
- Referências cruzadas válidas: tipo→golpe, golpe→learnset/TM, evolução→espécie/
  item, party/selvagem→espécie.
- `meta.source = pret/pokered` e `meta.formatVersion = 1` em cada arquivo.
- Saída determinística (sem timestamp): `--check` compara byte a byte.
- **Versão:** quando o asm tem `IF DEF(_RED)`/`IF DEF(_BLUE)`, o gerador usa a
  variante do **Pokémon Red** (ex.: slots de `Route2`/`Route22`).

## Reprodução e CI

```bash
python3 tools/build_data_from_pokered.py --pokered /tmp/pokered
python3 tools/verify_parity.py --pokered /tmp/pokered
flutter test test/gen1_data_test.dart
```

O checkout do pokered fica **fora** do repositório (ou em `assets_src/`, que é
gitignored). `verify_parity.py` regenera e compara, além de checar as
invariantes; `test/gen1_data_test.dart` valida o schema e a paridade com
`lib/core/` (tabela de tipos e curvas de exp).
