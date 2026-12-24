# MAPAS — Kanto e progressão

Atualizado em 2026-12-23 · Responsável: DeepSeek (opencode)

## Estado atual

Os **222 mapas** do Red são gerados em `assets/maps/gen1/` (+ `index.json`)
e carregados por `Maps.loadGen1()`, com o atlas `assets/images/tilesets/
gen1.png` (869 tiles, 64 colunas, 16 px). `MapDef` leva `tilesetImage`,
`tilesetColumns` e `tilesetTileSize`; `MapRenderCache` corta o tile na coluna
certa e `world_game.dart` pré-carrega/seleciona o tileset por mapa. Os mapas
v1 foram removidos na Fase D; `Maps.load()` e `Maps.loadGen1()` leem somente a
fonte Gen 1.

## Cores do mundo (Fase B)

O atlas `gen1.png` é colorido por **classe semântica** (`tools/tile_classes.py`)
em vez de uma paleta única por tileset: 31 paletas de 4 tons (122 cores no
atlas), com telhados vermelhos, paredes claras, janelas azuis, água azul,
árvores/grama verdes, caminhos/calçadas neutros, cavernas terrosas e pisos
internos distintos. `map_tileset.json` traz `classes` com a contagem de tiles
por classe; a colorização é determinística e auditada por
`tools/colorize_gen1_tileset.py`. As 25 capturas principais estão em
`docs/galeria/mapas_<mapa>.png` (geradas por `tools/render_map_evidence.py`).
Animações de água, flores, grama alta, degraus, placas e portas continuam
dirigidas pelo runtime sobre os mesmos índices especiais (`1` grama alta, `3`
água etc.).

## Formato

- Cada mapa do pokered tem largura×altura em **blocos**. Um bloco é 4×4 tiles de
  8×8 = 32×32 px. O jogador anda em passos de 16 px (meio bloco), conforme o
  Red.
- `tools/build_maps_from_pokered.py` lê `maps/`, `data/maps/` (headers, warps,
  objetos), `gfx/blocksets/` e `gfx/tilesets/` e gera `assets/maps/gen1/
  <nome>.json`, `assets/images/tilesets/gen1.png` e
  `assets/data/gen1/map_tileset.json`. A paridade é verificada com
  `--pokered /tmp/pokered --ptbr /tmp/pokeazul-ptbr --check` (223 arquivos,
  atlas e manifesto byte a byte).
- Conexões norte/sul/leste/oeste com deslocamento; warps de ida e volta;
  eventos (placas, NPCs, eventos ocultos, gatilhos ao pisar/entrar).
- Itens `TM_*`/`HM_*` do asm viram `tmNN`/`hmNN` no JSON. Os 12 encontros
  estáticos (Voltorb/Electrode/Zapdos, Mewtwo, Articuno, Moltres) saem como NPC
  com `staticSpecies`/`staticLevel` e já iniciam batalha via
  `Controller.startStatic` (flag `static:<npc>` ao vencer).
- Clerks de loja (14) são reconhecidos pelo label do script e viram
  `role: shop` + `shopId`; `SPRITE_NURSE` (13) vira `role: nurse` e usa a cura
  padrão do runtime.
- Com `--ptbr /tmp/pokeazul-ptbr`, falas de NPCs e placas vêm traduzidas
  (393 NPCs com fala); sem o argumento, caem no inglês do pokered.

## Conteúdo obrigatório

Pallet Town, Rotas 1–25, Viridian, Pewter, Cerulean, Vermilion, Lavender,
Celadon, Fuchsia, Saffron, Cinnabar, Indigo Plateau; Floresta de Viridian;
Monte Moon (3 andares); Túnel Rock (2); Torre Pokémon (7); Estrada da Vitória
(3); Caverna Cerulean; Ilhas Seafoam (5); Mansão Pokémon (4); Zona Safári (4);
Power Plant; Silph Co. (11 andares); Game Corner e Hideout; S.S. Anne; todos os
interiores (casas, Marts, Centros, Ginásios, Dojo, Museu, Fan Club, Bike Shop,
Name Rater, Trade/Cable Club).

## Movimento e interação

- Passo com duração do Red: 16 quadros por tile andando, 8 de bicicleta e 32
  para NPCs (D43; ver `lib/game/world/walk_animation.dart`).
- Bump com SFX; barrancos (ledges) com salto; grama alta com animação e
  encontros por passo; água (Surf) com montaria e música; portas/escadas com
  warp; tiles de spin; pedras empurráveis (Força); árvores cortáveis (Corte);
  cavernas escuras (Flash); correntes de água (Seafoam).
- Saída pela borda atravessa a conexão norte/sul/leste/oeste usando o
  deslocamento em blocos (`offset * 2`) e entra no tile oposto, sem fade/SFX de
  warp; sem Surf, a travessia é recusada quando o destino é água/sólido.
- A Caverna de Pedra (1F/B1F) fica escura até o jogador usar FLASH; pedras
  `SPRITE_BOULDER` só se movem com FORÇA, empurrando o jogador junto.
- Barrancos (`ledges`) dos mapas `OVERWORLD` são pulados na direção marcada,
  caindo duas casas à frente quando a queda é andável.
- Árvores de CORTE (`cutTrees`) dos 15 mapas `OVERWORLD`: a tecla A na frente
  da árvore usa CORTE e troca o bloco 2×2 por chão; sem o golpe, só avisa.
- Spinners (`spinners`) do Ginásio de Viridian e das bases Rocket B2F/B3F:
  pisar na seta inicia uma sequência de passos forçados, ignorando o direcional
  até o fim do caminho.
- Eventos ocultos (`hiddenEvents`) vêm de `data/events/hidden_events.asm` com a
  função e o argumento do Red; a tecla A no tile à frente pega os 52 itens
  escondidos e grava `hidden_item:<mapa>:<x>:<y>` no save. PCs
  (`OpenPokemonCenterPC`/`OpenRedsPC`/`BillsHousePC`), bancos
  (`BenchGuyTextPointers`), moedas escondidas (COIN CASE) e caça-níqueis
  (roletas `slot_machine_wheels.asm`) também respondem no mundo.
- Interruptores da Mansão (`switchDoors`) alternam blocos 2×2 conforme
  `EVENT_MANSION_SWITCH_ON`; o quiz de Cinnabar (`gymGates`) destranca o portão
  da pergunta certa (`EVENT_CINNABAR_GYM_GATE<n>_UNLOCKED`).
- A colisão de cada tile 16×16 usa o subtile 8×8 inferior esquerdo (o que o Red
  consulta nos pés); por isso pisos de Centro Pokémon, Loja, Cassino,
  Laboratório, Museu e Portões são andáveis.
- Lixeiras do Ginásio de Vermilion (`GymTrashScript`): a 1ª trava sorteia uma
  das 15 lixeiras, a 2ª sorteia uma vizinha pela tabela `GymTrashCans`
  (preservando o bug original) e libera `EVENT_2ND_LOCK_OPENED`; errar a 2ª
  reinicia as travas.
- Porta motorizada do Ginásio de Vermilion (`door`, blocos `$24`/`$05` em
  (4,4)) abre quando as duas travas estão resolvidas e é reaplicada em cada
  carga do mapa.
- Estátuas de ginásio (`GymStatues`, precisa encarar para cima) mostram
  cidade, líder e os treinadores que venceram, com a insígnia vinda de
  `data/maps/badge_maps.asm` (`gym` nos mapas).
- NPCs com movimento, linha de visão do treinador ("!" + caminhada), diálogo,
  vendedor, enfermeira (cura animada), placas.
- Encontros: contador de passos, taxa por mapa, grama vs. água, repelente,
  pesca (3 varas), Safári (isca/pedra/bola, 500 passos).

## Flags de evento

Reimplementar `wram_event_flags` (~250 flags) com os mesmos gatilhos dos
scripts do pokered. Cada script em `assets/scripts/` vira dado.

## Validação

`tools/verify_parity.py` + teste de:
- warps bidirecionais e conexões simétricas;
- tiles válidos (dentro do tileset);
- alcançabilidade (BFS) dos ginásios e itens obrigatórios;
- grafo de progressão sem soft-lock.
