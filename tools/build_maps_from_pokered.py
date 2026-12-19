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
from collections import Counter, defaultdict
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
from render_music import MUSIC_CONST_TARGETS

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

from palette import DMG, PALETTES, PALETTE_GROUPS, DEFAULT_PALETTE, palette_for
from tile_classes import colorize_pixels, classify_atlas_tile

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


def parse_ledges(pokered: Path) -> dict[int, str]:
    """Mapeia o tile 8x8 de barranco para a direção do salto (`LedgeTiles`)."""
    inputs = {
        "PAD_DOWN": "down",
        "PAD_UP": "up",
        "PAD_LEFT": "left",
        "PAD_RIGHT": "right",
    }
    out: dict[int, str] = {}
    for raw in read(pokered / "data/tilesets/ledge_tiles.asm").splitlines():
        code = strip_comment(raw).strip()
        m = re.match(
            r"db\s+SPRITE_FACING_\w+\s*,\s*(\$\w+)\s*,\s*(\$\w+)\s*,\s*(\w+)",
            code,
        )
        if not m:
            continue
        direction = inputs.get(m.group(3))
        if direction is None:
            continue
        out[int(m.group(2).lstrip("$"), 16)] = direction
    return out


def parse_cut_tree_blocks(pokered: Path) -> dict[int, int]:
    """Lê `CutTreeBlockSwaps`: bloco com árvore → bloco sem árvore."""
    out: dict[int, int] = {}
    for raw in read(pokered / "data/tilesets/cut_tree_blocks.asm").splitlines():
        code = strip_comment(raw).strip()
        m = re.match(r"db\s+(\$\w+)\s*,\s*(\$\w+)", code)
        if not m:
            continue
        out[int(m.group(1).lstrip("$"), 16)] = int(
            m.group(2).lstrip("$"), 16
        )
    return out


def parse_spinners(pokered: Path) -> dict[str, list[list]]:
    """Lê os `*ArrowTilePlayerMovement` (spinners) dos scripts de mapa.

    As coordenadas do pokered já estão em tiles de 16×16 (as mesmas do runtime)
    e cada caminho é a sequência de passos forçados, em ordem de execução.
    """
    step = {"UP": "U", "DOWN": "D", "LEFT": "L", "RIGHT": "R"}
    out: dict[str, list[list]] = {}
    for script in sorted((pokered / "scripts").glob("*.asm")):
        text = read(script)
        marker = "ArrowTilePlayerMovement:"
        if marker not in text:
            continue
        header_path = (
            pokered / "data/maps/headers" / f"{script.stem}.asm"
        )
        if not header_path.exists():
            continue
        header = re.search(
            r"map_header\s+\w+\s*,\s*(\w+)\s*,", read(header_path)
        )
        if not header:
            continue
        const = header.group(1)
        tail = text[text.index(marker) :]
        table: list[tuple[int, int, str]] = []
        for raw in tail.splitlines():
            code = strip_comment(raw).strip()
            m = re.match(
                r"map_coord_movement\s+(\d+)\s*,\s*(\d+)\s*,\s*(\w+)",
                code,
            )
            if m:
                table.append(
                    (int(m.group(1)), int(m.group(2)), m.group(3))
                )
            elif table and code == "db -1":
                break
        paths: dict[str, str] = {}
        for _, _, label in table:
            m = re.search(rf"^{re.escape(label)}:", text, re.M)
            if not m:
                continue
            pairs: list[tuple[str, int]] = []
            for raw in text[m.end() :].splitlines():
                code = strip_comment(raw).strip()
                if not code:
                    continue
                if code.endswith(":"):
                    break
                if not code.startswith("db"):
                    if pairs:
                        break
                    continue
                arg = code[2:].strip()
                if arg == "-1":
                    break
                dm = re.match(r"PAD_(UP|DOWN|LEFT|RIGHT)\s*,\s*(\d+)", arg)
                if dm:
                    pairs.append((step[dm.group(1)], int(dm.group(2))))
            paths[label] = "".join(
                d * count for d, count in reversed(pairs)
            )
        entries = [
            [x, y, paths[label]]
            for x, y, label in table
            if paths.get(label)
        ]
        if entries:
            out[const] = entries
    return out


def parse_hidden_events(pokered: Path) -> dict[str, list[dict]]:
    """Lê `data/events/hidden_events.asm` (itens ocultos, lixeiras etc.).

    As coordenadas já estão em tiles de 16×16. Cada evento guarda a função do
    Red e o argumento literal (item, índice da lixeira ou direção), resolvidos
    depois para o vocabulário do runtime.
    """
    out: dict[str, list[dict]] = {}
    current: str | None = None
    for raw in read(pokered / "data/events/hidden_events.asm").splitlines():
        code = strip_comment(raw).strip()
        m = re.match(r"hidden_events_for\s+(\w+)", code)
        if m:
            current = m.group(1)
            out.setdefault(current, [])
            continue
        m = re.match(r"hidden_event\s+(.*)$", code)
        if not m or current is None:
            continue
        args = split_args(m.group(1))
        if len(args) < 4:
            raise ValueError(f"hidden_event curto: {code}")
        out[current].append(
            {
                "x": int(args[0], 0),
                "y": int(args[1], 0),
                "function": args[2],
                "arg": args[3],
            }
        )
    return out


def parse_gym_info(pokered: Path) -> dict[str, dict]:
    """Cidade/líder/insígnia dos ginásios (`LoadGymLeaderAndCityName`)."""
    order = [
        "BIT_BOULDERBADGE",
        "BIT_CASCADEBADGE",
        "BIT_THUNDERBADGE",
        "BIT_RAINBOWBADGE",
        "BIT_SOULBADGE",
        "BIT_MARSHBADGE",
        "BIT_VOLCANOBADGE",
        "BIT_EARTHBADGE",
    ]
    badge_by_map: dict[str, int] = {}
    for raw in read(pokered / "data/maps/badge_maps.asm").splitlines():
        code = strip_comment(raw).strip()
        m = re.match(r"db\s+(\w+)\s*,\s*1\s*<<\s*(\w+)", code)
        if m and m.group(2) in order:
            badge_by_map[m.group(1)] = order.index(m.group(2))

    out: dict[str, dict] = {}
    for script in sorted((pokered / "scripts").glob("*.asm")):
        text = read(script)
        if "LoadGymLeaderAndCityName" not in text:
            continue
        header_path = pokered / "data/maps/headers" / f"{script.stem}.asm"
        if not header_path.exists():
            continue
        header = re.search(
            r"map_header\s+\w+\s*,\s*(\w+)\s*,", read(header_path)
        )
        if not header:
            continue
        const = header.group(1)
        if const not in badge_by_map:
            continue
        city = re.search(
            r'\.CityName:\s*\n\s*db\s+"([^"@]*)@', text
        )
        leader = re.search(
            r'\.LeaderName:\s*\n\s*db\s+"([^"@]*)@', text
        )
        if not city or not leader:
            continue
        out[const] = {
            "city": city.group(1),
            "leader": leader.group(1),
            "badge": badge_by_map[const],
        }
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
                (255 - pixels[tx * TILE_PX + x, ty * TILE_PX + y]) * 3 // 255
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


def tile_png(
    pixels: tuple[int, ...],
    palette: list[tuple[int, int, int]] = DMG,
) -> Image.Image:
    im = Image.new("RGBA", (TILE, TILE))
    dst = im.load()
    for y in range(TILE):
        for x in range(TILE):
            value = pixels[y * TILE + x]
            dst[x, y] = (*palette[value], 255)
    return im


class Atlas:
    def __init__(self) -> None:
        self._tiles: dict[tuple, int] = {}
        self._images: list[tuple[int, ...]] = [tuple([0] * (TILE * TILE))] * (
            RESERVED_TILES
        )
        self.special_art: dict[int, tuple[int, ...]] = {}
        self._keys: list[tuple | None] = [None] * RESERVED_TILES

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
        self._keys.append(key)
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
    def keys(self) -> list[tuple | None]:
        return list(self._keys)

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


def map_songs(pokered: Path) -> dict[str, str]:
    """Le data/maps/songs.asm: constante do mapa -> asset de musica do Red."""
    path = pokered / "data/maps/songs.asm"
    out: dict[str, str] = {}
    if not path.exists():
        return out
    for raw in read(path).splitlines():
        match = re.search(
            r"db\s+(MUSIC_\w+)\s*,\s*BANK\([^)]*\)\s*;\s*(\w+)",
            raw,
        )
        if not match:
            continue
        music, const = match.groups()
        asset = MUSIC_CONST_TARGETS.get(music)
        if asset:
            out[const] = asset
    return out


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


MEW_EVENT_FLAG = "event_mew"


def mew_event_object() -> dict:
    """Evento pós-jogo não original (D7): Mew nv5 na Mansão Pokémon 3F."""
    return {
        "name": "static_pokemon_mansion_3f_9_9",
        "type": "npc",
        "x": 9,
        "y": 9,
        "width": 1,
        "height": 1,
        "properties": property_list(
            {
                "id": "event_mew",
                "sprite": "static",
                "role": "talk",
                "dir": "down",
                "originalSprite": "SPRITE_MONSTER",
                "textId": "TEXT_EVENT_MEW",
                "staticSpecies": "mew",
                "staticLevel": 5,
                "postgameOnly": True,
                "eventFlag": MEW_EVENT_FLAG,
                "lines": [],
                "sight": 0,
            }
        ),
    }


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
) -> tuple[dict[str, bytes], dict[str, dict], dict]:
    consts = map_consts(pokered)
    const_size = {name: (w, h) for name, w, h in consts}
    names = map_names(pokered)
    songs = map_songs(pokered)
    headers = parse_headers(pokered)
    objects = parse_objects(pokered)
    map_blocks = parse_map_blocks(pokered)
    gfx, blocks = parse_gfx_and_blocks(pokered)
    collisions = parse_collision(pokered)
    ledge_tiles = parse_ledges(pokered)
    cut_tree_blocks = parse_cut_tree_blocks(pokered)
    spinner_paths = parse_spinners(pokered)
    hidden_events = parse_hidden_events(pokered)
    gym_info = parse_gym_info(pokered)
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

    def hidden_arg(function: str, arg: str) -> str | int:
        if function == "HiddenItems":
            return runtime_item(arg)
        if arg.startswith("SPRITE_FACING_"):
            return slug(arg.removeprefix("SPRITE_FACING_"))
        try:
            return int(arg, 0)
        except ValueError:
            return slug(arg)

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
        ledges: list[list] = []
        mark_ledges = header["tileset"] == "OVERWORLD"
        cut_blocks: list[list] = []

        for by in range(height):
            for bx in range(width):
                block_id = blk[by * width + bx]
                if block_id >= block_count:
                    raise ValueError(
                        f"{name}({bx},{by}): bloco {block_id} fora do blockset "
                        f"({block_count})"
                    )
                block = block_data[block_id * 16 : (block_id + 1) * 16]
                cut_repl = None
                if mark_ledges and 0x3D in block:
                    cut_repl = cut_tree_blocks.get(block_id)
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
                        # O Red testa a colisão num único tile 8×8 (o dos pés),
                        # não nos quatro subtiles do metatile 16×16. O canto
                        # inferior esquerdo é o que reproduz o piso andável dos
                        # interiores (ex.: Centro Pokémon e Cassino).
                        blocked = ids[2] not in passable_tiles
                        collision[index] = 1 if blocked else 0
                        if cut_repl is not None and 0x3D in ids:
                            cut_blocks.append(
                                [
                                    bx * 2 + qx,
                                    by * 2 + qy,
                                    bx * 2,
                                    by * 2,
                                    cut_repl,
                                ]
                            )
                        if mark_ledges:
                            ledge = next(
                                (
                                    ledge_tiles[i]
                                    for i in ids
                                    if i in ledge_tiles
                                ),
                                None,
                            )
                            if ledge is not None:
                                ledges.append(
                                    [bx * 2 + qx, by * 2 + qy, ledge]
                                )

        map_warps[const] = objects[name]["warps"]

        maps_out[const] = {
            "name": name,
            "width": out_w,
            "height": out_h,
            "ground": ground,
            "collision": collision,
            "objects": objects[name],
            "tileset": header["tileset"],
            "tilesetKey": header["tileset"].replace("_", ""),
            "connections": header["connections"],
            "border": objects[name]["border"],
            "ledges": ledges,
            "cutBlocks": cut_blocks,
        }

    # Resolve as árvores de CORTE depois que o atlas já tem os tiles de todos
    # os mapas; assim nenhum tile novo desloca os índices existentes.
    cut_cache: dict[tuple[str, int], tuple[list[int], list[int]]] = {}
    for const, data in maps_out.items():
        data["spinners"] = spinner_paths.get(const, [])
        cut_trees: list[list] = []
        for tx, ty, bx, by, repl in data["cutBlocks"]:
            key = (data["tilesetKey"], repl)
            resolved = cut_cache.get(key)
            if resolved is None:
                tileset = tilesets[key[0]]
                block = block_cache[tileset["blocks"]][
                    repl * 16 : (repl + 1) * 16
                ]
                if len(block) < 16:
                    raise ValueError(
                        f"{data['name']}: bloco de CORTE {repl} inválido"
                    )
                passable = set(collisions.get(key[0], []))
                grounds: list[int] = []
                colls: list[int] = []
                for qy in range(2):
                    for qx in range(2):
                        ids = (
                            block[(qy * 2 + 0) * 4 + (qx * 2 + 0)],
                            block[(qy * 2 + 0) * 4 + (qx * 2 + 1)],
                            block[(qy * 2 + 1) * 4 + (qx * 2 + 0)],
                            block[(qy * 2 + 1) * 4 + (qx * 2 + 1)],
                        )
                        grounds.append(
                            atlas.index(
                                (tileset["gfx"], ids),
                                compose_quadrant(gfx_cache[tileset["gfx"]], ids),
                                None,
                            )
                        )
                        colls.append(
                            0 if ids[2] in passable else 1
                        )
                resolved = (grounds, colls)
                cut_cache[key] = resolved
            grounds, colls = resolved
            cut_trees.append([tx, ty, bx, by, *grounds, *colls])
        data["cutTrees"] = cut_trees

    # Porta motorizada do Ginásio de Vermilion: o Red troca o bloco 2×2 em
    # runtime ($24 fechado / $05 aberto). Resolve os dois blocos no atlas.
    door_cache: dict[tuple[str, int], tuple[list[int], list[int]]] = {}

    def resolve_block(key: str, block_id: int) -> tuple[list[int], list[int]]:
        cached = door_cache.get((key, block_id))
        if cached is not None:
            return cached
        tileset = tilesets[key]
        block = block_cache[tileset["blocks"]][
            block_id * 16 : (block_id + 1) * 16
        ]
        if len(block) < 16:
            raise ValueError(f"bloco {block_id} inválido em {key}")
        passable = set(collisions.get(key, []))
        grounds: list[int] = []
        colls: list[int] = []
        for qy in range(2):
            for qx in range(2):
                ids = (
                    block[(qy * 2 + 0) * 4 + (qx * 2 + 0)],
                    block[(qy * 2 + 0) * 4 + (qx * 2 + 1)],
                    block[(qy * 2 + 1) * 4 + (qx * 2 + 0)],
                    block[(qy * 2 + 1) * 4 + (qx * 2 + 1)],
                )
                grounds.append(
                    atlas.index(
                        (tileset["gfx"], ids),
                        compose_quadrant(gfx_cache[tileset["gfx"]], ids),
                        None,
                    )
                )
                colls.append(0 if ids[2] in passable else 1)
        door_cache[(key, block_id)] = (grounds, colls)
        return grounds, colls

    vermilion = maps_out.get("VERMILION_GYM")
    if vermilion is not None:
        key = vermilion["tilesetKey"]
        closed_ground, closed_collision = resolve_block(key, 0x24)
        open_ground, open_collision = resolve_block(key, 0x05)
        vermilion["door"] = [
            4,
            4,
            *closed_ground,
            *closed_collision,
            *open_ground,
            *open_collision,
        ]

    # Interruptores da Mansão Pokémon (`EVENT_MANSION_SWITCH_ON`). Cada linha é
    # (blocoX, blocoY, blocoDesligado, blocoLigado), em blocos de 16×16; as
    # coordenadas vêm dos scripts `Mansion*ReplaceSwitchDoorBlocks`.
    mansion_switch_blocks = {
        "POKEMON_MANSION_1F": [
            (12, 6, 0x0E, 0x2D),
            (8, 3, 0x2D, 0x0E),
            (10, 8, 0x2D, 0x0E),
            (13, 13, 0x2D, 0x0E),
        ],
        "POKEMON_MANSION_2F": [
            (4, 2, 0x0E, 0x5F),
            (9, 4, 0x54, 0x0E),
            (3, 11, 0x5F, 0x0E),
        ],
        "POKEMON_MANSION_3F": [
            (7, 2, 0x0E, 0x5F),
            (7, 5, 0x5F, 0x0E),
        ],
        "POKEMON_MANSION_B1F": [
            (13, 8, 0x0E, 0x2D),
            (6, 11, 0x0E, 0x5F),
            (4, 3, 0x5F, 0x0E),
            (8, 8, 0x54, 0x0E),
        ],
    }
    for const, entries in mansion_switch_blocks.items():
        mansion = maps_out.get(const)
        if mansion is None:
            continue
        key = mansion["tilesetKey"]
        rows: list[list[int]] = []
        for bx, by, off_block, on_block in entries:
            off_ground, off_collision = resolve_block(key, off_block)
            on_ground, on_collision = resolve_block(key, on_block)
            rows.append(
                [
                    bx * 2,
                    by * 2,
                    *off_ground,
                    *off_collision,
                    *on_ground,
                    *on_collision,
                ]
            )
        mansion["switchDoors"] = rows

    # Portões do quiz do Ginásio de Cinnabar (`CinnabarGymGateCoords`): cada
    # acerto destranca um bloco (`EVENT_CINNABAR_GYM_GATE0_UNLOCKED`…).
    cinnabar = maps_out.get("CINNABAR_GYM")
    if cinnabar is not None:
        key = cinnabar["tilesetKey"]
        open_ground, open_collision = resolve_block(key, 0x0E)
        gate_blocks = [
            (9, 3, 1, 0x54),
            (6, 3, 2, 0x54),
            (6, 6, 3, 0x54),
            (3, 8, 4, 0x5F),
            (2, 6, 5, 0x54),
            (2, 3, 6, 0x54),
        ]
        gates: list[list[int]] = []
        for bx, by, index, locked_block in gate_blocks:
            locked_ground, locked_collision = resolve_block(key, locked_block)
            gates.append(
                [
                    bx * 2,
                    by * 2,
                    index,
                    *locked_ground,
                    *locked_collision,
                    *open_ground,
                    *open_collision,
                ]
            )
        cinnabar["gymGates"] = gates

    # Portas do Silph Co. destrancadas com a CARD KEY (`card_key.asm`): cada
    # linha guarda [tileX, tileY, flag, *fechada, *aberta] resolvidos no atlas.
    # O bloco aberto é $0E (ou $03 no 11º andar).
    card_key_doors = {
        "SILPH_CO_2F": [
            (2, 2, 0x54, "EVENT_SILPH_CO_2_UNLOCKED_DOOR1"),
            (2, 5, 0x54, "EVENT_SILPH_CO_2_UNLOCKED_DOOR2"),
        ],
        "SILPH_CO_3F": [
            (4, 4, 0x5F, "EVENT_SILPH_CO_3_UNLOCKED_DOOR1"),
            (8, 4, 0x5F, "EVENT_SILPH_CO_3_UNLOCKED_DOOR2"),
        ],
        "SILPH_CO_4F": [
            (2, 6, 0x54, "EVENT_SILPH_CO_4_UNLOCKED_DOOR1"),
            (6, 4, 0x54, "EVENT_SILPH_CO_4_UNLOCKED_DOOR2"),
        ],
        "SILPH_CO_5F": [
            (3, 2, 0x5F, "EVENT_SILPH_CO_5_UNLOCKED_DOOR1"),
            (3, 6, 0x5F, "EVENT_SILPH_CO_5_UNLOCKED_DOOR2"),
            (7, 5, 0x5F, "EVENT_SILPH_CO_5_UNLOCKED_DOOR3"),
        ],
        "SILPH_CO_6F": [
            (2, 6, 0x5F, "EVENT_SILPH_CO_6_UNLOCKED_DOOR"),
        ],
        "SILPH_CO_7F": [
            (5, 3, 0x54, "EVENT_SILPH_CO_7_UNLOCKED_DOOR1"),
            (10, 2, 0x54, "EVENT_SILPH_CO_7_UNLOCKED_DOOR2"),
            (10, 6, 0x54, "EVENT_SILPH_CO_7_UNLOCKED_DOOR3"),
        ],
        "SILPH_CO_8F": [
            (3, 4, 0x5F, "EVENT_SILPH_CO_8_UNLOCKED_DOOR"),
        ],
        "SILPH_CO_9F": [
            (1, 4, 0x5F, "EVENT_SILPH_CO_9_UNLOCKED_DOOR1"),
            (9, 2, 0x54, "EVENT_SILPH_CO_9_UNLOCKED_DOOR2"),
            (9, 5, 0x54, "EVENT_SILPH_CO_9_UNLOCKED_DOOR3"),
            (5, 6, 0x5F, "EVENT_SILPH_CO_9_UNLOCKED_DOOR4"),
        ],
        "SILPH_CO_10F": [
            (5, 4, 0x54, "EVENT_SILPH_CO_10_UNLOCKED_DOOR"),
        ],
        "SILPH_CO_11F": [
            (3, 6, 0x20, "EVENT_SILPH_CO_11_UNLOCKED_DOOR"),
        ],
    }
    for const, entries in card_key_doors.items():
        silph = maps_out.get(const)
        if silph is None:
            continue
        key = silph["tilesetKey"]
        open_block = 0x03 if const == "SILPH_CO_11F" else 0x0E
        rows: list[list] = []
        for bx, by, closed_block, flag in entries:
            closed_ground, closed_collision = resolve_block(key, closed_block)
            open_ground, open_collision = resolve_block(key, open_block)
            rows.append(
                [
                    bx * 2,
                    by * 2,
                    flag,
                    *closed_ground,
                    *closed_collision,
                    *open_ground,
                    *open_collision,
                ]
            )
        silph["cardKeyDoors"] = rows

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
            row = {
                "x": warp["x"],
                "y": warp["y"],
                "to": dest_const,
                "toX": target["x"],
                "toY": target["y"],
            }
            # Porta do Ginásio de Cinnabar trancada sem a SECRET_KEY.
            if const == "CINNABAR_ISLAND" and dest_const == "CINNABAR_GYM":
                row["requiresItem"] = "secret_key"
                row["blockedText"] = "A porta está\ntrancada..."
            rows.append(row)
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
            warp_props = {
                "toMap": slug(warp["to"]),
                "toX": warp["toX"],
                "toY": warp["toY"],
                "toDir": "down" if tileset not in OUTDOOR_TILESETS else "up",
            }
            if warp.get("requiresItem"):
                warp_props["requiresItem"] = warp["requiresItem"]
            if warp.get("blockedText"):
                warp_props["blockedText"] = warp["blockedText"]
            out_objects.append(
                {
                    "name": f"warp_{map_slug}_{warp['x']}_{warp['y']}",
                    "type": "warp",
                    "x": warp["x"],
                    "y": warp["y"],
                    "width": 1,
                    "height": 1,
                    "properties": property_list(warp_props),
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
                                "flag": f"floor_item:{map_slug}:{ox}:{oy}",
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

        if map_slug == "pokemon_tower_7f":
            out_objects.append(
                {
                    "name": "npc_pokemon_tower_7f_10_4",
                    "type": "npc",
                    "x": 10,
                    "y": 4,
                    "width": 1,
                    "height": 1,
                    "properties": property_list(
                        {
                            "id": "pokemon_tower_7f_text_pokemontower7f_ghost",
                            "sprite": "static",
                            "role": "talk",
                            "dir": "down",
                            "movement": "STAY",
                            "range": "DOWN",
                            "originalSprite": "SPRITE_GHOST",
                            "textId": "TEXT_POKEMONTOWER7F_GHOST",
                            "staticSpecies": "marowak",
                            "staticLevel": 30,
                            "lines": [],
                            "sight": 0,
                        }
                    ),
                }
            )

        if map_slug == "pokemon_mansion_3f":
            out_objects.append(mew_event_object())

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
            "bgm": songs.get(const) or bgm_for(const, tileset),
            "battleBg": battle_bg(tileset),
            "connections": data["connections"],
            **wild_props,
        }
        hidden = [
            [
                event["x"],
                event["y"],
                event["function"],
                hidden_arg(event["function"], event["arg"]),
            ]
            for event in hidden_events.get(const, [])
            if 0 <= event["x"] < data["width"]
            and 0 <= event["y"] < data["height"]
        ]
        if data["ledges"]:
            props["ledges"] = data["ledges"]
        if data["cutTrees"]:
            props["cutTrees"] = data["cutTrees"]
        if data["spinners"]:
            props["spinners"] = data["spinners"]
        if hidden:
            props["hiddenEvents"] = hidden
        if const in gym_info:
            props["gym"] = gym_info[const]
        if "door" in data:
            props["door"] = data["door"]
        if "switchDoors" in data:
            props["switchDoors"] = data["switchDoors"]
        if "gymGates" in data:
            props["gymGates"] = data["gymGates"]
        if "cardKeyDoors" in data:
            props["cardKeyDoors"] = data["cardKeyDoors"]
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
    usage: dict[int, Counter[str]] = defaultdict(Counter)
    for const in ordered:
        data = maps_out[const]
        palette = palette_for(data["tileset"])
        key = next(k for k, v in PALETTES.items() if v == palette)
        for index in data["ground"]:
            if index >= 0:
                usage[index][key] += 1
    columns = ATLAS_COLUMNS
    rows = max(1, math.ceil(len(images) / columns))
    sheet = Image.new("RGBA", (columns * TILE, rows * TILE), (0, 0, 0, 0))
    keys = atlas.keys
    class_by_index: dict[int, str] = {}
    for i, pixels in enumerate(images):
        tileset_key = (
            usage[i].most_common(1)[0][0] if usage[i] else DEFAULT_PALETTE
        )
        rgb, cls = colorize_pixels(i, keys[i], pixels, tileset_key)
        class_by_index[i] = cls
        tile = Image.new("RGBA", (TILE, TILE))
        tile.putdata([(*c, 255) for c in rgb])
        sheet.paste(tile, ((i % columns) * TILE, (i // columns) * TILE))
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
        "classes": {
            cls: sum(1 for v in class_by_index.values() if v == cls)
            for cls in sorted(set(class_by_index.values()))
        },
        "tileClasses": [class_by_index.get(i, "") for i in range(len(images))],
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
    atlas_meta = {
        "images": images,
        "keys": keys,
        "classByIndex": class_by_index,
        "columns": columns,
        "tileSize": TILE,
        "count": len(images),
        "usage": {str(k): dict(v) for k, v in usage.items()},
    }
    return rendered, extra, atlas_meta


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

    rendered, extra, _ = build(args.pokered, args.ptbr)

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
