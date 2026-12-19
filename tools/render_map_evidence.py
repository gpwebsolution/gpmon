#!/usr/bin/env python3
"""Gera as capturas dos 25 mapas principais para a galeria da Fase B.

Uso:
    python3 tools/render_map_evidence.py
"""
from __future__ import annotations

import json
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
MAPS = ROOT / "assets" / "maps" / "gen1"
TILESETS = ROOT / "assets" / "images" / "tilesets"
PALETTES = ROOT / "assets" / "data" / "gen1" / "map_palettes.json"
OUT = ROOT / "docs" / "galeria"
TILE = 16
COLUMNS = 64
SCALE = 2

MAIN_MAPS = [
    "pallet_town",
    "viridian_city",
    "pewter_city",
    "cerulean_city",
    "vermilion_city",
    "lavender_town",
    "celadon_city",
    "fuchsia_city",
    "saffron_city",
    "cinnabar_island",
    "route_1",
    "route_2",
    "route_3",
    "route_4",
    "route_8",
    "route_9",
    "route_12",
    "route_17",
    "route_22",
    "route_23",
    "viridian_forest",
    "mt_moon_1f",
    "rock_tunnel_1f",
    "pokemon_tower_1f",
    "indigo_plateau",
]


def render(map_id: str, atlas: Image.Image) -> Image.Image:
    data = json.loads((MAPS / f"{map_id}.json").read_text(encoding="utf-8"))
    width, height = int(data["width"]), int(data["height"])
    out = Image.new("RGB", (width * TILE, height * TILE), (0, 0, 0))
    layers = {layer.get("name"): layer for layer in data["layers"]}
    for name in ("ground", "above", "shadow"):
        layer = layers.get(name)
        if not isinstance(layer, dict):
            continue
        for i, tile_index in enumerate(layer.get("data", [])):
            if not isinstance(tile_index, int) or tile_index < 0:
                continue
            tx = (tile_index % COLUMNS) * TILE
            ty = (tile_index // COLUMNS) * TILE
            tile = atlas.crop((tx, ty, tx + TILE, ty + TILE))
            out.paste(tile, ((i % width) * TILE, (i // width) * TILE))
    if SCALE != 1:
        out = out.resize(
            (out.width * SCALE, out.height * SCALE), Image.NEAREST
        )
    return out


def main() -> int:
    OUT.mkdir(parents=True, exist_ok=True)
    palette_doc = json.loads(PALETTES.read_text(encoding="utf-8"))
    by_map = palette_doc["maps"]
    atlases: dict[str, Image.Image] = {}
    for map_id in MAIN_MAPS:
        key = by_map.get(map_id, palette_doc["meta"].get("fallback", "route"))
        atlas = atlases.get(key)
        if atlas is None:
            path = TILESETS / palette_doc["meta"]["atlasPattern"].format(
                palette=key
            )
            atlas = atlases[key] = Image.open(path).convert("RGB")
        image = render(map_id, atlas)
        image.save(OUT / f"mapas_{map_id}.png", optimize=True)
    print(f"mapas renderizados: {len(MAIN_MAPS)} em {OUT}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
