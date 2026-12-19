# ROADMAP — fases F40–F52

Atualizado em 2026-12-19 · Responsável: DeepSeek (opencode)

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
| F46 | Treinadores e encontros | **Parcial** | 334 treinadores, insígnias/TMs dos 8 líderes e 58 áreas selvagens; eventos especiais restantes em `DADOS.md`/`PENDENCIAS.md`. |
| F47 | Interface de batalha e GPDex | **Concluída** | HUD/menu/textos Red, GPDex, transições e goldens atualizados (Fases 5/C/D). |
| F48/F49 | Mundo: Kanto do Red | **Parcial** | 222 mapas, 38 vínculos de script, campo, Safari, 9 trocas, prêmios, guardas, ajudantes, Creche Pokémon e recompensas de ginásio; faltam eventos de história e chamadas customizadas. |
| F50 | Áudio fiel | **Concluída** | 151 gritos, 46 músicas-fonte, 94 SFX e 7 jingles; manifesto 295 entradas/334 OGGs (11,16 MB, pico 0,899). |
| F51 | Animações de golpe/captura | **Concluída** | 165 animações compiladas, partículas, efeitos de mon, captura e scanline. |
| F52 | Docs, QA final e release | **Parcial** | Versão `2.0.0+5`, docs das Fases V4 1–8, 1008 testes e auditorias verdes; falta QA em aparelho real e release assinado por ABI. |

## Pendências para fechar F52

1. Executar o checklist de [`QA_DEVICE.md`](QA_DEVICE.md) em Android real
   (inclui MIUI/Xiaomi), registrar resultados e anexar evidências.
2. Gerar APK release assinado com `android/key.properties` do autor
   (`--split-per-abi --obfuscate --split-debug-info=build/symbols`), medir os
   tamanhos por ABI e atualizar [`RELEASE_ANDROID.md`](RELEASE_ANDROID.md).
3. Opcional quando o ambiente permitir: builds release Linux/Windows e
   revisão visual dos goldens em Linux.
