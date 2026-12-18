"""Paleta canônica do GPMON (fonte única para geradores e runtime).

`tools/build_maps_from_pokered.py`, `tools/tile_classes.py` e
`tools/import_assets.py` usam estes tons. Os valores espelham `GbTones` em
`lib/ui/fx/palette.dart`; `tile_classes.py` define as paletas semânticas do
atlas do mundo (o dicionário `PALETTES` permanece como referência histórica).
"""
from __future__ import annotations

# Tons DMG (0 = mais claro .. 3 = mais escuro), como no pokered.
DMG = [
    (155, 188, 15),  # #9BBC0F
    (139, 172, 15),  # #8BAC0F
    (48, 98, 48),    # #306230
    (15, 56, 15),    # #0F380F
]

# Tons 0..3 do atlas colorido (mais claro -> mais escuro), por tileset.
PALETTES = {
    "OVERWORLD": [(248, 240, 216), (184, 216, 120), (176, 112, 64), (48, 32, 24)],
    "FOREST": [(232, 244, 200), (152, 200, 96), (64, 112, 48), (24, 48, 24)],
    "PLATEAU": [(248, 240, 224), (200, 184, 160), (120, 104, 80), (40, 32, 24)],
    "CAVERN": [(232, 224, 208), (176, 160, 144), (104, 88, 72), (40, 32, 24)],
    "UNDERGROUND": [(224, 216, 200), (160, 144, 128), (88, 72, 64), (32, 24, 24)],
    "CEMETERY": [(240, 232, 248), (176, 152, 200), (96, 72, 128), (32, 24, 48)],
    "HOUSE": [(255, 240, 216), (224, 168, 120), (152, 88, 56), (48, 24, 16)],
    "POKECENTER": [(255, 240, 240), (224, 160, 176), (176, 80, 104), (56, 24, 32)],
    "GYM": [(240, 232, 216), (200, 184, 136), (120, 96, 72), (40, 24, 16)],
    "LAB": [(240, 244, 248), (168, 184, 200), (96, 112, 136), (32, 40, 56)],
    "MANSION": [(248, 240, 232), (192, 160, 152), (120, 88, 88), (40, 24, 32)],
    "SHIP": [(232, 244, 248), (144, 192, 216), (64, 112, 144), (24, 40, 56)],
    "GATE": [(248, 240, 224), (208, 184, 152), (128, 104, 80), (40, 32, 24)],
    "INTERIOR": [(248, 240, 232), (208, 176, 152), (128, 96, 80), (40, 24, 24)],
}
DEFAULT_PALETTE = "OVERWORLD"
PALETTE_GROUPS = {
    "REDS_HOUSE_1": "HOUSE",
    "REDS_HOUSE_2": "HOUSE",
    "MART": "POKECENTER",
    "DOJO": "GYM",
    "FOREST_GATE": "GATE",
    "MUSEUM": "GATE",
    "SHIP_PORT": "SHIP",
    "FACILITY": "LAB",
    "LOBBY": "INTERIOR",
    "CLUB": "INTERIOR",
}


def palette_for(tileset: str) -> list[tuple[int, int, int]]:
    key = PALETTE_GROUPS.get(tileset, tileset)
    return PALETTES.get(key, PALETTES[DEFAULT_PALETTE])
