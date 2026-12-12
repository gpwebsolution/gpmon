# PENDÊNCIAS — o que só o autor pode fornecer / decisões em aberto

Atualizado em 2026-12-11 · Responsável: DeepSeek (opencode)

## Recursos que só o autor pode fornecer (Fase 3+)

| # | Item | Caminho esperado | Fallback enquanto não chega |
|---|---|---|---|
| P-01 | Sprites **frente** Red/Blue nativos (56×56, 4 tons) | `assets_src/pokemon_front/001.png … 151.png` | Recuperar dos RG em `assets_src/pokemon_raw/` (`recover_native_sprite.py`) e marcar `placeholder=true`. |
| P-02 | Sprites **costas** (32×32, 4 tons) | `assets_src/pokemon_back/001.png … 151.png` | Espelhar/escurecer a frente para 32×32, marcado placeholder. |
| P-03 | Músicas do Red em OGG/MP3 | `assets_src/audio/<nome>.ogg` | Sintetizador de 4 canais do GB a partir de `audio/` do pokered. |
| P-04 | Retratos de treinador nativos (56×56) | `assets_src/trainers/` | Usar os retratos RG como referência e redesenhar. |

Regra: o pipeline **precisa** que os arquivos existam no caminho acima, com o
nome exato. Enquanto não existirem, o jogo roda com placeholders sem quebrar.

## Decisões em aberto

Ver [`PLANO.md`](PLANO.md) e [`DECISOES.md`](DECISOES.md).

## Dívida técnica rastreada

- **D-01** — `assets/images/items/` e `assets/images/fx/` têm 14 PNGs com alpha
  parcial. Serão refeitos na Fase 3; `tools/check_assets.py` emite aviso.
- **D-02** — Fantasma→Psíquico: **confirmado 0×** em
  `data/types/type_matchups.asm` (`GHOST, PSYCHIC_TYPE, NO_EFFECT`). Não é
  mais pendência; implementado em `lib/core/type_chart.dart` e testado.
- **D-03** — Antigos saves (≤ v4) não serão migrados; o jogo deve avisar e
  iniciar um save novo sem crash.
- **D-10** — O gerador usa a variante do **Pokémon Red** quando o asm tem
  `IF DEF(_RED)`/`IF DEF(_BLUE)` (Route 2/22 etc.). Blue pode virar opção depois.
- **D-11** — O texto da Pokédex ainda não é extraído/traduzido; só categoria,
  altura e peso entram em `species.json`. Tradução fica para P3.
- **D-12** — 20 efeitos de golpe dependem de estado de batalha (Bide, Charge,
  Conversion, Disable, Fly, Focus Energy, Haze, Leech Seed, Light Screen,
  Metronome, Mimic, Mirror Move, Mist, Rage, Reflect, Substitute,
  Whirlwind/Roar/Teleport, Thrash/Petal Dance, Transform, trapping). A
  matemática dos demais 48 já está em `lib/core/move_effect_gen1.dart`; estes
  20 serão ligados ao motor de batalha na Fase 3.
