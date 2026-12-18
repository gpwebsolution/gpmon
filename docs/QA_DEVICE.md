# QA em aparelho — checklist manual (F52)

Atualizado em 2026-12-18 · Responsável: DeepSeek (opencode)

**Estado:** pendente de execução em aparelho Android real e de build release
assinado (`android/key.properties` do autor). O QA automatizado está verde:
911 testes, `flutter analyze` 0 issues, auditorias de assets/áudio/paridade OK.

## Pré-requisitos

- APK release assinado por ABI (`flutter build apk --release --split-per-abi
  --obfuscate --split-debug-info=build/symbols`), com `key.properties` fora do
  git; conferir o certificado antes de instalar.
- Aparelho Android físico (incluir um MIUI/Xiaomi para sideload), modo
  desenvolvedor e `adb` disponível.
- Instalação limpa e atualização sobre a versão anterior preservando saves.

## Checklist

| # | Cenário | Critério | Resultado |
|---|---|---|---|
| 1 | Instalação/sideload e primeiro boot | App abre em `reds_house_2f`, splash e áudio sem crash | Pendente |
| 2 | Saves | 3 slots criam, carregam, sobrescrevem e mantêm estado após fechar o app | Pendente |
| 3 | Campanha inicial | Oak entrega o inicial, rival, captura e primeira insígnia sem bloqueio | Pendente |
| 4 | Batalha | Menus, animações, captura, troca, status e vitória/derrota estáveis | Pendente |
| 5 | Estresse | ≥600 encontros acelerados e 200 mapas sem exceção; `crash.log` vazio | Pendente |
| 6 | Pause/resume e troca de app | Voltar ao jogo preserva mapa, diálogo, loja, PC e batalha | Pendente |
| 7 | Rotação/notch/botão Voltar | Layout responsivo sem overflow; Voltar não fecha em contexto indevido | Pendente |
| 8 | Pouca memória | Sem tela preta/crash ao alternar apps e após uso prolongado | Pendente |
| 9 | Desempenho | 60 fps no mundo/batalha em aparelho médio; sem jank na entrada da batalha | Pendente |
| 10 | Acessibilidade | Texto 1,5×, reduzir flashes, remapeamento de teclas, vibração e paleta COR/VERDE | Pendente |
| 11 | Sideload MIUI/Xiaomi | Permissão de fontes desconhecidas e atualização sobre versão anterior OK | Pendente |
| 12 | Logs | `adb logcat` sem exceções não tratadas; `crash.log` vazio | Pendente |

## Registro da execução

- Data/aparelho/Android:
- Versão/ABI/hash do APK:
- Resultado por item:
- Tamanhos por ABI medidos:
- Evidências (logs/capturas):
