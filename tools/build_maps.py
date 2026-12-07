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

    for ix, iy, item_id, count, flag, script in spec.get('items', []):
        props = [prop('itemId', item_id), prop('count', count)]
        if flag:
            props.append(prop('flag', flag))
        if script:
            props.append(prop('script', script))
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
