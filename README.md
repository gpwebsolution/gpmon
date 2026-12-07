# GPMON

RPG de captura e batalha de criaturas em pixel art estilo Game Boy Color (tela lógica
**160×144**, proporção 10:9), feito 100% em **Dart + Flutter + Flame**.
Alvos: **Android, Windows e Linux**. Todos os sprites são pixel art gerados por script
e já estão incluídos em `assets/images/`.

## Identidade

- Marca, logo e ícone: arte **GPMON** em `assets/images/logo.png` e `assets/images/icon.png`.
- Fonte pixel: **Pixelify Sans** (`assets/fonts/`, licença SIL OFL em `OFL-PixelifySans.txt`).
- Android: `applicationId` **com.gpwebsolution.gpmon**, label **GPMON**, ícone
  adaptativo (com camada monochrome e versão redonda) e splash logo dedicado em
  `android/`; arte de loja em `assets/store/` (512×512 e 1024×500).

## Pré-requisitos
- Flutter estável recente (Dart >= 3.3): https://docs.flutter.dev/get-started/install
- **Linux:** `sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev`
- **Windows:** Visual Studio 2022 com a carga "Desenvolvimento para desktop com C++"
- **Android:** Android Studio + SDK (aceite licenças: `flutter doctor --android-licenses`)
- Habilite o desktop se necessário: `flutter config --enable-linux-desktop --enable-windows-desktop`

## Passo a passo

```bash
# 1) Dependências
flutter pub get

# 2) (opcional) Regenera android/, windows/ e linux/ se necessário.
#    As três pastas já estão versionadas e configuradas.
#    Linux/macOS:
bash tools/setup_platforms.sh
#    Windows (PowerShell):
#    powershell -ExecutionPolicy Bypass -File tools\setup_platforms.ps1
#    (equivale a: flutter create . --project-name gpmon --org com.gpwebsolution --platforms=android,windows,linux)

# 3) (opcional) Verificação
flutter analyze
flutter test

# 4) Rodar
flutter run -d linux
flutter run -d windows
flutter run -d <id-do-celular>      # veja os ids com: flutter devices

# 5) Compilar
JAVA_HOME=/snap/android-studio/current/jbr flutter build apk --debug
JAVA_HOME=/snap/android-studio/current/jbr flutter build apk --release
# saída: build/app/outputs/flutter-apk/app-release.apk
flutter build linux --release
flutter build windows --release
```

### Assinatura do APK de release

O build de release usa `android/key.properties` e o keystore apontado por ele.
Os dois são ignorados pelo git e **devem ser guardados em backup**; sem eles o
build cai nas chaves de debug. Para criar um keystore novo:

```bash
keytool -genkeypair -v -keystore android/gpmon-release.jks -storetype PKCS12 \
  -keyalg RSA -keysize 4096 -validity 10000 -alias gpmon
```

`android/key.properties`:

```properties
storePassword=SUA_SENHA
keyPassword=SUA_SENHA
keyAlias=gpmon
storeFile=../gpmon-release.jks
```

Confira a assinatura com
`apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk`
(o `apksigner` fica em `$ANDROID_HOME/build-tools/<versão>/`).

Para gerar o pacote da Play Store:

```bash
JAVA_HOME=/snap/android-studio/current/jbr flutter build appbundle --release
# saída: build/app/outputs/bundle/release/app-release.aab
```

Instalação por USB, MIUI/Xiaomi e envio para a Play Store estão em
[`docs/RELEASE_ANDROID.md`](docs/RELEASE_ANDROID.md).

## Versionamento e releases

A versão canônica fica em `pubspec.yaml` (`version: 1.0.0+1`). O `X.Y.Z` vira o
`versionName` e o número após `+` vira o `versionCode` do Android, lidos
automaticamente pelo Gradle do Flutter. O histórico fica em `CHANGELOG.md`.

- `X.Y.Z`: mude para `minor` em recursos novos e `patch` em correções.
- `+build`: incremente **sempre** antes de gerar um novo APK/AAB para evitar
  rejeição de atualização no Android/Play Store.
- O teste `test/version_test.dart` garante que `pubspec.yaml`, `CHANGELOG.md` e
  o Gradle continuem sincronizados.

## Controles
| Ação | Teclado | Android |
|---|---|---|
| Mover | Setas ou WASD | D-Pad na tela |
| Confirmar / Interagir | Z ou Espaço | Botão A |
| Cancelar | X, Esc ou Backspace | Botão B |
| Menu (START) | P | Botão START |
| Som rápido (SELECT) | Shift | Botão SELECT |
| Som liga/desliga | M | Opção **SOM** |

Nos desktops os controles de toque ficam ocultos; no Android aparecem automaticamente,
incluindo **START** e **SELECT** no estilo Game Boy. Em retrato, o mundo ocupa toda a
área acima do deck de controles (mostrando mais cenário em vez de tarjas) e os botões
crescem com a tela; em paisagem, ficam nas laterais. Na tela inicial (e no menu de pausa)
há as opções **TOQUE: SIM/NÃO** e **SOM: SIM/NÃO**; as duas preferências ficam salvas no
aparelho. Começar um novo jogo com save existente pede confirmação antes de apagar o
progresso.

## Como jogar
1. **Novo Jogo** → você acorda em casa e recebe um tutorial curto de controles.
   Vá à vila e entre no **Laboratório** (porta à direita). Dicas contextuais
   aparecem uma vez ao entrar em mapas-chave.
2. Fale com o Professor Carvalho e escolha seu inicial (Brasito/Fogo, Gotinha/Água, Folhinha/Planta).
3. Saia pela estrada ao norte para a **Rota 1**: grama alta = encontros aleatórios.
4. Em batalha: **LUTAR**, **MOCHILA** (itens/Esfera), **CRIATURA** (trocar), **FUGIR**.
5. Treinadores te desafiam ao ver você (Davi, Caio) e o **Líder Rocha** guarda o fim da rota.
6. Siga pela **Rota 2** até a **Cidade Brisa**; compre TMs na praça e desafie o
   **Ginásio Brisa** (Líder Maré) depois de vencer o **Líder Rocha**.
7. Com as duas insígnias, o portão da **Liga** ao norte da Cidade Brisa abre:
   vença os 4 **Elites** e o **Campeão** para ver o **Hall da Fama** e os **créditos**.
8. No pós-jogo, criaturas raras/lendário aparecem e o Campeão aceita **revanche**.
9. **Centro de Cura** (vila, porta embaixo à esquerda): fale com a enfermeira. Se todas as criaturas desmaiarem, você volta para lá.
10. **Menu (X/Esc)**: ver o time, usar Poções, ensinar TMs, **Salvar**, abrir
    **OPÇÕES**, voltar ao título.
11. **OPÇÕES** (título ou pausa): velocidade do texto, animações de batalha,
    paleta **GBC/GB**, controles de toque, volumes de som/música/efeitos,
    **remapeamento de teclas**, sensibilidade do **D-Pad**, **idioma PT/EN** e
    **acessibilidade** (contraste alto, fonte grande e flashes reduzidos).

Tipos: Fogo > Planta > Água > Fogo (2x de dano; o inverso 0.5x). Iniciais evoluem
no nível 12 e ganham a terceira forma no nível 32; outras linhas evoluem em níveis próprios.

## Batalha fiel ao Red
- **Fundo por contexto**: grama, água, caverna e ginásio/Liga usam fundos
  próprios (`assets/images/battle_bg_*.png`), cobrindo a tela sem moldura preta,
  com moldura/parallax leve e ambiente discreto por contexto.
- **Ritmo**: texto do golpe antes da animação; crítico e efetividade depois da
  barra de HP; status/atributos em seguida. Tudo em frames de 60 FPS.
- **Animações declarativas**: `assets/data/move_anims.json` descreve cada golpe
  (frames, impacto, projétil, partículas e átomos de som/tremor/flash). Golpes
  novos não exigem Dart; IDs desconhecidos usam uma animação de reserva.
- **Áudio**: manifesto em `assets/data/audio_manifest.json` (137 sons gerados por
  script), pool de 8 canais com prioridade, loop de HP baixo, jingles de
  vitória/nível/evolução/captura e BGM por área (cidade/floresta/caverna/liga)
  e por contexto de batalha (selvagem/treinador/líder/lendário). Cada cry tem
  forma própria por tipo e pitch/duração por estágio evolutivo; a mixagem usa
  ganho por grupo (BGM/jingle/SFX/cry/ambiente), fade na troca de área e SFX de
  UI dedicados (cursor/select/cancel/erro/save) e jingle próprio para criaturas raras.
- **Captura/evolução**: Esfera básica tipada pelo elemento da criatura; Grande/
  Ultra/Mestra têm paleta própria. Evolução com silhuetas alternadas e
  cancelamento por **B**.
- **Acessibilidade**: `battleAnimations:false` pula apenas visuais decorativos;
  textos, HP e SFX essenciais continuam. **A/B** acelera e corta sons
  decorativos (prioridade < 60). Em **OPÇÕES > ACESSO** há contraste alto,
  fonte grande e modo que reduz flashes fortes/inversões de tela.
- Detalhes e roteiro de teste: `docs/AUDIT_BATTLE_FX_AUDIO.md`.

## Lacunas conhecidas (vs. Pokémon Red)

O plano completo e a fila de tarefas ficam em `docs/PLANO_MESTRE.md` (seção 2.3
e Fases 20/24/25). Resumo do que **já existe** e do que **falta**:

- **Dinheiro e loja — existem.** `GameState.money` (inicial ¥3000, teto
  ¥999.999), recompensa por treinador com mensagem, +¥500 na primeira insígnia,
  `giveMoney` em scripts, saldo `¥` na pausa/mochila/slots e loja com
  comprar/vender, quantidade (1/10/tudo por SELECT), sortimento por insígnia,
  falta de dinheiro e item-chave não vendável. Falta: loja da Liga e SFX de
  moeda (F24-T5).
- **Pokébolas — 4 tipos.** Esfera (fator 12), Grande Esfera (8), Ultra Esfera
  (6) e Esfera Mestra (captura garantida, não comprável), com arte própria no
  arremesso, seleção na MOCHILA da batalha e ícone próprio na loja (F20-T2).
  Falta Safari Ball (F24-T1).
- **Itens — batalha completa, campo pendente.** 13 itens de cura/status/revive
  (poções, Restaurador Total, Antídoto, Cura Paralisia, Despertar, Cura
  Queimadura, Cura Gelo, Restaurador, Revive/Max Revive), 3 pedras e 11 TMs.
  Faltam Repelente, Corda de Fuga e Doce Raro (F24-T6) e usar medicines fora da
  batalha pela pausa (F26).
- **Imagens.** O tileset já tem 39 tiles (areia, caverna, madeira, costa,
  sombra e transições de caminho) e há 32 ícones de item + 8 insígnias usados
  na loja, mochila, batalha, recompensa e save. A tela de VS tem retrato
  ampliado (96×96) e fundo próprio por tipo de treinador; a batalha combina o
  bioma com fase do dia e chuva/neve; as criaturas têm sombra padronizada e
  idle de 2 frames. NPCs têm paletas próprias (lojista, marinheiro, minerador,
  guarda, elites etc.), itens no chão aparecem com o ícone real e placas/sinais
  têm arte animada. Faltam retratos exclusivos por personagem (F20/F25).
- **Áudio e animações.** Faltam SFX de moeda/uso de item, jingles de insígnia/
  item-chave, animação de uso de item/cura, registro na GPDex e polimento das
  BGMs (reverb/camadas) (F25).

## Estrutura
```
lib/game/   data.dart (tipos, golpes, espécies) · models.dart (criaturas, save) · battle.dart (motor de batalha)
            maps.dart · input.dart · controller.dart · world_game.dart (Flame)
            audio.dart + audio/ (serviço, backend e manifesto de áudio)
lib/ui/     overlays Flutter: title, dialog, battle, pause, loja, PC, GPDex, ending, touch_controls
lib/ui/fx/  atlas, frame clock, timeline, efeitos e animações declarativas de golpe
tools/      generate_assets.py (Pillow) · generate_battle_fx.py (FX/Esferas) · generate_audio.py (chiptune) · build_maps.py · setup_platforms.sh/.ps1
assets/images/  tiles.png, chars/, creatures/, logo.png, icon.png, fx/ (atlas gerado)
assets/audio/   BGMs, jingles, SFX e cries originais (WAV gerado por script)
assets/data/    JSON do jogo, incluindo audio_manifest.json e move_anims.json
assets/fonts/   Pixelify Sans (Regular/Bold) + licença OFL
android/    projeto Android configurado (applicationId com.gpwebsolution.gpmon)
linux/      runner Linux (janela 800x720)
windows/    runner Windows (janela 800x720)
.github/    workflow de CI (formatação, analyze e testes)
docs/       auditoria de animações/áudio, manual de teste, PLANO_MESTRE.md e PROMPT_APK.md
test/       testes unitários da lógica (tipos, batalha, evolução, save, áudio, loja, PC, GPDex, TMs, fade)
```

Para regenerar sprites e ícones: `pip install pillow && python3 tools/generate_assets.py`.
O script usa `assets/images/gpmon1.png` (arte da marca) para recriar `logo.png`, `icon.png`
e os ícones do Android quando presentes.

Para regenerar a trilha e os efeitos (sem dependências externas): `python3 tools/generate_audio.py`.
O script escreve os WAVs em `assets/audio/`, os cries procedurais por espécie e o
`assets/data/audio_manifest.json` (tipo, loop, volume e prioridade de cada som).
As animações de golpe ficam em `assets/data/move_anims.json`; o atlas/Esferas em
`assets/images/fx/` são gerados por `python3 tools/generate_battle_fx.py`.

## Problemas comuns
- *"No such file ... windows/"* ou `linux/`: as pastas já estão no repositório; se necessário, rode o passo 2 (`tools/setup_platforms.sh`).
- Linux sem janela/erro GTK: instale `libgtk-3-dev`.
- Android sem JDK: o build precisa de um **JDK completo** (com `jlink`). Se você tem o Android
  Studio, aponte `JAVA_HOME` para o JBR dele, por exemplo:
  `JAVA_HOME=/snap/android-studio/current/jbr flutter build apk --debug`.
- MIUI/Xiaomi com `INSTALL_FAILED_USER_RESTRICTED`: ative **Instalar via USB** nas Opções do
  desenvolvedor e, se continuar, instale manualmente:
  `adb push build/app/outputs/flutter-apk/app-debug.apk /data/local/tmp/gpmon.apk && adb shell pm install -r /data/local/tmp/gpmon.apk`.
- Se `flutter analyze` apontar alguma incompatibilidade de versão do Flame, ajuste `flame:` no `pubspec.yaml` e rode `flutter pub get`.

## Propriedade intelectual
A jogabilidade e a estrutura de RPG por turnos são livres, mas nomes, criaturas, sprites,
mapas, músicas e logos de terceiros são protegidos. Este projeto usa criaturas originais
(Brasito, Gotinha, Folhinha etc.). A arte da marca GPMON ainda contém elementos visuais
inspirados em Pokébola; para publicação comercial, substitua esses elementos por um
design próprio.
