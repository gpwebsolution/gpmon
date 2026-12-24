# Fase 6 V4 — auditoria de verde e paletas DMG

Gerado por `python3 tools/audit_green.py`. Métrica: HSV matiz 60–180°, S > 0,12, V > 0,10 (mesma de `tools/build_map_palettes.py`).

Foram medidas **82** imagens (25 mapas, 43 telas/goldens COR e 14 imagens isentas do modo VERDE).

## Mapas (`green_budget.json`)

| Mapa | Medido | Teto | Situação |
|---|---:|---:|---|
| `celadon_city` | 26.7% | 32.0% | OK |
| `cerulean_city` | 20.2% | 26.0% | OK |
| `cinnabar_island` | 11.8% | 17.0% | OK |
| `fuchsia_city` | 30.1% | 36.0% | OK |
| `indigo_plateau` | 0.0% | 5.0% | OK |
| `lavender_town` | 18.1% | 24.0% | OK |
| `mt_moon_1f` | 0.0% | 5.0% | OK |
| `pallet_town` | 18.8% | 24.0% | OK |
| `pewter_city` | 24.6% | 30.0% | OK |
| `pokemon_tower_1f` | 0.0% | 5.0% | OK |
| `rock_tunnel_1f` | 0.0% | 5.0% | OK |
| `route_1` | 22.9% | 28.0% | OK |
| `route_12` | 24.0% | 30.0% | OK |
| `route_17` | 11.4% | 17.0% | OK |
| `route_2` | 37.0% | 42.0% | OK |
| `route_22` | 29.3% | 35.0% | OK |
| `route_23` | 0.6% | 6.0% | OK |
| `route_3` | 52.6% | 58.0% | OK |
| `route_4` | 34.4% | 40.0% | OK |
| `route_8` | 32.5% | 38.0% | OK |
| `route_9` | 34.2% | 40.0% | OK |
| `saffron_city` | 5.3% | 11.0% | OK |
| `vermilion_city` | 7.5% | 13.0% | OK |
| `viridian_city` | 34.4% | 40.0% | OK |
| `viridian_forest` | 52.2% | 58.0% | OK |

## Telas, galerias e goldens COR

| Imagem | Medido | Teto | Situação |
|---|---:|---:|---|
| `docs/galeria/back.png` | 9.0% | 15.0% | OK |
| `docs/galeria/fase2_raros.png` | 78.5% | 84.0% | OK |
| `docs/galeria/fase3_mapas_paletas.png` | 11.2% | 25.0% | OK |
| `docs/galeria/fase4_batalha.png` | 12.1% | 25.0% | OK |
| `docs/galeria/fase_c_ui.png` | 6.8% | 25.0% | OK |
| `docs/galeria/front.png` | 32.1% | 38.0% | OK |
| `docs/galeria/icons.png` | 3.6% | 25.0% | OK |
| `docs/galeria/paletas_pokemon.png` | 1.2% | 25.0% | OK |
| `docs/galeria/paletas_treinadores.png` | 0.5% | 25.0% | OK |
| `docs/galeria/trainers.png` | 27.1% | 33.0% | OK |
| `test/goldens/battle/393_524.png` | 0.7% | 25.0% | OK |
| `test/goldens/battle/540_780.png` | 0.7% | 25.0% | OK |
| `test/goldens/battle/873_393.png` | 0.6% | 25.0% | OK |
| `test/goldens/battle/v4_campeao_cor.png` | 2.3% | 25.0% | OK |
| `test/goldens/battle/v4_captura_cor.png` | 1.3% | 25.0% | OK |
| `test/goldens/battle/v4_evolucao_cor.png` | 0.6% | 25.0% | OK |
| `test/goldens/battle/v4_lider_cor.png` | 1.8% | 25.0% | OK |
| `test/goldens/battle/v4_pokedex_cor.png` | 0.0% | 25.0% | OK |
| `test/goldens/battle/v4_selvagem_cor.png` | 0.7% | 25.0% | OK |
| `test/goldens/battle/v4_treinador_cor.png` | 2.1% | 25.0% | OK |
| `test/goldens/fase2/dialog_sim_nao_393x524.png` | 0.0% | 25.0% | OK |
| `test/goldens/fase2/dialog_sim_nao_540x780.png` | 0.0% | 25.0% | OK |
| `test/goldens/fase2/dialog_sim_nao_873x393.png` | 0.0% | 25.0% | OK |
| `test/goldens/fase2/dialog_texto_393x524.png` | 0.0% | 25.0% | OK |
| `test/goldens/fase2/dialog_texto_540x780.png` | 0.0% | 25.0% | OK |
| `test/goldens/fase2/dialog_texto_873x393.png` | 0.0% | 25.0% | OK |
| `test/goldens/hud.png` | 1.9% | 25.0% | OK |
| `test/goldens/party.png` | 5.4% | 25.0% | OK |
| `test/goldens/phase1/dex_cor.png` | 0.5% | 25.0% | OK |
| `test/goldens/phase1/options_cor.png` | 0.0% | 25.0% | OK |
| `test/goldens/phase1/test_panel_cor.png` | 0.0% | 25.0% | OK |
| `test/goldens/phase5/ending_cor.png` | 0.0% | 25.0% | OK |
| `test/goldens/phase5/intro_cor.png` | 0.0% | 25.0% | OK |
| `test/goldens/phase5/slots_red_cor.png` | 0.0% | 25.0% | OK |
| `test/goldens/phase5/title_red_cor.png` | 0.0% | 25.0% | OK |
| `test/goldens/phase5/town_map_cor.png` | 34.6% | 40.0% | OK |
| `test/goldens/phase5/trade_cor.png` | 0.0% | 25.0% | OK |
| `test/goldens/phase5/trainer_card_cor.png` | 0.0% | 25.0% | OK |
| `test/goldens/title_screen.png` | 0.0% | 25.0% | OK |
| `test/goldens/ui_c_hud_cor.png` | 1.9% | 25.0% | OK |
| `test/goldens/ui_c_party_cor.png` | 2.5% | 25.0% | OK |
| `test/goldens/ui_c_summary_cor.png` | 0.8% | 25.0% | OK |
| `test/goldens/ui_c_title_cor.png` | 0.0% | 25.0% | OK |

### Exceções visuais documentadas

| Imagem | Medido | Teto | Motivo |
|---|---:|---:|---|
| `docs/galeria/back.png` | 9.0% | 15.0% | catálogo DMG das 151 costas (folha de contato dos sprites originais) |
| `docs/galeria/fase2_raros.png` | 78.5% | 84.0% | evidência histórica da Fase 2 com fundo antigo #F8F8D8, anterior ao cenário neutro D27; preservada para comparação |
| `docs/galeria/front.png` | 32.1% | 38.0% | catálogo DMG das 151 frentes (folha de contato dos sprites originais) |
| `docs/galeria/trainers.png` | 27.1% | 33.0% | catálogo DMG dos 47 retratos de treinador (arte-fonte original) |
| `test/goldens/phase5/town_map_cor.png` | 34.6% | 40.0% | Town Map nativo em COR usa PAL_TOWNMAP, que tem verde/azul inerentes |

### Modo VERDE (isenção de orçamento)

| Imagem | Medido | Motivo |
|---|---:|---|
| `test/goldens/battle/v4_campeao_verde.png` | 100.0% | exceção modo VERDE (PNG DMG original preservado) |
| `test/goldens/battle/v4_captura_verde.png` | 100.0% | exceção modo VERDE (PNG DMG original preservado) |
| `test/goldens/battle/v4_evolucao_verde.png` | 100.0% | exceção modo VERDE (PNG DMG original preservado) |
| `test/goldens/battle/v4_lider_verde.png` | 100.0% | exceção modo VERDE (PNG DMG original preservado) |
| `test/goldens/battle/v4_pokedex_verde.png` | 100.0% | exceção modo VERDE (PNG DMG original preservado) |
| `test/goldens/battle/v4_selvagem_verde.png` | 100.0% | exceção modo VERDE (PNG DMG original preservado) |
| `test/goldens/battle/v4_treinador_verde.png` | 100.0% | exceção modo VERDE (PNG DMG original preservado) |
| `test/goldens/phase1/dex_verde.png` | 41.5% | exceção modo VERDE (PNG DMG original preservado) |
| `test/goldens/phase1/options_verde.png` | 41.5% | exceção modo VERDE (PNG DMG original preservado) |
| `test/goldens/phase1/test_panel_verde.png` | 41.5% | exceção modo VERDE (PNG DMG original preservado) |
| `test/goldens/ui_c_hud_verde.png` | 44.6% | exceção modo VERDE (PNG DMG original preservado) |
| `test/goldens/ui_c_party_verde.png` | 100.0% | exceção modo VERDE (PNG DMG original preservado) |
| `test/goldens/ui_c_summary_verde.png` | 100.0% | exceção modo VERDE (PNG DMG original preservado) |
| `test/goldens/ui_c_title_verde.png` | 100.0% | exceção modo VERDE (PNG DMG original preservado) |

## Assets DMG-only e recolorização em runtime

| Categoria | PNGs DMG-only | Recuperação em runtime |
|---|---:|---|
| `pokemon` | 453 | `PaletteImage`/`PixelImage`/`CreatureSprite` com paleta da espécie |
| `trainers` | 47 | `PaletteImage` no `TrainerVsBar` (fallback `Phase5Palettes.mew`) |
| `ui` | 20 | `PaletteImage`/`NativeSheetImage` com paleta do papel SGB |
| `overworld` | 20 | `loadOw` via `PaletteImageCache.imageFor` (SGB e `GbTones`) |
| `fx_anim` | 2 | tilesets `move_anim` recoloridos para tons neutros no COR; DMG no VERDE |
| `excecao_estatica` | 1 | exceção estática documentada |

Exceções estáticas:
- `assets/images/tilesets/gen1_dmg.png` — atlas DMG original usado apenas no modo VERDE; no COR o mundo usa os atlas gen1_<paleta>.png

Lint de paletas: **6** chamadas de `PixelImage` de Pokémon/treinador verificadas; nenhum `Image.asset` de sprite sem paleta.

## Resumo

- 25 mapas conferidos contra `green_budget.json` (25 entradas).
- 543 PNGs DMG-only classificados: 542 recoloridos em runtime e 1 em exceção estática.
- Nenhum pixel verde de sprite DMG vaza no modo COR.

