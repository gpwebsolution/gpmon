# Paridade dos scripts de evento

Gerado por `python3 tools/audit_script_parity.py --pokered /tmp/pokered`.

- Scripts: **145** (144 alcançáveis, 1 órfãos justificados).
- Vínculos de texto: **145** (144 scripts vinculados).
- Comandos auditados: **1002** em **30** tipos suportados.
- Divergências: **0**.

## Escopo

O audit confere o índice e os IDs dos scripts, os vínculos de texto dos
mapas (e sua origem no `pret/pokered`), comandos suportados pelo
`ScriptEngine`, formato dos argumentos, aninhamento de escolhas/ramos,
referências de itens, espécies, treinadores, mapas/warps, lojas e
assets de áudio. Scripts órfãos só passam se constarem na lista de
justificativas nativas (interruptores da Mansão).

## Comandos por tipo

| Comando | Ocorrências |
|---|---:|
| `badgeMenu` | 1 |
| `battle` | 34 |
| `choice` | 14 |
| `clearFlag` | 7 |
| `cry` | 19 |
| `dex` | 8 |
| `diploma` | 1 |
| `face` | 11 |
| `giveCreature` | 11 |
| `giveItem` | 35 |
| `heal` | 6 |
| `ifBadgeBit` | 1 |
| `ifDexOwned` | 1 |
| `ifFacing` | 11 |
| `ifFlag` | 159 |
| `ifItem` | 12 |
| `ifMoney` | 1 |
| `ifRandom` | 7 |
| `ifTextId` | 1 |
| `playJingle` | 6 |
| `playSfx` | 1 |
| `setFlag` | 168 |
| `shop` | 1 |
| `starterDex` | 3 |
| `takeItem` | 7 |
| `takeMoney` | 1 |
| `text` | 453 |
| `wait` | 3 |
| `warp` | 16 |
| `yesNo` | 3 |

## Scripts órfãos justificados

| Script | Justificativa |
|---|---|
| `gen1_oakslabentry` | cena de entrada do laboratório disparada por onMapEntered |
