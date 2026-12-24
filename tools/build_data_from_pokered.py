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

# A tradução pt-BR (pokeazul-ptbr) marca acentos com caracteres após a vogal,
# porque o charmap do GB não tem todos os glifos. `a~` = ã, `A~~` = Ã, etc.
_ACCENT_MARKS: dict[str, dict[str, str]] = {
    "´": {"a": "á", "e": "é", "i": "í", "o": "ó", "u": "ú"},
    "~": {"a": "ã", "o": "õ"},
    "^": {"a": "â", "e": "ê", "o": "ô"},
    "`": {"a": "à"},
}

_PTBR_TOKENS = (
    ("#MON", "Pokémon"),
    ("#mon", "Pokémon"),
    ("#MOM", "Pokémon"),
    ("#AGENDA", "Pokédex"),
    ("#DEX", "Pokédex"),
    ("#MANÍACOS", "Pokémaníacos"),
    ("#MANÍACO", "Pokémaníaco"),
    ("# BOLA", "Poké Bola"),
    ("#BOLA", "Poké Bola"),
    ("# BONECA", "Poké Boneca"),
    ("#BONECA", "Poké Boneca"),
    ("# FLAUTA", "Poké Flauta"),
    ("#FLAUTA", "Poké Flauta"),
    ("#", "Poké"),
)


def decode_ptbr_text(text: str) -> str:
    """Converte a notação de acentos do pokeazul-ptbr para UTF-8."""
    out: list[str] = []
    i = 0
    while i < len(text):
        ch = text[i]
        if ch in _ACCENT_MARKS:
            double = i + 1 < len(text) and text[i + 1] == ch
            if out:
                base = out[-1]
                accent = _ACCENT_MARKS[ch].get(base.lower())
                if accent:
                    out[-1] = accent.upper() if double or base.isupper() else accent
            i += 2 if double else 1
            continue
        out.append(ch)
        i += 1
    decoded = "".join(out)
    for raw, clean in _PTBR_TOKENS:
        decoded = decoded.replace(raw, clean)
    return decoded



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


def parse_pointer_list_after_assert(path: Path, table: str) -> list[str]:
    """Lê os ponteiros que vêm depois do primeiro `assert_table_length`."""
    text = read(path)
    start = text.index(table + ":")
    out: list[str] = []
    seen_assert = False
    for line in text[start:].splitlines()[1:]:
        code = strip_comment(line).strip()
        if not code:
            continue
        if code.startswith("assert_table_length"):
            if seen_assert:
                break
            seen_assert = True
            continue
        if not seen_assert:
            continue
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


def parse_text_file(
    path: Path, texts: dict[str, list[list[str]]], far: dict[str, str]
) -> None:
    """Extrai blocos `text`/`next`/`page`... e indireções `text_far`."""
    label: str | None = None
    pages: list[list[str]] | None = None
    page: list[str] = []
    target: str | None = None

    def flush() -> None:
        nonlocal label, pages, page, target
        if label:
            if pages is not None:
                if page:
                    pages.append(page)
                texts[label] = pages
            if target:
                far[label] = target
        label = None
        pages = None
        page = []
        target = None

    for raw in path.read_text(encoding="utf-8", errors="ignore").splitlines():
        m = re.match(r"^([A-Za-z_]\w*)::?", raw)
        if m:
            # Rótulos consecutivos sem corpo são aliases (`_A::` logo antes de
            # `_B::`). A tradução pt-BR usa isso; aponta A para B.
            if label and pages is not None and not pages and not target:
                far[label] = m.group(1)
            flush()
            label = m.group(1)
            pages = []
            page = []
            continue
        if label is None:
            continue
        code = raw.strip()
        if not code or code.startswith(";"):
            continue
        macro = re.match(r"^(text|next|line|para|page|cont)\b(.*)$", code)
        if macro:
            kind, rest = macro.group(1), macro.group(2)
            if kind in ("para", "page"):
                if page:
                    pages.append(page)  # type: ignore[union-attr]
                    page = []
            strings = re.findall(r'"([^"]*)"', rest)
            if strings:
                page.append("".join(strings).rstrip("@"))
            continue
        m = re.match(r"^text_far\s+(\w+)", code)
        if m:
            target = m.group(1)
            continue
        if code.startswith(("done", "dex", "text_end")):
            flush()
    flush()


def build_text_index(pokered: Path) -> tuple[
    dict[str, list[list[str]]], dict[str, str]
]:
    texts: dict[str, list[list[str]]] = {}
    far: dict[str, str] = {}
    for path in sorted((pokered / "text").glob("*.asm")):
        parse_text_file(path, texts, far)
    for path in sorted((pokered / "scripts").glob("*.asm")):
        parse_text_file(path, texts, far)
    for path in sorted((pokered / "data/text").glob("*.asm")):
        parse_text_file(path, texts, far)
    parse_text_file(pokered / "data/pokemon/dex_text.asm", texts, far)
    parse_text_file(pokered / "home/overworld_text.asm", texts, far)
    parse_text_file(
        pokered / "engine/link/cable_club_npc.asm", texts, far
    )
    return texts, far


def resolve_text(
    texts: dict[str, list[list[str]]],
    far: dict[str, str],
    label: str,
    depth: int = 0,
) -> list[list[str]] | None:
    if depth > 8:
        return None
    if texts.get(label):
        return texts[label]
    if label in far:
        return resolve_text(texts, far, far[label], depth + 1)
    prefixed = "_" + label
    if texts.get(prefixed):
        return texts[prefixed]
    if prefixed in far:
        return resolve_text(texts, far, far[prefixed], depth + 1)
    return None


def build_species(
    pokered: Path,
    maps: dict,
    text_index: tuple[dict[str, list[list[str]]], dict[str, str]],
) -> dict:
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
        dex_body = dex_blocks[dex_pointers[internal - 1]]
        dex_entry = parse_dex_entry(dex_body)
        if dex_entry is not None:
            far_label = re.search(r"text_far\s+(\w+)", dex_body)
            if far_label is None:
                raise ValueError(f"Entrada de Pokédex sem texto: {symbol}")
            pages = resolve_text(text_index[0], text_index[1], far_label.group(1))
            if not pages:
                raise ValueError(f"Texto de Pokédex ausente: {symbol}")
            dex_entry["textPages"] = pages

        # O asm repete o tipo em monstros de tipo único (`FIRE, FIRE`); o motor
        # aplica a tabela em sequência, então duplicar dobraria a efetividade.
        types: list[str] = []
        for raw_type in parsed["types"]:
            normalized = normalize_type(raw_type)
            if normalized not in types:
                types.append(normalized)
        if not 1 <= len(types) <= 2:
            raise ValueError(f"Tipos inválidos em {symbol}: {types}")
        species.append(
            {
                "dexNumber": dex,
                "internalIndex": internal,
                "key": symbol,
                "slug": filename,
                "name": maps["internal_name"][internal],
                "types": types,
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
_SPECIAL_TYPES = {
    "FIRE",
    "WATER",
    "GRASS",
    "ELECTRIC",
    "PSYCHIC",
    "ICE",
    "DRAGON",
}


def parse_high_critical_moves(pokered: Path) -> set[str]:
    out: set[str] = set()
    for raw in read(pokered / "data/battle/critical_hit_moves.asm").splitlines():
        code = strip_comment(raw).strip()
        m = re.match(r"db\s+(\w+)$", code)
        if not m or m.group(1) == "-1":
            continue
        out.add(m.group(1))
    return out


_STATUS_SIDE_EFFECTS = {
    "POISON_SIDE_EFFECT1": ("poison", 20),
    "POISON_SIDE_EFFECT2": ("poison", 40),
    "BURN_SIDE_EFFECT1": ("burn", 10),
    "BURN_SIDE_EFFECT2": ("burn", 30),
    "FREEZE_SIDE_EFFECT1": ("freeze", 10),
    "FREEZE_SIDE_EFFECT2": ("freeze", 30),
    "PARALYZE_SIDE_EFFECT1": ("paralysis", 10),
    "PARALYZE_SIDE_EFFECT2": ("paralysis", 30),
}
_STATUS_EFFECTS = {
    "SLEEP_EFFECT": "sleep",
    "POISON_EFFECT": "poison",
    "PARALYZE_EFFECT": "paralysis",
}
_STAT_EFFECTS = {
    "ATTACK_UP1_EFFECT": ("attack", 1, "self", 100),
    "DEFENSE_UP1_EFFECT": ("defense", 1, "self", 100),
    "SPEED_UP1_EFFECT": ("speed", 1, "self", 100),
    "SPECIAL_UP1_EFFECT": ("special", 1, "self", 100),
    "ACCURACY_UP1_EFFECT": ("accuracy", 1, "self", 100),
    "EVASION_UP1_EFFECT": ("evasion", 1, "self", 100),
    "ATTACK_UP2_EFFECT": ("attack", 2, "self", 100),
    "DEFENSE_UP2_EFFECT": ("defense", 2, "self", 100),
    "SPEED_UP2_EFFECT": ("speed", 2, "self", 100),
    "SPECIAL_UP2_EFFECT": ("special", 2, "self", 100),
    "ACCURACY_UP2_EFFECT": ("accuracy", 2, "self", 100),
    "EVASION_UP2_EFFECT": ("evasion", 2, "self", 100),
    "ATTACK_DOWN1_EFFECT": ("attack", -1, "target", 100),
    "DEFENSE_DOWN1_EFFECT": ("defense", -1, "target", 100),
    "SPEED_DOWN1_EFFECT": ("speed", -1, "target", 100),
    "SPECIAL_DOWN1_EFFECT": ("special", -1, "target", 100),
    "ACCURACY_DOWN1_EFFECT": ("accuracy", -1, "target", 100),
    "EVASION_DOWN1_EFFECT": ("evasion", -1, "target", 100),
    "ATTACK_DOWN2_EFFECT": ("attack", -2, "target", 100),
    "DEFENSE_DOWN2_EFFECT": ("defense", -2, "target", 100),
    "SPEED_DOWN2_EFFECT": ("speed", -2, "target", 100),
    "SPECIAL_DOWN2_EFFECT": ("special", -2, "target", 100),
    "ACCURACY_DOWN2_EFFECT": ("accuracy", -2, "target", 100),
    "EVASION_DOWN2_EFFECT": ("evasion", -2, "target", 100),
    "ATTACK_DOWN_SIDE_EFFECT": ("attack", -1, "target", 33),
    "DEFENSE_DOWN_SIDE_EFFECT": ("defense", -1, "target", 33),
    "SPEED_DOWN_SIDE_EFFECT": ("speed", -1, "target", 33),
    "SPECIAL_DOWN_SIDE_EFFECT": ("special", -1, "target", 33),
}


def move_declarative_effects(effect: str) -> list[dict]:
    """Traduz o efeito do pokered para a lista declarativa do runtime.

    Efeitos adiados (estado de batalha) viram `deferred`; o motor Gen 1 os
    interpreta pela tabela `effect`/`effectId` original.
    """
    if effect in _STATUS_SIDE_EFFECTS:
        status, chance = _STATUS_SIDE_EFFECTS[effect]
        return [{"kind": "inflictStatus", "status": status, "chance": chance}]
    if effect in _STATUS_EFFECTS:
        return [{"kind": "inflictStatus", "status": _STATUS_EFFECTS[effect], "chance": 100}]
    if effect == "CONFUSION_EFFECT":
        return [{"kind": "confuse", "chance": 100}]
    if effect == "CONFUSION_SIDE_EFFECT":
        return [{"kind": "confuse", "chance": 10}]
    if effect == "FLINCH_SIDE_EFFECT1":
        return [{"kind": "flinch", "chance": 10}]
    if effect == "FLINCH_SIDE_EFFECT2":
        return [{"kind": "flinch", "chance": 30}]
    if effect in _STAT_EFFECTS:
        stat, delta, target, chance = _STAT_EFFECTS[effect]
        return [
            {
                "kind": "statStage",
                "stat": stat,
                "delta": delta,
                "target": target,
                "chance": chance,
            }
        ]
    if effect == "TWO_TO_FIVE_ATTACKS_EFFECT":
        return [{"kind": "multiHit", "min": 2, "max": 5}]
    if effect in {"ATTACK_TWICE_EFFECT", "TWINEEDLE_EFFECT"}:
        return [{"kind": "multiHit", "min": 2, "max": 2}]
    if effect == "RECOIL_EFFECT":
        return [{"kind": "recoil", "percent": 25}]
    if effect in {"DRAIN_HP_EFFECT", "DREAM_EATER_EFFECT"}:
        return [{"kind": "drain", "percent": 50}]
    if effect == "HEAL_EFFECT":
        return [{"kind": "heal"}]
    if effect == "OHKO_EFFECT":
        return [{"kind": "ohko"}]
    if effect == "SUPER_FANG_EFFECT":
        return [{"kind": "fixedDamage", "mode": "halfHp"}]
    if effect == "SPECIAL_DAMAGE_EFFECT":
        return [{"kind": "fixedDamage", "mode": "special"}]
    if effect == "PAY_DAY_EFFECT":
        return [{"kind": "payDay"}]
    if effect == "EXPLODE_EFFECT":
        return [{"kind": "selfDestruct"}]
    if effect == "HYPER_BEAM_EFFECT":
        return [{"kind": "recharge"}]
    if effect == "SWIFT_EFFECT":
        return [{"kind": "neverMiss"}]
    if effect == "SPLASH_EFFECT":
        return [{"kind": "noEffect"}]
    if effect == "JUMP_KICK_EFFECT":
        return [{"kind": "jumpKick"}]
    if effect == "NO_ADDITIONAL_EFFECT":
        return []
    return [{"kind": "deferred", "effect": effect}]


_EXPLICIT_ANIMS = {"fire", "water", "grass", "poison", "ice"}


def status_anim_category(effect: str) -> str:
    """Subfamília visual dos golpes de status, a partir do efeito do Red.

    Separa cura, sono, veneno, paralisia, confusão e variações de atributo;
    efeitos de tela/estado sem partícula própria ficam na família genérica.
    """
    if effect == "HEAL_EFFECT":
        return "status_heal"
    if effect == "SLEEP_EFFECT":
        return "status_sleep"
    if effect == "POISON_EFFECT":
        return "status_poison"
    if effect == "PARALYZE_EFFECT":
        return "status_paralyze"
    if effect == "CONFUSION_EFFECT":
        return "status_confuse"
    if "_UP" in effect:
        return "status_up"
    if "_DOWN" in effect:
        return "status_down"
    return "status"


def move_anim_category(
    power: int, move_type: str, category: str, effect: str = ""
) -> str:
    """Categoria de animação usada por `lib/ui/fx/move_fx.dart`.

    O Red escolhe a animação em `data/moves/animations.asm`; aqui derivamos a
    família visual a partir do tipo/categoria/efeito para não deixar todo golpe
    da Gen 1 cair em `contact`. Tipos sem família dedicada devolvem o próprio
    nome (o motor já tem reserva por tipo).
    """
    if power == 0 or category == "status":
        return status_anim_category(effect)
    t = move_type.lower()
    if t in _EXPLICIT_ANIMS:
        return t
    if t == "normal":
        return "contact"
    return t


def build_moves(pokered: Path) -> dict:
    names = parse_quoted_list(pokered / "data/moves/names.asm", r'li\s+"([^"]+)"')
    effect_ids, _ = parse_const_table(pokered / "constants/move_effect_constants.asm")
    high_crit = parse_high_critical_moves(pokered)
    moves = []
    for raw in read(pokered / "data/moves/moves.asm").splitlines():
        code = strip_comment(raw).strip()
        if not code.startswith("move "):
            continue
        args = split_args(code[5:])
        key, effect, power, mtype, accuracy, pp = args
        power_value = asm_int(power)
        move_type = normalize_type(mtype)
        if power_value == 0:
            category = "status"
        elif move_type in _SPECIAL_TYPES:
            category = "special"
        else:
            category = "physical"
        priority = 0
        if key == "QUICK_ATTACK":
            priority = 1
        elif key == "COUNTER":
            priority = -1
        moves.append(
            {
                "id": len(moves) + 1,
                "key": key,
                "name": names[len(moves)],
                "effect": effect,
                "effectId": effect_ids[effect],
                "power": power_value,
                "type": move_type,
                "category": category,
                "accuracy": asm_int(accuracy),
                "pp": asm_int(pp),
                "priority": priority,
                "highCrit": key in high_crit,
                "anim": move_anim_category(
                    power_value, move_type, category, effect
                ),
                "effects": move_declarative_effects(effect),
            }
        )
    if len(moves) != 165:
        raise ValueError(f"Esperava 165 golpes, achei {len(moves)}")
    if {m["key"] for m in moves if m["highCrit"]} != high_crit:
        raise ValueError("HighCriticalMoves fora do moves.asm")
    return {"meta": {**META, "count": len(moves)}, "moves": moves}


# --------------------------------------------------------------------------
# Animações de batalha (F51)
# --------------------------------------------------------------------------
def parse_named_blocks(path: Path) -> dict[str, list[str]]:
    """Mapeia cada rótulo de nível 0 para as linhas de código seguintes.

    Lidar com rótulos consecutivos (`PoundAnim:`/`StruggleAnim:`) é essencial
    em `animations.asm`: o corpo pertence a todos eles.
    """
    blocks: dict[str, list[str]] = {}
    labels: list[str] = []
    body: list[str] | None = None
    for raw in read(path).splitlines():
        line = strip_comment(raw).strip()
        if not line:
            continue
        label = re.match(r"^(\w+):$", line)
        if label:
            if body is not None:
                for name in labels:
                    blocks[name] = body
                body = None
                labels = []
            labels.append(label.group(1))
            continue
        if not labels:
            continue
        if body is None:
            body = []
        body.append(line)
    if body is not None:
        for name in labels:
            blocks[name] = body
    return blocks


def parse_anim_steps(lines: list[str]) -> list[dict]:
    steps: list[dict] = []
    for line in lines:
        if not line.startswith("battle_anim "):
            continue
        args = split_args(line[len("battle_anim ") :])
        if len(args) == 4:
            steps.append(
                {
                    "kind": "subanim",
                    "sound": args[0],
                    "subanim": args[1],
                    "tileset": asm_int(args[2]),
                    "delay": asm_int(args[3]),
                }
            )
        elif len(args) == 2:
            steps.append(
                {"kind": "effect", "sound": args[0], "effect": args[1]}
            )
        else:
            raise ValueError(f"battle_anim inválido: {line}")
    return steps


def parse_frame_blocks(pokered: Path) -> list[list[list[int]]]:
    path = pokered / "data/battle_anims/frame_blocks.asm"
    labels = parse_pointer_list(path, "FrameBlockPointers")
    blocks = parse_named_blocks(path)
    frames: list[list[list[int]]] = []
    for name in labels:
        lines = blocks[name]
        count = asm_int(split_args(lines[0][len("db ") :])[0])
        sprites: list[list[int]] = []
        for line in lines[1:]:
            if not line.startswith("dbsprite "):
                continue
            xt, yt, xp, yp, tile, attrs = split_args(line[len("dbsprite ") :])
            x = asm_int(xt) * 8 + asm_int(xp)
            y = asm_int(yt) * 8 + asm_int(yp)
            flags = 0
            if "OAM_XFLIP" in attrs:
                flags |= 1
            if "OAM_YFLIP" in attrs:
                flags |= 2
            sprites.append([x, y, asm_int(tile), flags])
        # O Red declara a contagem e desenha só os primeiros `count` sprites;
        # alguns blocos (ex.: FrameBlock62) trazem um sprite extra ignorado.
        if len(sprites) < count:
            raise ValueError(f"{name}: {len(sprites)} sprites, esperava {count}")
        frames.append(sprites[:count])
    return frames


def parse_base_coords(pokered: Path) -> list[list[int]]:
    path = pokered / "data/battle_anims/base_coords.asm"
    coords: list[list[int]] = []
    inside = False
    for raw in read(path).splitlines():
        line = strip_comment(raw).strip()
        if line.startswith("FrameBlockBaseCoords:"):
            inside = True
            continue
        if not inside or not line.startswith("db "):
            if line.startswith("assert_table_length"):
                break
            continue
        y, x = split_args(line[len("db ") :])
        coords.append([asm_int(y), asm_int(x)])
    return coords


def parse_subanims(pokered: Path, consts: dict[str, int]) -> list[dict]:
    path = pokered / "data/battle_anims/subanimations.asm"
    labels = parse_pointer_list(path, "SubanimationPointers")
    blocks = parse_named_blocks(path)
    subanims: list[dict] = []
    for name in labels:
        lines = blocks[name]
        header = re.match(r"subanim\s+(\w+),\s*(\d+)", lines[0])
        if header is None:
            raise ValueError(f"{name}: cabeçalho subanim inválido")
        kind = consts[header.group(1)]
        count = int(header.group(2))
        entries: list[list[int]] = []
        for line in lines[1:]:
            if not line.startswith("db "):
                continue
            parts = split_args(line[len("db ") :])
            if len(parts) != 3:
                continue
            entries.append(
                [consts[parts[0]], consts[parts[1]], consts[parts[2]]]
            )
        if len(entries) != count:
            raise ValueError(f"{name}: {len(entries)} quadros, esperava {count}")
        subanims.append({"type": kind, "frames": entries})
    return subanims


def build_battle_anims(pokered: Path) -> dict:
    consts, _ = parse_const_table(
        pokered / "constants/move_animation_constants.asm"
    )
    frame_blocks = parse_frame_blocks(pokered)
    base_coords = parse_base_coords(pokered)
    subanims = parse_subanims(pokered, consts)
    anim_blocks = parse_named_blocks(pokered / "data/moves/animations.asm")
    anim_labels = parse_pointer_list(
        pokered / "data/moves/animations.asm", "AttackAnimationPointers"
    )[:165]
    aux_labels = parse_pointer_list_after_assert(
        pokered / "data/moves/animations.asm", "AttackAnimationPointers"
    )
    all_labels = anim_labels + aux_labels

    moves = build_moves(pokered)["moves"]
    if len(moves) != len(anim_labels):
        raise ValueError("moves.asm e animations.asm divergem em tamanho")

    special_effects: dict[str, int] = {}
    tile_counts = {0: 79, 1: 79, 2: 64}

    def prepare(label: str, steps: list[dict]) -> list[dict]:
        if not steps:
            raise ValueError(f"{label}: animação vazia")
        for step in steps:
            if step["kind"] == "subanim":
                sub_name = step["subanim"]
                if sub_name not in consts:
                    raise ValueError(f"{label}: subanim {sub_name} desconhecida")
                index = consts[sub_name]
                if index >= len(subanims):
                    raise ValueError(f"{label}: subanim {sub_name} fora da tabela")
                step["subanimName"] = sub_name
                step["subanim"] = index
                tileset = step["tileset"]
                if tileset not in tile_counts:
                    raise ValueError(f"{label}: tileset {tileset} inválido")
                for fb, _coord, _mode in subanims[index]["frames"]:
                    if fb >= len(frame_blocks):
                        raise ValueError(f"{label}: frame block {fb} inexistente")
                    for _x, _y, tile, _flags in frame_blocks[fb]:
                        if tile >= tile_counts[tileset]:
                            raise ValueError(
                                f"{label}: tile {tile} fora do tileset {tileset}"
                            )
            else:
                effect = step["effect"]
                if effect not in consts:
                    raise ValueError(f"{label}: efeito {effect} desconhecido")
                special_effects[effect] = consts[effect]
        return steps

    move_anims: dict[str, list[dict]] = {}
    for move, label in zip(moves, anim_labels):
        move_anims[move["key"]] = prepare(
            label, parse_anim_steps(anim_blocks.get(label, []))
        )

    # Animações auxiliares de item/captura usadas em batalha (Pokébola).
    move_consts, _ = parse_const_table(
        pokered / "constants/move_constants.asm"
    )
    aux_names = (
        "TOSS_ANIM",
        "GREATTOSS_ANIM",
        "ULTRATOSS_ANIM",
        "SHAKE_ANIM",
        "POOF_ANIM",
        "BLOCKBALL_ANIM",
        "HIDEPIC_ANIM",
        "SHOWPIC_ANIM",
    )
    aux_anims: dict[str, list[dict]] = {}
    for name in aux_names:
        if name not in move_consts:
            raise ValueError(f"constante {name} desconhecida")
        index = move_consts[name] - 1
        if index < 0 or index >= len(all_labels):
            raise ValueError(f"{name}: índice {index} fora de AttackAnimationPointers")
        label = all_labels[index]
        aux_anims[name] = prepare(
            label, parse_anim_steps(anim_blocks.get(label, []))
        )

    for sub in subanims:
        for fb, coord, mode in sub["frames"]:
            if fb >= len(frame_blocks):
                raise ValueError(f"subanim usa frame block {fb} inexistente")
            if coord >= len(base_coords):
                raise ValueError(f"subanim usa base coord {coord} inexistente")
            if mode not in (0, 1, 2, 3, 4):
                raise ValueError(f"modo de frame block {mode} inválido")

    return {
        "meta": {
            **META,
            "moveCount": len(move_anims),
            "subanimCount": len(subanims),
            "frameBlockCount": len(frame_blocks),
            "baseCoordCount": len(base_coords),
            "tileSize": 8,
            "tilesets": [
                {
                    "image": "assets/images/fx/gen1_move_anim_0.png",
                    "tiles": 79,
                },
                {
                    "image": "assets/images/fx/gen1_move_anim_1.png",
                    "tiles": 79,
                },
                {
                    "image": "assets/images/fx/gen1_move_anim_0.png",
                    "tiles": 64,
                },
            ],
        },
        "baseCoords": base_coords,
        "frameBlocks": frame_blocks,
        "subanims": subanims,
        "specialEffects": special_effects,
        "moves": move_anims,
        "auxAnims": aux_anims,
    }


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
def parse_item_constants(
    pokered: Path,
) -> tuple[list[tuple[str, int]], list[tuple[str, int]], list[tuple[str, int]], int]:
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
    return regular, hms, tms, num_items


def parse_item_use_routines(pokered: Path) -> dict[int, str]:
    """Lê `ItemUsePtrTable`: o id N (1..NUM_ITEMS) usa a rotina do ponteiro N."""
    lines = read(pokered / "engine/items/item_effects.asm").splitlines()
    start = None
    for i, raw in enumerate(lines):
        if strip_comment(raw).strip() == "ItemUsePtrTable:":
            start = i + 1
            break
    if start is None:
        raise ValueError("ItemUsePtrTable não encontrada em item_effects.asm")
    routines: list[str] = []
    for raw in lines[start:]:
        code = strip_comment(raw).strip()
        if not code:
            continue
        m = re.match(r"dw\s+(\w+)", code)
        if not m:
            break
        routines.append(m.group(1))
    return {i + 1: routine for i, routine in enumerate(routines)}


# Efeitos dos itens derivados de `engine/items/item_effects.asm`.
_HEAL_AMOUNTS = {
    "POTION": 20,
    "SUPER_POTION": 50,
    "HYPER_POTION": 200,
    "MAX_POTION": 9999,
    "FRESH_WATER": 50,
    "SODA_POP": 60,
    "LEMONADE": 80,
    "FULL_RESTORE": 9999,
}
_STATUS_CURES = {
    "ANTIDOTE": ["poison", "toxic"],
    "BURN_HEAL": ["burn"],
    "ICE_HEAL": ["freeze"],
    "AWAKENING": ["sleep"],
    "PARLYZ_HEAL": ["paralysis"],
}
_REPEL_STEPS = {"REPEL": 100, "SUPER_REPEL": 200, "MAX_REPEL": 250}
_VITAMINS = {
    "HP_UP": "hp",
    "PROTEIN": "attack",
    "IRON": "defense",
    "CARBOS": "speed",
    "CALCIUM": "special",
}
_PP_RESTORE = {
    "ETHER": (10, False),
    "MAX_ETHER": (9999, False),
    "ELIXER": (10, True),
    "MAX_ELIXER": (9999, True),
}
_MEDICINE_ROUTINES = {
    "ItemUseMedicine",
    "ItemUseVitamin",
    "ItemUsePPUp",
    "ItemUsePPRestore",
    "ItemUseRepel",
    "ItemUseSuperRepel",
    "ItemUseMaxRepel",
}
_KEY_ROUTINES = {
    "ItemUseTownMap",
    "ItemUseBicycle",
    "ItemUseSurfboard",
    "ItemUsePokedex",
    "ItemUseCardKey",
    "ItemUsePokeFlute",
    "ItemUseItemfinder",
    "ItemUseCoinCase",
    "ItemUseOldRod",
    "ItemUseGoodRod",
    "ItemUseSuperRod",
    "ItemUseOaksParcel",
}
_KEY_ITEMS = {
    "BOULDERBADGE",
    "CASCADEBADGE",
    "THUNDERBADGE",
    "RAINBOWBADGE",
    "SOULBADGE",
    "MARSHBADGE",
    "VOLCANOBADGE",
    "EARTHBADGE",
    "OLD_AMBER",
    "DOME_FOSSIL",
    "HELIX_FOSSIL",
    "SECRET_KEY",
    "BIKE_VOUCHER",
    "S_S_TICKET",
    "GOLD_TEETH",
    "LIFT_KEY",
    "SILPH_SCOPE",
    "EXP_ALL",
}
_BATTLE_ROUTINES = {
    "ItemUseXAccuracy",
    "ItemUseXStat",
    "ItemUseGuardSpec",
    "ItemUseDireHit",
    "ItemUseBait",
    "ItemUseRock",
}
_KEY_EFFECTS = {
    "ItemUseTownMap": "townMap",
    "ItemUseBicycle": "bicycle",
    "ItemUseSurfboard": "surfboard",
    "ItemUsePokedex": "pokedex",
    "ItemUseCardKey": "cardKey",
    "ItemUsePokeFlute": "pokeFlute",
    "ItemUseItemfinder": "itemfinder",
    "ItemUseCoinCase": "coinCase",
    "ItemUseOldRod": "rod",
    "ItemUseGoodRod": "rod",
    "ItemUseSuperRod": "rod",
}
_BATTLE_EFFECTS = {
    "ItemUseXAccuracy": {"kind": "battleStat", "stat": "accuracy"},
    "ItemUseXStat": {"kind": "battleStat"},
    "ItemUseGuardSpec": {"kind": "mist"},
    "ItemUseDireHit": {"kind": "focusEnergy"},
    "ItemUseBait": {"kind": "safariBait"},
    "ItemUseRock": {"kind": "safariRock"},
}


_BALL_KINDS = {
    "POKE_BALL": "poke",
    "GREAT_BALL": "great",
    "ULTRA_BALL": "ultra",
    "MASTER_BALL": "master",
    "SAFARI_BALL": "safari",
}


def item_effect(key: str, routine: str) -> dict:
    if routine == "ItemUseBall":
        effect = {"kind": "capture"}
        ball = _BALL_KINDS.get(key)
        if ball is not None:
            effect["ball"] = ball
        return effect
    if routine == "ItemUseEvoStone":
        return {"kind": "evolve"}
    if key in _HEAL_AMOUNTS:
        effect = {"kind": "heal", "amount": _HEAL_AMOUNTS[key]}
        if key == "FULL_RESTORE":
            effect["curesAll"] = True
        return effect
    if key in _STATUS_CURES:
        return {"kind": "status", "cures": _STATUS_CURES[key]}
    if key == "FULL_HEAL":
        return {"kind": "status", "curesAll": True}
    if key == "REVIVE":
        return {"kind": "revive", "fraction": 0.5}
    if key == "MAX_REVIVE":
        return {"kind": "revive", "fraction": 1.0}
    if key in _REPEL_STEPS:
        return {"kind": "repel", "steps": _REPEL_STEPS[key]}
    if key in _VITAMINS:
        return {"kind": "vitamin", "stat": _VITAMINS[key]}
    if key == "RARE_CANDY":
        return {"kind": "rareCandy"}
    if key == "PP_UP":
        return {"kind": "ppUp"}
    if key in _PP_RESTORE:
        amount, all_moves = _PP_RESTORE[key]
        return {"kind": "ppRestore", "amount": amount, "allMoves": all_moves}
    if key == "ESCAPE_ROPE":
        return {"kind": "escapeRope"}
    if key == "POKE_DOLL":
        return {"kind": "escapeBattle"}
    if routine in _KEY_EFFECTS:
        return {"kind": _KEY_EFFECTS[routine]}
    if routine in _BATTLE_EFFECTS:
        effect = dict(_BATTLE_EFFECTS[routine])
        if key == "X_ATTACK":
            effect["stat"] = "attack"
        elif key == "X_DEFEND":
            effect["stat"] = "defense"
        elif key == "X_SPEED":
            effect["stat"] = "speed"
        elif key == "X_SPECIAL":
            effect["stat"] = "special"
        return effect
    return {"kind": "none"}


def item_classification(key: str, routine: str) -> tuple[str, str]:
    """(categoria, bolso) para o runtime. O bolso é uma decisão do GPMON."""
    if routine == "ItemUseBall":
        return "ball", "balls"
    if routine == "ItemUseEvoStone":
        return "stone", "items"
    if routine in _MEDICINE_ROUTINES:
        return "medicine", "items"
    if routine in _KEY_ROUTINES or key in _KEY_ITEMS:
        return "key", "key"
    if routine in _BATTLE_ROUTINES:
        return "battle", "items"
    return "misc", "items"


def build_items(pokered: Path) -> dict:
    regular, hms, tms, num_items = parse_item_constants(pokered)
    use_routines = parse_item_use_routines(pokered)
    if len(use_routines) != num_items:
        raise ValueError(
            f"ItemUsePtrTable com {len(use_routines)} rotinas; esperava {num_items}"
        )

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
        routine = use_routines[item_id]
        category, pocket = item_classification(key, routine)
        items.append(
            {
                "id": item_id,
                "key": key,
                "name": names[item_id - 1],
                "price": prices[item_id - 1],
                "use": routine,
                "category": category,
                "pocket": pocket,
                "effect": item_effect(key, routine),
            }
        )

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
            {
                "id": item_id,
                "key": f"HM{n:02d}",
                "kind": "HM",
                "number": n,
                "move": move,
                "price": 0,
                "category": "tm",
                "pocket": "tms",
                "effect": {"kind": "teach", "move": move, "hm": True},
            }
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
                "category": "tm",
                "pocket": "tms",
                "effect": {"kind": "teach", "move": move, "hm": False},
            }
        )
    return {"meta": {**META, "count": len(items), "machineCount": len(machines)}, "items": items, "machines": machines}


# --------------------------------------------------------------------------
# Lojas (marts)
# --------------------------------------------------------------------------
def camel_to_snake(name: str) -> str:
    return re.sub(r"(?<!^)(?=[A-Z])", "_", name).upper()


def build_marts(pokered: Path) -> dict:
    regular, hms, tms, num_items = parse_item_constants(pokered)
    symbols = {
        key: item_id for key, item_id in regular if 1 <= item_id <= num_items
    }
    for move, item_id in hms:
        symbols[f"HM_{move}"] = item_id
    for move, item_id in tms:
        symbols[f"TM_{move}"] = item_id

    marts = []
    label: str | None = None
    unreferenced = False
    for raw in read(pokered / "data/items/marts.asm").splitlines():
        code = strip_comment(raw).strip()
        m = re.match(r"(\w+)::", code)
        if m:
            label = m.group(1)
            unreferenced = "unreferenced" in raw.lower()
            continue
        if not code.startswith("script_mart"):
            continue
        if label is None:
            raise ValueError("script_mart sem label em marts.asm")
        args = split_args(code[len("script_mart") :])
        if not args:
            raise ValueError(f"mart vazia: {label}")
        items = []
        for symbol in args:
            if symbol not in symbols:
                raise ValueError(f"item desconhecido em {label}: {symbol}")
            items.append({"key": symbol, "id": symbols[symbol]})
        key = camel_to_snake(label.removesuffix("Text"))
        marts.append(
            {
                "key": key,
                "label": label,
                "name": " ".join(part.capitalize() for part in key.split("_")),
                "unreferenced": unreferenced,
                "items": items,
            }
        )
        label = None
        unreferenced = False

    if len(marts) != 16:
        raise ValueError(f"Esperava 16 lojas, achei {len(marts)}")
    return {"meta": {**META, "count": len(marts)}, "marts": marts}


# --------------------------------------------------------------------------
# Treinadores
# --------------------------------------------------------------------------
def parse_move_choices(path: Path) -> list[list[int]]:
    """Lê `TrainerClassMoveChoiceModifications` (mods 1..4 por classe)."""
    out: list[list[int]] = []
    for raw in read(path).splitlines():
        code = strip_comment(raw).strip()
        if not code.startswith("move_choices"):
            continue
        rest = code[len("move_choices") :].strip()
        out.append([int(v) for v in split_args(rest)] if rest else [])
    return out


def parse_ai_pointers(path: Path) -> list[dict]:
    """Lê `TrainerAIPointers`: usos por Pokémon e rotina de classe."""
    out: list[dict] = []
    for raw in read(path).splitlines():
        code = strip_comment(raw).strip()
        m = re.match(r"dbw\s+(\d+)\s*,\s*(\w+)", code)
        if m:
            out.append({"uses": int(m.group(1)), "routine": m.group(2)})
    return out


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
    move_mods = parse_move_choices(pokered / "data/trainers/move_choices.asm")
    ai_profiles = parse_ai_pointers(pokered / "data/trainers/ai_pointers.asm")

    if not (
        len(classes)
        == len(names)
        == len(money)
        == len(pointers)
        == len(move_mods)
        == len(ai_profiles)
    ):
        raise ValueError(
            f"Treinadores divergentes: classes={len(classes)} nomes={len(names)} "
            f"dinheiro={len(money)} ponteiros={len(pointers)} "
            f"mods={len(move_mods)} ia={len(ai_profiles)}"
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
                "moveChoiceMods": move_mods[index - 1],
                "ai": ai_profiles[index - 1],
            }
        )
    return {"meta": {**META, "count": len(out)}, "classes": out}


# --------------------------------------------------------------------------
# Falas de treinador
# --------------------------------------------------------------------------
def build_trainer_dialogue(
    pokered: Path,
    text_index: tuple[dict[str, list[list[str]]], dict[str, str]],
) -> dict:
    texts, far = text_index
    rows = []
    for path in sorted((pokered / "scripts").glob("*.asm")):
        header: str | None = None
        for raw in path.read_text(encoding="utf-8", errors="ignore").splitlines():
            h = re.match(r"^(\w+):", raw)
            if h:
                header = h.group(1)
            m = re.match(
                r"^\s*trainer\s+(EVENT_\w+)\s*,\s*(\d+)\s*,"
                r"\s*(\w+)\s*,\s*(\w+)\s*,\s*(\w+)",
                raw,
            )
            if not m:
                continue
            event, sight, before_label, end_label, after_label = m.groups()
            before = resolve_text(texts, far, before_label)
            end = resolve_text(texts, far, end_label)
            after = resolve_text(texts, far, after_label)
            if before is None or end is None or after is None:
                raise ValueError(f"Fala ausente em {path.stem}/{event}")
            rows.append(
                {
                    "event": event,
                    "map": path.stem,
                    "header": header,
                    "sight": int(sight),
                    "before": before,
                    "end": end,
                    "after": after,
                }
            )
    if len(rows) != 322:
        raise ValueError(f"Esperava 322 falas de treinador, achei {len(rows)}")
    if len({row["event"] for row in rows}) != len(rows):
        raise ValueError("Evento de treinador duplicado")
    return {"meta": {**META, "count": len(rows)}, "trainers": rows}


# --------------------------------------------------------------------------
# Instâncias de treinador (objetos de mapa)
# --------------------------------------------------------------------------
RIVAL_OBJECT_OVERRIDES = {
    ("OaksLab", "TEXT_OAKSLAB_RIVAL"): ("RIVAL1", 1),
    ("SSAnne2F", "TEXT_SSANNE2F_RIVAL"): ("RIVAL2", 1),
    ("CeruleanCity", "TEXT_CERULEANCITY_RIVAL"): ("RIVAL1", 7),
    ("Route22", "TEXT_ROUTE22_RIVAL1"):
        ("RIVAL1", 4, "trainer_route_22_25_5_rival1"),
    ("Route22", "TEXT_ROUTE22_RIVAL2"):
        ("RIVAL2", 10, "trainer_route_22_25_5_rival2"),
    ("PokemonTower2F", "TEXT_POKEMONTOWER2F_RIVAL"): ("RIVAL2", 4),
    ("SilphCo7F", "TEXT_SILPHCO7F_RIVAL"): ("RIVAL2", 7),
    ("ChampionsRoom", "TEXT_CHAMPIONSROOM_RIVAL"): ("RIVAL3", 1),
}


def parse_object_trainers(pokered: Path) -> list[dict]:
    """Lê `object_event` com `OPP_*` (classe) e o número da party."""
    rows = []
    for path in sorted((pokered / "data/maps/objects").glob("*.asm")):
        map_name = path.stem
        for raw in read(path).splitlines():
            code = strip_comment(raw).strip()
            m = re.match(r"object_event\s+(.*)$", code)
            if not m:
                continue
            args = split_args(m.group(1))
            if len(args) < 6:
                raise ValueError(f"object_event curto em {map_name}: {code}")
            override = RIVAL_OBJECT_OVERRIDES.get((map_name, args[5]))
            if override is not None:
                row = {
                    "map": map_name,
                    "x": asm_int(args[0]),
                    "y": asm_int(args[1]),
                    "sprite": args[2],
                    "text": args[5],
                    "class": override[0],
                    "party": override[1],
                }
                if len(override) > 2:
                    row["id"] = override[2]
                rows.append(row)
                continue
            class_index = next(
                (i for i, a in enumerate(args) if a.startswith("OPP_")), None
            )
            if class_index is None:
                continue
            if class_index + 1 >= len(args):
                raise ValueError(f"treinador sem party em {map_name}: {code}")
            rows.append(
                {
                    "map": map_name,
                    "x": asm_int(args[0]),
                    "y": asm_int(args[1]),
                    "sprite": args[2],
                    "text": args[5],
                    "class": args[class_index][len("OPP_") :],
                    "party": asm_int(args[class_index + 1]),
                }
            )
    return rows


def parse_text_label_map(pokered: Path) -> dict[str, str]:
    """`TEXT_*` -> rótulo do bloco em `scripts/` (via `dw_const`)."""
    out: dict[str, str] = {}
    for path in sorted((pokered / "scripts").glob("*.asm")):
        for raw in read(path).splitlines():
            m = re.match(
                r"dw_const\s+(\w+)\s*,\s*(TEXT_\w+)", strip_comment(raw).strip()
            )
            if m:
                out[m.group(2)] = m.group(1)
    if not out:
        raise ValueError("Nenhum TEXT_* mapeado nos scripts")
    return out


def parse_label_trainer_headers(
    pokered: Path, dialogue_headers: set[str]
) -> dict[str, str]:
    """Rótulo de bloco -> `*TrainerHeaderN` que ele referencia."""
    out: dict[str, str] = {}
    for path in sorted((pokered / "scripts").glob("*.asm")):
        current: str | None = None
        for raw in read(path).splitlines():
            h = re.match(r"^([A-Za-z_]\w*):", raw)
            if h:
                current = h.group(1)
            m = re.search(r"ld hl,\s*(\w+)", strip_comment(raw).strip())
            if not m or current is None:
                continue
            header = m.group(1)
            if header not in dialogue_headers:
                continue
            previous = out.get(current)
            if previous is not None and previous != header:
                raise ValueError(f"Bloco {current} usa dois headers de treinador")
            out[current] = header
    return out


def map_header_to_const(pokered: Path) -> dict[str, str]:
    """Nome do header (ex.: `Route24`) -> constante do mapa (`ROUTE_24`)."""
    out: dict[str, str] = {}
    for path in sorted((pokered / "data/maps/headers").glob("*.asm")):
        match = re.search(
            r"map_header\s+(\w+)\s*,\s*(\w+)", read(path)
        )
        if match:
            out[match.group(1)] = match.group(2)
    return out


def build_trainer_instances(
    pokered: Path, trainers_doc: dict, dialogue_doc: dict
) -> dict:
    """Liga cada objeto de mapa à classe/party e ao evento de treinador."""
    classes = {c["key"]: c for c in trainers_doc["classes"]}
    header_consts = map_header_to_const(pokered)
    dialogue_by_header = {row["header"]: row for row in dialogue_doc["trainers"]}
    text_labels = parse_text_label_map(pokered)
    label_headers = parse_label_trainer_headers(
        pokered, set(dialogue_by_header)
    )

    rows = []
    for obj in parse_object_trainers(pokered):
        label = text_labels.get(obj["text"])
        if label is None:
            raise ValueError(f"Texto de treinador sem bloco: {obj['text']}")
        header = label_headers.get(label)
        dialogue = dialogue_by_header.get(header) if header else None
        const = header_consts.get(obj["map"])
        if const is None:
            raise ValueError(f"Mapa sem header: {obj['map']}")
        row = dict(obj)
        row["mapId"] = re.sub(r"[^a-z0-9]+", "_", const.lower()).strip("_")
        if dialogue is None:
            row.update(
                {
                    "event": None,
                    "sight": None,
                    "before": None,
                    "end": None,
                    "after": None,
                }
            )
        else:
            row.update(
                {
                    "event": dialogue["event"],
                    "sight": dialogue["sight"],
                    "before": dialogue["before"],
                    "end": dialogue["end"],
                    "after": dialogue["after"],
                }
            )

        trainer = classes.get(row["class"])
        if trainer is None:
            raise ValueError(f"Classe de treinador desconhecida: {row['class']}")
        if not (1 <= row["party"] <= len(trainer["parties"])):
            raise ValueError(
                f"Party fora da faixa em {row['map']}/{row['class']}: "
                f"{row['party']}"
            )
        rows.append(row)

    if len(rows) != 340:
        raise ValueError(f"Esperava 340 treinadores de mapa, achei {len(rows)}")
    with_event = [row for row in rows if row["event"]]
    if len(with_event) != 310 or len({r["event"] for r in with_event}) != 310:
        raise ValueError(
            f"Esperava 310 eventos de treinador resolvidos, achei {len(with_event)}"
        )
    if len(rows) - len(with_event) != 30:
        raise ValueError(
            f"Esperava 30 treinadores especiais sem header, achei "
            f"{len(rows) - len(with_event)}"
        )
    return {"meta": {**META, "count": len(rows)}, "trainers": rows}


# --------------------------------------------------------------------------
# Encontros selvagens
# --------------------------------------------------------------------------
def version_filter(text: str, version: str = "RED") -> str:
    """Seleciona os blocos `IF DEF(_RED)` / `IF DEF(_BLUE)` para a versão."""
    version = version.upper()
    stack: list[tuple[bool, bool]] = []
    active = True
    out = []
    for raw in text.splitlines():
        code = strip_comment(raw).strip()
        if re.match(r"IF\s+DEF\(_RED\)", code):
            cond = version == "RED"
            stack.append((active, cond))
            active = active and cond
            continue
        if re.match(r"IF\s+DEF\(_BLUE\)", code):
            cond = version == "BLUE"
            stack.append((active, cond))
            active = active and cond
            continue
        if code.startswith("ELSE"):
            parent, cond = stack[-1] if stack else (True, not active)
            active = parent and not cond
            continue
        if code.startswith("ENDC"):
            active = stack.pop()[0] if stack else True
            continue
        if active:
            out.append(raw)
    return "\n".join(out)


def build_wild(pokered: Path, maps: dict, version: str = "RED") -> dict:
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

    def parse_file(path: Path) -> dict:
        result = {}
        text = version_filter(read(path), version)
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
    return {
        "meta": {**META, "version": version.upper(), "count": len(out)},
        "maps": out,
    }


# --------------------------------------------------------------------------
# Pesca (Old Rod / Good Rod / Super Rod)
# --------------------------------------------------------------------------
def build_fishing(pokered: Path, maps: dict) -> dict:
    """Tabelas de pesca de `data/wild/good_rod.asm` e `super_rod.asm`.

    O `old_rod` é fixo (Magikarp nv5). O `good_rod` sorteia Goldeen/Poliwag
    nv10. O `super_rod` usa um grupo de 2 a 4 espécies por mapa; o motor do
    Red faz rejeição quando o índice sorteado passa do tamanho do grupo, então
    a chance efetiva de fisgada é B/(4+B) e a de "nem uma mordida" 4/(4+B).
    """
    def resolve(symbol: str) -> int:
        if symbol not in maps["symbol_to_dex"]:
            raise ValueError(f"Espécie de pesca desconhecida: {symbol}")
        return maps["symbol_to_dex"][symbol]

    good_text = read(pokered / "data/wild/good_rod.asm")
    good_block = good_text.split("GoodRodMons:", 1)
    if len(good_block) != 2:
        raise ValueError("GoodRodMons ausente em good_rod.asm")
    good_slots = []
    for match in re.finditer(
        r"^\s*db\s+(\d+)\s*,\s*(\w+)", good_block[1], re.M
    ):
        good_slots.append(
            {"level": int(match.group(1)), "species": resolve(match.group(2))}
        )
    if len(good_slots) != 2:
        raise ValueError(f"Good Rod: esperava 2 espécies, achei {len(good_slots)}")

    super_text = read(pokered / "data/wild/super_rod.asm")
    map_entries = re.findall(
        r"^\s*dbw\s+(\w+)\s*,\s*\.(Group\d+)", super_text, re.M
    )
    if not map_entries:
        raise ValueError("SuperRodData sem mapas em super_rod.asm")
    groups: dict[str, list[dict]] = {}
    group_blocks = re.split(r"^\.Group(\d+):", super_text, flags=re.M)
    # group_blocks = [prefix, num, body, num, body, ...]
    for i in range(1, len(group_blocks), 2):
        number = group_blocks[i]
        body = group_blocks[i + 1]
        body = body.split("SuperRodData:", 1)[0]
        count_match = re.search(r"^\s*db\s+(\d+)\s*$", body, re.M)
        if count_match is None:
            raise ValueError(f"grupo {number} sem contagem em super_rod.asm")
        expected = int(count_match.group(1))
        slots = []
        for match in re.finditer(
            r"^\s*db\s+(\d+)\s*,\s*(\w+)", body, re.M
        ):
            slots.append(
                {"level": int(match.group(1)), "species": resolve(match.group(2))}
            )
        if len(slots) != expected:
            raise ValueError(
                f"grupo {number}: esperava {expected} espécies, achei {len(slots)}"
            )
        groups[number] = slots
    if len(groups) != 10:
        raise ValueError(f"esperava 10 grupos de Super Rod, achei {len(groups)}")

    super_maps: dict[str, int] = {}
    for map_const, group_label in map_entries:
        group_number = group_label[len("Group"):]
        if group_number not in groups:
            raise ValueError(f"mapa {map_const}: grupo {group_label} inexistente")
        super_maps[map_const.lower()] = int(group_number)
    if len(super_maps) != len(map_entries):
        raise ValueError("SuperRodData contém mapas duplicados")

    return {
        "meta": {
            **META,
            "count": 3,
            "rodCount": 3,
            "superRodMaps": len(super_maps),
            "superRodGroups": len(groups),
        },
        "rods": {
            "old_rod": {
                "biteRate": 256,
                "slots": [{"level": 5, "species": resolve("MAGIKARP")}],
            },
            "good_rod": {"biteRate": 128, "slots": good_slots},
            "super_rod": {
                "biteRate": 128,
                "groups": {
                    key: groups[key] for key in sorted(groups, key=int)
                },
                "maps": super_maps,
            },
        },
    }


# --------------------------------------------------------------------------
# Iniciais
# --------------------------------------------------------------------------
def build_starters(pokered: Path) -> dict:
    """Os três iniciais, na ordem das Poké Bolas do laboratório do Carvalho.

    `STARTER1..3` vêm de `constants/pokemon_constants.asm`; o `OaksLab.asm`
    oferece Bulbasaur (STARTER3), Charmander (STARTER1) e Squirtle (STARTER2).
    """
    text = read(pokered / "constants/pokemon_constants.asm")
    starters: dict[int, str] = {}
    for number in (1, 2, 3):
        match = re.search(rf"^DEF STARTER{number}\s+EQU\s+(\w+)", text, re.M)
        if match is None:
            raise ValueError(f"STARTER{number} ausente em pokemon_constants.asm")
        starters[number] = match.group(1).lower()
    return {
        "meta": {**META, "count": 3},
        "starters": [starters[3], starters[1], starters[2]],
    }


# --------------------------------------------------------------------------
# Prêmios do Cassino (moedas)
# --------------------------------------------------------------------------
def build_prizes(
    pokered: Path, species_doc: dict, items_doc: dict, version: str = "RED"
) -> dict:
    """Banca de prêmios do Cassino (`data/events/prizes.asm`)."""
    def block(text: str, label: str) -> str:
        match = re.search(
            rf"^{label}:(.*?)(?=^[A-Za-z_]\w*:|\Z)", text, re.M | re.S
        )
        if match is None:
            raise ValueError(f"{label} ausente em prizes.asm")
        return match.group(1)

    species_by_key = {s["key"]: s for s in species_doc["species"]}
    machines = {m["move"]: f"tm{m['number']}" for m in items_doc["machines"]}
    prizes_text = version_filter(read(pokered / "data/events/prizes.asm"), version)
    levels_text = version_filter(
        read(pokered / "data/events/prize_mon_levels.asm"), version
    )

    levels: dict[str, int] = {}
    for symbol, level in re.findall(
        r"db\s+(\w+)\s*,\s*(\d+)", block(levels_text, "PrizeMonLevelDictionary")
    ):
        levels[symbol] = int(level)

    def entries(label: str) -> list[str]:
        return re.findall(r"db\s+(\w+)", block(prizes_text, label))

    def costs(label: str) -> list[int]:
        return [int(c) for c in re.findall(r"bcd2\s+(\d+)", block(prizes_text, label))]

    def mon_vendor(vid: str, text_id: str, entries_label: str, cost_label: str) -> dict:
        species = entries(entries_label)
        prices = costs(cost_label)
        if len(species) != 3 or len(prices) != 3:
            raise ValueError(f"{entries_label}: esperava 3 prêmios")
        out = []
        for symbol, price in zip(species, prices):
            if symbol not in species_by_key or symbol not in levels:
                raise ValueError(f"prêmio: espécie {symbol} desconhecida")
            out.append(
                {
                    "kind": "mon",
                    "species": species_by_key[symbol]["slug"],
                    "level": levels[symbol],
                    "price": price,
                }
            )
        return {"id": vid, "kind": "mon", "textId": text_id, "prizes": out}

    tm_symbols = entries("PrizeMenuTMsEntries")
    tm_prices = costs("PrizeMenuTMsCost")
    if len(tm_symbols) != 3 or len(tm_prices) != 3:
        raise ValueError("PrizeMenuTMs: esperava 3 prêmios")
    tm_prizes = []
    for symbol, price in zip(tm_symbols, tm_prices):
        move = symbol[len("TM_"):] if symbol.startswith("TM_") else symbol
        if move not in machines:
            raise ValueError(f"prêmio: TM {symbol} desconhecida")
        tm_prizes.append({"kind": "tm", "item": machines[move], "price": price})

    vendors = [
        mon_vendor(
            "mon1",
            "TEXT_GAMECORNERPRIZEROOM_PRIZE_VENDOR_1",
            "PrizeMenuMon1Entries",
            "PrizeMenuMon1Cost",
        ),
        mon_vendor(
            "mon2",
            "TEXT_GAMECORNERPRIZEROOM_PRIZE_VENDOR_2",
            "PrizeMenuMon2Entries",
            "PrizeMenuMon2Cost",
        ),
        {
            "id": "tms",
            "kind": "tm",
            "textId": "TEXT_GAMECORNERPRIZEROOM_PRIZE_VENDOR_3",
            "prizes": tm_prizes,
        },
    ]
    return {
        "meta": {**META, "version": version.upper(), "count": len(vendors)},
        "vendors": vendors,
    }


# --------------------------------------------------------------------------
# Trocas dentro do jogo
# --------------------------------------------------------------------------
def build_trades(pokered: Path, species_doc: dict) -> dict:
    """Tabela de trocas NPC (`data/events/trades.asm`) com o `textId` do NPC.

    `TRADE_FOR_*` segue a ordem de `constants/script_constants.asm`; cada
    script que chama `DoInGameTradeDialogue` liga a constante ao texto do NPC
    via `dw_const <Label>, TEXT_...`.
    """
    species_by_key = {s["key"]: s for s in species_doc["species"]}
    order_text = read(pokered / "constants/script_constants.asm")
    order = re.findall(r"^\s*const\s+(TRADE_FOR_\w+)", order_text, re.M)
    rows = []
    pattern = re.compile(
        r'^\s*npctrade\s+(\w+)\s*,\s*(\w+)\s*,\s*(\w+)\s*,\s*"([^"]+)"'
    )
    for raw in read(pokered / "data/events/trades.asm").splitlines():
        match = pattern.match(raw)
        if match is None:
            continue
        give, receive, dialog, nickname = match.groups()
        rows.append((give, receive, dialog, nickname))
    if len(rows) != len(order):
        raise ValueError(f"trades.asm tem {len(rows)} trocas; esperava {len(order)}")

    text_ids: dict[str, str] = {}
    pointer_re = re.compile(r"dw_const\s+(\w+)\s*,\s*(TEXT_\w+)")
    trade_re = re.compile(r"TRADE_FOR_(\w+)")
    label_re = re.compile(r"^([A-Za-z0-9_]+):")
    for path in sorted((pokered / "scripts").glob("*.asm")):
        text = read(path)
        pointers = dict(pointer_re.findall(text))
        current = None
        for raw in text.splitlines():
            label = label_re.match(raw)
            if label:
                current = label.group(1)
            trade = trade_re.search(raw)
            if trade and current in pointers:
                text_ids[trade.group(1)] = pointers[current]

    trades = []
    for const, (give, receive, dialog, nickname) in zip(order, rows):
        short = const[len("TRADE_FOR_"):]
        for key in (give, receive):
            if key not in species_by_key:
                raise ValueError(f"trades.asm: espécie {key} desconhecida")
        trades.append(
            {
                "id": short.lower(),
                "giveSpecies": species_by_key[give]["slug"],
                "receiveSpecies": species_by_key[receive]["slug"],
                "nickname": nickname,
                "dialogSet": dialog[len("TRADE_DIALOGSET_"):].lower(),
                "textId": text_ids.get(short),
            }
        )
    return {"meta": {**META, "count": len(trades)}, "trades": trades}


# --------------------------------------------------------------------------
# Tradução pt-BR (pokeazul-ptbr)
# --------------------------------------------------------------------------
def _decode_pages(pages: list[list[str]]) -> list[list[str]]:
    return [[decode_ptbr_text(line) for line in page] for page in pages]


def build_ptbr_text(
    pokered: Path, ptbr: Path, payloads: dict[str, dict]
) -> dict:
    """Sobrepõe diálogos/Pokédex/nomes com a tradução pt-BR de mesmo layout."""
    text_index = build_text_index(ptbr)
    texts, far = text_index

    canonical = {row["event"]: row for row in payloads["trainer_dialogue.json"]["trainers"]}
    translated = build_trainer_dialogue(ptbr, text_index)["trainers"]
    dialogue = []
    for row in translated:
        base = canonical.get(row["event"], row)
        dialogue.append(
            {
                "event": base["event"],
                "before": _decode_pages(row["before"]),
                "end": _decode_pages(row["end"]),
                "after": _decode_pages(row["after"]),
            }
        )
    dialogue.sort(key=lambda row: row["event"])
    if len(dialogue) != 322:
        raise ValueError(f"Tradução com {len(dialogue)} falas; esperava 322")

    dex_pointers = parse_pointer_list(
        pokered / "data/pokemon/dex_entries.asm", "PokedexEntryPointers"
    )
    dex_blocks = parse_labelled_blocks(
        pokered / "data/pokemon/dex_entries.asm", "DexEntry"
    )
    dex_text: dict[str, list[list[str]]] = {}
    for species in payloads["species.json"]["species"]:
        body = dex_blocks[dex_pointers[species["internalIndex"] - 1]]
        far_label = re.search(r"text_far\s+(\w+)", body)
        if far_label is None:
            raise ValueError(f"Pokédex sem rótulo: {species['key']}")
        pages = resolve_text(texts, far, far_label.group(1))
        if not pages:
            pages = species["dex"]["textPages"]
        dex_text[str(species["dexNumber"])] = _decode_pages(pages)
    if len(dex_text) != 151:
        raise ValueError(f"Tradução com {len(dex_text)} entradas de Pokédex")

    def names_for(rows: list[dict], relative: str) -> dict[str, str]:
        names = parse_quoted_list(ptbr / relative, r'li\s+"([^"]+)"')
        if len(names) < len(rows):
            raise ValueError(f"{relative}: {len(names)} nomes para {len(rows)} itens")
        return {
            row["key"]: decode_ptbr_text(name)
            for row, name in zip(rows, names)
        }

    return {
        "meta": {
            "source": "pokeazul-ptbr",
            "formatVersion": 1,
            "trainerDialogue": len(dialogue),
            "dexText": len(dex_text),
            "moveNames": len(payloads["moves.json"]["moves"]),
            "trainerClassNames": len(payloads["trainers.json"]["classes"]),
        },
        "trainerDialogue": dialogue,
        "dexText": dex_text,
        "moveNames": names_for(payloads["moves.json"]["moves"], "data/moves/names.asm"),
        "trainerClassNames": names_for(
            payloads["trainers.json"]["classes"], "data/trainers/names.asm"
        ),
    }


# --------------------------------------------------------------------------
# Build / check
# --------------------------------------------------------------------------
def build_all(pokered: Path, ptbr: Path | None = None) -> dict[str, str]:
    maps = load_pokemon_maps(pokered)
    text_index = build_text_index(pokered)
    trainers_doc = build_trainers(pokered, maps)
    dialogue_doc = build_trainer_dialogue(pokered, text_index)
    payloads = {
        "species.json": build_species(pokered, maps, text_index),
        "moves.json": build_moves(pokered),
        "battle_anims.json": build_battle_anims(pokered),
        "types.json": build_types(pokered),
        "items.json": build_items(pokered),
        "marts.json": build_marts(pokered),
        "trainers.json": trainers_doc,
        "trainer_dialogue.json": dialogue_doc,
        "trainer_instances.json": build_trainer_instances(
            pokered, trainers_doc, dialogue_doc
        ),
        "fishing.json": build_fishing(pokered, maps),
        "starters.json": build_starters(pokered),
    }
    payloads["wild.json"] = build_wild(pokered, maps, "RED")
    payloads["trades.json"] = build_trades(pokered, payloads["species.json"])
    payloads["prizes.json"] = build_prizes(
        pokered, payloads["species.json"], payloads["items.json"], "RED"
    )
    if ptbr is not None:
        payloads["text_pt.json"] = build_ptbr_text(pokered, ptbr, payloads)
    return {
        name: json.dumps(data, indent=2, ensure_ascii=False) + "\n"
        for name, data in payloads.items()
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pokered", type=Path, required=True)
    parser.add_argument("--ptbr", type=Path)
    parser.add_argument("--out", type=Path, default=Path("assets/data/gen1"))
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()

    if not (args.pokered / "constants/pokemon_constants.asm").exists():
        print(f"pokered inválido: {args.pokered}", file=sys.stderr)
        return 2
    if args.ptbr is not None and not (args.ptbr / "text").is_dir():
        print(f"tradução pt-BR inválida: {args.ptbr}", file=sys.stderr)
        return 2

    rendered = build_all(args.pokered, args.ptbr)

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
