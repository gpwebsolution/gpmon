#!/usr/bin/env python3
"""Monta um contact sheet 4x de todos os PNGs em assets/images/fx.

Uso:
    python3 tools/preview_fx.py

Saída: build/fx_preview.png
"""
import os
from PIL import Image, ImageDraw, ImageFont

BASE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(BASE)
SRC = os.path.join(ROOT, 'assets', 'images', 'fx')
OUT_DIR = os.path.join(ROOT, 'build')
OUT = os.path.join(OUT_DIR, 'fx_preview.png')
SCALE = 4
MARGIN = 10
LABEL_H = 12
MAX_W = 1400

os.makedirs(OUT_DIR, exist_ok=True)


def main():
    files = sorted(f for f in os.listdir(SRC) if f.lower().endswith('.png'))
    if not files:
        raise SystemExit('Nenhum PNG em assets/images/fx; rode generate_battle_fx.py')

    try:
        font = ImageFont.load_default()
    except Exception:  # pragma: no cover
        font = None

    tiles = []
    for name in files:
        im = Image.open(os.path.join(SRC, name)).convert('RGBA')
        big = im.resize((im.width * SCALE, im.height * SCALE),
                        Image.Resampling.NEAREST)
        tiles.append((name, big))

    # Layout em linhas.
    rows = []
    row = []
    row_w = MARGIN
    for name, im in tiles:
        w = im.width + MARGIN
        if row and row_w + w > MAX_W:
            rows.append(row)
            row = []
            row_w = MARGIN
        row.append((name, im))
        row_w += w
    if row:
        rows.append(row)

    width = max(
        MARGIN + sum(im.width + MARGIN for _, im in r) for r in rows
    )
    height = MARGIN
    for r in rows:
        height += max(im.height for _, im in r) + LABEL_H + MARGIN

    sheet = Image.new('RGBA', (max(width, MARGIN), height),
                      (24, 32, 24, 255))
    draw = ImageDraw.Draw(sheet)
    y = MARGIN
    for r in rows:
        x = MARGIN
        h = max(im.height for _, im in r)
        for name, im in r:
            sheet.alpha_composite(im, (x, y))
            label = name[:-4]
            draw.text((x, y + h + 1), label, fill=(200, 220, 190, 255),
                      font=font)
            x += im.width + MARGIN
        y += h + LABEL_H + MARGIN

    sheet.convert('RGB').save(OUT)
    print(f'OK: {OUT} ({sheet.width}x{sheet.height}, {len(files)} imagens)')


if __name__ == '__main__':
    main()
