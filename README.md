# GPMON

RPG de captura e batalha de criaturas em pixel art estilo Game Boy Color (tela
lógica **160×144**), feito 100% em **Dart + Flutter + Flame**. Alvo principal
**Android** (APK), com runners para Windows e Linux. Todos os sprites são pixel
art original gerado por script.

## Identidade

- Marca **GPMON**: logo oficial fornecida pelo autor em
  `assets/brand/gpmon.png` (letras amarelas, contorno azul, esfera
  vermelha/branca e energia azul). O logo do jogo fica em
  `assets/images/logo.png`, o ícone em `assets/brand/icon.png` e o material de
  loja em `assets/store/`. Os derivados são gerados por
  `tools/generate_brand.py` com redimensionamento LANCZOS, preservando a
  proporção e a transparência.
- Fonte pixel: **Pixelify Sans** (`assets/fonts/`, licença SIL OFL).
- Android: `applicationId` **com.gpwebsolution.gpmon**, ícone adaptativo e
  splash em `android/`; capturas e textos de loja em `assets/store/`.

## Pré-requisitos

- Flutter estável recente (Dart >= 3.3).
- **Linux:** `clang cmake ninja-build pkg-config libgtk-3-dev libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev`
- **Windows:** Visual Studio 2022 com carga C++ para desktop.
- **Android:** Android Studio + SDK (aceite as licenças).

## Rodar e testar

```bash
flutter pub get
dart format .
flutter analyze
flutter test --concurrency=1
flutter test --coverage --concurrency=1
dart run tools/check_coverage.dart   # portão de cobertura (CI)
flutter run -d <id-do-celular>       # flutter devices para listar
```

## Compilar

```bash
JAVA_HOME=/snap/android-studio/current/jbr flutter build apk --debug
JAVA_HOME=/snap/android-studio/current/jbr flutter build apk --release \
  --split-per-abi --obfuscate --split-debug-info=build/symbols
flutter build linux --release
flutter build windows --release
```

Os APKs por ABI ficam em ~10 MB (nativas comprimidas no pacote); detalhes em
[`docs/RELEASE_ANDROID.md`](docs/RELEASE_ANDROID.md).

Assinatura, sideload (incluindo MIUI/Xiaomi) e Play Store ficam em
[`docs/RELEASE_ANDROID.md`](docs/RELEASE_ANDROID.md). A versão canônica está em
`pubspec.yaml` (`version: X.Y.Z+build`); `test/version_test.dart` mantém
`pubspec.yaml`, `CHANGELOG.md` e o Gradle sincronizados.

## Controles

| Ação | Teclado | Android |
|---|---|---|
| Mover | Setas ou WASD | D-Pad na tela |
| Confirmar / Interagir | Z ou Espaço | Botão A |
| Cancelar | X, Esc ou Backspace | Botão B |
| Menu (START) | P | Botão START |
| Som rápido (SELECT) | Shift | Botão SELECT |
| Som liga/desliga | M | Opção **SOM** |

Nos desktops os controles de toque ficam ocultos; no Android aparecem
automaticamente. Em retrato, o mundo ocupa a área acima do deck; em paisagem,
os botões ficam nas laterais.

## Como jogar (resumo)

1. **Novo Jogo** → tutorial curto em casa; vá à vila e entre no **Laboratório**.
2. Fale com o Professor e escolha o inicial (Fogo/Água/Planta).
3. Estrada ao norte → **Rota 1** (grama alta = encontros); vença os treinadores
   e o **Líder Rocha**.
4. **Rota 2** → **Cidade Brisa**: loja, TMs e **Ginásio Brisa** (Líder Maré).
5. Com duas insígnias, o portão da **Liga** abre: vença os 4 **Elites** e o
   **Campeão** para o **Hall da Fama** e os créditos.
6. **Menu (X/Esc)**: time, itens, TMs, **Salvar**, **OPÇÕES**, título.
   **OPÇÕES**: texto, animações, paleta GBC/GB, toque, volumes, idioma PT/EN,
   acessibilidade, remapeamento de teclas e sensibilidade do D-Pad.
7. **Centro de Cura**: enfermeira cura o time; PC organiza caixas; se tudo
   desmaiar você volta para lá.

Tipos: Fogo > Planta > Água > Fogo (2x; inverso 0.5x). Iniciais evoluem no nível
12 e ganham a terceira forma no nível 32.

## Estrutura

```
lib/game/   data.dart (tipos/golpes/espécies) · models.dart (criaturas/save)
            battle.dart (motor) · maps.dart · input.dart · controller.dart
            world_game.dart (Flame) · audio.dart + audio/
lib/ui/     overlays Flutter (title, new_game_intro, dialog, battle, pause, PC,
            ending, touch_controls) · ui/fx/ (atlas, FrameClock, Timeline, FX)
tools/      generate_assets.py · generate_brand.py · generate_store.py
            generate_battle_fx.py · generate_audio.py · build_maps.py ·
            check_coverage.dart · setup_platforms.sh/.ps1
assets/     images/ · audio/ · data/ · maps/ · scripts/ · fonts/ · store/
test/       suíte unitária e de widgets (612 testes)
```

## Regenerar assets

```bash
python3 tools/build_maps.py
python3 tools/generate_assets.py     # requer Pillow
python3 tools/generate_brand.py      # logo, ícone, splash e esferas
python3 tools/generate_store.py      # capturas de loja a partir dos goldens
python3 tools/generate_battle_fx.py
python3 tools/generate_audio.py
```

Nunca edite PNG/OGG/JSON gerados à mão: ajuste o script e regenere.

## Documentação do projeto

- [`docs/STATUS.md`](docs/STATUS.md) — estado atual e onde retomar.
- [`docs/ROADMAP.md`](docs/ROADMAP.md) — fases concluídas e pendentes.
- [`docs/DECISOES.md`](docs/DECISOES.md) — decisões de design arqitetural.
- [`docs/QA_DEVICE.md`](docs/QA_DEVICE.md) — checklist em aparelho real.
- [`docs/MANUAL_TEST.md`](docs/MANUAL_TEST.md) — roteiro de teste manual.

## Propriedade intelectual

A jogabilidade de RPG por turnos é livre, mas nomes, criaturas, sprites, mapas,
músicas e logos de terceiros são protegidos. Este projeto usa criaturas
originais (Brasito, Gotinha, Folhinha etc.). Replique mecânicas e sensação, não
arte/marca da Nintendo.
