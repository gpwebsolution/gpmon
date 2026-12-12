#!/usr/bin/env python3
"""Gera os JSON da Gen 1 a partir de um clone do pret/pokered.

Fonte única de verdade: os arquivos `.asm` do pokered. Nada é inventado.
O resultado é determinístico (sem timestamp), então `--check` funciona como
teste de paridade: regenera em memória e compara com os arquivos versionados.

Uso:
    python3 tools/build_data_from_pokered.py --pokered /tmp/pokered
    python3 tools/build_data_from_pokered.py --pokered /tmp/pokered --check
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

META = {"source": "pret/pokered", "formatVersion": 1}


def normalize_type(token: str) -> str:
    return "PSYCHIC" if token == "PSYCHIC_TYPE" else token


# --------------------------------------------------------------------------
# Helpers de leitura e tokenização de asm
# --------------------------------------------------------------------------
def read(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def strip_comment(line: str) -> str:
    return line.split(";", 1)[0]


def asm_int(token: str) -> int:
    token = token.strip()
    if token.startswith("$"):
        return int(token[1:], 16)
    if token.startswith("%"):
        return int(token[1:], 2)
    return int(token, 0)


def split_args(text: str) -> list[str]:
    return [p.strip() for p in text.split(",") if p.strip()]


def parse_const_table(path: Path) -> tuple[dict[str, int], list[str]]:
    """Interpreta const_def/const/const_skip/const_next/DEF X EQU const_value."""
    values: dict[str, int] = {}
    order: list[str] = []
    value = 0
    for raw in read(path).splitlines():
        line = strip_comment(raw).strip()
        if not line:
            continue
        m = re.match(r"const_def(?:\s+(\S+))?", line)
        if m:
            value = asm_int(m.group(1)) if m.group(1) else 0
            continue
        m = re.match(r"(?:const|trainer_const|map_const)\s+(\w+)", line)
        if m:
            values[m.group(1)] = value
            order.append(m.group(1))
            value += 1
            continue
        m = re.match(r"const_skip(?:\s+(\d+))?", line)
        if m:
            value += int(m.group(1)) if m.group(1) else 1
            continue
        m = re.match(r"const_next\s+(\S+)", line)
        if m:
            value = asm_int(m.group(1))
            continue
        m = re.match(r"DEF\s+(\w+)\s+EQU\s+const_value", line)
        if m:
            values[m.group(1)] = value
            continue
    return values, order


def parse_quoted_list(path: Path, pattern: str) -> list[str]:
    out = []
    for raw in read(path).splitlines():
        m = re.search(pattern, raw)
        if m:
            out.append(m.group(1))
    return out


def parse_pointer_list(path: Path, table: str) -> list[str]:
    text = read(path)
    start = text.index(table + ":")
    out: list[str] = []
    for line in text[start:].splitlines()[1:]:
        code = strip_comment(line).strip()
        if not code:
            continue
        if code.startswith("assert_table_length"):
            break
        m = re.match(r"dw\s+(\w+)", code)
        if m:
            out.append(m.group(1))
    return out


def parse_labelled_blocks(path: Path, suffix: str) -> dict[str, str]:
    text = read(path)
    blocks: dict[str, str] = {}
    pattern = re.compile(rf"^(\w+{suffix}):\s*\n(.*?)(?=^\w+{suffix}:|\Z)", re.M | re.S)
    for m in pattern.finditer(text):
        blocks[m.group(1)] = m.group(2)
    return blocks


def slug_from_symbol(symbol: str) -> str:
    return symbol.lower()


# --------------------------------------------------------------------------
# Nomes / índices internos
# --------------------------------------------------------------------------
def load_pokemon_maps(pokered: Path):
    mon_consts, _ = parse_const_table(pokered / "constants/pokemon_constants.asm")
    dex_consts, _ = parse_const_table(pokered / "constants/pokedex_constants.asm")

    internal_names = parse_quoted_list(
        pokered / "data/pokemon/names.asm", r'dname\s+"([^"]+)"'
    )

    dex_order_raw = []
    for line in read(pokered / "data/pokemon/dex_order.asm").splitlines():
        code = strip_comment(line).strip()
        if code.startswith("db "):
            dex_order_raw.append(code[3:].strip())
        elif code.startswith("assert_table_length"):
            break

    # internal index (1..) -> dex number (0 = inválido)
    internal_to_dex: dict[int, int] = {}
    dex_to_internal: dict[int, int] = {}
    for i, symbol in enumerate(dex_order_raw, start=1):
        if symbol == "0":
            continue
        dex = dex_consts[symbol]
        internal_to_dex[i] = dex
        dex_to_internal.setdefault(dex, i)

    internal_name = {i: internal_names[i - 1] for i in range(1, len(internal_names) + 1)}

    symbol_to_dex: dict[str, int] = {}
    for symbol, internal in mon_consts.items():
        if symbol == "NO_MON" or internal not in internal_to_dex:
            continue
        symbol_to_dex[symbol] = internal_to_dex[internal]

    return {
        "mon_consts": mon_consts,
        "dex_consts": dex_consts,
        "internal_to_dex": internal_to_dex,
        "dex_to_internal": dex_to_internal,
        "internal_name": internal_name,
        "symbol_to_dex": symbol_to_dex,
    }


# --------------------------------------------------------------------------
# Espécies
# --------------------------------------------------------------------------
def parse_base_stats_file(path: Path) -> dict:
    text = read(path)
    joined = []
    pending = ""
    for raw in text.splitlines():
        line = raw.rstrip()
        if pending:
            line = pending + " " + line.strip()
            pending = ""
        if line.rstrip().endswith("\\"):
            pending = line.rstrip()[:-1].strip()
            continue
        joined.append(line)

    out: dict = {"types": [], "level1Moves": [], "tmhm": [], "baseStats": {}}
    for line in joined:
        code = strip_comment(line).strip()
        if not code:
            continue
        if code.startswith("db DEX_"):
            out["dexSymbol"] = split_args(code[2:])[0]
        elif re.search(r";\s*catch rate", line, re.I):
            out["catchRate"] = asm_int(split_args(code[2:])[0])
        elif re.search(r";\s*base exp", line, re.I):
            out["baseExp"] = asm_int(split_args(code[2:])[0])
        elif re.search(r";\s*level 1 learnset", line, re.I):
            out["level1Moves"] = [
                t for t in split_args(code[2:]) if t != "NO_MOVE"
            ]
        elif re.search(r";\s*growth rate", line, re.I):
            token = split_args(code[2:])[0]
            out["growthRate"] = token.replace("GROWTH_", "")
        elif code.startswith("tmhm "):
            out["tmhm"] = [
                t for t in split_args(code[len("tmhm ") :]) if t != "UNUSED"
            ]
        elif code.startswith("db ") and out.get("dexSymbol") and not out["baseStats"]:
            args = split_args(code[2:])
            if len(args) == 5 and all(re.fullmatch(r"\d+", a) for a in args):
                out["baseStats"] = {
                    "hp": int(args[0]),
                    "attack": int(args[1]),
                    "defense": int(args[2]),
                    "speed": int(args[3]),
                    "special": int(args[4]),
                }
        elif code.startswith("db ") and not out["types"]:
            args = split_args(code[2:])
            if args and all(re.fullmatch(r"[A-Z_]+", a) for a in args):
                out["types"] = args
    return out


def parse_evolutions_and_learnset(body: str) -> tuple[list[dict], list[dict]]:
    evolutions: list[dict] = []
    learnset: list[dict] = []
    section = "evolutions"
    for raw in body.splitlines():
        code = strip_comment(raw).strip()
        if not code:
            continue
        if code.lower().startswith("; learnset") or "Learnset" in raw:
            section = "learnset"
            continue
        if not code.startswith("db "):
            continue
        args = split_args(code[3:])
        if not args or args[0] in ("0", "$00"):
            if section == "evolutions":
                section = "learnset"
            continue
        if section == "evolutions":
            method = args[0]
            if method == "EVOLVE_LEVEL":
                evolutions.append(
                    {
                        "method": "LEVEL",
                        "level": asm_int(args[1]),
                        "species": args[2],
                        "item": None,
                    }
                )
            elif method == "EVOLVE_ITEM":
                evolutions.append(
                    {
                        "method": "ITEM",
                        "level": asm_int(args[2]),
                        "species": args[3],
                        "item": args[1],
                    }
                )
            elif method == "EVOLVE_TRADE":
                evolutions.append(
                    {
                        "method": "TRADE",
                        "level": asm_int(args[1]),
                        "species": args[2],
                        "item": None,
                    }
                )
            else:
                raise ValueError(f"Método de evolução desconhecido: {method}")
        else:
            learnset.append({"level": asm_int(args[0]), "move": args[1]})
    return evolutions, learnset


def parse_dex_entry(body: str) -> dict | None:
    category = re.search(r'db\s+"([^"]*)"', body)
    height = re.search(r"db\s+(\d+)\s*,\s*(\d+)", body)
    weight = re.search(r"dw\s+(\d+)", body)
    if not (category and height and weight):
        return None
    return {
        "category": category.group(1).rstrip("@"),
        "heightFeet": int(height.group(1)),
        "heightInches": int(height.group(2)),
        "weightTenthsLb": int(weight.group(1)),
    }


def build_species(pokered: Path, maps: dict) -> dict:
    base_asm = read(pokered / "data/pokemon/base_stats.asm")
    files = re.findall(r'INCLUDE "data/pokemon/base_stats/(\w+)\.asm"', base_asm)
    files.append("mew")

    evos_pointers = parse_pointer_list(
        pokered / "data/pokemon/evos_moves.asm", "EvosMovesPointerTable"
    )
    evos_blocks = parse_labelled_blocks(pokered / "data/pokemon/evos_moves.asm", "EvosMoves")

    dex_pointers = parse_pointer_list(
        pokered / "data/pokemon/dex_entries.asm", "PokedexEntryPointers"
    )
    dex_blocks = parse_labelled_blocks(pokered / "data/pokemon/dex_entries.asm", "DexEntry")

    species = []
    for filename in files:
        parsed = parse_base_stats_file(pokered / f"data/pokemon/base_stats/{filename}.asm")
        dex = maps["dex_consts"][parsed["dexSymbol"]]
        internal = maps["dex_to_internal"][dex]
        symbol = parsed["dexSymbol"].replace("DEX_", "")

        evolutions, learnset = parse_evolutions_and_learnset(
            evos_blocks[evos_pointers[internal - 1]]
        )
        dex_entry = parse_dex_entry(dex_blocks[dex_pointers[internal - 1]])

        species.append(
            {
                "dexNumber": dex,
                "internalIndex": internal,
                "key": symbol,
                "slug": filename,
                "name": maps["internal_name"][internal],
                "types": [normalize_type(t) for t in parsed["types"]],
                "baseStats": parsed["baseStats"],
                "catchRate": parsed["catchRate"],
                "baseExp": parsed["baseExp"],
                "growthRate": parsed["growthRate"],
                "level1Moves": parsed["level1Moves"],
                "learnset": learnset,
                "evolutions": evolutions,
                "tmhm": parsed["tmhm"],
                "dex": dex_entry,
            }
        )

    species.sort(key=lambda s: s["dexNumber"])
    if [s["dexNumber"] for s in species] != list(range(1, 152)):
        raise ValueError("Espécies não cobrem 1..151 sem lacunas")
    return {"meta": {**META, "count": len(species)}, "species": species}


# --------------------------------------------------------------------------
# Golpes
# --------------------------------------------------------------------------
def build_moves(pokered: Path) -> dict:
    names = parse_quoted_list(pokered / "data/moves/names.asm", r'li\s+"([^"]+)"')
    moves = []
    for raw in read(pokered / "data/moves/moves.asm").splitlines():
        code = strip_comment(raw).strip()
        if not code.startswith("move "):
            continue
        args = split_args(code[5:])
        key, effect, power, mtype, accuracy, pp = args
        moves.append(
            {
                "id": len(moves) + 1,
                "key": key,
                "name": names[len(moves)],
                "effect": effect,
                "power": asm_int(power),
                "type": normalize_type(mtype),
                "accuracy": asm_int(accuracy),
                "pp": asm_int(pp),
            }
        )
    if len(moves) != 165:
        raise ValueError(f"Esperava 165 golpes, achei {len(moves)}")
    return {"meta": {**META, "count": len(moves)}, "moves": moves}


# --------------------------------------------------------------------------
# Tipos
# --------------------------------------------------------------------------
def build_types(pokered: Path) -> dict:
    consts, order = parse_const_table(pokered / "constants/type_constants.asm")
    special_start = consts["SPECIAL"]
    physical = [
        t for t in order if t in consts and t not in ("PHYSICAL", "SPECIAL")
    ]
    real = [t for t in order if t not in ("PHYSICAL", "SPECIAL", "UNUSED_TYPES", "UNUSED_TYPES_END", "NUM_TYPES")]
    real = [t for t in real if t != "BIRD"]

    types = []
    for t in real:
        value = consts[t]
        display = "PSYCHIC" if t == "PSYCHIC_TYPE" else t
        types.append(
            {
                "index": value,
                "key": display,
                "name": display,
                "category": "physical" if value < special_start else "special",
            }
        )

    factor_map = {"SUPER_EFFECTIVE": 20, "NOT_VERY_EFFECTIVE": 5, "NO_EFFECT": 0}
    matchups = []
    for raw in read(pokered / "data/types/type_matchups.asm").splitlines():
        code = strip_comment(raw).strip()
        if not code.startswith("db "):
            continue
        args = split_args(code[3:])
        if args[0] == "-1":
            break
        attacker, defender, value = args
        if attacker == "BIRD" or defender == "BIRD":
            continue
        matchups.append(
            {
                "attacker": "PSYCHIC" if attacker == "PSYCHIC_TYPE" else attacker,
                "defender": "PSYCHIC" if defender == "PSYCHIC_TYPE" else defender,
                "factor": factor_map[value],
            }
        )
    return {
        "meta": {**META, "count": len(types), "matchupCount": len(matchups)},
        "types": types,
        "matchups": matchups,
    }


# --------------------------------------------------------------------------
# Itens e máquinas
# --------------------------------------------------------------------------
def build_items(pokered: Path) -> dict:
    line = read(pokered / "constants/item_constants.asm")
    value = 0
    regular: list[tuple[str, int]] = []
    hms: list[tuple[str, int]] = []
    tms: list[tuple[str, int]] = []
    num_items = 0
    in_macro = False
    for raw in line.splitlines():
        code = strip_comment(raw).strip()
        if not code:
            continue
        if code.startswith("MACRO"):
            in_macro = True
            continue
        if code.startswith("ENDM"):
            in_macro = False
            continue
        if in_macro:
            continue
        m = re.match(r"const_def(?:\s+(\S+))?", code)
        if m:
            value = asm_int(m.group(1)) if m.group(1) else 0
            continue
        m = re.match(r"const\s+(\w+)", code)
        if m:
            regular.append((m.group(1), value))
            value += 1
            continue
        m = re.match(r"const_skip(?:\s+(\d+))?", code)
        if m:
            value += int(m.group(1)) if m.group(1) else 1
            continue
        m = re.match(r"const_next\s+(\S+)", code)
        if m:
            value = asm_int(m.group(1))
            continue
        m = re.match(r"add_hm\s+(\w+)", code)
        if m:
            hms.append((m.group(1), value))
            value += 1
            continue
        m = re.match(r"add_tm\s+(\w+)", code)
        if m:
            tms.append((m.group(1), value))
            value += 1
            continue
        m = re.match(r"DEF\s+NUM_ITEMS\s+EQU\s+const_value\s*-\s*1", code)
        if m:
            num_items = value - 1

    names = parse_quoted_list(pokered / "data/items/names.asm", r'li\s+"([^"]+)"')
    prices = []
    for raw in read(pokered / "data/items/prices.asm").splitlines():
        code = strip_comment(raw).strip()
        m = re.match(r"bcd3\s+(\d+)", code)
        if m:
            prices.append(int(m.group(1)))
    if len(names) < num_items or len(prices) < num_items:
        raise ValueError(
            f"Itens divergentes: nomes={len(names)} preços={len(prices)} NUM_ITEMS={num_items}"
        )

    items = []
    for key, item_id in regular:
        if item_id < 1 or item_id > num_items:
            continue
        items.append({"id": item_id, "key": key, "name": names[item_id - 1], "price": prices[item_id - 1]})

    tm_prices = []
    for raw in read(pokered / "data/items/tm_prices.asm").splitlines():
        code = strip_comment(raw).strip()
        m = re.match(r"nybble\s+(\d+)", code)
        if m:
            tm_prices.append(int(m.group(1)))
    if len(tm_prices) != len(tms):
        raise ValueError(f"Preços de TM divergentes: {len(tm_prices)} vs {len(tms)}")

    machines = []
    for n, (move, item_id) in enumerate(hms, start=1):
        machines.append(
            {"id": item_id, "key": f"HM{n:02d}", "kind": "HM", "number": n, "move": move, "price": 0}
        )
    for n, (move, item_id) in enumerate(tms, start=1):
        machines.append(
            {
                "id": item_id,
                "key": f"TM{n:02d}",
                "kind": "TM",
                "number": n,
                "move": move,
                "price": tm_prices[n - 1] * 1000,
            }
        )
    return {"meta": {**META, "count": len(items), "machineCount": len(machines)}, "items": items, "machines": machines}


# --------------------------------------------------------------------------
# Treinadores
# --------------------------------------------------------------------------
def build_trainers(pokered: Path, maps: dict) -> dict:
    consts, order = parse_const_table(pokered / "constants/trainer_constants.asm")
    classes = [c for c in order if c != "NOBODY"]
    names = parse_quoted_list(pokered / "data/trainers/names.asm", r'li\s+"([^"]+)"')
    money = [
        int(m.group(1))
        for m in re.finditer(
            r"pic_money\s+\w+,\s*(\d+)", read(pokered / "data/trainers/pic_pointers_money.asm")
        )
    ]
    pointers = parse_pointer_list(pokered / "data/trainers/parties.asm", "TrainerDataPointers")
    blocks = parse_labelled_blocks(pokered / "data/trainers/parties.asm", "Data")

    if not (len(classes) == len(names) == len(money) == len(pointers)):
        raise ValueError(
            f"Treinadores divergentes: classes={len(classes)} nomes={len(names)} "
            f"dinheiro={len(money)} ponteiros={len(pointers)}"
        )

    def resolve(symbol: str) -> int:
        if symbol not in maps["symbol_to_dex"]:
            raise ValueError(f"Espécie de treinador desconhecida: {symbol}")
        return maps["symbol_to_dex"][symbol]

    out = []
    for index, (cls, label) in enumerate(zip(classes, pointers), start=1):
        parties = []
        for raw in blocks[label].splitlines():
            code = strip_comment(raw).strip()
            if not code.startswith("db "):
                continue
            args = split_args(code[3:])
            if not args or args[0] in ("0", "$00"):
                continue
            party = []
            if args[0] in ("$FF", "0xFF", "255"):
                rest = args[1:]
                if rest and rest[-1] in ("0", "$00"):
                    rest = rest[:-1]
                if len(rest) % 2:
                    raise ValueError(f"Party ímpar em {label}: {args}")
                for level, mon in zip(rest[0::2], rest[1::2]):
                    party.append({"level": asm_int(level), "species": resolve(mon)})
            else:
                level = asm_int(args[0])
                for mon in args[1:]:
                    if mon in ("0", "$00"):
                        break
                    party.append({"level": level, "species": resolve(mon)})
            if party:
                parties.append(party)
        out.append(
            {
                "id": index,
                "key": cls,
                "name": names[index - 1],
                "baseMoney": money[index - 1],
                "parties": parties,
            }
        )
    return {"meta": {**META, "count": len(out)}, "classes": out}


# --------------------------------------------------------------------------
# Encontros selvagens
# --------------------------------------------------------------------------
def build_wild(pokered: Path, maps: dict) -> dict:
    map_consts, order = parse_const_table(pokered / "constants/map_constants.asm")
    by_norm = {}
    for key in order:
        if key.startswith("UNUSED_MAP") or key == "NUM_MAPS":
            continue
        by_norm[re.sub(r"[^a-z0-9]", "", key.lower())] = key

    includes = re.findall(
        r'INCLUDE "data/wild/maps/(\w+)\.asm"', read(pokered / "data/wild/grass_water.asm")
    )

    def resolve(symbol: str) -> int:
        if symbol not in maps["symbol_to_dex"]:
            raise ValueError(f"Espécie selvagem desconhecida: {symbol}")
        return maps["symbol_to_dex"][symbol]

    def display_name(key: str) -> str:
        parts = []
        for part in key.split("_"):
            if part and part[0].isdigit():
                parts.append(part)
            else:
                parts.append(part.capitalize())
        return " ".join(parts)

    def red_only(text: str) -> str:
        """Escolhe a variante do Pokémon Red quando o asm tem IF DEF(_RED/_BLUE)."""
        stack: list[bool] = []
        active = True
        out = []
        for raw in text.splitlines():
            code = strip_comment(raw).strip()
            if re.match(r"IF\s+DEF\(_RED\)", code):
                stack.append(active)
                continue
            if re.match(r"IF\s+DEF\(_BLUE\)", code):
                stack.append(active)
                active = False
                continue
            if code.startswith("ELSE"):
                active = not active
                continue
            if code.startswith("ENDC"):
                active = stack.pop() if stack else True
                continue
            if active:
                out.append(raw)
        return "\n".join(out)

    def parse_file(path: Path) -> dict:
        result = {}
        text = red_only(read(path))
        for kind in ("grass", "water"):
            m = re.search(
                rf"def_{kind}_wildmons\s+(\d+)(.*?)end_{kind}_wildmons",
                text,
                re.S,
            )
            if not m:
                continue
            rate = int(m.group(1))
            slots = []
            for raw in m.group(2).splitlines():
                code = strip_comment(raw).strip()
                if not code.startswith("db "):
                    continue
                level, mon = [p.strip() for p in split_args(code[3:])[:2]]
                slots.append({"level": asm_int(level), "species": resolve(mon)})
            result[kind] = {"rate": rate, "slots": slots}
        return result

    out = []
    for filename in includes:
        if filename == "nothing":
            continue
        norm = re.sub(r"[^a-z0-9]", "", filename.lower())
        key = by_norm.get(norm, re.sub(r"(?<!^)(?=[A-Z])", "_", filename).upper())
        data = parse_file(pokered / f"data/wild/maps/{filename}.asm")
        if not data:
            continue
        out.append(
            {
                "key": key,
                "name": display_name(key),
                "grass": data.get("grass"),
                "water": data.get("water"),
            }
        )
    return {"meta": {**META, "count": len(out)}, "maps": out}


# --------------------------------------------------------------------------
# Build / check
# --------------------------------------------------------------------------
def build_all(pokered: Path) -> dict[str, str]:
    maps = load_pokemon_maps(pokered)
    payloads = {
        "species.json": build_species(pokered, maps),
        "moves.json": build_moves(pokered),
        "types.json": build_types(pokered),
        "items.json": build_items(pokered),
        "trainers.json": build_trainers(pokered, maps),
        "wild.json": build_wild(pokered, maps),
    }
    return {
        name: json.dumps(data, indent=2, ensure_ascii=False) + "\n"
        for name, data in payloads.items()
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pokered", type=Path, required=True)
    parser.add_argument("--out", type=Path, default=Path("assets/data/gen1"))
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()

    if not (args.pokered / "constants/pokemon_constants.asm").exists():
        print(f"pokered inválido: {args.pokered}", file=sys.stderr)
        return 2

    rendered = build_all(args.pokered)

    if args.check:
        failures = []
        for name, text in rendered.items():
            path = args.out / name
            if not path.exists():
                failures.append(f"faltando: {path}")
            elif path.read_text(encoding="utf-8") != text:
                failures.append(f"desatualizado: {path}")
        if failures:
            for f in failures:
                print(f, file=sys.stderr)
            print("Paridade: FALHOU", file=sys.stderr)
            return 1
        print(f"Paridade: OK ({len(rendered)} arquivos)")
        return 0

    args.out.mkdir(parents=True, exist_ok=True)
    for name, text in rendered.items():
        (args.out / name).write_text(text, encoding="utf-8")
        print(f"escrito: {args.out / name}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
