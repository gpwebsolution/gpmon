# Paridade do mundo com o Pokémon Red

Gerado por `python3 tools/audit_world_parity.py --pokered /tmp/pokered`.

- Mapas auditados: **222**.
- Tiles de 16×16 conferidos (chão + colisão): **94860**.
- Warps conferidos: **800** (2 omitidos: destino UNUSED sem header=2).
- NPCs: **814** (334 treinadores, 13 estáticos).
- Itens de chão: **104**.
- Placas: **201**.
- Eventos ocultos: **207**.
- Barrancos: **1688**; árvores de Corte: **32**; spinners: **71**.
- Mapas com estruturas dinâmicas: porta motorizada 1, interruptores da Mansão 4, portões de Cinnabar 1, portas da Card Key 10.
- Divergências: **0**.

## Escopo

O audit recalcula a partir do disassembly: conjunto e ordem dos mapas,
dimensões reais dos `.blk`, propriedades do header (const, tileset,
border e conexões), camadas de chão/colisão (colisão derivada dos
blocksets e tiles passáveis, com piso de warp liberado), warps com
resolução de `LAST_MAP`, placas, objetos (itens, estáticos, treinadores
e NPCs, incluindo lojas/enfermeiras), eventos ocultos, barrancos,
árvores de Corte e spinners. Extras documentados do runtime (fantasma
da Torre e Mew da Mansão) são aceitos explicitamente.

Mapas com estruturas dinâmicas (portas, interruptores, portões e Card
Key) são contabilizados; a geometria base desses mapas também passa
pela checagem de blocos/colisão.
