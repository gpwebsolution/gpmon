#!/usr/bin/env python3
"""Converte os mapas iniciais do GPMON para JSON no formato Tiled.

Este script é apenas uma ferramenta de conversão reprodutível. O jogo lê
somente assets/maps/*.json em tempo de execução.
"""
import json
import os

from tileset import (
    TILE_COUNT,
    PATH_EDGE_BASE,
    SAND_TILE,
    CAVE_TILE,
    CAVE_WALL_TILE,
    WOOD_TILE,
    SHORE_TILE,
    SHADOW_TILE,
)

TILE = {
    '.': 0, ',': 1, '_': 2, '~': 3, 'T': 4, 'W': 5, 'R': 6, 'D': 7,
    'f': 8, 'S': 9, '*': 10, '=': 11, 'H': 12, 'r': 13, 'B': 14, 'b': 15,
    'X': 16,
    's': SAND_TILE, 'c': CAVE_TILE, 'k': CAVE_WALL_TILE, 'w': WOOD_TILE,
    'v': SHORE_TILE,
}
SOLID = set('~TWRk S=Bb'.replace(' ', ''))

# Sprite próprio para NPCs com papel visual distinto. Treinadores genéricos
# continuam usando `trainer`; elites/campeão/líderes ganham paletas próprias.
NPC_SPRITES = {
    'minerador': 'miner',
    'explorador': 'explorer',
    'marujo': 'sailor',
    'marinheiro': 'sailor',
    'pescador': 'fisher',
    'mom': 'mom',
    'menino': 'kid',
    'guarda_liga': 'guard',
    'lojista': 'shop',
    'lojista_porto': 'shop',
    'loja_tm': 'shop',
    'guia': 'guide',
    'viajante': 'traveler',
    'champion': 'champion',
    'elite1': 'elite',
    'elite2': 'elite',
    'elite3': 'elite',
    'elite4': 'elite',
    'lider2': 'leader',
    'lider': 'leader',
}


def path_mask(rows, x, y):
    """Máscara dos lados onde o caminho encosta em outro piso (N/S/W/E)."""
    height = len(rows)
    width = len(rows[0])
    mask = 0
    if y == 0 or rows[y - 1][x] != '_':
        mask |= 1
    if y == height - 1 or rows[y + 1][x] != '_':
        mask |= 2
    if x == 0 or rows[y][x - 1] != '_':
        mask |= 4
    if x == width - 1 or rows[y][x + 1] != '_':
        mask |= 8
    return mask


def ground_tile(rows, x, y, ch):
    if ch == '_':
        return PATH_EDGE_BASE + path_mask(rows, x, y)
    return TILE[ch]


def grid(width, height, fill='.', border='T', features=None):
    """Monta um mapa retangular com borda e recursos pontuais."""
    g = [[border if x in (0, width - 1) or y in (0, height - 1) else fill
          for x in range(width)] for y in range(height)]
    for (x, y), ch in (features or {}).items():
        g[y][x] = ch
    return [''.join(row) for row in g]


def league_room(name, bottom_map, top_map, trainer_id, display, script,
                battle_bg='gym'):
    """Sala padrão da Liga: portas ao sul/norte, Elite e atendente de cura."""
    return {
        'name': name,
        'bgm': 'bgm_league.wav',
        'battleBg': battle_bg,
        'rows': grid(12, 10, fill='.', border='W', features={
            (5, 0): 'D', (6, 0): 'D', (5, 9): 'D', (6, 9): 'D',
            (5, 3): 'r', (6, 3): 'r',
        }),
        'warps': [
            (5, 9, bottom_map, 5, 1, 'down', None, None),
            (6, 9, bottom_map, 6, 1, 'down', None, None),
            (5, 0, top_map, 5, 8, 'up', None, None),
            (6, 0, top_map, 6, 8, 'up', None, None),
        ],
        'signs': [],
        'npcs': [
            (trainer_id, 5, 3, 'down', 'trainer', 'trainer', script,
             trainer_id, 4, display),
            (f'heal_{trainer_id}', 2, 2, 'down', 'nurse', 'talk',
             'league_heal', None, 0, 'Atendente da Liga'),
        ],
    }


MAPS = {
    'village': {
        'name': 'Vila Origem',
        'bgm': 'bgm_city.wav',
        'rows': [
            'TTTTTTTTT__TTTTTTTTT',
            'T........__........T',
            'T..*.....__........T',
            'T..RRR...__..RRRRR.T',
            'T..RRR...__..RRRRR.T',
            'T..WDW...__..WWDWW.T',
            'T...____________...T',
            'T......S...........T',
            'T................*.T',
            'T..RRR.......~~~~~.T',
            'T..RRR.......~~~~~.T',
            'T..WDW.......~~~~~.T',
            'T......S.....~~~~~.T',
            'T..................T',
            'T.*..........*.....T',
            'TTTTTTTTTTTTTTTTTTTT',
        ],
        'warps': [
            (4, 5, 'home', 3, 5, 'up', None, None),
            (15, 5, 'lab', 4, 6, 'up', None, None),
            (4, 11, 'center', 3, 4, 'up', None, None),
            (9, 0, 'route1', 9, 18, 'up', 'starter',
             'Ainda não é seguro sair sem uma criatura! Fale com o Professor no laboratório.'),
            (10, 0, 'route1', 10, 18, 'up', 'starter',
             'Ainda não é seguro sair sem uma criatura! Fale com o Professor no laboratório.'),
        ],
        'signs': [
            (7, 7, 'VILA ORIGEM - Onde toda grande aventura começa.', 'sign_village_1'),
            (7, 12, 'CENTRO DE CURA - Cuidamos das suas criaturas!', 'sign_village_2'),
        ],
        'npcs': [
            ('v1', 9, 8, 'down', 'villager', 'talk', 'npc_v1', None, 0, 'Morador'),
            ('v2', 12, 13, 'left', 'trainer', 'talk', 'npc_v2', None, 0, 'Morador'),
            ('lojista', 11, 8, 'down', 'villager', 'shop', None, None, 0, 'Lojista',
             'village'),
            ('ajudante', 13, 8, 'left', 'prof', 'dex', None, None, 0, 'Ajudante'),
        ],
        'items': [
            (17, 13, 'potion', 1, 'item_village_potion', None),
        ],
    },
    'home_up': {
        'name': 'Quarto',
        'bgm': 'bgm_world.wav',
        'rows': [
            'WWWWWWWW',
            'WBBwwbbW',
            'WwwwwwwW',
            'WwwrrwwW',
            'WwwrrwwW',
            'WwwwwwXW',
            'WWWWWWWW',
        ],
        'warps': [(6, 5, 'home', 6, 5, 'down', None, None)],
        'signs': [],
        'npcs': [],
    },
    'home': {
        'name': 'Sua Casa',
        'bgm': 'bgm_world.wav',
        'rows': [
            'WWWWWWWW',
            'WBBwwbbW',
            'WwwwwwwW',
            'WwwrrwwW',
            'WwwrrwwW',
            'WwwwwwXW',
            'WWWDWWWW',
        ],
        'warps': [
            (3, 6, 'village', 4, 6, 'down', None, None),
            (6, 5, 'home_up', 6, 5, 'up', None, None),
        ],
        'signs': [],
        'npcs': [
            ('mom', 5, 2, 'down', 'villager', 'talk', 'npc_mom', None, 0, 'Mãe'),
        ],
        'items': [
            (2, 2, 'potion', 1, 'item_home_potion', None),
        ],
    },
    'lab': {
        'name': 'Laboratório',
        'bgm': 'bgm_world.wav',
        'rows': [
            'WWWWWWWWWW',
            'WBBBffBBBW',
            'WffffffffW',
            'WffffffffW',
            'WfffrrfffW',
            'WffffffffW',
            'WffffffffW',
            'WWWWDWWWWW',
        ],
        'warps': [(4, 7, 'village', 15, 6, 'down', None, None)],
        'signs': [],
        'npcs': [
            ('prof', 4, 2, 'down', 'prof', 'prof', 'npc_prof', None, 0, 'Prof. Carvalho'),
            ('rival_lab', 6, 3, 'left', 'rival', 'talk', 'npc_lab_rival', None, 0, 'Davi'),
        ],
    },
    'center': {
        'name': 'Centro de Cura',
        'bgm': 'bgm_center.wav',
        'rows': [
            'WWWWWWWW',
            'WBfHHfBW',
            'WffffffW',
            'WffrrffW',
            'WffffffW',
            'WWWDWWWW',
        ],
        'warps': [(3, 5, 'village', 4, 12, 'down', None, None)],
        'signs': [],
        'npcs': [
            ('nurse', 3, 2, 'down', 'nurse', 'nurse', 'npc_nurse', None, 0, 'Enfermeira'),
            ('pc', 5, 3, 'down', 'villager', 'pc', None, None, 0, 'PC'),
        ],
    },
    'route1': {
        'name': 'Rota 1',
        'bgm': 'bgm_forest.wav',
        'wildPool': ['folhinha', 'gotinha', 'brasito'],
        'wildMin': 3,
        'wildMax': 5,
        'encounterRate': 41,
        'encounterId': 'route1',
        'rareEncounterId': 'rare_route1',
        'weather': 'snow',
        'rows': [
            'TTTTTTTTT..TTTTTTTTT',
            'T,,,,....__....,,,,T',
            'T,,,,....__....,,,,T',
            'T..,,....__....,,..T',
            'T..,,....__.......*T',
            'T........__........T',
            'TTT======__======TTT',
            'T..,,,,..__..,,,...T',
            'T..,,,,,.__.,,,,...T',
            'T..,,,,,.__........T',
            'T........__........T',
            'T.~~~~...__....TT..T',
            'T.~~~~...__....TT..T',
            'T.~~~~.,,__,,......T',
            'T......,,__,,......T',
            'T..*...,,__,,..*...T',
            'T........__........T',
            'T......S.__........T',
            'TTTTTTTTT__TTTTTTTTT',
            'TTTTTTTTT__TTTTTTTTT',
        ],
        'warps': [
            (9, 19, 'village', 9, 1, 'down', None, None),
            (10, 19, 'village', 10, 1, 'down', None, None),
            (9, 0, 'route2', 9, 18, 'up', None, None),
            (10, 0, 'route2', 10, 18, 'up', None, None),
        ],
        'signs': [
            (7, 17, 'ROTA 1 - Cuidado com a grama alta! Criaturas selvagens à vista.', 'sign_route1'),
        ],
        'npcs': [
            ('rival', 9, 10, 'down', 'rival', 'trainer', 'npc_rival', 'rival', 3, 'Rival Davi'),
            ('caio', 4, 8, 'right', 'trainer', 'trainer', 'npc_caio', 'caio', 4, 'Treinador Caio'),
            ('lider', 9, 2, 'down', 'prof', 'trainer', 'npc_lider', 'lider', 4, 'Líder Rocha'),
        ],
        'items': [
            (16, 4, 'ball', 1, 'item_route1_ball', None),
        ],
    },
    'route2': {
        'name': 'Rota 2',
        'bgm': 'bgm_forest.wav',
        'battleBg': 'water',
        'wildPool': ['faisca', 'pipiu', 'pedrita', 'floco'],
        'wildMin': 5,
        'wildMax': 8,
        'encounterRate': 43,
        'encounterId': 'route2',
        'rareEncounterId': 'rare_route2',
        'weather': 'rain',
        'rows': grid(20, 20, features={
            (9, 0): '.', (10, 0): '.', (9, 19): '.', (10, 19): '.',
            **{(x, y): ',' for x in (9, 10) for y in range(1, 19)},
            **{(x, y): ',' for x in range(2, 8) for y in range(3, 8)},
            **{(x, y): ',' for x in range(12, 18) for y in range(8, 14)},
            **{(x, y): ',' for x in range(2, 7) for y in range(12, 17)},
            **{(x, y): '~' for x in range(3, 7) for y in range(12, 16)},
            **{(x, y): 'T' for x in range(13, 18) for y in range(3, 7)},
            (5, 9): '*', (16, 15): '*', (4, 17): '*',
        }),
        'warps': [
            (9, 19, 'route1', 9, 1, 'down', None, None),
            (10, 19, 'route1', 10, 1, 'down', None, None),
            (9, 0, 'town2', 10, 17, 'up', None, None),
            (10, 0, 'town2', 11, 17, 'up', None, None),
        ],
        'signs': [
            (5, 10, 'ROTA 2 - Grama alta e treinadores experientes. Siga ao norte para a cidade.', 'sign_route2'),
        ],
        'npcs': [
            ('bento', 7, 10, 'down', 'trainer', 'trainer', 'npc_bento', 'bento', 3, 'Treinador Bento'),
            ('viajante', 14, 14, 'left', 'villager', 'talk', 'npc_viajante', None, 0, 'Viajante'),
        ],
        'items': [
            (6, 10, 'superpotion', 1, 'item_route2_superpotion', None),
        ],
    },
    'town2': {
        'name': 'Cidade Brisa',
        'bgm': 'bgm_city.wav',
        'rows': grid(22, 18, features={
            (10, 0): '.', (11, 0): '.', (10, 17): '.', (11, 17): '.',
            (0, 9): '_', (0, 10): '_',
            **{(x, y): '.' for x in (10, 11) for y in range(1, 17)},
            **{(x, y): '.' for x in range(2, 20) for y in (9, 10)},
            **{(x, y): 'W' for x in range(14, 20) for y in range(3, 7)},
            (16, 6): 'D', (16, 7): '.',
            **{(x, y): 'T' for x in range(2, 6) for y in range(3, 7)},
            **{(x, y): 'T' for x in range(18, 21) for y in range(12, 16)},
            (3, 14): '*', (18, 14): '*', (12, 11): '*',
        }),
        'warps': [
            (10, 17, 'route2', 9, 1, 'down', None, None),
            (11, 17, 'route2', 10, 1, 'down', None, None),
            (16, 6, 'gym', 4, 10, 'up', None, None),
            (10, 0, 'league_gate', 5, 8, 'up', None, None),
            (11, 0, 'league_gate', 6, 8, 'up', None, None),
            (0, 9, 'route3', 18, 9, 'left', None, None),
            (0, 10, 'route3', 18, 10, 'left', None, None),
        ],
        'signs': [
            (9, 12, 'CIDADE BRISA - O ginásio fica a leste. TMs à venda na praça.', 'sign_town2'),
            (9, 1, 'LIGA GPMON - Ao norte. Exige as duas insígnias dos ginásios.', None),
            (2, 11, 'ROTA 3 - A oeste, em direção à Cidade Porto.', None),
        ],
        'npcs': [
            ('loja_tm', 7, 9, 'down', 'villager', 'shop', None, None, 0, 'Vendedor de TMs', 'tm'),
            ('morador2', 4, 10, 'right', 'villager', 'talk', 'npc_morador2', None, 0, 'Morador'),
            ('guia', 16, 8, 'down', 'villager', 'talk', 'npc_guia', None, 0, 'Guia do Ginásio'),
        ],
    },
    'route3': {
        'name': 'Rota 3',
        'bgm': 'bgm_forest.wav',
        'battleBg': 'water',
        'wildPool': ['gotinha', 'faisca', 'pipiu', 'floco'],
        'wildMin': 9,
        'wildMax': 12,
        'encounterRate': 45,
        'encounterId': 'route3',
        'rareEncounterId': 'rare_route3',
        'weather': 'rain',
        'rows': grid(20, 16, features={
            (0, 9): '_', (0, 10): '_', (19, 9): '_', (19, 10): '_',
            **{(x, y): '_' for x in range(1, 19) for y in (9, 10)},
            **{(x, y): ',' for x in range(2, 7) for y in range(3, 8)},
            **{(x, y): ',' for x in range(12, 18) for y in range(3, 8)},
            **{(x, y): ',' for x in range(2, 7) for y in range(11, 14)},
            **{(x, y): ',' for x in range(12, 18) for y in range(11, 14)},
            **{(x, y): 's' for x in (7, 12) for y in range(1, 5)},
            **{(x, y): '~' for x in range(8, 12) for y in range(1, 5)},
            **{(x, y): 's' for x in range(7, 13) for y in (5,)},
            **{(x, y): 'v' for x in range(8, 12) for y in (5,)},
            (7, 11): 'S',
            (5, 2): '*', (15, 2): '*', (5, 14): '*', (15, 14): '*',
        }),
        'warps': [
            (19, 9, 'town2', 2, 9, 'right', None, None),
            (19, 10, 'town2', 2, 10, 'right', None, None),
            (0, 9, 'town3', 20, 9, 'left', None, None),
            (0, 10, 'town3', 20, 10, 'left', None, None),
        ],
        'signs': [
            (7, 11, 'ROTA 3 - Chuva fina e criaturas de água. Cidade Porto a oeste.', 'sign_route3'),
        ],
        'npcs': [
            ('tino', 9, 8, 'down', 'trainer', 'trainer', 'npc_tino', 'tino', 3, 'Pescador Tino'),
        ],
        'items': [
            (10, 12, 'ball', 1, 'item_route3_ball', None),
        ],
    },
    'town3': {
        'name': 'Cidade Porto',
        'bgm': 'bgm_city.wav',
        'battleBg': 'water',
        'weather': 'rain',
        'rows': grid(22, 18, features={
            (21, 9): '_', (21, 10): '_',
            **{(x, y): '_' for x in (10, 11) for y in range(1, 17)},
            **{(x, y): '_' for x in range(1, 21) for y in (9, 10)},
            **{(x, y): 'R' for x in range(3, 9) for y in (3, 4)},
            **{(x, y): 'W' for x in range(3, 9) for y in (5,)},
            (5, 5): 'D', (5, 6): '_',
            **{(x, y): 'R' for x in range(14, 20) for y in (3, 4)},
            **{(x, y): 'W' for x in range(14, 20) for y in (5,)},
            (16, 5): 'D', (16, 6): '_',
            **{(x, y): 'T' for x in range(2, 7) for y in range(12, 16)},
            **{(x, y): 's' for x in range(14, 21) for y in (11,)},
            **{(x, y): 's' for y in range(12, 16) for x in (13, 20)},
            **{(x, y): '~' for x in range(14, 20) for y in range(12, 16)},
            **{(x, y): 's' for x in range(13, 21) for y in (16,)},
            **{(x, y): 'v' for x in range(14, 20) for y in (16,)},
            (4, 7): 'S', (15, 7): 'S', (13, 11): 'S',
            (12, 12): '*', (7, 12): '*', (18, 2): '*',
        }),
        'warps': [
            (21, 9, 'route3', 1, 9, 'right', None, None),
            (21, 10, 'route3', 1, 10, 'right', None, None),
            (5, 5, 'store', 4, 4, 'up', None, None),
            (16, 5, 'house_porto', 4, 4, 'up', None, None),
            (17, 13, 'sea_route', 2, 6, 'left', None, None),
        ],
        'signs': [
            (4, 7, 'CIDADE PORTO - O cheiro do mar anuncia novas aventuras.', 'sign_town3'),
            (15, 7, 'LOJA PORTO - Poções, Esferas e Pedras evolutivas.', None),
            (13, 11, 'ROTA MARÍTIMA - Fale com o Pescador e use Surf para atravessar o mar.', 'sign_sea'),
        ],
        'npcs': [
            ('marinheiro', 9, 11, 'right', 'villager', 'talk', 'npc_marinheiro', None, 0, 'Marinheiro'),
            ('menino', 8, 12, 'down', 'villager', 'talk', 'npc_menino', None, 0, 'Menino'),
        ],
    },
    'store': {
        'name': 'Loja Porto',
        'bgm': 'bgm_world.wav',
        'rows': [
            'WWWWWWWWWW',
            'WBBwwwwBBW',
            'WwwwwwwwwW',
            'WwwrrrrwwW',
            'WwwwwwwwwW',
            'WWWWDWWWWW',
        ],
        'warps': [(4, 5, 'town3', 5, 6, 'down', None, None)],
        'signs': [],
        'npcs': [
            ('lojista_porto', 4, 2, 'down', 'villager', 'shop', None, None, 0, 'Lojista do Porto', 'porto'),
            ('cliente', 7, 3, 'left', 'villager', 'talk', 'npc_cliente_porto', None, 0, 'Cliente'),
        ],
    },
    'house_porto': {
        'name': 'Casa do Pescador',
        'bgm': 'bgm_world.wav',
        'rows': [
            'WWWWWWWWWW',
            'WBBwwwwbbW',
            'WwwwwwwwwW',
            'WwwrrrrwwW',
            'WwwwwwwwwW',
            'WWWWDWWWWW',
        ],
        'warps': [(4, 5, 'town3', 16, 6, 'down', None, None)],
        'signs': [],
        'npcs': [
            ('pescador', 6, 2, 'down', 'villager', 'talk', 'npc_pescador', None, 0, 'Pescador'),
        ],
    },
    'sea_route': {
        'name': 'Rota Marítima',
        'bgm': 'bgm_forest.wav',
        'battleBg': 'water',
        'wildPool': ['gotinha', 'pipiu', 'floco', 'marezao'],
        'wildMin': 12,
        'wildMax': 15,
        'encounterRate': 40,
        'encounterId': 'sea_route',
        'weather': 'rain',
        'rows': grid(20, 14, fill='~', border='~', features={
            **{(x, y): '.' for x in range(2, 6) for y in range(5, 9)},
            **{(x, y): '.' for x in range(12, 18) for y in range(5, 10)},
            (4, 5): 'S', (15, 8): 'X',
            (2, 8): 'T', (5, 8): 'T', (16, 6): 'T', (17, 6): 'T',
        }),
        'warps': [
            (2, 6, 'town3', 13, 13, 'right', None, None),
            (15, 8, 'cave1', 5, 11, 'up', None, None),
        ],
        'signs': [
            (4, 5, 'ROTA MARÍTIMA - Use Surf para atravessar. A caverna fica a leste.', 'sign_sea'),
        ],
        'npcs': [
            ('marujo', 13, 6, 'down', 'villager', 'talk', 'npc_marujo', None, 0, 'Marujo'),
        ],
        'items': [
            (14, 7, 'superpotion', 1, 'item_sea_route_superpotion', None),
        ],
    },
    'cave1': {
        'name': 'Caverna Costeira',
        'bgm': 'bgm_cave.wav',
        'battleBg': 'cave',
        'wildPool': ['pedrita', 'floco', 'geada'],
        'wildMin': 12,
        'wildMax': 16,
        'encounterRate': 38,
        'encounterId': 'cave1',
        'rows': grid(16, 14, fill='c', border='k', features={
            (5, 11): 'X',
            (7, 3): 'X', (8, 3): 'S',
            (3, 8): 'r',
            **{(x, y): 'k' for x in range(10, 14) for y in range(2, 6)},
            **{(x, y): '~' for x in range(11, 14) for y in range(9, 12)},
            (6, 6): 'k', (9, 6): 'k', (6, 9): 'k', (9, 9): 'k',
        }),
        'warps': [
            (5, 11, 'sea_route', 15, 7, 'down', None, None),
            (7, 3, 'cave1_deep', 7, 11, 'up', 'cave_open',
             'Uma rocha bloqueia a passagem. Pise na placa para abrir.'),
        ],
        'signs': [
            (8, 3, 'A rocha só cede com o mecanismo da caverna. A placa fica a oeste.', 'sign_cave'),
        ],
        'triggers': [
            (3, 8, 1, 1, 'cave_plate', None, 'plate'),
        ],
        'npcs': [
            ('minerador', 4, 5, 'down', 'villager', 'talk', 'npc_minerador', None, 0, 'Minerador'),
        ],
        'items': [
            (12, 7, 'leaf_stone', 1, 'item_cave1_leaf_stone', None),
        ],
    },
    'cave1_deep': {
        'name': 'Fundo da Caverna',
        'bgm': 'bgm_cave.wav',
        'battleBg': 'cave',
        'rows': grid(14, 14, fill='c', border='k', features={
            (7, 11): 'X',
            (7, 3): 'r', (8, 3): 'S',
            **{(x, y): 'k' for x in range(2, 5) for y in range(2, 5)},
            **{(x, y): '~' for x in range(9, 12) for y in range(6, 9)},
        }),
        'warps': [
            (7, 11, 'cave1', 7, 4, 'down', None, None),
        ],
        'signs': [
            (8, 3, 'FUNDO DA CAVERNA - O explorador guarda uma recompensa.', 'sign_deep'),
        ],
        'npcs': [
            ('explorador', 6, 4, 'down', 'villager', 'talk', 'cave_reward',
             None, 0, 'Explorador'),
        ],
        'items': [
            (2, 10, 'item_tm03', 1, 'item_cave1_deep_tm03', None),
        ],
    },
    'gym': {
        'name': 'Ginásio Brisa',
        'bgm': 'bgm_battle_leader.wav',
        'battleBg': 'gym',
        'rows': grid(9, 12, fill='.', border='W', features={
            (4, 11): 'D',
            (2, 4): 'R', (6, 4): 'R', (2, 8): 'R', (6, 8): 'R',
        }),
        'warps': [
            (4, 11, 'town2', 16, 7, 'down', None, None),
        ],
        'signs': [
            (1, 10, 'GINÁSIO BRISA - Líder Maré. Vença para conquistar a Insígnia Onda.', 'sign_gym'),
        ],
        'npcs': [
            ('lider2', 4, 2, 'down', 'trainer', 'trainer', 'npc_lider2', 'lider2', 4, 'Líder Maré'),
            ('gym1', 4, 7, 'down', 'trainer', 'trainer', 'npc_gym1', 'gym1', 3, 'Treinador Nilo'),
        ],
    },
    'league_gate': {
        'name': 'Liga GPMON - Portão',
        'bgm': 'bgm_league.wav',
        'battleBg': 'gym',
        'rows': grid(12, 10, fill='.', border='W', features={
            (5, 0): 'D', (6, 0): 'D', (5, 9): 'D', (6, 9): 'D',
            (4, 4): 'r', (7, 4): 'r',
        }),
        'warps': [
            (5, 9, 'town2', 10, 1, 'down', None, None),
            (6, 9, 'town2', 11, 1, 'down', None, None),
            (5, 0, 'league_elite1', 5, 8, 'up', 'league_open',
             'O portão exige as duas insígnias dos ginásios.'),
            (6, 0, 'league_elite1', 6, 8, 'up', 'league_open',
             'O portão exige as duas insígnias dos ginásios.'),
        ],
        'signs': [
            (1, 8, 'LIGA GPMON - Vença os quatro Elites e o Campeão.', None),
        ],
        'npcs': [
            ('guarda_liga', 4, 4, 'right', 'villager', 'talk', 'league_gate',
             None, 0, 'Guarda da Liga'),
        ],
    },
    'league_elite1': league_room(
        'Liga GPMON - Elite Bruma', 'league_gate', 'league_elite2',
        'elite1', 'Elite Bruma', 'npc_elite1'),
    'league_elite2': league_room(
        'Liga GPMON - Elite Brasa', 'league_elite1', 'league_elite3',
        'elite2', 'Elite Brasa', 'npc_elite2'),
    'league_elite3': league_room(
        'Liga GPMON - Elite Vendaval', 'league_elite2', 'league_elite4',
        'elite3', 'Elite Vendaval', 'npc_elite3'),
    'league_elite4': league_room(
        'Liga GPMON - Elite Muralha', 'league_elite3', 'champion_room',
        'elite4', 'Elite Muralha', 'npc_elite4', battle_bg='cave'),
    'champion_room': {
        'name': 'Liga GPMON - Sala do Campeão',
        'bgm': 'bgm_cave.wav',
        'battleBg': 'cave',
        'rows': grid(14, 11, fill='.', border='W', features={
            (5, 10): 'D', (6, 10): 'D',
            (6, 3): 'r', (7, 3): 'r',
        }),
        'warps': [
            (5, 10, 'league_elite4', 5, 1, 'down', None, None),
            (6, 10, 'league_elite4', 6, 1, 'down', None, None),
        ],
        'signs': [
            (1, 9, 'SALA DO CAMPEÃO - A última batalha da Liga.', None),
        ],
        'npcs': [
            ('champion', 6, 3, 'down', 'trainer', 'trainer', 'npc_champion',
             'champion', 4, 'Campeão Aurélio'),
            ('heal_champion', 2, 8, 'down', 'nurse', 'talk', 'league_heal',
             None, 0, 'Atendente da Liga'),
        ],
    },
}


def _set_tile(rows, x, y, ch):
    row = list(rows[y])
    row[x] = ch
    rows[y] = ''.join(row)


def _trainer_npc(trainer_id, x, y, direction, sight, display):
    return (trainer_id, x, y, direction, 'trainer', 'trainer',
            f'npc_{trainer_id}', trainer_id, sight, display, None)


def _talk_npc(npc_id, x, y, direction, script, display):
    return (npc_id, x, y, direction, 'villager', 'talk', script,
            None, 0, display, None)


def _town_spec(name, key, south, north, gym, shop_id, npcs, signs, items=(),
               bgm='bgm_city.wav', weather=None):
    features = {
        (9, 0): '_', (10, 0): '_', (9, 17): '_', (10, 17): '_',
        **{(x, y): '_' for x in (9, 10) for y in range(1, 17)},
        **{(x, y): '_' for x in range(1, 19) for y in (9, 10)},
        **{(x, y): 'R' for x in range(3, 8) for y in (3, 4)},
        **{(x, y): 'W' for x in range(3, 8) for y in (5,)},
        (5, 5): 'D', (5, 6): '_', (5, 7): '_', (5, 8): '_',
        **{(x, y): 'R' for x in range(12, 17) for y in (3, 4)},
        **{(x, y): 'W' for x in range(12, 17) for y in (5,)},
        (3, 14): '*', (16, 14): '*',
    }
    actors = list(npcs) + [
        (f'nurse_{key}', 15, 8, 'down', 'nurse', 'nurse', 'npc_nurse',
         None, 0, 'Enfermeira'),
        (f'shop_{key}', 13, 8, 'down', 'villager', 'shop', None, None, 0,
         'Lojista', shop_id),
        (f'guia_{key}', 7, 8, 'down', 'villager', 'talk', f'npc_guia_{key}',
         None, 0, 'Guia'),
    ]
    spec = {
        'name': name,
        'bgm': bgm,
        'rows': grid(20, 18, features=features),
        'warps': [
            (9, 17, south, 9, 1, 'down', None, None),
            (10, 17, south, 10, 1, 'down', None, None),
            (9, 0, north, 9, 14, 'up', None, None),
            (10, 0, north, 10, 14, 'up', None, None),
            (5, 5, gym, 4, 10, 'up', None, None),
        ],
        'signs': list(signs),
        'npcs': actors,
        'items': list(items),
    }
    if weather:
        spec['weather'] = weather
    return spec


def _route_spec(name, south, north, encounter, npcs, signs, items=(),
                bgm='bgm_forest.wav', battle_bg='grass', weather=None,
                features_extra=None, surf_enc=None, fishing_enc=None,
                cave_enc=None):
    features = {
        (9, 0): '_', (10, 0): '_', (9, 15): '_', (10, 15): '_',
        **{(x, y): '_' for x in (9, 10) for y in range(1, 15)},
        **{(x, y): ',' for x in range(2, 8) for y in range(3, 8)},
        **{(x, y): ',' for x in range(12, 18) for y in range(3, 8)},
        **{(x, y): ',' for x in range(2, 8) for y in range(10, 14)},
        **{(x, y): ',' for x in range(12, 18) for y in range(10, 14)},
        (3, 2): '*', (16, 13): '*',
    }
    if features_extra:
        features.update(features_extra)
    spec = {
        'name': name,
        'bgm': bgm,
        'battleBg': battle_bg,
        'encounterRate': 42,
        'encounterId': encounter,
        'rows': grid(20, 16, features=features),
        'warps': [
            (9, 15, south, 9, 1, 'down', None, None),
            (10, 15, south, 10, 1, 'down', None, None),
            (9, 0, north, 9, 16, 'up', None, None),
            (10, 0, north, 10, 16, 'up', None, None),
        ],
        'signs': list(signs),
        'npcs': list(npcs),
        'items': list(items),
    }
    if weather:
        spec['weather'] = weather
    if surf_enc:
        spec['surfEncounterId'] = surf_enc
    if fishing_enc:
        spec['fishingEncounterId'] = fishing_enc
    if cave_enc:
        spec['caveEncounterId'] = cave_enc
    return spec


def _gym_spec(name, key, town, leader, leader_name, grunt, grunt_name, sign):
    return {
        'name': name,
        'bgm': 'bgm_battle_leader.wav',
        'battleBg': 'gym',
        'rows': grid(9, 12, fill='.', border='W', features={
            (4, 11): 'D',
            (2, 4): 'R', (6, 4): 'R', (2, 8): 'R', (6, 8): 'R',
        }),
        'warps': [
            (4, 11, town, 5, 6, 'down', None, None),
        ],
        'signs': [(1, 10, sign, None)],
        'npcs': [
            _trainer_npc(leader, 4, 2, 'down', 4, leader_name),
            _trainer_npc(grunt, 4, 7, 'down', 3, grunt_name),
        ],
    }


def _interior_spec(name, door_map, door_x, door_y, npcs, bgm='bgm_world.wav'):
    return {
        'name': name,
        'bgm': bgm,
        'rows': [
            'WWWWWWWWWW',
            'WBBwwwwBBW',
            'WwwwwwwwwW',
            'WwwrrrrwwW',
            'WwwwwwwwwW',
            'WWWWDWWWWW',
        ],
        'warps': [(4, 5, door_map, door_x, door_y, 'down', None, None)],
        'signs': [],
        'npcs': list(npcs),
    }


MAPS.update({
    'town4': _town_spec(
        'Vila Trovão', 'town4', 'route4', 'route5', 'gym2', 'town4',
        [
            _talk_npc('missao_concha', 11, 12, 'down',
                      'npc_missao_concha', 'Pescador Anselmo'),
        ],
        [
            (3, 11, 'VILA TROVÃO - O Ginásio Elétrico fica ao norte.', None),
            (6, 12, 'Dizem que uma Concha Prata brilha nas areias da ilha.', None),
        ],
        [(17, 14, 'superpotion', 1, 'item_town4_superpotion', None)],
        weather='rain',
    ),
    'town5': _town_spec(
        'Bosque Raiz', 'town5', 'route5', 'route6', 'gym3', 'town5',
        [
            _talk_npc('missao_escama', 11, 12, 'down',
                      'npc_missao_escama', 'Herbalista Rosa'),
        ],
        [
            (3, 11, 'BOSQUE RAIZ - O Ginásio de Planta fica ao norte.', None),
            (6, 12, 'Uma Escama Azul foi vista perto do lago da Rota 5.', None),
        ],
        [(17, 14, 'ball', 2, 'item_town5_balls', None)],
    ),
    'town6': _town_spec(
        'Vila Peçonha', 'town6', 'route6', 'route7', 'gym4', 'town6',
        [
            _talk_npc('missao_pluma', 11, 12, 'down',
                      'npc_missao_pluma', 'Curandeira Íris'),
        ],
        [
            (3, 11, 'VILA PEÇONHA - O Ginásio de Veneno fica ao norte.', None),
            (6, 12, 'Uma Pluma de Fênix caiu entre as árvores da Rota 8.', None),
        ],
        [(17, 14, 'antidote', 2, 'item_town6_antidote', None)],
    ),
    'town7': _town_spec(
        'Cidade Sonho', 'town7', 'route7', 'route8', 'gym5', 'town7',
        [
            _talk_npc('missao_cristal', 11, 12, 'down',
                      'npc_missao_cristal', 'Vidente Lia'),
        ],
        [
            (3, 11, 'CIDADE SONHO - O Ginásio Psíquico fica ao norte.', None),
            (6, 12, 'Um Cristal do Mar repousa na beira da Rota 9.', None),
        ],
        [(17, 14, 'superpotion', 2, 'item_town7_superpotion', None)],
        weather='snow',
    ),
    'town8': _town_spec(
        'Vila Brasa', 'town8', 'route8', 'route9', 'gym6', 'town8',
        [],
        [
            (3, 11, 'VILA BRASA - O Ginásio de Fogo fica ao norte.', None),
            (6, 12, 'O ar aqui é quente até debaixo da neve.', None),
        ],
        [(17, 14, 'burn_heal', 2, 'item_town8_burn_heal', None)],
        weather='snow',
    ),
    'town9': _town_spec(
        'Cidade Terra', 'town9', 'route9', 'route10', 'gym7', 'town9',
        [],
        [
            (3, 11, 'CIDADE TERRA - O Ginásio de Terra fica ao norte.', None),
            (6, 12, 'A Rota 10 leva ao fim do arquipélago.', None),
        ],
        [(17, 14, 'hyperpotion', 1, 'item_town9_hyperpotion', None)],
    ),
    'route4': _route_spec(
        'Rota 4', 'postgame_isle', 'town4', 'route4',
        [
            _trainer_npc('route4a', 5, 8, 'right', 3, 'Jovem Téo'),
            _trainer_npc('route4b', 14, 6, 'left', 3, 'Menina Luna'),
            _trainer_npc('route4c', 7, 12, 'up', 3, 'Pedrista Gael'),
        ],
        [(5, 13, 'ROTA 4 - Criaturas raras vivem além da ilha.', None)],
        [(16, 4, 'ball', 2, 'item_route4_balls', None)],
        battle_bg='water',
    ),
    'route5': _route_spec(
        'Rota 5', 'town4', 'town5', 'route5',
        [
            _trainer_npc('route5a', 6, 7, 'down', 3, 'Nadador Ivo'),
            _trainer_npc('route5b', 14, 11, 'left', 3, 'Pescadora Ana'),
            _trainer_npc('route5c', 16, 4, 'down', 3, 'Marujo Bento'),
        ],
        [(4, 9, 'ROTA 5 - Lagoa cristalina. Surf e pesca liberados.', None)],
        [(15, 12, 'superpotion', 1, 'item_route5_superpotion', None),
         (3, 13, 'escama_azul', 1, 'item_escama_azul', None, True)],
        battle_bg='water',
        features_extra={
            **{(x, y): '~' for x in range(2, 7) for y in range(11, 14)},
            **{(x, y): 'v' for x in range(2, 7) for y in (10,)},
            (3, 13): '*',
        },
        surf_enc='surf_route5',
        fishing_enc='fish_route5',
    ),
    'route6': _route_spec(
        'Rota 6', 'town5', 'town6', 'route6',
        [
            _trainer_npc('route6a', 5, 6, 'right', 3, 'Cientista Rita'),
            _trainer_npc('route6b', 14, 8, 'left', 3, 'Místico Omar'),
            _trainer_npc('route6c', 8, 12, 'up', 3, 'Mente Nora'),
        ],
        [(5, 13, 'ROTA 6 - Cuidado com o veneno nas trilhas.', None)],
        [(16, 3, 'antidote', 1, 'item_route6_antidote', None)],
        weather='rain',
    ),
    'route7': _route_spec(
        'Rota 7', 'town6', 'town7', 'route7',
        [
            _trainer_npc('route7a', 6, 5, 'down', 3, 'Aventureiro Gil'),
            _trainer_npc('route7b', 15, 9, 'left', 3, 'Caçadora Bia'),
            _trainer_npc('route7c', 9, 12, 'up', 3, 'Guia Caio'),
        ],
        [(6, 13, 'ROTA 7 - A névoa esconde criaturas psíquicas.', None)],
        [(15, 4, 'superpotion', 1, 'item_route7_superpotion', None)],
        weather='snow',
    ),
    'route8': _route_spec(
        'Rota 8', 'town7', 'town8', 'route8',
        [
            _trainer_npc('route8a', 5, 7, 'right', 3, 'Domador Rui'),
            _trainer_npc('route8b', 14, 6, 'left', 3, 'Ruiva Sara'),
            _trainer_npc('route8c', 7, 12, 'up', 3, 'Rochedo Pedro'),
        ],
        [(5, 13, 'ROTA 8 - Plumas raras caem do céu gelado.', None)],
        [(16, 12, 'burn_heal', 1, 'item_route8_burn_heal', None),
         (16, 3, 'pluma_fenix', 1, 'item_pluma_fenix', None, True)],
        weather='snow',
        battle_bg='grass',
    ),
    'route9': _route_spec(
        'Rota 9', 'town8', 'town9', 'route9',
        [
            _trainer_npc('route9a', 6, 6, 'down', 3, 'Criança Nino'),
            _trainer_npc('route9b', 14, 10, 'left', 3, 'Lass Cacau'),
            _trainer_npc('route9c', 8, 12, 'up', 3, 'Jovem Vitor'),
        ],
        [(5, 13, 'ROTA 9 - O mar do norte guarda cristais luminosos.', None)],
        [(16, 4, 'hyperpotion', 1, 'item_route9_hyperpotion', None),
         (3, 13, 'cristal_mar', 1, 'item_cristal_mar', None, True)],
        battle_bg='water',
        features_extra={
            **{(x, y): '~' for x in range(2, 7) for y in range(11, 14)},
            **{(x, y): 'v' for x in range(2, 7) for y in (10,)},
            (3, 13): '*',
        },
        surf_enc='surf_route9',
        fishing_enc='fish_route9',
    ),
    'route10': _route_spec(
        'Rota 10', 'town9', 'route11', 'route10',
        [
            _trainer_npc('route10a', 5, 8, 'right', 3, 'Veterano Hugo'),
            _trainer_npc('route10b', 14, 5, 'left', 3, 'Veterana Lia'),
            _trainer_npc('route10c', 8, 12, 'up', 3, 'Mestre Raul'),
        ],
        [(5, 13, 'ROTA 10 - Só os mais fortes chegam ao fim.', None)],
        [(16, 3, 'fullrestore', 1, 'item_route10_full_restore', None)],
        battle_bg='cave',
    ),
    'route11': _route_spec(
        'Rota 11', 'route10', 'postgame_isle', 'route11',
        [
            _trainer_npc('route11a', 6, 6, 'down', 4, 'Elite Bruna'),
            _trainer_npc('route11b', 14, 8, 'left', 4, 'Elite Dante'),
            _trainer_npc('route11c', 9, 12, 'up', 4, 'Elite Célia'),
        ],
        [(5, 13, 'ROTA 11 - A ilha pós-Liga fecha o ciclo.', None)],
        [(3, 3, 'item_tm20', 1, 'item_route11_tm20', None)],
        battle_bg='cave',
    ),
    'gym2': _gym_spec(
        'Ginásio Trovão', 'gym2', 'town4', 'lider3', 'Líder Faísca',
        'gym2', 'Treinador Volt',
        'GINÁSIO TROVÃO - Líder Faísca. Vença para a Insígnia Faísca.'),
    'gym3': _gym_spec(
        'Ginásio Raiz', 'gym3', 'town5', 'lider4', 'Líder Raiz',
        'gym3', 'Treinadora Flora',
        'GINÁSIO RAIZ - Líder Raiz. Vença para a Insígnia Folha.'),
    'gym4': _gym_spec(
        'Ginásio Peçonha', 'gym4', 'town6', 'lider5', 'Líder Vinho',
        'gym4', 'Treinador Tóxico',
        'GINÁSIO PEÇONHA - Líder Vinho. Vença para a Insígnia Veneno.'),
    'gym5': _gym_spec(
        'Ginásio Sonho', 'gym5', 'town7', 'lider6', 'Líder Mente',
        'gym5', 'Treinador Mente',
        'GINÁSIO SONHO - Líder Mente. Vença para a Insígnia Mente.'),
    'gym6': _gym_spec(
        'Ginásio Brasa', 'gym6', 'town8', 'lider7', 'Líder Brasa',
        'gym6', 'Treinador Magma',
        'GINÁSIO BRASA - Líder Brasa. Vença para a Insígnia Brasa.'),
    'gym7': _gym_spec(
        'Ginásio Terra', 'gym7', 'town9', 'lider8', 'Líder Terra',
        'gym7', 'Treinadora Terra',
        'GINÁSIO TERRA - Líder Terra. Vença para a Insígnia Terra.'),
    'postgame_isle': {
        'name': 'Ilha Pós-Liga',
        'bgm': 'bgm_city.wav',
        'battleBg': 'water',
        'weather': 'rain',
        'rows': grid(20, 18, features={
            (9, 17): '_', (10, 17): '_',
            (19, 9): '_', (19, 10): '_', (0, 9): '_', (0, 10): '_',
            **{(x, y): '_' for x in range(1, 19) for y in (9, 10)},
            **{(x, y): 's' for x in range(1, 19) for y in range(12, 17)},
            **{(x, y): 'v' for x in range(1, 19) for y in (11,)},
            **{(x, y): 's' for x in range(2, 5) for y in range(6, 9)},
            **{(x, y): '~' for x in range(2, 5) for y in range(7, 9)},
            (5, 5): 'D', (5, 6): '_', (5, 7): '_', (5, 8): '_',
            (14, 5): 'D', (14, 6): '_', (14, 7): '_', (14, 8): '_',
            **{(x, y): 'R' for x in range(3, 8) for y in (3, 4)},
            **{(x, y): 'W' for x in range(3, 8) for y in (5,)},
            **{(x, y): 'R' for x in range(12, 17) for y in (3, 4)},
            **{(x, y): 'W' for x in range(12, 17) for y in (5,)},
            (3, 14): '*', (16, 14): '*',
        }),
        'warps': [
            (9, 17, 'cave1_deep', 7, 2, 'down', None, None),
            (10, 17, 'cave1_deep', 7, 2, 'down', None, None),
            (19, 9, 'route4', 1, 9, 'right', None, None),
            (19, 10, 'route4', 1, 10, 'right', None, None),
            (0, 9, 'route11', 18, 9, 'left', None, None),
            (0, 10, 'route11', 18, 10, 'left', None, None),
            (5, 5, 'league_shop', 4, 4, 'up', None, None),
            (14, 5, 'trade_center', 4, 4, 'up', None, None),
        ],
        'signs': [
            (2, 10, 'ILHA PÓS-LIGA - Loja da Liga a noroeste, Centro de Troca a nordeste.', 'sign_postgame'),
            (9, 16, 'A caverna ao sul leva de volta ao continente.', None),
        ],
        'npcs': [
            ('nurse_isle', 15, 8, 'down', 'nurse', 'nurse', 'npc_nurse',
             None, 0, 'Enfermeira'),
            ('shop_isle', 13, 8, 'down', 'villager', 'shop', None, None, 0,
             'Lojista da Liga', 'league'),
            ('guia_isle', 7, 8, 'down', 'villager', 'talk', 'npc_guia_isle',
             None, 0, 'Guia da Ilha'),
            _talk_npc('missao_ilha', 11, 12, 'down',
                      'npc_missao_ilha', 'Anciã Celeste'),
            (('guardiao_ilha'), 8, 3, 'down', 'trainer', 'trainer',
             'npc_guardiao_ilha', 'guardiao_ilha', 4, 'Guardião da Ilha', None),
            ('rev_lider', 12, 12, 'down', 'trainer', 'trainer',
             'npc_rev_lider', 'rev_lider', 3, 'Revanche Rocha'),
            ('mestre_liga', 11, 3, 'down', 'trainer', 'trainer',
             'npc_mestre_liga', 'mestre_liga', 4, 'Mestre da Liga'),
        ],
        'items': [
            (17, 15, 'concha_prata', 1, 'item_concha_prata', None, True),
        ],
    },
    'league_shop': _interior_spec(
        'Loja da Liga', 'postgame_isle', 5, 6,
        [
            ('lojista_liga', 4, 2, 'down', 'villager', 'shop', None,
             None, 0, 'Lojista da Liga', 'league'),
            ('cliente_liga', 7, 3, 'left', 'villager', 'talk',
             'npc_cliente_liga', None, 0, 'Cliente'),
        ],
    ),
    'trade_center': _interior_spec(
        'Centro de Troca', 'postgame_isle', 14, 6,
        [
            _talk_npc('trade_peixe', 2, 2, 'down',
                      'npc_trade_peixe', 'Trocador de Peixes'),
            _talk_npc('trade_folha', 5, 2, 'down',
                      'npc_trade_folha', 'Trocadora de Folhas'),
            _talk_npc('trade_energia', 7, 3, 'down',
                      'npc_trade_energia', 'Trocador de Energia'),
        ],
    ),
})

_set_tile(MAPS['cave1_deep']['rows'], 7, 1, 'X')
MAPS['cave1_deep']['warps'].append(
    (7, 1, 'postgame_isle', 10, 15, 'up', 'champion',
     'A passagem só se abre para quem venceu a Liga.'))

# Rota 10 desemboca na Rota 11 (também 20x16): entra pela borda sul.
MAPS['route10']['warps'][2] = (9, 0, 'route11', 9, 14, 'up', None, None)
MAPS['route10']['warps'][3] = (10, 0, 'route11', 10, 14, 'up', None, None)

# Portas da Ilha Pós-Liga ficam sobre o telhado (W): restaura os batentes.
_set_tile(MAPS['postgame_isle']['rows'], 5, 5, 'D')
_set_tile(MAPS['postgame_isle']['rows'], 14, 5, 'D')

# Tabelas por ambiente que já existiam nos JSONs e precisam ser reproduzidas.
MAPS['route2']['surfEncounterId'] = 'surf_route2'
MAPS['route3']['surfEncounterId'] = 'surf_route3'
MAPS['sea_route']['surfEncounterId'] = 'sea_route'
MAPS['sea_route']['fishingEncounterId'] = 'fish_sea'
MAPS['cave1']['caveEncounterId'] = 'cave1'



def prop(name, value):
    return {'name': name, 'value': value}


def build_map(map_id, spec):
    rows = spec['rows']
    width = len(rows[0])
    height = len(rows)
    for i, row in enumerate(rows):
        if len(row) != width:
            raise SystemExit(f'{map_id}: linha {i} tem {len(row)} colunas, esperado {width}')
    ground = []
    collision = []
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch not in TILE:
                raise SystemExit(f'{map_id}: caractere desconhecido {ch!r}')
            ground.append(ground_tile(rows, x, y, ch))
            collision.append(1 if ch in SOLID else 0)
    above = [-1] * (width * height)

    shadow = [-1] * (width * height)
    for y in range(height - 1):
        for x in range(width):
            ch = rows[y][x]
            below = rows[y + 1][x]
            if ch == 'T' and below not in SOLID and below != '~':
                shadow[(y + 1) * width + x] = SHADOW_TILE
            elif ch == 'R' and below not in 'R~':
                shadow[(y + 1) * width + x] = SHADOW_TILE

    objects = []
    for x, y, to_map, to_x, to_y, to_dir, requires, blocked in spec.get('warps', []):
        props = [prop('toMap', to_map), prop('toX', to_x), prop('toY', to_y),
                 prop('toDir', to_dir)]
        if requires:
            props.append(prop('requires', requires))
        if blocked:
            props.append(prop('blockedText', blocked))
        objects.append({'name': f'warp_{to_map}_{x}_{y}', 'type': 'warp',
                        'x': x, 'y': y, 'width': 1, 'height': 1,
                        'properties': props})

    for x, y, text, script in spec.get('signs', []):
        objects.append({'name': f'sign_{x}_{y}', 'type': 'sign',
                        'x': x, 'y': y, 'width': 1, 'height': 1,
                        'properties': [prop('text', text), prop('script', script)]})

    for npc in spec.get('npcs', []):
        (npc_id, x, y, direction, sprite, role, script, trainer, sight,
         display) = npc[:10]
        extra = npc[10] if len(npc) > 10 else None
        sprite = NPC_SPRITES.get(npc_id, sprite)
        props = [prop('id', npc_id), prop('sprite', sprite), prop('role', role),
                 prop('dir', direction), prop('script', script),
                 prop('displayName', display), prop('sight', sight)]
        if trainer:
            props.append(prop('trainer', trainer))
        if role == 'shop':
            props.append(prop('shopId', extra if isinstance(extra, str) else 'village'))
        objects.append({'name': npc_id, 'type': 'npc',
                        'x': x, 'y': y, 'width': 1, 'height': 1,
                        'properties': props})

    for trigger in spec.get('triggers', []):
        tx, ty, tw, th, script, once = trigger[:6]
        visual = trigger[6] if len(trigger) > 6 else None
        props = [prop('script', script)]
        if once:
            props.append(prop('onceFlag', once))
        if visual:
            props.append(prop('visual', visual))
        objects.append({'name': f'trigger_{tx}_{ty}', 'type': 'trigger',
                        'x': tx, 'y': ty, 'width': tw, 'height': th,
                        'properties': props})

    for item in spec.get('items', []):
        ix, iy, item_id, count, flag, script = item[:6]
        hidden = bool(item[6]) if len(item) > 6 else False
        props = [prop('itemId', item_id), prop('count', count)]
        if flag:
            props.append(prop('flag', flag))
        if script:
            props.append(prop('script', script))
        if hidden:
            props.append(prop('hidden', True))
        objects.append({'name': f'item_{ix}_{iy}', 'type': 'item',
                        'x': ix, 'y': iy, 'width': 1, 'height': 1,
                        'properties': props})

    map_props = [prop('displayName', spec['name']), prop('bgm', spec['bgm']),
                 prop('battleBg', spec.get('battleBg', 'grass'))]
    if spec.get('weather'):
        map_props.append(prop('weather', spec['weather']))
    if spec.get('wildPool'):
        map_props.append(prop('wildPool', spec['wildPool']))
        map_props.append(prop('wildMin', spec['wildMin']))
        map_props.append(prop('wildMax', spec['wildMax']))
        map_props.append(prop('encounterRate', spec['encounterRate']))
        map_props.append(prop('encounterId', spec['encounterId']))
        if spec.get('rareEncounterId'):
            map_props.append(prop('rareEncounterId', spec['rareEncounterId']))
    for key in ('caveEncounterId', 'surfEncounterId', 'fishingEncounterId'):
        if spec.get(key):
            map_props.append(prop(key, spec[key]))

    return {
        'type': 'map',
        'version': 1,
        'tiledversion': '1.10.2',
        'id': map_id,
        'name': spec['name'],
        'width': width,
        'height': height,
        'tilewidth': 16,
        'tileheight': 16,
        'infinite': False,
        'orientation': 'orthogonal',
        'renderorder': 'right-down',
        'properties': map_props,
        'tilesets': [{
            'firstgid': 0,
            'name': 'tiles',
            'image': 'tiles.png',
            'imagewidth': 16 * TILE_COUNT,
            'imageheight': 16,
            'tilewidth': 16,
            'tileheight': 16,
            'tilecount': TILE_COUNT,
            'columns': TILE_COUNT,
        }],
        'layers': [
            {'type': 'tilelayer', 'name': 'ground', 'width': width, 'height': height,
             'visible': True, 'opacity': 1, 'x': 0, 'y': 0, 'data': ground},
            {'type': 'tilelayer', 'name': 'collision', 'width': width, 'height': height,
             'visible': False, 'opacity': 1, 'x': 0, 'y': 0, 'data': collision},
            {'type': 'tilelayer', 'name': 'above', 'width': width, 'height': height,
             'visible': True, 'opacity': 1, 'x': 0, 'y': 0, 'data': above},
            {'type': 'tilelayer', 'name': 'shadow', 'width': width, 'height': height,
             'visible': True, 'opacity': 1, 'x': 0, 'y': 0, 'data': shadow},
            {'type': 'objectgroup', 'name': 'objects', 'visible': True, 'opacity': 1,
             'x': 0, 'y': 0, 'objects': objects},
        ],
    }


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out_dir = os.path.join(root, 'assets', 'maps')
    os.makedirs(out_dir, exist_ok=True)
    ids = list(MAPS.keys())
    with open(os.path.join(out_dir, 'index.json'), 'w', encoding='utf-8') as f:
        json.dump(ids, f, ensure_ascii=False, indent=2)
        f.write('\n')
    for map_id, spec in MAPS.items():
        data = build_map(map_id, spec)
        with open(os.path.join(out_dir, f'{map_id}.json'), 'w', encoding='utf-8') as f:
            json.dump(data, f, ensure_ascii=False, indent=2)
            f.write('\n')
        print(f'wrote {map_id}.json')


if __name__ == '__main__':
    main()
