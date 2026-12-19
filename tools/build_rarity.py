#!/usr/bin/env python3
"""Gera o mapa de raridade e fontes de obtenção das 151 espécies da Gen 1.

A raridade vem das fontes reais do runtime:

* chance condicional de encontro selvagem: para cada tabela e método, os
  pesos dos slots da mesma espécie são **somados** e divididos por 256
  (`data/wild/probabilities.asm`); a maior chance entre as tabelas vale;
* pesca: Old Rod é 100%; Good/Super Rod sorteiam `1/(4+B)` por slot de um
  grupo de `B` slots (repetições da mesma espécie somam);
* sem selvagem/pesca: inicial, estático, presente, troca, prêmio ou evento
  direto tornam a espécie rara; lendários explícitos são `legendary`;
* apenas evolução: herda a raridade mais alta entre as pré-evoluções;
* selvagem/pesca: `rare` abaixo de 5%, `uncommon` de 5% a menos de 10%,
  `common` a partir de 10%.

O JSON também traz todas as fontes de obtenção (`sources`) para o
"ONDE ENCONTRAR" do GPDex, incluindo estáticos, presentes, trocas, prêmios,
eventos e evoluções.

Uso:
    python3 tools/build_rarity.py
    python3 tools/build_rarity.py --check
    python3 tools/build_rarity.py --pokered /tmp/pokered
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "assets" / "data" / "gen1"
MAPS = ROOT / "assets" / "maps" / "gen1"
SCRIPTS = ROOT / "assets" / "scripts" / "gen1"
OUT = DATA / "rarity.json"

GEN1_SLOT_WEIGHTS = [51, 51, 39, 25, 25, 25, 13, 13, 11, 3]
LEGENDARIES = ["articuno", "zapdos", "moltres", "mewtwo", "mew"]
RARE_BELOW = 0.05
UNCOMMON_BELOW = 0.10
RARITY_RANK = {"common": 0, "uncommon": 1, "rare": 2, "legendary": 3}


def read_json(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


def walk_objects(node):
    if isinstance(node, dict):
        if node.get("type") == "objectgroup":
            yield node
        for value in node.values():
            yield from walk_objects(value)
    elif isinstance(node, list):
        for value in node:
            yield from walk_objects(value)


def walk_commands(node):
    if isinstance(node, dict):
        if "cmd" in node:
            yield node
        for value in node.values():
            yield from walk_commands(value)
    elif isinstance(node, list):
        for value in node:
            yield from walk_commands(value)


def object_properties(obj: dict) -> dict:
    props = {}
    for prop in obj.get("properties") or []:
        if isinstance(prop, dict) and isinstance(prop.get("name"), str):
            props[prop["name"]] = prop.get("value")
    return props


def map_objects() -> list[tuple[str, dict]]:
    out: list[tuple[str, dict]] = []
    for path in sorted(MAPS.glob("*.json")):
        doc = read_json(path)
        if not isinstance(doc, dict):
            continue
        for layer in walk_objects(doc):
            for obj in layer.get("objects", []):
                if isinstance(obj, dict):
                    out.append((path.stem, object_properties(obj)))
    return out


def build_sources(use_pokered: Path | None) -> list[dict]:
    species_doc = read_json(DATA / "species.json")
    species = species_doc["species"]
    slug_by_dex = {entry["dexNumber"]: entry["slug"] for entry in species}
    slugs = [entry["slug"] for entry in species]
    species_by_slug = {entry["slug"]: entry for entry in species}

    # Slug -> set of serialized source entries (chave estável).
    raw_sources: dict[str, list[dict]] = {slug: [] for slug in slugs}
    seen: dict[str, set[str]] = {slug: set() for slug in slugs}

    def add_source(slug: str, source: dict) -> None:
        if slug not in raw_sources:
            return
        key = json.dumps(source, ensure_ascii=False, sort_keys=True)
        if key in seen[slug]:
            return
        seen[slug].add(key)
        raw_sources[slug].append(source)

    # Slots e chances condicionais.
    max_chance: dict[str, float] = {}
    has_encounter: set[str] = set()

    def note_chance(slug: str, chance: float) -> None:
        has_encounter.add(slug)
        max_chance[slug] = max(max_chance.get(slug, 0.0), chance)

    wild_docs = []
    for version in ("red", "blue"):
        path = DATA / f"wild_{version}.json"
        if path.exists():
            wild_docs.append((version, read_json(path)))
    if not wild_docs and (DATA / "wild.json").exists():
        wild_docs.append(("red", read_json(DATA / "wild.json")))

    for _version, doc in wild_docs:
        for area in doc.get("maps", []):
            key = str(area.get("key", ""))
            map_id = key.lower()
            for method in ("grass", "water"):
                table = area.get(method)
                if not isinstance(table, dict) or table.get("rate", 0) <= 0:
                    continue
                slots = table.get("slots") or []
                if len(slots) != len(GEN1_SLOT_WEIGHTS):
                    raise SystemExit(
                        f"wild_{_version}.json[{key}].{method}: "
                        f"{len(slots)} slots, esperado {len(GEN1_SLOT_WEIGHTS)}"
                    )
                totals: dict[str, int] = {}
                for index, slot in enumerate(slots):
                    slug = slug_by_dex.get(slot.get("species"))
                    if slug is None:
                        continue
                    totals[slug] = totals.get(slug, 0) + GEN1_SLOT_WEIGHTS[index]
                for slug, weight in sorted(totals.items()):
                    note_chance(slug, weight / 256.0)
                    add_source(
                        slug,
                        {"kind": "wild", "method": method, "mapId": map_id},
                    )

    # Pesca: Old Rod determinístico; Good/Super usam 1/(4+B) por slot.
    fishing_path = DATA / "fishing.json"
    if fishing_path.exists():
        fishing = read_json(fishing_path)
        rods = fishing.get("rods", fishing)
        old = rods.get("old_rod", {})
        for slot in old.get("slots", []):
            slug = slug_by_dex.get(slot.get("species"))
            if not slug:
                continue
            note_chance(slug, 1.0)
            add_source(
                slug,
                {
                    "kind": "fishing",
                    "method": "old_rod",
                    "level": slot.get("level"),
                },
            )
        good = rods.get("good_rod", {})
        good_slots = good.get("slots", [])
        good_totals: dict[str, int] = {}
        for slot in good_slots:
            slug = slug_by_dex.get(slot.get("species"))
            if slug:
                good_totals[slug] = good_totals.get(slug, 0) + 1
        for slug, count in sorted(good_totals.items()):
            note_chance(slug, count / (4 + len(good_slots)))
            level = next(
                (
                    s.get("level")
                    for s in good_slots
                    if slug_by_dex.get(s.get("species")) == slug
                ),
                None,
            )
            add_source(
                slug,
                {
                    "kind": "fishing",
                    "method": "good_rod",
                    "level": level,
                },
            )
        super_rod = rods.get("super_rod", {})
        groups = super_rod.get("groups", {})
        rod_maps = super_rod.get("maps", {})
        map_groups: dict[int, list[str]] = {}
        for map_id, group in rod_maps.items():
            try:
                map_groups.setdefault(int(group), []).append(str(map_id).lower())
            except (TypeError, ValueError):
                continue
        for group_key, slots in groups.items():
            totals: dict[str, int] = {}
            levels: dict[str, object] = {}
            for slot in slots:
                slug = slug_by_dex.get(slot.get("species"))
                if slug:
                    totals[slug] = totals.get(slug, 0) + 1
                    levels.setdefault(slug, slot.get("level"))
            for slug, count in sorted(totals.items()):
                note_chance(slug, count / (4 + len(slots)))
                maps_for_group = sorted(map_groups.get(int(group_key), []))
                if maps_for_group:
                    for map_id in maps_for_group:
                        add_source(
                            slug,
                            {
                                "kind": "fishing",
                                "method": "super_rod",
                                "mapId": map_id,
                                "level": levels[slug],
                            },
                        )
                else:
                    add_source(
                        slug,
                        {
                            "kind": "fishing",
                            "method": "super_rod",
                            "level": levels[slug],
                        },
                    )

    # Mapas: estáticos, Snorlax e índice textId -> mapa (para scripts/trocas).
    map_by_path = {}
    text_to_maps: dict[str, list[str]] = {}
    objects = map_objects()
    for map_id, props in objects:
        text_id = props.get("textId")
        if isinstance(text_id, str) and text_id:
            maps_for_text = text_to_maps.setdefault(text_id, [])
            if map_id not in maps_for_text:
                maps_for_text.append(map_id)
        map_by_path[map_id] = props

    for map_id, props in objects:
        static_species = props.get("staticSpecies")
        if isinstance(static_species, str) and static_species:
            level = props.get("staticLevel")
            is_postgame = props.get("postgameOnly") is True
            source = {
                "kind": "event" if is_postgame else "static",
                "mapId": map_id,
            }
            if isinstance(level, (int, float)):
                source["level"] = int(level)
            if is_postgame:
                source["postgame"] = True
            event_flag = props.get("eventFlag")
            if isinstance(event_flag, str) and event_flag:
                source["eventFlag"] = event_flag
            add_source(str(static_species).lower(), source)
        if props.get("originalSprite") == "SPRITE_SNORLAX":
            add_source(
                "snorlax",
                {
                    "kind": "static",
                    "mapId": map_id,
                    "level": 30,
                    "note": "poke_flute",
                },
            )

    def maps_for_text_ids(text_ids) -> list[str]:
        found: list[str] = []
        for text_id in text_ids:
            for map_id in text_to_maps.get(text_id, []):
                if map_id not in found:
                    found.append(map_id)
        return sorted(found)

    # Presentes dos scripts.
    bindings_path = DATA / "script_bindings.json"
    bindings = (
        read_json(bindings_path).get("bindings", {})
        if bindings_path.exists()
        else {}
    )
    scripts_for_text: dict[str, list[str]] = {}
    for text_id, script in bindings.items():
        scripts_for_text.setdefault(str(script), []).append(str(text_id))
    for path in sorted(SCRIPTS.glob("*.json")):
        doc = read_json(path)
        if not isinstance(doc, dict):
            continue
        script_id = doc.get("id") or path.stem
        text_ids = scripts_for_text.get(script_id, [])
        gift_maps = maps_for_text_ids(text_ids)
        gifts = []
        for cmd in walk_commands(doc):
            if cmd.get("cmd") != "giveCreature":
                continue
            slug = cmd.get("species")
            if not isinstance(slug, str) or slug.lower() not in raw_sources:
                continue
            gifts.append((slug.lower(), cmd.get("level")))
        for slug, level in gifts:
            if not gift_maps:
                source = {"kind": "gift"}
                if isinstance(level, (int, float)):
                    source["level"] = int(level)
                add_source(slug, source)
                continue
            for map_id in gift_maps:
                source = {"kind": "gift", "mapId": map_id}
                if isinstance(level, (int, float)):
                    source["level"] = int(level)
                add_source(slug, source)

    # Trocas de NPC.
    trades = read_json(DATA / "trades.json").get("trades", [])
    for trade in trades:
        slug = str(trade.get("receiveSpecies", "")).lower()
        if slug not in raw_sources:
            continue
        source = {"kind": "trade", "tradeId": trade.get("id")}
        text_id = trade.get("textId")
        trade_maps = maps_for_text_ids([text_id]) if text_id else []
        if trade_maps:
            source["mapId"] = trade_maps[0]
        give = trade.get("giveSpecies")
        if isinstance(give, str):
            source["giveSpecies"] = give.lower()
        add_source(slug, source)

    # Prêmios do Cassino (Red e Blue).
    for version in ("red", "blue"):
        path = DATA / f"prizes_{version}.json"
        if not path.exists():
            continue
        for vendor in read_json(path).get("vendors", []):
            for prize in vendor.get("prizes", []):
                if prize.get("kind") != "mon":
                    continue
                slug = str(prize.get("species", "")).lower()
                if slug not in raw_sources:
                    continue
                add_source(
                    slug,
                    {
                        "kind": "prize",
                        "mapId": "game_corner_prize_room",
                        "level": prize.get("level"),
                        "version": version,
                    },
                )

    # Iniciais.
    starters = read_json(DATA / "starters.json").get("starters", [])
    for slug in starters:
        if slug in raw_sources:
            add_source(
                slug,
                {"kind": "starter", "mapId": "oaks_lab", "level": 5},
            )

    # Evoluções (usadas para exibição e para herdar raridade).
    for entry in species:
        slug = entry["slug"]
        for evo in entry.get("evolutions") or []:
            target = str(evo.get("species", "")).lower()
            if target not in raw_sources:
                continue
            method = str(evo.get("method", "LEVEL")).lower()
            source = {"kind": "evolution", "from": slug, "method": method}
            if evo.get("level") is not None:
                source["level"] = evo["level"]
            if evo.get("item"):
                source["item"] = str(evo["item"]).lower()
            add_source(target, source)

    # Valida a fonte canônica dos pesos quando o pokered está disponível.
    if use_pokered is not None:
        asm_path = use_pokered / "data" / "wild" / "probabilities.asm"
        if not asm_path.exists():
            raise SystemExit(f"probabilities.asm não encontrado: {asm_path}")
        weights = [
            int(match.group(1))
            for match in re.finditer(
                r"^\s*wild_chance\s+(\d+)",
                asm_path.read_text(encoding="utf-8"),
                re.M,
            )
        ]
        if weights != GEN1_SLOT_WEIGHTS:
            raise SystemExit(
                f"probabilities.asm divergente: {weights} != {GEN1_SLOT_WEIGHTS}"
            )

    # Classificação.
    rarity: dict[str, str] = {}

    def direct_sources(slug: str) -> list[dict]:
        return [
            s
            for s in raw_sources[slug]
            if s["kind"] not in {"wild", "fishing", "evolution"}
        ]

    def classify(slug: str, stack: tuple[str, ...] = ()) -> str:
        if slug in rarity:
            return rarity[slug]
        if slug in stack:
            raise SystemExit(f"ciclo de evolução em {slug}")
        entry = species_by_slug[slug]
        if slug in LEGENDARIES:
            result = "legendary"
        elif slug in has_encounter:
            chance = max_chance[slug]
            if chance < RARE_BELOW:
                result = "rare"
            elif chance < UNCOMMON_BELOW:
                result = "uncommon"
            else:
                result = "common"
        elif direct_sources(slug):
            result = "rare"
        else:
            parents = []
            for parent in species:
                for evo in parent.get("evolutions") or []:
                    if str(evo.get("species", "")).lower() == slug:
                        parents.append(parent["slug"])
            if not parents:
                raise SystemExit(f"espécie sem fonte de obtenção: {slug}")
            inherited = [classify(p, stack + (slug,)) for p in parents]
            result = max(inherited, key=lambda r: RARITY_RANK[r])
        rarity[slug] = result
        return result

    for slug in slugs:
        classify(slug)

    out_species: dict[str, dict] = {}
    for entry in sorted(species, key=lambda e: e["dexNumber"]):
        slug = entry["slug"]
        kind = rarity[slug]
        reasons: list[str] = []
        if slug in LEGENDARIES:
            reasons.append("legendary")
        if slug in starters:
            reasons.append("starter")
        if slug in has_encounter:
            chance = max_chance[slug]
            if chance < RARE_BELOW:
                reasons.append("low_chance")
            elif chance < UNCOMMON_BELOW:
                reasons.append("uncommon_chance")
        elif direct_sources(slug):
            reasons.append("unique_source")
        else:
            reasons.append("evolution_only")
        if entry.get("evolutions") and not has_encounter and not direct_sources(slug):
            reasons.append("inherited")

        sources = sorted(
            raw_sources[slug],
            key=lambda s: (
                {
                    "wild": 0,
                    "fishing": 1,
                    "starter": 2,
                    "gift": 3,
                    "static": 4,
                    "event": 5,
                    "trade": 6,
                    "prize": 7,
                    "evolution": 8,
                }.get(s["kind"], 9),
                json.dumps(s, ensure_ascii=False, sort_keys=True),
            ),
        )
        out_species[slug] = {
            "dex": entry["dexNumber"],
            "rarity": kind,
            "maxChance": round(max_chance[slug], 8)
            if slug in has_encounter
            else None,
            "reasons": reasons,
            "sources": sources,
        }

    counts = {
        kind: sum(1 for info in out_species.values() if info["rarity"] == kind)
        for kind in ("common", "uncommon", "rare", "legendary")
    }
    counts["total"] = len(out_species)
    return {
        "meta": {
            "source": "pret/pokered + assets/data/gen1",
            "formatVersion": 1,
            "count": len(out_species),
            "method": (
                "maior chance condicional entre mapas (pesos dos slots da "
                "mesma espécie somados / 256) e pesca (Old 100%, "
                "Good/Super 1/(4+B) por slot); <5% rara, 5-<10% incomum, "
                ">=10% comum; sem selvagem/pesca: fonte direta rara, "
                "evolução herda a maior raridade da pré-evolução"
            ),
            "rareBelow": RARE_BELOW,
            "uncommonBelow": UNCOMMON_BELOW,
            "legendaries": LEGENDARIES,
            "wildSlotWeights": GEN1_SLOT_WEIGHTS,
            "counts": counts,
        },
        "species": out_species,
    }


def render(use_pokered: Path | None) -> str:
    return json.dumps(
        build_sources(use_pokered),
        ensure_ascii=False,
        indent=1,
        sort_keys=False,
    ) + "\n"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=OUT)
    parser.add_argument(
        "--pokered",
        type=Path,
        help="confere os pesos dos slots em data/wild/probabilities.asm",
    )
    parser.add_argument(
        "--check",
        action="store_true",
        help="só verifica se o arquivo versionado está atualizado",
    )
    args = parser.parse_args()

    text = render(args.pokered)
    if args.check:
        if not args.out.exists() or args.out.read_text(encoding="utf-8") != text:
            print(
                f"{args.out}: desatualizado; rode python3 tools/build_rarity.py",
                file=sys.stderr,
            )
            return 1
        print(f"{args.out}: OK")
        return 0
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(text, encoding="utf-8")
    doc = json.loads(text)
    print(
        f"{args.out}: {doc['meta']['counts']} "
        f"({doc['meta']['count']} espécies)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
