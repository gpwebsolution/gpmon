#!/usr/bin/env python3
"""Gera evidências e galerias das paletas de espécies/treinadores (Fase A).

Lê `assets/data/gen1/species_colors.json` e `trainer_colors.json`, recolore
os PNGs DMG do Red com os mesmos 4 tons usados pelo runtime e grava:
  * `docs/evidencia/paleta_antes_depois.png` (Bulbasaur, Charmander, Squirtle,
    Pikachu, Gengar, Gyarados);
  * `docs/evidencia/paleta_<dex>_<slug>_antes_depois.png` (uma por espécie);
  * `docs/galeria/paletas_pokemon.png` (151 frentes coloridas);
  * `docs/galeria/paletas_treinadores.png` (47 retratos coloridos).

Uso:
    python3 tools/render_palette_evidence.py
"""
from __future__ import annotations

import json
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "assets" / "data" / "gen1"
EVIDENCIA = ROOT / "docs" / "evidencia"
GALERIA = ROOT / "docs" / "galeria"

DMG = [(155, 188, 15), (139, 172, 15), (48, 98, 48), (15, 56, 15)]
EVIDENCE_DEX = [1, 4, 7, 25, 94, 130]


def hex_rgb(value: str) -> tuple[int, int, int]:
    h = value.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def recolor(path: Path, colors: list[tuple[int, int, int]]) -> Image.Image:
    src = Image.open(path).convert("RGBA")
    out = Image.new("RGBA", src.size, (0, 0, 0, 0))
    sp = src.load()
    op = out.load()
    mapping = {tone: colors[i] for i, tone in enumerate(DMG)}
    for y in range(src.height):
        for x in range(src.width):
            r, g, b, a = sp[x, y]
            if a == 0:
                continue
            rgb = mapping.get((r, g, b))
            if rgb is None:
                rgb = min(
                    DMG,
                    key=lambda t: (t[0] - r) ** 2 + (t[1] - g) ** 2 + (t[2] - b) ** 2,
                )
                rgb = mapping[rgb]
            op[x, y] = (*rgb, 255)
    return out


def scale_nearest(im: Image.Image, factor: int) -> Image.Image:
    return im.resize((im.width * factor, im.height * factor), Image.NEAREST)


def cell(im: Image.Image, width: int, height: int, factor: int) -> Image.Image:
    scaled = scale_nearest(im, factor)
    out = Image.new("RGBA", (width, height), (24, 28, 36, 255))
    out.alpha_composite(
        scaled,
        ((width - scaled.width) // 2, (height - scaled.height) // 2),
    )
    return out


def render() -> None:
    species_doc = json.loads((DATA / "species_colors.json").read_text())
    by_dex = {entry["dex"]: entry for entry in species_doc["species"]}
    trainers_doc = json.loads((DATA / "trainer_colors.json").read_text())

    EVIDENCIA.mkdir(parents=True, exist_ok=True)
    GALERIA.mkdir(parents=True, exist_ok=True)

    # Evidência antes/depois das 6 espécies icônicas.
    cell_w, cell_h, factor = 128, 128, 2
    grid = Image.new(
        "RGBA", (cell_w * 4, cell_h * len(EVIDENCE_DEX)), (16, 18, 24, 255)
    )
    for row, dex in enumerate(EVIDENCE_DEX):
        entry = by_dex[dex]
        colors = [hex_rgb(c) for c in entry["colors"]]
        num = f"{dex:03d}"
        front = ROOT / f"assets/images/pokemon/front/{num}.png"
        back = ROOT / f"assets/images/pokemon/back/{num}.png"
        f_before = Image.open(front).convert("RGBA")
        b_before = Image.open(back).convert("RGBA")
        f_after = recolor(front, colors)
        b_after = recolor(back, colors)
        images = [f_before, b_before, f_after, b_after]
        for col, im in enumerate(images):
            grid.alpha_composite(
                cell(im, cell_w, cell_h, factor), (col * cell_w, row * cell_h)
            )
        pair = Image.new("RGBA", (cell_w * 4, cell_h), (16, 18, 24, 255))
        for col, im in enumerate(images):
            pair.alpha_composite(cell(im, cell_w, cell_h, factor), (col * cell_w, 0))
        pair.save(EVIDENCIA / f"paleta_{num}_{entry['id']}_antes_depois.png")
    grid.save(EVIDENCIA / "paleta_antes_depois.png")

    # Galeria das 151 frentes coloridas (16 colunas × 10 linhas).
    g_factor = 2
    tile = 56 * g_factor
    cols = 16
    rows = (151 + cols - 1) // cols
    gallery = Image.new(
        "RGBA", (cols * tile, rows * tile), (24, 28, 36, 255)
    )
    for dex in range(1, 152):
        entry = by_dex[dex]
        colors = [hex_rgb(c) for c in entry["colors"]]
        path = ROOT / f"assets/images/pokemon/front/{dex:03d}.png"
        colored = scale_nearest(recolor(path, colors), g_factor)
        x = ((dex - 1) % cols) * tile
        y = ((dex - 1) // cols) * tile
        gallery.alpha_composite(colored, (x, y))
    gallery.save(GALERIA / "paletas_pokemon.png")

    # Galeria dos 47 retratos coloridos (8 colunas × 6 linhas).
    t_factor = 2
    t_tile = 56 * t_factor
    t_cols = 8
    t_rows = (len(trainers_doc["trainers"]) + t_cols - 1) // t_cols
    t_gallery = Image.new(
        "RGBA", (t_cols * t_tile, t_rows * t_tile), (24, 28, 36, 255)
    )
    for entry in trainers_doc["trainers"]:
        number = entry["number"]
        colors = [hex_rgb(c) for c in entry["colors"]]
        path = ROOT / f"assets/images/trainers/{number:03d}.png"
        colored = scale_nearest(recolor(path, colors), t_factor)
        x = ((number - 1) % t_cols) * t_tile
        y = ((number - 1) // t_cols) * t_tile
        t_gallery.alpha_composite(colored, (x, y))
    t_gallery.save(GALERIA / "paletas_treinadores.png")

    print("evidências e galerias de paleta geradas")


if __name__ == "__main__":
    render()
