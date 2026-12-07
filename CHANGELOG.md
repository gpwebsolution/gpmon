# Changelog

Todas as mudanças relevantes do GPMON. O formato segue o
[Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/) e o
[Versionamento Semântico](https://semver.org/lang/pt-BR/).

A versão canônica fica em `pubspec.yaml` (`version: X.Y.Z+build`): `X.Y.Z` vira
o `versionName` e o número após `+` vira o `versionCode` do Android.

## [1.0.0] - 2026-12-07

Build Android: `1`

Primeira versão completa e assinada para Android.

### Adicionado

- Exploração em pixel art 160x144 com mapas, NPCs, sinais, portas, grama alta,
  clima e ciclo dia/noite.
- Batalhas por turnos com tipos, status, críticos, captura por Esferas,
  evolução, variante rara (shiny), treinadores, ginásios, Liga, Elite e Campeão.
- GPDex, time, mochila, loja, TMs, PC, itens de cura/status, dinheiro e insígnias.
- Save em 3 slots com migração de formato v1→v2 e tela de título com resumo.
- Áudio original com BGM, SFX, cries e jingles, mixagem e volumes separados.
- Opções e acessibilidade: paletas GBC/GB, remapeamento de teclas, D-Pad,
  contraste alto, fonte grande, redução de flashes, i18n PT/EN e tutorial.
- Controles de toque e teclado com START/SELECT (P/Shift).
- Android com ícone adaptativo, splash, orientação e APK release assinado.

### Técnico

- `flutter analyze` limpo e 333 testes verdes, incluindo fluxo crítico,
  encontros, input, performance e goldens de HUD/telas.
- Assets de arte, áudio e mapas gerados por scripts em `tools/`.
