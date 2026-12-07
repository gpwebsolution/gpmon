"""Fonte única dos índices de tile do GPMON.

`generate_assets.py` desenha as imagens nesta ordem e `build_maps.py` usa a
mesma lista para preencher o metadata do tileset e validar os mapas.
"""

TILE_NAMES = [
    'grass', 'tall', 'path', 'water', 'tree', 'wall', 'roof', 'door',
    'floor', 'sign', 'flower', 'fence', 'heal', 'rug', 'shelf', 'bed',
    'stairs',
    # F20-T1: pisos por bioma e interiores
    'sand', 'cave', 'cave_wall', 'wood', 'shore', 'shadow',
    # Transições automáticas de caminho para grama (máscara de 4 lados).
    'path_edge_00', 'path_edge_01', 'path_edge_02', 'path_edge_03',
    'path_edge_04', 'path_edge_05', 'path_edge_06', 'path_edge_07',
    'path_edge_08', 'path_edge_09', 'path_edge_10', 'path_edge_11',
    'path_edge_12', 'path_edge_13', 'path_edge_14', 'path_edge_15',
]

TILE_INDEX = {name: i for i, name in enumerate(TILE_NAMES)}
TILE_COUNT = len(TILE_NAMES)

SAND_TILE = TILE_INDEX['sand']
CAVE_TILE = TILE_INDEX['cave']
CAVE_WALL_TILE = TILE_INDEX['cave_wall']
WOOD_TILE = TILE_INDEX['wood']
SHORE_TILE = TILE_INDEX['shore']
SHADOW_TILE = TILE_INDEX['shadow']
PATH_EDGE_BASE = TILE_INDEX['path_edge_00']

assert TILE_COUNT == PATH_EDGE_BASE + 16
