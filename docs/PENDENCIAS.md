# PENDÊNCIAS — o que só o autor pode fornecer / decisões em aberto

Atualizado em 2026-12-23 · Responsável: DeepSeek (opencode)

## Recursos do autor (P-01…P-05)

Todos os recursos externos previstos foram resolvidos pelo pipeline com
`pret/pokered` e estão versionados no repositório privado (D13):

- **P-01/P-02:** 151 sprites de frente (56×56) e costas (32×32→64×64).
- **P-03:** 42 BGM + 7 jingles, 93 SFX e 151 gritos (293 entradas / 331 OGGs).
- **P-04:** 47 retratos nativos de treinador.
- **P-05:** 151 ícones nativos de party/PC.

O pipeline não depende mais de arquivos externos do autor para esses itens.

## Em aberto

1. **QA em aparelho Android real:** completar o checklist de
   [`QA_DEVICE.md`](QA_DEVICE.md). Faltam 12 mapas, telas COR/VERDE, slots 2/3
   e sobrescrita, campanha inicial, batalha completa, pause/resume, notch/botão
   Voltar, acessibilidade, estresse, FPS/memória de release e sideload do APK
   assinado. QA parcial já feito em Xiaomi Android 13 e emulador Android 15.
2. **Release assinado por ABI:** recompilado em 2026-12-23 em
   `build/app/outputs/flutter-apk/` (arm64-v8a 22,7 MB, armeabi-v7a 22,2 MB,
   x86_64 22,9 MB); o x86_64 foi instalado do zero e abriu no emulador Android
   15 (COR/GB, screenshots em `docs/evidencia/fase7_release_emulador_*`), mas
   falta sideload/medição em aparelho real (ver
   [`RELEASE_ANDROID.md`](RELEASE_ANDROID.md)).
3. **Escopo de direitos:** o pedido menciona “sem nada da Nintendo”, mas os
   dados/arte/música atuais são derivados de `pret/pokered` (D13 em
   [`DECISOES.md`](DECISOES.md) e [`FONTES.md`](FONTES.md)). Confirmar a
   intenção antes de publicar ou trocar assets.

## Decisões e dívidas relacionadas

- [`PLANO.md`](PLANO.md) — dúvidas que dependem do autor.
- [`DECISOES.md`](DECISOES.md) — decisões registradas (D1–D57), incluindo D55
  (limpeza segura de código/assets), D56 (faixa de área e atalhos Red) e D57
  (resolução exata do modo VERDE, dívida A7/B6).
- [`STATUS.md`](STATUS.md) — estado atual e última validação.
- [`CHANGELOG.md`](../CHANGELOG.md) — histórico de entregas e correções.
