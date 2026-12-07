# GPMON — PROMPT MESTRE PARA A VERSÃO APK

> Use este arquivo como prompt completo para uma nova conversa/agente que vai
> levar o repositório até um **APK final jogável**. Copie a seção
> "PROMPT PARA COLAR" abaixo. O restante é referência.

---

## PROMPT PARA COLAR

```text
Você é o engenheiro responsável por finalizar o jogo GPMON (RPG de criaturas em
pixel art, estilo Game Boy Color, feito em Dart + Flutter + Flame) e entregar um
APK Android funcional. Trabalhe DIRETO neste repositório.

CONTEXTO OBRIGATÓRIO
- Leia antes de codar: docs/PLANO_MESTRE.md, PROGRESS.md, README.md e
  docs/AUDIT_BATTLE_FX_AUDIO.md.
- Tela lógica 160x144; conteúdo de jogo 100% em assets/data/*.json e mapas em
  assets/maps/*.json; arte/áudio/mapas são GERADOS por tools/*.py. A fonte da
  verdade é o script Python, não o binário.
- Alvos: Android (prioridade APK), Windows e Linux.

REGRAS DE TRABALHO (não negociáveis)
1. UMA tarefa por vez, na ordem de docs/PLANO_MESTRE.md.
2. Antes de concluir: `dart format .`, `flutter analyze`, `flutter test` — tudo
   verde. Nunca deixe a linha de base vermelha.
3. Marque `[x] V` no PLANO_MESTRE e registre a tarefa em PROGRESS.md.
4. Não quebre saves (v1->v2, 3 slots) nem os 221 testes existentes.
5. Animações de UI só com FrameClock/Timeline; proibido Future.delayed/DateTime.now
   em lib/ui.
6. Nada de copiar assets/nomes/músicas de Pokémon. Só inspiração de mecânica.
7. Se editar mapas: edite tools/build_maps.py e regenere; não edite o JSON à mão.
   Se editar arte/áudio: edite tools/generate_*.py e regenere.
8. Commits pequenos e descritivos, apenas quando o usuário pedir.

ESCOPO MÍNIMO PARA "APK PRONTO" (em ordem)
F13 - Correções críticas
  T1 porta/escada do quarto (JÁ FEITA - confira e marque).
  T2 controles Game Boy: START e SELECT no toque e teclado (P=START,
     Shift=SELECT, Enter/Z/Espaço=A), START abre menu, SELECT ação rápida;
     README atualizado.
  T3 transição de encontro audível: flash + sfx_encounter + cry antes da BGM de
     batalha; nada de corte.
  T4 layout responsivo retrato/paisagem sem overflow.
  T5 seleção visual dos 3 slots de save no título.
F14 - Batalha em tela cheia
  T1 viewport imersivo (sem moldura preta) mantendo HUD nítido.
  T2 fundo por bioma/contexto. T3 clima/ambiente. T4 barra "VS treinador" (JÁ FEITA).
F15 - Raridade e lendários
  T1 campo rarity nas espécies. T2 encontros por raridade e por flags/insígnias.
  T3 lendários só após as ligas. T4 variante rara (brilho) com SFX próprio.
  T5 aviso "Criatura rara!" na transição.
F16 - Ligas e pós-jogo
  T1 Elite 4 + Campeão. T2 mapa da Liga. T3 insígnias finais e portão.
  T4 Hall da Fama. T5 pós-jogo (lendário, rematches).
F17 - Animações nível superior (transições, golpes com câmera, clima).
F18 - Áudio nível superior (mais trilhas, cries, mixagem, jingles).
F21 - Opções/acessibilidade completas.
F22 - Testes de fluxo e performance.
F23 - APK:
  - `flutter build apk --release` e `flutter build appbundle --release`.
  - Versionar (build number), assinar release, documentar sideload.
  - Conferir splash/ícones/orientação e uso de áudio em dispositivo real.

DEFINIÇÃO DE PRONTO (DoD)
- Jogador começa no quarto, vê e usa a saída, chega à vila, escolhe inicial,
  captura criatura, vence 2 ginásios, entra na Liga, vence Elite/Campeão, vê
  créditos e, no pós-jogo, encontra criaturas raras/lendárias.
- Batalha ocupa a tela toda, toca jingle/cry no encontro e BGM/SFX coerentes.
- START e SELECT funcionam no toque e no teclado.
- `flutter analyze` limpo e `flutter test` verde.
- APK release instalável e jogável em Android real.

ENTREGA ESPERADA
- Código + assets atualizados no repositório.
- docs/PLANO_MESTRE.md e PROGRESS.md atualizados (com `[x] V`).
- Caminho do APK gerado e instruções de instalação no README.
- Relatório curto: o que foi feito, testes, pendências.

COMANDOS ÚTEIS
  flutter pub get
  dart format .
  flutter analyze
  flutter test
  python3 tools/build_maps.py
  python3 tools/generate_assets.py
  python3 tools/generate_battle_fx.py
  python3 tools/generate_audio.py
  flutter run -d linux
  flutter build apk --release

Comece conferindo o status atual (git status, analyze, test) e a primeira tarefa
`[ ]` aberta em docs/PLANO_MESTRE.md. Não pule etapas.
```

---

## Referência rápida: o que o APK precisa ter

### Jogabilidade
- [ ] Novo jogo → quarto com saída visível → vila → laboratório → inicial.
- [ ] Rotas com grama alta, encontros e captura.
- [ ] 2+ ginásios e insígnias; Liga/Elite/Campeão.
- [ ] PC, GPDex, loja, TMs, cura, save em 3 slots.
- [ ] Derrota → volta ao Centro de Cura.

### Controles
- [ ] D-Pad, A, B, **START**, **SELECT** no toque.
- [ ] Teclado: setas/WASD, Z/Enter/Espaço (A), X/Esc (B), P (START), Shift (SELECT).
- [ ] START abre o menu; SELECT ação rápida (som/DEX).

### Batalha
- [ ] Transição com flash + jingle + cry do selvagem.
- [ ] Tela cheia imersiva, HUD legível.
- [ ] Golpes animados por tipo; crítico/efetividade; captura/evolução.
- [ ] BGM por contexto (selvagem/treinador/líder/liga) e vitória.

### Conteúdo
- [ ] Criaturas raras bloqueadas até as ligas; lendário no pós-jogo.
- [ ] Variante rara (brilho) com sinal sonoro/visual.
- [ ] Mapas com portas/escadas sempre visíveis.

### Áudio
- [ ] Manifesto completo e sem órfãos (`test/audio_contract_test.dart`).
- [ ] Encontro audível mesmo sob BGM.
- [ ] Cries por espécie; jingles de nível/evolução/captura/insígnia.

### Técnico
- [ ] `flutter analyze` limpo; `flutter test` verde.
- [ ] `flutter build apk --release` gera APK assinado.
- [ ] `applicationId com.gpwebsolution.gpmon`; ícone/splash/label GPMON.
- [ ] Tamanho do APK controlado (áudio é o maior custo).

---

## Observações de build Android

- Precisa de JDK completo (Android Studio JBR serve):
  `JAVA_HOME=/snap/android-studio/current/jbr flutter build apk --release`.
- Saída: `build/app/outputs/flutter-apk/app-release.apk`.
- Para AAB: `flutter build appbundle --release` em
  `build/app/outputs/bundle/release/app-release.aab`.
- Assinatura de release: criar `android/key.properties` + keystore e configurar
  `android/app/build.gradle(.kts)`; nunca commitar a keystore.
- MIUI/Xiaomi pode exigir "Instalar via USB" ou `adb install` manual.
