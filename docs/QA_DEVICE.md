# QA em aparelho — checklist manual

Atualizado em 2026-12-23 · Responsável: DeepSeek (opencode)

**Estado:** QA parcial em Xiaomi Android 13 real e emulador Android 15.
`android/key.properties` existe no ambiente local e os APKs release assinados
por ABI foram recompilados em 2026-12-23 após o modo VERDE exato; o x86_64
passou por instalação limpa e smoke no emulador Android 15 (COR/GB). Faltam
sideload, medições de release e o restante do checklist em aparelho real.

## Pré-requisitos

- `flutter devices` com o aparelho/emulador ativo; depuração USB autorizada.
- Build de teste: `flutter build apk --debug` ou APK release assinado por ABI.
- Instalação limpa e atualização sobre a versão anterior preservando saves.
- Registrar data, aparelho, Android, ABI, versão/hash e capturas em
  `docs/evidencia/`.

## Checklist Red-only atual

| # | Cenário | Critério | Resultado |
|---|---|---|---|
| 1 | Título e opções | Sem `MODO TESTE`, `BRILHANTES`, raridade, filtro ou versão extra | OK em aparelho real (`fase7_real_01_titulo.png`, `fase7_real_02_option.png`) e release x86_64 no emulador (`fase7_release_emulador_01_ajustes_cor.png`, `_02_ajustes_gb.png`, `_03_titulo_gb.png`) |
| 2 | Pausa e save | Sem item `MODO TESTE`/banner; três slots sem selo extra | OK básico: `fase7_real_03_pausa.png`, `fase7_real_06_slots.png`; criar/sobrescrever slots 2/3 pendente |
| 3 | GPDex | Sem filtro `RARAS`, raridade, selos ou `ONDE ENCONTRAR` | OK básico: `fase7_real_09_gpdex.png`; completar 151 e ficha de espécie pendentes |
| 4 | Mapas e mundo | COR/VERDE sem clima ou dia/noite; 12 mapas sem verde dominante | Parcial: `PEWTER CITY` COR (`fase7_real_07_pewter.png`); auditoria visual final pendente |
| 5 | Batalha e telas | Batalha, GPDex, time, PC, cartão, mapa, slots e troca em COR/VERDE | Parcial: batalha real (`fase7_real_04_batalha.png`); demais telas pendentes |
| 6 | Campanha inicial | Oak entrega o inicial, rival, captura, primeira insígnia, fósseis e eventos Red | Pendente em aparelho real |
| 7 | Save e pause/resume | Saves persistem após `force-stop`; alternância preserva estado; sem crash sob pressão | Parcial: slot 1 carregou; força-stop, alternância e pouca memória pendentes |
| 8 | Rotação/notch/Voltar | Sem overflow; Voltar não fecha em contexto indevido | Parcial: paisagem sem overflow (`fase7_real_05_rotacao.png`); notch e botão Voltar pendentes |
| 9 | Acessibilidade | Texto 1,5×, reduzir flashes, remapeamento, vibração e COR/VERDE | Pendente |
| 10 | Estresse e logs | ≥600 encontros e 200 mapas sem exceção; `logcat`/`crash.log` limpos | Parcial: sem `FATAL EXCEPTION`/`E/flutter`/`AndroidRuntime` nos trechos reais e no smoke release; estresse pendente |
| 11 | Desempenho | FPS/memória estáveis em release | Parcial: debug PSS 335.031 KB/RSS 340.420 KB; release x86_64 no emulador com PSS 103.138 KB/RSS 231.400 KB e cold start 2,911 s (SwiftShader); FPS em aparelho real pendente |
| 12 | Release e sideload | APK assinado por ABI, instalação limpa e atualização preservando save em MIUI/Xiaomi | Parcial: APKs release recompilados; x86_64 instalado limpo e aberto no emulador Android 15; `adb install -r` debug preservou save; sideload release em aparelho real pendente |

## Registro da execução

- Data/aparelho: 2026-12-20, Xiaomi `2201116PG`, Android 13 (API 33),
  arm64-v8a, 1080×2400 @ 440 dpi; emulador `gpmon_qa` (Pixel 5, Android 15).
- Versão: debug `2.0.0+6` (`versionCode=6`); release assinado por ABI
  recompilado em 2026-12-23 18:48 após A7/B6.
- Tamanhos: arm64-v8a 22.678.670 B, armeabi-v7a 22.177.958 B, x86_64
  22.859.770 B.
- Capturas: `docs/evidencia/fase7_real_*.png` (aparelho real),
  `fase7_release_emulador_*.png` (release x86_64 atual no emulador Android 15,
  COR/GB) e `fase7_redonly_*.png` (emulador); `fase7_emulador_*` são históricas.
- Save do aparelho copiado antes do teste, restaurado byte a byte (`cmp`) e
  rotação automática restaurada (`accelerometer_rotation=1`).
- Logs sem `FATAL EXCEPTION`/`E/flutter`/exceção não tratada nos trechos
  consultados; falta `crash.log` de uso prolongado em aparelho real.
