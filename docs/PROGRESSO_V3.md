# PROGRESSO — PROMPT GPMON V3

Atualizado em 2026-12-15 · Responsável: DeepSeek (opencode)
Fonte do plano: [`PROMPT_GPMON_V3.md`](PROMPT_GPMON_V3.md) (texto integral preservado).

Este documento marca, fase a fase (F40–F52), o que **já está feito**, o que
está **parcial** e o que **falta**, para retomar o trabalho sem reler o prompt
inteiro. O estado detalhado do dia continua em [`STATUS.md`](STATUS.md).

**Branch:** `red-replica` · **Versão:** `2.0.0+1` · **Testes:** 855 verdes
(`dart format .` limpo, `flutter analyze` 0 issues).

---

## Situação por fase

| Fase | Tema | Situação | Observação |
|---|---|---|---|
| F40 | Preparação, limpeza e política de assets | **Feito (adaptado)** | Baseline verificado; D13 (repo privado, assets versionados) registrada. Passos destrutivos antigos (apagar `assets/images/pokemon/`) **não** foram executados: a pasta hoje é usada pelo runtime. |
| F41 | Pipeline de sprites nativos (frente/costas/ícone) | **Parcial** | Frente (56×56) e costas (32×32→64×64) nativas de `gfx/pokemon/` importadas e ligadas por `Species.dex`. Faltam ícones 16×16 nativos (`gfx/pokemon/icons/`). |
| F42 | Dados das 151 espécies | **Feito** | `species.json` Gen 1, curvas EXP, evoluções, learnsets, dex, iniciais/rival. Evolução por troca via **Cabo Link** (D15). |
| F43 | Golpes (165) e efeitos de Gen 1 | **Feito** | 165 golpes + 20 efeitos adiados ligados ao `Battle` (ver `STATUS.md`). |
| F44 | Motor de batalha Gen 1 | **Quase feito** | `lib/core` Gen 1 jogável; Gen 3 isolado/fora do fluxo. Falta varredura final de símbolos Gen 3. |
| F45 | Itens, TMs/HMs, lojas | **Parcial** | Itens/medicina/bolas data-driven; `link_cable` novo. TMs/HMs e estoques de loja ainda a fechar/validar item a item. |
| F46 | Treinadores e encontros selvagens | **Parcial** | 334 treinadores de mapa ligados a classe/party/evento; encontros Gen 1. **Retratos nativos de treinador pendentes (P-04).** |
| F47 | Interface de batalha e GPDex fiéis | **Parcial** | Layout 56/64, goldens de batalha regenerados. HUD/menus/GPDex a refinar conforme Red. |
| F48/F49 | Mundo: Kanto do Red | **Em andamento** | 222 mapas em `assets/maps/gen1/`, conexões contínuas (D16), campo (Corte/Força/Surf/Flash/barrancos/spinners), scripts Gen 1. Campanha ponta a ponta e eventos ainda em curso. |
| F50 | Áudio (gritos/efeitos/músicas) | **Pendente/Parcial** | Hoje é síntese atual; falta o renderizador fiel das 4 vozes do GB a partir de `audio/` (D14). |
| F51 | Animações de golpe e captura | **Parcial** | Motor `Timeline/FxLayer` existe; fidelidade a `data/battle_anims` pendente. |
| F52 | Docs, QA final e release | **Pendente** | Versão ainda `2.0.0+1` (alvo `2.0.0+3`); QA em aparelho e release por ABI a fazer. |

---

## Decisões registradas (ver `DECISOES.md`)

- **D13** — Assets de terceiros (sprites/mapas/áudio derivados do pokered) ficam
  **versionados no repositório privado**; APK por sideload, sem loja.
- **D14** — Áudio por **síntese fiel** das 4 vozes do Game Boy a partir de
  `audio/` e `cries.asm`; nenhum arquivo de áudio de terceiros no repo.
- **D15** — Evolução por troca no single-player via item reutilizável
  **Cabo Link** (`link_cable`).
- **D16** — Conexões de mapa com **transição contínua** nas bordas (já
  implementado em `world_game.dart`).

---

## Entregue nesta sessão

- Importador nativo em `tools/import_assets.py` (`--pokered`): 151 frentes +
  151 costas em `assets/images/pokemon/{front,back}/`, manifesto com
  `pokeredCommit`, galeria regenerada.
- Runtime: `Species.dex`/`dexName`; getters `frontAsset`/`backAsset`/`iconAsset`
  por número da Dex; `Gen1Adapter` preenche `dex`.
- Batalha 56/64 (`BattleLayout`, `battle_overlay.dart`); goldens de batalha
  regenerados.
- D15: `Item.isLinkCable`, `Species.tradeEvolution`, `EvolutionLogic.useStone`
  generalizado, `Gen1DataLoader.linkCable`, item inicial, fluxo na mochila,
  strings PT/EN; `test/trade_evolution_test.dart` (6 testes).
- Testes: 847 → **855**. Docs: `STATUS.md`, `DECISOES.md` (D13–D16),
  `FONTES.md`, `PENDENCIAS.md`.
- Prompt integral salvo em `docs/PROMPT_GPMON_V3.md`.

## Arquivos alterados (não commitados)

`assets/images/pokemon/` (frente/costas/manifesto/galeria),
`assets/data/strings_{pt,en}.json`, `lib/game/data/{models,gen1_adapter,gen1_loader}.dart`,
`lib/game/{evolution_logic,models}.dart`, `lib/ui/pause_overlay.dart`,
`lib/ui/battle/{battle_layout,battle_scene}.dart`, `lib/ui/battle_overlay.dart`,
`test/{trade_evolution,pokemon_assets,gen1_loader}_test.dart`,
`test/goldens/battle/*.png`, `pubspec.yaml`, docs acima.

---

## Próximos passos sugeridos

1. **Retratos nativos de treinador** (P-04): importar `gfx/trainers/*.png`
   (56×56), ligar por `Gen1TrainerClass.number` (ordem de
   `data/trainers/pic_pointers_money.asm`).
2. **F50 áudio fiel** (D14): `tools/gb_sound.py` + renderizador de
   `audio/music`, `cries.asm`, `audio/sfx`.
3. **F41 ícones 16×16** nativos (`gfx/pokemon/icons/`).
4. **F45** TMs/HMs e estoques de loja item a item.
5. **F52** versão `2.0.0+3`, QA em aparelho e release por ABI.

> Regra combinada: uma tarefa por vez; `dart format .` → `flutter analyze` →
> `flutter test --concurrency=1`; atualizar `STATUS.md` (PARADO EM); **não
> commitar** sem pedido explícito.
