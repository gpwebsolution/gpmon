#!/usr/bin/env python3
"""Gera as paletas de espécies e treinadores do modo COR.

Fontes:
  * `/tmp/pokered/data/sgb/sgb_palettes.asm` — paletas SGB do Red;
  * `/tmp/pokered/data/pokemon/palettes.asm` — `MonsterPalettes` (151 espécies);
  * overrides próprios para espécies icônicas e para as 47 classes de treinador
    (o Red não tem tabela de paleta por treinador).

Saídas versionadas:
  * `assets/data/gen1/species_colors.json`
  * `assets/data/gen1/trainer_colors.json`

Uso:
    python3 tools/generate_palettes.py
    python3 tools/generate_palettes.py --pokered /tmp/pokered
"""
from __future__ import annotations

import argparse
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "assets" / "data" / "gen1"


def _rgb5_to_8(c: int) -> int:
    return (c << 3) | (c >> 2)


def _hex(rgb: tuple[int, int, int]) -> str:
    return "#{:02X}{:02X}{:02X}".format(*rgb)


def _parse_rgb(line: str) -> list[str]:
    nums = [int(x) for x in re.findall(r"\d+", line)[:12]]
    if len(nums) != 12:
        raise ValueError(f"linha RGB inválida: {line}")
    out = []
    for i in range(0, 12, 3):
        r, g, b = (_rgb5_to_8(c) for c in nums[i : i + 3])
        out.append(_hex((r, g, b)))
    return out


def load_sgb_palettes(path: Path) -> dict[str, list[str]]:
    palettes: dict[str, list[str]] = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        m = re.search(r";\s*(PAL_[A-Z0-9_]+)\s*$", line)
        if not m or "RGB" not in line:
            continue
        palettes[m.group(1)] = _parse_rgb(line)
    return palettes


def load_monster_palettes(path: Path, count: int = 151) -> list[str]:
    names: list[str] = []
    for line in path.read_text(encoding="utf-8").splitlines():
        m = re.match(r"\s*db\s+(PAL_[A-Z0-9_]+)", line)
        if m:
            names.append(m.group(1))
    if len(names) != count + 1:
        raise ValueError(
            f"MonsterPalettes: esperava {count + 1} entradas, achei {len(names)}"
        )
    return names[1 : count + 1]


def _luminance(hex_color: str) -> float:
    h = hex_color.lstrip("#")
    r, g, b = (int(h[i : i + 2], 16) for i in (0, 2, 4))
    return 0.299 * r + 0.587 * g + 0.114 * b


def _strict_tones(colors: list[str], label: str) -> list[str]:
    if len(colors) != 4:
        raise ValueError(f"{label}: esperava 4 tons, achei {len(colors)}")
    lums = [_luminance(c) for c in colors]
    if any(lums[i + 1] >= lums[i] for i in range(3)):
        raise ValueError(f"{label}: luminância não decrescente: {colors}")
    return colors


def _shiny(colors: list[str]) -> list[str]:
    """Deriva a paleta shiny girando o matiz e preservando a ordem dos tons."""
    import colorsys

    out: list[str] = []
    for i, color in enumerate(colors):
        h = color.lstrip("#")
        r, g, b = (int(h[j : j + 2], 16) / 255.0 for j in (0, 2, 4))
        hue, light, sat = colorsys.rgb_to_hls(r, g, b)
        if i == 0:
            new = (r, g, b)
        else:
            sat = min(1.0, sat * 1.15 + 0.05)
            new = colorsys.hls_to_rgb((hue + 0.37) % 1.0, light, sat)
        out.append(_hex(tuple(round(c * 255) for c in new)))
    # Se a rotação coincidir com a original (cinzas), clareia/escurece.
    if out == colors:
        out = []
        for i, color in enumerate(colors):
            h = color.lstrip("#")
            r, g, b = (int(h[j : j + 2], 16) for j in (0, 2, 4))
            delta = 14 if i in (1, 2) else 0
            sign = 1 if i == 1 else -1
            out.append(
                _hex(
                    tuple(
                        max(0, min(255, c + sign * delta)) for c in (r, g, b)
                    )
                )
            )
    return out


# Overrides manuais de espécies com paleta SGB pouco representativa ou para
# melhorar a leitura no modo COR (fonte `custom`).
CUSTOM_SPECIES: dict[int, tuple[str, list[str]]] = {
    133: ("EEVEEBROWN", ["#FFF0D8", "#D89A58", "#98582C", "#281810"]),
    124: ("JYNXPINK", ["#FFF0F8", "#E880B0", "#A84080", "#280818"]),
    150: ("MEWTWOPURPLE", ["#FFF0FF", "#C898E0", "#784898", "#200828"]),
}

# Paletas de treinador (o Red não define uma tabela própria; escolhemos por
# classe/arquétipo usando as paletas SGB de criatura como base).
TRAINER_PALETTE_BY_NUMBER: dict[int, str] = {
    1: "PAL_BROWNMON",   # Youngster
    2: "PAL_GREENMON",   # Bug Catcher
    3: "PAL_PINKMON",    # Lass
    4: "PAL_CYANMON",    # Sailor
    5: "PAL_BLUEMON",    # Jr.Trainer♂
    6: "PAL_PINKMON",    # Jr.Trainer♀
    7: "PAL_PURPLEMON",  # PokéManiac
    8: "PAL_GRAYMON",    # Super Nerd
    9: "PAL_BROWNMON",   # Hiker
    10: "PAL_GRAYMON",   # Biker
    11: "PAL_BROWNMON",  # Burglar
    12: "PAL_YELLOWMON", # Engineer
    13: "PAL_PURPLEMON", # Juggler
    14: "PAL_CYANMON",   # Fisherman
    15: "PAL_CYANMON",   # Swimmer
    16: "PAL_BROWNMON",  # Cue Ball
    17: "PAL_YELLOWMON", # Gambler
    18: "PAL_PINKMON",   # Beauty
    19: "PAL_PURPLEMON", # Psychic
    20: "PAL_REDMON",    # Rocker
    21: "PAL_PURPLEMON", # Juggler
    22: "PAL_REDMON",    # Tamer
    23: "PAL_BROWNMON",  # Bird Keeper
    24: "PAL_BROWNMON",  # Blackbelt
    25: "PAL_BLUEMON",   # Rival1
    26: "PAL_BROWNMON",  # Prof.Oak
    27: "PAL_BROWNMON",  # Chief
    28: "PAL_BLUEMON",   # Scientist
    29: "PAL_GRAYMON",   # Giovanni
    30: "PAL_GRAYMON",   # Rocket
    31: "PAL_BLUEMON",   # Cooltrainer♂
    32: "PAL_PINKMON",   # Cooltrainer♀
    33: "PAL_BROWNMON",  # Bruno
    34: "PAL_BROWNMON",  # Brock
    35: "PAL_CYANMON",   # Misty
    36: "PAL_YELLOWMON", # Lt.Surge
    37: "PAL_GREENMON",  # Erika
    38: "PAL_PURPLEMON", # Koga
    39: "PAL_REDMON",    # Blaine
    40: "PAL_PINKMON",   # Sabrina
    41: "PAL_YELLOWMON", # Gentleman
    42: "PAL_BLUEMON",   # Rival2
    43: "PAL_BLUEMON",   # Rival3
    44: "PAL_CYANMON",   # Lorelei
    45: "PAL_PURPLEMON", # Channeler
    46: "PAL_PURPLEMON", # Agatha
    47: "PAL_BLUEMON",   # Lance
}


def generate(pokered: Path) -> None:
    sgb = load_sgb_palettes(pokered / "data" / "sgb" / "sgb_palettes.asm")
    monster = load_monster_palettes(pokered / "data" / "pokemon" / "palettes.asm")
    species_doc = json.loads((DATA / "species.json").read_text(encoding="utf-8"))
    species_raw = species_doc["species"]
    if len(species_raw) != 151:
        raise ValueError(f"species.json: esperava 151, achei {len(species_raw)}")
    by_dex = {int(sp["dexNumber"]): sp for sp in species_raw}

    palettes_out: dict[str, list[str]] = {}
    species_out: list[dict] = []
    for dex in range(1, 152):
        sp = by_dex[dex]
        if dex in CUSTOM_SPECIES:
            name, colors = CUSTOM_SPECIES[dex]
            source = "custom"
        else:
            name = monster[dex - 1]
            colors = sgb[name]
            source = "sgb"
        colors = _strict_tones(colors, f"dex {dex} ({name})")
        palettes_out[name] = colors
        species_out.append(
            {
                "dex": dex,
                "id": sp["slug"],
                "key": sp["key"],
                "name": sp["name"],
                "palette": name,
                "source": source,
                "colors": colors,
                "shiny": _strict_tones(_shiny(colors), f"shiny {dex}"),
            }
        )

    species_doc_out = {
        "meta": {
            "count": len(species_out),
            "source": "pret/pokered data/sgb/sgb_palettes.asm + "
            "data/pokemon/palettes.asm",
            "overrides": len(CUSTOM_SPECIES),
            "description": "4 tons DMG (0 claro → 3 escuro) por espécie; "
            "shiny derivado da paleta normal.",
        },
        "palettes": palettes_out,
        "species": species_out,
    }
    (DATA / "species_colors.json").write_text(
        json.dumps(species_doc_out, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )

    trainers_doc = json.loads((DATA / "trainers.json").read_text(encoding="utf-8"))
    classes = trainers_doc["classes"]
    if len(classes) != 47:
        raise ValueError(f"trainers.json: esperava 47 classes, achei {len(classes)}")
    trainers_out: list[dict] = []
    for cls in classes:
        number = int(cls["id"])
        sgb_name = TRAINER_PALETTE_BY_NUMBER[number]
        colors = _strict_tones(sgb[sgb_name], f"treinador {number}")
        trainers_out.append(
            {
                "number": number,
                "class": cls["key"].lower(),
                "name": cls["name"],
                "palette": sgb_name.removeprefix("PAL_"),
                "source": "custom",
                "colors": colors,
            }
        )

    trainer_doc_out = {
        "meta": {
            "count": len(trainers_out),
            "source": "manual (o Red não tem tabela de paleta por treinador); "
            "cores-base das paletas SGB de criatura",
        },
        "trainers": trainers_out,
    }
    (DATA / "trainer_colors.json").write_text(
        json.dumps(trainer_doc_out, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(
        f"paletas: {len(species_out)} espécies "
        f"({len(CUSTOM_SPECIES)} custom), {len(trainers_out)} treinadores"
    )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pokered", default="/tmp/pokered")
    args = parser.parse_args()
    generate(Path(args.pokered))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
