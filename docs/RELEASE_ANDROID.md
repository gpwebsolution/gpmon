# RELEASE Android — build, assinatura e sideload

Atualizado em 2026-12-23 · Responsável: DeepSeek (opencode)

## Identidade

- `applicationId`: **com.gpwebsolution.gpmon**
- Rótulo do app: **GPMON**
- Versão atual: **2.0.0+6** (build Android `6`), sincronizada em
  `pubspec.yaml`/`CHANGELOG.md`/Gradle via `test/version_test.dart`.
- Sem a marca "Pokémon" no nome/ícone/loja. Distribuição por **sideload**
  (sem Play Store/AAB).

## Pré-requisitos

- Flutter estável + Android SDK (licenças aceitas).
- `android/key.properties` com o keystore de release (ver modelo abaixo).

```properties
storePassword=...
keyPassword=...
keyAlias=gpmon
storeFile=/caminho/absoluto/gpmon-release.jks
```

## Build release

```bash
flutter build apk --release --split-per-abi --obfuscate \
  --split-debug-info=build/symbols
```

Saída: `build/app/outputs/flutter-apk/` (uma variante por ABI).

## Assinatura

- O build release **falha** quando `android/key.properties` não existe (evita
  publicar APK assinado com a chave de debug); builds `--debug` continuam
  funcionando sem o arquivo. Confira o certificado antes de distribuir.
- Keystore, `key.properties` e `local.properties` nunca vão para o git.

## Tamanho e desempenho

- Alvo por ABI ≤ **25 MB**; cold start ≤ 2,5 s em aparelho de entrada.
- `--split-per-abi` + ofuscação + remoção de assets não usados.
- **Build local de 2026-12-23 18:48** (`key.properties` presente, após A7/B6):
  - `app-armeabi-v7a-release.apk` — 22.177.958 bytes (~22,2 MB)
  - `app-arm64-v8a-release.apk` — 22.678.670 bytes (~22,7 MB)
  - `app-x86_64-release.apk` — 22.859.770 bytes (~22,9 MB)
- Smoke de release no emulador Android 15: x86_64 instalado limpo, título e
  ajustes COR/GB abertos (4 tons exatos), cold start 2,911 s e PSS 103.138 KB
  em SwiftShader; `logcat` sem falhas nos trechos. Sideload, medição de
  FPS/memória e QA manual em aparelho real continuam pendentes em
  [`QA_DEVICE.md`](QA_DEVICE.md).

## Sideload

- Instala via APK direto (inclui MIUI/Xiaomi; pode ser preciso liberar
  "instalar apps desconhecidos").
- Atualizar sobre a versão anterior deve preservar os saves.

## CI

- PR: format + analyze + test + `verify_parity` + `check_assets` + APK debug.
- Tag: APK release assinado por ABI (secrets do GitHub), artefatos publicados.
