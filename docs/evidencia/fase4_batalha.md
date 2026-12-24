# Fase 4 V4 — batalha clássica e remoção do verde

Goldens gerados em COR e VERDE por `test/battle_goldens_test.dart`, com a
métrica de verde de `tools/build_map_palettes.py` (HSV matiz 60–180°,
S > 0,12, V > 0,10). O golden antigo da Fase 3 (`540_780.png`) tinha **77,3%**
de verde; a batalha clássica COR de Charmander × Pidgey ficou em **0,9%**
(limite de aceite: <25%).

| Golden | Verde | Foco |
|---|---:|---|
| Fase 3 — `540_780.png` (antes) | 77,3% | fundo verde e HUD verde |
| `v4_selvagem_cor` | 0,9% | Charmander × Pidgey, fundo claro `#FFF8E8` |
| `v4_selvagem_verde` | 13,5% | PNG DMG preservado |
| `v4_treinador_cor` / `verde` | 2,1% / 63,2% | VS com paleta neutra no COR |
| `v4_lider_cor` / `verde` | 1,8% / 58,6% | líder |
| `v4_campeao_cor` / `verde` | 2,3% / 53,5% | campeão |
| `v4_captura_cor` / `verde` | 1,5% / 11,8% | Pokébola em voo/FxSpriteView |
| `v4_evolucao_cor` / `verde` | 0,8% / 12,4% | silhueta + Pidgey |
| `v4_pokedex_cor` / `verde` | 0,0% / 13,2% | GPDex 160×144 |

- O HUD e o menu de batalha usam contorno `#201C18`, fundo `#FFF8E8` e trilha
  `#E8DFC8`; a barra de HP continua verde >50%, amarela >20% e vermelha no
  restante (`test/hud_transition_test.dart`).
- `test/encounter_transition_test.dart` verifica que nenhuma cor de flash das
  12 transições de encontro cai na faixa verde.
- O teste de aceite em `test/battle_goldens_test.dart` lê os goldens COR e
  exige verde <25% em todos os sete cenários, além de fundo claro na batalha
  selvagem (luminância média 222 > 200).

Evidências visuais: `fase4_batalha_antes_depois.png`,
`fase4_ui_antes_depois.png` e `../galeria/fase4_batalha.png`.
