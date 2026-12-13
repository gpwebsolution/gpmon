#!/usr/bin/env python3
"""Gera os mapas do Pokémon Red a partir do pret/pokered.

O runtime usa tiles de 16x16 (meio bloco do Red). Cada bloco do pokered é
4x4 tiles de 8x8, então cada bloco vira 4 tiles de 16x16 (2x2). A saída é
determinística para `--check` funcionar como teste de paridade.

Uso:
    python3 tools/build_maps_from_pokered.py --pokered /tmp/pokered \
        --ptbr /tmp/pokeazul-ptbr
    python3 tools/build_maps_from_pokered.py --pokered /tmp/pokered \
        --ptbr /tmp/pokeazul-ptbr --check
"""

from __future__ import annotations

import argparse
import json
import math
import re
import sys
from pathlib import Path

from PIL import Image

from build_data_from_pokered import (
    build_text_index,
    decode_ptbr_text,
    parse_item_constants,
    parse_text_label_map,
    read,
    resolve_text,
    split_args,
    strip_comment,
)

META = {"source": "pret/pokered", "formatVersion": 1}

OUT_MAPS = Path("assets/maps/gen1")
OUT_TILESET = Path("assets/images/tilesets/gen1.png")
OUT_MANIFEST = Path("assets/data/gen1/map_tileset.json")
OUT_INDEX = OUT_MAPS / "index.json"

TILE = 16
TILE_PX = 8
ATLAS_COLUMNS = 64
RESERVED_TILES = 39

# Índices fixos usados pelo runtime (ver lib/game/world/tiles.dart).
TALL_GRASS_TILE = 1
WATER_TILE = 3

# Paleta DMG verde; 0 (claro) .. 3 (escuro) no tileset do pokered.
DMG = [
    (155, 188, 15),
    (139, 172, 15),
    (48, 98, 48),
    (15, 56, 15),
]

WATER_8PX_TILE = 0x14

OUTDOOR_TILESETS = {"OVERWORLD", "FOREST", "PLATEAU"}
CAVE_TILESETS = {"CAVERN", "UNDERGROUND", "CEMETERY"}
WATER_TILESETS = {"SHIP", "SHIP_PORT"}
GYM_TILESETS = {"GYM", "DOJO"}

SPRITE_MAP = {
    "SPRITE_NURSE": "nurse",
    "SPRITE_OAK": "prof",
    "SPRITE_SCIENTIST": "prof",
    "SPRITE_BLUE": "rival",
    "SPRITE_RIVAL": "rival",
}


def slug(text: str) -> str:
    return re.sub(r"[^a-z0-9]+", "_", text.lower()).strip("_")


def text_key(label: str) -> str:
    """Normaliza `TEXT_*`/`*Text` para comparar NPCs com labels de script."""
    key = re.sub(r"[^a-z0-9]+", "", label.lower())
    if key.startswith("text"):
        key = key[4:]
    if key.endswith("text"):
        key = key[:-4]
    return key


def map_consts(pokered: Path) -> list[tuple[str, int, int]]:
    out: list[tuple[str, int, int]] = []
    for raw in read(pokered / "constants/map_constants.asm").splitlines():
        m = re.match(
            r"\s*map_const\s+(\w+)\s*,\s*(\d+)\s*,\s*(\d+)",
            strip_comment(raw),
        )
        if not m:
            continue
        name = m.group(1)
        if name.startswith("UNUSED_MAP") or name == "NUM_MAPS":
            continue
        out.append((name, int(m.group(2)), int(m.group(3))))
    return out


def map_names(pokered: Path) -> dict[str, str]:
    out: dict[str, str] = {}
    path = pokered / "data/maps/names.asm"
    if not path.exists():
        return out
    for raw in read(path).splitlines():
        m = re.match(r'^(\w+)Name:\s*db\s+"([^@"]*)"', strip_comment(raw).strip())
        if m:
            out[m.group(1)] = m.group(2)
    return out


def parse_headers(pokered: Path) -> dict[str, dict]:
    out: dict[str, dict] = {}
    for path in sorted((pokered / "data/maps/headers").glob("*.asm")):
        text = read(path)
        m = re.search(
            r"map_header\s+(\w+)\s*,\s*(\w+)\s*,\s*(\w+)", text
        )
        if not m:
            raise ValueError(f"map_header ausente em {path}")
        name, const, tileset = m.groups()
        connections = []
        for c in re.finditer(
            r"connection\s+(north|south|east|west)\s*,\s*(\w+)\s*,\s*(\w+)\s*,\s*(-?\d+)",
            text,
        ):
            connections.append(
                {
                    "direction": c.group(1),
                    "map": c.group(2),
                    "target": c.group(3),
                    "offset": int(c.group(4)),
                }
            )
        out[name] = {
            "name": name,
            "const": const,
            "tileset": tileset,
            "connections": connections,
        }
    return out


def parse_objects(pokered: Path) -> dict[str, dict]:
    out: dict[str, dict] = {}
    for path in sorted((pokered / "data/maps/objects").glob("*.asm")):
        name = path.stem
        border: int | None = None
        warps: list[dict] = []
        signs: list[dict] = []
        objects: list[dict] = []
        section: str | None = None
        for raw in read(path).splitlines():
            code = strip_comment(raw).strip()
            if not code:
                continue
            if code.startswith("def_warp_events"):
                section = "warps"
                continue
            if code.startswith("def_bg_events"):
                section = "signs"
                continue
            if code.startswith("def_object_events"):
                section = "objects"
                continue
            if code.startswith("def_warps_to") or code.startswith("warp_to"):
                section = None
                continue
            if section is None:
                b = re.match(r"db\s+(\S+)\s*;\s*border block", raw)
                if b:
                    border = int(b.group(1).lstrip("$"), 16) if b.group(
                        1
                    ).startswith("$") else int(b.group(1), 0)
                continue
            if section == "warps":
                m = re.match(
                    r"warp_event\s+(\d+)\s*,\s*(\d+)\s*,\s*(\w+)\s*,\s*(\d+)",
                    code,
                )
                if not m:
                    raise ValueError(f"warp_event inválido em {name}: {code}")
                warps.append(
                    {
                        "x": int(m.group(1)),
                        "y": int(m.group(2)),
                        "dest": m.group(3),
                        "index": int(m.group(4)),
                    }
                )
            elif section == "signs":
                m = re.match(
                    r"bg_event\s+(\d+)\s*,\s*(\d+)\s*,\s*(\w+)", code
                )
                if not m:
                    raise ValueError(f"bg_event inválido em {name}: {code}")
                signs.append(
                    {
                        "x": int(m.group(1)),
                        "y": int(m.group(2)),
                        "text": m.group(3),
                    }
                )
            elif section == "objects":
                m = re.match(r"object_event\s+(.*)$", code)
                if not m:
                    raise ValueError(f"object_event inválido em {name}: {code}")
                args = split_args(m.group(1))
                if len(args) < 6:
                    raise ValueError(f"object_event curto em {name}: {code}")
                object_event = {
                    "x": int(args[0], 0),
                    "y": int(args[1], 0),
                    "sprite": args[2],
                    "movement": args[3],
                    "range": args[4],
                    "text": args[5],
                }
                if len(args) >= 8:
                    object_event["class"] = args[6]
                    object_event["party"] = int(args[7], 0)
                    object_event["kind"] = (
                        "trainer"
                        if args[6].startswith("OPP_")
                        else "static"
                    )
                elif len(args) == 7:
                    if args[6] == "0":
                        object_event["kind"] = "npc"
                    else:
                        object_event["item"] = args[6]
                        object_event["kind"] = "item"
                else:
                    object_event["kind"] = "npc"
                objects.append(object_event)
        out[name] = {
            "border": border,
            "warps": warps,
            "signs": signs,
            "objects": objects,
        }
    return out


def parse_map_blocks(pokered: Path) -> dict[str, str]:
    """Rótulo ``X_Blocks`` -> arquivo ``maps/*.blk`` (com aliases)."""
    out: dict[str, str] = {}
    pending: list[str] = []
    for raw in read(pokered / "maps.asm").splitlines():
        code = strip_comment(raw).strip()
        m = re.match(r"^(\w+)_Blocks::?\s*(.*)$", code)
        if m:
            label, rest = m.group(1), m.group(2)
            if "INCBIN" in rest:
                path = re.search(r'"([^"]+)"', rest)
                if not path:
                    raise ValueError(f"INCBIN sem caminho: {code}")
                for pending_label in pending:
                    out[pending_label] = path.group(1)
                out[label] = path.group(1)
                pending.clear()
            else:
                pending.append(label)
    return out


def parse_gfx_and_blocks(pokered: Path) -> tuple[dict[str, str], dict[str, str]]:
    """Rótulos ``*_GFX``/``*_Block`` -> caminho relativo do asset."""
    gfx: dict[str, str] = {}
    blocks: dict[str, str] = {}
    pending: list[tuple[str, str]] = []
    for raw in read(pokered / "gfx/tilesets.asm").splitlines():
        code = strip_comment(raw).strip()
        m = re.match(r"^(\w+)_(GFX|Block)::{0,2}\s*(.*)$", code)
        if m:
            label, kind, rest = m.group(1), m.group(2), m.group(3)
            if "INCBIN" in rest:
                path = re.search(r'"([^"]+)"', rest)
                if not path:
                    raise ValueError(f"INCBIN sem caminho: {code}")
                value = path.group(1)
                for pending_label, pending_kind in pending:
                    (gfx if pending_kind == "GFX" else blocks)[
                        pending_label
                    ] = value
                (gfx if kind == "GFX" else blocks)[label] = value
                pending.clear()
            else:
                pending.append((label, kind))
    return gfx, blocks


def parse_collision(pokered: Path) -> dict[str, list[int]]:
    out: dict[str, list[int]] = {}
    pending: list[str] = []
    for raw in read(pokered / "data/tilesets/collision_tile_ids.asm").splitlines():
        code = strip_comment(raw).strip()
        if not code:
            continue
        m = re.match(r"^(\w+)_Coll::", code)
        if m:
            pending.append(m.group(1))
            continue
        if code.startswith("coll_tiles"):
            args = split_args(code[len("coll_tiles") :])
            values = [int(a.lstrip("$"), 16) for a in args if a.startswith("$")]
            for label in pending:
                out[label.upper().replace("_", "")] = values
            pending.clear()
    return out


def parse_tilesets(
    pokered: Path, gfx: dict[str, str], blocks: dict[str, str]
) -> dict[str, dict]:
    out: dict[str, dict] = {}
    for raw in read(pokered / "data/tilesets/tileset_headers.asm").splitlines():
        code = strip_comment(raw).strip()
        m = re.match(r"tileset\s+(\w+)\s*,\s*(.*)$", code)
        if not m:
            continue
        name = m.group(1)
        args = split_args(m.group(2))
        if len(args) < 5:
            raise ValueError(f"tileset {name} com poucos argumentos: {code}")
        grass = int(args[3].lstrip("$"), 16) if args[3].startswith("$") else -1
        anim = args[4]
        if name not in gfx:
            raise ValueError(f"gfx ausente para o tileset {name}")
        if name not in blocks:
            raise ValueError(f"blockset ausente para o tileset {name}")
        key = name.upper().replace("_", "")
        out[key] = {
            "gfx": gfx[name],
            "blocks": blocks[name],
            "grass": grass,
            "anim": anim,
        }
    return out


def load_gfx_tiles(pokered: Path, rel: str) -> list[tuple[int, ...]]:
    path = pokered / rel.replace(".2bpp", ".png")
    if not path.exists():
        raise ValueError(f"tileset PNG ausente: {path}")
    im = Image.open(path).convert("L")
    if im.width % TILE_PX or im.height % TILE_PX:
        raise ValueError(f"tileset {path} não é múltiplo de 8x8")
    pixels = im.load()
    tiles = []
    for ty in range(im.height // TILE_PX):
        for tx in range(im.width // TILE_PX):
            tile = tuple(
                pixels[tx * TILE_PX + x, ty * TILE_PX + y] * 3 // 255
                for y in range(TILE_PX)
                for x in range(TILE_PX)
            )
            tiles.append(tile)
    return tiles


def compose_quadrant(
    tiles: list[tuple[int, ...]], ids: tuple[int, int, int, int]
) -> tuple[int, ...]:
    out = []
    for qy in range(2):
        for y in range(TILE_PX):
            for qx in range(2):
                tile = tiles[ids[qy * 2 + qx]]
                out.extend(tile[y * TILE_PX : (y + 1) * TILE_PX])
    return tuple(out)


def tile_png(pixels: tuple[int, ...]) -> Image.Image:
    im = Image.new("RGBA", (TILE, TILE))
    dst = im.load()
    for y in range(TILE):
        for x in range(TILE):
            value = pixels[y * TILE + x]
            dst[x, y] = (*DMG[value], 255)
    return im


class Atlas:
    def __init__(self) -> None:
        self._tiles: dict[tuple, int] = {}
        self._images: list[tuple[int, ...]] = [tuple([0] * (TILE * TILE))] * (
            RESERVED_TILES
        )
        self.special_art: dict[int, tuple[int, ...]] = {}

    def index(self, key: tuple, pixels: tuple[int, ...], special: int | None) -> int:
        if special is not None:
            self.special_art.setdefault(special, pixels)
            return special
        existing = self._tiles.get(key)
        if existing is not None:
            return existing
        index = RESERVED_TILES + len(self._tiles)
        self._tiles[key] = index
        self._images.append(pixels)
        return index

    def finalize(self) -> list[tuple[int, ...]]:
        default = next(
            (p for p in self._images[RESERVED_TILES:]),
            tuple([0] * (TILE * TILE)),
        )
        for i in range(RESERVED_TILES):
            self._images[i] = default
        for slot, pixels in self.special_art.items():
            self._images[slot] = pixels
        return self._images

    @property
    def count(self) -> int:
        return RESERVED_TILES + len(self._tiles)


def read_blk(path: Path, width: int, height: int) -> tuple[list[int], int]:
    data = path.read_bytes()
    if len(data) % width != 0:
        raise ValueError(
            f"{path.name}: {len(data)} bytes não é múltiplo da largura {width}"
        )
    actual_height = len(data) // width
    if actual_height != height:
        # O comentário de map_constants às vezes está errado (ex.:
        # UndergroundPathNorthSouth é 4x23); o .blk é a verdade.
        height = actual_height
    return list(data), height


def load_json(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


def sprite_for(obj: dict) -> str:
    sprite = obj["sprite"]
    if sprite in SPRITE_MAP:
        return SPRITE_MAP[sprite]
    if obj["kind"] == "trainer":
        return "trainer"
    if sprite in {"SPRITE_POKE_BALL"}:
        return "villager"
    return "villager"


def parse_direction(movement: str, value: str) -> str:
    if movement == "STAY":
        return {
            "UP": "up",
            "DOWN": "down",
            "LEFT": "left",
            "RIGHT": "right",
        }.get(value, "down")
    return "down"


def battle_bg(tileset: str) -> str:
    if tileset in GYM_TILESETS:
        return "gym"
    if tileset in CAVE_TILESETS:
        return "cave"
    if tileset in WATER_TILESETS:
        return "water"
    return "grass"


def bgm_for(const: str, tileset: str) -> str:
    if "POKECENTER" in const:
        return "bgm_center"
    if tileset in CAVE_TILESETS:
        return "bgm_cave"
    if tileset == "FOREST":
        return "bgm_forest"
    if const in {"INDIGO_PLATEAU"} or "LEAGUE" in const or "ROOM" in const:
        return "bgm_league"
    if re.search(r"^(PALLET|VIRIDIAN|PEWTER|CERULEAN|LAVENDER|VERMILION|"
                 r"CELADON|FUCHSIA|CINNABAR|SAFFRON)_", const):
        return "bgm_city"
    return "bgm_world"


def property_list(values: dict) -> list[dict]:
    return [{"name": key, "value": value} for key, value in values.items()]


def text_pages(
    text_id: str,
    labels: dict[str, str],
    index: tuple[dict[str, list[list[str]]], dict[str, str]],
    translated: tuple[
        dict[str, str],
        tuple[dict[str, list[list[str]]], dict[str, str]],
    ]
    | None = None,
) -> list[str]:
    if translated is not None:
        tr_labels, tr_index = translated
        label = tr_labels.get(text_id)
        pages = resolve_text(tr_index[0], tr_index[1], label) if label else None
        if pages:
            return [
                "\n".join(decode_ptbr_text(line) for line in page)
                for page in pages
            ]
    label = labels.get(text_id)
    if label is None:
        return []
    pages = resolve_text(index[0], index[1], label)
    if not pages:
        return []
    return ["\n".join(page) for page in pages]


def build(
    pokered: Path,
    ptbr: Path | None = None,
) -> tuple[dict[str, bytes], dict[str, dict]]:
    consts = map_consts(pokered)
    const_size = {name: (w, h) for name, w, h in consts}
    names = map_names(pokered)
    headers = parse_headers(pokered)
    objects = parse_objects(pokered)
    map_blocks = parse_map_blocks(pokered)
    gfx, blocks = parse_gfx_and_blocks(pokered)
    collisions = parse_collision(pokered)
    tilesets = parse_tilesets(pokered, gfx, blocks)
    labels = parse_text_label_map(pokered)
    text_index = build_text_index(pokered)
    translated = None
    if ptbr is not None:
        translated = (
            parse_text_label_map(ptbr),
            build_text_index(ptbr),
        )

    _, hms, tms, _ = parse_item_constants(pokered)
    tm_by_move = {
        move: f"tm{n:02d}" for n, (move, _) in enumerate(tms, start=1)
    }
    hm_by_move = {
        move: f"hm{n:02d}" for n, (move, _) in enumerate(hms, start=1)
    }

    def runtime_item(key: str) -> str:
        if key.startswith("TM_"):
            return tm_by_move.get(key[3:], key.lower())
        if key.startswith("HM_"):
            return hm_by_move.get(key[3:], key.lower())
        return key.lower()

    wild = load_json(Path("assets/data/gen1/wild.json"))
    wild_by_const = {entry["key"]: entry for entry in wild["maps"]}
    marts = load_json(Path("assets/data/gen1/marts.json"))
    mart_by_label = {
        text_key(entry["label"]): entry["key"].lower()
        for entry in marts["marts"]
    }
    instances_doc = load_json(Path("assets/data/gen1/trainer_instances.json"))
    instances = {
        (row["map"], row["x"], row["y"]): row for row in instances_doc["trainers"]
    }

    by_const = {h["const"]: h for h in headers.values()}
    ordered = [
        c
        for c, _, _ in consts
        if c in by_const and not c.startswith("UNUSED_MAP") and not c.endswith("_COPY")
    ]

    gfx_cache: dict[str, list[tuple[int, ...]]] = {}
    block_cache: dict[str, bytes] = {}
    atlas = Atlas()
    maps_out: dict[str, dict] = {}
    map_warps: dict[str, list[dict]] = {}

    for const in ordered:
        header = by_const[const]
        name = header["name"]
        if name not in objects:
            raise ValueError(f"objetos ausentes para {name}")
        width, height = const_size[const]
        if name not in map_blocks:
            raise ValueError(f"blocos ausentes para {name}")
        blk, height = read_blk(pokered / map_blocks[name], width, height)
        tileset = tilesets[header["tileset"].replace("_", "")]
        block_data = block_cache.get(tileset["blocks"])
        if block_data is None:
            block_data = (pokered / tileset["blocks"]).read_bytes()
            block_cache[tileset["blocks"]] = block_data
        tile_gfx = gfx_cache.get(tileset["gfx"])
        if tile_gfx is None:
            tile_gfx = load_gfx_tiles(pokered, tileset["gfx"])
            gfx_cache[tileset["gfx"]] = tile_gfx
        block_count = len(block_data) // 16
        passable_tiles = set(
            collisions.get(header["tileset"].replace("_", ""), [])
        )
        water_anim = tileset["anim"] in {"TILEANIM_WATER", "TILEANIM_WATER_FLOWER"}
        grass_tile = tileset["grass"]

        out_w, out_h = width * 2, height * 2
        ground = [0] * (out_w * out_h)
        collision = [0] * (out_w * out_h)

        for by in range(height):
            for bx in range(width):
                block_id = blk[by * width + bx]
                if block_id >= block_count:
                    raise ValueError(
                        f"{name}({bx},{by}): bloco {block_id} fora do blockset "
                        f"({block_count})"
                    )
                block = block_data[block_id * 16 : (block_id + 1) * 16]
                for qy in range(2):
                    for qx in range(2):
                        ids = (
                            block[(qy * 2 + 0) * 4 + (qx * 2 + 0)],
                            block[(qy * 2 + 0) * 4 + (qx * 2 + 1)],
                            block[(qy * 2 + 1) * 4 + (qx * 2 + 0)],
                            block[(qy * 2 + 1) * 4 + (qx * 2 + 1)],
                        )
                        pixels = compose_quadrant(tile_gfx, ids)
                        special = None
                        if water_anim and WATER_8PX_TILE in ids:
                            special = WATER_TILE
                        elif grass_tile >= 0 and grass_tile in ids:
                            special = TALL_GRASS_TILE
                        key = (tileset["gfx"], ids)
                        tile = atlas.index(key, pixels, special)
                        index = (by * 2 + qy) * out_w + (bx * 2 + qx)
                        ground[index] = tile
                        blocked = not all(
                            i in passable_tiles for i in ids
                        )
                        collision[index] = 1 if blocked else 0

        map_warps[const] = objects[name]["warps"]

        maps_out[const] = {
            "name": name,
            "width": out_w,
            "height": out_h,
            "ground": ground,
            "collision": collision,
            "objects": objects[name],
            "tileset": header["tileset"],
            "connections": header["connections"],
            "border": objects[name]["border"],
        }

    # Resolve warps (inclusive LAST_MAP) depois de ler todos os mapas.
    warp_targets: dict[str, list[dict]] = {}
    for const in ordered:
        rows = []
        for warp in map_warps[const]:
            dest_const = warp["dest"]
            index = warp["index"] - 1
            if dest_const == "LAST_MAP":
                candidates = [
                    other
                    for other in ordered
                    if other != const
                    and len(map_warps[other]) > index
                    and map_warps[other][index]["dest"] == const
                ]
                if not candidates:
                    candidates = [
                        other
                        for other in ordered
                        if other != const
                        and any(w["dest"] == const for w in map_warps[other])
                    ]
                    if candidates:
                        dest_const = candidates[0]
                        target = next(
                            w for w in map_warps[dest_const] if w["dest"] == const
                        )
                    else:
                        raise ValueError(
                            f"{const}: warp LAST_MAP {warp['index']} sem origem"
                        )
                else:
                    dest_const = candidates[0]
                    target = map_warps[dest_const][index]
            else:
                if dest_const not in map_warps:
                    # Elevador Sem Fio etc. apontam para constantes UNUSED_MAP_*
                    # sem header próprio no disassembly.
                    continue
                if index >= len(map_warps[dest_const]):
                    raise ValueError(
                        f"{const}: warp {warp['index']} fora do destino "
                        f"{dest_const}"
                    )
                target = map_warps[dest_const][index]
            rows.append(
                {
                    "x": warp["x"],
                    "y": warp["y"],
                    "to": dest_const,
                    "toX": target["x"],
                    "toY": target["y"],
                }
            )
        warp_targets[const] = rows

    rendered: dict[str, bytes] = {}
    index_order: list[str] = []
    for const in ordered:
        data = maps_out[const]
        name = data["name"]
        map_slug = slug(const)
        index_order.append(map_slug)
        tileset = data["tileset"]
        tile_count = atlas.count
        columns = ATLAS_COLUMNS
        image_width = columns * TILE
        image_height = max(1, math.ceil(tile_count / columns)) * TILE

        out_objects: list[dict] = []
        for warp in warp_targets[const]:
            if not (
                0 <= warp["x"] < data["width"] and 0 <= warp["y"] < data["height"]
            ):
                continue
            out_objects.append(
                {
                    "name": f"warp_{map_slug}_{warp['x']}_{warp['y']}",
                    "type": "warp",
                    "x": warp["x"],
                    "y": warp["y"],
                    "width": 1,
                    "height": 1,
                    "properties": property_list(
                        {
                            "toMap": slug(warp["to"]),
                            "toX": warp["toX"],
                            "toY": warp["toY"],
                            "toDir": "down"
                            if tileset not in OUTDOOR_TILESETS
                            else "up",
                        }
                    ),
                }
            )

        for sign in data["objects"]["signs"]:
            pages = text_pages(sign["text"], labels, text_index, translated)
            out_objects.append(
                {
                    "name": f"sign_{map_slug}_{sign['x']}_{sign['y']}",
                    "type": "sign",
                    "x": sign["x"],
                    "y": sign["y"],
                    "width": 1,
                    "height": 1,
                    "properties": property_list(
                        {
                            "text": "\n".join(pages),
                            "textId": sign["text"],
                        }
                    ),
                }
            )

        for obj in data["objects"]["objects"]:
            ox, oy = obj["x"], obj["y"]
            instance = instances.get((name, obj["x"], obj["y"]))
            if obj["kind"] == "item":
                out_objects.append(
                    {
                        "name": f"item_{map_slug}_{ox}_{oy}",
                        "type": "item",
                        "x": ox,
                        "y": oy,
                        "width": 1,
                        "height": 1,
                        "properties": property_list(
                            {
                                "itemId": runtime_item(obj["item"]),
                                "count": 1,
                                "textId": obj["text"],
                            }
                        ),
                    }
                )
                continue

            if obj["kind"] == "static":
                out_objects.append(
                    {
                        "name": f"static_{map_slug}_{ox}_{oy}",
                        "type": "npc",
                        "x": ox,
                        "y": oy,
                        "width": 1,
                        "height": 1,
                        "properties": property_list(
                            {
                                "id": f"{map_slug}_{slug(obj['text'])}",
                                "sprite": "static",
                                "role": "talk",
                                "dir": parse_direction(
                                    obj["movement"], obj["range"]
                                ),
                                "originalSprite": obj["sprite"],
                                "textId": obj["text"],
                                "staticSpecies": slug(obj["class"]),
                                "staticLevel": obj["party"],
                                "lines": [],
                                "sight": 0,
                            }
                        ),
                    }
                )
                continue

            role = "trainer" if obj["kind"] == "trainer" else "talk"
            shop_id = None
            if obj["kind"] == "npc":
                if obj["sprite"] == "SPRITE_NURSE":
                    role = "nurse"
                else:
                    shop_id = mart_by_label.get(text_key(obj["text"]))
                    if shop_id is not None:
                        role = "shop"
            props: dict = {
                "id": f"{map_slug}_{slug(obj['text'])}",
                "sprite": sprite_for(obj),
                "role": role,
                "dir": parse_direction(obj["movement"], obj["range"]),
                "movement": obj["movement"],
                "range": obj["range"],
                "originalSprite": obj["sprite"],
                "textId": obj["text"],
            }
            if shop_id is not None:
                props["shopId"] = shop_id
            if obj["kind"] == "trainer":
                if instance is not None:
                    trainer_id = (
                        slug(instance["event"])
                        if instance.get("event")
                        else f"trainer_{map_slug}_{ox}_{oy}"
                    )
                    props.update(
                        {
                            "trainer": trainer_id,
                            "trainerClass": slug(obj["class"].removeprefix("OPP_")),
                            "trainerParty": obj["party"],
                            "sight": instance.get("sight") or 0,
                            "event": instance.get("event"),
                        }
                    )
                else:
                    props.update(
                        {
                            "trainer": f"trainer_{map_slug}_{ox}_{oy}",
                            "trainerClass": slug(
                                obj["class"].removeprefix("OPP_")
                            ),
                            "trainerParty": obj["party"],
                            "sight": 0,
                        }
                    )
                props["lines"] = []
            else:
                props["lines"] = text_pages(obj["text"], labels, text_index, translated)
                props["sight"] = 0
            out_objects.append(
                {
                    "name": f"{'npc' if obj['kind'] == 'npc' else 'trainer'}"
                    f"_{map_slug}_{ox}_{oy}",
                    "type": "npc",
                    "x": ox,
                    "y": oy,
                    "width": 1,
                    "height": 1,
                    "properties": property_list(props),
                }
            )

        # Garante que tiles de warp sejam pisáveis.
        for warp in warp_targets[const]:
            if not (
                0 <= warp["x"] < data["width"]
                and 0 <= warp["y"] < data["height"]
            ):
                continue
            pos = warp["y"] * data["width"] + warp["x"]
            data["collision"][pos] = 0

        encounter_id = slug(const)
        wild_props: dict = {}
        wild_entry = wild_by_const.get(const)
        if wild_entry is not None:
            grass = wild_entry.get("grass") or {}
            water = wild_entry.get("water") or {}
            if grass.get("rate", 0) > 0:
                wild_props["encounterId"] = encounter_id
            if water.get("rate", 0) > 0:
                wild_props["surfEncounterId"] = f"{encounter_id}_water"

        props = {
            "mapConst": const,
            "displayName": names.get(name, const.replace("_", " ").title()),
            "tileset": tileset,
            "border": data["border"],
            "bgm": bgm_for(const, tileset),
            "battleBg": battle_bg(tileset),
            "connections": data["connections"],
            **wild_props,
        }
        map_json = {
            "type": "map",
            "version": 1,
            "id": map_slug,
            "name": props["displayName"],
            "width": data["width"],
            "height": data["height"],
            "tilewidth": TILE,
            "tileheight": TILE,
            "infinite": False,
            "orientation": "orthogonal",
            "renderorder": "right-down",
            "properties": property_list(props),
            "tilesets": [
                {
                    "firstgid": 0,
                    "name": "gen1",
                    "image": "gen1.png",
                    "imagewidth": image_width,
                    "imageheight": image_height,
                    "tilewidth": TILE,
                    "tileheight": TILE,
                    "tilecount": tile_count,
                    "columns": columns,
                }
            ],
            "layers": [
                {
                    "type": "tilelayer",
                    "name": "ground",
                    "width": data["width"],
                    "height": data["height"],
                    "visible": True,
                    "opacity": 1,
                    "x": 0,
                    "y": 0,
                    "data": data["ground"],
                },
                {
                    "type": "tilelayer",
                    "name": "collision",
                    "width": data["width"],
                    "height": data["height"],
                    "visible": True,
                    "opacity": 1,
                    "x": 0,
                    "y": 0,
                    "data": data["collision"],
                },
                {
                    "type": "tilelayer",
                    "name": "above",
                    "width": data["width"],
                    "height": data["height"],
                    "visible": True,
                    "opacity": 1,
                    "x": 0,
                    "y": 0,
                    "data": [-1] * (data["width"] * data["height"]),
                },
                {
                    "type": "tilelayer",
                    "name": "shadow",
                    "width": data["width"],
                    "height": data["height"],
                    "visible": True,
                    "opacity": 1,
                    "x": 0,
                    "y": 0,
                    "data": [-1] * (data["width"] * data["height"]),
                },
                {
                    "type": "objectgroup",
                    "name": "objects",
                    "visible": True,
                    "opacity": 1,
                    "x": 0,
                    "y": 0,
                    "draworder": "topdown",
                    "objects": out_objects,
                },
            ],
        }
        rendered[f"{map_slug}.json"] = (
            json.dumps(map_json, ensure_ascii=False, indent=1) + "\n"
        ).encode("utf-8")

    rendered["index.json"] = (
        json.dumps(index_order, ensure_ascii=False, indent=1) + "\n"
    ).encode("utf-8")

    images = atlas.finalize()
    columns = ATLAS_COLUMNS
    rows = max(1, math.ceil(len(images) / columns))
    sheet = Image.new("RGBA", (columns * TILE, rows * TILE), (0, 0, 0, 0))
    for i, pixels in enumerate(images):
        sheet.paste(tile_png(pixels), ((i % columns) * TILE, (i // columns) * TILE))
    import io

    buffer = io.BytesIO()
    sheet.save(buffer, format="PNG", optimize=True)
    image_bytes = buffer.getvalue()

    manifest = {
        "meta": {**META, "count": len(images)},
        "atlas": "gen1.png",
        "tileCount": len(images),
        "columns": columns,
        "tileSize": TILE,
        "special": {
            "tallGrass": TALL_GRASS_TILE,
            "water": WATER_TILE,
        },
    }
    manifest_bytes = (
        json.dumps(manifest, ensure_ascii=False, indent=1) + "\n"
    ).encode("utf-8")

    extra = {
        str(OUT_TILESET): image_bytes,
        str(OUT_MANIFEST): manifest_bytes,
    }
    return rendered, extra


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--pokered", type=Path, required=True)
    parser.add_argument("--ptbr", type=Path)
    parser.add_argument("--out", type=Path, default=OUT_MAPS)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()

    if not (args.pokered / "constants/map_constants.asm").exists():
        print(f"pokered inválido: {args.pokered}", file=sys.stderr)
        return 2
    if args.ptbr is not None and not (args.ptbr / "text").is_dir():
        print(f"tradução pt-BR inválida: {args.ptbr}", file=sys.stderr)
        return 2

    rendered, extra = build(args.pokered, args.ptbr)

    if args.check:
        failures = []
        for name, data in rendered.items():
            path = args.out / name
            if not path.exists():
                failures.append(f"faltando: {path}")
            elif path.read_bytes() != data:
                failures.append(f"desatualizado: {path}")
        for name, data in extra.items():
            path = Path(name)
            if not path.exists():
                failures.append(f"faltando: {path}")
            elif path.read_bytes() != data:
                failures.append(f"desatualizado: {path}")
        if failures:
            for failure in failures:
                print(failure, file=sys.stderr)
            print("Paridade dos mapas: FALHOU", file=sys.stderr)
            return 1
        print(f"Paridade dos mapas: OK ({len(rendered)} arquivos)")
        return 0

    args.out.mkdir(parents=True, exist_ok=True)
    for name, data in rendered.items():
        (args.out / name).write_bytes(data)
    for name, data in extra.items():
        path = Path(name)
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
    print(f"escritos: {len(rendered)} arquivos em {args.out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
