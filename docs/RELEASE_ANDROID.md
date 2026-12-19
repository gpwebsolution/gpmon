# RELEASE Android — build, assinatura e sideload

Atualizado em 2026-12-18 · Responsável: DeepSeek (opencode)

## Identidade

- `applicationId`: **com.gpwebsolution.gpmon**
- Rótulo do app: **GPMON**
- Versão atual: **2.0.0+3** (build Android `3`), sincronizada em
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
- QA manual e medições em [`QA_DEVICE.md`](QA_DEVICE.md) (Fase 7/F52). O APK
  universal atual continua o da Fase 7 (37,7 MB) até o release assinado por
  ABI da F52.

## Sideload

- Instala via APK direto (inclui MIUI/Xiaomi; pode ser preciso liberar
  "instalar apps desconhecidos").
- Atualizar sobre a versão anterior deve preservar os saves.

## CI

- PR: format + analyze + test + `verify_parity` + `check_assets` + APK debug.
- Tag: APK release assinado por ABI (secrets do GitHub), artefatos publicados.
