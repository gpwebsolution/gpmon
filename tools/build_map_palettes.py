#!/usr/bin/env python3
"""Gera atlas por paleta SGB, mapa→paleta e orçamento de verde.

Lê os tilesets tonais do `pret/pokered` pelo gerador de mapas (que aplica a
ordem correta de tons: 0 = mais claro .. 3 = mais escuro) e grava:

  * assets/images/tilesets/gen1_<paleta>.png  (variantes por mapa)
  * assets/images/tilesets/gen1_dmg.png       (modo VERDE / DMG)
  * assets/data/gen1/map_palettes.json        (mapa → paleta)
  * assets/data/gen1/green_budget.json        (orçamento de verde por mapa)
  * assets/images/tilesets/gen1.png e assets/data/gen1/map_tileset.json
    (atlas base e manifesto com `tileClasses`)

A regra mapa→paleta espelha `SetPal_Overworld` do Red:
  - cidades (mapas $00..$0A) usam a paleta da cidade;
  - CEMETERY → graymon; CAVERN → cave; Lorelei → route; Bruno → cave;
  - demais interiores/dungeons herdam a paleta do grupo externo
    (`end_indoor_group` em `constants/map_constants.asm`);
  - rotas e corredores externos usam route.

Uso:
    python3 tools/build_map_palettes.py --pokered /tmp/pokered [--check]
"""
from __future__ import annotations

import argparse
import colorsys
import json
import math
import re
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_maps_from_pokered as gen  # noqa: E402
from palette import DMG  # noqa: E402
from tile_classes import CLASS_PALETTES  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
MAPS = ROOT / "assets/maps/gen1"
TILESETS = ROOT / "assets/images/tilesets"
PALETTES_OUT = ROOT / "assets/data/gen1/map_palettes.json"
BUDGET_OUT = ROOT / "assets/data/gen1/green_budget.json"
MANIFEST_OUT = ROOT / "assets/data/gen1/map_tileset.json"
BASE_ATLAS = TILESETS / "gen1.png"

TILE = 16
COLUMNS = 64

TOWN_KEYS = [
    "pallet",
    "viridian",
    "pewter",
    "cerulean",
    "lavender",
    "vermilion",
    "celadon",
    "fuchsia",
    "cinnabar",
    "indigo",
    "saffron",
]

PALETTE_KEYS = [
    "route",
    *TOWN_KEYS,
    "cave",
    "graymon",
]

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

# Ramos de cor por paleta (classe -> 4 tons, claro -> escuro). Classes não
# listadas herdam CLASS_PALETTES.
VARIANT_OVERRIDES: dict[str, dict[str, list[tuple[int, int, int]]]] = {
    "route": {},
    "pallet": {
        "roof": [(255, 218, 176), (236, 128, 96), (180, 64, 58), (96, 30, 34)],
        "wall": [(255, 246, 224), (240, 216, 178), (194, 160, 120), (110, 86, 62)],
        "path": [(252, 240, 204), (230, 208, 158), (182, 152, 104), (94, 70, 46)],
    },
    "viridian": {
        "roof": [(222, 248, 214), (112, 202, 154), (44, 140, 106), (18, 72, 64)],
        "wall": [(246, 252, 232), (214, 236, 196), (148, 190, 146), (72, 108, 88)],
        "grass": [(250, 248, 210), (244, 232, 172), (114, 174, 94), (40, 92, 58)],
    },
    "pewter": {
        "roof": [(234, 234, 228), (158, 158, 152), (98, 98, 96), (48, 50, 54)],
        "wall": [(250, 244, 228), (226, 214, 190), (170, 158, 138), (92, 82, 72)],
        "path": [(244, 238, 222), (206, 196, 174), (150, 140, 120), (78, 70, 62)],
        "pavement": [(244, 240, 230), (204, 198, 186), (146, 140, 134), (74, 72, 74)],
        "grass": [(248, 246, 210), (228, 224, 172), (112, 152, 98), (52, 80, 60)],
    },
    "cerulean": {
        "roof": [(224, 240, 252), (126, 182, 232), (54, 112, 188), (22, 48, 98)],
        "wall": [(244, 250, 255), (208, 230, 244), (144, 180, 206), (70, 96, 124)],
        "path": [(240, 242, 232), (208, 218, 204), (154, 170, 160), (82, 96, 94)],
    },
    "lavender": {
        "roof": [(236, 218, 250), (178, 138, 220), (112, 72, 162), (56, 32, 90)],
        "wall": [(250, 244, 255), (224, 208, 238), (162, 142, 186), (84, 70, 104)],
        "path": [(246, 240, 248), (214, 202, 222), (160, 148, 172), (86, 78, 100)],
        "grass": [(246, 244, 212), (226, 224, 170), (106, 150, 116), (46, 78, 78)],
        "pavement": [(244, 240, 246), (208, 202, 216), (150, 144, 164), (78, 74, 92)],
    },
    "vermilion": {
        "roof": [(255, 230, 180), (240, 146, 76), (190, 88, 46), (98, 38, 30)],
        "wall": [(255, 246, 226), (244, 216, 178), (198, 156, 114), (112, 82, 58)],
        "path": [(252, 240, 206), (232, 204, 154), (186, 150, 100), (96, 68, 44)],
    },
    "celadon": {
        "roof": [(224, 250, 228), (116, 208, 166), (48, 146, 114), (20, 74, 66)],
        "wall": [(250, 252, 234), (222, 240, 202), (160, 198, 150), (80, 114, 88)],
        "grass": [(250, 248, 212), (244, 232, 172), (106, 172, 92), (36, 94, 60)],
    },
    "fuchsia": {
        "roof": [(255, 224, 238), (238, 124, 174), (174, 62, 116), (90, 26, 66)],
        "wall": [(255, 246, 242), (248, 216, 210), (206, 156, 160), (116, 78, 90)],
        "path": [(252, 244, 222), (234, 212, 168), (188, 156, 112), (100, 72, 50)],
    },
    "cinnabar": {
        "roof": [(252, 212, 184), (220, 92, 66), (156, 46, 42), (82, 22, 26)],
        "wall": [(250, 238, 218), (224, 198, 164), (168, 132, 102), (88, 62, 50)],
        "path": [(236, 222, 196), (190, 168, 136), (130, 106, 86), (64, 48, 42)],
        "grass": [(246, 242, 206), (230, 224, 168), (122, 154, 94), (62, 84, 62)],
        "pavement": [(238, 232, 224), (196, 186, 176), (140, 128, 124), (72, 64, 66)],
    },
    "indigo": {
        "roof": [(226, 222, 252), (146, 134, 220), (86, 70, 164), (40, 32, 92)],
        "wall": [(246, 244, 252), (210, 208, 236), (150, 146, 186), (78, 76, 106)],
        "path": [(240, 240, 244), (200, 202, 220), (144, 148, 176), (76, 80, 102)],
        "grass": [(246, 244, 210), (224, 224, 170), (102, 146, 110), (40, 74, 76)],
        "pavement": [(242, 240, 248), (204, 202, 222), (148, 146, 176), (76, 76, 102)],
    },
    "saffron": {
        "roof": [(255, 246, 188), (242, 210, 98), (190, 154, 50), (106, 86, 26)],
        "wall": [(255, 252, 230), (246, 232, 182), (202, 180, 120), (114, 96, 56)],
        "path": [(252, 246, 208), (234, 218, 160), (188, 164, 108), (100, 82, 48)],
    },
    "cave": {
        "cave_floor": [(214, 202, 184), (160, 142, 122), (102, 88, 76), (46, 38, 36)],
        "cave_wall": [(188, 182, 180), (126, 120, 124), (74, 70, 78), (28, 26, 32)],
        "rock": [(224, 212, 198), (166, 148, 132), (98, 84, 78), (42, 36, 38)],
        "water": [(210, 232, 226), (104, 172, 180), (36, 92, 124), (12, 36, 58)],
    },
    "graymon": {
        "cave_floor": [(220, 216, 228), (164, 158, 180), (104, 98, 128), (48, 44, 68)],
        "cave_wall": [(204, 200, 216), (142, 136, 160), (86, 80, 110), (34, 30, 48)],
        "grave": [(236, 232, 246), (180, 172, 212), (108, 100, 156), (52, 44, 84)],
        "rock": [(232, 226, 236), (176, 168, 196), (108, 100, 136), (48, 42, 68)],
        "grass": [(240, 238, 214), (220, 220, 176), (100, 140, 114), (42, 70, 74)],
    },
}

# Grupos externos (end_indoor_group) → paleta. Rotas/corredores caem em route.
GROUP_TARGET_PALETTE: dict[str, str] = {
    "PALLET_TOWN": "pallet",
    "VIRIDIAN_CITY": "viridian",
    "PEWTER_CITY": "pewter",
    "CERULEAN_CITY": "cerulean",
    "CERULEAN_CITY_2": "cerulean",
    "CERULEAN_CITY_3": "cerulean",
    "LAVENDER_TOWN": "lavender",
    "LAVENDER_TOWN_2": "lavender",
    "LAVENDER_TOWN_3": "lavender",
    "VERMILION_CITY": "vermilion",
    "VERMILION_CITY_2": "vermilion",
    "VERMILION_CITY_3": "vermilion",
    "CELADON_CITY": "celadon",
    "FUCHSIA_CITY": "fuchsia",
    "FUCHSIA_CITY_2": "fuchsia",
    "FUCHSIA_CITY_3": "fuchsia",
    "CINNABAR_ISLAND": "cinnabar",
    "INDIGO_PLATEAU": "indigo",
    "SAFFRON_CITY": "saffron",
    "POKEMON_LEAGUE": "indigo",
    "POKEMON_LEAGUE_2": "indigo",
    "POKEMON_LEAGUE_3": "indigo",
    "VICTORY_ROAD": "indigo",
    "VICTORY_ROAD_2": "indigo",
    "VICTORY_ROAD_3": "indigo",
    "POKEMON_TOWER": "lavender",
    "SS_ANNE": "vermilion",
    "SILPH_CO": "saffron",
    "SILPH_CO_2": "saffron",
    "SAFARI_ZONE": "fuchsia",
    "SAFARI_ZONE_2": "fuchsia",
    "SEAFOAM_ISLANDS": "cinnabar",
    "SEAFOAM_ISLANDS_2": "cinnabar",
    "POKEMON_MANSION": "cinnabar",
    "POKEMON_MANSION_2": "cinnabar",
    "CERULEAN_CAVE": "cave",
    "POWER_PLANT": "route",
    "DIGLETTS_CAVE": "route",
    "VIRIDIAN_FOREST": "route",
    "MT_MOON": "route",
    "ROCK_TUNNEL": "route",
    "ROCK_TUNNEL_2": "route",
    "UNDERGROUND_PATH": "route",
    "UNDERGROUND_PATH_2": "route",
    "SEA_COTTAGE": "route",
}


def strip_comment(line: str) -> str:
    return line.split(";", 1)[0].strip()


def parse_map_constants(pokered: Path) -> tuple[list[str], dict[str, str]]:
    consts: list[str] = []
    groups: dict[str, str] = {}
    pending: list[str] = []
    indoor = False
    path = pokered / "constants/map_constants.asm"
    for raw in path.read_text(encoding="utf-8").splitlines():
        code = strip_comment(raw)
        if "FIRST_INDOOR_MAP" in code and code.startswith("DEF"):
            indoor = True
            continue
        m = re.match(r"map_const\s+(\w+)", code)
        if m:
            name = m.group(1)
            consts.append(name)
            if indoor:
                pending.append(name)
            continue
        m = re.match(r"end_indoor_group\s+(\w+)", code)
        if m:
            target = m.group(1)
            for name in pending:
                groups[name] = target
            pending = []
    return consts, groups


def palette_for_map(
    const: str,
    tileset: str,
    consts: list[str],
    groups: dict[str, str],
) -> str:
    if tileset == "CEMETERY":
        return "graymon"
    if tileset == "CAVERN":
        return "cave"
    if const.startswith("CERULEAN_CAVE"):
        return "cave"
    if const == "LORELEIS_ROOM":
        return "route"
    if const == "BRUNOS_ROOM":
        return "cave"
    if const == "VIRIDIAN_FOREST":
        return "route"
    if const in consts:
        idx = consts.index(const)
        if 0 <= idx < len(TOWN_KEYS):
            return TOWN_KEYS[idx]
    target = groups.get(const, "")
    if target in GROUP_TARGET_PALETTE:
        return GROUP_TARGET_PALETTE[target]
    if target.startswith("ROUTE"):
        return "route"
    if target in consts and consts.index(target) < len(TOWN_KEYS):
        return TOWN_KEYS[consts.index(target)]
    return "route"


def palette_for(
    palette_key: str, cls: str
) -> list[tuple[int, int, int]]:
    overrides = VARIANT_OVERRIDES.get(palette_key, {})
    return overrides.get(cls, CLASS_PALETTES[cls])


def atlas_image(
    meta: dict, palette_key: str | None, *, dmg: bool = False
) -> Image.Image:
    images = meta["images"]
    classes = meta["classByIndex"]
    columns = int(meta["columns"])
    rows = max(1, math.ceil(len(images) / columns))
    sheet = Image.new("RGBA", (columns * TILE, rows * TILE), (0, 0, 0, 0))
    put = sheet.load()
    for i, tones in enumerate(images):
        ox = (i % columns) * TILE
        oy = (i // columns) * TILE
        if dmg:
            rgb = DMG
        else:
            cls = classes.get(i, "")
            rgb = palette_for(palette_key or "route", cls)
        for y in range(TILE):
            for x in range(TILE):
                put[ox + x, oy + y] = (*rgb[tones[y * TILE + x] & 3], 255)
    return sheet


def map_json(map_id: str) -> dict:
    return json.loads((MAPS / f"{map_id}.json").read_text(encoding="utf-8"))


def render_map(map_id: str, atlas: Image.Image) -> Image.Image:
    data = map_json(map_id)
    width, height = int(data["width"]), int(data["height"])
    out = Image.new("RGBA", (width * TILE, height * TILE), (0, 0, 0, 255))
    layers = {layer.get("name"): layer for layer in data["layers"]}
    for name in ("ground", "above", "shadow"):
        layer = layers.get(name)
        if not isinstance(layer, dict):
            continue
        for i, index in enumerate(layer.get("data", [])):
            if not isinstance(index, int) or index < 0:
                continue
            tx = (index % COLUMNS) * TILE
            ty = (index // COLUMNS) * TILE
            tile = atlas.crop((tx, ty, tx + TILE, ty + TILE))
            out.paste(tile, ((i % width) * TILE, (i // width) * TILE))
    return out


def green_ratio(image: Image.Image) -> float:
    rgb = image.convert("RGB")
    px = rgb.load()
    green = 0
    total = rgb.width * rgb.height
    for y in range(rgb.height):
        for x in range(rgb.width):
            r, g, b = px[x, y]
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if 60 / 360 <= h <= 180 / 360 and s > 0.12 and v > 0.10:
                green += 1
    return green / total if total else 0.0


def json_bytes(data: dict) -> bytes:
    return (json.dumps(data, ensure_ascii=False, indent=1) + "\n").encode(
        "utf-8"
    )


def png_bytes(image: Image.Image) -> bytes:
    import io

    buffer = io.BytesIO()
    image.save(buffer, format="PNG", optimize=True)
    return buffer.getvalue()


def build(pokered: Path) -> dict[str, bytes]:
    rendered, extra, meta = gen.build(pokered, None)
    # O atlas base precisa sair do mesmo build (tons corrigidos + classes).
    manifest = json.loads(extra[str(gen.OUT_MANIFEST)].decode("utf-8"))

    map_palettes: dict[str, str] = {}
    consts, groups = parse_map_constants(pokered)
    for path in sorted(MAPS.glob("*.json")):
        if path.name == "index.json":
            continue
        data = json.loads(path.read_text(encoding="utf-8"))
        props = {
            p["name"]: p.get("value") for p in data.get("properties", [])
        }
        map_id = path.stem
        const = str(props.get("mapConst", ""))
        tileset = str(props.get("tileset", ""))
        map_palettes[map_id] = palette_for_map(
            const, tileset, consts, groups
        )

    outputs: dict[str, bytes] = {}
    outputs[str(BASE_ATLAS)] = extra[str(gen.OUT_TILESET)]
    outputs[str(MANIFEST_OUT)] = extra[str(gen.OUT_MANIFEST)]

    atlases: dict[str, Image.Image] = {}
    for key in PALETTE_KEYS:
        atlas = atlas_image(meta, key)
        atlases[key] = atlas
        outputs[str(TILESETS / f"gen1_{key}.png")] = png_bytes(atlas)
    outputs[str(TILESETS / "gen1_dmg.png")] = png_bytes(
        atlas_image(meta, None, dmg=True)
    )

    palettes_doc = {
        "meta": {
            "source": "pret/pokered (SetPal_Overworld) + assets/maps/gen1",
            "formatVersion": 1,
            "count": len(map_palettes),
            "palettes": PALETTE_KEYS,
            "atlasPattern": "gen1_{palette}.png",
            "dmgAtlas": "gen1_dmg.png",
            "fallback": "route",
        },
        "maps": dict(sorted(map_palettes.items())),
        "paletteOfMapConst": {
            name: palette_for_map(name, tileset, consts, groups)
            for name, tileset in _map_consts_tilesets(pokered).items()
        },
    }

    measured: dict[str, dict] = {}
    for map_id in MAIN_MAPS:
        key = map_palettes.get(map_id, "route")
        ratio = round(green_ratio(render_map(map_id, atlases[key])), 4)
        budget = min(1.0, math.ceil((ratio + 0.05) * 100) / 100)
        measured[map_id] = {
            "palette": key,
            "measured": ratio,
            "maxGreen": budget,
        }
    budget_doc = {
        "meta": {
            "source": "tools/build_map_palettes.py",
            "formatVersion": 1,
            "metric": "HSV hue 60-180, S>0.12, V>0.10 (PIL colorsys)",
            "tolerance": 0.05,
            "maps": len(MAIN_MAPS),
        },
        "maps": measured,
    }
    outputs[str(PALETTES_OUT)] = json_bytes(palettes_doc)
    outputs[str(BUDGET_OUT)] = json_bytes(budget_doc)
    # Os mapas em si não são regravados aqui: os textos pt-BR já estão no repo.
    _ = rendered
    _ = manifest
    return outputs


def _map_consts_tilesets(pokered: Path) -> dict[str, str]:
    out: dict[str, str] = {}
    for path in sorted(MAPS.glob("*.json")):
        if path.name == "index.json":
            continue
        data = json.loads(path.read_text(encoding="utf-8"))
        props = {
            p["name"]: p.get("value") for p in data.get("properties", [])
        }
        const = props.get("mapConst")
        if isinstance(const, str):
            out[const] = str(props.get("tileset", ""))
    return out


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pokered", type=Path, default=Path("/tmp/pokered"))
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    if not (args.pokered / "constants/map_constants.asm").exists():
        print(f"pokered inválido: {args.pokered}", file=sys.stderr)
        return 2
    outputs = build(args.pokered)
    if args.check:
        failures = []
        for name, data in outputs.items():
            path = Path(name)
            if not path.exists():
                failures.append(f"faltando: {name}")
            elif path.read_bytes() != data:
                failures.append(f"desatualizado: {name}")
        if failures:
            for failure in failures:
                print(failure, file=sys.stderr)
            print("Paletas dos mapas: FALHOU", file=sys.stderr)
            return 1
        print(f"Paletas dos mapas: OK ({len(outputs)} arquivos)")
        return 0
    for name, data in outputs.items():
        path = Path(name)
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
    print(f"gerados: {len(outputs)} arquivos (paletas, atlas e orçamento)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
