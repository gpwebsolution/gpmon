#!/usr/bin/env python3
"""Gera os ícones 16x16 das bagas da F33-T3."""
import os
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'images', 'items')
OUTLINE = '#303030'
BERRIES = {
    'oran_berry': '#3070e0',
    'sitrus_berry': '#e0b020',
    'cheri_berry': '#e03030',
    'chesto_berry': '#8040b0',
    'pecha_berry': '#e078a0',
    'rawst_berry': '#40a040',
}

BODY = [(2, 8), (5, 3), (11, 3), (14, 8), (12, 13), (8, 15), (4, 13)]


def inside(px, py):
    hit = False
    n = len(BODY)
    for i in range(n):
        x1, y1 = BODY[i]
        x2, y2 = BODY[(i + 1) % n]
        if (y1 > py) != (y2 > py):
            x = (x2 - x1) * (py - y1) / (y2 - y1) + x1
            if px < x:
                hit = not hit
    return hit


def rgb(value):
    value = value.lstrip('#')
    return tuple(int(value[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def icon(color):
    im = Image.new('RGBA', (16, 16), (0, 0, 0, 0))
    px = im.load()
    color = rgb(color)
    outline = rgb(OUTLINE)
    for y in range(16):
        for x in range(16):
            if inside(x + 0.5, y + 0.5):
                px[x, y] = color if 4 <= y <= 13 else outline
    for y in range(16):
        for x in range(16):
            if (x, y) in [(5, 5), (6, 5), (5, 6)]:
                px[x, y] = rgb('#ffffff')
    px[8, 2] = rgb('#408020')
    px[8, 3] = rgb('#408020')
    px[9, 1] = rgb('#408020')
    px[9, 2] = rgb('#408020')
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    for item_id, color in BERRIES.items():
        icon(color).save(os.path.join(OUT, f'{item_id}.png'))


if __name__ == '__main__':
    main()
