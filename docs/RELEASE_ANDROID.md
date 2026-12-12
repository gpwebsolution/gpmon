# RELEASE Android — build, assinatura e sideload

Atualizado em 2026-12-11 · Responsável: DeepSeek (opencode)

## Identidade

- `applicationId`: **com.gpwebsolution.gpmon**
- Rótulo do app: **GPMON**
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

- O build atual cai **silenciosamente** para a chave de debug quando
  `android/key.properties` não existe. **A Fase 7 vai remover esse fallback**:
  sem `key.properties`, o build release deve **falhar** (evita publicar APK
  assinado com debug). Até lá, confira o certificado antes de distribuir.
- Keystore, `key.properties` e `local.properties` nunca vão para o git.

## Tamanho e desempenho

- Alvo por ABI ≤ **25 MB**; cold start ≤ 2,5 s em aparelho de entrada.
- `--split-per-abi` + ofuscação + remoção de assets não usados.
- Medições em `docs/DESEMPENHO.md` (Fase 7).

## Sideload

- Instala via APK direto (inclui MIUI/Xiaomi; pode ser preciso liberar
  "instalar apps desconhecidos").
- Atualizar sobre a versão anterior deve preservar os saves.

## CI

- PR: format + analyze + test + `verify_parity` + `check_assets` + APK debug.
- Tag: APK release assinado por ABI (secrets do GitHub), artefatos publicados.
