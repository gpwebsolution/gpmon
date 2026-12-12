# MAPAS — Kanto e progressão

Atualizado em 2026-12-11 · Responsável: DeepSeek (opencode)

## Formato

- Cada mapa do pokered tem largura×altura em **blocos**. Um bloco é 4×4 tiles de
  8×8 = 32×32 px. O jogador anda em passos de 16 px (meio bloco), conforme o
  Red.
- `tools/build_maps_from_pokered.py` lê `maps/`, `data/maps/` (headers, warps,
  objetos), `gfx/blocksets/` e `gfx/tilesets/` e gera `assets/maps/<nome>.json`
  + `assets/images/tilesets/` + `blocksets/`.
- Conexões norte/sul/leste/oeste com deslocamento; warps de ida e volta;
  eventos (placas, NPCs, itens ocultos, gatilhos ao pisar/entrar).

## Conteúdo obrigatório

Pallet Town, Rotas 1–25, Viridian, Pewter, Cerulean, Vermilion, Lavender,
Celadon, Fuchsia, Saffron, Cinnabar, Indigo Plateau; Floresta de Viridian;
Monte Moon (3 andares); Túnel Rock (2); Torre Pokémon (7); Estrada da Vitória
(3); Caverna Cerulean; Ilhas Seafoam (5); Mansão Pokémon (4); Zona Safári (4);
Power Plant; Silph Co. (11 andares); Game Corner e Hideout; S.S. Anne; todos os
interiores (casas, Marts, Centros, Ginásios, Dojo, Museu, Fan Club, Bike Shop,
Name Rater, Trade/Cable Club).

## Movimento e interação

- Passo com duração do Red (16 quadros andando; 8 de bicicleta — confirmar em
  `engine/overworld/`).
- Bump com SFX; barrancos (ledges) com salto; grama alta com animação e
  encontros por passo; água (Surf) com montaria e música; portas/escadas com
  warp; tiles de spin; pedras empurráveis (Força); árvores cortáveis (Corte);
  cavernas escuras (Flash); gelo (Seafoam); lixeiras do Surge.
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
