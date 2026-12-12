#!/usr/bin/env python3
"""Verifica a paridade e a integridade dos JSON da Gen 1.

1. Regenera a partir do pokered e compara byte a byte (`--check` do gerador).
2. Valida invariantes e referências cruzadas entre os arquivos.

Uso:
    python3 tools/verify_parity.py --pokered /tmp/pokered
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_data_from_pokered as gen  # noqa: E402

OUT = Path("assets/data/gen1")

GROWTH_LEVEL_100 = {
    "MEDIUM_FAST": 1_000_000,
    "SLIGHTLY_FAST": 849_970,
    "SLIGHTLY_SLOW": 949_930,
    "MEDIUM_SLOW": 1_059_860,
    "FAST": 800_000,
    "SLOW": 1_250_000,
}


def fail(problems: list[str], message: str) -> None:
    problems.append(message)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pokered", type=Path, required=True)
    args = parser.parse_args()

    rendered = gen.build_all(args.pokered)
    problems: list[str] = []

    for name, text in rendered.items():
        path = OUT / name
        if not path.exists() or path.read_text(encoding="utf-8") != text:
            fail(problems, f"{name}: desatualizado em relação ao pokered")

    species = json.loads(rendered["species.json"])["species"]
    moves = json.loads(rendered["moves.json"])["moves"]
    types = json.loads(rendered["types.json"])
    items_doc = json.loads(rendered["items.json"])
    trainers = json.loads(rendered["trainers.json"])["classes"]
    wild = json.loads(rendered["wild.json"])["maps"]

    species_keys = {s["key"] for s in species}
    move_keys = {m["key"] for m in moves}
    item_keys = {i["key"] for i in items_doc["items"]} | {
        m["key"] for m in items_doc["machines"]
    }
    type_keys = {t["key"] for t in types["types"]}
    dex_numbers = {s["dexNumber"] for s in species}

    if [s["dexNumber"] for s in species] != list(range(1, 152)):
        fail(problems, "espécies não cobrem 1..151")
    if len({s["internalIndex"] for s in species}) != 151:
        fail(problems, "internalIndex duplicado")
    if [m["id"] for m in moves] != list(range(1, 166)):
        fail(problems, "golpes não cobrem 1..165")
    if len(types["types"]) != 15 or len(types["matchups"]) != 82:
        fail(problems, "tipos != 15 ou matchups != 82")
    if [i["id"] for i in items_doc["items"]] != list(range(1, 84)):
        fail(problems, "itens não cobrem 1..83")
    if [m["id"] for m in items_doc["machines"]] != list(range(196, 251)):
        fail(problems, "máquinas não cobrem 196..250")
    if [c["id"] for c in trainers] != list(range(1, 48)):
        fail(problems, "treinadores não cobrem 1..47")
    if len({m["key"] for m in wild}) != len(wild):
        fail(problems, "chave de mapa selvagem duplicada")

    for s in species:
        prefix = f"espécie {s['key']}"
        if s["growthRate"] not in GROWTH_LEVEL_100:
            fail(problems, f"{prefix}: growthRate {s['growthRate']} desconhecido")
        if not (1 <= len(s["types"]) <= 2) or any(t not in type_keys for t in s["types"]):
            fail(problems, f"{prefix}: tipos inválidos {s['types']}")
        if not (0 <= s["catchRate"] <= 255) or s["baseExp"] <= 0:
            fail(problems, f"{prefix}: catchRate/baseExp inválidos")
        if s["dex"] is None:
            fail(problems, f"{prefix}: sem entrada de Pokédex")
        for mv in s["level1Moves"] + s["tmhm"] + [x["move"] for x in s["learnset"]]:
            if mv not in move_keys:
                fail(problems, f"{prefix}: golpe inexistente {mv}")
        for evo in s["evolutions"]:
            if evo["species"] not in species_keys:
                fail(problems, f"{prefix}: evolução para {evo['species']} inexistente")
            if evo["method"] == "ITEM" and evo["item"] not in item_keys:
                fail(problems, f"{prefix}: item de evolução {evo['item']} inexistente")
        if s["dex"] and not (
            0 <= s["dex"]["heightFeet"] <= 99
            and 0 <= s["dex"]["heightInches"] <= 11
            and s["dex"]["weightTenthsLb"] > 0
        ):
            fail(problems, f"{prefix}: medidas da Pokédex inválidas")

    for m in moves:
        if m["type"] not in type_keys:
            fail(problems, f"golpe {m['key']}: tipo {m['type']} inexistente")
        if not (0 <= m["power"] <= 255 and 0 <= m["accuracy"] <= 100):
            fail(problems, f"golpe {m['key']}: power/accuracy inválidos")
        if not (1 <= m["pp"] <= 40):
            fail(problems, f"golpe {m['key']}: PP inválido")
    for machine in items_doc["machines"]:
        if machine["move"] not in move_keys:
            fail(problems, f"máquina {machine['key']}: golpe {machine['move']} inexistente")

    unused_trainers = {"UNUSED_JUGGLER", "CHIEF"}
    for c in trainers:
        if not c["parties"] and c["key"] not in unused_trainers:
            fail(problems, f"treinador {c['key']}: sem party")
        for party in c["parties"]:
            if not party:
                fail(problems, f"treinador {c['key']}: party vazia")
            for mon in party:
                if mon["species"] not in dex_numbers:
                    fail(problems, f"treinador {c['key']}: espécie {mon['species']} inválida")
                if not (1 <= mon["level"] <= 100):
                    fail(problems, f"treinador {c['key']}: nível {mon['level']} inválido")

    for area in wild:
        for kind in ("grass", "water"):
            data = area[kind]
            if data is None:
                continue
            if not (0 <= data["rate"] <= 255):
                fail(problems, f"selvagem {area['key']}/{kind}: rate inválido")
            if data["rate"] > 0 and len(data["slots"]) != 10:
                fail(problems, f"selvagem {area['key']}/{kind}: {len(data['slots'])} slots")
            for slot in data["slots"]:
                if slot["species"] not in dex_numbers:
                    fail(problems, f"selvagem {area['key']}/{kind}: espécie inválida")
                if not (1 <= slot["level"] <= 100):
                    fail(problems, f"selvagem {area['key']}/{kind}: nível inválido")

    if problems:
        for p in problems:
            print(f"- {p}", file=sys.stderr)
        print(f"Paridade: FALHOU ({len(problems)} problemas)", file=sys.stderr)
        return 1

    print(
        "Paridade: OK "
        f"({len(species)} espécies, {len(moves)} golpes, {len(types['matchups'])} matchups, "
        f"{len(items_doc['items'])}+{len(items_doc['machines'])} itens, "
        f"{len(trainers)} treinadores, {len(wild)} áreas selvagens)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
