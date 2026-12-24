# PROGRESSO — PROMPT GPMON V3

Atualizado em 2026-12-23 · Responsável: DeepSeek (opencode)
Fonte do plano: [`PROMPT_GPMON_V3.md`](PROMPT_GPMON_V3.md) (texto integral preservado).

Resumo do histórico F40–F52. Estado atual e última validação ficam em
[`STATUS.md`](STATUS.md); decisões em [`DECISOES.md`](DECISOES.md).

**Branch:** `red-replica` · **Versão:** `2.0.0+6` · **Testes:** 1209 verdes
(0 skip; `flutter analyze` 0 issues)

## Situação por fase

| Fase | Entrega principal | Situação |
|---|---|---|
| F40 | Baseline, política de assets e decisões | Concluída (adaptada) |
| F41 | 151 frentes/costas/ícones nativos e 47 retratos de treinador | Concluída |
| F42 | Dados das 151 espécies, learnsets, evoluções e Pokédex | Concluída |
| F43 | 165 golpes e efeitos Gen 1 | Concluída |
| F44 | Motor de batalha Gen 1 e remoção do ruleset Gen 3 | Concluída |
| F45 | Itens, 55 TMs/HMs, lojas, uso de campo e Fly | Concluída |
| F46 | Treinadores, encontros, eventos de história e insígnias | Parcial |
| F47 | HUD, menu, transições, GPDex, time e resumos fiéis | Concluída |
| F48/F49 | Mundo Kanto: mapas, scripts, NPCs, eventos e campanha | Parcial |
| F50 | 151 gritos, 46 músicas, 94 SFX e manifesto de áudio | Concluída |
| F51 | Animações de golpe, partículas, captura e scanlines | Concluída |
| F52 | Documentação, QA em aparelho e release por ABI | Parcial |

## Principais entregas consolidadas

- **Mundo Red-only:** 222 mapas, 145 scripts/vínculos, 340 treinadores de mapa,
  58 áreas selvagens, campo (Corte/Força/Surf/Flash/Fly), barrancos, spinners,
  eventos ocultos, PCs, Cassino, Safari, trocas, prêmios e insígnias/TMs.
- **Campanha:** escolha do inicial nas Poké Bolas, rival, Pacote do Carvalho,
  Pokédex, ginásios, Viridian, Museu de Pewter, Casa do Bill, S.S. Anne, Torre
  de Lavender/Fuji, Dojô de Luta, Avaliador de Apelidos e eventos pós-Giovanni.
- **Interface:** fonte bitmap do Red em toda a UI, paletas SGB/DMG por mapa,
  batalha clássica, GPDex, Town Map/VOAR, ficha, caça-níqueis, troca/Cabo Link,
  animações nativas de overworld, faixa temporária com nome da área, atalhos
  SELECT/START fiéis ao Red e acessibilidade.
- **Áudio e arte:** assets derivados do `pret/pokered` por scripts
  determinísticos, sem sprites inventados; modos COR (SGB) e VERDE (DMG).
- **Modo VERDE (A7/B6):** tons exatos de `GbTones` em UI/textos, sprites,
  mundo e FX, sem filtro global aproximado; filtros de FX exatos por matriz afim.
- **Qualidade:** 1209 testes verdes, 0 skip; `flutter analyze` limpo; auditores
  de escopo, assets, scripts, paridade, NPCs, obtenção e strings. O processo de
  limpeza removeu código morto e assets órfãos sem tocar recursos dinâmicos.

## Pendências resumidas

- Completar QA manual em Android real (checklist em [`QA_DEVICE.md`](QA_DEVICE.md))
  e sideload/medição dos APKs release por ABI.
- Concluir eventos de história e chamadas customizadas restantes de F48/F49.
- Dívida A7/B6 resolvida em 2026-12-23 (tons exatos de `GbTones` no modo
  VERDE; ver D57 em [`DECISOES.md`](DECISOES.md)).

<!-- Histórico detalhado anterior consolidado em 2026-12-23 para reduzir
duplicação com CHANGELOG.md, STATUS.md e DECISOES.md. -->
