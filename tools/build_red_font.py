#!/usr/bin/env python3
"""Gera a fonte bitmap do Pokémon Red para toda a UI do jogo.

Lê `gfx/font/font.png`, `font_extra.png` e `font_battle_extra.png` do
`pret/pokered`, compõe os acentos PT-BR a partir das letras base e grava:

  * assets/images/ui/font_red.png  (atlas 8x8, glifos brancos com alpha)
  * assets/data/font_red.json      (retângulo e avanço de cada glifo)

Uso:
    python3 tools/build_red_font.py --pokered /tmp/pokered
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT_IMAGE = ROOT / "assets/images/ui/font_red.png"
OUT_JSON = ROOT / "assets/data/font_red.json"
CELL = 8

# Códigos do charmap do Red ($80..$FF) para os glifos ASCII.
BASE_CODES: dict[str, int] = {
    **{chr(ord("A") + i): 0x80 + i for i in range(26)},
    "(": 0x9A, ")": 0x9B, ":": 0x9C, ";": 0x9D, "[": 0x9E, "]": 0x9F,
    **{chr(ord("a") + i): 0xA0 + i for i in range(26)},
    "é": 0xBA,
    "'": 0xE0,
    "-": 0xE3,
    "?": 0xE6,
    "!": 0xE7,
    ".": 0xE8,
    "▷": 0xEC,
    "▶": 0xED,
    "▼": 0xEE,
    "♂": 0xEF,
    "¥": 0xF0,
    "×": 0xF1,
    "/": 0xF3,
    ",": 0xF4,
    "♀": 0xF5,
    **{str(i): 0xF6 + i for i in range(10)},
}
# Códigos $60..$7F em font_extra.png (grade 16x2 tiles).
EXTRA_CODES: dict[str, int] = {
    "‘": 0x70, "’": 0x71, "“": 0x72, "”": 0x73,
    "·": 0x74, "…": 0x75,
    "┌": 0x79, "─": 0x7A, "┐": 0x7B, "│": 0x7C, "└": 0x7D, "┘": 0x7E,
}

PATTERNS: dict[str, list[str]] = {
    " ": ["........"] * 8,
    '"': [
        ".##.##..",
        ".##.##..",
        ".##.##..",
        "........",
        "........",
        "........",
        "........",
        "........",
    ],
    "#": [
        "..#..#..",
        ".#####..",
        ".#..#...",
        ".#..#...",
        ".#####..",
        "..#..#..",
        "........",
        "........",
    ],
    "$": [
        "...##...",
        "..####..",
        ".#.#....",
        "..###...",
        "...#.#..",
        ".####...",
        "...##...",
        "........",
    ],
    "%": [
        ".#....#.",
        ".#...#..",
        "....#...",
        "...#....",
        "..#.....",
        ".#...#..",
        "#.....#.",
        "........",
    ],
    "&": [
        "..##....",
        ".#..#...",
        "..##....",
        ".#.#.#..",
        "#..##...",
        "#..#.#..",
        ".###.#..",
        "........",
    ],
    "*": [
        "........",
        ".#.#.#..",
        "..###...",
        "#######.",
        "..###...",
        ".#.#.#..",
        "........",
        "........",
    ],
    "+": [
        "........",
        "...#....",
        "...#....",
        ".#####..",
        "...#....",
        "...#....",
        "........",
        "........",
    ],
    "=": [
        "........",
        "........",
        ".#####..",
        "........",
        ".#####..",
        "........",
        "........",
        "........",
    ],
    "<": [
        "....#...",
        "...#....",
        "..#.....",
        ".#......",
        "..#.....",
        "...#....",
        "....#...",
        "........",
    ],
    ">": [
        "..#.....",
        "...#....",
        "....#...",
        ".....#..",
        "....#...",
        "...#....",
        "..#.....",
        "........",
    ],
    "_": [
        "........",
        "........",
        "........",
        "........",
        "........",
        "........",
        ".######.",
        "........",
    ],
    "^": [
        "...#....",
        "..#.#...",
        ".#...#..",
        "........",
        "........",
        "........",
        "........",
        "........",
    ],
    "~": [
        "........",
        "........",
        ".##..#..",
        "#..##...",
        "........",
        "........",
        "........",
        "........",
    ],
    "`": [
        "..#.....",
        "...#....",
        "........",
        "........",
        "........",
        "........",
        "........",
        "........",
    ],
    "{": [
        "...##...",
        "..#.....",
        "..#.....",
        ".#......",
        "..#.....",
        "..#.....",
        "...##...",
        "........",
    ],
    "}": [
        "..##....",
        "....#...",
        "....#...",
        ".....#..",
        "....#...",
        "....#...",
        "..##....",
        "........",
    ],
    "|": [
        "...#....",
        "...#....",
        "...#....",
        "...#....",
        "...#....",
        "...#....",
        "...#....",
        "........",
    ],
    "\\": [
        ".#......",
        "..#.....",
        "...#....",
        "....#...",
        ".....#..",
        "......#.",
        ".......#",
        "........",
    ],
    "@": [
        ".#####..",
        "#.....#.",
        "#.###.#.",
        "#.#.#.#.",
        "#.####..",
        "#.......",
        ".#####..",
        "........",
    ],
    "±": [
        "...#....",
        "...#....",
        ".#####..",
        "...#....",
        "........",
        ".#####..",
        "........",
        "........",
    ],
    "—": [
        "........",
        "........",
        "........",
        ".######.",
        "........",
        "........",
        "........",
        "........",
    ],
    "←": [
        "...#....",
        "..#.....",
        ".######.",
        "..#.....",
        "...#....",
        "........",
        "........",
        "........",
    ],
    "→": [
        "....#...",
        ".....#..",
        ".######.",
        ".....#..",
        "....#...",
        "........",
        "........",
        "........",
    ],
    "↑": [
        "...#....",
        "..###...",
        ".#.#.#..",
        "...#....",
        "...#....",
        "...#....",
        "...#....",
        "........",
    ],
    "↓": [
        "...#....",
        "...#....",
        "...#....",
        "...#....",
        ".#.#.#..",
        "..###...",
        "...#....",
        "........",
    ],
    "○": [
        "..####..",
        ".#....#.",
        "#......#",
        "#......#",
        "#......#",
        "#......#",
        ".#....#.",
        "..####..",
    ],
    "●": [
        "..####..",
        ".######.",
        "########",
        "########",
        "########",
        "########",
        ".######.",
        "..####..",
    ],
    "★": [
        "...#....",
        "...#....",
        ".#####..",
        "..###...",
        ".##.##..",
        ".#...#..",
        "........",
        "........",
    ],
}

ACCENTS = {
    "á": ("a", "acute"), "à": ("a", "grave"), "â": ("a", "circ"),
    "ã": ("a", "tilde"), "ä": ("a", "diaer"),
    "é": ("e", "acute"), "è": ("e", "grave"), "ê": ("e", "circ"),
    "ë": ("e", "diaer"),
    "í": ("i", "acute"), "ì": ("i", "grave"), "î": ("i", "circ"),
    "ï": ("i", "diaer"),
    "ó": ("o", "acute"), "ò": ("o", "grave"), "ô": ("o", "circ"),
    "õ": ("o", "tilde"), "ö": ("o", "diaer"),
    "ú": ("u", "acute"), "ù": ("u", "grave"), "û": ("u", "circ"),
    "ü": ("u", "diaer"),
    "ç": ("c", "cedilla"), "ñ": ("n", "tilde"),
}
for _lower in list(ACCENTS):
    _base, _mark = ACCENTS[_lower]
    ACCENTS[_lower.upper()] = (_base.upper(), _mark)

LOWER_MARKS = {
    "acute": (["....#...", "...##..."], 1),
    "grave": (["...#....", "..##...."], 1),
    "circ": (["...#....", "..###..."], 1),
    "tilde": ([".##..#..", "#..##..."], 1),
    "diaer": (["..#..#..", "..#..#.."], 1),
}
UPPER_MARKS = {
    "acute": "...##...",
    "grave": "..##....",
    "circ": "..####..",
    "tilde": ".##.##..",
    "diaer": "..#..#..",
}
CEDILLA = [
    "........", "........", "........", "........",
    "........", "........", "........", "..##....",
]


def rows_to_grid(rows: list[str]) -> list[list[bool]]:
    return [[c == "#" for c in row] for row in rows]


def grid_to_rows(grid: list[list[bool]]) -> list[str]:
    return ["".join("#" if v else "." for v in row) for row in grid]


def cell_from_sheet(im: Image.Image, index: int, columns: int) -> list[str]:
    x = (index % columns) * CELL
    y = (index // columns) * CELL
    return [
        "".join("#" if im.getpixel((x + c, y + r)) < 128 else "." for c in range(CELL))
        for r in range(CELL)
    ]


def shift_down(rows: list[str], amount: int = 1) -> list[list[bool]]:
    grid = rows_to_grid(rows)
    blank = [[False] * CELL for _ in range(amount)]
    return (blank + grid)[:CELL]


def synthesize_accent(base_rows: list[str], ch: str, mark: str) -> list[str]:
    if mark == "cedilla":
        grid = rows_to_grid(base_rows)
        ced = rows_to_grid(CEDILLA)
        for r in range(CELL):
            for c in range(CELL):
                if ced[r][c]:
                    grid[r][c] = True
        return grid_to_rows(grid)
    is_upper = ch.isupper()
    shifted = shift_down(base_rows, 1)
    if is_upper:
        pattern = UPPER_MARKS[mark]
        for c, bit in enumerate(pattern):
            if bit == "#":
                shifted[0][c] = True
        # Pequeno realce extra na linha 0 para os acentos de 2 traços.
        if mark == "diaer":
            shifted[0] = [c == "#" for c in "..#..#.."]
        if mark == "tilde":
            shifted[0] = [c == "#" for c in ".##.##.."]
    else:
        rows, row_start = LOWER_MARKS[mark]
        for dr, pattern in enumerate(rows):
            for c, bit in enumerate(pattern):
                if bit == "#":
                    shifted[row_start + dr][c] = True
    return grid_to_rows(shifted)


def build_glyphs(pokered: Path) -> dict[str, list[str]]:
    base = Image.open(pokered / "gfx/font/font.png").convert("L")
    extra = Image.open(pokered / "gfx/font/font_extra.png").convert("L")
    battle = Image.open(pokered / "gfx/font/font_battle_extra.png").convert("L")
    glyphs: dict[str, list[str]] = {}
    for ch, code in BASE_CODES.items():
        glyphs[ch] = cell_from_sheet(base, code - 0x80, 16)
    for ch, code in EXTRA_CODES.items():
        glyphs[ch] = cell_from_sheet(extra, code - 0x60, 16)
    # <LV> / <to> / <ID> / № ficam em font_battle_extra a partir do tile $62.
    glyphs["Lv"] = [
        cell_from_sheet(battle, 0x6E - 0x62, 15)[r][0:4]
        + cell_from_sheet(battle, 0x6E - 0x62, 15)[r][4:8]
        for r in range(8)
    ]
    glyphs["№"] = cell_from_sheet(battle, 0x74 - 0x62, 15)
    for ch, rows in PATTERNS.items():
        glyphs[ch] = rows
    for ch, (base_ch, mark) in ACCENTS.items():
        if ch == "é":
            # Mantém o glifo original do Red para o é minúsculo.
            continue
        glyphs[ch] = synthesize_accent(glyphs[base_ch], ch, mark)
    return glyphs


def render(pokered: Path) -> tuple[Image.Image, dict]:
    glyphs = build_glyphs(pokered)
    order = sorted(glyphs)
    columns = 16
    rows = (len(order) + columns - 1) // columns
    atlas = Image.new("RGBA", (columns * CELL, rows * CELL), (0, 0, 0, 0))
    meta: dict[str, dict[str, int]] = {}
    for i, ch in enumerate(order):
        x = (i % columns) * CELL
        y = (i // columns) * CELL
        grid = rows_to_grid(glyphs[ch])
        for r in range(CELL):
            for c in range(CELL):
                if grid[r][c]:
                    atlas.putpixel((x + c, y + r), (255, 255, 255, 255))
        meta[ch] = {"x": x, "y": y, "w": CELL, "h": CELL, "advance": CELL}
    payload = {
        "meta": {
            "source": "pret/pokered gfx/font/font.png + font_extra.png + font_battle_extra.png",
            "generatedBy": "tools/build_red_font.py",
            "cellW": CELL,
            "cellH": CELL,
            "lineHeight": CELL,
            "glyphCount": len(order),
        },
        "image": "assets/images/ui/font_red.png",
        "cellW": CELL,
        "cellH": CELL,
        "lineHeight": CELL,
        "glyphs": meta,
    }
    return atlas, payload


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pokered", type=Path, default=Path("/tmp/pokered"))
    args = parser.parse_args()
    if not (args.pokered / "gfx/font/font.png").is_file():
        raise SystemExit(f"pokered ausente: {args.pokered}")
    atlas, payload = render(args.pokered)
    OUT_IMAGE.parent.mkdir(parents=True, exist_ok=True)
    OUT_JSON.parent.mkdir(parents=True, exist_ok=True)
    atlas.save(OUT_IMAGE)
    OUT_JSON.write_text(
        json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )
    print(
        f"fonte Red: {payload['meta']['glyphCount']} glifos, "
        f"{atlas.width}x{atlas.height} em {OUT_IMAGE}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
