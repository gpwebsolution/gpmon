# QA em aparelho — checklist manual

Atualizado em 2026-12-19 · Responsável: DeepSeek (opencode)

**Estado:** pendente de execução em aparelho Android real e de build release
assinado (`android/key.properties` do autor). Nesta sessão `flutter devices`
listou apenas Linux e Chrome e `adb devices` estava vazio; portanto nenhum
item abaixo pode ser marcado como aprovado.

**Build local verificado (2026-12-19):** `flutter build apk --debug` gerou
`build/app/outputs/flutter-apk/app-debug.apk` (96.937.273 bytes, pacote
`com.gpwebsolution.gpmon`, `versionCode=5`, `versionName=2.0.0`). O release
foi bloqueado como esperado: `android/key.properties ausente`.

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
| 1 | Modo Teste — catálogo completo | Ativar OPÇÕES → MODO TESTE; ver as 151 espécies, todas as raras e lendárias | Pendente |
| 2 | Modo Teste — captura de cada espécie | Capturar as 151 e conferir Pokédex com selo RARA/LEND. e ONDE ENCONTRAR | Pendente |
| 3 | 12 mapas "depois" | Pallet, Rota 1, Viridian, Floresta, Pewter, Cerulean, Vermilion, Lavender, Celadon, Saffron, Cinnabar e Indigo com capturas sem verde dominante | Pendente |
| 4 | Telas nas duas paletas | Batalha, GPDex, time, PC, Cartão, Mapa da Cidade, Slots e troca em COR e VERDE | Pendente |
| 5 | Opções | OPÇÕES → BRILHANTES e MODO TESTE ligados/desligados, persistência no save | Pendente |
| 6 | Desempenho e memória | FPS e memória com cache de paletas por mapa; sem jank na entrada da batalha | Pendente |

## Checklist geral de estabilidade

| # | Cenário | Critério | Resultado |
|---|---|---|---|
| 7 | Instalação/sideload e primeiro boot | App abre em `reds_house_2f`, splash e áudio sem crash | Pendente |
| 8 | Saves | 3 slots criam, carregam, sobrescrevem e mantêm estado após fechar o app | Pendente |
| 9 | Campanha inicial | Oak entrega o inicial, rival, captura e primeira insígnia sem bloqueio | Pendente |
| 10 | Batalha | Menus, animações, captura, troca, status e vitória/derrota estáveis | Pendente |
| 11 | Estresse | ≥600 encontros acelerados e 200 mapas sem exceção; `crash.log` vazio | Pendente |
| 12 | Pause/resume e troca de app | Voltar ao jogo preserva mapa, diálogo, loja, PC e batalha | Pendente |
| 13 | Rotação/notch/botão Voltar | Layout responsivo sem overflow; Voltar não fecha em contexto indevido | Pendente |
| 14 | Pouca memória | Sem tela preta/crash ao alternar apps e após uso prolongado | Pendente |
| 15 | Acessibilidade | Texto 1,5×, reduzir flashes, remapeamento de teclas, vibração e paleta COR/VERDE | Pendente |
| 16 | Sideload MIUI/Xiaomi | Permissão de fontes desconhecidas e atualização sobre versão anterior OK | Pendente |
| 17 | Logs | `adb logcat` sem exceções não tratadas; `crash.log` vazio | Pendente |

## Registro da execução

- Data/aparelho/Android:
- Versão/ABI/hash do APK:
- Resultado por item:
- Tamanhos por ABI medidos:
- Capturas "depois" (salvar em `docs/evidencia/`):
- FPS/memória observados:
- Logs:
