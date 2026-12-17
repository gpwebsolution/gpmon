#!/usr/bin/env python3
"""Aplica paletas SGB/GBC ao atlas de tiles do Red.

O atlas `assets/images/tilesets/gen1.png` é gerado pelo
`build_maps_from_pokered.py` a partir dos 4 tons DMG. O runtime desenha o mundo
direto desse atlas; sem esta etapa o modo COR (GBC) fica todo verde.

Cada tile 16x16 recebe a paleta do tileset que mais o usa nos mapas. Tiles
compartilhados por tilesets semelhantes (GYM/DOJO, GATE/MUSEUM, etc.) usam a
mesma paleta para não piscar de cor ao trocar de mapa.
"""

from __future__ import annotations

import json
from collections import Counter, defaultdict
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
MAPS = ROOT / "assets" / "maps" / "gen1"
ATLAS = ROOT / "assets" / "images" / "tilesets" / "gen1.png"
TILE = 16
COLUMNS = 64
DEFAULT = "OVERWORLD"

from build_maps_from_pokered import DMG, PALETTES, palette_for  # noqa: E402

DEFAULT = "OVERWORLD"


def tile_usage() -> dict[int, str]:
    usage: dict[int, Counter[str]] = defaultdict(Counter)
    for path in sorted(MAPS.glob("*.json")):
        data = json.loads(path.read_text(encoding="utf-8"))
        if not isinstance(data, dict):
            continue
        tileset = DEFAULT
        for prop in data.get("properties", []):
            if isinstance(prop, dict) and prop.get("name") == "tileset":
                tileset = str(prop.get("value"))
        for layer in data.get("layers", []):
            if not isinstance(layer, dict) or layer.get("type") != "tilelayer":
                continue
            if layer.get("name") not in {"ground", "above", "shadow"}:
                continue
            for index in layer.get("data", []):
                if isinstance(index, int) and index >= 0:
                    usage[index][tileset] += 1
    return {index: counts.most_common(1)[0][0] for index, counts in usage.items()}


def colorize() -> int:
    usage = tile_usage()
    image = Image.open(ATLAS).convert("RGBA")
    pixels = image.load()
    dmg_index = {color: tone for tone, color in enumerate(DMG)}
    changed = 0
    for ty in range(image.height // TILE):
        for tx in range(image.width // TILE):
            palette = palette_for(usage.get(ty * COLUMNS + tx, DEFAULT))
            for y in range(TILE):
                for x in range(TILE):
                    px = tx * TILE + x
                    py = ty * TILE + y
                    r, g, b, a = pixels[px, py]
                    if a == 0:
                        continue
                    tone = dmg_index.get((r, g, b))
                    if tone is None:
                        continue
                    pixels[px, py] = (*palette[tone], 255)
                    changed += 1
    image.save(ATLAS, optimize=True)
    return changed


if __name__ == "__main__":
    count = colorize()
    print(f"tiles coloridos: {count} pixels em {ATLAS}")
