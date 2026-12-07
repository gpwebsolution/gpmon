# GPMON — build, sideload e Play Store

Guia curto para gerar e distribuir o Android. A versão canônica fica em
`pubspec.yaml` (`version: X.Y.Z+build`) e o histórico em `CHANGELOG.md`.

## Pré-requisitos

- Flutter estável e Android SDK (`platform-tools`, `build-tools`).
- JDK completo. Com Android Studio:
  `export JAVA_HOME=/snap/android-studio/current/jbr`
  (ou ajuste para o `jbr` da sua instalação).
- Keystore de release + `android/key.properties` (ambos ignorados pelo git).
  Veja a seção **Assinatura do APK de release** no `README.md`.

## Build

```bash
export JAVA_HOME=/snap/android-studio/current/jbr

flutter build apk --debug
flutter build apk --release
flutter build appbundle --release
```

Saídas:

| Artefato | Caminho |
|---|---|
| APK debug | `build/app/outputs/flutter-apk/app-debug.apk` |
| APK release (sideload) | `build/app/outputs/flutter-apk/app-release.apk` |
| AAB (Play Store) | `build/app/outputs/bundle/release/app-release.aab` |

O AAB **não** é instalável direto no aparelho; para testar o pacote da loja use
o Play Console (teste interno) ou gere APKs com `bundletool`.

## Splash, ícones e orientação

- Ícone adaptativo normal, redondo e camada `monochrome` (Android 13+) em cinco
  densidades; XMLs em `mipmap-anydpi-v26/` e `mipmap-anydpi-v33/`.
- Splash dedicado em `drawable-<densidade>/splash_logo.png`, centralizado em
  retrato e paisagem, com tema Android 12+ (`values-v31`) usando
  `windowSplashScreenAnimatedIcon`.
- O app **não trava a orientação**: o manifest não define
  `android:screenOrientation` e o activity trata mudanças de `orientation` e
  `screenSize`. Retrato e paisagem usam o mesmo layout lógico 160x144 escalado.
- `test/android_assets_test.dart` valida esses arquivos e impede regressões.

## Verificação

```bash
# versão e applicationId do APK
$ANDROID_HOME/build-tools/<versão>/aapt2 dump badging \
  build/app/outputs/flutter-apk/app-release.apk | head -1

# assinatura do APK
$ANDROID_HOME/build-tools/<versão>/apksigner verify --print-certs \
  build/app/outputs/flutter-apk/app-release.apk

# assinatura do AAB
jarsigner -verify -certs build/app/outputs/bundle/release/app-release.aab
```

Resultado esperado para o release: `versionCode` igual ao `+build` do
`pubspec.yaml` e certificado `CN=GPMON, O=GP Web Solution`.

## Sideload (APK)

1. No aparelho, permita instalar apps de fontes desconhecidas para o gerenciador
   de arquivos/navegador usado.
2. Copie o `app-release.apk` e abra-o, **ou** instale por USB:

```bash
adb devices
adb install -r build/app/outputs/flutter-apk/app-release.apk
# vários aparelhos conectados:
adb -s <serial> install -r build/app/outputs/flutter-apk/app-release.apk
```

3. Se aparecer `INSTALL_FAILED_UPDATE_INCOMPATIBLE`, há outro app com o mesmo
   `applicationId` e assinatura diferente (por exemplo, um debug antigo).
   Desinstale antes — isso apaga os saves locais:

```bash
adb uninstall com.gpwebsolution.gpmon
adb install build/app/outputs/flutter-apk/app-release.apk
```

### MIUI/Xiaomi

- Ative **Opções do desenvolvedor → Instalar via USB**.
- Se o `adb install` falhar com `INSTALL_FAILED_USER_RESTRICTED`, tente:

```bash
adb push build/app/outputs/flutter-apk/app-release.apk /data/local/tmp/gpmon.apk
adb shell pm install -r /data/local/tmp/gpmon.apk
```

- Em último caso, desative temporariamente a otimização MIUI e repita.

## Play Store (AAB)

1. Crie o app no Play Console com o `applicationId`
   `com.gpwebsolution.gpmon`.
2. Ative o **Play App Signing** e guarde o keystore de upload
   (`android/gpmon-release.jks`) e as senhas em local seguro.
3. Envie `app-release.aab` em **Teste interno** primeiro e valide instalação,
   áudio, toque e saves em um aparelho real.
4. Promova para produção. Cada novo envio precisa de `+build` maior que o
   anterior no `pubspec.yaml`.
5. A ficha da loja usa os ícones/splash/arte já gerados; confira também
   classificação, política de privacidade e screenshots.

## Checklist rápido de release

- [ ] `flutter analyze` limpo e `flutter test` verde.
- [ ] `CHANGELOG.md` atualizado e `+build` incrementado.
- [ ] APK release assinado com o keystore de release.
- [ ] AAB assinado e testado via faixa interna.
- [ ] Splash e ícones conferidos em Android 12+ e anteriores.
- [ ] Rotação retrato/paisagem testada sem overflow nem reinício do app.
- [ ] Sideload validado em aparelho real (MIUI se aplicável).
