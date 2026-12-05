# Lumina Quest

RPG de captura e batalha de criaturas estilo Game Boy Color, feito 100% em **Dart + Flutter + Flame**.
Android, Windows e Linux. Todos os sprites são pixel art gerados por script (já incluídos em `assets/images/`).

## Pré-requisitos
- Flutter estável recente (Dart >= 3.3): https://docs.flutter.dev/get-started/install
- **Linux:** `sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev`
- **Windows:** Visual Studio 2022 com a carga "Desenvolvimento para desktop com C++"
- **Android:** Android Studio + SDK (aceite licenças: `flutter doctor --android-licenses`)
- Habilite o desktop se necessário: `flutter config --enable-linux-desktop --enable-windows-desktop`

## Passo a passo

```bash
# 1) Entre na pasta onde você extraiu o zip (onde está este README)

# 2) Gera as pastas android/ windows/ linux/ (o zip contém só o código e assets)
#    Linux/macOS:
bash tools/setup_platforms.sh
#    Windows (PowerShell):
#    powershell -ExecutionPolicy Bypass -File tools\setup_platforms.ps1
#    (equivale a: flutter create . --platforms=android,windows,linux)

# 3) Dependências
flutter pub get

# 4) (opcional) Verificação
flutter analyze
flutter test

# 5) Rodar
flutter run -d linux
flutter run -d windows
flutter run -d <id-do-celular>      # veja os ids com: flutter devices

# 6) Compilar
flutter build apk --release         # saída: build/app/outputs/flutter-apk/app-release.apk
flutter build linux --release
flutter build windows --release
```

## Controles
| Ação | Teclado | Android |
|---|---|---|
| Mover | Setas ou WASD | D-Pad na tela |
| Confirmar / Interagir | Z, Enter ou Espaço | Botão A |
| Cancelar / Menu | X, Esc ou Backspace | Botão B |

Nos desktops os controles de toque ficam ocultos; no Android aparecem automaticamente.
Na tela inicial (e no menu de pausa) há a opção **TOQUE: SIM/NÃO** para alternar.

## Como jogar
1. **Novo Jogo** → você acorda em casa. Vá à vila e entre no **Laboratório** (porta à direita).
2. Fale com o Professor Carvalho e escolha seu inicial (Brasito/Fogo, Gotinha/Água, Folhinha/Planta).
3. Saia pela estrada ao norte para a **Rota 1**: grama alta = encontros aleatórios.
4. Em batalha: **LUTAR**, **MOCHILA** (Poção/Esfera), **CRIATURA** (trocar), **FUGIR**.
5. Treinadores te desafiam ao ver você (Davi, Caio) e o **Líder Rocha** guarda o fim da rota.
6. **Centro de Cura** (vila, porta embaixo à esquerda): fale com a enfermeira. Se todas as criaturas desmaiarem, você volta para lá.
7. **Menu (X/Esc)**: ver o time, usar Poções, **Salvar**, alternar toque, voltar ao título.

Tipos: Fogo > Planta > Água > Fogo (2x de dano; o inverso 0.5x). Evolução no nível 12.

## Estrutura
```
lib/game/   data.dart (tipos, golpes, espécies) · models.dart (criaturas, save) · battle.dart (motor de batalha)
            maps.dart · input.dart · controller.dart · world_game.dart (Flame)
lib/ui/     overlays Flutter: title, dialog, battle, pause, touch_controls
tools/      generate_assets.py (Pillow) · setup_platforms.sh/.ps1
assets/images/  tiles.png, chars/, creatures/, ícones
test/       testes unitários da lógica (tipos, batalha, evolução, save)
```
Para regenerar sprites: `pip install pillow && python3 tools/generate_assets.py`.

## Problemas comuns
- *"No such file ... android/"*: rode o passo 2 (`flutter create . --platforms=...`).
- Linux sem janela/erro GTK: instale `libgtk-3-dev`.
- Se `flutter analyze` apontar alguma incompatibilidade de versão do Flame, ajuste `flame:` no `pubspec.yaml` e rode `flutter pub get`.
