# QA em aparelho — checklist manual

Atualizado em 2026-12-19 · Responsável: DeepSeek (opencode)

**Estado:** pendente de execução em aparelho Android real e de build release
assinado (`android/key.properties` do autor). O QA parcial abaixo foi feito em
emulador Android 15 x86_64 e **não substitui** os itens de aparelho real.

**Build local verificado (2026-12-19):** `flutter build apk --debug` gerou
`build/app/outputs/flutter-apk/app-debug.apk` (96.937.273 bytes, pacote
`com.gpwebsolution.gpmon`, `versionCode=5`, `versionName=2.0.0`). O release
foi bloqueado como esperado: `android/key.properties ausente`.

## QA parcial em emulador (não substitui aparelho real)

- **Ambiente:** AVD `gpmon_qa`, Android 15 (API 35), imagem `default/x86_64`,
  perfil Pixel 5, emulador headless com KVM; APK debug instalado via `adb`.
- **Título:** a tela inicial abriu após o aviso de privacidade, com logo,
  menu (`NOVO JOGO`, `CONTINUAR`, `OPÇÕES`, `APAGAR SAVE`) e HUD virtual.
  Evidência: `docs/evidencia/fase7_emulador_01_titulo.png`.
- **Opções:** `MODO TESTE` e `BRILHANTES` foram alternados de `NÃO` para `SIM`;
  ao sair e reabrir OPÇÕES, ambos permaneceram `SIM` na mesma sessão. Sem save,
  após reiniciar o app os padrões (`NÃO`/`NÃO`) voltaram. Com save criado,
  após `force-stop` e novo carregamento, OPÇÕES do save mostrou `MODO TESTE
  SIM` e `BRILHANTES SIM`. A alternância de volta para `NÃO` e o aparelho real
  seguem pendentes. Evidências:
  `docs/evidencia/fase7_emulador_02_opcoes.png` e
  `docs/evidencia/fase7_emulador_08_opcoes_persistidas.png`.
- **Novo jogo:** intro do Professor Carvalho exibida, nomes do jogador (`AAAAA`)
  e do rival (`A`) aceitos, início em `REDS HOUSE 2F` com o mapa colorido e o
  jogador visível. Evidência: `docs/evidencia/fase7_emulador_03_inicio.png`.
- **Save/carregar:** `SALVAR` exibiu `Jogo salvo!`; após `force-stop` e
  relançar o app, `CONTINUAR` ficou ativo com o slot 1
  `AAAAA 00:00 IO TESTE`. O carregamento do emulador levou cerca de 8 s até
  `REDS HOUSE 2F`; o menu START mostrou `G01 MODO TESTE ATIVO`. Evidências:
  `docs/evidencia/fase7_emulador_05_salvar.png`,
  `docs/evidencia/fase7_emulador_06_continuar_slot.png` e
  `docs/evidencia/fase7_emulador_07_save_carregado.png`.
- **Modo Teste:** o menu START exibiu `G01 MODO TESTE ATIVO`; o painel
  `MODO TESTE` abriu com `TELEPORTE`, `GERAR ORIATURA`, `ENCONTRO SELVAGEM`,
  `DAR ITENS + TMs/HMs`, `INSÍGNIAS + DINHEIRO`, `COMPLETAR GPDEX`, `MARCAR
  FLAGS`, `RESETAR ESTÁTIQUES` e `SAIR`, com `QA - SAVE MARCADO`.
  `COMPLETAR GPDEX` exibiu `GPDex completa: 151.` e o GPDEX passou a mostrar
  `VISTOS 151 CAPT. 151`, com selos `RARA` e ícones coloridos; a captura
  individual manual das 151 espécies em batalha segue pendente. Evidências:
  `docs/evidencia/fase7_emulador_04_modo_teste.png`,
  `docs/evidencia/fase7_emulador_09_completar_gpdex.png` e
  `docs/evidencia/fase7_emulador_10_gpdex151.png`.
- **12 mapas em COR:** usando `TELEPORTE` (busca PT/EN) no Modo Teste, foram
  carregados e capturados no emulador: Pallet, Viridian, Rota 1, Floresta de
  Viridian, Pewter, Cerulean, Vermilion, Lavender, Celadon, Saffron, Cinnabar
  e Indigo Plateau. Todos renderizaram o mapa colorido com HUD virtual, sem
  travamento; as capturas estão em
  `docs/evidencia/fase7_emulador_mapa_01_pallet.png` a
  `docs/evidencia/fase7_emulador_mapa_12_indigo.png`. Permanece pendente a
  validação em aparelho real e a auditoria visual das 12 telas "depois".
- **Logs/memória no emulador:** sem `FATAL EXCEPTION`, `E/flutter` ou exceção
  não tratada nos trechos consultados do `adb logcat`; `dumpsys meminfo`
  registrou Pss total de 292.541 KB e Rss 416.412 KB após carregar o save.
  FPS não medido; valores de emulador não valem como medição de aparelho real.

O QA automatizado está verde: **1008 testes**, `flutter analyze` 0 issues,
`audit_green.py`, `audit_obtainable.py`, `check_assets.py`, `check_audio.py`
e `verify_parity.py` OK.

## Pré-requisitos

- APK release assinado por ABI (`flutter build apk --release --split-per-abi
  --obfuscate --split-debug-info=build/symbols`), com `key.properties` fora do
  git; conferir o certificado antes de instalar.
- Aparelho Android físico (incluir um MIUI/Xiaomi para sideload), modo
  desenvolvedor e `adb` disponível.
- Instalação limpa e atualização sobre a versão anterior preservando saves.

## Checklist V4 (Fases 1–6)

| # | Cenário (prompt V4) | Critério | Resultado |
|---|---|---|---|
| 1 | Modo Teste — catálogo completo | Ativar OPÇÕES → MODO TESTE; ver as 151 espécies, todas as raras e lendárias | Parcial no emulador: `COMPLETAR GPDEX` → 151/151 no GPDEX; falta aparelho real |
| 2 | Modo Teste — captura de cada espécie | Capturar as 151 e conferir Pokédex com selo RARA/LEND. e ONDE ENCONTRAR | Parcial no emulador: GPDEX 151/151 com selos RARA; falta captura individual manual |
| 3 | 12 mapas "depois" | Pallet, Rota 1, Viridian, Floresta, Pewter, Cerulean, Vermilion, Lavender, Celadon, Saffron, Cinnabar e Indigo com capturas sem verde dominante | Parcial no emulador: 12 mapas carregados via `TELEPORTE` e capturados em COR; falta aparelho real e auditoria visual final |
| 4 | Telas nas duas paletas | Batalha, GPDex, time, PC, Cartão, Mapa da Cidade, Slots e troca em COR e VERDE | Pendente |
| 5 | Opções | OPÇÕES → BRILHANTES e MODO TESTE ligados/desligados, persistência no save | Parcial no emulador: SIM persistiu no save após relançar; falta desligar e aparelho real |
| 6 | Desempenho e memória | FPS e memória com cache de paletas por mapa; sem jank na entrada da batalha | Pendente (só memória no emulador) |

## Checklist geral de estabilidade

| # | Cenário | Critério | Resultado |
|---|---|---|---|
| 7 | Instalação/sideload e primeiro boot | App abre em `reds_house_2f`, splash e áudio sem crash | Parcial no emulador: debug instalado, título e `reds_house_2f` abriram; release/aparelho real pendentes |
| 8 | Saves | 3 slots criam, carregam, sobrescrevem e mantêm estado após fechar o app | Parcial no emulador: slot 1 criou, carregou e manteve estado após `force-stop`; faltam slots 2/3, sobrescrita e aparelho real |
| 9 | Campanha inicial | Oak entrega o inicial, rival, captura e primeira insígnia sem bloqueio | Pendente |
| 10 | Batalha | Menus, animações, captura, troca, status e vitória/derrota estáveis | Pendente |
| 11 | Estresse | ≥600 encontros acelerados e 200 mapas sem exceção; `crash.log` vazio | Pendente |
| 12 | Pause/resume e troca de app | Voltar ao jogo preserva mapa, diálogo, loja, PC e batalha | Pendente |
| 13 | Rotação/notch/botão Voltar | Layout responsivo sem overflow; Voltar não fecha em contexto indevido | Pendente |
| 14 | Pouca memória | Sem tela preta/crash ao alternar apps e após uso prolongado | Pendente |
| 15 | Acessibilidade | Texto 1,5×, reduzir flashes, remapeamento de teclas, vibração e paleta COR/VERDE | Pendente |
| 16 | Sideload MIUI/Xiaomi | Permissão de fontes desconhecidas e atualização sobre versão anterior OK | Pendente |
| 17 | Logs | `adb logcat` sem exceções não tratadas; `crash.log` vazio | Parcial no emulador: sem FATAL/E.flutter nos trechos consultados após novo jogo, save e carga |

## Registro da execução

- Data/aparelho/Android: 2026-12-19; emulador `gpmon_qa` (Pixel 5, Android 15 API 35); falta aparelho real.
- Versão/ABI/hash do APK: debug local `2.0.0` (`versionCode=5`); falta release assinado por ABI.
- Resultado por item: 1, 2, 3, 5, 7, 8 e 17 parciais em emulador; demais pendentes.
- Tamanhos por ABI medidos: pendente (release bloqueado sem `android/key.properties`).
- Capturas "depois" (salvar em `docs/evidencia/`): 12 mapas parciais do emulador em `docs/evidencia/fase7_emulador_mapa_*.png`; falta captura em aparelho real.
- FPS/memória observados: memória do emulador Pss 292.541 KB / Rss 416.412 KB; FPS não medido.
- Logs: `adb logcat` sem `FATAL EXCEPTION`/`E/flutter`/exceção não tratada nos trechos consultados; falta `crash.log` de uso prolongado em aparelho real.
