# FONTES e direitos autorais

Atualizado em 2026-12-23 · Responsável: DeepSeek (opencode)

## Fonte de verdade (dados e regras)

Repositório **pret/pokered** (disassembly de Pokémon Red/Blue):
<https://github.com/pret/pokered>

| Conteúdo | Arquivo no pokered |
|---|---|
| Base stats / DVs / tipo / catch rate / exp / growth | `data/pokemon/base_stats/*.asm` |
| Evoluções e learnsets | `data/pokemon/evos_moves.asm` |
| Golpes (tipo, poder, precisão, PP, efeito) | `data/moves/moves.asm` |
| Tabela de tipos | `data/types/type_matchups.asm` |
| Modificadores de estágio | `data/battle/stat_modifiers.asm` |
| Encontros selvagens | `data/wild/maps/*.asm` |
| Times de treinadores e IA | `data/trainers/parties.asm`, `data/trainers/ai_pointers.asm` |
| Músicas por mapa | `data/maps/songs.asm` (áudio em `audio/`) |
| Sprites | `gfx/` (frente/costas/personagens/tilesets) |
| Fonte bitmap da UI | `gfx/font/font.png`, `gfx/font/font_extra.png`, `gfx/font/font_battle_extra.png` |
| Mapas e blocos | `maps/`, `data/maps/`, `gfx/blocksets/` |
| Textos | `text/` |

Tabela de tipos confirmada em `data/types/type_matchups.asm` (lida em
2026-12-11). Modificadores de estágio confirmados em
`data/battle/stat_modifiers.asm`.

**Commit de referência usado na importação de sprites e dados:**
`1982c0c7c5fee5ce28c6e3406cca1f4dc6b2b9c7` (2026-11-24). Registrado também
no cabeçalho de `assets/images/pokemon/manifest.json`; a renderização dos
gritos e das músicas Gen 1 usa esse mesmo commit.

Músicas: `audio/music/*.asm` (notas, tempo, loops), `audio/notes.asm`
(tabela `Audio1_Pitches`), `audio/wave_samples.asm` (ondas 0–4) e
`audio/engine_1.asm` (execução, `sound_call`/`sound_loop`, envelope e
vibrato). Os instrumentos de bateria vêm de `audio/sfx/noise_instrument*_1.asm`.

Sprites de frente/costas: `gfx/pokemon/front/<nome>.png` e
`gfx/pokemon/back/<nome>b.png`, importados para
`assets/images/pokemon/{front,back}/<dex>.png` sem reamostragem (4 tons, fundo
externo transparente por flood fill).

Retratos de treinador: `gfx/trainers/<classe>.png` (56×56), importados para
`assets/images/trainers/<número>.png` na ordem de
`data/trainers/pic_pointers_money.asm`; o manifesto fica em
`assets/images/trainers/manifest.json`. `CHIEF` herda o retrato de `SCIENTIST`
e `UNUSED_JUGGLER` repete `JUGGLER`, como no Red.

Paletas e auditagens derivadas do Red: `data/sgb/sgb_palettes.asm` e
`data/pokemon/palettes.asm` alimentam `species_colors.json`,
`trainer_colors.json`, `map_palettes.json` e os atlas
`assets/images/tilesets/gen1_<paleta>.png`; `SetPal_Overworld` e os encontros
do Red definem os 25 mapas e `green_budget.json`. A antiga `rarity.json` e o
`tools/build_rarity.py` foram removidos no escopo Red-only. As ferramentas de
origem são `tools/generate_palettes.py`, `tools/build_map_palettes.py` e
`tools/audit_green.py` (auditoria de verde e paletas DMG).

Gritos do Gen 1: a tabela `data/pokemon/cries.asm` fornece a base, o pitch e o
tempo de cada espécie; os scripts de voz ficam em
`audio/sfx/cry<XX>_1.asm` e a semântica de reprodução (tempo, modificador de
frequência, envelope e loop) em `audio/engine_1.asm`. `tools/gb_sound.py`
sintetiza as quatro vozes do APU do DMG e `tools/render_cries.py` gera os 151
OGGs em `assets/audio/`; nenhum arquivo de áudio de terceiros entra no repo.

## Outras referências

- **Bulbapedia** — conferência pontual de mecânicas e nomes.
- **Bulbagarden Archives** — origem dos PNGs em `assets_src/pokemon_raw/`
  (miniaturas RG). O pipeline da Fase 3 registra cada arquivo.

## Direitos autorais

Pokémon, nomes, sprites, músicas e mapas são propriedade de **Nintendo /
Game Freak / The Pokémon Company**. Este projeto é de fã, sem fins comerciais,
distribuído por sideload. O app não usa a marca "Pokémon" no nome, ícone ou
loja (marca **GPMON**). Recomenda-se repositório **privado**. A origem de cada
asset importado deve ser registrada nesta página e em `docs/ARTE.md`.

## Licenças de software

- Flutter/Flame/audioplayers/shared_preferences/path_provider: licenças dos
  respectivos pacotes (pub.dev).
- A fonte bitmap do Red (`assets/images/ui/font_red.png` e
  `assets/data/font_red.json`) é gerada por `tools/build_red_font.py` a partir
  de `gfx/font/` do pret/pokered; a Pixelify Sans (SIL OFL) permanece apenas
  como fallback fora do jogo (testes sem atlas e tela de crash).
