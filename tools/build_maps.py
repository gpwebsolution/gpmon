#!/usr/bin/env python3
"""Converte os mapas iniciais do GPMON para JSON no formato Tiled.

Este script é apenas uma ferramenta de conversão reprodutível. O jogo lê
somente assets/maps/*.json em tempo de execução.
"""
import json
import os

TILE = {
    '.': 0, ',': 1, '_': 2, '~': 3, 'T': 4, 'W': 5, 'R': 6, 'D': 7,
    'f': 8, 'S': 9, '*': 10, '=': 11, 'H': 12, 'r': 13, 'B': 14, 'b': 15,
}
SOLID = set('~TWR S=Bb'.replace(' ', ''))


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
        'bgm': 'bgm_battle_leader.wav',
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
        'bgm': 'bgm_world.wav',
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
    },
    'home_up': {
        'name': 'Quarto',
        'bgm': 'bgm_world.wav',
        'rows': [
            'WWWWWWWW',
            'WBBffbbW',
            'WffffffW',
            'WffrrffW',
            'WffrrffW',
            'WfffffDW',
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
            'WBBffbbW',
            'WffffffW',
            'WffrrffW',
            'WffrrffW',
            'WfffffDW',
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
        'bgm': 'bgm_route.wav',
        'wildPool': ['folhinha', 'gotinha', 'brasito'],
        'wildMin': 3,
        'wildMax': 5,
        'encounterRate': 41,
        'encounterId': 'route1',
        'rareEncounterId': 'rare_route1',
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
    },
    'route2': {
        'name': 'Rota 2',
        'bgm': 'bgm_route.wav',
        'battleBg': 'water',
        'wildPool': ['faisca', 'pipiu', 'pedrita', 'floco'],
        'wildMin': 5,
        'wildMax': 8,
        'encounterRate': 43,
        'encounterId': 'route2',
        'rareEncounterId': 'rare_route2',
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
    },
    'town2': {
        'name': 'Cidade Brisa',
        'bgm': 'bgm_world.wav',
        'rows': grid(22, 18, features={
            (10, 0): '.', (11, 0): '.', (10, 17): '.', (11, 17): '.',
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
        ],
        'signs': [
            (9, 12, 'CIDADE BRISA - O ginásio fica a leste. TMs à venda na praça.', 'sign_town2'),
            (9, 1, 'LIGA GPMON - Ao norte. Exige as duas insígnias dos ginásios.', None),
        ],
        'npcs': [
            ('loja_tm', 7, 9, 'down', 'villager', 'shop', None, None, 0, 'Vendedor de TMs', 'tm'),
            ('morador2', 4, 10, 'right', 'villager', 'talk', 'npc_morador2', None, 0, 'Morador'),
            ('guia', 16, 8, 'down', 'villager', 'talk', 'npc_guia', None, 0, 'Guia do Ginásio'),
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
        'bgm': 'bgm_battle_leader.wav',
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
        'bgm': 'bgm_battle_leader.wav',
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
    for row in rows:
        for ch in row:
            if ch not in TILE:
                raise SystemExit(f'{map_id}: caractere desconhecido {ch!r}')
            ground.append(TILE[ch])
            collision.append(1 if ch in SOLID else 0)
    above = [-1] * (width * height)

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

    map_props = [prop('displayName', spec['name']), prop('bgm', spec['bgm']),
                 prop('battleBg', spec.get('battleBg', 'grass'))]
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
            'imagewidth': 256,
            'imageheight': 16,
            'tilewidth': 16,
            'tileheight': 16,
            'tilecount': 16,
            'columns': 16,
        }],
        'layers': [
            {'type': 'tilelayer', 'name': 'ground', 'width': width, 'height': height,
             'visible': True, 'opacity': 1, 'x': 0, 'y': 0, 'data': ground},
            {'type': 'tilelayer', 'name': 'collision', 'width': width, 'height': height,
             'visible': False, 'opacity': 1, 'x': 0, 'y': 0, 'data': collision},
            {'type': 'tilelayer', 'name': 'above', 'width': width, 'height': height,
             'visible': True, 'opacity': 1, 'x': 0, 'y': 0, 'data': above},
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
