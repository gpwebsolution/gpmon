# Changelog

Todas as mudanças relevantes do GPMON. O formato segue o
[Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/) e o
[Versionamento Semântico](https://semver.org/lang/pt-BR/).

A versão canônica fica em `pubspec.yaml` (`version: X.Y.Z+build`): `X.Y.Z` vira
o `versionName` e o número após `+` vira o `versionCode` do Android.

## [2.0.0] — em desenvolvimento

Build Android: `1`

Reescrita do projeto como **réplica do Pokémon Red (Gen 1)**. A versão 1.x
(100 criaturas originais, regras Gen 3) fica congelada na tag
`gpmon-v1.1.0-baseline`.

### Fase 0 — Baseline e higiene

- Baseline registrada: Flutter 3.47.7, 620 testes verdes, `flutter analyze`
  limpo.
- `assets/images/pokemon/` (42 MB) movida para `assets_src/pokemon_raw/`
  (fora do bundle) e 213 arquivos de lixo removidos; inventário em
  `docs/ARTE.md`.
- `lib/game/preload.dart` deixou de varrer o `AssetManifest`; agora usa uma
  allowlist explícita de UI.
- Novo `tools/check_assets.py`.
- `coverage/`, `test/failures/` e `tools/__pycache__` removidos do
  versionamento.

### Fase 2 — Núcleo Gen 1 (em andamento)

- `lib/core/`: RNG determinístico, tabela de tipos (82 entradas do pokered),
  estágios, stats/DVs/Stat Exp, dano, captura e as 6 curvas de experiência.
- 39 testes novos em `test/core/`.
- `tools/build_data_from_pokered.py`: gera `assets/data/gen1/` (151 espécies,
  165 golpes, tipos/matchups, 83 itens + 55 máquinas, 47 treinadores, 58 áreas
  selvagens) direto do pokered, de forma determinística.
- `tools/verify_parity.py`: regenera, compara e valida referências cruzadas.
- `test/gen1_data_test.dart` (11 testes): schema + paridade com `lib/core/`.
- `lib/core/status_gen1.dart`: sono, veneno/tóxico, queimadura, congelamento,
  paralisia e confusão conforme `core.asm`/`effects.asm`.
- `lib/core/turn_order_gen1.dart`: Quick Attack/Counter e desempate 128/256.
- 20 testes novos de status/ordem de turno.
- `lib/core/move_effect_gen1.dart`: matemática dos efeitos dos 165 golpes —
  status/stat/flinch/confusão com os limites exatos do pokered, multi-hit,
  dano fixo, OHKO, recuo/dreno/cura, Pay Day e flags. Efeitos dependentes de
  estado de batalha ficam em `deferredEffects` (Fase 3).
- 27 testes novos de efeitos; suíte em **721 verdes**.

### Fase 1 — Documentação

- Documentação antiga apagada e reescrita do zero, orientada ao Pokémon Red.
- Cabeçalho de plano (`docs/PLANO.md`), decisões, fontes, glossário e
  pendências.
- Versão do projeto elevada para 2.0.0+1.
