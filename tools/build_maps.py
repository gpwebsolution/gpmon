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
    'home': {
        'name': 'Sua Casa',
        'bgm': 'bgm_world.wav',
        'rows': [
            'WWWWWWWW',
            'WBBffbbW',
            'WffffffW',
            'WffrrffW',
            'WffrrffW',
            'WffffffW',
            'WWWDWWWW',
        ],
        'warps': [(3, 6, 'village', 4, 6, 'down', None, None)],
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
        'rows': [
            'TTTTTTTTTTTTTTTTTTTT',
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

    map_props = [prop('displayName', spec['name']), prop('bgm', spec['bgm'])]
    if spec.get('wildPool'):
        map_props.append(prop('wildPool', spec['wildPool']))
        map_props.append(prop('wildMin', spec['wildMin']))
        map_props.append(prop('wildMax', spec['wildMax']))
        map_props.append(prop('encounterRate', spec['encounterRate']))
        map_props.append(prop('encounterId', spec['encounterId']))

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
