# STATUS — GPMON

**Versão:** 1.1.0+2
**Testes reais:** 619 verdes (`flutter test --concurrency=1`),
`flutter analyze` limpo e cobertura dentro do mínimo
(`dart run tools/check_coverage.dart`).
**Fase atual:** F38 concluída (T1–T4). F37 concluída (T1–T5). F36 concluída
(T1–T6).
**Tarefa atual:** validação manual em aparelho real (`docs/QA_DEVICE.md`) e,
opcionalmente, F33-T8 (modo 240×160, adiado por D4).

**PARADO EM:** polimento visual F38 concluído (arte individual das espécies,
plataformas de batalha, `AutoFitText`/`PixelCursor` e goldens de mapas
regenerados). Release 1.1.0+2 pronto para **sideload**: APKs por ABI assinados
(~11,7/12,2/12,4 MB, `CN=GPMON, O=GP Web Solution`); marca GPMON usa a logo
oficial do autor. O jogo **não vai para a Play Store** (sem AAB). O que falta é
só a verificação física do checklist `docs/QA_DEVICE.md` (não automatizável
aqui) e a decisão sobre a tarefa opcional D4.

## Últimas 5 entregas (mais recentes primeiro)

1. F38-T1–T4: arte individual de todas as espécies, ícones de itens/insígnias
   e plataformas de batalha por contexto; batalha com fundo `BoxFit.cover` e
   HUD reorganizado; `AutoFitText`/`PixelCursor` em todos os menus; novas
   regressões de bounds e de corte de nomes; goldens de mapas regenerados.
2. F37-T1–T5: bump 1.1.0+2; marca GPMON oficial (logo/ícone/splash) por
   `tools/generate_brand.py`; APKs por ABI assinados para sideload (sem Play
   Store/AAB); `docs/RELEASE_ANDROID.md` atualizado.
3. F36-T5: portão de cobertura `tools/check_coverage.dart` (batalha ≥90%,
   modelos ≥85%, save ≥80%, scripts ≥85%) com testes de todos os comandos do
   `ScriptEngine` e dos três armazenamentos de save.
4. F36-T4: CI com format/analyze/testes+cobertura e portão em Linux, cache do
   Flutter, APK debug como artefato e `coverage/lcov.info` publicado.
5. F36-T3: estresse acelerado de 600 encontros em `test/stress_soak_test.dart`
   sem vazamento de telas, batalhas, vozes de áudio ou loops; checklist de
   aparelho atualizado.

## Regras rápidas

- Uma fase/tarefa por vez; bug = teste que falha primeiro.
- Fechar tarefa: `dart format .` → `flutter analyze` → `flutter test` →
  marcar `[x] V` no ROADMAP → atualizar este STATUS.
- Se o contexto acabar: deixe a base verde e escreva a linha PARADO EM aqui.
- Não ler arquivos > 400 linhas inteiros; usar `grep -n`/`sed -n`.
- Decisões D1=B e D3=Gen 3 registradas; D4 (240×160) segue pendente/opcional.
- Goldens de batalha/mapas em `test/goldens/`; só regenere em Linux.
- Regenerar marca: `python3 tools/generate_brand.py`.
