# GPMON — build e sideload (Android)

Guia curto para gerar e distribuir o Android. A distribuição é feita por
**APK (sideload)**; o jogo **não vai para a Play Store**, então não geramos AAB.
A versão canônica fica em `pubspec.yaml` (`version: X.Y.Z+build`, hoje
**1.1.0+2**) e o histórico em `CHANGELOG.md`.

## Pré-requisitos

- Flutter estável e Android SDK (`platform-tools`, `build-tools`).
- JDK 17 completo. Com Android Studio:
  `export JAVA_HOME=/snap/android-studio/current/jbr`
  (ou ajuste para o `jbr` da sua instalação). Sem Android Studio, instale o
  Temurin 17 em `~/.jdks/` e exporte `JAVA_HOME=~/.jdks/jdk-17.*`.
- Keystore de release + `android/key.properties` (ambos ignorados pelo git).
  Veja a seção **Assinatura do APK de release** no `README.md`.

## Build

```bash
export JAVA_HOME=/snap/android-studio/current/jbr

flutter build apk --debug
flutter build apk --release --split-per-abi \
  --obfuscate --split-debug-info=build/symbols
```

O release por ABI usa `packaging.jniLibs.useLegacyPackaging = true` em
`android/app/build.gradle.kts`: as bibliotecas nativas vão comprimidas dentro
do APK e são extraídas na instalação, reduzindo muito o arquivo. Medido em
2026-12 (Flutter 3.47.7, `--split-per-abi`, versão 1.1.0+2):

| APK | Tamanho | Uso |
|---|---|---|
| `app-armeabi-v7a-release.apk` | 11,7 MB | celulares antigos de 32 bits |
| `app-arm64-v8a-release.apk` | 12,2 MB | celulares modernos de 64 bits (recomendado) |
| `app-x86_64-release.apk` | 12,4 MB | emulador Android no PC |

O `--split-per-abi` soma um código por ABI ao `versionCode`: armeabi-v7a=1002,
arm64-v8a=2002 e x86_64=4002. O arquivo `info.txt` em
`build/app/outputs/flutter-apk/` resume esse mapeamento. Não geramos APK
universal nem AAB.

Saídas:

| Artefato | Caminho |
|---|---|
| APK debug | `build/app/outputs/flutter-apk/app-debug.apk` |
| APK release por ABI | `build/app/outputs/flutter-apk/app-<abi>-release.apk` |

## Splash, ícones e orientação

- Marca **GPMON**: logo oficial fornecida pelo autor em `assets/brand/gpmon.png`
  (letras amarelas, contorno azul, esfera vermelha/branca e energia azul),
  gerada por `tools/generate_brand.py` em `assets/images/logo.png` e
  `assets/brand/`.
- Ícone adaptativo normal, redondo e camada `monochrome` (Android 13+) em cinco
  densidades; XMLs em `mipmap-anydpi-v26/` e `mipmap-anydpi-v33/`. O emblema do
  foreground (logo GPMON) fica dentro da zona segura de 66dp, então a máscara do
  launcher não corta partes da arte.
- Splash dedicado em `drawable-<densidade>/splash_logo.png`, centralizado em
  retrato e paisagem, com tema Android 12+ (`values-v31`) usando
  `windowSplashScreenAnimatedIcon`.
- O app **não trava a orientação**: o manifest não define
  `android:screenOrientation` e o activity trata mudanças de `orientation` e
  `screenSize`. Retrato e paisagem usam o mesmo layout lógico 160x144 escalado.
- **Backup desligado por decisão (F35-T4):** `android:allowBackup="false"`,
  `android:fullBackupContent="false"` e
  `res/xml/data_extraction_rules.xml` excluem saves/prefs de backup em nuvem e
  de transferência entre aparelhos. Saves ficam locais; restauração manual não
  é suportada nesta versão.
- `test/android_assets_test.dart` valida esses arquivos e impede regressões.

## Verificação

```bash
# versão e applicationId do APK
$ANDROID_HOME/build-tools/<versão>/aapt2 dump badging \
  build/app/outputs/flutter-apk/app-arm64-v8a-release.apk | head -1

# assinatura do APK
$ANDROID_HOME/build-tools/<versão>/apksigner verify --print-certs \
  build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

Resultado esperado para o release: `versionName=1.1.0`, `versionCode`
`1002/2002/4002` conforme a ABI e certificado
`CN=GPMON, O=GP Web Solution` (keystore autoassinado).

## Sideload (APK)

1. No aparelho, permita instalar apps de fontes desconhecidas para o gerenciador
   de arquivos/navegador usado.
2. Escolha o APK da ABI do aparelho (em dúvida, `arm64-v8a`) e copie-o, abra-o
   **ou** instale por USB:

```bash
adb devices
adb install -r build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
# vários aparelhos conectados:
adb -s <serial> install -r build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

3. Se aparecer `INSTALL_FAILED_UPDATE_INCOMPATIBLE`, há outro app com o mesmo
   `applicationId` e assinatura diferente (por exemplo, um debug antigo).
   Desinstale antes — isso apaga os saves locais:

```bash
adb uninstall com.gpwebsolution.gpmon
adb install build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

### MIUI/Xiaomi

- Ative **Opções do desenvolvedor → Instalar via USB**.
- Se o `adb install` falhar com `INSTALL_FAILED_USER_RESTRICTED`, tente:

```bash
adb push build/app/outputs/flutter-apk/app-arm64-v8a-release.apk /data/local/tmp/gpmon.apk
adb shell pm install -r /data/local/tmp/gpmon.apk
```

- Em último caso, desative temporariamente a otimização MIUI e repita.

## Checklist rápido de release

- [ ] `flutter analyze` limpo, `flutter test` verde e
      `dart run tools/check_coverage.dart` dentro do mínimo.
- [ ] `CHANGELOG.md` atualizado e `+build` incrementado.
- [ ] APKs por ABI assinados com o keystore de release
      (`armeabi-v7a`, `arm64-v8a`, `x86_64`).
- [ ] Splash e ícones conferidos em Android 12+ e anteriores (marca GPMON).
- [ ] Rotação retrato/paisagem testada sem overflow nem reinício do app.
- [ ] Sideload validado em aparelho real (MIUI se aplicável).
