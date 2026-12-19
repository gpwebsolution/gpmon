# Fase 5 V4 — paletas SGB, jogador e NPCs

Conferência contra `data/sgb/sgb_palettes.asm` e os packets SGB do Red
(`PalPacket_Titlescreen`, `BlkPacket_Titlescreen`, `PalPacket_TrainerCard`,
`BlkPacket_TrainerCard`, `PalPacket_GameFreakIntro`, troca).

## Paletas corrigidas

| Paleta | Valores (RGB888) | Fonte SGB |
|---|---|---|
| `title` (Red) | `#FFEFFF #F7F78C #AD0021 #739CEF` | `PAL_LOGO1` Red |
| `titleBlue` | `#FFEFFF #F7F78C #739CEF #AD0021` | `PAL_LOGO1` Blue |
| `gameFreak` | `#FFEFFF #FFE773 #C6A552 #181010` | `PAL_GAMEFREAK` |
| `mew` | `#FFEFFF #F7B58C #84739C #181010` | `PAL_MEWMON` |
| `redMon` | `#FFEFFF #FFA55A #D65231 #181010` | `PAL_REDMON` |
| `blueMon` | `#FFEFFF #94A5DE #5A7BBD #181010` | `PAL_BLUEMON` |
| `badge` | `#FFEFFF #F7B58C #5A7BBD #181010` | `PAL_BADGE` |
| `yellowMon` | `#FFEFFF #FFE773 #D6A500 #181010` | `PAL_YELLOWMON` |
| `slotsBlue2` | `#FFEFFF #FFFF8C #849CEF #181010` | `PAL_SLOTS2` Blue |
| `slotsBlue3` | `#FFEFFF #B5FF84 #849CEF #181010` | `PAL_SLOTS3` Blue |
| `slotsBlue4` | `#FFEFFF #CE8CAD #849CEF #181010` | `PAL_SLOTS4` Blue |

- Título: logo `titleLogo2` (`PAL_LOGO2`), versão `title`/`titleBlue`
  (`PAL_LOGO1`), jogador e copyright `mew` (`PAL_MEWMON`).
- Slots: fundo sempre `slots1`; três rolos com `slots2/3/4` do Red ou
  `slotsBlue2/3/4` do Blue.
- Ficha do treinador: molduras e números `mew`; insígnias nas paletas do
  `BlkPacket_TrainerCard` (`mew`, `badge`, `yellowMon`, `redMon`).
- Troca: Game Boys, cabo, bolhas e Pokébola `mew`; monstrinhos com a paleta da
  espécie.
- Intro/créditos: Nidorino/Gengar/Jigglypuff com a paleta da espécie.

## Jogador

`docs/evidencia/jogador.png` compara o PNG DMG original com a aplicação de
`PAL_REDMON` para a pé, bicicleta, surf, pesca e retratos. O runtime aplica
`redMon` em `red_walk`, `red_bike`, `red_surf` e nos sprites de pesca no modo
COR; no VERDE usa o PNG DMG original.

## NPCs

`tools/audit_npcs.py` valida os 67 sprites de `assets/images/chars/gen1/`:
66 são usados por **815 NPCs em 200 mapas**; há **140 repetições** do mesmo
sprite na mesma sala (esperadas no Red), todas com os 3 tons opacos fixos
`#181818`, `#885030`, `#F8D8A8`, sem cor fora de `SPRITE_COLORS`. O relatório
completo está em `docs/evidencia/npcs.md`; a amostra visual em
`docs/evidencia/fase5_npcs.png`.

## Telas e goldens

`test/phase5_v4_goldens_test.dart` gera nove goldens em `test/goldens/phase5/`
(título Red/Blue, Slots Red/Blue, ficha do treinador, troca, mapa-múndi,
intro e créditos), reunidos em `docs/evidencia/fase5_telas.png`; a galeria
`docs/galeria/fase_c_ui.png` foi regenerada com as telas da Fase 5.
`test/phase5_v4_palettes_test.dart` cobre as constantes SGB e os papéis das
paletas nas telas.
