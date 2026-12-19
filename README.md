# GPMON

Recriação de **Pokémon Red** (Game Boy, Gen 1) em **Dart + Flutter + Flame**,
com tela lógica fixa de **160×144**, texto em **pt-BR**, alvo principal
**Android (APK por ABI)** e alvos secundários Windows, Linux e navegador.

> **Estado:** runtime Gen 1 completo e conteúdo v1 aposentado. As Fases V4
> 1–6 do branch `red-replica` estão concluídas e commitadas (Modo Teste,
> raridade/GPDex, paletas SGB por mapa, batalha sem verde, paletas do Red/Blue
> e auditoria `audit_green.py`); a versão é `2.0.0+5` e a suíte tem **1008
> testes verdes**. Restam apenas o QA manual em aparelho Android real e o
> release assinado por ABI ([`docs/QA_DEVICE.md`](docs/QA_DEVICE.md)). O
> andamento real fica em [`docs/STATUS.md`](docs/STATUS.md); não declare
> "pronto" sem `flutter analyze` + `flutter test` verdes.

## Regras do projeto

- **Red estrito:** um único conjunto de regras (Gen 1), sem flags "Gen 3".
- **Fonte de verdade dos dados:** disassembly
  [`pret/pokered`](https://github.com/pret/pokered). Nada é inventado de
  memória; divergências vão para [`docs/DECISOES.md`](docs/DECISOES.md).
- **Dados antes de código:** espécies, golpes, itens, treinadores, encontros,
  mapas e textos são arquivos de dados gerados por `tools/`.
- **Arte real:** sprites do Red (frente 56×56, costas 32×32, 4 tons), nunca
  pixel art inventada nem reamostragem suavizada.
- **Determinismo:** todo RNG passa por uma interface com seed, para testes.

## Identidade e marca

- Marca **GPMON** fornecida pelo autor em `brand/gpmon.png`
  (1536×1024). A logo do jogo é `assets/images/logo.png` (1024×683) e o ícone
  `brand/icon.png`. Derivados só via `tools/generate_brand.py`
  (LANCZOS, alpha preservado), sempre a partir do original. **Proibido**
  reamostrar, recomprimir com perda ou rebaixar a logo.
- A tela de espera usa uma **Pokébola** estilo Red, gerada por
  `tools/make_pokeball.py` (`assets/images/pokeball.png` + `splash_logo.png`).
- Fonte: fonte bitmap do Game Boy (atlas de glifos), com acentos pt-BR
  desenhados no mesmo estilo. A antiga Pixelify Sans será removida.
- Android: `applicationId` **com.gpwebsolution.gpmon**, rótulo **GPMON**.

## Pré-requisitos

- Flutter estável recente (Dart >= 3.3).
- **Linux:** `clang cmake ninja-build pkg-config libgtk-3-dev libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev`.
- **Windows:** Visual Studio 2022 com carga C++ para desktop.
- **Android:** Android Studio + SDK (aceite as licenças).
- **Ferramentas de dados/arte:** Python 3 com Pillow.

## Rodar, testar e auditar

```bash
flutter pub get
dart format .
flutter analyze
flutter test --concurrency=1
python3 tools/check_assets.py      # referências, órfãos, alpha e paleta
python3 tools/audit_green.py       # verde por engano e paletas DMG
flutter run -d <id-do-celular>     # flutter devices para listar
```

## Compilar

```bash
# Android (release, uma variante por ABI, ofuscado)
flutter build apk --release --split-per-abi --obfuscate \
  --split-debug-info=build/symbols

# Desktop
flutter build linux --release
flutter build windows --release
```

Assinatura, sideload (inclui MIUI/Xiaomi) e tamanhos ficam em
[`docs/RELEASE_ANDROID.md`](docs/RELEASE_ANDROID.md). A versão canônica está em
`pubspec.yaml`; `test/version_test.dart` mantém `pubspec.yaml`, `CHANGELOG.md`
e o Gradle sincronizados.

## Controles

| Ação | Teclado | Toque |
|---|---|---|
| Mover | setas / WASD | D-Pad |
| A / confirmar | Z / Enter | botão A |
| B / voltar | X / Shift | botão B |
| Menu START | Enter | START |
| Menu SELECT | Backspace | SELECT |

O layout responsivo (retrato e paisagem), gamepad e remapeamento estão
descritos em [`docs/ARQUITETURA.md`](docs/ARQUITETURA.md) e
[`docs/TESTES.md`](docs/TESTES.md).

## Documentação

| Documento | Conteúdo |
|---|---|
| [STATUS](docs/STATUS.md) | fase/tarefa atual e "parado em" |
| [ROADMAP](docs/ROADMAP.md) | situação das fases F40–F52 e pendências |
| [QA_DEVICE](docs/QA_DEVICE.md) | checklist de QA manual em Android real |
| [PROGRESSO_V3](docs/PROGRESSO_V3.md) | histórico detalhado das fases F40–F52 |
| [PLANO](docs/PLANO.md) | dúvidas que dependem do autor |
| [ARQUITETURA](docs/ARQUITETURA.md) | camadas, pastas e refatorações |
| [REGRAS_GEN1](docs/REGRAS_GEN1.md) | fórmulas e mecânicas do Red |
| [DADOS](docs/DADOS.md) | origem e regeneração dos JSON |
| [MAPAS](docs/MAPAS.md) | Kanto, warps e progressão |
| [ARTE](docs/ARTE.md) | pipeline de sprites e inventário |
| [AUDIO](docs/AUDIO.md) | música, SFX e gritos |
| [TESTES](docs/TESTES.md) | estratégia e critérios de aceite |
| [RELEASE_ANDROID](docs/RELEASE_ANDROID.md) | build, assinatura e sideload |
| [GLOSSARIO](docs/GLOSSARIO.md) | termos EN → PT |
| [FONTES](docs/FONTES.md) | fontes e direitos autorais |
| [DECISOES](docs/DECISOES.md) | decisões de design (D#) |
| [BUGS_ORIGINAIS](docs/BUGS_ORIGINAIS.md) | bugs da Gen 1 mantidos |
| [PENDENCIAS](docs/PENDENCIAS.md) | o que só o autor pode fornecer |

## Direitos autorais

Pokémon, nomes, sprites, músicas e mapas pertencem a Nintendo / Game Freak /
The Pokémon Company. Este é um projeto de fã, sem fins comerciais, distribuído
por **sideload** (sem Play Store). O app **não** usa a marca "Pokémon" no nome,
ícone ou loja. Recomenda-se repositório **privado** para reduzir risco de
takedown. A origem de cada asset está em [`docs/FONTES.md`](docs/FONTES.md).
