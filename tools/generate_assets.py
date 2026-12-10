#!/usr/bin/env python3
"""Gera todos os sprites pixel art do jogo em assets/images/ (requer Pillow).

Arte no estilo Game Boy / Pokemon Red: paleta curta, contorno preto e formas
chunky. Todas as criaturas sao desenhos originais inspirados no genero.
"""
import os
from PIL import Image, ImageDraw, ImageFilter, ImageFont

from tileset import TILE_NAMES

BASE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(BASE, '..', 'assets', 'images')
BRAND = os.path.join(BASE, '..', 'assets', 'brand')
FONT_BOLD = os.path.join(BASE, '..', 'assets', 'fonts', 'PixelifySans-Bold.ttf')
os.makedirs(os.path.join(OUT, 'creatures'), exist_ok=True)
os.makedirs(os.path.join(OUT, 'chars'), exist_ok=True)
os.makedirs(BRAND, exist_ok=True)

T = (0, 0, 0, 0)
OUTLINE = '#1b241a'


def rgba(h, a=255):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


class Brush:
    def __init__(self, im):
        self.im = im
        self.d = ImageDraw.Draw(im)

    def px(self, x, y, c):
        if 0 <= x < self.im.width and 0 <= y < self.im.height:
            self.im.putpixel((x, y), rgba(c))

    def rect(self, x0, y0, x1, y1, c):
        self.d.rectangle([x0, y0, x1, y1], fill=rgba(c))

    def ell(self, x0, y0, x1, y1, c):
        self.d.ellipse([x0, y0, x1, y1], fill=rgba(c))

    def poly(self, pts, c):
        self.d.polygon(pts, fill=rgba(c))

    def line(self, x0, y0, x1, y1, c, w=1):
        self.d.line([x0, y0, x1, y1], fill=rgba(c), width=w)


def canvas(w, h):
    return Image.new('RGBA', (w, h), T)


def add_outline(im, color=OUTLINE, size=1):
    """Adiciona contorno de 1px em volta da silhueta (alfa dilatado)."""
    alpha = im.split()[3].filter(ImageFilter.MaxFilter(2 * size + 1))
    layer = Image.new('RGBA', im.size, rgba(color))
    layer.putalpha(alpha)
    layer.alpha_composite(im)
    return layer


def outlined(im):
    im = add_outline(im)
    return im, Brush(im)


# ------------------------------------------------------------------- TILES
# ordem importa: os indices vivem em tools/tileset.py (fonte unica)
G_BASE, G_DARK, G_LIGHT = '#8ec66e', '#5a9a44', '#b8e694'
TALL_BASE, TALL_DARK, TALL_LIGHT = '#4e9a3c', '#2f6a24', '#7ac460'
PATH, PATH_D, PATH_L = '#e8d2a2', '#c9ac78', '#f7edcf'
WATER, WATER_D, WATER_L = '#3c8ce8', '#1c4fb0', '#a8d8f8'
TRUNK, TRUNK_D = '#8a5a2a', '#5a3616'
TREE_D, TREE_M, TREE_L = '#1d5c22', '#2f8f38', '#5ac452'


def tile(name):
    im = canvas(16, 16)
    b = Brush(im)

    if name == 'grass':
        b.rect(0, 0, 15, 15, G_BASE)
        for (x, y) in [(1, 4), (5, 2), (9, 7), (13, 4), (3, 11), (7, 13), (11, 10), (14, 14)]:
            b.px(x, y, G_DARK)
            b.px(min(x + 1, 15), y, G_LIGHT)
        for (x, y) in [(2, 8), (10, 1)]:
            b.rect(x, y, x + 1, y, G_DARK)
            b.px(x, y - 1, G_LIGHT)

    elif name == 'tall':
        b.rect(0, 0, 15, 15, TALL_BASE)
        for (x, y) in [(1, 4), (5, 3), (10, 5), (13, 9), (3, 10), (8, 11), (12, 13)]:
            b.rect(x, y, x, y + 4, TALL_DARK)
            b.px(x, y - 1, TALL_LIGHT)
            b.px(min(x + 1, 15), y + 2, TALL_LIGHT)
            b.px(max(x - 1, 0), y + 3, TALL_DARK)

    elif name == 'path':
        b.rect(0, 0, 15, 15, PATH)
        for (x, y) in [(2, 3), (6, 8), (11, 2), (13, 9), (4, 12), (9, 13), (14, 6), (1, 10)]:
            b.px(x, y, PATH_D)
        for (x, y) in [(3, 7), (8, 4), (12, 12), (5, 1)]:
            b.px(x, y, PATH_L)

    elif name == 'water':
        b.rect(0, 0, 15, 15, WATER)
        for (x, y) in [(1, 3), (9, 3), (4, 9), (12, 9), (2, 14)]:
            b.rect(x, y, min(x + 2, 15), y, WATER_L)
            b.px(min(x + 1, 15), y + 1, WATER_D)
        b.px(6, 6, WATER_L)
        b.px(0, 12, WATER_D)

    elif name == 'tree':
        b.rect(0, 0, 15, 15, G_BASE)
        for (x, y) in [(1, 3), (13, 2), (3, 13), (12, 12)]:
            b.px(x, y, G_DARK)
        b.ell(0, 0, 15, 14, OUTLINE)
        b.ell(1, 1, 14, 13, TREE_D)
        b.ell(2, 2, 13, 12, TREE_M)
        b.ell(3, 2, 10, 8, TREE_L)
        b.ell(9, 5, 13, 9, TREE_L)
        b.rect(6, 10, 9, 15, OUTLINE)
        b.rect(7, 10, 8, 15, TRUNK)
        b.px(7, 12, TRUNK_D)

    elif name == 'wall':
        b.rect(0, 0, 15, 15, '#f4e6c4')
        for row, y in enumerate(range(0, 16, 4)):
            b.rect(0, y + 3, 15, y + 3, '#c8b488')
            off = 0 if row % 2 == 0 else 4
            for x in range(off, 16, 8):
                b.rect(x, y, x, y + 2, '#c8b488')
        b.rect(0, 0, 15, 0, '#fff6dc')

    elif name == 'roof':
        b.rect(0, 0, 15, 15, '#d83c3c')
        for y in range(0, 16, 4):
            b.rect(0, y + 3, 15, y + 3, '#9c1c1c')
            for x in range(0, 16, 4):
                b.rect(x, y, x + 2, y + 2, '#f06868')
                b.rect(x + 2, y, x + 2, y + 2, '#b02828')

    elif name == 'door':
        b.rect(0, 0, 15, 15, '#f4e6c4')
        b.rect(0, 0, 15, 1, '#c8b488')
        b.rect(2, 4, 13, 15, OUTLINE)
        b.rect(3, 5, 12, 15, '#7a4a20')
        b.rect(4, 6, 11, 15, '#a06a30')
        b.rect(5, 7, 7, 10, '#8a5624')
        b.rect(8, 7, 10, 10, '#8a5624')
        b.rect(5, 11, 10, 14, '#8a5624')
        b.px(10, 10, '#f8d038')
        b.rect(3, 6, 3, 7, '#404040')

    elif name == 'floor':
        b.rect(0, 0, 15, 15, '#d8c8a0')
        for y in range(0, 16, 4):
            b.rect(0, y, 15, y, '#b8a880')
            off = 0 if (y // 4) % 2 == 0 else 2
            for x in range(off, 16, 8):
                b.rect(x, y, x, y + 3, '#b8a880')
        b.rect(0, 0, 15, 0, '#e8d8b0')

    elif name == 'sign':
        b.rect(0, 0, 15, 15, G_BASE)
        for (x, y) in [(1, 12), (13, 3), (3, 2)]:
            b.px(x, y, G_DARK)
        b.rect(7, 9, 8, 15, OUTLINE)
        b.rect(7, 9, 8, 15, '#8a5a2a')
        b.rect(1, 1, 14, 9, OUTLINE)
        b.rect(2, 2, 13, 8, '#c89850')
        b.rect(2, 2, 13, 2, '#e8c070')
        b.rect(4, 4, 11, 4, '#604020')
        b.rect(4, 6, 10, 6, '#604020')

    elif name == 'flower':
        b.rect(0, 0, 15, 15, G_BASE)
        for (x, y, c) in [(2, 4, '#f06090'), (9, 3, '#f8e048'), (5, 10, '#ffffff'),
                          (12, 9, '#f06090'), (12, 14, '#f8e048')]:
            b.rect(x, y, x + 1, y + 1, c)
            b.px(x, y + 2, G_DARK)

    elif name == 'fence':
        b.rect(0, 0, 15, 15, G_BASE)
        b.rect(0, 5, 15, 6, '#c89850')
        b.rect(0, 10, 15, 11, '#c89850')
        b.rect(0, 5, 15, 5, '#e8c070')
        for x in (2, 8, 14):
            b.rect(x, 3, x + 1, 14, OUTLINE)
            b.rect(x, 4, x + 1, 13, '#a06a30')

    elif name == 'heal':
        b.rect(0, 0, 15, 15, '#d8c8a0')
        b.ell(1, 1, 14, 14, OUTLINE)
        b.ell(2, 2, 13, 13, '#f08098')
        b.ell(3, 3, 12, 12, '#f8b0c0')
        b.rect(7, 4, 8, 11, '#ffffff')
        b.rect(4, 7, 11, 8, '#ffffff')

    elif name == 'rug':
        b.rect(0, 0, 15, 15, '#d8c8a0')
        b.rect(1, 1, 14, 14, OUTLINE)
        b.rect(2, 2, 13, 13, '#4070d0')
        b.rect(4, 4, 11, 11, '#6090f0')
        b.rect(3, 3, 12, 3, '#f8e060')
        b.rect(3, 12, 12, 12, '#f8e060')

    elif name == 'shelf':
        b.rect(0, 0, 15, 15, '#d8c8a0')
        b.rect(0, 0, 15, 15, OUTLINE)
        b.rect(1, 1, 14, 14, '#8a5a2a')
        b.rect(2, 2, 13, 6, '#5a3616')
        b.rect(2, 9, 13, 13, '#5a3616')
        for x, c in [(3, '#d03030'), (6, '#3060d0'), (9, '#30a040'), (11, '#f0c030')]:
            b.rect(x, 3, x + 1, 6, c)
            b.rect(x, 10, x + 1, 13, c)
        b.rect(0, 7, 15, 8, OUTLINE)

    elif name == 'bed':
        b.rect(0, 0, 15, 15, '#d8c8a0')
        b.rect(1, 1, 14, 14, OUTLINE)
        b.rect(1, 1, 14, 2, '#b8b8d8')
        b.rect(1, 6, 14, 14, '#6090f0')
        b.rect(1, 6, 14, 6, '#4060c0')
        b.rect(3, 2, 7, 5, '#ffffff')
        b.rect(8, 2, 12, 5, '#ffffff')

    elif name == 'stairs':
        b.rect(0, 0, 15, 15, '#d8c8a0')
        b.rect(0, 0, 15, 1, '#b8a880')
        b.rect(1, 1, 14, 15, OUTLINE)
        b.rect(2, 2, 13, 14, '#8a5a2a')
        b.rect(2, 2, 13, 2, '#c89850')
        for k in range(4):
            y = 3 + k * 3
            b.rect(2, y, 13, y + 1, '#5a3616')
            b.rect(2, y + 1, 13, y + 2, '#c89850')
        b.rect(3, 13, 12, 14, '#5a3616')

    elif name == 'sand':
        b.rect(0, 0, 15, 15, '#e8d48c')
        for (x, y) in [(1, 3), (6, 1), (11, 4), (14, 8), (4, 10), (9, 12), (13, 14)]:
            b.px(x, y, '#c9ac68')
        for (x, y) in [(3, 6), (8, 7), (12, 11), (2, 13)]:
            b.px(x, y, '#f7e8b0')
        b.rect(0, 15, 15, 15, '#c9ac68')

    elif name == 'cave':
        b.rect(0, 0, 15, 15, '#5a5048')
        for (x, y) in [(1, 2), (5, 4), (9, 1), (13, 6), (3, 9), (8, 11), (12, 13)]:
            b.px(x, y, '#3c342e')
        for (x, y) in [(2, 5), (7, 7), (11, 9), (4, 13)]:
            b.rect(x, y, x + 2, y, '#6e6258')
        b.px(6, 2, '#8a7c70')
        b.px(10, 12, '#8a7c70')

    elif name == 'cave_wall':
        b.rect(0, 0, 15, 15, '#3c342e')
        b.rect(0, 0, 15, 2, '#5a5048')
        for (x, y) in [(1, 4), (6, 3), (11, 5), (3, 8), (8, 9), (13, 11), (5, 13)]:
            b.rect(x, y, x + 2, y + 1, '#2a231f')
        for (x, y) in [(2, 1), (9, 1), (4, 6), (12, 7), (7, 12)]:
            b.px(x, y, '#6e6258')
        b.rect(0, 15, 15, 15, '#1b1714')

    elif name == 'wood':
        b.rect(0, 0, 15, 15, '#b07a42')
        for y in range(0, 16, 4):
            b.rect(0, y, 15, y, '#8a5a2a')
            b.rect(0, y + 1, 15, y + 1, '#c89050')
            off = 0 if (y // 4) % 2 == 0 else 5
            for x in range(off, 16, 10):
                b.rect(x, y + 1, x, y + 3, '#8a5a2a')
        b.px(3, 2, '#d8a868')
        b.px(11, 10, '#d8a868')

    elif name == 'shore':
        b.rect(0, 0, 15, 15, WATER)
        for (x, y) in [(1, 2), (8, 2), (3, 7), (11, 7)]:
            b.rect(x, y, min(x + 2, 15), y, WATER_L)
        b.rect(0, 10, 15, 15, '#e8d48c')
        for x in range(0, 16, 3):
            b.rect(x, 9, x + 1, 10, '#f7e8b0')
        b.rect(0, 15, 15, 15, '#c9ac68')

    elif name == 'shadow':
        for y in range(7):
            alpha = int(96 * (1 - y / 7))
            b.d.rectangle([0, y, 15, y], fill=(0, 0, 0, alpha))
        b.d.rectangle([0, 0, 2, 2], fill=(0, 0, 0, 0))
        b.d.rectangle([13, 0, 15, 2], fill=(0, 0, 0, 0))

    elif name.startswith('path_edge_'):
        mask = int(name.rsplit('_', 1)[1])
        im = tile('path')
        grass = tile('grass')
        if mask & 1:
            im.paste(grass.crop((0, 0, 16, 3)), (0, 0))
        if mask & 2:
            im.paste(grass.crop((0, 13, 16, 16)), (0, 13))
        if mask & 4:
            im.paste(grass.crop((0, 0, 3, 16)), (0, 0))
        if mask & 8:
            im.paste(grass.crop((13, 0, 16, 16)), (13, 0))
        b = Brush(im)
        for (x, y) in [(4, 6), (10, 7), (7, 11)]:
            b.px(x, y, PATH_D)

    return im


sheet = Image.new('RGBA', (16 * len(TILE_NAMES), 16), T)
for i, n in enumerate(TILE_NAMES):
    sheet.paste(tile(n), (i * 16, 0))
sheet.save(os.path.join(OUT, 'tiles.png'))


# -------------------------------------------------------------- PERSONAGENS
# layout: 8 frames lado a lado: down0 down1 up0 up1 left0 left1 right0 right1
def char_frame(dr, fr, cap, brim, hair, shirt, pants, skin, shoe, cross=None, glasses=False):
    im = canvas(16, 16)
    b = Brush(im)
    bob = 1 if fr else 0
    top = 1 + bob

    # pernas (quadro alternado)
    if fr == 0:
        b.rect(5, 12, 6, 15, pants)
        b.rect(8, 12, 9, 15, pants)
        b.rect(5, 15, 6, 15, shoe)
        b.rect(8, 15, 9, 15, shoe)
    else:
        b.rect(5, 12, 6, 14, pants)
        b.rect(8, 12, 9, 15, pants)
        b.rect(5, 14, 6, 14, shoe)
        b.rect(8, 15, 9, 15, shoe)

    # corpo / jaqueta
    b.rect(4, 8 + bob, 11, 12 + bob, shirt)
    # mangas e maos
    b.rect(3, 9 + bob, 4, 12 + bob, shirt)
    b.rect(11, 9 + bob, 12, 12 + bob, shirt)
    b.px(3, 12 + bob, skin)
    b.px(12, 12 + bob, skin)

    # cabeca
    b.ell(4, top, 11, 7 + bob, skin)
    if dr == 'up':
        b.rect(4, top, 11, 7 + bob, hair)
    else:
        b.rect(3, top, 4, 6 + bob, hair)
        b.rect(11, top, 12, 6 + bob, hair)
        b.rect(4, top, 11, top + 1, hair)

    # bone / cabelo
    if cap:
        if dr == 'up':
            b.rect(3, top, 12, top + 2, cap)
        else:
            b.rect(3, top, 12, top + 1, cap)
            b.rect(4, top + 2, 11, top + 2, cap)
        if brim:
            if dr == 'down':
                b.rect(3, top + 2, 12, top + 2, brim)
            elif dr == 'left':
                b.rect(2, top + 1, 4, top + 2, brim)
            elif dr == 'right':
                b.rect(11, top + 1, 13, top + 2, brim)
    else:
        b.rect(4, top, 11, top + 1, hair)

    im, b = outlined(im)

    # rosto
    ey = 5 + bob
    if dr == 'down':
        if glasses:
            b.rect(5, ey, 6, ey, '#151515')
            b.rect(9, ey, 10, ey, '#151515')
        else:
            b.px(6, ey, '#151515')
            b.px(9, ey, '#151515')
        b.rect(7, ey + 2, 8, ey + 2, '#b07050')
    elif dr == 'left':
        b.px(5, ey, '#151515')
    elif dr == 'right':
        b.px(10, ey, '#151515')

    # cruz da enfermeira
    if cross and dr != 'up':
        b.rect(7, 8 + bob, 8, 11 + bob, cross)
        b.rect(5, 9 + bob, 10, 10 + bob, cross)

    return im


def char_sheet(cap, brim, hair, shirt, pants, skin='#f8c898', shoe='#303030',
               cross=None, glasses=False):
    sh = canvas(16 * 8, 16)
    dirs = ['down', 'up', 'left', 'right']
    for di, dr in enumerate(dirs):
        for fr in range(2):
            im = char_frame(dr, fr, cap, brim, hair, shirt, pants, skin, shoe, cross, glasses)
            sh.paste(im, ((di * 2 + fr) * 16, 0))
    return sh


CHARS = {
    'player': dict(cap='#d83c3c', brim='#f4f0e0', hair='#202020', shirt='#d83c3c',
                   pants='#3050a0', shoe='#202020'),
    'player_f': dict(cap='#f0e0f0', brim='#e07090', hair='#a06030', shirt='#f07898',
                     pants='#f8f0f0', shoe='#d83c3c'),
    'rival': dict(cap='#3060c0', brim='#f4f0e0', hair='#a06030', shirt='#3a9a4a',
                  pants='#303030', shoe='#202020'),
    'villager': dict(cap=None, brim=None, hair='#7a4a22', shirt='#3a9a4a',
                     pants='#6a4a2a', shoe='#303030'),
    'nurse': dict(cap='#ffffff', brim='#f0a0b8', hair='#f07898', shirt='#ffffff',
                  pants='#f0f0f0', shoe='#d83c3c', cross='#e03030'),
    'prof': dict(cap=None, brim=None, hair='#c0c0c0', shirt='#ffffff',
                 pants='#7a6a4a', shoe='#303030', glasses=True),
    'trainer': dict(cap='#8040b0', brim='#202020', hair='#202020', shirt='#8040b0',
                    pants='#303030', shoe='#202020'),
}
for n, kw in CHARS.items():
    char_sheet(**kw).save(os.path.join(OUT, 'chars', f'{n}.png'))


# ----------------------------------------------------------------- CRIATURAS
def _eye(b, cx, cy):
    b.ell(cx - 3, cy - 3, cx + 2, cy + 2, '#151515')
    b.rect(cx - 2, cy - 2, cx + 1, cy + 1, '#ffffff')
    b.rect(cx, cy - 1, cx + 1, cy, '#151515')


def _face(b, eyes=(13, 20), cy=8):
    _eye(b, eyes[0], cy)
    _eye(b, eyes[1], cy)


def creature(kind, body, belly, accent, dark, stage, back):
    S = 32
    big = stage == 2
    im = canvas(S, S)
    b = Brush(im)

    if big:
        body_box = (6, 14, 25, 30)
        head_box = (7, 2, 24, 18)
    else:
        body_box = (8, 16, 23, 30)
        head_box = (9, 4, 23, 18)

    # ---- cauda / recursos de fundo
    if kind == 'fire':
        if big:
            b.poly([(20, 22), (29, 16), (31, 23), (23, 27)], body)
            b.poly([(28, 10), (23, 17), (29, 23), (32, 17)], accent)
            b.poly([(28, 13), (26, 18), (29, 21), (30, 16)], '#fff080')
        else:
            b.poly([(20, 24), (27, 20), (29, 25), (23, 28)], body)
            b.poly([(26, 15), (22, 20), (27, 24), (30, 19)], accent)
            b.poly([(26, 17), (25, 20), (27, 22), (28, 18)], '#fff080')

    # ---- pes
    b.ell(9, 27, 14, 31, body)
    b.ell(17, 27, 22, 31, body)

    # ---- corpo + sombra inferior
    b.ell(*body_box, body)
    b.ell(body_box[0] + 1, body_box[1] + (body_box[3] - body_box[1]) * 2 // 3,
          body_box[2] - 1, body_box[3], dark)

    # ---- barriga / casco frontal
    if not back:
        if kind == 'water':
            b.ell(11, 18, 21, 29, belly)
        else:
            b.ell(12, 19, 20, 28, belly)

    # ---- bracos
    b.ell(6, 20, 9, 24, body)
    b.ell(22, 20, 25, 24, body)

    # ---- cabeca
    b.ell(*head_box, body)

    # ---- detalhes por tipo
    if kind == 'fire':
        if not back:
            b.ell(13, 12, 19, 16, belly)
        if big:
            b.poly([(15, 0), (10, 6), (18, 6)], accent)
            b.poly([(15, 2), (12, 6), (17, 6)], '#ffe27a')
            b.poly([(7, 5), (3, 1), (9, 10)], dark)
            b.poly([(24, 5), (28, 1), (22, 10)], dark)
        else:
            b.poly([(16, 2), (12, 7), (19, 7)], accent)
            b.poly([(16, 4), (14, 7), (18, 7)], '#ffe27a')

    elif kind == 'water':
        if big:
            b.poly([(9, 7), (1, 4), (8, 15)], accent)
            b.poly([(22, 7), (30, 4), (23, 15)], accent)
            b.poly([(13, 1), (16, -2), (19, 1)], accent)
        else:
            b.poly([(9, 8), (3, 7), (8, 14)], accent)
            b.poly([(22, 8), (28, 7), (23, 14)], accent)
        if back:
            if big:
                b.ell(8, 12, 23, 29, accent)
                b.ell(11, 14, 20, 26, belly)
            else:
                b.ell(9, 14, 22, 28, accent)
                b.ell(12, 16, 19, 25, belly)

    elif kind == 'grass':
        if big:
            b.poly([(16, 3), (8, 0), (12, 10)], accent)
            b.poly([(16, 3), (24, 0), (20, 10)], accent)
            b.ell(13, 0, 19, 6, accent)
            b.ell(15, 2, 17, 4, '#fff0a0')
        else:
            b.poly([(16, 4), (10, 0), (13, 9)], accent)
            b.poly([(16, 4), (22, 0), (19, 9)], accent)
        if back:
            b.ell(11, 12, 21, 23, accent)
            b.ell(13, 14, 19, 20, belly)

    elif kind == 'electric':
        b.poly([(15, 1), (11, 7), (15, 6), (13, 12), (20, 4), (16, 5), (19, 0)],
               accent)
        b.px(15, 5, '#fff8b0')
        if back:
            b.rect(12, 16, 14, 26, accent)
            b.rect(18, 16, 20, 26, accent)

    elif kind == 'rock':
        b.poly([(8, 6), (4, 10), (9, 13)], accent)
        b.poly([(24, 6), (28, 10), (23, 13)], accent)
        if big:
            b.poly([(5, 16), (1, 22), (7, 26)], dark)
            b.poly([(27, 16), (31, 22), (25, 26)], dark)
            b.rect(13, 12, 19, 13, dark)

    elif kind == 'ice':
        b.poly([(16, 0), (12, 5), (16, 8)], accent)
        b.poly([(16, 0), (20, 5), (16, 8)], '#e8ffff')
        if big:
            b.poly([(6, 8), (2, 3), (9, 14)], accent)
            b.poly([(26, 8), (30, 3), (23, 14)], accent)
        if back:
            b.poly([(12, 14), (16, 24), (20, 14)], accent)

    elif kind == 'flying':
        b.poly([(9, 9), (0, 5), (8, 16)], accent)
        b.poly([(23, 9), (32, 5), (24, 16)], accent)
        b.poly([(17, 12), (23, 14), (17, 15)], '#e0a020')
        if back:
            b.poly([(10, 12), (3, 20), (12, 22)], accent)
            b.poly([(22, 12), (29, 20), (20, 22)], accent)

    else:  # normal
        b.poly([(10, 5), (7, 0), (14, 5)], body)
        b.poly([(22, 5), (25, 0), (18, 5)], body)
        b.poly([(10, 4), (9, 1), (13, 4)], accent)
        b.poly([(22, 4), (23, 1), (19, 4)], accent)

    # ---- contorno
    im, b = outlined(im)

    # ---- rosto (so de frente)
    if not back:
        _face(b, cy=8)
        if kind == 'fire':
            b.rect(15, 14, 17, 14, '#7a3010')
            b.px(14, 13, '#7a3010')
            b.px(18, 13, '#7a3010')
        else:
            if kind == 'water':
                b.rect(15, 14, 17, 14, '#102060')
            elif kind == 'grass':
                b.rect(15, 14, 17, 14, '#1a4a1a')
            else:
                b.rect(15, 14, 17, 14, '#403020')

    # ---- detalhes internos
    if kind == 'water':
        if back:
            if big:
                b.line(16, 14, 16, 27, dark)
                b.line(10, 20, 21, 20, dark)
            else:
                b.line(16, 16, 16, 26, dark)
                b.line(11, 21, 20, 21, dark)
        else:
            b.line(16, 19, 16, 27, dark)
            b.line(12, 23, 20, 23, dark)

    # ---- dedos dos pes
    for fx in (10, 18):
        b.px(fx, 31, dark)

    return im


CREATURES = [
    ('brasito',    'fire',     '#f08030', '#f8d078', '#e03020', '#a04010', 1),
    ('chamarao',   'fire',     '#e05020', '#f8c060', '#ffb020', '#8a2008', 2),
    ('vulcarao',   'fire',     '#c83810', '#f8a040', '#ffd040', '#701800', 2),
    ('gotinha',    'water',    '#4890f0', '#a8d8f8', '#2050c0', '#183070', 1),
    ('marezao',    'water',    '#3060d0', '#90c0f0', '#40d0e0', '#142452', 2),
    ('abissal',    'water',    '#2048a8', '#70a8e8', '#30c8d8', '#0c1c48', 2),
    ('folhinha',   'grass',    '#58b848', '#d0f0a0', '#30a030', '#205820', 1),
    ('florestao',  'grass',    '#389038', '#b8e080', '#e05080', '#104818', 2),
    ('selval',     'grass',    '#287828', '#a8d870', '#f078a0', '#083810', 2),
    ('faisca',     'electric', '#f8d030', '#fff0a0', '#e0a000', '#a07000', 1),
    ('trovoso',    'electric', '#e0b020', '#fff0c0', '#f0e040', '#8a6000', 2),
    ('tempestral', 'electric', '#e8c030', '#fff8d0', '#70d0f0', '#806000', 2),
    ('pedrita',    'rock',     '#a89070', '#d0b898', '#807058', '#605040', 1),
    ('rochedo',    'rock',     '#908070', '#c8b8a0', '#706050', '#504030', 2),
    ('colosso',    'rock',     '#7a7058', '#b8a888', '#605040', '#403828', 2),
    ('pipiu',      'normal',   '#c8a878', '#f0e0c0', '#a07850', '#806040', 1),
    ('gavio',      'normal',   '#a08060', '#d8c0a0', '#704820', '#604030', 2),
    ('ventor',     'flying',   '#b8a8d8', '#e8e0f8', '#8060b0', '#605080', 2),
    ('floco',      'ice',      '#90d8e8', '#d8f8ff', '#50a8c8', '#307890', 1),
    ('geada',      'ice',      '#70b8d8', '#c8f0ff', '#4090b8', '#285878', 2),
    ('avalanche',  'ice',      '#5090b0', '#a8d8e8', '#306880', '#204858', 2),
    ('dracoluz',   'electric', '#f0e060', '#fff8c0', '#70d0ff', '#a08020', 2),
    ('larvinha',   'grass',    '#b078c8', '#e8d0f0', '#60a040', '#503060', 1),
    ('casulito',   'grass',    '#9060b8', '#d8c0e8', '#508838', '#402850', 2),
    ('besouroso',  'rock',     '#685888', '#b8a8d0', '#70a040', '#382848', 2),
    ('mentinho',   'water',    '#c8a0e0', '#f0e0f8', '#7050c0', '#584070', 1),
    ('vidente',    'water',    '#a878d0', '#e8d0f8', '#6040b0', '#483060', 2),
    ('oraculo',    'water',    '#8050b8', '#d8b8f0', '#e0c040', '#382048', 2),
    ('fumacinha',  'flying',   '#a898c8', '#e0d8f0', '#6858a0', '#504868', 1),
    ('assombro',   'flying',   '#8878b8', '#d0c8e8', '#5848a0', '#403858', 2),
    ('espectro',   'flying',   '#6858a8', '#c0b8e0', '#4030a0', '#302848', 2),
    ('brigolino',  'fire',     '#e0a050', '#f8d8a0', '#c06030', '#805020', 1),
    ('lutador',    'fire',     '#c88038', '#f0c080', '#a04820', '#684018', 2),
    ('campeao',    'fire',     '#a86028', '#e8a860', '#803010', '#502810', 2),
    ('toxinho',    'grass',    '#a060b0', '#e0c0e8', '#8040a0', '#502858', 1),
    ('peconhento', 'grass',    '#8040a0', '#d0a8e0', '#602080', '#401848', 2),
    ('venenarca',  'grass',    '#602880', '#c090d8', '#a02070', '#301038', 2),
    ('brisinha',   'flying',   '#b8d0e8', '#e8f0f8', '#78a0d0', '#607890', 1),
    ('vendaval',   'flying',   '#90b0d8', '#d8e8f8', '#5078b8', '#485870', 2),
    ('seixinho',   'rock',     '#b0a088', '#e0d0b8', '#887050', '#685840', 1),
    ('granito',    'rock',     '#887868', '#c8b8a8', '#685040', '#484038', 2),
    ('areinha',    'rock',     '#d8c090', '#f0e0b8', '#b09050', '#887040', 1),
    ('dunazor',    'rock',     '#b89858', '#e0c888', '#907030', '#685020', 2),
    ('nevinha',    'ice',      '#c8e8f0', '#f0faff', '#88c0d8', '#6090a0', 1),
    ('glacial',    'ice',      '#98d0e8', '#e0f8ff', '#60a8c8', '#487080', 2),
    ('chispa',     'electric', '#f8e060', '#fff8b0', '#d0a000', '#a08010', 1),
    ('folhaco',    'grass',    '#78b850', '#d8f0a0', '#408020', '#305818', 1),
    ('braseiro',   'fire',     '#e87830', '#f8c880', '#c03010', '#803010', 1),
    ('marulho',    'water',    '#58a0e0', '#b8d8f8', '#3070c0', '#204870', 1),
    ('pedregulho', 'rock',     '#988878', '#d0c0a8', '#706048', '#504838', 1),
    ('drakito', 'electric', '#f8d030', '#fff0a0', '#e0a000', '#a07000', 1),
    ('drakon', 'electric', '#e0b020', '#fff0c0', '#f0e040', '#8a6000', 2),
    ('dracorei', 'electric', '#e8c030', '#fff8d0', '#70d0f0', '#806000', 2),
    ('toupeirinha', 'rock',   '#b0a088', '#e0d0b8', '#887050', '#685840', 1),
    ('toupeirao', 'rock',   '#a89070', '#d0b898', '#807058', '#605040', 2),
    ('terramole', 'rock',   '#908070', '#c8b8a0', '#706050', '#504030', 2),
    ('morceguinho', 'flying', '#b8d0e8', '#e8f0f8', '#78a0d0', '#607890', 1),
    ('morcegao', 'flying', '#90b0d8', '#d8e8f8', '#5078b8', '#485870', 2),
    ('vampiro', 'flying', '#b8a8d8', '#e8e0f8', '#8060b0', '#605080', 2),
    ('abelhinha', 'flying', '#a898c8', '#e0d8f0', '#6858a0', '#504868', 1),
    ('abelhao', 'flying', '#b8d0e8', '#e8f0f8', '#78a0d0', '#607890', 2),
    ('colmeiao', 'flying', '#90b0d8', '#d8e8f8', '#5078b8', '#485870', 2),
    ('pinguinho', 'water',  '#4890f0', '#a8d8f8', '#2050c0', '#183070', 1),
    ('pinguino', 'water',  '#3060d0', '#90c0f0', '#40d0e0', '#142452', 2),
    ('glacius', 'water',  '#2048a8', '#70a8e8', '#30c8d8', '#0c1c48', 2),
    ('mudinha', 'grass',  '#78b850', '#d8f0a0', '#408020', '#305818', 1),
    ('cogumelo', 'grass',  '#58b848', '#d0f0a0', '#30a030', '#205820', 2),
    ('micelio', 'grass',  '#389038', '#b8e080', '#e05080', '#104818', 2),
    ('carvaozinho', 'fire',   '#c83810', '#f8a040', '#ffd040', '#701800', 1),
    ('carvao', 'fire',   '#e87830', '#f8c880', '#c03010', '#803010', 2),
    ('magmaz', 'fire',   '#f08030', '#f8d078', '#e03020', '#a04010', 2),
    ('pilha', 'electric', '#e0b020', '#fff0c0', '#f0e040', '#8a6000', 1),
    ('bateria', 'electric', '#e8c030', '#fff8d0', '#70d0f0', '#806000', 2),
    ('voltaico', 'electric', '#f8e060', '#fff8b0', '#d0a000', '#a08010', 2),
    ('soninho', 'normal', '#c8a878', '#f0e0c0', '#a07850', '#806040', 1),
    ('sonhador', 'normal', '#a08060', '#d8c0a0', '#704820', '#604030', 2),
    ('onirico', 'normal', '#d8c090', '#f0e0b8', '#b09050', '#887040', 2),
    ('pedrola', 'rock',   '#b0a088', '#e0d0b8', '#887050', '#685840', 1),
    ('brutamontes', 'rock',   '#a89070', '#d0b898', '#807058', '#605040', 2),
    ('titanzinho', 'rock',   '#908070', '#c8b8a0', '#706050', '#504030', 2),
    ('lamparina', 'flying', '#b8d0e8', '#e8f0f8', '#78a0d0', '#607890', 1),
    ('fogofatuo', 'flying', '#90b0d8', '#d8e8f8', '#5078b8', '#485870', 2),
    ('abismo', 'flying', '#b8a8d8', '#e8e0f8', '#8060b0', '#605080', 2),
    ('floquinho', 'ice',    '#70b8d8', '#c8f0ff', '#4090b8', '#285878', 1),
    ('neval', 'ice',    '#5090b0', '#a8d8e8', '#306880', '#204858', 2),
    ('nevascao', 'ice',    '#c8e8f0', '#f0faff', '#88c0d8', '#6090a0', 2),
    ('sementinha', 'grass',  '#58b848', '#d0f0a0', '#30a030', '#205820', 1),
    ('brotoeira', 'grass',  '#389038', '#b8e080', '#e05080', '#104818', 2),
    ('trovore', 'grass',  '#287828', '#a8d870', '#f078a0', '#083810', 2),
    ('peixinho', 'water',  '#58a0e0', '#b8d8f8', '#3070c0', '#204870', 1),
    ('serpente', 'water',  '#4890f0', '#a8d8f8', '#2050c0', '#183070', 2),
    ('leviata', 'water',  '#3060d0', '#90c0f0', '#40d0e0', '#142452', 2),
    ('fortinho', 'normal', '#c8a878', '#f0e0c0', '#a07850', '#806040', 1),
    ('fortao', 'normal', '#a08060', '#d8c0a0', '#704820', '#604030', 2),
    ('gigante', 'normal', '#d8c090', '#f0e0b8', '#b09050', '#887040', 2),
    ('aranhinha', 'grass',  '#389038', '#b8e080', '#e05080', '#104818', 1),
    ('aranhao', 'grass',  '#287828', '#a8d870', '#f078a0', '#083810', 2),
    ('viuva', 'grass',  '#78b850', '#d8f0a0', '#408020', '#305818', 2),
    ('celestio', 'flying', '#b8a8d8', '#e8e0f8', '#8060b0', '#605080', 2),
    ('abismal', 'water',  '#3060d0', '#90c0f0', '#40d0e0', '#142452', 2),
]
for cid, kind, body, belly, acc, dark, stage in CREATURES:
    for back in (False, True):
        im = creature(kind, body, belly, acc, dark, stage, back)
        im.save(os.path.join(OUT, 'creatures', f'{cid}_{"back" if back else "front"}.png'))


# ------------------------------------------------------------------- ITENS
ITEMS_DIR = os.path.join(OUT, 'items')
BADGES_DIR = os.path.join(OUT, 'badges')
os.makedirs(ITEMS_DIR, exist_ok=True)
os.makedirs(BADGES_DIR, exist_ok=True)


def ball(main='#e03030', accent='#f0f0f0'):
    # Gema/cápsula diagonal própria do GPMON (sem esfera bipartida/botão).
    im = canvas(16, 16)
    b = Brush(im)
    b.d.polygon([(8, 0), (15, 6), (11, 15), (5, 15), (1, 6)],
                fill=rgba(OUTLINE))
    b.d.polygon([(8, 2), (13, 6), (10, 13), (6, 13), (3, 6)],
                fill=rgba(main))
    b.d.polygon([(8, 2), (13, 6), (8, 8), (3, 6)], fill=rgba(accent, 220))
    b.line(5, 12, 11, 6, rgba(accent, 180))
    b.d.polygon([(8, 4), (9, 7), (12, 8), (9, 9), (8, 12), (7, 9),
                 (4, 8), (7, 7)], fill=(255, 255, 255, 235))
    return im


def bottle(liquid, cap='#c8c8c8', mark='#ffffff', cross=False):
    im = canvas(16, 16)
    b = Brush(im)
    b.rect(6, 1, 9, 3, '#909090')
    b.rect(6, 1, 9, 2, cap)
    b.rect(5, 3, 10, 4, '#606060')
    b.ell(2, 4, 13, 15, OUTLINE)
    b.ell(3, 5, 12, 14, liquid)
    if cross:
        b.rect(7, 5, 8, 11, mark)
        b.rect(4, 8, 11, 9, mark)
    else:
        b.rect(5, 8, 10, 9, mark)
        b.rect(6, 7, 9, 10, mark)
    b.px(4, 6, '#ffffff')
    return im


def vial(liquid):
    im = canvas(16, 16)
    b = Brush(im)
    b.rect(6, 1, 9, 2, '#909090')
    b.rect(5, 3, 10, 5, OUTLINE)
    b.rect(6, 3, 9, 5, '#d8d8d8')
    b.ell(4, 5, 11, 14, OUTLINE)
    b.ell(5, 6, 10, 13, liquid)
    b.px(6, 8, '#ffffff')
    return im


def revive_icon(color, accent='#ffffff'):
    im = canvas(16, 16)
    b = Brush(im)
    pts = [(8, 1), (10, 6), (15, 7), (11, 10), (13, 15), (8, 12),
           (3, 15), (5, 10), (1, 7), (6, 6)]
    b.poly(pts, OUTLINE)
    pts2 = [(8, 3), (9, 7), (13, 8), (10, 10), (11, 13), (8, 11),
            (5, 13), (6, 10), (3, 8), (7, 7)]
    b.poly(pts2, color)
    b.rect(7, 6, 8, 10, accent)
    b.rect(5, 8, 10, 9, accent)
    return im


def stone(color, light, dark):
    im = canvas(16, 16)
    b = Brush(im)
    b.poly([(2, 11), (4, 4), (9, 2), (14, 6), (13, 12), (7, 15)], OUTLINE)
    b.poly([(3, 11), (5, 5), (9, 3), (13, 7), (12, 11), (7, 14)], color)
    b.poly([(5, 5), (9, 3), (8, 8), (5, 10)], light)
    b.poly([(8, 8), (13, 7), (12, 11), (7, 14)], dark)
    b.px(6, 7, '#ffffff')
    return im


def tm_icon(color, label='TM'):
    im = canvas(16, 16)
    b = Brush(im)
    b.rect(1, 2, 14, 14, OUTLINE)
    b.rect(2, 3, 13, 13, '#404858')
    b.rect(3, 4, 12, 8, color)
    b.rect(3, 4, 12, 5, '#ffffff')
    b.rect(4, 9, 11, 12, '#181c24')
    b.rect(5, 10, 6, 11, '#d8d8d8')
    b.rect(8, 10, 9, 11, '#d8d8d8')
    b.rect(6, 12, 9, 12, '#606878')
    return im


def key(color='#d8b040'):
    im = canvas(16, 16)
    b = Brush(im)
    b.ell(1, 3, 8, 10, OUTLINE)
    b.ell(2, 4, 7, 9, color)
    b.ell(4, 6, 5, 7, OUTLINE)
    b.rect(6, 8, 8, 14, OUTLINE)
    b.rect(7, 8, 7, 14, color)
    b.rect(7, 10, 10, 11, OUTLINE)
    b.rect(7, 10, 10, 10, color)
    b.rect(7, 13, 9, 14, OUTLINE)
    b.rect(7, 13, 9, 13, color)
    return im


def berry(color):
    im = canvas(16, 16)
    b = Brush(im)
    b.poly([(2, 8), (5, 3), (11, 3), (14, 8), (12, 13), (8, 15),
            (4, 13)], OUTLINE)
    b.poly([(3, 8), (6, 4), (10, 4), (13, 8), (11, 12), (8, 14),
            (5, 12)], color)
    b.rect(5, 5, 6, 6, '#ffffff')
    b.rect(8, 2, 8, 4, '#408020')
    b.rect(9, 1, 10, 3, '#408020')
    return im


def item_icon(kind, color):
    if kind == 'ball':
        return ball(color)
    if kind == 'bottle':
        return bottle(color)
    if kind == 'bottle_cross':
        return bottle(color, mark='#ffffff', cross=True)
    if kind == 'vial':
        return vial(color)
    if kind == 'revive':
        return revive_icon(color)
    if kind == 'stone':
        return stone(color, '#ffffff', '#00000030')
    if kind == 'berry':
        return berry(color)
    if kind == 'tm':
        return tm_icon(color)
    if kind == 'key':
        return key(color)
    return bottle(color)


ITEM_ICONS = {
    'potion': ('bottle', '#a050e0'),
    'superpotion': ('bottle', '#7050d0'),
    'hyperpotion': ('bottle', '#e05030'),
    'maxpotion': ('bottle', '#e0a020'),
    'fullrestore': ('bottle_cross', '#f0d040'),
    'antidote': ('vial', '#a060d0'),
    'parlyz_heal': ('vial', '#e0b020'),
    'awakening': ('vial', '#60a0e0'),
    'burn_heal': ('vial', '#e07840'),
    'ice_heal': ('vial', '#70c8e0'),
    'full_heal': ('bottle_cross', '#60c060'),
    'revive': ('revive', '#f0d040'),
    'maxrevive': ('revive', '#f8f060'),
    'pp_up': ('vial', '#40b0a0'),
    'repel': ('bottle_cross', '#8040b0'),
    'super_repel': ('bottle_cross', '#4060c0'),
    'max_repel': ('bottle_cross', '#c04060'),
    'item_hm01': ('tm', '#508040'),
    'item_hm02': ('tm', '#3070e0'),
    'item_hm03': ('tm', '#a06030'),
    'item_hm04': ('tm', '#e0c020'),
    'bicycle': ('key', '#c0c0c8'),
    'rod': ('key', '#b07040'),
    'escape_rope': ('key', '#d8b040'),
    'rare_candy': ('vial', '#e060a0'),
    'ball': ('ball', '#e03030'),
    'ball_great': ('ball', '#3060d0'),
    'ball_ultra': ('ball', '#f0c020'),
    'ball_master': ('ball', '#8040b0'),
    'fire_stone': ('stone', '#e05020'),
    'water_stone': ('stone', '#3070e0'),
    'leaf_stone': ('stone', '#40a040'),
    'chave_vila': ('key', '#d8b040'),
    'oran_berry': ('berry', '#3070e0'),
    'sitrus_berry': ('berry', '#e0b020'),
    'cheri_berry': ('berry', '#e03030'),
    'chesto_berry': ('berry', '#8040b0'),
    'pecha_berry': ('berry', '#e078a0'),
    'rawst_berry': ('berry', '#40a040'),
    'moon_stone': ('stone', '#c0b040'),
    'thunder_stone': ('stone', '#f0d020'),
    'sun_stone': ('stone', '#e08020'),
    'lum_berry': ('berry', '#80e040'),
    'concha_prata': ('key', '#c0d0e0'),
    'escama_azul': ('key', '#3070e0'),
    'pluma_fenix': ('key', '#e05020'),
    'cristal_mar': ('key', '#40c0d0'),
    'carta_marinha': ('key', '#d0c8a0'),
    'amuleto_liga': ('key', '#e0c040'),
}
TM_COLORS = ['#c05030', '#e0b020', '#60b8e0', '#a060d0', '#e07840',
             '#6858a8', '#f0e060', '#c88038', '#a060b0', '#8050b8',
             '#e0a050', '#50a070', '#d06080', '#7090e0', '#c0a030',
             '#4080c0', '#a04070', '#60c0a0', '#d0a060', '#8070d0']
for i, color in enumerate(TM_COLORS, start=1):
    ITEM_ICONS[f'item_tm{i:02d}'] = ('tm', color)

for item_id, (kind, color) in ITEM_ICONS.items():
    item_icon(kind, color).save(os.path.join(ITEMS_DIR, f'{item_id}.png'))

ball().save(os.path.join(OUT, 'ball.png'))
bottle('#a050e0').save(os.path.join(OUT, 'potion.png'))


# ----------------------------------------------------------------- INSIGNIAS
BADGE_COLORS = [
    ('#c05030', '#f0a060'),  # Rocha
    ('#3070e0', '#90c8f8'),  # Onda
    ('#e07830', '#f8c080'),  # Brasa
    ('#40a040', '#a8e080'),  # Folha
    ('#e0c020', '#fff090'),  # Faísca
    ('#a060d0', '#e0c0f8'),  # Vento
    ('#60b8e0', '#c8f0ff'),  # Gelo
    ('#f0d040', '#fff8c0'),  # Liga
]


def badge_icon(main, light):
    im = canvas(16, 16)
    b = Brush(im)
    b.poly([(8, 1), (14, 4), (14, 10), (8, 15), (2, 10), (2, 4)], OUTLINE)
    b.poly([(8, 2), (13, 5), (13, 9), (8, 14), (3, 9), (3, 5)], main)
    b.poly([(8, 3), (12, 5), (12, 7), (8, 8), (4, 7), (4, 5)], light)
    b.rect(7, 8, 8, 12, '#ffffff')
    b.rect(5, 10, 10, 11, '#ffffff')
    b.px(6, 4, '#ffffff')
    return im


for i, (main, light) in enumerate(BADGE_COLORS):
    badge_icon(main, light).save(os.path.join(BADGES_DIR, f'badge_{i}.png'))


# --------------------------------------------------------------- CENARIOS
def battle_bg(theme='grass', height=144):
    themes = {
        'grass': {
            'top': '#fdfae8', 'bot': '#e9f0c8', 'ground': '#e4edc4',
            'hills': ['#d3e4a4', '#c9dd98', '#d3e4a4'],
            'rim': '#3a5a28', 'plat': '#a8d080', 'plat2': '#c8e8a0',
            'speck': ['#5a8a3a', '#8ec66e'],
        },
        'water': {
            'top': '#eaf9ff', 'bot': '#b8e0f8', 'ground': '#a8d8f0',
            'hills': ['#90c8e8', '#78b8e0', '#90c8e8'],
            'rim': '#1c4fb0', 'plat': '#60b8e8', 'plat2': '#a8e0f8',
            'speck': ['#2c78b8', '#60c0f0'],
        },
        'cave': {
            'top': '#2a2028', 'bot': '#4a3a30', 'ground': '#3a3028',
            'hills': ['#4a3a32', '#3a2e28', '#4a3a32'],
            'rim': '#1a1410', 'plat': '#6a5a48', 'plat2': '#8a7a60',
            'speck': ['#5a4a3a', '#7a6a50'],
        },
        'gym': {
            'top': '#e8e0f0', 'bot': '#c8c0d8', 'ground': '#b8b0c8',
            'hills': ['#a8a0b8', '#9890a8', '#a8a0b8'],
            'rim': '#302840', 'plat': '#807898', 'plat2': '#a8a0b8',
            'speck': ['#605870', '#8878a0'],
        },
    }
    p = themes.get(theme, themes['grass'])
    arena = height - 46
    f = arena / 98.0
    im = canvas(160, height)
    b = Brush(im)
    top = rgba(p['top'])
    bot = rgba(p['bot'])
    horizon = max(1, round(60 * f))
    for y in range(horizon):
        t = y / max(1, horizon - 1)
        c = tuple(int(top[k] + (bot[k] - top[k]) * t) for k in range(3)) + (255,)
        b.d.line([(0, y), (159, y)], fill=c)
    b.rect(0, horizon, 159, height - 1, p['ground'])

    # colinas acompanham o horizonte, sem emenda entre céu e chão
    hill_top = horizon - round(8 * f)
    hill_bot = horizon + round(34 * f)
    b.ell(-20, hill_top, 60, hill_bot, p['hills'][0])
    b.ell(50, hill_top - round(2 * f), 130, hill_bot, p['hills'][1])
    b.ell(110, hill_top + round(2 * f), 190, hill_bot, p['hills'][2])

    # plataformas sob os centros dos sprites (34/98 e 64/98 + 32)
    ey = round(arena * 34 / 98 + 32)
    py = round(arena * 64 / 98 + 32)
    b.ell(94, ey - 8, 154, ey + 8, p['rim'])
    b.ell(95, ey - 7, 153, ey + 7, p['plat'])
    b.ell(100, ey - 5, 148, ey + 4, p['plat2'])
    b.ell(0, py - 9, 72, py + 9, p['rim'])
    b.ell(1, py - 8, 71, py + 6, p['plat'])
    b.ell(7, py - 5, 65, py + 3, p['plat2'])

    def sy(y):
        return round(y * f)

    for (x, y) in [(12, 76), (30, 70), (58, 80), (130, 78), (150, 84), (84, 86)]:
        b.px(x, sy(y), p['speck'][0])
        b.px(x + 1, sy(y), p['speck'][1])
    if theme == 'water':
        for y in (64, 72, 80, 88):
            b.line(6, sy(y), 40, sy(y), p['plat'])
            b.line(112, sy(y + 4), 150, sy(y + 4), p['plat'])
    elif theme == 'cave':
        for x, y in [(22, 66), (46, 82), (118, 70), (140, 90)]:
            b.line(x, sy(y), x + 3, sy(y + 4), p['rim'])
            b.line(x + 3, sy(y + 4), x + 6, sy(y + 3), p['rim'])
    elif theme == 'gym':
        for x in range(4, 156, 16):
            b.line(x, sy(62), x, sy(96), p['hills'][1])
    return im


VS_THEMES = {
    # fundo de cada tipo de treinador (cores, faixa diagonal e emblema)
    'rival': {
        'top': '#0c1820', 'bot': '#1d4430', 'band': '#1f5a38',
        'line': '#2f7a4a', 'stage': '#123020', 'accent': '#f4f0e0',
        'glow': '#3a9a4a',
    },
    'leader': {
        'top': '#1a0e0a', 'bot': '#6a2a1a', 'band': '#8a3a1e',
        'line': '#b85a2a', 'stage': '#3a170e', 'accent': '#f8e0a0',
        'glow': '#e08030',
    },
    'elite': {
        'top': '#0e0a1a', 'bot': '#2e1a4a', 'band': '#43286a',
        'line': '#6a4a9a', 'stage': '#1e1230', 'accent': '#e0d0ff',
        'glow': '#9060d0',
    },
    'champion': {
        'top': '#141006', 'bot': '#4a380c', 'band': '#6a5010',
        'line': '#a07a18', 'stage': '#2a2008', 'accent': '#fff8c0',
        'glow': '#e0b020',
    },
    'default': {
        'top': '#0a1018', 'bot': '#1e3450', 'band': '#284a6a',
        'line': '#3a6a90', 'stage': '#142438', 'accent': '#d0f0ff',
        'glow': '#4090c0',
    },
}


def vs_background(theme='default'):
    """Tela de VS 160x144 com fundo próprio por tipo de treinador."""
    p = VS_THEMES.get(theme, VS_THEMES['default'])
    im = canvas(160, 144)
    b = Brush(im)
    top = rgba(p['top'])
    bot = rgba(p['bot'])
    for y in range(144):
        t = y / 143.0
        c = tuple(int(top[k] + (bot[k] - top[k]) * t) for k in range(3)) + (255,)
        b.d.line([(0, y), (159, y)], fill=c)
    # faixa diagonal com bordas claras
    b.poly([(0, 108), (159, 44), (159, 78), (0, 140)], p['band'])
    b.line(0, 107, 159, 43, p['accent'])
    b.line(0, 139, 159, 77, p['accent'])
    # linhas de velocidade no canto superior esquerdo
    for i in range(7):
        x = 4 + i * 9
        b.line(x, 34, x + 26, 6, p['line'])
    for i in range(4):
        y = 54 + i * 9
        b.line(0, y, 40, y - 14, p['line'])
    # emblema/aura atrás do retrato (centro à direita; o retrato cobre o miolo)
    cx, cy = 112, 64
    b.ell(cx - 58, cy - 58, cx + 58, cy + 58, OUTLINE)
    b.ell(cx - 57, cy - 57, cx + 57, cy + 57, p['glow'])
    b.ell(cx - 50, cy - 50, cx + 50, cy + 50, p['band'])
    b.ell(cx - 42, cy - 42, cx + 42, cy + 42, p['glow'])
    b.ell(cx - 35, cy - 35, cx + 35, cy + 35, p['top'])
    for dx, dy in [(-40, -26), (40, -26), (-40, 26), (40, 26),
                   (0, -42), (0, 42), (-44, 0), (44, 0)]:
        b.line(cx, cy, cx + dx, cy + dy, p['accent'])
    # palco na base
    b.rect(0, 112, 159, 143, OUTLINE)
    b.rect(0, 113, 159, 142, p['stage'])
    b.line(0, 119, 159, 119, p['accent'])
    b.line(0, 120, 159, 120, p['line'])
    # brilhos
    for (x, y) in [(8, 8), (18, 24), (30, 12), (42, 30), (10, 44),
                   (60, 10), (150, 12), (144, 30), (120, 8), (152, 96)]:
        b.px(x, y, p['accent'])
    return im


def title_bg():
    im = canvas(160, 144)
    b = Brush(im)
    top = rgba('#060a16')
    bot = rgba('#0e2a52')
    for y in range(144):
        t = y / 143.0
        c = tuple(int(top[k] + (bot[k] - top[k]) * t) for k in range(3)) + (255,)
        b.d.line([(0, y), (159, y)], fill=c)
    for i, (x, y) in enumerate([(12, 16), (30, 8), (52, 22), (74, 10), (98, 19),
                                (120, 7), (142, 17), (24, 34), (88, 38),
                                (150, 33), (8, 52), (66, 56), (136, 50)]):
        b.px(x, y, '#c8f0ff' if i % 3 else '#78c8ff')
        if i % 4 == 0:
            b.px(x - 1, y, '#5090c0')
            b.px(x + 1, y, '#5090c0')
            b.px(x, y - 1, '#5090c0')
            b.px(x, y + 1, '#5090c0')
    glow = Image.new('RGBA', (160, 144), T)
    ImageDraw.Draw(glow).ellipse([86, 8, 150, 72], fill=rgba('#1e78dc', 55))
    im.alpha_composite(glow.filter(ImageFilter.GaussianBlur(10)))
    b.ell(-58, 106, 86, 196, '#04101e')
    b.ell(70, 112, 232, 204, '#051326')
    b.ell(-10, 124, 70, 166, '#030c19')
    return im


def logo_banner(src):
    # Banner completo: usa a arte inteira (Pokebola inclusa), com bordas
    # esfumadas para fundir com o fundo escuro do titulo.
    crop = src.crop(src.getbbox())
    pad = int(max(crop.size) * 0.03)
    banner = Image.new('RGBA', (crop.width + pad * 2, crop.height + pad * 2), T)
    banner.alpha_composite(crop, (pad, pad))

    alpha = Image.new('L', banner.size, 0)
    d = ImageDraw.Draw(alpha)
    m = max(4, int(min(banner.size) * 0.015))
    d.ellipse([m, m, banner.width - 1 - m, banner.height - 1 - m], fill=255)
    alpha = alpha.filter(ImageFilter.GaussianBlur(int(min(banner.size) * 0.05)))
    banner.putalpha(alpha)

    w = 800
    return banner.resize((w, round(banner.height * w / banner.width)), Image.LANCZOS)


def icon_banner(src):
    # Banner largo para o icone adaptativo do Android (texto em destaque).
    crop = src.crop(src.getbbox())
    pad = max(8, int(max(crop.size) * 0.03))
    banner = Image.new('RGBA', (crop.width + pad * 2, crop.height + pad * 2), T)
    banner.alpha_composite(crop, (pad, pad))
    w = 800
    return banner.resize((w, round(banner.height * w / banner.width)), Image.LANCZOS)


def app_icon(src):
    s = 1024
    icon = Image.new('RGBA', (s, s), T)
    d = ImageDraw.Draw(icon)
    top, bot = (5, 9, 20), (10, 30, 62)
    for y in range(s):
        t = y / (s - 1)
        d.line([(0, y), (s, y)],
               fill=tuple(int(top[k] + (bot[k] - top[k]) * t) for k in range(3)) + (255,))
    glow = Image.new('RGBA', (s, s), T)
    gd = ImageDraw.Draw(glow)
    cx, cy, rad = s // 2, int(s * 0.47), int(s * 0.52)
    for r in range(rad, 0, -4):
        a = max(0, int(70 * (1 - r / rad) ** 2))
        gd.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(20, 120, 255, a))
    icon.alpha_composite(glow.filter(ImageFilter.GaussianBlur(24)))
    full = src.crop(src.getbbox())
    lw = int(s * 0.84)
    full = full.resize((lw, round(full.height * lw / full.width)), Image.LANCZOS)
    icon.alpha_composite(full, ((s - lw) // 2, (s - full.height) // 2))
    return icon


def monochrome_icon(banner, size=108):
    """Silhueta branca 'GPMON' para o ícone temático (Android 13+)."""
    im = Image.new('RGBA', (size, size), T)
    d = ImageDraw.Draw(im)
    text = 'GPMON'
    font_size = int(size * 0.34)
    font = ImageFont.truetype(FONT_BOLD, font_size)
    while (font.getbbox(text)[2] - font.getbbox(text)[0] > size * 0.62
           and font_size > 8):
        font_size -= 2
        font = ImageFont.truetype(FONT_BOLD, font_size)
    box = font.getbbox(text)
    tx = (size - (box[2] - box[0])) // 2 - box[0]
    ty = (size - (box[3] - box[1])) // 2 - box[1]
    d.text((tx, ty), text, font=font, fill=(255, 255, 255, 255))
    return im


def write_android_icons(icon, banner):
    res = os.path.join(BASE, '..', 'android', 'app', 'src', 'main', 'res')
    if not os.path.isdir(res):
        return
    for name, scale in {'mdpi': 1.0, 'hdpi': 1.5, 'xhdpi': 2.0,
                        'xxhdpi': 3.0, 'xxxhdpi': 4.0}.items():
        d = os.path.join(res, 'mipmap-' + name)
        os.makedirs(d, exist_ok=True)
        n = round(48 * scale)
        icon.resize((n, n), Image.LANCZOS).save(os.path.join(d, 'ic_launcher.png'))
        fg = Image.new('RGBA', (n * 9 // 4, n * 9 // 4), T)
        glow = Image.new('RGBA', fg.size, T)
        gd = ImageDraw.Draw(glow)
        cx, cy = fg.width // 2, fg.height // 2
        rad = int(fg.width * 0.46)
        for r in range(rad, 0, -2):
            a = max(0, int(85 * (1 - r / rad) ** 1.7))
            gd.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(30, 130, 255, a))
        fg.alpha_composite(glow.filter(ImageFilter.GaussianBlur(max(2, fg.width // 40))))
        fw = max(1, round(fg.width * 0.60))
        fb = banner.resize((fw, round(banner.height * fw / banner.width)), Image.LANCZOS)
        fg.alpha_composite(fb, ((fg.width - fw) // 2, (fg.height - fb.height) // 2))
        fg.save(os.path.join(d, 'ic_launcher_foreground.png'))
        monochrome_icon(banner, fg.width).save(
            os.path.join(d, 'ic_launcher_monochrome.png'))


def write_android_splash(logo):
    """Logo transparente centralizado para o launch screen (px por densidade)."""
    res = os.path.join(BASE, '..', 'android', 'app', 'src', 'main', 'res')
    if not os.path.isdir(res):
        return
    for name, scale in {'mdpi': 1.0, 'hdpi': 1.5, 'xhdpi': 2.0,
                        'xxhdpi': 3.0, 'xxxhdpi': 4.0}.items():
        d = os.path.join(res, 'drawable-' + name)
        os.makedirs(d, exist_ok=True)
        w = round(200 * scale)
        h = max(1, round(logo.height * w / logo.width))
        logo.resize((w, h), Image.LANCZOS).save(
            os.path.join(d, 'splash_logo.png'))


def write_store_assets(icon, logo):
    store = os.path.join(BASE, '..', 'assets', 'store')
    os.makedirs(store, exist_ok=True)
    icon.resize((512, 512), Image.LANCZOS).save(os.path.join(store, 'icon_512.png'))
    im = canvas(1024, 500)
    b = Brush(im)
    top = rgba('#050914')
    bot = rgba('#0a1e3e')
    for y in range(500):
        t = y / 499.0
        c = tuple(int(top[k] + (bot[k] - top[k]) * t) for k in range(3)) + (255,)
        b.d.line([(0, y), (1023, y)], fill=c)
    # linhas diagonais discretas
    for x in range(-100, 1124, 64):
        b.line(x, 500, x + 180, 0, '#0d2a52')
    # halo atrás da criatura
    glow = Image.new('RGBA', (1024, 500), T)
    gd = ImageDraw.Draw(glow)
    for r in range(170, 0, -4):
        a = max(0, int(60 * (1 - r / 170) ** 2))
        gd.ellipse([820 - r, 250 - r, 820 + r, 250 + r], fill=(20, 120, 255, a))
    im.alpha_composite(glow.filter(ImageFilter.GaussianBlur(18)))
    # logo à esquerda e criatura à direita
    lw = 540
    logo_im = logo.resize((lw, round(logo.height * lw / logo.width)), Image.LANCZOS)
    im.alpha_composite(logo_im, (56, (500 - logo_im.height) // 2))
    creature_path = os.path.join(OUT, 'creatures', 'chamarao_front.png')
    if os.path.exists(creature_path):
        sp = Image.open(creature_path).convert('RGBA')
        sp = sp.resize((300, 300), Image.NEAREST)
        im.alpha_composite(sp, (670, 150))
    im.save(os.path.join(store, 'feature_1024x500.png'))


for theme in ('grass', 'water', 'cave', 'gym'):
    battle_bg(theme, height=144).save(
        os.path.join(OUT, f'battle_bg_{theme}.png'))
    battle_bg(theme, height=224).save(
        os.path.join(OUT, f'battle_bg_{theme}_tall.png'))
battle_bg('grass', height=144).save(os.path.join(OUT, 'battle_bg.png'))
for theme in ('rival', 'leader', 'elite', 'champion', 'default'):
    vs_background(theme).save(os.path.join(OUT, f'vs_bg_{theme}.png'))
title_bg().save(os.path.join(OUT, 'title_bg.png'))

# logo e icone do app: usam a arte GPMON original quando disponivel.
brand_path = os.path.join(BRAND, 'gpmon.png')
if os.path.exists(brand_path):
    brand = Image.open(brand_path).convert('RGBA')
    banner = logo_banner(brand)
    banner.save(os.path.join(OUT, 'logo.png'))
    icon = app_icon(brand)
    icon.save(os.path.join(BRAND, 'icon.png'))
    write_android_icons(icon, icon_banner(brand))
    write_android_splash(banner)
    write_store_assets(icon, banner)
else:
    ic = Image.new('RGBA', (64, 64), rgba('#0A1730'))
    d = ImageDraw.Draw(ic)
    d.rounded_rectangle([1, 1, 62, 62], radius=12, outline=rgba('#f8e868'), width=3)
    b48 = ball().resize((48, 48), Image.NEAREST)
    ic.alpha_composite(b48, (8, 8))
    ic.save(os.path.join(BRAND, 'icon.png'))

print('Sprites gerados em', os.path.abspath(OUT))
