# DECISÕES de design

Atualizado em 2026-12-18 · Responsável: DeepSeek (opencode)

Formato: cada decisão tem uma alternativa **fiel ao Red** como padrão. Quando
houver divergência, ela é registrada aqui antes de implementar.

| # | Decisão | Padrão (fiel ao Red) | Alternativa |
|---|---|---|---|
| D1 | Conjunto de regras | **Gen 1 estrito**, um único ruleset. Remover Gen 3/habilidades/naturezas/shiny/item segurado. | Manter Gen 3 (rejeitado). |
| D2 | Viewport | **160×144 fixo**, escala inteira + letterbox; nada de esticar o quadro lógico. | Preencher com escala fracionária (opção). |
| D3 | Arte | **Sprites reais** do Red, 4 tons, alpha binário, `FilterQuality.none`. | Arte gerada por script (rejeitado). |
| D4 | Paleta | **COR (GBC)** por padrão; **VERDE (DMG)** selecionável. No modo COR, 4 tons exatos por paleta de espécie/treinador (`species_colors.json`/`trainer_colors.json`); no VERDE, PNG DMG original. | Só verde GB; filtro de cor aproximado. |
| D5 | Save | **Save v10** versionado (v9 na Fase 1 V4; v10 na Fase 2 V4 adiciona `shiny`/`shinyEnabled`), 3 slots, atômico (.tmp→rename), `.bak`, checksum FNV-1a obrigatório no envelope. Saves v6–v8 são migrados (v8→v9 ganha `testMode: false`; v6 ganha `gameVersion: red`); saves v≤5 (GPMON antigo/v1) são descartados com aviso. | Migrar saves antigos (inviável). |
| D6 | Bugs da Gen 1 | **Manter** (`keepOriginalBugs = true`), listados em `BUGS_ORIGINAIS.md`. | Corrigir (não fiel). |
| D7 | Mew | **Evento pós-jogo único (não original)**: após entrar no Hall da Fama, Mew nível 5 aparece na Mansão Pokémon 3F (`postgameOnly`, flag única `event_mew`). `evento: mew`. Documentado como divergência do Red, onde Mew só existia por evento externo. | Não obtível no fluxo normal (rejeitado pelo pedido de 151/151). |
| D8 | Nomes | Pokémon em inglês; UI/diálogos em **pt-BR**. Jogador/rival com sugestões traduzidas. | Nomes personalizados. |
| D9 | Distribuição | **Sideload (APK)**, sem Play Store/AAB; repo recomendado **privado**. | Play Store (rejeitado por direitos). |
| D10 | Determinismo | Todo RNG atrás de `GameRng` com seed; batalhas reproduzíveis. | `Random()` global. |
| D11 | Ghost→Psychic (Gen 1) | **0×**, conforme `data/types/type_matchups.asm` (`GHOST, PSYCHIC_TYPE, NO_EFFECT`). | Usar 1× (não fiel). |
| D12 | Baseline | Tag `gpmon-v1.1.0-baseline` preservada; histórico não reescrito. | — |
| D13 | Assets de terceiros | **Repositório privado**: sprites/mapas/áudio derivados do `pret/pokered` ficam versionados no git. O APK continua por sideload, sem loja. | Assets fora do git (regeneração local). |
| D14 | Áudio | **Síntese fiel por parâmetros**: as 4 vozes do Game Boy são renderizadas a partir de `audio/` e `cries.asm` do pokered; nenhum arquivo de áudio de terceiros entra no repo. | Composição original ou arquivos do autor. |
| D15 | Evolução por troca | **Item "Cabo Link"** (nome provisório pt-BR) permite Kadabra→Alakazam, Machoke→Machamp, Graveler→Golem e Haunter→Gengar no single-player. | Evoluir por nível ou manter bloqueado. |
| D16 | Conexões de mapa | **Transição contínua** nas bordas com o deslocamento em blocos do Red (já implementada em `world_game.dart`), sem warp automático. | Warp com fade na borda. |
| D17 | Cor do mundo (Fase B) | **Classe semântica por tile** com paleta de 4 tons em ordem de luminância; atlas único colorido no GERADOR (31 classes, 122 cores), classes determinísticas por índice e fallback por tileset/pixels. Modo GB usa o mesmo atlas com mapeamento verde em runtime; sprites/retratos seguem o PNG DMG no VERDE. | Paleta única por tileset (rejeitado: ficava tudo marrom/verde DMG). |
| D18 | UI, itens e efeitos (Fase C) | **Itens 16×16** e Pokébolas redesenhadas (Poké/Great/Ultra/Master/Safari) em 4 tons com alpha binário; HUD/HP/menu/partículas/esferas de golpe e `world_anim` coloridos no modo COR; título destaca Pikachu (dex 25) com `PaletteImage`; GPDex/time/resumo exibem `TypeBadge`; no VERDE, PNG DMG preservado. | Manter a arte/UI anterior (rejeitado). |
| D19 | Aposentadoria da v1 (Fase D) | **Runtime Gen 1-only**: `Data`/`Maps`/`Scripts` leem apenas `assets/*/gen1/`; áudio v1 e arte/dados legados removidos; `move_anims.json` mantém chaves legadas com fallback validado para os 165 golpes. | Manter loader v1 em paralelo (rejeitado: dívida e bundle inflado). |
| D20 | Versões Red/Blue (Fase 3) | **Red por padrão**; o Novo Jogo permite escolher **Vermelho** ou **Azul**, gravando `gameVersion` no save. Azul usa `wild_blue.json` (34 mapas com tabelas próprias) e `prizes_blue.json` (Abra 6/120, Clefairy 12/750, Nidorino 17/1200; Pinsir 20/2500, Dratini 24/4600, Porygon 18/6500; TMs iguais). Demais dados (sprites, mapas, treinadores, pesca) permanecem os do Red. | Só Red (não atende ao pedido de versões). |
| D21 | Arte nativa de UI e overworld (Fase 5) | **Gráficos nativos do Red** importados por `tools/import_assets.py --pokered` para `assets/images/ui/` e `assets/images/overworld/` (título, splash, intro, créditos, Town Map/RLE, ficha do treinador, caça-níqueis, troca/Game Boys/cabo, emotes, jogador/bicicleta/surf/pesca/sombra/fumaça/spinners/transição/cura); coloridos por `Phase5Palettes`/`PaletteImage`/`NativeSheetImage` no modo COR e PNG DMG original no VERDE, preservando a logo GPMON. Trocas e Cabo Link usam animação nativa; GPDex mostra AREA no Town Map; pausa mostra mapa de VOAR e ficha nativa; caça-níqueis abre overlay com apostas x1–x3; mundo usa sprites nativos do jogador e emotes. | Manter placeholders/arte anterior (rejeitado). |
| D22 | Creche Pokémon (F48/F49) | **Mecânica fiel do Red em runtime Dart** (`daycare_logic.dart` + `interactNpc`): 1 EXP por passo, taxa por níveis ganhos, recusa HM/time incompleto, aprendizado silencioso e persistência no save; o tradutor conservador continua fora desse evento. | Scripts customizados no tradutor (rejeitado: lógica de estado/party/dinheiro). |
| D23 | Insígnias/TMs de ginásio (F48/F49) | **Tabela `lib/game/gym_rewards.dart` indexada pelo mapa do ginásio** (mapa → classe, insígnia e TM), preenchendo `TrainerDef.badge` no loader e entregando a TM uma única vez ao ganhar a primeira insígnia; chave por mapa para não premiar Giovanni no Esconderijo Rocket/Silph Co. TMs: Brock TM34, Misty TM11, Lt. Surge TM24, Erika TM21, Koga TM06, Sabrina TM46, Blaine TM38, Giovanni TM27. | Scripts customizados no tradutor (rejeitado: recompensa de batalha). |
| D24 | Modo Teste (QA, Fase 1 V4) | **Opt-in em OPÇÕES → MODO TESTE**, padrão desligado; ao ligar, o save recebe `testMode: true` (save v9) de forma permanente e não conta para conquistas/estatísticas. O painel de pausa libera teleporte, geração, encontro selvagem forçado, itens/TMs/HMs/Master Balls, insígnias/dinheiro/moedas, GPDex completa, flags e reset de estáticos. Desligar a opção preserva o save marcado e oculta o painel; novo jogo só herda a opção se ela estiver ligada. | Ferramentas de desenvolvedor fora do jogo (rejeitado: QA precisa testar no aparelho). |
| D25 | Raridade, GPDex e Brilhantes (Fase 2 V4) | **Raridade derivada do Red** por `tools/build_rarity.py` (`assets/data/gen1/rarity.json`: 151 espécies; 89 comuns, 23 incomuns, 34 raras, 5 lendárias). GPDex ganha filtro **RARAS**, selo **RARA/LEND.** com ícone 8×8 de paleta própria, página **ONDE ENCONTRAR** (fontes do Red + Town Map) e **DADOS**; encontros raros mostram "Um POKéMON raro apareceu!", cintilam o sprite curto, e lendários tremem a tela — ambos respeitando `reduceFlashes`. **BRILHANTES (shiny) é opt-in**, padrão desligado, rolagem 1/512 só quando ligado, save v10 (`shiny`/`shinyEnabled`), paleta shiny própria, `sfx_shiny`, selo ★ no resumo e na GPDex. | Shiny sempre-ligado ou por evento externo (rejeitado: não é fiel ao Gen 1 estrito e precisa ser opcional). |
## Dívida técnica conhecida (A7/B6)

O mapeamento do filtro global do modo VERDE para os 4 tons ainda usa a matriz
`ColorFilter` aproximada de `PaletteService.gbFilter()` em
`lib/ui/fx/palette.dart`, embora `PaletteService.mapToGb()` exista. Os sprites
e retratos Gen 1 já usam o PNG DMG original no modo VERDE; a dívida afeta
apenas elementos de UI/outros desenhos que ainda passam pelo filtro global.
Registrada em `PENDENCIAS.md` para decisão futura.
