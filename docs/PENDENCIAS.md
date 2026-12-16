# PENDÊNCIAS — o que só o autor pode fornecer / decisões em aberto

Atualizado em 2026-12-15 · Responsável: DeepSeek (opencode)

## Recursos que só o autor pode fornecer (Fase 3+)

| # | Item | Caminho esperado | Fallback enquanto não chega |
|---|---|---|---|
| P-01 | Sprites **frente** Red/Blue nativos (56×56, 4 tons) | `assets_src/pokemon_front/001.png … 151.png` | **Resolvido:** `tools/import_assets.py --pokered` importa os 151 originais de `gfx/pokemon/front/` (fundo externo transparente, base alinhada em 56×56). |
| P-02 | Sprites **costas** (32×32, 4 tons) | `assets_src/pokemon_back/001.png … 151.png` | **Resolvido:** costas nativas de `gfx/pokemon/back/` (32×32), exibidas em 64×64. |
| P-03 | Músicas do Red em OGG/MP3 | `assets_src/audio/<nome>.ogg` | **Parcial:** os 151 gritos já são sintetizados de `cries.asm`/`audio/sfx` por `tools/render_cries.py`; faltam músicas e SFX de `audio/music`/`audio/sfx`. |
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
- **D-03 — resolvido:** saves ≤ v4 não são migrados; são apagados na leitura e
  a tela inicial avisa, deixando o jogador começar um save novo sem crash.
- **D-10** — O gerador usa a variante do **Pokémon Red** quando o asm tem
  `IF DEF(_RED)`/`IF DEF(_BLUE)` (Route 2/22 etc.). Blue pode virar opção depois.
- **D-11 — extração feita:** as 151 entradas estão em
  `species.json → dex.textPages` e as 322 falas de treinador em
  `trainer_dialogue.json`. A tradução pt-BR fica para P3.
- **D-13 — resolvido:** NPCs e placas dos mapas Gen 1 usam os textos de
  `pokeazul-ptbr` quando o gerador roda com `--ptbr` (393 NPCs com fala).
- **D-14 — resolvido em parte:** lojas (14) e enfermeiras (13) já têm papel e
  os 12 encontros estáticos (`staticSpecies`) já iniciam batalha. Os scripts de
  efeito ganharam fonte real (25 rotinas em `assets/scripts/gen1/` com
  `script_bindings.json`), incluindo escolhas SIM/NÃO e placas; faltam trocas,
  coins e chamadas customizadas. **P2-T2c:** o app já sobe na Gen 1
  (`main.dart`), começa em `reds_house_2f` e o Oak entrega o inicial; falta
  aposentar a v1 (testes e dados legados) e regenerar a arte de itens.
- **D-15** — Scripts com trocas de itens/Pokémon, coins, `CheckEitherEventSet`,
  `GivePokemon` dinâmico, leitura de coordenadas ou chamadas customizadas são
  descartados de propósito (o tradutor é conservador) até serem modelados no
  runtime.
- **D-12 — resolvido:** os 20 efeitos de golpe que dependiam de estado de
  batalha estão ligados ao `Battle`: Charge (dois turnos), Disable, Fly (fora
  de alcance), Focus Energy, Haze, Leech Seed, Light Screen, Mist, Rage,
  Reflect, Substitute, Thrash/Petal Dance, Bide, Conversion, Metronome, Mimic,
  Mirror Move, Whirlwind/Roar/Teleport, Transform e trapping. A matemática
  pura fica em `lib/core/volatile_gen1.dart` e `move_effect_gen1.dart`. Os
  efeitos declarativos simples também foram ligados ao motor: dano fixo, OHKO,
  Explosion/Selfdestruct, Hyper Beam (recarga), Jump Kick, Swift, flinch,
  Recover/Softboiled/Rest e Pay Day.
