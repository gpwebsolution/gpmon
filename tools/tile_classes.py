"""Classificação semântica dos tiles do mundo do Red.

O atlas `assets/images/tilesets/gen1.png` é gerado pelo
`build_maps_from_pokered.py`. Cada tile 16x16 recebe uma classe semântica e
uma paleta de 4 tons (mais claro -> mais escuro), preservando a ordem de
luminância original dos tons DMG.

A tabela `ATLAS_INDEX_CLASSES` cobre os tiles mais usados dos mapas gerados
(índices estáveis porque o atlas é determinístico). O restante cai em regras
por tileset e nas características dos pixels, garantindo que nenhum tile fique
sem classe.
"""
from __future__ import annotations

from collections import Counter

# Cores dos 4 tons DMG (0 = mais claro .. 3 = mais escuro), por classe.
CLASS_PALETTES: dict[str, list[tuple[int, int, int]]] = {
    "grass": [(214, 242, 156), (142, 206, 104), (72, 150, 72), (24, 72, 48)],
    "tall_grass": [(190, 230, 120), (104, 184, 88), (44, 120, 56), (16, 56, 32)],
    "flower": [(250, 244, 208), (152, 210, 128), (224, 104, 112), (72, 48, 56)],
    "ledge": [(248, 236, 196), (208, 184, 132), (152, 120, 80), (80, 56, 40)],
    "path": [(250, 236, 196), (224, 200, 148), (176, 148, 96), (88, 64, 36)],
    "pavement": [(244, 240, 228), (204, 196, 180), (148, 140, 132), (76, 72, 76)],
    "bridge": [(246, 226, 184), (206, 168, 112), (144, 104, 64), (72, 48, 32)],
    "sand": [(255, 240, 196), (240, 214, 144), (208, 168, 96), (120, 84, 44)],
    "water": [(216, 244, 248), (128, 208, 232), (48, 144, 208), (16, 64, 128)],
    "tree": [(190, 228, 156), (104, 184, 96), (40, 124, 72), (16, 64, 40)],
    "roof": [(255, 220, 180), (224, 128, 96), (168, 64, 56), (88, 24, 24)],
    "roof_blue": [(220, 236, 250), (128, 180, 228), (56, 112, 184), (24, 48, 96)],
    "wall": [(255, 244, 220), (236, 208, 168), (188, 152, 112), (104, 80, 56)],
    "brick": [(238, 216, 196), (196, 148, 116), (140, 84, 64), (72, 36, 32)],
    "window": [(230, 248, 255), (148, 214, 236), (64, 136, 184), (24, 56, 88)],
    "door": [(240, 204, 144), (184, 120, 72), (112, 64, 40), (48, 24, 16)],
    "sign": [(246, 224, 160), (208, 164, 88), (144, 96, 48), (64, 36, 24)],
    "fence": [(248, 236, 204), (212, 184, 136), (152, 120, 84), (72, 48, 32)],
    "floor_wood": [(248, 224, 176), (216, 168, 112), (160, 104, 64), (88, 48, 32)],
    "floor_tile": [(248, 244, 232), (216, 208, 192), (168, 152, 144), (96, 80, 80)],
    "carpet": [(248, 220, 220), (224, 144, 152), (176, 72, 92), (88, 28, 48)],
    "wall_indoor": [(250, 242, 224), (224, 208, 176), (168, 144, 112), (88, 68, 56)],
    "counter": [(242, 230, 204), (196, 168, 132), (128, 100, 76), (64, 44, 36)],
    "machine": [(224, 240, 244), (144, 192, 208), (76, 120, 152), (32, 48, 72)],
    "rock": [(238, 228, 216), (184, 168, 152), (112, 96, 88), (48, 40, 40)],
    "cave_floor": [(232, 220, 196), (184, 164, 132), (120, 100, 80), (56, 44, 36)],
    "cave_wall": [(208, 200, 196), (144, 136, 136), (88, 80, 84), (32, 28, 32)],
    "grave": [(232, 228, 244), (176, 168, 208), (104, 96, 152), (48, 40, 80)],
    "metal": [(232, 240, 248), (176, 192, 208), (104, 128, 152), (40, 56, 80)],
    "gym_mat": [(248, 236, 196), (224, 196, 128), (168, 128, 72), (84, 56, 32)],
    "shadow": [(120, 112, 104), (84, 76, 72), (52, 46, 48), (24, 20, 24)],
}

# Índices do atlas com semântica conhecida (tiles mais usados e/ou ícones).
ATLAS_INDEX_CLASSES: dict[int, str] = {
    1: "tall_grass",
    3: "water",
    39: "grass",
    40: "tree",
    41: "grass",
    42: "grass",
    43: "roof",
    44: "roof",
    45: "roof",
    46: "path",
    47: "sign",
    48: "roof",
    49: "roof",
    50: "wall",
    52: "roof",
    53: "roof",
    54: "window",
    55: "wall",
    57: "roof",
    59: "roof",
    61: "roof",
    62: "roof",
    65: "wall",
    66: "wall",
    67: "wall",
    68: "wall",
    69: "wall",
    70: "window",
    71: "wall",
    72: "wall",
    51: "door",
    56: "fence",
    58: "roof",
    60: "roof",
    63: "flower",
    64: "flower",
    73: "tree",
    74: "tree",
    75: "tree",
    76: "flower",
    82: "ledge",
    84: "ledge",
    85: "ledge",
    77: "sign",
    78: "wall",
    79: "wall",
    80: "wall",
    81: "wall",
    86: "tree",
    87: "tree",
    88: "wall",
    89: "wall",
    90: "wall",
    91: "ledge",
    92: "ledge",
    93: "window",
    94: "window",
    95: "window",
    96: "sign",
    97: "wall",
    98: "sign",
    99: "grass",
    100: "grass",
    107: "brick",
    109: "rock",
    112: "bridge",
    113: "pavement",
    121: "fence",
    122: "fence",
    123: "rock",
    127: "pavement",
    133: "pavement",
    137: "path",
    143: "brick",
    144: "rock",
    145: "wall",
    150: "floor_wood",
    151: "path",
    152: "shadow",
    156: "cave_floor",
    158: "floor_wood",
    164: "path",
    178: "path",
    201: "path",
    213: "wall_indoor",
    219: "gym_mat",
    235: "floor_tile",
    241: "carpet",
    268: "wall_indoor",
    288: "cave_floor",
    289: "cave_floor",
    293: "wall_indoor",
    300: "tree",
    301: "tall_grass",
    303: "tall_grass",
    304: "tall_grass",
    305: "tall_grass",
    306: "tree",
    339: "rock",
    340: "rock",
    341: "rock",
    342: "rock",
    343: "rock",
    344: "cave_floor",
    345: "rock",
    346: "rock",
    347: "rock",
    350: "rock",
    351: "cave_floor",
    353: "rock",
    355: "rock",
    357: "cave_floor",
    359: "brick",
    378: "sign",
    390: "wall",
    397: "sign",
    406: "rock",
    408: "machine",
    409: "machine",
    410: "metal",
    411: "window",
    412: "window",
    413: "rock",
    416: "machine",
    417: "machine",
    418: "machine",
    441: "floor_tile",
    505: "metal",
    508: "water",
    510: "floor_tile",
    512: "water",
    519: "floor_tile",
    531: "floor_tile",
    573: "wall",
    577: "floor_wood",
    581: "roof",
    582: "roof",
    589: "path",
    615: "wall",
    628: "path",
    633: "brick",
    674: "wall",
    682: "floor_tile",
    683: "machine",
    684: "carpet",
    734: "water",
    735: "rock",
    759: "water",
    770: "cave_floor",
    771: "wall",
    782: "floor_tile",
    785: "tree",
    791: "tree",
}

# Regras por arquivo-fonte de tileset (ids de 8x8 do pokered).
TOKEN_CLASSES: dict[str, dict[int, str]] = {
    "overworld": {
        3: "flower",
        42: "tree",
        43: "tree",
        44: "grass",
        57: "path",
        58: "tree",
        59: "tree",
        70: "sign",
        71: "sign",
        86: "sign",
        87: "sign",
    },
    "forest": {
        3: "flower",
        44: "grass",
        57: "path",
    },
    "plateau": {
        44: "grass",
        57: "path",
    },
}

# Classe de fallback por tileset (sempre semântica).
FALLBACK_CLASS: dict[str, str] = {
    "OVERWORLD": "grass",
    "FOREST": "grass",
    "PLATEAU": "rock",
    "CAVERN": "cave_floor",
    "UNDERGROUND": "cave_floor",
    "CEMETERY": "grave",
    "HOUSE": "floor_wood",
    "REDS_HOUSE_1": "floor_wood",
    "REDS_HOUSE_2": "floor_wood",
    "POKECENTER": "floor_tile",
    "MART": "floor_tile",
    "GYM": "gym_mat",
    "DOJO": "gym_mat",
    "SHIP": "metal",
    "SHIP_PORT": "metal",
    "LAB": "floor_tile",
    "FACILITY": "floor_tile",
    "MANSION": "floor_tile",
    "GATE": "floor_tile",
    "FOREST_GATE": "floor_tile",
    "MUSEUM": "floor_tile",
    "INTERIOR": "floor_tile",
    "LOBBY": "floor_tile",
    "CLUB": "floor_tile",
}

DARK_WALL_FALLBACK: dict[str, str] = {
    "OVERWORLD": "tree",
    "FOREST": "tree",
    "PLATEAU": "rock",
    "CAVERN": "cave_wall",
    "UNDERGROUND": "cave_wall",
    "CEMETERY": "cave_wall",
    "HOUSE": "wall_indoor",
    "REDS_HOUSE_1": "wall_indoor",
    "REDS_HOUSE_2": "wall_indoor",
    "POKECENTER": "wall_indoor",
    "MART": "wall_indoor",
    "GYM": "brick",
    "DOJO": "brick",
    "SHIP": "metal",
    "SHIP_PORT": "metal",
    "LAB": "machine",
    "FACILITY": "machine",
    "MANSION": "brick",
    "GATE": "wall_indoor",
    "FOREST_GATE": "wall_indoor",
    "MUSEUM": "wall_indoor",
    "INTERIOR": "wall_indoor",
    "LOBBY": "wall_indoor",
    "CLUB": "wall_indoor",
}

GRASS_TILES = {
    "OVERWORLD": 0x52,
    "FOREST": 0x20,
    "PLATEAU": 0x45,
}


def _gfx_name(key: tuple | None) -> str | None:
    if not key:
        return None
    raw = str(key[0]).replace("\\", "/").split("/")[-1]
    return raw.split(".")[0]


def classify_atlas_tile(
    index: int,
    key: tuple | None,
    pixels: tuple[int, ...] | list[int],
    tileset_key: str,
) -> str:
    """Retorna uma classe semântica para o tile 16x16 do atlas."""
    if index in ATLAS_INDEX_CLASSES:
        return ATLAS_INDEX_CLASSES[index]
    gfx = _gfx_name(key)
    ids = key[1] if key and len(key) > 1 else ()
    grass = GRASS_TILES.get(tileset_key, -1)
    if grass >= 0 and grass in ids:
        return "tall_grass"
    if gfx in TOKEN_CLASSES:
        for tile_id in ids:
            cls = TOKEN_CLASSES[gfx].get(tile_id)
            if cls is not None:
                return cls
    hist = Counter(pixels)
    total = len(pixels) or 1
    dark = hist.get(3, 0) / total
    mid_dark = (hist.get(2, 0) + hist.get(3, 0)) / total
    light = (hist.get(0, 0) + hist.get(1, 0)) / total
    if dark >= 0.22 or (mid_dark >= 0.55 and light < 0.25):
        return DARK_WALL_FALLBACK.get(tileset_key, "wall_indoor")
    return FALLBACK_CLASS.get(tileset_key, "floor_tile")


def colorize_pixels(
    index: int,
    key: tuple | None,
    pixels: tuple[int, ...] | list[int],
    tileset_key: str,
) -> tuple[list[tuple[int, int, int]], str]:
    """Converte tons DMG 0..3 em RGB usando a paleta da classe do tile."""
    cls = classify_atlas_tile(index, key, pixels, tileset_key)
    palette = CLASS_PALETTES[cls]
    return [palette[t & 3] for t in pixels], cls
