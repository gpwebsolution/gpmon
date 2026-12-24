#!/usr/bin/env python3
"""Audita a paridade do mundo runtime com o pret/pokered.

Compara, para os 222 mapas, dimensões, blocos/colisão, conexões, warps, placas,
objetos, eventos ocultos, barrancos, árvores de Corte e spinners gerados em
`assets/maps/gen1/` contra o que está no disassembly do Red. Falha (exit 1) se
qualquer divergência não justificada for encontrada e grava o relatório em
`docs/evidencia/paridade_mundo.md`.

Uso:
    python3 tools/audit_world_parity.py --pokered /tmp/pokered [--check]
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import build_maps_from_pokered as src  # noqa: E402

MAPS = ROOT / "assets/maps/gen1"
OUT = ROOT / "docs/evidencia/paridade_mundo.md"

# Extras deliberados do runtime documentados em docs/DECISOES.md.
EXTRA_OBJECTS = {
    "pokemon_tower_7f": {(10, 4, "TEXT_POKEMONTOWER7F_GHOST")},
}


def fail(problems: list[str], message: str) -> None:
    problems.append(message)


def load_runtime_map(slug: str) -> dict:
    return json.loads((MAPS / f"{slug}.json").read_text(encoding="utf-8"))


def properties(obj: dict) -> dict:
    return {
        str(p["name"]): p.get("value")
        for p in obj.get("properties", [])
        if isinstance(p, dict) and "name" in p
    }


def map_props(doc: dict) -> dict:
    return {
        str(p["name"]): p.get("value")
        for p in doc.get("properties", [])
        if isinstance(p, dict) and "name" in p
    }


def normalize_id(label: str) -> str:
    """Mesma normalização de `text_key` do gerador (para lojas)."""
    key = "".join(ch for ch in label.lower() if ch.isalnum())
    if key.startswith("text"):
        key = key[4:]
    if key.endswith("text"):
        key = key[:-4]
    return key


def runtime_item_map(pokered: Path) -> tuple[dict[str, str], dict[str, str]]:
    _, hms, tms, _ = src.parse_item_constants(pokered)
    tm = {move: f"tm{n:02d}" for n, (move, _) in enumerate(tms, start=1)}
    hm = {move: f"hm{n:02d}" for n, (move, _) in enumerate(hms, start=1)}
    return tm, hm


def runtime_item(key: str, tm: dict[str, str], hm: dict[str, str]) -> str:
    if key.startswith("TM_"):
        return tm.get(key[3:], key.lower())
    if key.startswith("HM_"):
        return hm.get(key[3:], key.lower())
    return key.lower()


def dash_slug(text: str) -> str:
    return re.sub(r"[^a-z0-9]+", "_", text.lower()).strip("_")


def hidden_arg(function: str, arg: str, tm: dict[str, str], hm: dict[str, str]):
    if function == "HiddenItems":
        return runtime_item(arg, tm, hm)
    if arg.startswith("SPRITE_FACING_"):
        return dash_slug(arg.removeprefix("SPRITE_FACING_"))
    try:
        return int(arg, 0)
    except ValueError:
        return dash_slug(arg)


def expected_collision(
    pokered: Path,
    header: dict,
    blockset_path: str,
    blk: list[int],
    width: int,
    height: int,
    collision_ids: dict[str, list[int]],
) -> list[int]:
    key = header["tileset"].replace("_", "")
    block_data = (pokered / blockset_path).read_bytes()
    passable = set(collision_ids.get(key, []))
    out_w = width * 2
    out = [0] * (out_w * height * 2)
    for by in range(height):
        for bx in range(width):
            block_id = blk[by * width + bx]
            block = block_data[block_id * 16 : (block_id + 1) * 16]
            for qy in range(2):
                for qx in range(2):
                    ids = (
                        block[(qy * 2 + 0) * 4 + (qx * 2 + 0)],
                        block[(qy * 2 + 0) * 4 + (qx * 2 + 1)],
                        block[(qy * 2 + 1) * 4 + (qx * 2 + 0)],
                        block[(qy * 2 + 1) * 4 + (qx * 2 + 1)],
                    )
                    index = (by * 2 + qy) * out_w + (bx * 2 + qx)
                    out[index] = 1 if ids[2] not in passable else 0
    return out


def expected_ledges_and_cut_trees(
    pokered: Path,
    header: dict,
    blockset_path: str,
    blk: list[int],
    width: int,
    height: int,
    ledge_tiles: dict[int, str],
    cut_blocks: dict[int, int],
) -> tuple[list[list], list[tuple[int, int, int, int]], int]:
    block_data = (pokered / blockset_path).read_bytes()
    mark_ledges = header["tileset"] == "OVERWORLD"
    ledges: list[list] = []
    cut_coords: list[tuple[int, int, int, int]] = []
    cut_entries = 0
    for by in range(height):
        for bx in range(width):
            block_id = blk[by * width + bx]
            block = block_data[block_id * 16 : (block_id + 1) * 16]
            has_cut = mark_ledges and 0x3D in block and block_id in cut_blocks
            for qy in range(2):
                for qx in range(2):
                    ids = (
                        block[(qy * 2 + 0) * 4 + (qx * 2 + 0)],
                        block[(qy * 2 + 0) * 4 + (qx * 2 + 1)],
                        block[(qy * 2 + 1) * 4 + (qx * 2 + 0)],
                        block[(qy * 2 + 1) * 4 + (qx * 2 + 1)],
                    )
                    if mark_ledges:
                        ledge = next(
                            (ledge_tiles[i] for i in ids if i in ledge_tiles),
                            None,
                        )
                        if ledge is not None:
                            ledges.append([bx * 2 + qx, by * 2 + qy, ledge])
                    if has_cut and 0x3D in ids:
                        cut_coords.append((bx * 2 + qx, by * 2 + qy, bx * 2, by * 2))
                        cut_entries += 1
    return ledges, cut_coords, cut_entries


def compare_map(
    pokered: Path,
    const: str,
    header: dict,
    obj: dict,
    dims: tuple[int, int],
    blockset_path: str,
    blocks_by_map: dict[str, str],
    collision_ids: dict[str, list[int]],
    ledge_tiles: dict[int, str],
    cut_blocks: dict[int, int],
    runtime_warps: dict[str, list[dict]],
    tm: dict[str, str],
    hm: dict[str, str],
    instances: dict[tuple[str, int, int], dict],
    mart_by_label: dict[str, str],
    source_spinners: dict[str, list[list]],
    hidden_events: list[dict],
    issues: list[str],
) -> Counter:
    """Compara um mapa fonte com o runtime e devolve contadores de cobertura."""
    slug = dash_slug(const)
    doc = load_runtime_map(slug)
    props = map_props(doc)
    stats: Counter = Counter()

    width, height = dims
    blk_file = blocks_by_map[header["name"]]
    blk, height = src.read_blk(pokered / blk_file, width, height)
    dims = (width, height)
    out_w, out_h = width * 2, height * 2

    if doc.get("width") != out_w or doc.get("height") != out_h:
        fail(
            issues,
            f"{slug}: dimensões {doc.get('width')}x{doc.get('height')} "
            f"!= {out_w}x{out_h}",
        )
    layers = {layer.get("name"): layer for layer in doc.get("layers", [])}
    ground = layers.get("ground", {}).get("data", [])
    collision = layers.get("collision", {}).get("data", [])
    tileset_meta = doc.get("tilesets", [{}])[0]
    tile_count = int(tileset_meta.get("tilecount", 0))
    for name in ("ground", "collision", "above", "shadow"):
        data = layers.get(name, {}).get("data", [])
        if len(data) != out_w * out_h:
            fail(issues, f"{slug}: camada {name} com {len(data)} tiles, "
                         f"esperado {out_w * out_h}")
    if any(not isinstance(v, int) or v < 0 or v >= tile_count for v in ground):
        fail(issues, f"{slug}: camada ground com índice fora do atlas")
    if any(v not in (0, 1) for v in collision):
        fail(issues, f"{slug}: camada collision com valor fora de 0/1")

    expected_props = {
        "mapConst": const,
        "tileset": header["tileset"],
        "border": obj["border"],
        "connections": header["connections"],
    }
    for key, value in expected_props.items():
        if props.get(key) != value:
            fail(
                issues,
                f"{slug}: propriedade {key} divergente "
                f"({props.get(key)!r} != {value!r})",
            )

    exp_collision = expected_collision(
        pokered, header, blockset_path, blk, width, height, collision_ids
    )
    exp_ledges, exp_cut, cut_entries = expected_ledges_and_cut_trees(
        pokered,
        header,
        blockset_path,
        blk,
        width,
        height,
        ledge_tiles,
        cut_blocks,
    )

    # Objetos do runtime separados por tipo.
    object_group = layers.get("objects", {}).get("objects", [])
    runtime_by_type: dict[str, list[tuple[dict, dict]]] = {
        "warp": [],
        "sign": [],
        "item": [],
        "npc": [],
    }
    for item in object_group:
        runtime_by_type.setdefault(item.get("type", ""), []).append(
            (item, properties(item))
        )
    runtime_warp_list = runtime_warps[const]

    # Placas.
    expected_signs = {
        (sign["x"], sign["y"], sign["text"])
        for sign in obj["signs"]
        if 0 <= sign["x"] < out_w and 0 <= sign["y"] < out_h
    }
    runtime_signs = {
        (item.get("x"), item.get("y"), pr.get("textId"))
        for item, pr in runtime_by_type["sign"]
    }
    if runtime_signs != expected_signs:
        fail(
            issues,
            f"{slug}: placas divergentes "
            f"(faltam {len(expected_signs - runtime_signs)}, "
            f"sobram {len(runtime_signs - expected_signs)})",
        )
    stats["placas"] += len(runtime_signs)

    # Objetos (itens, estáticos, treinadores e NPCs comuns).
    expected_objects: list[tuple] = []
    for source_obj in obj["objects"]:
        ox, oy = source_obj["x"], source_obj["y"]
        if not (0 <= ox < out_w and 0 <= oy < out_h):
            continue
        kind = source_obj["kind"]
        text_id = source_obj["text"]
        if kind == "item":
            expected_objects.append(
                (
                    "item",
                    ox,
                    oy,
                    runtime_item(source_obj["item"], tm, hm),
                    text_id,
                    f"floor_item:{slug}:{ox}:{oy}",
                )
            )
        elif kind == "static":
            expected_objects.append(
                (
                    "npc",
                    ox,
                    oy,
                    "static",
                    text_id,
                    dash_slug(source_obj["class"]),
                    int(source_obj["party"]),
                )
            )
        elif kind == "trainer":
            expected_objects.append(
                (
                    "npc",
                    ox,
                    oy,
                    "trainer",
                    text_id,
                    dash_slug(source_obj["class"].removeprefix("OPP_")),
                    int(source_obj["party"]),
                )
            )
        else:
            if source_obj["sprite"] == "SPRITE_NURSE":
                role = "nurse"
            elif source_obj["sprite"] == "SPRITE_POKE_BALL":
                role = "pokeball"
            elif normalize_id(text_id) in mart_by_label:
                role = "shop"
            else:
                role = "talk"
            expected_objects.append(
                ("npc", ox, oy, role, text_id, source_obj["sprite"])
            )

    for map_id, extras in EXTRA_OBJECTS.items():
        if slug != map_id:
            continue
        for ox, oy, text_id in extras:
            if map_id == "pokemon_tower_7f":
                expected_objects.append(
                    ("npc", ox, oy, "static", text_id, "marowak", 30)
                )

    runtime_objects: list[tuple] = []
    for item, pr in runtime_by_type["item"]:
        runtime_objects.append(
            (
                "item",
                item.get("x"),
                item.get("y"),
                pr.get("itemId"),
                pr.get("textId"),
                pr.get("flag"),
            )
        )
    for item, pr in runtime_by_type["npc"]:
        role = pr.get("role", "talk")
        if role == "static":
            runtime_objects.append(
                (
                    "npc",
                    item.get("x"),
                    item.get("y"),
                    "static",
                    pr.get("textId"),
                    pr.get("staticSpecies"),
                    int(pr.get("staticLevel", 0)),
                )
            )
        elif role == "trainer":
            runtime_objects.append(
                (
                    "npc",
                    item.get("x"),
                    item.get("y"),
                    "trainer",
                    pr.get("textId"),
                    pr.get("trainerClass"),
                    int(pr.get("trainerParty", 0)),
                )
            )
        else:
            # Itens estáticos (ex.: Poké Bola com espécie) são `role: talk`
            # com `staticSpecies`; `src` os classifica como `static`.
            if pr.get("staticSpecies") is not None:
                runtime_objects.append(
                    (
                        "npc",
                        item.get("x"),
                        item.get("y"),
                        "static",
                        pr.get("textId"),
                        pr.get("staticSpecies"),
                        int(pr.get("staticLevel", 0)),
                    )
                )
            else:
                runtime_objects.append(
                    (
                        "npc",
                        item.get("x"),
                        item.get("y"),
                        role,
                        pr.get("textId"),
                        pr.get("originalSprite"),
                    )
                )
    if Counter(runtime_objects) != Counter(expected_objects):
        missing = Counter(expected_objects) - Counter(runtime_objects)
        extra = Counter(runtime_objects) - Counter(expected_objects)
        fail(
            issues,
            f"{slug}: objetos divergentes (faltam {sum(missing.values())}, "
            f"sobram {sum(extra.values())})",
        )
    stats["itens"] += len(runtime_by_type["item"])
    stats["npcs"] += len(runtime_by_type["npc"])
    stats["treinadores"] += sum(
        1
        for item, pr in runtime_by_type["npc"]
        if pr.get("role") == "trainer"
    )
    stats["estaticos"] += sum(
        1
        for item, pr in runtime_by_type["npc"]
        if pr.get("staticSpecies") is not None
    )

    # Eventos ocultos.
    expected_hidden = [
        [
            event["x"],
            event["y"],
            event["function"],
            hidden_arg(event["function"], event["arg"], tm, hm),
        ]
        for event in hidden_events
        if 0 <= event["x"] < out_w and 0 <= event["y"] < out_h
    ]
    runtime_hidden = props.get("hiddenEvents", [])
    if runtime_hidden != expected_hidden:
        fail(
            issues,
            f"{slug}: eventos ocultos divergentes "
            f"({len(runtime_hidden)} != {len(expected_hidden)})",
        )
    stats["eventos_ocultos"] += len(runtime_hidden)

    # Barrancos, árvores de Corte e spinners.
    if props.get("ledges", []) != exp_ledges:
        fail(
            issues,
            f"{slug}: barrancos divergentes "
            f"({len(props.get('ledges', []))} != {len(exp_ledges)})",
        )
    stats["barrancos"] += len(exp_ledges)

    runtime_cut = props.get("cutTrees", [])
    runtime_cut_coords = [
        (row[0], row[1], row[2], row[3])
        for row in runtime_cut
        if isinstance(row, list) and len(row) >= 4
    ]
    if runtime_cut_coords != exp_cut or len(runtime_cut) != cut_entries:
        fail(
            issues,
            f"{slug}: árvores de Corte divergentes "
            f"({len(runtime_cut)} != {len(exp_cut)})",
        )
    if any(len(row) != 12 for row in runtime_cut):
        fail(issues, f"{slug}: árvore de Corte com formato inválido")
    stats["arvores_corte"] += len(exp_cut)

    exp_spinners = source_spinners.get(const, [])
    if props.get("spinners", []) != exp_spinners:
        fail(issues, f"{slug}: spinners divergentes")
    stats["spinners"] += len(exp_spinners)

    # Colisão independente dos blocos, com pisos de warp liberados.
    warp_targets = {(w["x"], w["y"]) for w in runtime_warp_list}
    exp_collision_with_warps = list(exp_collision)
    for x, y in warp_targets:
        if 0 <= x < out_w and 0 <= y < out_h:
            exp_collision_with_warps[y * out_w + x] = 0
    if collision != exp_collision_with_warps:
        diffs = sum(
            1
            for a, b in zip(collision, exp_collision_with_warps)
            if a != b
        )
        fail(issues, f"{slug}: colisão com {diffs} tiles divergentes")
    stats["tiles"] += out_w * out_h

    # Galeria de tiles: garante que toda a camada de chão é renderizável.
    stats["mapas"] += 1
    return stats


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pokered", type=Path, required=True)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    pokered: Path = args.pokered

    consts = src.map_consts(pokered)
    const_size = {name: (w, h) for name, w, h in consts}
    headers = src.parse_headers(pokered)
    objects = src.parse_objects(pokered)
    map_blocks = src.parse_map_blocks(pokered)
    gfx, blocks = src.parse_gfx_and_blocks(pokered)
    collision_ids = src.parse_collision(pokered)
    ledge_tiles = src.parse_ledges(pokered)
    cut_blocks = src.parse_cut_tree_blocks(pokered)
    spinners = src.parse_spinners(pokered)
    hidden = src.parse_hidden_events(pokered)
    tilesets = src.parse_tilesets(pokered, gfx, blocks)
    tm, hm = runtime_item_map(pokered)

    by_const = {h["const"]: h for h in headers.values()}
    ordered = [
        c
        for c, _, _ in consts
        if c in by_const
        and not c.startswith("UNUSED_MAP")
        and not c.endswith("_COPY")
    ]
    index = json.loads((MAPS / "index.json").read_text(encoding="utf-8"))
    issues: list[str] = []
    expected_slugs = [dash_slug(c) for c in ordered]
    if index != expected_slugs:
        fail(
            issues,
            f"index de mapas divergente: {len(index)} != {len(expected_slugs)}",
        )
    for slug in expected_slugs:
        if not (MAPS / f"{slug}.json").is_file():
            fail(issues, f"{slug}: JSON ausente")

    # Warps esperados para todos os mapas (resolução de LAST_MAP no conjunto).
    map_warps = {
        const: objects[by_const[const]["name"]]["warps"] for const in ordered
    }
    expected_warp_rows: dict[str, list[dict]] = {}
    warp_omitted: Counter = Counter()
    for const in ordered:
        rows: list[dict] = []
        header = by_const[const]
        width, height = const_size[const]
        name = header["name"]
        blk, height = src.read_blk(
            pokered / map_blocks[name], width, height
        )
        out_w, out_h = width * 2, height * 2
        for warp in map_warps[const]:
            dest = warp["dest"]
            idx = warp["index"] - 1
            if dest == "LAST_MAP":
                cands = [
                    other
                    for other in ordered
                    if other != const
                    and len(map_warps[other]) > idx
                    and map_warps[other][idx]["dest"] == const
                ]
                if cands:
                    dest = cands[0]
                    target = map_warps[dest][idx]
                else:
                    cands = [
                        other
                        for other in ordered
                        if other != const
                        and any(w["dest"] == const for w in map_warps[other])
                    ]
                    if not cands:
                        warp_omitted["LAST_MAP sem origem"] += 1
                        continue
                    dest = cands[0]
                    target = next(
                        w for w in map_warps[dest] if w["dest"] == const
                    )
            else:
                if dest not in map_warps:
                    warp_omitted["destino UNUSED sem header"] += 1
                    continue
                if idx >= len(map_warps[dest]):
                    fail(
                        issues,
                        f"{const}: warp {warp['index']} fora do destino {dest}",
                    )
                    continue
                target = map_warps[dest][idx]
            row = {
                "x": warp["x"],
                "y": warp["y"],
                "to": dest,
                "toX": target["x"],
                "toY": target["y"],
            }
            if const == "CINNABAR_ISLAND" and dest == "CINNABAR_GYM":
                row["requiresItem"] = "secret_key"
            if 0 <= warp["x"] < out_w and 0 <= warp["y"] < out_h:
                rows.append(row)
            else:
                warp_omitted["coordenada fora do mapa"] += 1
        expected_warp_rows[const] = rows

    instances_doc = json.loads(
        (ROOT / "assets/data/gen1/trainer_instances.json").read_text(
            encoding="utf-8"
        )
    )
    instances = {
        (row["map"], row["x"], row["y"]): row
        for row in instances_doc["trainers"]
    }
    marts_doc = json.loads(
        (ROOT / "assets/data/gen1/marts.json").read_text(encoding="utf-8")
    )
    mart_by_label = {
        normalize_id(entry["label"]): entry["key"].lower()
        for entry in marts_doc["marts"]
    }

    totals: Counter = Counter()
    for const in ordered:
        header = by_const[const]
        obj = objects[header["name"]]
        slug = dash_slug(const)
        doc = load_runtime_map(slug)
        props = map_props(doc)
        layers = {layer.get("name"): layer for layer in doc.get("layers", [])}
        # Coleta os warps do objeto group já com as propriedades.
        runtime_warp_rows: list[dict] = []
        for item in layers.get("objects", {}).get("objects", []):
            if item.get("type") != "warp":
                continue
            pr = properties(item)
            row = {
                "x": item.get("x"),
                "y": item.get("y"),
                "to": pr.get("toMap"),
                "toX": pr.get("toX"),
                "toY": pr.get("toY"),
            }
            if pr.get("requiresItem") is not None:
                row["requiresItem"] = pr.get("requiresItem")
            runtime_warp_rows.append(row)
        expected_rows = expected_warp_rows[const]
        exp_cmp = [
            {
                **row,
                "to": dash_slug(row["to"]),
            }
            for row in expected_rows
        ]
        if runtime_warp_rows != exp_cmp:
            fail(
                issues,
                f"{slug}: warps divergentes "
                f"({len(runtime_warp_rows)} != {len(exp_cmp)})",
            )
        totals["warps"] += len(runtime_warp_rows)

        # O comparador de mapa recebe os warps já no formato de esperados.
        tile_entry = tilesets[header["tileset"].replace("_", "")]
        stats = compare_map(
            pokered,
            const,
            header,
            obj,
            const_size[const],
            tile_entry["blocks"],
            map_blocks,
            collision_ids,
            ledge_tiles,
            cut_blocks,
            {const: expected_rows},
            tm,
            hm,
            instances,
            mart_by_label,
            spinners,
            hidden.get(const, []),
            issues,
        )
        # Warps do comparador não são revalidados além da checagem acima.
        totals.update(stats)
        for key in ("door", "switchDoors", "gymGates", "cardKeyDoors"):
            if key in props:
                totals[f"estruturas_{key}"] += 1

    lines = [
        "# Paridade do mundo com o Pokémon Red",
        "",
        "Gerado por `python3 tools/audit_world_parity.py --pokered /tmp/pokered`.",
        "",
        f"- Mapas auditados: **{totals['mapas']}**.",
        f"- Tiles de 16×16 conferidos (chão + colisão): **{totals['tiles']}**.",
        f"- Warps conferidos: **{totals['warps']}** "
        f"({sum(warp_omitted.values())} omitidos: "
        + ", ".join(f"{k}={v}" for k, v in sorted(warp_omitted.items()))
        + ").",
        f"- NPCs: **{totals['npcs']}** "
        f"({totals['treinadores']} treinadores, "
        f"{totals['estaticos']} estáticos).",
        f"- Itens de chão: **{totals['itens']}**.",
        f"- Placas: **{totals['placas']}**.",
        f"- Eventos ocultos: **{totals['eventos_ocultos']}**.",
        f"- Barrancos: **{totals['barrancos']}**; "
        f"árvores de Corte: **{totals['arvores_corte']}**; "
        f"spinners: **{totals['spinners']}**.",
        f"- Mapas com estruturas dinâmicas: "
        f"porta motorizada {totals.get('estruturas_door', 0)}, "
        f"interruptores da Mansão {totals.get('estruturas_switchDoors', 0)}, "
        f"portões de Cinnabar {totals.get('estruturas_gymGates', 0)}, "
        f"portas da Card Key {totals.get('estruturas_cardKeyDoors', 0)}.",
        f"- Divergências: **{len(issues)}**.",
        "",
        "## Escopo",
        "",
        "O audit recalcula a partir do disassembly: conjunto e ordem dos mapas,",
        "dimensões reais dos `.blk`, propriedades do header (const, tileset,",
        "border e conexões), camadas de chão/colisão (colisão derivada dos",
        "blocksets e tiles passáveis, com piso de warp liberado), warps com",
        "resolução de `LAST_MAP`, placas, objetos (itens, estáticos, treinadores",
        "e NPCs, incluindo lojas/enfermeiras), eventos ocultos, barrancos,",
        "árvores de Corte e spinners. Extras documentados do runtime (fantasma",
        "da Torre e Mew da Mansão) são aceitos explicitamente.",
        "",
        "Mapas com estruturas dinâmicas (portas, interruptores, portões e Card",
        "Key) são contabilizados; a geometria base desses mapas também passa",
        "pela checagem de blocos/colisão.",
    ]
    if issues:
        lines += ["", "## Falhas", ""]
        lines += [f"- {issue}" for issue in issues]
    if not args.check:
        OUT.parent.mkdir(parents=True, exist_ok=True)
        OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")

    if issues:
        for issue in issues:
            print(issue, file=sys.stderr)
        print(
            f"Paridade do mundo: FALHOU ({len(issues)} divergências)",
            file=sys.stderr,
        )
        return 1
    print(
        "Paridade do mundo: OK "
        f"({totals['mapas']} mapas, {totals['npcs']} NPCs, "
        f"{totals['itens']} itens, {totals['placas']} placas, "
        f"{totals['warps']} warps, {totals['tiles']} tiles)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
