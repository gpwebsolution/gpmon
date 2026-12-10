# GPMON — build, sideload e Play Store

Guia curto para gerar e distribuir o Android. A versão canônica fica em
`pubspec.yaml` (`version: X.Y.Z+build`, hoje **1.1.0+2**) e o histórico em
`CHANGELOG.md`.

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
flutter build apk --release
flutter build apk --release --split-per-abi \
  --obfuscate --split-debug-info=build/symbols
flutter build appbundle --release
```

O release por ABI usa `packaging.jniLibs.useLegacyPackaging = true` em
`android/app/build.gradle.kts`: as bibliotecas nativas vão comprimidas dentro
do APK e são extraídas na instalação, reduzindo muito o arquivo. Medido em
2026-12 (Flutter 3.47, `--split-per-abi`, versão 1.1.0+2):

| APK | Tamanho |
|---|---|
| `app-armeabi-v7a-release.apk` | 9,7 MB |
| `app-arm64-v8a-release.apk` | 10,3 MB |
| `app-x86_64-release.apk` | 10,5 MB |

O `--split-per-abi` soma `1000 × ABI` ao `versionCode`: armeabi-v7a=1002,
arm64-v8a=2002 e x86_64=3002. O AAB usa o `versionCode` puro (`2`).

Saídas:

| Artefato | Caminho |
|---|---|
| APK debug | `build/app/outputs/flutter-apk/app-debug.apk` |
| APK release (universal) | `build/app/outputs/flutter-apk/app-release.apk` |
| APK release por ABI | `build/app/outputs/flutter-apk/app-<abi>-release.apk` |
| AAB (Play Store) | `build/app/outputs/bundle/release/app-release.aab` |

O AAB **não** é instalável direto no aparelho; para testar o pacote da loja use
o Play Console (teste interno) ou gere APKs com `bundletool`.

## Splash, ícones e orientação

- Marca **GPMON**: logo oficial fornecida pelo autor em `assets/brand/gpmon.png`
  (letras amarelas, contorno azul, esfera vermelha/branca e energia azul),
  gerada por `tools/generate_brand.py` em `assets/images/logo.png`,
  `assets/brand/` e `assets/store/`.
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
  build/app/outputs/flutter-apk/app-release.apk | head -1

# assinatura do APK
$ANDROID_HOME/build-tools/<versão>/apksigner verify --print-certs \
  build/app/outputs/flutter-apk/app-release.apk

# assinatura do AAB
jarsigner -verify -certs build/app/outputs/bundle/release/app-release.aab
```

Resultado esperado para o release: `versionName=1.1.0`, `versionCode=2` (ou
`1002/2002/3002` nos APKs por ABI) e certificado
`CN=GPMON, O=GP Web Solution`. O `jarsigner` termina com `jar verified.`
(avisos de cadeia PKIX são esperados por ser um keystore autoassinado).

## Material de loja

Tudo em `assets/store/` (ver `assets/store/README.md`):

- `icon_512.png` e `feature_1024x500.png`.
- `screenshots/01_titulo.png` … `04_ginasio.png` (1080×1920).
- `descricao_pt-BR.txt` / `descricao_en-US.txt`.
- `privacidade_pt-BR.md` / `privacidade_en-US.md` (troque o e-mail de suporte).
- `classificacao.md` (respostas IARC/ClassInd).

Regenere ícone/logo com `python3 tools/generate_brand.py` e as capturas com
`python3 tools/generate_store.py` (usa os goldens reais de `test/goldens/`).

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

- [ ] `flutter analyze` limpo, `flutter test` verde e
      `dart run tools/check_coverage.dart` dentro do mínimo.
- [ ] `CHANGELOG.md` atualizado e `+build` incrementado.
- [ ] APK release assinado com o keystore de release.
- [ ] AAB assinado e testado via faixa interna.
- [ ] Splash e ícones conferidos em Android 12+ e anteriores (marca GPMON).
- [ ] Rotação retrato/paisagem testada sem overflow nem reinício do app.
- [ ] Sideload validado em aparelho real (MIUI se aplicável).
- [ ] Material de `assets/store/` revisado (textos, privacidade, classificação,
      capturas) e e-mail de suporte preenchido.
