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
    # Campo: creme quente no tom mais claro (evita o "tudo verde" do GBC),
    # verde suave no médio e sombra profunda no contorno.
    "grass": [(250, 248, 210), (244, 232, 172), (122, 180, 96), (44, 96, 56)],
    "tall_grass": [(250, 248, 214), (246, 232, 164), (76, 156, 80), (20, 72, 42)],
    "flower": [(248, 244, 196), (230, 226, 168), (232, 104, 124), (96, 52, 70)],
    "ledge": [(250, 238, 200), (212, 190, 140), (156, 126, 86), (84, 60, 44)],
    "path": [(250, 238, 202), (226, 204, 154), (178, 148, 100), (92, 68, 44)],
    "pavement": [(244, 240, 228), (206, 198, 182), (150, 142, 134), (78, 74, 78)],
    "bridge": [(248, 228, 186), (208, 170, 114), (146, 106, 66), (74, 50, 34)],
    "sand": [(255, 244, 206), (242, 218, 150), (210, 170, 98), (122, 86, 46)],
    "water": [(226, 248, 248), (128, 212, 236), (48, 144, 208), (16, 64, 128)],
    "tree": [(202, 234, 170), (94, 172, 98), (26, 104, 68), (8, 52, 38)],
    "roof": [(255, 214, 170), (232, 120, 92), (176, 60, 56), (96, 28, 32)],
    "roof_blue": [(220, 236, 250), (128, 180, 228), (56, 112, 184), (24, 48, 96)],
    "wall": [(255, 244, 220), (238, 210, 172), (190, 156, 116), (108, 84, 60)],
    "brick": [(240, 218, 196), (198, 150, 118), (142, 86, 66), (74, 38, 34)],
    "window": [(232, 248, 255), (148, 214, 236), (64, 136, 184), (24, 56, 88)],
    "door": [(242, 206, 146), (186, 122, 74), (114, 66, 42), (50, 26, 18)],
    "sign": [(248, 226, 162), (210, 166, 90), (146, 98, 50), (66, 38, 26)],
    "fence": [(250, 238, 206), (214, 186, 138), (154, 122, 86), (74, 50, 34)],
    "floor_wood": [(250, 228, 184), (220, 176, 120), (164, 108, 68), (92, 52, 36)],
    "floor_tile": [(248, 246, 236), (220, 214, 200), (172, 160, 152), (100, 88, 88)],
    "carpet": [(250, 222, 222), (228, 146, 154), (180, 74, 94), (90, 30, 50)],
    "wall_indoor": [(252, 244, 228), (228, 212, 180), (172, 148, 116), (92, 72, 60)],
    "counter": [(244, 232, 206), (198, 170, 134), (130, 102, 78), (66, 46, 38)],
    "machine": [(226, 242, 246), (146, 194, 210), (78, 122, 154), (34, 50, 74)],
    "rock": [(240, 230, 216), (186, 170, 152), (114, 98, 88), (50, 42, 42)],
    "cave_floor": [(234, 222, 198), (186, 166, 134), (122, 102, 82), (58, 46, 38)],
    "cave_wall": [(210, 202, 198), (146, 138, 138), (90, 82, 86), (34, 30, 34)],
    "grave": [(234, 230, 246), (178, 170, 210), (106, 98, 154), (50, 42, 82)],
    "metal": [(234, 242, 250), (178, 194, 210), (106, 130, 154), (42, 58, 82)],
    "gym_mat": [(250, 238, 198), (226, 198, 130), (170, 130, 74), (86, 58, 34)],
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
