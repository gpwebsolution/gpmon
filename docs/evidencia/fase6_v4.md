# Fase 6 V4 — auditoria de verde e paletas DMG

Atualizado em 2026-12-23 · Responsável: DeepSeek (opencode)

A Fase 6 automatiza a verificação de verde e a cobertura de recolorização das
paletas DMG no modo COR, sem alterar o modo VERDE (que preserva os PNGs DMG
originais).

## Entregas

- `tools/audit_green.py`: mede a taxa de pixels verdes (HSV 60–180°,
  S > 0,12, V > 0,10) em `docs/galeria/*.png` e `test/goldens/**/*.png`.
  - Os 25 mapas principais são comparados ao teto de
    `assets/data/gen1/green_budget.json`.
  - As demais telas/goldens COR usam teto de 25%; exceções documentadas no
    relatório: modo VERDE (`*_verde.png`), Town Map nativo
    (`phase5/town_map_cor.png`), catálogos DMG (`front.png`, `back.png`,
    `trainers.png`) e a evidência histórica da Fase 2
    (`docs/galeria/fase2_raros.png`).
  - Classifica todos os PNGs DMG-only de `assets/images/` e falha se algum não
    tiver recolorização em runtime ou exceção estática documentada; para o
    overworld, confere `loadOw` e os caches SGB/GB via
    `PaletteImageCache.imageFor` (paleta do mapa e `GbTones`).
  - Faz lint de `Image.asset` e `PixelImage`: sprite de Pokémon/treinador não
    pode ficar sem `palette:`.
- `docs/evidencia/audit_green.md`: relatório determinístico gerado pelo
  script.
- `.github/workflows/ci.yml`: executa `python3 tools/audit_green.py` junto às
  demais auditorias.
- `lib/ui/fx/gen1_battle_anim.dart`: `gen1_move_anim_0/1` são recoloridos para
  os quatro tons neutros do HUD no modo COR (cache `_corImages`, função
  `recolorDmgRgba` e `corPalette`); no modo VERDE continuam usando a imagem
  DMG original.
- `lib/ui/battle_overlay.dart`: passa o modo de cor a `Gen1AnimPainter` e às
  partículas de golpe, garantindo a escolha entre tileset COR e DMG.
- `lib/ui/battle/trainer_vs.dart`: o retrato do treinador usa `PaletteImage`
  com `Phase5Palettes.mew` como fallback, sem `Image.asset` sem paleta.
- Limpeza: removidos os três `assets/images/ui/slots_*_1.png` não usados e 48
  goldens legados sem referência em `test/goldens/maps/`; as entradas
  correspondentes saíram de `tools/import_assets.py`.

## Resultado

- 25 mapas conferidos: todos dentro de `green_budget.json`.
- 43 telas/galerias/goldens COR conferidas contra o teto de 25% (mais as
  exceções documentadas); nenhuma falha.
- 14 imagens do modo VERDE isentas do orçamento de COR.
- 543 PNGs DMG-only classificados: 453 `pokemon`, 47 `trainers`, 20 `ui`, 20
  `overworld`, 2 `fx_anim` e 1 exceção estática (`tilesets/gen1_dmg.png`) —
  542 recoloridos em runtime.
- Nenhum `Image.asset`/`PixelImage` de sprite ficou sem `palette:`.

Ver o relatório completo em [`audit_green.md`](audit_green.md).
