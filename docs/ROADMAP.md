# ROADMAP — fases F40–F52

Atualizado em 2026-12-23 · Responsável: DeepSeek (opencode)

Estado consolidado do roteiro de [`PROMPT_GPMON_V3.md`](PROMPT_GPMON_V3.md).
O detalhe diário fica em [`STATUS.md`](STATUS.md) e o histórico de entregas em
[`PROGRESSO_V3.md`](PROGRESSO_V3.md). As **Fases V4 1–8** (Modo Teste,
raridade/GPDex, paletas por mapa, batalha sem verde, paletas SGB, auditoria de
verde, QA em aparelho e documentação) estão resumidas em `STATUS.md`.

| Fase | Tema | Situação | Observação |
|---|---|---|---|
| F40 | Preparação, assets e política | **Concluída (adaptada)** | Baseline `gpmon-v1.1.0-baseline`; D13 (repo privado, assets versionados). |
| F41 | Sprites nativos (frente/costas/ícones) | **Concluída** | 151 frentes 56×56, costas 32×32→64×64 e 151 ícones 16×16 do Red. |
| F42 | Dados das 151 espécies | **Concluída** | Stats, tipos, EXP, evoluções (nível/pedra/troca), learnsets, dex e iniciais. |
| F43 | Golpes e efeitos Gen 1 | **Concluída** | 165 golpes e os 20 efeitos adiados ligados ao `Battle`. |
| F44 | Motor de batalha Gen 1 | **Concluída** | `lib/core/` fiel ao Red; caminhos Gen 3 removidos do fluxo. |
| F45 | Itens, TMs/HMs e lojas | **Concluída** | 83 itens, 55 máquinas, 16 lojas; campo exige insígnias do Red. |
| F46 | Treinadores e encontros | **Parcial** | 340 treinadores, insígnias/TMs dos 8 líderes, times rivais dinâmicos e 58 áreas selvagens; eventos especiais restantes em `DADOS.md`/`PENDENCIAS.md`. |
| F47 | Interface de batalha e GPDex | **Concluída** | HUD/menu/textos Red, GPDex, transições e goldens atualizados (Fases 5/C/D). |
| F48/F49 | Mundo: Kanto do Red | **Parcial** | 222 mapas, 145 scripts, 145 vínculos (1002 comandos; cobertura 1210/0 ausentes), campo, Safari, 9 trocas, prêmios, guardas, ajudantes, Creche Pokémon, recompensas de ginásio, 8 rivais de Kanto, Ponte Nugget, Giovanni do Rocket/Silph, Super Nerd/fósseis, Casa do Bill, pós-Giovanni da Silph Co., bloqueios/falas de Viridian City, admissão do Museu de Pewter, S.S. Anne em Vermilion City, resgate do Sr. Fuji/falas de Lavender, Mestre/Hitmon do Dojô de Luta, Avaliador de Apelidos, cena completa do Pacote do Carvalho/Pokédex, demo de captura do Velho de Viridian, fichas/prêmios do Cassino e jovem de Viridian (CATERPIE/WEEDLE); faltam eventos de história de runtime e chamadas customizadas restantes. |
| F50 | Áudio fiel | **Concluída** | 151 gritos, 42 BGM + 7 jingles fiéis, 93 SFX; manifesto 293 entradas/331 OGGs (10,65 MB, pico 0,899). |
| F51 | Animações de golpe/captura | **Concluída** | 165 animações compiladas, partículas, efeitos de mon, captura e scanline. |
| F52 | Docs, QA final e release | **Parcial** | Versão `2.0.0+6`, fechamento Red-only validado, 1209 testes, dívida A7/B6 resolvida e auditorias verdes (inclui `audit_scope.py`), limpeza de código/assets, revisão documental e paridade de experiência Red concluídas, APKs release assinados por ABI recompilados (22,2/22,7/22,9 MB) e smoke x86_64 COR/GB no emulador Android 15 OK; falta QA em aparelho real, sideload e medição. |

## Pendências para fechar F52

1. Executar o checklist de [`QA_DEVICE.md`](QA_DEVICE.md) em Android real
   (inclui MIUI/Xiaomi), registrar resultados e anexar evidências; falta QA de
   release (FPS/memória), 12 mapas, telas COR/VERDE, slots 2/3, campanha,
   pause/resume, notch/botão Voltar e acessibilidade.
2. Instalar os APKs release assinados por ABI (`build/app/outputs/flutter-apk/`)
   em aparelho real, medir tamanhos/desempenho e registrar em
   [`RELEASE_ANDROID.md`](RELEASE_ANDROID.md) e [`QA_DEVICE.md`](QA_DEVICE.md).
3. Opcional quando o ambiente permitir: builds release Linux/Windows e
   revisão visual dos goldens em Linux.
