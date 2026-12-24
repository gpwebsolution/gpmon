#!/usr/bin/env python3
"""Audita as cores do atlas semântico `assets/images/tilesets/gen1.png`.

A colorização passou a ser feita no próprio `build_maps_from_pokered.py` com
`tile_classes.py` (classe semântica por tile e paleta de 4 tons). Este script
mantém a verificação de que todos os pixels opacos do atlas pertencem às
paletas de classe conhecidas.

Uso:
    python3 tools/colorize_gen1_tileset.py
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image

from tile_classes import CLASS_PALETTES

ROOT = Path(__file__).resolve().parent.parent
ATLAS = ROOT / "assets" / "images" / "tilesets" / "gen1.png"


def audit() -> int:
    allowed = {
        color
        for palette in CLASS_PALETTES.values()
        for color in palette
    }
    image = Image.open(ATLAS).convert("RGBA")
    pixels = image.load()
    unknown = 0
    total = 0
    for y in range(image.height):
        for x in range(image.width):
            r, g, b, a = pixels[x, y]
            if a == 0:
                continue
            total += 1
            if (r, g, b) not in allowed:
                unknown += 1
    if unknown:
        print(
            f"atlas com {unknown} pixels fora das paletas de classe "
            f"({total} pixels opacos)",
            file=__import__("sys").stderr,
        )
        return 1
    print(f"atlas semântico OK: {total} pixels em {len(allowed)} cores")
    return 0


if __name__ == "__main__":
    raise SystemExit(audit())
