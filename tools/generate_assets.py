#!/usr/bin/env python3
"""Gera todos os sprites pixel art do jogo em assets/images/ (requer Pillow).

Arte no estilo Game Boy / Pokemon Red: paleta curta, contorno preto e formas
chunky. Todas as criaturas sao desenhos originais inspirados no genero.
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

from tileset import TILE_NAMES

# `--only=creatures` permite regenerar apenas os sprites das criaturas sem
# reescrever tiles, itens, fundos ou a marca. Sem a flag, gera tudo.
_ONLY = set()
for _arg in sys.argv[1:]:
    if _arg.startswith('--only='):
        _ONLY.update(_arg.split('=', 1)[1].split(','))

BASE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(BASE, '..', 'assets', 'images')
BRAND = os.path.join(BASE, '..', 'brand')
FONT_BOLD = os.path.join(BASE, '..', 'assets', 'fonts', 'PixelifySans-Bold.ttf')
os.makedirs(os.path.join(OUT, 'creatures'), exist_ok=True)
os.makedirs(os.path.join(OUT, 'chars'), exist_ok=True)
os.makedirs(BRAND, exist_ok=True)

T = (0, 0, 0, 0)
OUTLINE = '#1b241a'


def rgba(h, a=255):
    if isinstance(h, tuple):
        if len(h) == 4:
            return h
        if len(h) == 3:
            return (h[0], h[1], h[2], a)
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


# --------------------------------------------------------- CRIATURAS v2
# Desenhos por silhueta: cada especie tem corpo, pose e proporcao proprios,
# para ser reconhecida mesmo toda preta. As evolucoes mantem tracos da forma
# anterior (chama, gota, folha, orelhas) porem maiores.
#
# As especies que ainda nao receberam desenho proprio caem no `creature()`
# generico acima. O lote atual cobre os iniciais e a primeira rota.


def _eyes(b, xs, cy):
    for cx in xs:
        _eye(b, cx, cy)


def _spark_eyes(b, xs, cy):
    """Olhos eletricos: pupila clara e brilho no canto."""
    for cx in xs:
        b.ell(cx - 2, cy - 2, cx + 1, cy + 1, '#151515')
        b.rect(cx - 1, cy - 1, cx, cy, '#fff8b0')
        b.px(cx, cy - 1, '#ffffff')


def draw_brasito(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # cauda e chama
    b.poly([(21, 22), (28, 19), (29, 24), (22, 27)], body)
    b.poly([(27, 14), (23, 19), (27, 25), (31, 20)], accent)
    b.poly([(28, 17), (26, 20), (28, 23), (30, 19)], '#fff2a0')
    # patas
    b.ell(9, 25, 14, 31, body)
    b.ell(18, 25, 23, 31, body)
    b.px(10, 31, dark)
    b.px(20, 31, dark)
    # corpo
    b.ell(8, 14, 24, 29, body)
    b.ell(10, 24, 22, 29, dark)
    b.ell(12, 19, 21, 28, belly)
    # bracinhos
    b.ell(7, 18, 10, 23, body)
    b.ell(22, 18, 25, 23, body)
    # cabeca
    b.ell(10, 5, 23, 18, body)
    b.ell(13, 12, 20, 17, belly)
    # crista de chama na cabeca
    b.poly([(16, 6), (11, 0), (16, 4)], accent)
    b.poly([(16, 6), (21, 0), (17, 4)], accent)
    b.poly([(16, 5), (14, 2), (16, 4)], '#fff2a0')
    im, b = outlined(im)
    if not back:
        _eyes(b, (13, 20), 10)
        b.rect(15, 14, 17, 14, '#7a3010')
    else:
        # crista dorsal visivel por tras
        b.poly([(12, 14), (15, 8), (18, 14)], accent)
        b.poly([(14, 13), (16, 10), (17, 13)], '#fff2a0')
    return im


def draw_chamarao(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # cauda com chama grande
    b.poly([(20, 21), (30, 16), (31, 23), (23, 28)], body)
    b.poly([(27, 10), (21, 17), (26, 25), (31, 18)], accent)
    b.poly([(27, 14), (24, 18), (27, 22), (29, 17)], '#fff2a0')
    # patas
    b.rect(7, 26, 12, 31, body)
    b.rect(19, 26, 24, 31, body)
    b.px(8, 31, dark)
    b.px(22, 31, dark)
    # corpo
    b.ell(5, 13, 26, 30, body)
    b.ell(7, 24, 24, 30, dark)
    b.ell(10, 18, 22, 29, belly)
    # bracos
    b.ell(3, 17, 8, 24, body)
    b.ell(24, 17, 29, 24, body)
    # cabeca
    b.ell(8, 3, 24, 17, body)
    b.ell(12, 11, 21, 17, belly)
    # jubao de chamas nos ombros
    b.poly([(8, 8), (1, 5), (5, 13), (9, 15)], accent)
    b.poly([(24, 8), (31, 5), (27, 13), (23, 15)], accent)
    b.poly([(16, 4), (12, 0), (16, 3)], accent)
    b.poly([(16, 4), (21, 0), (17, 3)], accent)
    b.poly([(16, 4), (15, 2), (17, 3)], '#fff2a0')
    im, b = outlined(im)
    if not back:
        _eyes(b, (13, 20), 9)
        b.line(12, 12, 16, 13, dark)
        b.line(20, 12, 17, 13, dark)
        b.rect(15, 14, 18, 14, '#7a3010')
    else:
        b.poly([(10, 14), (16, 8), (22, 14)], accent)
        b.poly([(13, 13), (16, 10), (19, 13)], '#fff2a0')
        b.poly([(8, 18), (4, 12), (10, 16)], accent)
        b.poly([(24, 18), (28, 12), (22, 16)], accent)
    return im


def draw_vulcarao(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # cauda
    b.poly([(22, 22), (30, 19), (30, 26), (24, 29)], body)
    b.poly([(28, 16), (25, 21), (29, 25), (31, 20)], accent)
    # patas robustas
    b.ell(4, 25, 13, 31, body)
    b.ell(19, 25, 28, 31, body)
    b.px(5, 31, dark)
    b.px(8, 31, dark)
    b.px(24, 31, dark)
    b.px(27, 31, dark)
    # corpo largo
    b.ell(3, 14, 29, 30, body)
    b.ell(5, 25, 27, 30, dark)
    b.ell(9, 21, 23, 29, belly)
    # bracos com garras
    b.ell(1, 17, 8, 25, body)
    b.ell(24, 17, 31, 25, body)
    b.poly([(1, 24), (0, 28), (3, 25)], '#f0f0e0')
    b.poly([(31, 24), (32, 28), (29, 25)], '#f0f0e0')
    # corcova de vulcao
    b.poly([(7, 12), (3, 4), (14, 2), (23, 2), (29, 7), (24, 12)], dark)
    b.poly([(9, 11), (5, 5), (15, 4), (22, 4), (27, 8), (22, 11)], accent)
    b.ell(13, 2, 20, 6, '#3a1a10')
    b.px(14, 4, '#ffb020')
    b.px(18, 4, '#ff4020')
    b.line(16, 6, 15, 12, '#ff4020')
    # cabeca
    b.ell(7, 5, 25, 18, body)
    b.ell(12, 12, 21, 17, belly)
    # chifres
    b.poly([(8, 7), (2, 2), (10, 13)], accent)
    b.poly([(24, 7), (30, 2), (22, 13)], accent)
    im, b = outlined(im)
    if not back:
        _eyes(b, (12, 21), 10)
        b.line(10, 13, 14, 14, dark)
        b.line(23, 13, 19, 14, dark)
        b.rect(15, 14, 18, 15, '#3a1a10')
        b.poly([(14, 15), (19, 15), (18, 17), (15, 17)], '#f0f0e0')
    else:
        # cratera em chamas nas costas
        b.ell(11, 6, 22, 13, '#3a1a10')
        b.poly([(12, 8), (16, 4), (20, 8), (18, 12), (14, 12)], accent)
        b.poly([(15, 8), (17, 6), (18, 9), (16, 11)], '#ffb020')
        b.line(16, 13, 16, 22, '#ff4020')
        b.line(12, 16, 20, 20, dark)
    return im


def draw_gotinha(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # cauda/nadadeira
    b.poly([(18, 24), (27, 20), (26, 27), (19, 29)], accent)
    b.line(20, 25, 25, 23, dark)
    # corpo em gota
    b.poly([(16, 4), (8, 16), (9, 25), (16, 30), (23, 25), (24, 16)], body)
    b.ell(9, 17, 23, 30, body)
    # sombra e barriga
    b.ell(11, 24, 21, 30, dark)
    b.poly([(16, 12), (12, 19), (12, 25), (16, 28), (20, 25), (20, 19)], belly)
    # nadadeiras laterais
    b.poly([(9, 18), (2, 15), (7, 23)], accent)
    b.poly([(23, 18), (30, 15), (25, 23)], accent)
    # brilho da gota
    b.px(13, 9, '#ffffff')
    b.px(12, 11, '#d8f8ff')
    im, b = outlined(im)
    if not back:
        b.ell(11, 17, 15, 21, '#151515')
        b.ell(18, 17, 22, 21, '#151515')
        b.rect(12, 17, 14, 19, '#ffffff')
        b.rect(19, 17, 21, 19, '#ffffff')
        b.rect(13, 18, 14, 19, '#151515')
        b.rect(20, 18, 21, 19, '#151515')
        b.rect(15, 23, 17, 23, '#102060')
    else:
        b.poly([(16, 6), (13, 9), (16, 12), (19, 9)], accent)
        b.line(16, 13, 16, 24, dark)
    return im


def draw_marezao(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # cauda em leque
    b.poly([(22, 17), (31, 9), (27, 19), (31, 27)], accent)
    b.line(24, 18, 29, 12, dark)
    b.line(24, 20, 29, 24, dark)
    # corpo de peixe
    b.ell(4, 13, 25, 29, body)
    b.ell(7, 21, 23, 29, dark)
    b.ell(9, 18, 22, 28, belly)
    # nadadeira dorsal
    b.poly([(9, 14), (14, 4), (21, 14)], accent)
    b.line(14, 7, 13, 13, dark)
    # nadadeira peitoral
    b.poly([(6, 20), (0, 17), (5, 26)], accent)
    # escamas
    for x in (12, 16, 20):
        b.line(x, 20, x - 2, 23, dark)
    im, b = outlined(im)
    if not back:
        b.ell(8, 17, 12, 21, '#151515')
        b.ell(19, 16, 23, 20, '#151515')
        b.rect(9, 17, 11, 19, '#ffffff')
        b.rect(20, 16, 22, 18, '#ffffff')
        b.rect(10, 18, 11, 19, '#102060')
        b.rect(21, 17, 22, 18, '#102060')
        b.rect(11, 24, 15, 24, '#102060')
    else:
        b.poly([(10, 15), (16, 8), (22, 15)], accent)
        b.line(16, 10, 16, 20, dark)
    return im


def draw_abissal(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # cauda
    b.poly([(23, 18), (31, 10), (28, 19), (31, 27)], accent)
    b.line(25, 19, 30, 13, dark)
    b.line(25, 21, 30, 25, dark)
    # corpo alongado
    b.ell(2, 14, 25, 28, body)
    b.ell(4, 21, 23, 28, dark)
    b.ell(7, 18, 21, 27, belly)
    # espinhos dorsais
    b.poly([(7, 14), (8, 7), (12, 14)], accent)
    b.poly([(13, 13), (15, 6), (18, 13)], accent)
    b.poly([(19, 14), (21, 8), (23, 15)], accent)
    # mandibula e dentes
    b.poly([(2, 21), (11, 21), (9, 28), (3, 28)], belly)
    for x in (4, 7, 10):
        b.poly([(x, 21), (x + 1, 25), (x + 2, 21)], '#f0f0e0')
    # isca luminosa
    b.line(11, 14, 11, 6, dark)
    b.ell(8, 1, 15, 7, accent)
    b.ell(10, 2, 13, 5, '#e8ffff')
    b.px(11, 3, '#ffffff')
    im, b = outlined(im)
    if not back:
        b.ell(6, 17, 11, 22, '#151515')
        b.rect(7, 18, 9, 20, '#fff8b0')
        b.rect(8, 19, 9, 20, '#151515')
        b.line(3, 24, 9, 24, '#102060')
    else:
        b.poly([(5, 15), (10, 9), (15, 15)], accent)
        b.line(11, 7, 11, 14, dark)
        b.ell(8, 1, 15, 7, accent)
                         
    return im


def draw_folhinha(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # folha grande na cabeca
    b.poly([(16, 15), (3, 6), (5, 12), (13, 17)], accent)
    b.line(6, 9, 15, 15, dark)
    b.line(9, 9, 15, 13, dark)
    # haste
    b.line(16, 8, 16, 15, dark)
    # corpo
    b.ell(9, 15, 23, 29, body)
    b.ell(11, 24, 21, 29, dark)
    b.ell(12, 20, 20, 28, belly)
    # pezinhos
    b.ell(9, 27, 14, 31, body)
    b.ell(18, 27, 23, 31, body)
    # bracinhos-folha
    b.poly([(9, 20), (4, 17), (7, 24)], accent)
    b.poly([(23, 20), (28, 17), (25, 24)], accent)
    im, b = outlined(im)
    if not back:
        _eyes(b, (13, 20), 21)
        b.rect(15, 25, 17, 25, '#1a4a1a')
    else:
        b.poly([(16, 3), (8, 6), (13, 16)], accent)
        b.line(10, 7, 15, 15, dark)
        b.line(16, 9, 16, 16, dark)
    return im


def draw_florestao(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # copa
    b.ell(3, 1, 18, 14, dark)
    b.ell(13, 0, 29, 13, accent)
    b.ell(7, 4, 24, 16, body)
    b.ell(10, 7, 18, 13, accent)
    # tronco
    b.rect(10, 12, 22, 28, body)
    b.rect(12, 14, 21, 27, belly)
    b.line(14, 15, 14, 27, dark)
    b.line(18, 16, 18, 27, dark)
    # raizes
    b.ell(6, 25, 15, 31, body)
    b.ell(17, 25, 26, 31, body)
    b.px(7, 31, dark)
    b.px(24, 31, dark)
    # bracos de galho
    b.poly([(10, 14), (1, 10), (8, 20)], body)
    b.poly([(22, 14), (31, 10), (24, 20)], body)
    b.ell(0, 6, 7, 13, accent)
    b.ell(25, 6, 32, 13, accent)
    im, b = outlined(im)
    if not back:
        _eyes(b, (13, 20), 20)
        b.rect(15, 24, 18, 24, '#1a4a1a')
        b.rect(14, 25, 17, 25, '#1a4a1a')
    else:
        b.ell(4, 2, 15, 11, accent)
        b.ell(17, 3, 28, 12, accent)
        b.line(16, 12, 16, 26, dark)
        b.poly([(9, 13), (4, 6), (12, 11)], dark)
        b.poly([(23, 13), (28, 6), (20, 11)], dark)
    return im


def draw_selval(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # galhos como galhada
    b.line(9, 9, 3, 0, dark)
    b.line(5, 4, 1, 6, dark)
    b.line(23, 9, 29, 0, dark)
    b.line(27, 4, 31, 6, dark)
    # copa ampla
    b.ell(1, 1, 17, 15, dark)
    b.ell(15, 0, 31, 14, accent)
    b.ell(5, 4, 27, 16, body)
    b.ell(9, 6, 17, 13, accent)
    b.ell(19, 6, 25, 12, accent)
    # flores
    b.px(6, 8, '#fff0f8')
    b.px(8, 6, '#fff0f8')
    b.px(24, 9, '#fff0f8')
    # tronco largo
    b.rect(7, 12, 25, 29, body)
    b.rect(10, 14, 22, 28, belly)
    b.line(13, 15, 13, 28, dark)
    b.line(17, 16, 17, 28, dark)
    b.line(21, 15, 21, 28, dark)
    # raizes grandes
    b.poly([(7, 25), (0, 29), (8, 31)], body)
    b.poly([(25, 25), (32, 29), (24, 31)], body)
    b.ell(8, 27, 16, 31, body)
    b.ell(16, 27, 24, 31, body)
    # bracos de galho com flores
    b.poly([(7, 15), (0, 12), (6, 21)], body)
    b.poly([(25, 15), (32, 12), (26, 21)], body)
    b.px(2, 12, '#fff0f8')
    b.px(30, 12, '#fff0f8')
    im, b = outlined(im)
    if not back:
        _eyes(b, (12, 21), 20)
        b.line(10, 24, 14, 25, dark)
        b.line(23, 24, 19, 25, dark)
        b.rect(15, 25, 18, 25, '#1a4a1a')
    else:
        b.ell(2, 2, 14, 12, accent)
        b.ell(18, 2, 30, 12, accent)
        b.px(8, 5, '#fff0f8')
        b.px(22, 7, '#fff0f8')
        b.line(16, 12, 16, 27, dark)
        b.poly([(9, 14), (4, 8), (13, 12)], dark)
        b.poly([(23, 14), (28, 8), (19, 12)], dark)
    return im


def draw_faisca(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # cauda em ziguezague
    b.poly([(20, 22), (26, 17), (24, 23), (31, 19), (27, 27), (21, 28)],
           accent)
    b.line(22, 23, 26, 20, '#fff8b0')
    # corpo
    b.ell(9, 14, 23, 29, body)
    b.ell(11, 24, 21, 29, dark)
    b.ell(12, 19, 20, 28, belly)
    # patas
    b.ell(9, 27, 14, 31, body)
    b.ell(19, 27, 24, 31, body)
    b.px(10, 31, dark)
    b.px(22, 31, dark)
    # orelhas grandes
    b.poly([(10, 6), (6, 0), (15, 9)], body)
    b.poly([(22, 6), (26, 0), (17, 9)], body)
    b.poly([(10, 6), (8, 2), (13, 8)], accent)
    b.poly([(22, 6), (24, 2), (19, 8)], accent)
    # bochechas
    b.ell(9, 17, 12, 20, accent)
    b.ell(20, 17, 23, 20, accent)
    im, b = outlined(im)
    if not back:
        _spark_eyes(b, (13, 20), 14)
        b.rect(15, 19, 17, 19, '#403020')
    else:
        # listra de raio nas costas
        b.poly([(14, 12), (10, 17), (15, 18), (12, 24), (20, 16), (15, 15)],
               accent)
        b.line(16, 13, 16, 25, dark)
    return im


def draw_trovoso(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # cauda em raio grande
    b.poly([(21, 21), (27, 15), (25, 22), (31, 18), (28, 27), (22, 28)],
           accent)
    b.line(23, 22, 27, 18, '#fff8b0')
    # patas
    b.ell(7, 25, 13, 31, body)
    b.ell(19, 25, 25, 31, body)
    b.px(8, 31, dark)
    b.px(23, 31, dark)
    # corpo
    b.ell(7, 13, 25, 29, body)
    b.ell(9, 23, 23, 29, dark)
    b.ell(11, 18, 21, 28, belly)
    # jubao ericado
    for x, y in ((9, 13), (13, 10), (17, 9), (21, 11), (24, 14)):
        b.poly([(x, y + 5), (x + 1, y), (x + 4, y + 6)], accent)
    # orelhas
    b.poly([(10, 7), (5, 0), (15, 10)], body)
    b.poly([(22, 7), (27, 0), (17, 10)], body)
    b.poly([(10, 7), (7, 2), (13, 9)], accent)
    b.poly([(22, 7), (25, 2), (19, 9)], accent)
    # bochechas
    b.ell(8, 16, 12, 20, accent)
    b.ell(20, 16, 24, 20, accent)
    im, b = outlined(im)
    if not back:
        _spark_eyes(b, (13, 19), 13)
        b.line(11, 17, 15, 18, dark)
        b.line(21, 17, 17, 18, dark)
        b.rect(15, 20, 17, 20, '#403020')
    else:
        for x in (10, 14, 18, 22):
            b.poly([(x, 12), (x - 2, 17), (x + 1, 18), (x - 1, 23)],
                   accent)
        b.line(16, 12, 16, 26, dark)
    return im


def draw_tempestral(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # asas de tempestade
    b.poly([(12, 14), (2, 4), (0, 13), (8, 20)], accent)
    b.poly([(20, 14), (30, 4), (32, 13), (24, 20)], accent)
    b.poly([(12, 16), (3, 11), (5, 18), (11, 21)], body)
    b.poly([(20, 16), (29, 11), (27, 18), (21, 21)], body)
    # corpo de nuvem
    b.ell(9, 14, 23, 28, body)
    b.ell(11, 22, 21, 28, dark)
    b.ell(12, 18, 20, 27, belly)
    # peito e garras
    b.poly([(11, 24), (10, 30), (14, 27)], accent)
    b.poly([(21, 24), (22, 30), (18, 27)], accent)
    # cabeca de ave
    b.ell(11, 6, 22, 18, body)
    # bico
    b.poly([(22, 10), (28, 12), (22, 15)], '#f0b020')
    # topete de raio
    b.poly([(15, 6), (12, 0), (16, 3), (18, 0), (19, 6)], accent)
    # raios nas asas
    b.line(5, 7, 9, 13, '#fff8b0')
    b.line(27, 7, 23, 13, '#fff8b0')
    im, b = outlined(im)
    if not back:
        _spark_eyes(b, (14, 19), 12)
        b.line(10, 10, 14, 11, dark)
        b.line(23, 10, 19, 11, dark)
    else:
        b.poly([(14, 16), (10, 21), (15, 22), (12, 27), (20, 19), (15, 18)],
               '#fff8b0')
        b.poly([(16, 4), (13, 8), (16, 10), (19, 8)], accent)
    return im


def draw_pedrita(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # corpo angular
    b.poly([(16, 5), (25, 10), (28, 22), (21, 30), (10, 30), (4, 21), (6, 10)],
           body)
    # facetas
    b.poly([(16, 5), (25, 10), (21, 16), (11, 14)], accent)
    b.poly([(4, 21), (11, 14), (21, 16), (28, 22), (21, 30), (10, 30)], dark)
    b.poly([(6, 10), (11, 14), (4, 21)], belly)
    # bracinhos de pedra
    b.poly([(4, 18), (0, 22), (5, 24)], body)
    b.poly([(28, 18), (32, 22), (27, 24)], body)
    # trincas
    b.line(14, 19, 18, 24, dark)
    b.line(18, 24, 17, 28, dark)
    im, b = outlined(im)
    if not back:
        _eyes(b, (12, 20), 14)
        b.rect(15, 21, 17, 21, dark)
    else:
        b.poly([(13, 8), (19, 8), (16, 13)], '#c8b8a0')
        b.line(12, 14, 20, 22, dark)
    return im


def draw_rochedo(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    moss = '#5a8a3a'
    feather = '#e8e0d0'
    # bloco maior
    b.poly([(8, 8), (24, 6), (30, 18), (26, 30), (7, 30), (2, 18)], body)
    # bloco menor em cima
    b.poly([(10, 3), (20, 1), (25, 8), (16, 11), (7, 8)], accent)
    # facetas e sombra
    b.poly([(8, 8), (24, 6), (20, 15), (10, 16)], belly)
    b.poly([(2, 18), (10, 16), (20, 15), (30, 18), (26, 30), (7, 30)], dark)
    # musgo
    b.ell(6, 5, 14, 10, moss)
    b.ell(17, 4, 25, 9, moss)
    b.px(9, 7, '#7ac460')
    b.px(20, 6, '#7ac460')
    # penas fincadas
    b.poly([(14, 2), (12, -1), (16, 1)], feather)
    b.poly([(19, 3), (21, 0), (22, 4)], feather)
    # bracos
    b.poly([(2, 18), (0, 25), (7, 27)], body)
    b.poly([(30, 18), (32, 25), (25, 27)], body)
    im, b = outlined(im)
    if not back:
        _eyes(b, (12, 20), 18)
        b.line(9, 16, 15, 17, dark)
        b.line(23, 16, 17, 17, dark)
        b.rect(15, 25, 18, 25, dark)
    else:
        b.ell(10, 9, 20, 15, moss)
        b.poly([(15, 4), (12, 0), (17, 2)], feather)
        b.poly([(20, 5), (23, 1), (23, 6)], feather)
        b.line(9, 14, 24, 24, dark)
    return im


def draw_colosso(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # pernas grossas
    b.poly([(4, 24), (13, 24), (12, 31), (3, 31)], body)
    b.poly([(19, 24), (28, 24), (29, 31), (20, 31)], body)
    # tronco e ombros enormes
    b.poly([(2, 10), (10, 5), (22, 5), (30, 10), (28, 25), (4, 25)], body)
    b.poly([(4, 20), (28, 20), (27, 25), (5, 25)], dark)
    b.poly([(9, 8), (16, 6), (23, 8), (21, 18), (11, 18)], belly)
    # cabeca embutida
    b.ell(11, 6, 21, 15, accent)
    # punhos gigantes
    b.poly([(0, 13), (6, 11), (8, 22), (1, 26), (-1, 20)], accent)
    b.poly([(32, 13), (26, 11), (24, 22), (31, 26), (33, 20)], accent)
    # rachaduras
    b.line(12, 19, 16, 24, dark)
    b.line(21, 18, 18, 24, dark)
    b.line(9, 10, 6, 16, dark)
    im, b = outlined(im)
    if not back:
        _eyes(b, (13, 19), 10)
        b.line(9, 8, 13, 9, dark)
        b.line(23, 8, 19, 9, dark)
        b.rect(15, 12, 18, 12, dark)
    else:
        b.poly([(9, 7), (16, 3), (23, 7), (20, 14), (12, 14)], accent)
        b.line(16, 7, 16, 20, dark)
        b.line(7, 12, 25, 16, dark)
        b.ell(8, 16, 15, 22, '#5a8a3a')
    return im


def draw_pipiu(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # cauda
    b.poly([(21, 22), (29, 19), (27, 26), (22, 27)], accent)
    # corpo redondo
    b.ell(8, 14, 24, 30, body)
    b.ell(10, 24, 22, 30, dark)
    b.ell(12, 19, 21, 29, belly)
    # asinhas
    b.poly([(8, 18), (2, 16), (7, 24)], accent)
    b.poly([(24, 18), (30, 16), (25, 24)], accent)
    # patas
    b.rect(12, 28, 14, 31, '#e0a020')
    b.rect(18, 28, 20, 31, '#e0a020')
    # cabeca
    b.ell(9, 5, 23, 19, body)
    # topete
    b.poly([(14, 6), (12, 0), (16, 3), (18, 0), (18, 5)], accent)
    # bico
    b.poly([(16, 12), (22, 14), (16, 17)], '#e0a020')
    # bochecha
    b.px(10, 15, accent)
    im, b = outlined(im)
    if not back:
        _eyes(b, (13, 20), 11)
        b.px(13, 10, '#ffffff')
    else:
        b.ell(13, 16, 19, 24, accent)
        b.line(14, 17, 18, 22, dark)
        b.poly([(11, 8), (16, 5), (21, 8)], accent)
    return im


def draw_gavio(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # asas abertas em angulo
    b.poly([(12, 13), (1, 5), (0, 12), (7, 19), (12, 18)], accent)
    b.poly([(20, 13), (31, 5), (32, 12), (25, 19), (20, 18)], accent)
    b.poly([(12, 15), (3, 10), (6, 17), (12, 19)], dark)
    b.poly([(20, 15), (29, 10), (26, 17), (20, 19)], dark)
    # corpo
    b.ell(11, 13, 21, 28, body)
    b.ell(12, 22, 20, 28, belly)
    # cauda em leque
    b.poly([(12, 25), (16, 31), (20, 25)], accent)
    # garras
    b.poly([(12, 26), (10, 31), (14, 28)], '#e0a020')
    b.poly([(20, 26), (22, 31), (18, 28)], '#e0a020')
    # cabeca
    b.ell(11, 5, 22, 16, body)
    # bico curvo
    b.poly([(21, 8), (28, 11), (22, 14), (20, 12)], '#e0a020')
    # crista
    b.poly([(12, 6), (8, 0), (15, 4)], dark)
    im, b = outlined(im)
    if not back:
        _eyes(b, (14, 20), 10)
        b.line(10, 8, 15, 9, dark)
        b.line(23, 8, 19, 9, dark)
        b.line(16, 15, 19, 15, dark)
    else:
        b.poly([(10, 8), (16, 4), (22, 8), (19, 15), (13, 15)], accent)
        b.line(16, 6, 16, 20, dark)
        b.poly([(10, 20), (14, 17), (17, 23)], dark)
    return im


def draw_ventor(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # asas longas em lamina
    b.poly([(12, 11), (0, 1), (2, 8), (7, 12), (1, 16), (11, 17)], accent)
    b.poly([(20, 11), (32, 1), (30, 8), (25, 12), (31, 16), (21, 17)], accent)
    b.line(3, 6, 10, 13, '#e8e0f8')
    b.line(29, 6, 22, 13, '#e8e0f8')
    # corpo esguio
    b.ell(11, 12, 21, 27, body)
    b.ell(13, 20, 19, 27, belly)
    # cauda longa
    b.poly([(14, 25), (8, 31), (16, 29), (19, 31), (18, 25)], accent)
    # cabeca
    b.ell(12, 4, 21, 14, body)
    # bico
    b.poly([(16, 9), (21, 11), (16, 13)], '#8060b0')
    # tufo de vento
    b.poly([(13, 5), (10, 0), (15, 3)], accent)
    im, b = outlined(im)
    if not back:
        _eyes(b, (14, 19), 9)
        b.line(12, 7, 16, 8, dark)
        b.line(21, 7, 18, 8, dark)
    else:
        b.poly([(11, 7), (16, 3), (21, 7), (18, 13), (14, 13)], accent)
        b.line(9, 14, 3, 20, '#e8e0f8')
        b.line(23, 14, 29, 20, '#e8e0f8')
        b.line(16, 6, 16, 18, dark)
    return im


def draw_floco(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # corpo fofo em flocos
    b.ell(7, 11, 25, 28, body)
    b.ell(4, 14, 13, 24, accent)
    b.ell(19, 14, 28, 24, accent)
    b.ell(9, 8, 23, 20, body)
    b.ell(11, 15, 21, 26, belly)
    # flocos de neve ao redor
    b.poly([(16, 0), (14, 5), (18, 5)], accent)
    b.poly([(16, 0), (17, 5), (19, 4)], '#f0faff')
    b.poly([(1, 8), (5, 8), (3, 12)], accent)
    b.poly([(31, 8), (27, 8), (29, 12)], accent)
    # bracinhos de gelo
    b.poly([(7, 18), (2, 21), (7, 24)], accent)
    b.poly([(25, 18), (30, 21), (25, 24)], accent)
    # base flutuante
    b.poly([(11, 27), (16, 31), (21, 27)], accent)
    im, b = outlined(im)
    if not back:
        _eyes(b, (13, 19), 16)
        b.rect(15, 22, 17, 22, '#307890')
    else:
        b.poly([(16, 3), (12, 8), (16, 12), (20, 8)], accent)
        b.line(16, 4, 16, 11, '#f0faff')
        b.line(12, 6, 20, 10, '#f0faff')
    return im


def draw_geada(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # corpo cristalino
    b.poly([(16, 4), (24, 10), (27, 22), (20, 30), (11, 30), (4, 21),
            (8, 10)], body)
    b.poly([(9, 12), (16, 8), (23, 12), (20, 20), (12, 20)], belly)
    b.poly([(5, 20), (12, 20), (20, 20), (27, 22), (20, 30), (11, 30)], dark)
    # espinhos de gelo nas costas
    b.poly([(8, 10), (4, 2), (12, 8)], accent)
    b.poly([(16, 5), (16, -1), (20, 7)], accent)
    b.poly([(24, 10), (29, 2), (22, 9)], accent)
    b.poly([(4, 21), (0, 15), (8, 20)], accent)
    b.poly([(28, 21), (32, 15), (24, 20)], accent)
    # garras de gelo
    b.poly([(11, 27), (9, 31), (14, 29)], '#e0f8ff')
    b.poly([(21, 27), (23, 31), (18, 29)], '#e0f8ff')
    # floco no peito
    b.line(16, 13, 16, 19, '#f0faff')
    b.line(13, 14, 19, 18, '#f0faff')
    b.line(19, 14, 13, 18, '#f0faff')
    im, b = outlined(im)
    if not back:
        _eyes(b, (13, 20), 15)
        b.line(10, 13, 14, 14, dark)
        b.line(23, 13, 19, 14, dark)
        b.rect(15, 23, 18, 23, '#204858')
    else:
        b.poly([(16, 4), (11, 10), (16, 15), (21, 10)], accent)
        b.line(16, 5, 16, 14, '#f0faff')
        b.line(11, 8, 21, 12, '#f0faff')
        b.line(21, 8, 11, 12, '#f0faff')
    return im


def draw_avalanche(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    snow = '#e8ffff'
    ice = '#a8e0f0'
    # pernas de gelo
    b.poly([(4, 22), (12, 22), (11, 31), (3, 31)], dark)
    b.poly([(20, 22), (28, 22), (29, 31), (21, 31)], dark)
    # massa de geleira
    b.poly([(3, 14), (10, 4), (22, 3), (29, 12), (27, 24), (5, 24)], body)
    b.poly([(5, 18), (10, 10), (22, 9), (27, 17), (25, 24), (7, 24)], belly)
    b.poly([(3, 21), (27, 21), (26, 25), (4, 25)], dark)
    # pico e neve
    b.poly([(10, 5), (16, -1), (22, 5), (20, 10), (12, 10)], accent)
    b.poly([(11, 5), (16, 1), (21, 5), (19, 8), (13, 8)], snow)
    # estalactites
    b.poly([(5, 14), (3, 21), (8, 16)], ice)
    b.poly([(26, 13), (29, 20), (24, 16)], ice)
    b.poly([(15, 9), (13, 15), (18, 14)], ice)
    # trincas de rocha
    b.line(8, 16, 13, 20, dark)
    b.line(24, 15, 20, 20, dark)
    im, b = outlined(im)
    if not back:
        b.ell(9, 14, 13, 18, '#151515')
        b.ell(19, 14, 23, 18, '#151515')
        b.rect(10, 14, 12, 16, snow)
        b.rect(20, 14, 22, 16, snow)
        b.rect(11, 15, 12, 16, '#204858')
        b.rect(21, 15, 22, 16, '#204858')
        b.rect(14, 20, 18, 20, '#204858')
    else:
        b.poly([(10, 5), (16, 0), (22, 5), (19, 11), (13, 11)], snow)
        b.line(16, 6, 16, 20, ice)
        b.poly([(6, 16), (2, 22), (7, 20)], ice)
        b.poly([(26, 16), (30, 22), (25, 20)], ice)
    return im


def draw_dracoluz(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # asas de relampago
    b.poly([(10, 13), (1, 3), (0, 10), (6, 16), (0, 19), (10, 20)], accent)
    b.poly([(22, 13), (31, 3), (32, 10), (26, 16), (32, 19), (22, 20)], accent)
    b.line(3, 7, 9, 15, '#e8ffff')
    b.line(29, 7, 23, 15, '#e8ffff')
    # cauda espiral
    b.poly([(14, 24), (8, 29), (15, 28), (19, 31), (20, 25)], accent)
    b.poly([(17, 24), (24, 27), (19, 30)], body)
    # corpo
    b.ell(10, 13, 22, 27, body)
    b.ell(12, 20, 20, 27, belly)
    # pes
    b.poly([(10, 25), (8, 31), (13, 28)], body)
    b.poly([(22, 25), (24, 31), (19, 28)], body)
    # pescoco e cabeca
    b.rect(14, 6, 18, 15, body)
    b.ell(10, 1, 22, 11, body)
    # chifres de raio
    b.poly([(11, 3), (7, -1), (12, 2)], accent)
    b.poly([(21, 3), (25, -1), (20, 2)], accent)
    # crista
    b.poly([(14, 2), (16, -1), (18, 2)], accent)
    # brilho no peito
    b.ell(14, 18, 18, 23, '#fff8b0')
    im, b = outlined(im)
    if not back:
        _spark_eyes(b, (13, 19), 6)
        b.line(9, 4, 13, 5, dark)
        b.line(23, 4, 19, 5, dark)
        b.rect(14, 9, 18, 9, dark)
    else:
        b.poly([(12, 2), (16, 0), (20, 2), (18, 7), (14, 7)], accent)
        b.line(16, 3, 16, 13, '#e8ffff')
        b.line(10, 14, 16, 20, dark)
    return im


def draw_larvinha(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # folha pequena usada como cobertor
    b.poly([(5, 24), (1, 18), (6, 15), (11, 21), (10, 27)], accent)
    b.line(3, 19, 9, 24, dark)
    # corpo em arco com aneis bem marcados (silhueta de lagarta)
    segs = [(22, 23), (23, 18), (21, 13), (17, 10), (12, 10), (8, 14)]
    for i, (x, y) in enumerate(segs):
        r = 3 if i < 5 else 4
        b.ell(x - r, y - r, x + r, y + r, body)
    for x, y in segs[1:]:
        b.ell(x - 3, y + 1, x + 3, y + 4, dark)
    for x, y in segs[::2]:
        b.ell(x - 2, y - 2, x + 1, y + 1, belly)
    # cabeca
    b.ell(5, 12, 13, 21, body)
    b.ell(7, 15, 11, 20, belly)
    # antenas
    b.line(7, 13, 4, 6, dark)
    b.line(9, 12, 12, 5, dark)
    b.px(4, 6, accent)
    b.px(12, 5, accent)
    im, b = outlined(im)
    if not back:
        b.ell(6, 15, 9, 18, '#151515')
        b.ell(10, 15, 13, 18, '#151515')
        b.rect(7, 15, 8, 16, '#ffffff')
        b.rect(11, 15, 12, 16, '#ffffff')
        b.rect(8, 16, 9, 17, '#151515')
        b.rect(12, 16, 13, 17, '#151515')
    else:
        for x, y in segs:
            b.line(x - 2, y, x + 2, y + 2, dark)
        b.poly([(4, 20), (1, 15), (7, 14), (9, 20)], accent)
    return im


def draw_casulito(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # galho e fio
    b.rect(6, 1, 27, 2, '#8a5a2a')
    b.line(17, 2, 17, 8, dark)
    # casulo vertical
    b.ell(9, 7, 24, 30, body)
    b.ell(11, 9, 22, 28, belly)
    b.ell(12, 14, 21, 27, dark)
    # aneis da casca
    for y in (12, 17, 22):
        b.line(10, y, 23, y, dark)
    b.line(16, 9, 16, 28, body)
    # folha presa
    b.poly([(23, 12), (30, 9), (25, 18)], accent)
    b.line(24, 13, 27, 16, dark)
    im, b = outlined(im)
    if not back:
        b.ell(13, 19, 16, 22, '#151515')
        b.ell(18, 19, 21, 22, '#151515')
        b.rect(14, 19, 15, 20, '#ffffff')
        b.rect(19, 19, 20, 20, '#ffffff')
        b.rect(15, 20, 16, 21, '#151515')
        b.rect(20, 20, 21, 21, '#151515')
        b.line(14, 24, 19, 24, dark)
    else:
        b.line(16, 8, 16, 27, dark)
        b.poly([(22, 11), (29, 8), (24, 17)], accent)
    return im


def draw_besouroso(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    rock = '#887868'
    # pernas (seis)
    for x, y in ((7, 24), (4, 28), (25, 24), (28, 28), (11, 27), (21, 27)):
        b.line(x, y, x - 2, 31, dark)
    # corpo e carapaca
    b.ell(7, 12, 25, 29, body)
    b.ell(9, 14, 23, 27, belly)
    b.rect(16, 13, 17, 28, dark)
    b.poly([(11, 15), (16, 13), (21, 15), (20, 24), (12, 24)], rock)
    b.poly([(8, 17), (12, 15), (12, 23), (9, 22)], accent)
    # chifre
    b.poly([(14, 13), (16, 3), (18, 13)], '#b8a888')
    b.poly([(16, 6), (18, 4), (17, 12)], dark)
    # cabeca
    b.ell(12, 12, 20, 19, dark)
    im, b = outlined(im)
    if not back:
        b.ell(13, 15, 16, 18, '#151515')
        b.ell(18, 15, 21, 18, '#151515')
        b.rect(14, 15, 15, 16, '#f0f0d0')
        b.rect(19, 15, 20, 16, '#f0f0d0')
        b.rect(15, 16, 16, 17, '#151515')
        b.rect(20, 16, 21, 17, '#151515')
    else:
        b.line(16, 13, 16, 27, dark)
        b.poly([(10, 14), (16, 10), (22, 14), (20, 22), (12, 22)], rock)
        b.line(11, 18, 21, 18, dark)
    return im


def draw_mentinho(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # aura
    b.ell(4, 4, 28, 28, accent)
    b.ell(7, 7, 25, 25, body)
    # cabeca grande
    b.ell(7, 5, 25, 23, body)
    b.ell(10, 8, 22, 20, belly)
    # corpo pequeno
    b.ell(12, 21, 20, 29, body)
    b.ell(14, 24, 18, 28, belly)
    # bracinhos
    b.poly([(12, 23), (7, 26), (12, 27)], body)
    b.poly([(20, 23), (25, 26), (20, 27)], body)
    # colher flutuante
    b.line(24, 12, 29, 7, '#d8d8e8')
    b.ell(27, 4, 31, 8, '#d8d8e8')
    # pontos de aura
    b.px(5, 12, '#e8d0f8')
    b.px(27, 17, '#e8d0f8')
    b.px(9, 27, '#e8d0f8')
    im, b = outlined(im)
    if not back:
        b.ell(12, 11, 16, 16, '#151515')
        b.ell(18, 11, 22, 16, '#151515')
        b.rect(13, 12, 15, 14, '#ffffff')
        b.rect(19, 12, 21, 14, '#ffffff')
        b.rect(14, 13, 15, 14, '#584070')
        b.rect(20, 13, 21, 14, '#584070')
        b.rect(15, 18, 18, 18, '#584070')
    else:
        b.ell(9, 6, 23, 18, accent)
        b.line(16, 9, 16, 20, dark)
    return im


def draw_vidente(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # aura
    b.ell(3, 6, 29, 30, accent)
    # manto/rob
    b.poly([(16, 8), (8, 18), (6, 30), (26, 30), (24, 18)], body)
    b.poly([(16, 12), (11, 20), (10, 29), (22, 29), (21, 20)], belly)
    # barra do manto
    b.poly([(6, 28), (10, 25), (14, 29), (18, 25), (22, 29), (26, 28),
            (26, 30), (6, 30)], dark)
    # cabeca encapuzada
    b.ell(9, 2, 23, 16, body)
    b.poly([(9, 8), (6, 16), (12, 14)], body)
    b.poly([(23, 8), (26, 16), (20, 14)], body)
    # terceiro olho
    b.ell(14, 5, 18, 9, '#f0e0f8')
    b.ell(15, 6, 17, 8, accent)
    b.px(16, 7, '#ffffff')
    # orbes flutuantes
    b.px(4, 12, '#e8d0f8')
    b.px(28, 14, '#e8d0f8')
    b.px(5, 22, '#e8d0f8')
    im, b = outlined(im)
    if not back:
        b.ell(11, 10, 14, 13, '#151515')
        b.ell(18, 10, 21, 13, '#151515')
        b.rect(12, 10, 13, 11, '#ffffff')
        b.rect(19, 10, 20, 11, '#ffffff')
        b.rect(13, 11, 14, 12, '#483060')
        b.rect(20, 11, 21, 12, '#483060')
    else:
        b.ell(10, 4, 22, 15, accent)
        b.line(16, 6, 16, 20, dark)
        b.poly([(11, 18), (16, 14), (21, 18)], dark)
    return im


def draw_oraculo(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # halo
    b.ell(8, 0, 24, 6, accent)
    b.ell(11, 2, 21, 4, '#fff8c0')
    # aura/corpo etéreo
    b.ell(5, 6, 27, 28, accent)
    b.ell(8, 8, 24, 26, body)
    # manto fantasmagórico
    b.poly([(16, 10), (9, 20), (8, 30), (24, 30), (23, 20)], body)
    b.poly([(16, 14), (12, 21), (11, 29), (21, 29), (20, 21)], belly)
    # cauda espectral
    b.poly([(11, 26), (7, 31), (12, 30), (15, 31), (16, 27)], accent)
    # cabeca
    b.ell(10, 4, 22, 17, body)
    b.poly([(10, 8), (6, 16), (13, 14)], body)
    b.poly([(22, 8), (26, 16), (19, 14)], body)
    # olhos multiplos
    b.ell(13, 7, 19, 13, '#f0e0f8')
    b.ell(15, 8, 18, 12, accent)
    b.px(16, 9, '#ffffff')
    b.px(10, 12, accent)
    b.px(22, 12, accent)
    # orbes
    b.px(3, 10, '#fff8c0')
    b.px(29, 12, '#fff8c0')
    b.px(4, 22, '#fff8c0')
    # simbolos flutuantes
    b.rect(26, 20, 28, 20, accent)
    b.rect(27, 18, 27, 22, accent)
    im, b = outlined(im)
    if not back:
        b.rect(9, 12, 13, 16, accent)
        b.rect(20, 12, 24, 16, accent)
        b.px(10, 13, '#ffffff')
        b.px(21, 13, '#ffffff')
    else:
        b.ell(11, 5, 21, 15, accent)
        b.line(16, 7, 16, 22, '#fff8c0')
        b.poly([(10, 20), (16, 16), (22, 20)], accent)
    return im


def draw_fumacinha(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # fumaca em espiral
    b.ell(8, 10, 22, 24, body)
    b.ell(11, 14, 21, 23, belly)
    b.ell(5, 15, 12, 22, body)
    b.ell(20, 17, 27, 24, body)
    b.poly([(14, 23), (10, 28), (13, 27), (9, 31), (17, 26)], accent)
    b.ell(11, 5, 20, 14, body)
    b.ell(13, 7, 18, 12, belly)
    # volutas
    b.px(4, 12, accent)
    b.px(27, 14, accent)
    b.px(24, 8, accent)
    b.px(7, 20, accent)
    im, b = outlined(im)
    if not back:
        b.ell(10, 13, 14, 17, '#151515')
        b.ell(17, 13, 21, 17, '#151515')
        b.rect(11, 13, 12, 14, '#e0d8f0')
        b.rect(18, 13, 19, 14, '#e0d8f0')
        b.rect(12, 14, 13, 15, '#151515')
        b.rect(19, 14, 20, 15, '#151515')
        b.px(15, 19, '#504868')
    else:
        b.poly([(10, 12), (16, 7), (22, 12), (19, 20), (13, 20)], accent)
        b.line(16, 8, 16, 20, dark)
    return im


def draw_assombro(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # sombra/aura
    b.ell(4, 6, 28, 28, accent)
    # corpo sombrio com chapeu pontudo
    b.poly([(16, 0), (8, 8), (11, 9), (7, 16), (10, 17), (6, 22),
            (26, 22), (22, 17), (25, 16), (21, 9), (24, 8)], body)
    b.ell(9, 10, 23, 28, body)
    b.ell(11, 20, 21, 28, belly)
    # garras/braços
    b.poly([(9, 17), (2, 20), (8, 23), (12, 20)], body)
    b.poly([(23, 17), (30, 20), (24, 23), (20, 20)], body)
    # cauda espectral
    b.poly([(12, 25), (7, 31), (13, 29), (16, 31), (17, 26)], accent)
    # olhos brilhantes
    b.ell(11, 13, 15, 18, '#f0f0c0')
    b.ell(18, 13, 22, 18, '#f0f0c0')
    # boca
    b.rect(14, 20, 19, 21, dark)
    im, b = outlined(im)
    if not back:
        b.rect(12, 14, 14, 17, '#151515')
        b.rect(19, 14, 21, 17, '#151515')
        b.px(13, 14, '#ffffff')
        b.px(20, 14, '#ffffff')
        b.poly([(14, 20), (19, 20), (18, 22), (15, 22)], '#f0f0c0')
    else:
        b.poly([(10, 6), (16, 1), (22, 6), (19, 14), (13, 14)], accent)
        b.line(16, 4, 16, 20, dark)
        b.line(7, 14, 25, 20, dark)
    return im


def draw_espectro(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # aura e almas ao redor
    b.ell(2, 3, 30, 31, accent)
    b.ell(7, 1, 13, 7, accent)
    b.ell(21, 4, 27, 10, accent)
    b.px(3, 12, '#c0b8e0')
    b.px(29, 15, '#c0b8e0')
    b.px(4, 26, '#c0b8e0')
    # corpo espectral
    b.ell(7, 8, 25, 25, body)
    b.ell(9, 14, 23, 26, belly)
    # manto rasgado
    b.poly([(7, 18), (4, 31), (10, 26), (13, 31), (16, 26), (19, 31),
            (22, 26), (28, 31), (25, 18)], body)
    b.poly([(10, 22), (13, 27), (16, 23), (19, 28), (23, 22)], dark)
    # coroa de espectro
    b.poly([(10, 8), (8, 1), (13, 6), (16, 0), (19, 6), (24, 1), (22, 8)],
           accent)
    # olhos vazios
    b.ell(11, 13, 15, 19, '#151515')
    b.ell(18, 13, 22, 19, '#151515')
    b.px(12, 14, '#4030a0')
    b.px(19, 14, '#4030a0')
    b.rect(14, 21, 18, 22, '#151515')
    im, b = outlined(im)
    if not back:
        b.px(13, 15, '#d0c8e8')
        b.px(20, 15, '#d0c8e8')
        b.px(12, 22, '#d0c8e8')
        b.px(19, 22, '#d0c8e8')
    else:
        b.poly([(9, 7), (16, 2), (23, 7), (20, 16), (12, 16)], accent)
        b.line(16, 5, 16, 22, dark)
        b.line(6, 14, 26, 20, dark)
    return im


def _boxer(b, body, belly, accent, dark, big):
    """Corpo comum da linhagem de lutadores (Brigolino/Lutador/Campeao)."""
    skin = body
    # pernas e calcao
    b.rect(9, 23, 14, 31, skin)
    b.rect(18, 23, 23, 31, skin)
    b.poly([(9, 23), (14, 23), (13, 27), (9, 26)], dark)
    b.poly([(18, 23), (23, 23), (23, 26), (19, 27)], dark)
    # tronco
    b.ell(9, 13, 23, 26, skin)
    b.ell(11, 17, 21, 25, belly)
    # bracos e luvas
    b.ell(4, 15, 9, 23, skin)
    b.ell(23, 15, 28, 23, skin)
    if big:
        b.ell(1, 14, 9, 25, accent)
        b.ell(23, 14, 31, 25, accent)
        b.ell(2, 15, 7, 23, dark)
        b.ell(25, 15, 30, 23, dark)
    else:
        b.ell(3, 16, 9, 24, accent)
        b.ell(23, 16, 29, 24, accent)
        b.ell(5, 18, 8, 23, dark)
        b.ell(24, 18, 27, 23, dark)
    # cabeca
    b.ell(10, 3, 22, 16, skin)
    # faixa de cabeca
    b.rect(10, 5, 22, 7, accent)
    b.poly([(10, 6), (6, 8), (10, 9)], accent)
    b.poly([(22, 6), (26, 8), (22, 9)], accent)
    return b.im


def draw_brigolino(body, belly, accent, dark, back):
    im = _boxer(Brush(canvas(32, 32)), body, belly, accent, dark, False)
    im, b = outlined(im)
    if not back:
        _eyes(b, (13, 19), 10)
        b.line(11, 8, 15, 9, dark)
        b.line(21, 8, 17, 9, dark)
        b.rect(15, 14, 17, 14, '#805020')
    else:
        b.line(12, 9, 16, 12, dark)
        b.line(20, 9, 16, 12, dark)
        b.poly([(12, 13), (16, 9), (20, 13)], accent)
        b.poly([(10, 14), (6, 20), (12, 18)], dark)
    return im


def draw_lutador(body, belly, accent, dark, back):
    im = _boxer(Brush(canvas(32, 32)), body, belly, accent, dark, True)
    im, b = outlined(im)
    if not back:
        _eyes(b, (13, 19), 10)
        b.line(10, 8, 15, 9, dark)
        b.line(22, 8, 17, 9, dark)
        b.rect(14, 14, 18, 14, '#684018')
        b.poly([(12, 17), (16, 19), (20, 17)], dark)
    else:
        b.line(11, 8, 16, 13, dark)
        b.line(21, 8, 16, 13, dark)
        b.line(14, 14, 18, 22, dark)
        b.poly([(10, 13), (5, 20), (12, 18)], accent)
    return im


def draw_campeao(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # capa
    b.poly([(6, 12), (1, 20), (3, 31), (29, 31), (31, 20), (26, 12)], accent)
    b.poly([(4, 22), (28, 22), (29, 30), (3, 30)], dark)
    # corpo comum maior
    _boxer(b, body, belly, accent, dark, True)
    # cinto de campeao
    b.rect(9, 24, 23, 27, '#502810')
    b.ell(13, 23, 19, 29, '#e8c040')
    b.ell(15, 25, 17, 27, '#a06028')
    # coroa
    b.poly([(9, 3), (8, -1), (12, 2), (16, 0), (20, 2), (24, -1), (23, 3)],
           '#e8c040')
    b.poly([(10, 3), (16, 1), (22, 3), (21, 5), (11, 5)], '#f8e878')
    im, b = outlined(im)
    if not back:
        _eyes(b, (13, 19), 10)
        b.line(10, 8, 15, 9, dark)
        b.line(22, 8, 17, 9, dark)
        b.rect(14, 14, 18, 14, '#502810')
    else:
        b.poly([(8, 8), (16, 2), (24, 8), (20, 18), (12, 18)], accent)
        b.line(16, 5, 16, 20, dark)
        b.line(10, 26, 22, 26, '#e8c040')
    return im


def draw_toxinho(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # pocinha
    b.ell(4, 25, 28, 31, dark)
    # corpo de gosma
    b.ell(8, 10, 24, 29, body)
    b.ell(11, 15, 21, 27, belly)
    b.ell(12, 6, 20, 14, body)
    # gotas escorrendo
    b.poly([(9, 24), (7, 30), (11, 26)], accent)
    b.poly([(22, 22), (24, 31), (20, 25)], accent)
    b.poly([(15, 26), (14, 31), (17, 27)], accent)
    # bolhas
    b.ell(6, 15, 9, 18, accent)
    b.ell(23, 17, 26, 20, accent)
    im, b = outlined(im)
    if not back:
        b.ell(11, 13, 15, 17, '#151515')
        b.ell(18, 13, 22, 17, '#151515')
        b.rect(12, 13, 13, 14, '#e0c0e8')
        b.rect(19, 13, 20, 14, '#e0c0e8')
        b.rect(15, 20, 18, 21, '#502858')
    else:
        b.ell(13, 9, 20, 16, accent)
        b.line(16, 10, 16, 22, dark)
    return im


def draw_peconhento(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # corpo alongado
    b.ell(5, 12, 24, 29, body)
    b.ell(8, 18, 22, 28, belly)
    b.ell(16, 8, 26, 20, body)
    # presas
    b.poly([(24, 13), (30, 16), (25, 17)], '#f0f0e0')
    b.poly([(24, 18), (30, 20), (25, 22)], '#f0f0e0')
    # espinhos e gotas
    for x in (8, 12, 16):
        b.poly([(x, 12), (x + 1, 7), (x + 3, 12)], accent)
    b.poly([(5, 22), (1, 27), (6, 26)], accent)
    b.poly([(12, 27), (11, 31), (15, 28)], accent)
    # olho
    b.ell(18, 12, 23, 17, '#f0f0e0')
    b.ell(20, 13, 22, 16, accent)
    im, b = outlined(im)
    if not back:
        b.px(21, 14, '#151515')
        b.line(25, 22, 28, 24, dark)
    else:
        b.poly([(9, 12), (15, 7), (21, 12), (19, 19), (11, 19)], accent)
        b.line(16, 9, 16, 20, dark)
        b.poly([(5, 19), (1, 24), (7, 23)], accent)
    return im


def draw_venenarca(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # corpo de serpente enrolado
    for x0, y0, x1, y1 in [
        (3, 24, 20, 31), (12, 19, 28, 27), (4, 14, 22, 22),
        (13, 9, 27, 17), (8, 4, 23, 12),
    ]:
        b.ell(x0, y0, x1, y1, body)
    b.ell(8, 22, 18, 28, belly)
    b.ell(13, 17, 24, 23, belly)
    # capuz/frilos
    b.poly([(6, 10), (0, 3), (8, 6), (12, 2), (16, 7), (22, 2), (24, 8),
            (30, 4), (26, 12)], accent)
    b.ell(8, 3, 24, 15, body)
    # presas e lingua
    b.poly([(22, 8), (29, 11), (23, 12)], '#f0f0e0')
    b.line(24, 12, 29, 15, '#a02070')
    b.line(29, 15, 31, 14, accent)
    # gotas de veneno
    b.poly([(6, 15), (4, 20), (8, 17)], accent)
    b.poly([(26, 16), (29, 21), (25, 18)], accent)
    # olhos
    b.ell(13, 6, 17, 10, '#f0f0e0')
    b.ell(19, 6, 23, 10, '#f0f0e0')
    im, b = outlined(im)
    if not back:
        b.px(15, 7, '#151515')
        b.px(21, 7, '#151515')
        b.line(6, 24, 18, 24, dark)
        b.line(12, 20, 26, 20, dark)
    else:
        b.poly([(8, 4), (16, 0), (24, 4), (20, 12), (12, 12)], accent)
        b.line(16, 4, 16, 16, dark)
        for x0, y0, x1, y1 in [(4, 15, 20, 20), (14, 10, 26, 15)]:
            b.line(x0, y0, x1, y1, dark)
    return im


def draw_brisinha(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # asas finas de planador
    b.poly([(13, 13), (0, 10), (3, 15), (11, 18)], accent)
    b.poly([(19, 13), (32, 10), (29, 15), (21, 18)], accent)
    b.line(3, 12, 11, 15, '#e8f0f8')
    b.line(29, 12, 21, 15, '#e8f0f8')
    # corpo leve
    b.ell(12, 13, 20, 26, body)
    b.ell(14, 19, 18, 25, belly)
    # cauda em duas pontas
    b.poly([(14, 24), (9, 31), (15, 28)], accent)
    b.poly([(18, 24), (23, 31), (17, 28)], accent)
    # cabeca
    b.ell(11, 6, 21, 16, body)
    # orelhas/tufos
    b.poly([(11, 8), (8, 2), (14, 7)], accent)
    b.poly([(21, 8), (24, 2), (18, 7)], accent)
    im, b = outlined(im)
    if not back:
        _eyes(b, (13, 19), 11)
        b.px(16, 14, accent)
    else:
        b.poly([(11, 9), (16, 4), (21, 9), (19, 16), (13, 16)], accent)
        b.line(16, 7, 16, 21, dark)
    return im


def draw_vendaval(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # asas enormes
    b.poly([(12, 12), (1, 2), (0, 9), (5, 13), (0, 16), (4, 21), (12, 18)],
           accent)
    b.poly([(20, 12), (31, 2), (32, 9), (27, 13), (32, 16), (28, 21),
            (20, 18)], accent)
    b.poly([(12, 15), (3, 10), (5, 17), (12, 19)], body)
    b.poly([(20, 15), (29, 10), (27, 17), (20, 19)], body)
    # redemoinhos
    b.line(2, 6, 10, 12, '#d8e8f8')
    b.line(30, 6, 22, 12, '#d8e8f8')
    b.line(1, 19, 8, 15, '#d8e8f8')
    b.line(31, 19, 24, 15, '#d8e8f8')
    # corpo
    b.ell(12, 12, 20, 27, body)
    b.ell(14, 18, 18, 26, belly)
    # cauda em espiral
    b.poly([(14, 25), (8, 29), (13, 28), (11, 31), (18, 27)], accent)
    # cabeca
    b.ell(11, 5, 21, 15, body)
    b.poly([(16, 9), (21, 11), (16, 13)], '#5078b8')
    b.poly([(12, 5), (9, 0), (15, 4)], accent)
    im, b = outlined(im)
    if not back:
        _eyes(b, (14, 19), 10)
        b.line(12, 8, 16, 9, dark)
        b.line(21, 8, 18, 9, dark)
    else:
        b.poly([(11, 8), (16, 3), (21, 8), (18, 15), (14, 15)], accent)
        b.line(16, 6, 16, 20, dark)
        b.line(6, 12, 1, 17, '#d8e8f8')
        b.line(26, 12, 31, 17, '#d8e8f8')
    return im


def draw_seixinho(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # pedras arredondadas empilhadas
    b.ell(6, 17, 26, 30, body)
    b.ell(9, 5, 23, 19, body)
    b.ell(11, 8, 21, 18, belly)
    b.ell(8, 22, 24, 29, dark)
    b.ell(11, 22, 21, 28, belly)
    # brilho liso
    b.px(12, 9, '#f0e8d8')
    b.px(13, 10, '#f0e8d8')
    b.px(14, 9, '#f0e8d8')
    # bracinhos
    b.ell(4, 21, 8, 25, body)
    b.ell(24, 21, 28, 25, body)
    # pezinhos
    b.ell(9, 28, 14, 31, body)
    b.ell(18, 28, 23, 31, body)
    # trinca sutil
    b.line(20, 12, 23, 16, dark)
    im, b = outlined(im)
    if not back:
        _eyes(b, (12, 20), 12)
        b.rect(15, 17, 18, 17, '#685840')
    else:
        b.ell(13, 7, 19, 13, accent)
        b.line(16, 8, 16, 19, dark)
    return im


def draw_granito(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # bloco macico com chanfros
    b.poly([(5, 6), (27, 6), (30, 12), (30, 28), (2, 28), (2, 12)], body)
    b.rect(4, 13, 28, 27, body)
    b.poly([(5, 6), (27, 6), (24, 12), (8, 12)], belly)
    b.rect(2, 24, 30, 28, dark)
    # facetas
    b.line(8, 12, 8, 27, accent)
    b.line(24, 12, 24, 27, accent)
    b.line(2, 18, 30, 18, accent)
    # pezinhos
    b.poly([(4, 27), (10, 27), (9, 31), (3, 31)], dark)
    b.poly([(22, 27), (28, 27), (29, 31), (23, 31)], dark)
    # bracinhos
    b.poly([(2, 16), (-1, 21), (3, 22)], body)
    b.poly([(30, 16), (33, 21), (29, 22)], body)
    # rachaduras
    b.line(11, 14, 15, 21, dark)
    b.line(20, 13, 17, 23, dark)
    im, b = outlined(im)
    if not back:
        b.ell(10, 19, 14, 23, '#151515')
        b.ell(18, 19, 22, 23, '#151515')
        b.rect(11, 20, 12, 21, '#d0c0a8')
        b.rect(19, 20, 20, 21, '#d0c0a8')
        b.rect(14, 25, 18, 25, dark)
    else:
        b.ell(14, 13, 18, 18, accent)
        b.line(16, 8, 16, 26, dark)
        b.line(6, 15, 26, 23, dark)
    return im


def draw_areinha(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # base de areia
    b.ell(4, 24, 28, 31, accent)
    # redemoinho em cone
    b.poly([(16, 3), (9, 12), (23, 18), (26, 27), (6, 27)], body)
    b.poly([(16, 8), (12, 14), (22, 19), (24, 26), (8, 26)], belly)
    # espirais de areia
    b.line(10, 12, 21, 16, dark)
    b.line(8, 18, 24, 22, dark)
    b.line(7, 24, 25, 24, dark)
    # graos
    for x, y in ((4, 12), (28, 14), (3, 20), (29, 21), (16, 1)):
        b.px(x, y, accent)
    im, b = outlined(im)
    if not back:
        b.ell(12, 16, 16, 20, '#151515')
        b.ell(18, 16, 22, 20, '#151515')
        b.rect(13, 16, 14, 17, '#f0e0b8')
        b.rect(19, 16, 20, 17, '#f0e0b8')
        b.rect(15, 22, 18, 22, dark)
    else:
        b.line(16, 6, 16, 25, accent)
        b.line(9, 14, 20, 20, accent)
        b.ell(13, 21, 19, 26, accent)
    return im


def draw_dunazor(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # duna / areia ao redor
    b.ell(0, 22, 32, 31, accent)
    # corpo segmentado saindo da areia
    b.ell(6, 10, 26, 27, body)
    b.ell(9, 14, 23, 26, belly)
    for y in (14, 18, 22):
        b.line(7, y, 25, y, dark)
    # boca circular com aneis e dentes
    b.ell(10, 3, 26, 19, dark)
    b.ell(13, 6, 23, 16, '#685020')
    b.ell(15, 8, 21, 14, accent)
    for ang in (0, 45, 90, 135, 180, 225, 270, 315):
        import math as _m
        x = 18 + int(7 * _m.cos(_m.radians(ang)))
        y = 11 + int(7 * _m.sin(_m.radians(ang)))
        b.poly([(x, y), (x + 1, y + 2), (x + 2, y)], '#f0e0c0')
    # areia levantada
    b.ell(0, 24, 8, 30, belly)
    b.ell(24, 24, 32, 30, belly)
    im, b = outlined(im)
    if not back:
        b.ell(13, 13, 16, 16, '#f0f0d0')
        b.ell(20, 13, 23, 16, '#f0f0d0')
        b.px(14, 14, '#151515')
        b.px(21, 14, '#151515')
    else:
        for y in (12, 16, 20, 24):
            b.line(10, y, 22, y - 2, accent)
        b.line(16, 8, 16, 24, dark)
    return im


def draw_nevinha(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # bola de neve com bordas fofas
    b.ell(6, 8, 26, 30, body)
    b.ell(4, 12, 12, 22, body)
    b.ell(20, 12, 28, 22, body)
    b.ell(9, 6, 23, 18, body)
    b.ell(10, 16, 22, 28, belly)
    # sombra
    b.ell(10, 25, 22, 30, dark)
    # flocos
    b.poly([(3, 6), (2, 10), (5, 9)], accent)
    b.poly([(29, 8), (30, 12), (27, 11)], accent)
    b.px(6, 3, '#f0faff')
    b.px(25, 2, '#f0faff')
    # pezinhos
    b.ell(9, 28, 14, 31, body)
    b.ell(18, 28, 23, 31, body)
    im, b = outlined(im)
    if not back:
        _eyes(b, (12, 20), 16)
        b.rect(15, 21, 18, 21, '#6090a0')
        b.px(11, 14, '#ffffff')
    else:
        b.poly([(16, 4), (12, 10), (16, 14), (20, 10)], accent)
        b.line(16, 6, 16, 13, '#f0faff')
        b.line(11, 8, 21, 12, '#f0faff')
    return im


def draw_glacial(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # agua ao redor
    b.ell(0, 24, 32, 31, dark)
    for x in (2, 9, 16, 23, 29):
        b.rect(x, 25, min(x + 2, 31), 25, accent)
    # iceberg angular
    b.poly([(5, 12), (12, 4), (21, 5), (27, 12), (29, 24), (3, 24)], body)
    b.poly([(7, 13), (13, 7), (20, 8), (26, 13), (26, 20), (7, 20)], belly)
    b.poly([(3, 20), (29, 20), (29, 24), (3, 24)], accent)
    # picos de gelo
    b.poly([(11, 5), (8, 0), (14, 4)], '#e0f8ff')
    b.poly([(20, 6), (24, 1), (21, 7)], '#e0f8ff')
    # nadadeira/cauda de baleia
    b.poly([(25, 17), (32, 13), (30, 22)], accent)
    b.line(27, 17, 31, 15, '#e0f8ff')
    # rachaduras
    b.line(10, 12, 14, 19, accent)
    b.line(21, 10, 18, 18, accent)
    im, b = outlined(im)
    if not back:
        b.ell(10, 14, 14, 18, '#151515')
        b.ell(19, 14, 23, 18, '#151515')
        b.rect(11, 14, 12, 15, '#e0f8ff')
        b.rect(20, 14, 21, 15, '#e0f8ff')
        b.rect(15, 21, 18, 21, '#204870')
    else:
        b.poly([(16, 3), (11, 9), (16, 14), (21, 9)], '#e0f8ff')
        b.line(16, 5, 16, 18, accent)
        b.line(7, 14, 25, 20, accent)
    return im


def draw_chispa(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # corpo de anfibio baixinho
    b.ell(7, 15, 25, 28, body)
    b.ell(10, 19, 22, 27, belly)
    # pernas longas dobradas
    b.poly([(8, 24), (3, 26), (4, 31), (10, 28)], body)
    b.poly([(24, 24), (29, 26), (28, 31), (22, 28)], body)
    b.poly([(3, 29), (0, 31), (4, 31)], accent)
    b.poly([(29, 29), (32, 31), (28, 31)], accent)
    # cabeca larga de sapo
    b.ell(7, 8, 25, 20, body)
    b.ell(11, 13, 21, 19, belly)
    # olhos saltados
    b.ell(8, 5, 14, 12, body)
    b.ell(18, 5, 24, 12, body)
    # bochechas eletricas
    b.ell(12, 14, 16, 18, accent)
    b.ell(17, 14, 21, 18, accent)
    # raio na testa
    b.poly([(15, 7), (13, 11), (16, 10), (15, 13), (19, 8), (16, 9)],
           accent)
    im, b = outlined(im)
    if not back:
        b.ell(9, 7, 13, 11, '#151515')
        b.ell(19, 7, 23, 11, '#151515')
        b.rect(10, 7, 11, 8, '#fff8b0')
        b.rect(20, 7, 21, 8, '#fff8b0')
        b.rect(11, 8, 12, 9, '#151515')
        b.rect(21, 8, 22, 9, '#151515')
        b.line(13, 16, 19, 16, dark)
    else:
        b.poly([(16, 8), (12, 13), (16, 15), (14, 20), (21, 14), (17, 13)],
               accent)
        b.line(16, 9, 16, 22, dark)
    return im


def draw_folhaco(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # monte de folhas enroladas
    b.ell(5, 10, 27, 30, body)
    b.ell(7, 16, 25, 29, belly)
    # camadas de folhas
    for i, y in enumerate((12, 16, 20, 24)):
        b.poly([(4, y), (16, y - 4), (28, y), (24, y + 4), (8, y + 4)], accent)
        b.line(8, y + 1, 24, y + 1, dark)
    # pecíolos
    b.line(9, 10, 4, 5, dark)
    b.line(23, 10, 28, 5, dark)
    b.poly([(4, 5), (1, 2), (6, 3)], accent)
    b.poly([(28, 5), (31, 2), (26, 3)], accent)
    # pezinhos
    b.ell(8, 27, 13, 31, body)
    b.ell(19, 27, 24, 31, body)
    im, b = outlined(im)
    if not back:
        _eyes(b, (12, 20), 18)
        b.rect(15, 22, 18, 22, '#305818')
        b.px(11, 16, '#d8f0a0')
    else:
        b.poly([(16, 6), (9, 11), (16, 16), (23, 11)], accent)
        b.line(16, 8, 16, 20, dark)
        b.line(7, 15, 25, 22, dark)
    return im


def draw_braseiro(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # fumaca
    b.poly([(14, 3), (11, 8), (15, 7), (13, 11), (18, 6)], dark)
    b.px(10, 2, accent)
    b.px(19, 1, accent)
    # corpo redondo
    b.ell(7, 11, 25, 29, body)
    b.ell(10, 22, 22, 29, dark)
    b.ell(11, 16, 21, 27, belly)
    # fornalha no peito
    b.poly([(11, 18), (21, 18), (20, 26), (12, 26)], '#3a1a10')
    for x in (13, 16, 19):
        b.rect(x, 20, x + 1, 24, '#ffb020')
    b.rect(12, 18, 20, 18, accent)
    b.rect(12, 26, 20, 26, accent)
    # bracinhos e pezinhos
    b.ell(4, 19, 8, 24, body)
    b.ell(24, 19, 28, 24, body)
    b.ell(8, 27, 13, 31, body)
    b.ell(19, 27, 24, 31, body)
    # brasas
    b.px(5, 16, '#ffb020')
    b.px(28, 17, '#ffb020')
    im, b = outlined(im)
    if not back:
        _eyes(b, (12, 20), 14)
        b.rect(15, 15, 17, 15, '#803010')
    else:
        b.poly([(12, 12), (16, 8), (20, 12), (18, 19), (14, 19)], accent)
        b.line(16, 11, 16, 22, '#ffb020')
        b.line(9, 16, 23, 22, dark)
    return im


def draw_marulho(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # corpo em onda com crista enrolada
    b.poly([(3, 26), (3, 17), (8, 10), (16, 8), (20, 12), (16, 14),
            (24, 16), (28, 22), (29, 27)], body)
    b.ell(6, 18, 28, 30, body)
    b.ell(9, 22, 25, 29, belly)
    # crista espumante
    b.poly([(8, 10), (16, 8), (20, 12), (16, 14), (13, 12)], '#e8f4ff')
    b.poly([(9, 13), (12, 11), (13, 15)], '#ffffff')
    # cauda/nadadeira
    b.poly([(24, 22), (31, 18), (29, 27)], accent)
    # gotas
    b.poly([(4, 8), (3, 12), (6, 10)], accent)
    b.poly([(22, 9), (24, 13), (20, 12)], accent)
    b.px(28, 12, '#e8f4ff')
    im, b = outlined(im)
    if not back:
        b.ell(10, 19, 14, 23, '#151515')
        b.ell(18, 18, 22, 22, '#151515')
        b.rect(11, 19, 12, 20, '#e8f4ff')
        b.rect(19, 18, 20, 19, '#e8f4ff')
        b.rect(15, 24, 18, 24, '#204870')
    else:
        b.poly([(16, 9), (11, 14), (16, 18), (21, 14)], '#e8f4ff')
        b.line(16, 11, 16, 22, accent)
        b.line(6, 18, 26, 24, dark)
    return im


def draw_pedregulho(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # poeira de rolagem
    b.ell(0, 25, 7, 31, accent)
    b.ell(25, 25, 32, 31, accent)
    # pedra redonda grande
    b.ell(5, 8, 27, 30, body)
    b.ell(8, 12, 24, 28, belly)
    b.ell(10, 22, 22, 29, dark)
    # facetas/gretas
    b.line(10, 14, 15, 21, accent)
    b.line(22, 13, 18, 22, accent)
    b.line(8, 20, 24, 20, accent)
    # bracinhos curtos
    b.ell(3, 20, 7, 24, body)
    b.ell(25, 20, 29, 24, body)
    im, b = outlined(im)
    if not back:
        b.ell(10, 15, 14, 19, '#151515')
        b.ell(18, 15, 22, 19, '#151515')
        b.rect(11, 15, 12, 16, '#d0c0a8')
        b.rect(19, 15, 20, 16, '#d0c0a8')
        b.line(12, 12, 15, 13, dark)
        b.line(20, 12, 17, 13, dark)
        b.rect(14, 23, 18, 23, dark)
    else:
        b.ell(13, 10, 19, 16, accent)
        b.line(16, 11, 16, 25, dark)
        b.line(7, 16, 25, 24, dark)
    return im


def _dragon_wing(b, accent, dark, x0, y0, big):
    if big:
        b.poly([(x0, y0), (x0 - 9, y0 - 9), (x0 - 12, y0 - 2),
                (x0 - 7, y0 + 2), (x0 - 11, y0 + 6), (x0, y0 + 6)], accent)
        b.line(x0 - 9, y0 - 7, x0 - 2, y0 + 4, dark)
        b.line(x0 - 11, y0 - 2, x0 - 2, y0 + 2, dark)
    else:
        b.poly([(x0, y0), (x0 - 6, y0 - 6), (x0 - 8, y0 - 1),
                (x0 - 4, y0 + 2), (x0, y0 + 4)], accent)
        b.line(x0 - 5, y0 - 4, x0 - 1, y0 + 2, dark)


def draw_drakito(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # cauda
    b.poly([(20, 23), (29, 21), (27, 27), (21, 28)], body)
    b.poly([(28, 21), (31, 22), (29, 26)], accent)
    # pequenas asas
    _dragon_wing(b, accent, dark, 11, 16, False)
    _dragon_wing(b, accent, dark, 21, 16, False)
    b.poly([(21, 16), (27, 10), (29, 14), (24, 18)], accent)
    # pes
    b.ell(10, 26, 15, 31, body)
    b.ell(17, 26, 22, 31, body)
    # corpo
    b.ell(9, 15, 23, 29, body)
    b.ell(11, 20, 21, 28, belly)
    # cabeca grande
    b.ell(8, 4, 24, 19, body)
    b.ell(12, 12, 20, 18, belly)
    # chifres pequenos
    b.poly([(10, 6), (7, 1), (12, 5)], accent)
    b.poly([(22, 6), (25, 1), (20, 5)], accent)
    # crista
    b.poly([(14, 4), (16, 0), (18, 4)], accent)
    im, b = outlined(im)
    if not back:
        _eyes(b, (13, 20), 10)
        b.poly([(14, 15), (17, 15), (16, 17)], '#ffffff')
        b.line(12, 8, 16, 9, dark)
        b.line(21, 8, 17, 9, dark)
    else:
        b.poly([(16, 3), (13, 8), (16, 12), (19, 8)], accent)
        b.line(16, 5, 16, 20, dark)
        b.poly([(12, 17), (16, 23), (20, 17)], accent)
    return im


def draw_drakon(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # cauda longa
    b.poly([(20, 21), (31, 24), (30, 29), (24, 26), (21, 27)], body)
    b.poly([(30, 24), (32, 26), (30, 29)], accent)
    # asas grandes
    _dragon_wing(b, accent, dark, 10, 14, True)
    b.poly([(22, 14), (31, 5), (33, 11), (27, 17), (33, 20), (23, 19)],
           accent)
    b.line(26, 10, 23, 17, dark)
    b.line(31, 14, 24, 17, dark)
    # pernas
    b.poly([(8, 24), (14, 24), (13, 31), (7, 31)], body)
    b.poly([(19, 24), (25, 24), (26, 31), (20, 31)], body)
    b.poly([(7, 29), (5, 31), (10, 31)], '#f0f0e0')
    b.poly([(26, 29), (28, 31), (23, 31)], '#f0f0e0')
    # corpo
    b.ell(8, 13, 24, 28, body)
    b.ell(11, 18, 21, 27, belly)
    # pescoco
    b.poly([(13, 12), (17, 4), (22, 12)], body)
    # cabeca
    b.ell(11, 3, 24, 15, body)
    b.ell(15, 9, 22, 14, belly)
    # chifres
    b.poly([(12, 4), (7, -2), (14, 5)], accent)
    b.poly([(23, 4), (28, -2), (21, 5)], accent)
    # espinhos dorsais
    b.poly([(12, 12), (14, 7), (17, 12)], accent)
    im, b = outlined(im)
    if not back:
        _eyes(b, (14, 21), 8)
        b.line(11, 6, 15, 7, dark)
        b.line(25, 6, 20, 7, dark)
        b.poly([(15, 12), (19, 12), (17, 14)], '#ffffff')
    else:
        b.poly([(13, 4), (17, 0), (21, 4), (19, 10), (15, 10)], accent)
        b.line(17, 3, 17, 20, dark)
        b.poly([(11, 14), (16, 20), (21, 14)], accent)
    return im


def draw_dracorei(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # cauda serpenteante
    b.poly([(18, 22), (26, 26), (31, 22), (30, 30), (22, 28), (19, 27)],
           body)
    b.poly([(30, 23), (32, 25), (31, 29)], accent)
    # asas imensas
    b.poly([(10, 12), (0, 1), (0, 8), (6, 14), (0, 17), (4, 22), (11, 18)],
           accent)
    b.poly([(22, 12), (32, 1), (32, 8), (26, 14), (32, 17), (28, 22),
            (21, 18)], accent)
    b.line(2, 5, 9, 13, '#e8ffff')
    b.line(30, 5, 23, 13, '#e8ffff')
    b.poly([(10, 14), (2, 9), (4, 16), (10, 18)], body)
    b.poly([(22, 14), (30, 9), (28, 16), (22, 18)], body)
    # pernas e garras
    b.poly([(9, 24), (14, 24), (13, 31), (7, 31)], body)
    b.poly([(19, 24), (24, 24), (25, 31), (20, 31)], body)
    b.poly([(7, 29), (4, 31), (10, 31)], '#f0f0e0')
    b.poly([(26, 29), (29, 31), (23, 31)], '#f0f0e0')
    # corpo e peito
    b.ell(8, 13, 24, 28, body)
    b.ell(11, 17, 21, 27, belly)
    b.ell(14, 18, 18, 23, accent)
    # pescoco longo
    b.poly([(12, 11), (15, 3), (20, 11)], body)
    # cabeca
    b.ell(10, 1, 23, 13, body)
    b.ell(14, 7, 21, 12, belly)
    # coroa de chifres
    b.poly([(9, 2), (6, -3), (12, 2)], accent)
    b.poly([(15, 0), (16, -4), (18, 0)], accent)
    b.poly([(23, 2), (26, -3), (20, 2)], accent)
    im, b = outlined(im)
    if not back:
        b.ell(13, 6, 16, 10, accent)
        b.ell(19, 6, 22, 10, accent)
        b.px(14, 7, '#ffffff')
        b.px(20, 7, '#ffffff')
        b.line(12, 3, 16, 4, dark)
        b.line(23, 3, 19, 4, dark)
        b.poly([(15, 10), (19, 10), (17, 12)], '#ffffff')
    else:
        b.poly([(11, 2), (16, -2), (21, 2), (19, 9), (13, 9)], accent)
        b.line(16, 2, 16, 19, dark)
        b.poly([(10, 14), (16, 20), (22, 14)], accent)
    return im


def _mole(b, body, belly, accent, dark, big):
    claw = '#e8d8c0'
    snout = '#d09090'
    if big:
        body_top, head_top, head_bot = 12, 3, 20
        body_box = (4, body_top, 28, 29)
        head_box = (7, head_top, 25, head_bot)
        ear_y = (1, 7)
        snout_y = 16
    else:
        body_top, head_top, head_bot = 14, 7, 21
        body_box = (7, body_top, 25, 29)
        head_box = (9, head_top, 23, head_bot)
        ear_y = (5, 11)
        snout_y = 17
    # bracos escavadores, com garras que ultrapassam o corpo (silhueta)
    b.ell(1, 22, 10, 29, body)
    b.ell(22, 22, 31, 29, body)
    for x in (1, 4, 8):
        b.poly([(x, 24), (x - 2, 31), (x + 2, 26)], claw)
    for x in (24, 28, 31):
        b.poly([(x, 24), (x - 2, 26), (x + 2, 31)], claw)
    # corpo atarracado
    b.ell(body_box[0], body_box[1], body_box[2], body_box[3], body)
    b.ell(9, body_top + 4, 23, 28, belly)
    # cabeca e focinho saliente
    b.ell(head_box[0], head_box[1], head_box[2], head_box[3], body)
    b.poly([(14, snout_y), (23, snout_y + 1), (18, 28)], snout)
    b.px(18, 27, dark)
    b.px(20, 27, dark)
    # orelhas
    b.ell(8, ear_y[0], 14, ear_y[1], body)
    b.ell(18, ear_y[0], 24, ear_y[1], body)
    return b.im


def draw_toupeirinha(body, belly, accent, dark, back):
    im = _mole(Brush(canvas(32, 32)), body, belly, accent, dark, False)
    im, b = outlined(im)
    if not back:
        b.ell(11, 13, 14, 16, '#151515')
        b.ell(18, 13, 21, 16, '#151515')
        b.px(12, 13, '#ffffff')
        b.px(19, 13, '#ffffff')
        b.rect(15, 18, 18, 18, '#685840')
    else:
        b.line(8, 14, 24, 20, dark)
        b.line(10, 20, 22, 14, dark)
        b.poly([(16, 14), (21, 19), (11, 19)], accent)
    return im


def draw_toupeirao(body, belly, accent, dark, back):
    im = _mole(Brush(canvas(32, 32)), body, belly, accent, dark, True)
    im, b = outlined(im)
    if not back:
        b.ell(11, 10, 14, 14, '#151515')
        b.ell(18, 10, 21, 14, '#151515')
        b.px(12, 10, '#ffffff')
        b.px(19, 10, '#ffffff')
        b.line(11, 17, 21, 17, dark)
    else:
        b.line(7, 12, 25, 20, dark)
        b.line(9, 20, 23, 12, dark)
        b.poly([(16, 11), (22, 18), (10, 18)], accent)
    return im


def draw_terramole(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    claw = '#e8e0d0'
    # corpo colossal
    b.ell(2, 8, 30, 31, body)
    b.ell(6, 14, 26, 30, belly)
    # placas de rocha nas costas
    b.poly([(6, 10), (11, 3), (16, 7), (21, 3), (26, 10), (23, 15), (9, 15)],
           dark)
    b.line(9, 9, 8, 14, accent)
    b.line(16, 7, 16, 14, accent)
    b.line(23, 9, 24, 14, accent)
    # patas e garras enormes
    b.ell(0, 22, 11, 31, body)
    b.ell(21, 22, 32, 31, body)
    for x in (1, 5, 9):
        b.poly([(x, 24), (x - 2, 31), (x + 3, 27)], claw)
    for x in (22, 26, 30):
        b.poly([(x, 24), (x - 2, 31), (x + 3, 27)], claw)
    # focinho estrelado
    b.poly([(16, 13), (24, 16), (16, 20)], '#d09090')
    for x, y in ((22, 14), (24, 16), (22, 18)):
        b.line(16, 16, x, y, '#d09090')
    # olhos pequenos
    b.ell(9, 11, 13, 15, body)
    b.ell(20, 11, 24, 15, body)
    im, b = outlined(im)
    if not back:
        b.px(11, 13, '#151515')
        b.px(21, 13, '#151515')
        b.px(24, 16, '#151515')
    else:
        b.line(6, 12, 26, 22, accent)
        b.line(26, 12, 6, 22, accent)
        b.poly([(16, 9), (23, 18), (9, 18)], dark)
    return im


def draw_morceguinho(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # asas de morcego
    b.poly([(12, 13), (2, 8), (0, 14), (6, 16), (2, 20), (11, 19)], accent)
    b.poly([(20, 13), (30, 8), (32, 14), (26, 16), (30, 20), (21, 19)], accent)
    b.line(4, 11, 10, 17, dark)
    b.line(28, 11, 22, 17, dark)
    # corpo pequeno
    b.ell(11, 13, 21, 27, body)
    b.ell(13, 18, 19, 26, belly)
    # orelhas grandes
    b.poly([(11, 12), (7, 2), (15, 10)], body)
    b.poly([(21, 12), (25, 2), (17, 10)], body)
    b.poly([(11, 11), (9, 5), (14, 10)], accent)
    b.poly([(21, 11), (23, 5), (18, 10)], accent)
    # cabeca
    b.ell(10, 8, 22, 18, body)
    # presas
    b.poly([(13, 16), (14, 19), (15, 16)], '#ffffff')
    b.poly([(17, 16), (18, 19), (19, 16)], '#ffffff')
    # pes
    b.poly([(12, 25), (11, 31), (15, 28)], accent)
    b.poly([(20, 25), (21, 31), (17, 28)], accent)
    im, b = outlined(im)
    if not back:
        _eyes(b, (13, 19), 12)
        b.rect(15, 18, 17, 18, '#607890')
    else:
        b.poly([(16, 9), (12, 14), (16, 16), (20, 14)], accent)
        b.line(16, 10, 16, 22, dark)
    return im


def draw_morcegao(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # asas maiores e recortadas
    b.poly([(12, 12), (1, 4), (0, 11), (6, 13), (1, 17), (5, 22), (12, 18)],
           accent)
    b.poly([(20, 12), (31, 4), (32, 11), (26, 13), (31, 17), (27, 22),
            (20, 18)], accent)
    b.line(3, 7, 11, 15, dark)
    b.line(29, 7, 21, 15, dark)
    b.line(2, 15, 9, 18, dark)
    b.line(30, 15, 23, 18, dark)
    b.poly([(12, 14), (4, 10), (6, 17), (12, 18)], body)
    b.poly([(20, 14), (28, 10), (26, 17), (20, 18)], body)
    # corpo
    b.ell(10, 12, 22, 28, body)
    b.ell(12, 17, 20, 27, belly)
    # orelhas
    b.poly([(10, 12), (6, 1), (15, 10)], body)
    b.poly([(22, 12), (26, 1), (17, 10)], body)
    b.poly([(10, 10), (8, 4), (13, 9)], accent)
    b.poly([(22, 10), (24, 4), (19, 9)], accent)
    # cabeca e presas
    b.ell(9, 7, 23, 18, body)
    b.poly([(12, 16), (13, 20), (15, 16)], '#ffffff')
    b.poly([(17, 16), (19, 20), (20, 16)], '#ffffff')
    # garras
    b.poly([(12, 26), (10, 31), (15, 28)], accent)
    b.poly([(20, 26), (22, 31), (17, 28)], accent)
    im, b = outlined(im)
    if not back:
        _eyes(b, (12, 20), 11)
        b.rect(15, 18, 18, 18, '#485870')
    else:
        b.poly([(16, 8), (11, 13), (16, 16), (21, 13)], accent)
        b.line(16, 9, 16, 23, dark)
        b.line(8, 15, 24, 21, dark)
    return im


def draw_vampiro(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    # capa/gola alta
    b.poly([(16, 12), (5, 4), (3, 10), (8, 14), (3, 20), (6, 26), (14, 20)],
           dark)
    b.poly([(16, 12), (27, 4), (29, 10), (24, 14), (29, 20), (26, 26),
            (18, 20)], dark)
    b.poly([(14, 20), (10, 31), (16, 28), (22, 31), (18, 20)], accent)
    # asas
    b.poly([(12, 11), (1, 3), (0, 10), (6, 13), (1, 18), (12, 17)], accent)
    b.poly([(20, 11), (31, 3), (32, 10), (26, 13), (31, 18), (20, 17)], accent)
    b.line(3, 6, 10, 14, dark)
    b.line(29, 6, 22, 14, dark)
    # corpo
    b.ell(11, 12, 21, 27, body)
    b.ell(13, 17, 19, 26, belly)
    # cabeca
    b.ell(9, 6, 23, 17, body)
    # orelhas pontudas
    b.poly([(10, 8), (7, 0), (14, 7)], body)
    b.poly([(22, 8), (25, 0), (18, 7)], body)
    # gola do manto
    b.poly([(9, 16), (16, 20), (23, 16), (21, 22), (11, 22)], accent)
    # presas
    b.poly([(13, 15), (14, 19), (16, 15)], '#ffffff')
    b.poly([(16, 15), (18, 19), (19, 15)], '#ffffff')
    # medalhao
    b.ell(14, 22, 18, 26, '#e8c040')
    b.px(16, 23, '#a02020')
    im, b = outlined(im)
    if not back:
        b.ell(12, 10, 15, 13, '#a02020')
        b.ell(19, 10, 22, 13, '#a02020')
        b.px(13, 10, '#fff0f0')
        b.px(20, 10, '#fff0f0')
        b.px(13, 11, '#151515')
        b.px(20, 11, '#151515')
    else:
        b.poly([(16, 4), (10, 9), (16, 14), (22, 9)], accent)
        b.line(16, 6, 16, 20, dark)
        b.poly([(12, 18), (16, 24), (20, 18)], accent)
    return im


def draw_abelhinha(body, belly, accent, dark, back):
    im = canvas(32, 32)
    b = Brush(im)
    yellow = '#f0c030'
    black = '#3a3020'
    wing = '#e8f0f8'
    # asas
    b.ell(10, 3, 20, 13, wing)
    b.ell(18, 4, 28, 14, wing)
    b.ell(12, 5, 18, 12, '#c8e0f0')
    b.ell(20, 6, 26, 13, '#c8e0f0')
    # corpo listrado
    b.ell(10, 12, 22, 30, yellow)
    b.rect(10, 17, 22, 20, black)
    b.rect(10, 24, 22, 26, black)
    # ferrão
    b.poly([(16, 29), (12, 32), (20, 32)], black)
    # patas
    for x in (11, 21):
        b.line(x, 20, x - 2, 25, dark)
        b.line(x, 25, x - 1, 29, dark)
    # cabeca
    b.ell(10, 6, 22, 17, yellow)
    b.ell(13, 11, 19, 16, black)
    # olhos grandes
    b.ell(11, 8, 15, 13, '#ffffff')
    b.ell(17, 8, 21, 13, '#ffffff')
    # antenas
    b.line(13, 6, 10, 1, dark)
    b.line(19, 6, 22, 1, dark)
    b.px(10, 1, accent)
    b.px(22, 1, accent)
    im, b = outlined(im)
    if not back:
        b.ell(12, 9, 14, 11, '#151515')
        b.ell(18, 9, 20, 11, '#151515')
        b.px(13, 9, '#ffffff')
        b.px(19, 9, '#ffffff')
    else:
        b.rect(13, 17, 19, 20, black)
        b.rect(13, 24, 19, 26, black)
        b.line(16, 7, 16, 16, yellow)
    return im


SPECIES_DRAW = {
    'brasito': draw_brasito,
    'chamarao': draw_chamarao,
    'vulcarao': draw_vulcarao,
    'gotinha': draw_gotinha,
    'marezao': draw_marezao,
    'abissal': draw_abissal,
    'folhinha': draw_folhinha,
    'florestao': draw_florestao,
    'selval': draw_selval,
    'faisca': draw_faisca,
    'trovoso': draw_trovoso,
    'tempestral': draw_tempestral,
    'pedrita': draw_pedrita,
    'rochedo': draw_rochedo,
    'colosso': draw_colosso,
    'pipiu': draw_pipiu,
    'gavio': draw_gavio,
    'ventor': draw_ventor,
    'floco': draw_floco,
    'geada': draw_geada,
    'avalanche': draw_avalanche,
    'dracoluz': draw_dracoluz,
    'larvinha': draw_larvinha,
    'casulito': draw_casulito,
    'besouroso': draw_besouroso,
    'mentinho': draw_mentinho,
    'vidente': draw_vidente,
    'oraculo': draw_oraculo,
    'fumacinha': draw_fumacinha,
    'assombro': draw_assombro,
    'espectro': draw_espectro,
    'brigolino': draw_brigolino,
    'lutador': draw_lutador,
    'campeao': draw_campeao,
    'toxinho': draw_toxinho,
    'peconhento': draw_peconhento,
    'venenarca': draw_venenarca,
    'brisinha': draw_brisinha,
    'vendaval': draw_vendaval,
    'seixinho': draw_seixinho,
    'granito': draw_granito,
    'areinha': draw_areinha,
    'dunazor': draw_dunazor,
    'nevinha': draw_nevinha,
    'glacial': draw_glacial,
    'chispa': draw_chispa,
    'folhaco': draw_folhaco,
    'braseiro': draw_braseiro,
    'marulho': draw_marulho,
    'pedregulho': draw_pedregulho,
    'drakito': draw_drakito,
    'drakon': draw_drakon,
    'dracorei': draw_dracorei,
    'toupeirinha': draw_toupeirinha,
    'toupeirao': draw_toupeirao,
    'terramole': draw_terramole,
    'morceguinho': draw_morceguinho,
    'morcegao': draw_morcegao,
    'vampiro': draw_vampiro,
    'abelhinha': draw_abelhinha,
}


def draw_species(cid, kind, body, belly, accent, dark, stage, back):
    fn = SPECIES_DRAW.get(cid)
    if fn is not None:
        return fn(body, belly, accent, dark, back)
    return creature(kind, body, belly, accent, dark, stage, back)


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
        im = draw_species(cid, kind, body, belly, acc, dark, stage, back)
        im.save(os.path.join(OUT, 'creatures', f'{cid}_{"back" if back else "front"}.png'))

if 'creatures' in _ONLY:
    print('Criaturas geradas em', os.path.abspath(os.path.join(OUT, 'creatures')))
    raise SystemExit(0)


# ------------------------------------------------------------------- ITENS
ITEMS_DIR = os.path.join(OUT, 'items')
BADGES_DIR = os.path.join(OUT, 'badges')
os.makedirs(ITEMS_DIR, exist_ok=True)
os.makedirs(BADGES_DIR, exist_ok=True)


def ball(main='#e03030', variant='poke'):
    """Poké Bola 16x16 (metade superior colorida, inferior clara, faixa e botão)."""
    hi = {
        'poke': '#ff8a70',
        'great': '#8ab8ff',
        'ultra': '#f0c020',
        'master': '#e0a0ff',
    }.get(variant, '#ffffff')
    bottom = '#f8f8e8'
    shade = '#c8c8b8'
    im = canvas(16, 16)
    px = im.load()
    cx = cy = 7.5
    for y in range(16):
        for x in range(16):
            dx, dy = x - cx, y - cy
            d = (dx * dx + dy * dy) ** 0.5
            if d > 7.6:
                continue
            if d > 6.4:
                color = OUTLINE
            elif d <= 2.3:
                color = OUTLINE if d > 1.3 else '#ffffff'
            elif abs(dy) <= 0.8:
                color = OUTLINE
            elif dy < 0:
                color = main
                if variant == 'ultra' and x in (4, 11) and y in (4, 5):
                    color = hi
                elif dx < -0.8 and dy < -0.8 and d < 5.0:
                    color = hi
            else:
                color = bottom
                if dx > 1.0 and dy > 1.0 and d < 5.4:
                    color = shade
            px[x, y] = rgba(color)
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


GLYPH_SHAPES = {
    'normal': [(3, 0), (4, 2), (7, 3), (4, 4), (3, 7), (2, 4), (0, 3), (2, 2)],
    'fire': [(3, 0), (5, 2), (4, 4), (6, 5), (5, 7), (2, 7), (1, 5), (2, 2)],
    'water': [(3, 0), (6, 4), (5, 7), (1, 7), (0, 4)],
    'electric': [(3, 0), (7, 0), (4, 3), (6, 3), (2, 7), (3, 4), (1, 4)],
    'grass': [(1, 6), (2, 2), (5, 0), (6, 1), (5, 5), (2, 6)],
    'rock': [(0, 6), (1, 3), (3, 2), (5, 3), (7, 6)],
    'ground': [(0, 6), (1, 3), (3, 2), (5, 3), (7, 6)],
    'flying': [(0, 6), (2, 1), (6, 0), (5, 3), (3, 4), (1, 7)],
    'dragon': [(1, 0), (5, 0), (6, 2), (4, 7), (3, 2)],
    'fighting': None,
    'poison': None,
    'ice': None,
    'psychic': None,
    'bug': None,
    'ghost': None,
}


def draw_glyph(b, kind, color='#ffffff', ox=0, oy=0):
    """Símbolo de 7x7 (com sombra) usado em frascos, pedras e cartuchos."""
    def put(shape, c, dx=0, dy=0):
        b.poly([(x + ox + dx, y + oy + dy) for (x, y) in shape], c)

    def shadow_then(shape):
        put(shape, OUTLINE, 1, 1)
        put(shape, color)

    if kind == 'poison':
        shadow_then([(1, 0), (5, 0), (6, 2), (5, 5), (4, 6), (3, 6),
                     (2, 5), (1, 7), (0, 5), (0, 2)])
        b.px(2 + ox, 2 + oy, OUTLINE)
        b.px(4 + ox, 2 + oy, OUTLINE)
        b.rect(2 + ox, 4 + oy, 4 + ox, 4 + oy, OUTLINE)
        return
    if kind == 'ground':
        shadow_then([(0, 6), (0, 5), (1, 3), (2, 4), (3, 2), (4, 4),
                     (5, 3), (7, 5), (7, 6)])
        return
    if kind == 'rock':
        shadow_then([(0, 5), (1, 2), (3, 0), (5, 1), (7, 4), (6, 7), (2, 7)])
        put([(2, 3), (4, 4), (3, 5)], OUTLINE)
        return
    if kind in ('normal', 'fire', 'water', 'electric', 'grass',
                'flying', 'dragon'):
        shadow_then(GLYPH_SHAPES[kind])
        if kind == 'grass':
            put([(2, 4), (4, 2)], OUTLINE)
            put([(2, 3), (4, 2)], color)
        return
    if kind == 'ice':
        for pts in [((0, 3), (7, 3)), ((3, 0), (3, 7)),
                    ((1, 1), (5, 5)), ((5, 1), (1, 5))]:
            b.line(pts[0][0] + ox, pts[0][1] + oy,
                   pts[1][0] + ox, pts[1][1] + oy, color)
        b.px(3 + ox, 3 + oy, color)
        return
    if kind == 'fighting':
        b.rect(0 + ox, 2 + oy, 5 + ox, 6 + oy, OUTLINE)
        b.rect(1 + ox, 3 + oy, 4 + ox, 5 + oy, color)
        for x in (1, 3, 5):
            b.px(x + ox, 1 + oy, color)
        return
    if kind == 'psychic':
        b.ell(0 + ox, 1 + oy, 6 + ox, 6 + oy, OUTLINE)
        b.ell(1 + ox, 2 + oy, 5 + ox, 5 + oy, color)
        b.rect(3 + ox, 3 + oy, 4 + ox, 4 + oy, OUTLINE)
        return
    if kind == 'bug':
        b.ell(1 + ox, 0 + oy, 5 + ox, 4 + oy, OUTLINE)
        b.ell(2 + ox, 1 + oy, 4 + ox, 3 + oy, color)
        b.rect(0 + ox, 3 + oy, 6 + ox, 4 + oy, color)
        b.px(2 + ox, 2 + oy, OUTLINE)
        b.px(4 + ox, 2 + oy, OUTLINE)
        return
    if kind == 'ghost':
        b.ell(0 + ox, 0 + oy, 6 + ox, 5 + oy, OUTLINE)
        b.ell(1 + ox, 1 + oy, 5 + ox, 4 + oy, color)
        for x in (0, 2, 4, 6):
            b.px(x + ox, 5 + oy, color)
            b.px(x + ox, 6 + oy, OUTLINE if x in (1, 5) else color)
        return
    if kind == 'sleep':
        for dx, dy, w in [(0, 0, 3), (4, 1, 2)]:
            b.line(0 + ox + dx, 0 + oy + dy, w + ox + dx, 0 + oy + dy, color)
            b.line(w + ox + dx, 0 + oy + dy, 0 + ox + dx, w + oy + dy, color)
            b.line(0 + ox + dx, w + oy + dy, w + ox + dx, w + oy + dy, color)
        return
    if kind == 'sun':
        b.ell(1 + ox, 1 + oy, 4 + ox, 4 + oy, color)
        for dx, dy in [(3, -1), (3, 5), (-1, 3), (5, 3)]:
            b.px(dx + ox, dy + oy, color)
        return
    if kind == 'moon':
        put([(4, 0), (2, 1), (1, 3), (1, 4), (3, 6), (5, 6), (3, 4),
             (3, 2), (4, 1)], color)
        return


def potion_icon(liquid, variant='small'):
    im = canvas(16, 16)
    b = Brush(im)
    if variant == 'small':
        box, neck, cap = (4, 6, 11, 14), (6, 4, 9, 6), (6, 3, 9, 4)
    elif variant == 'medium':
        box, neck, cap = (3, 5, 12, 14), (6, 2, 9, 5), (6, 1, 9, 2)
    elif variant == 'large':
        box, neck, cap = (2, 4, 13, 14), (5, 1, 10, 4), (5, 0, 10, 1)
    else:
        box, neck, cap = (1, 3, 14, 14), (5, 1, 10, 3), (5, 0, 10, 1)
    b.rect(neck[0] - 1, neck[1], neck[2] + 1, neck[3], OUTLINE)
    b.rect(neck[0], neck[1] + 1, neck[2], neck[3] - 1, '#b8c0c8')
    b.rect(cap[0], cap[1], cap[2], cap[3], OUTLINE)
    b.rect(cap[0] + 1, cap[1], cap[2] - 1, cap[3], '#d8dde2')
    b.ell(box[0], box[1], box[2], box[3], OUTLINE)
    b.ell(box[0] + 1, box[1] + 1, box[2] - 1, box[3] - 1, liquid)
    b.ell(box[0] + 2, box[3] - 4, box[2] - 2, box[3] - 2, liquid)
    b.rect(box[0] + 2, box[1] + 2, box[0] + 2, box[3] - 3, '#ffffff')
    b.px(box[0] + 3, box[1] + 2, '#ffffff')
    label_y = box[1] + (6 if variant != 'max' else 7)
    b.rect(box[0] + 2, label_y, box[2] - 2, label_y + 2, '#f0f0e0')
    b.rect(box[0] + 3, label_y + 1, box[2] - 3, label_y + 1, liquid)
    if variant in ('large', 'max'):
        for x in range(box[0] + 3, box[2] - 1, 3):
            b.px(x, box[3] - 3, '#ffffff')
    if variant == 'max':
        for dx, dy in [(0, 0), (2, -1), (-2, -1)]:
            b.px(8 + dx, 2 + dy, '#f8e868')
    return im


def spray_icon(color):
    im = canvas(16, 16)
    b = Brush(im)
    b.rect(6, 4, 10, 7, OUTLINE)
    b.rect(7, 4, 9, 7, color)
    b.rect(3, 4, 7, 5, OUTLINE)
    b.rect(3, 4, 6, 4, '#c8c8c8')
    b.rect(5, 7, 6, 8, '#c8c8c8')
    b.ell(4, 7, 13, 14, OUTLINE)
    b.ell(5, 8, 12, 13, color)
    b.rect(6, 9, 7, 12, '#ffffff')
    b.rect(9, 9, 10, 12, color)
    b.rect(7, 1, 8, 3, '#d8f0ff')
    b.px(5, 2, '#d8f0ff')
    b.px(4, 3, '#d8f0ff')
    b.px(9, 2, '#d8f0ff')
    return im


def status_vial_icon(liquid, symbol):
    im = canvas(16, 16)
    b = Brush(im)
    b.rect(6, 1, 9, 3, OUTLINE)
    b.rect(6, 1, 9, 2, '#d8d8d8')
    b.rect(5, 3, 10, 5, OUTLINE)
    b.rect(6, 3, 9, 5, '#b8c8d8')
    b.ell(3, 5, 12, 14, OUTLINE)
    b.ell(4, 6, 11, 13, liquid)
    b.rect(5, 7, 5, 11, '#ffffff')
    draw_glyph(b, symbol, '#ffffff', ox=5, oy=7)
    return im


def candy_icon():
    im = canvas(16, 16)
    b = Brush(im)
    b.poly([(0, 3), (5, 5), (5, 11), (0, 13)], OUTLINE)
    b.poly([(1, 4), (4, 6), (4, 10), (1, 12)], '#e060a0')
    b.poly([(15, 3), (10, 5), (10, 11), (15, 13)], OUTLINE)
    b.poly([(14, 4), (11, 6), (11, 10), (14, 12)], '#e060a0')
    b.ell(3, 4, 12, 12, OUTLINE)
    b.ell(4, 5, 11, 11, '#f080b8')
    b.rect(4, 7, 11, 8, '#ffffff')
    b.px(6, 6, '#ffffff')
    return im


def pp_up_icon():
    im = canvas(16, 16)
    b = Brush(im)
    b.rect(6, 1, 9, 3, OUTLINE)
    b.rect(6, 1, 9, 2, '#d8d8d8')
    b.rect(5, 3, 10, 5, OUTLINE)
    b.rect(6, 3, 9, 5, '#b8c8d8')
    b.ell(3, 5, 12, 14, OUTLINE)
    b.ell(4, 6, 11, 13, '#40b0a0')
    b.rect(5, 8, 10, 12, '#f0f0e0')
    b.rect(7, 8, 8, 8, '#204020')
    b.px(6, 9, '#204020')
    b.px(9, 9, '#204020')
    b.rect(7, 9, 8, 12, '#204020')
    b.rect(5, 7, 5, 11, '#ffffff')
    return im


def stone_icon(base, light, dark, symbol):
    im = canvas(16, 16)
    b = Brush(im)
    b.poly([(2, 11), (4, 4), (9, 2), (14, 6), (13, 12), (7, 15)], OUTLINE)
    b.poly([(3, 11), (5, 5), (9, 3), (13, 7), (12, 11), (7, 14)], base)
    b.poly([(5, 5), (9, 3), (8, 8), (5, 10)], light)
    b.poly([(8, 8), (13, 7), (12, 11), (7, 14)], dark)
    b.px(6, 7, '#ffffff')
    draw_glyph(b, symbol, '#ffffff', ox=5, oy=6)
    return im


def berry_icon(variant):
    im = canvas(16, 16)
    b = Brush(im)
    if variant == 'oran':
        b.ell(2, 4, 13, 14, OUTLINE)
        b.ell(3, 5, 12, 13, '#3070e0')
        b.ell(4, 6, 7, 9, '#78b0f8')
        b.rect(7, 2, 8, 4, '#408020')
        b.px(9, 1, '#80e060')
    elif variant == 'sitrus':
        b.ell(1, 4, 14, 14, OUTLINE)
        b.ell(2, 5, 13, 13, '#e0b020')
        b.ell(4, 7, 7, 11, '#f8e070')
        b.rect(6, 1, 9, 3, '#408020')
        b.px(4, 2, '#80e060')
        b.line(3, 11, 12, 11, '#a07010')
    elif variant == 'cheri':
        b.ell(5, 6, 12, 13, OUTLINE)
        b.ell(6, 7, 11, 12, '#e03030')
        b.px(7, 8, '#ff9090')
        b.rect(8, 3, 8, 6, '#408020')
        b.poly([(8, 4), (11, 2), (12, 3), (9, 6)], '#408020')
    elif variant == 'chesto':
        b.ell(3, 5, 12, 14, OUTLINE)
        b.ell(4, 6, 11, 13, '#8040b0')
        b.rect(7, 6, 8, 13, '#5a2078')
        b.rect(6, 2, 9, 4, '#604080')
        b.px(5, 2, '#80e060')
    elif variant == 'pecha':
        b.poly([(8, 14), (2, 8), (3, 4), (6, 3), (8, 5), (10, 3),
                (13, 4), (14, 8)], OUTLINE)
        b.poly([(8, 12), (4, 8), (5, 5), (7, 5), (8, 7), (9, 5),
                (11, 5), (12, 8)], '#e078a0')
        b.px(6, 6, '#ffc0d0')
        b.rect(8, 2, 8, 4, '#408020')
    elif variant == 'rawst':
        b.poly([(8, 1), (10, 5), (14, 4), (11, 8), (14, 12), (9, 11),
                (8, 15), (7, 11), (2, 12), (5, 8), (2, 4), (6, 5)], OUTLINE)
        b.poly([(8, 3), (9, 6), (12, 6), (10, 8), (12, 11), (9, 10),
                (8, 13), (7, 10), (4, 11), (6, 8), (4, 6), (7, 6)],
               '#40a040')
        b.px(7, 5, '#a8e080')
        b.rect(8, 0, 8, 2, '#408020')
    else:
        for cx, cy, r in [(4, 9, 3), (10, 8, 3), (7, 4, 2)]:
            b.ell(cx - r, cy - r, cx + r + 1, cy + r + 1, OUTLINE)
            b.ell(cx - r + 1, cy - r + 1, cx + r, cy + r, '#80e040')
            b.px(cx - 1, cy - 1, '#d0ff90')
        b.rect(7, 1, 7, 3, '#408020')
    return im


TYPE_COLORS = {
    'normal': '#909090', 'fire': '#e05020', 'water': '#3070e0',
    'electric': '#e0b020', 'grass': '#38a038', 'ice': '#60c8d8',
    'fighting': '#b04030', 'poison': '#9040a0', 'ground': '#c09040',
    'flying': '#8090e0', 'psychic': '#e05090', 'bug': '#90a020',
    'rock': '#a08840', 'ghost': '#604080', 'dragon': '#6040e0',
}


def tm_card_icon(variant, hm=False):
    type_id, _, number_raw = variant.partition('#')
    number = int(number_raw) if number_raw.isdigit() else 0
    im = canvas(16, 16)
    b = Brush(im)
    frame = '#d8b040' if hm else '#7a8496'
    shell = '#f0cc60' if hm else '#3a4450'
    b.rect(1, 2, 14, 14, OUTLINE)
    b.rect(2, 3, 13, 13, frame)
    b.rect(3, 4, 12, 12, shell)
    b.rect(4, 5, 11, 11, TYPE_COLORS.get(type_id, '#909090'))
    b.rect(4, 5, 4, 11, '#ffffff')
    draw_glyph(b, type_id, '#ffffff', ox=5, oy=6)
    if hm:
        b.rect(2, 3, 2, 13, '#f8e090')
        b.rect(13, 3, 13, 13, '#b08820')
        b.px(2, 3, '#ffffff')
        b.px(13, 3, '#ffffff')
        b.rect(5, 2, 10, 3, OUTLINE)
        b.rect(6, 2, 9, 2, '#f8e090')
    else:
        b.rect(6, 2, 9, 3, OUTLINE)
        b.rect(6, 2, 9, 2, '#20242c')
    for i, x in enumerate((4, 6, 8, 10)):
        contact = '#f8f8f8' if (number >> i) & 1 else '#707880'
        b.rect(x, 13, x + 1, 14, contact)
    return im


def bicycle_icon():
    im = canvas(16, 16)
    b = Brush(im)
    for cx in (4, 12):
        b.ell(cx - 4, 8, cx + 4, 15, OUTLINE)
        b.ell(cx - 3, 9, cx + 3, 14, T)
        b.px(cx, 11, '#c8c8c8')
    b.line(4, 12, 8, 6, OUTLINE, 3)
    b.line(4, 12, 8, 6, '#e0c020')
    b.line(8, 6, 12, 12, OUTLINE, 3)
    b.line(8, 6, 12, 12, '#e0c020')
    b.line(4, 12, 12, 12, OUTLINE, 3)
    b.line(4, 12, 12, 12, '#e0c020')
    b.rect(7, 4, 10, 5, OUTLINE)
    b.rect(8, 4, 9, 5, '#303030')
    b.rect(11, 4, 13, 5, OUTLINE)
    b.rect(12, 4, 12, 5, '#c8c8c8')
    return im


def rod_icon():
    im = canvas(16, 16)
    b = Brush(im)
    b.line(2, 14, 12, 3, OUTLINE, 3)
    b.line(2, 14, 12, 3, '#b07040')
    b.rect(1, 13, 3, 14, OUTLINE)
    b.rect(2, 13, 2, 14, '#704020')
    b.ell(7, 7, 10, 10, OUTLINE)
    b.ell(8, 8, 9, 9, '#d8d8d8')
    b.line(12, 3, 12, 11, '#e8e8f0')
    b.px(12, 11, OUTLINE)
    b.line(12, 11, 12, 12, OUTLINE)
    b.px(12, 12, OUTLINE)
    b.px(11, 12, OUTLINE)
    b.rect(13, 4, 14, 5, '#e03030')
    b.px(13, 5, '#ffffff')
    return im


def map_icon():
    im = canvas(16, 16)
    b = Brush(im)
    b.rect(1, 3, 14, 13, OUTLINE)
    b.rect(2, 4, 13, 12, '#e8d8ac')
    b.rect(1, 3, 3, 13, '#c8b080')
    b.rect(12, 3, 14, 13, '#c8b080')
    b.line(2, 3, 2, 13, OUTLINE)
    b.line(13, 3, 13, 13, OUTLINE)
    b.line(4, 10, 7, 7, '#3070e0')
    b.line(7, 7, 9, 8, '#3070e0')
    b.line(9, 8, 11, 6, '#3070e0')
    b.line(6, 5, 6, 6, '#e03030')
    b.line(5, 6, 7, 6, '#e03030')
    b.px(5, 5, '#e03030')
    b.px(7, 5, '#e03030')
    return im


def shell_icon():
    im = canvas(16, 16)
    b = Brush(im)
    b.poly([(1, 14), (1, 9), (3, 4), (8, 1), (13, 4), (15, 9), (15, 14)],
           OUTLINE)
    b.poly([(2, 13), (2, 9), (4, 5), (8, 2), (12, 5), (14, 9), (14, 13)],
           '#c0d0e0')
    b.poly([(2, 9), (4, 5), (8, 2), (8, 9)], '#e8f0f8')
    b.poly([(8, 9), (8, 2), (12, 5), (14, 9)], '#90a8c0')
    b.line(8, 13, 3, 6, OUTLINE)
    b.line(8, 13, 6, 4, OUTLINE)
    b.line(8, 13, 10, 4, OUTLINE)
    b.line(8, 13, 13, 6, OUTLINE)
    b.rect(6, 13, 10, 15, OUTLINE)
    b.rect(7, 13, 9, 14, '#7890a8')
    b.px(5, 5, '#ffffff')
    return im


def crystal_icon():
    im = canvas(16, 16)
    b = Brush(im)
    b.poly([(8, 1), (14, 6), (11, 14), (5, 14), (2, 6)], OUTLINE)
    b.poly([(8, 2), (13, 6), (10, 13), (6, 13), (3, 6)], '#40c0d0')
    b.poly([(8, 2), (13, 6), (8, 7), (3, 6)], '#a8f0f8')
    b.poly([(8, 7), (10, 13), (6, 13)], '#2080a0')
    b.line(8, 2, 8, 13, '#ffffff')
    b.px(6, 4, '#ffffff')
    return im


def scale_icon():
    im = canvas(16, 16)
    b = Brush(im)
    b.poly([(8, 1), (14, 6), (12, 12), (8, 15), (4, 12), (2, 6)], OUTLINE)
    b.poly([(8, 2), (13, 6), (11, 11), (8, 14), (5, 11), (3, 6)],
           '#3070e0')
    b.line(8, 3, 8, 13, '#a8d8f8')
    b.line(4, 7, 12, 7, '#a8d8f8')
    b.line(5, 10, 11, 10, '#a8d8f8')
    b.px(6, 4, '#ffffff')
    return im


def feather_icon():
    im = canvas(16, 16)
    b = Brush(im)
    b.poly([(2, 14), (5, 6), (12, 1), (14, 2), (11, 8), (5, 14)], OUTLINE)
    b.poly([(3, 13), (6, 6), (12, 3), (12, 4), (9, 9), (5, 13)],
           '#e05020')
    b.poly([(5, 11), (7, 7), (12, 4), (9, 9)], '#f0a030')
    b.line(3, 14, 13, 2, '#f8e8c0')
    b.poly([(11, 2), (14, 0), (14, 2), (12, 4)], '#f0d040')
    for x, y in [(6, 8), (8, 6), (10, 4)]:
        b.px(x, y, '#fff0a0')
    return im


def medallion_icon():
    im = canvas(16, 16)
    b = Brush(im)
    b.poly([(3, 1), (7, 4), (5, 6), (1, 3)], OUTLINE)
    b.poly([(3, 1), (6, 4), (5, 5), (2, 2)], '#e03030')
    b.poly([(12, 1), (8, 4), (10, 6), (14, 3)], OUTLINE)
    b.poly([(12, 1), (9, 4), (10, 5), (13, 2)], '#3070e0')
    b.ell(2, 5, 13, 15, OUTLINE)
    b.ell(3, 6, 12, 14, '#e0c040')
    b.ell(4, 7, 11, 13, '#f8e898')
    draw_glyph(b, 'electric', '#a05010', ox=5, oy=7)
    b.px(4, 7, '#ffffff')
    return im


def rope_icon():
    im = canvas(16, 16)
    b = Brush(im)
    for y in (3, 6, 9):
        b.ell(2, y, 13, y + 4, OUTLINE)
        b.ell(3, y + 1, 12, y + 3, '#d8b040')
        b.line(4, y + 2, 11, y + 2, '#a07820')
    b.line(4, 4, 4, 12, '#a07820')
    b.line(11, 4, 11, 12, '#a07820')
    b.line(12, 11, 15, 14, OUTLINE, 3)
    b.line(12, 11, 15, 14, '#d8b040')
    b.px(15, 14, '#a07820')
    return im


def key_icon():
    im = canvas(16, 16)
    b = Brush(im)
    b.ell(1, 1, 8, 8, OUTLINE)
    b.ell(2, 2, 7, 7, '#d8b040')
    b.ell(3, 3, 6, 6, T)
    b.rect(5, 7, 7, 14, OUTLINE)
    b.rect(6, 7, 6, 14, '#d8b040')
    b.rect(6, 10, 9, 11, OUTLINE)
    b.rect(6, 10, 9, 10, '#d8b040')
    b.rect(6, 13, 8, 14, OUTLINE)
    b.rect(6, 13, 8, 13, '#d8b040')
    b.px(3, 2, '#f8e898')
    return im


def revive_item(maximum=False):
    im = canvas(16, 16)
    b = Brush(im)
    if maximum:
        star = [(8, 0), (10, 5), (15, 5), (11, 8), (13, 14), (8, 11),
                (3, 14), (5, 8), (1, 5), (6, 5)]
        fill = '#fff060'
    else:
        star = [(8, 3), (9, 6), (13, 6), (10, 8), (11, 12), (8, 10),
                (5, 12), (6, 8), (3, 6), (7, 6)]
        fill = '#f0d040'
    b.poly(star, OUTLINE)
    b.poly([(x, y) for (x, y) in star], fill)
    b.line(8, 5 if maximum else 6, 8, 10 if maximum else 9, '#ffffff', 1)
    b.line(6 if maximum else 6, 8 if maximum else 7,
           10 if maximum else 10, 8 if maximum else 7, '#ffffff', 1)
    if maximum:
        for x, y in [(1, 1), (14, 2), (2, 13), (14, 12)]:
            b.px(x, y, '#ffffff')
            b.px(x + 1, y, '#f8e868')
        b.px(8, 1, '#ffffff')
    else:
        b.px(12, 1, '#ffffff')
    return im


def item_icon(kind, color, variant=None):
    if kind == 'ball':
        return ball(color, variant or 'poke')
    if kind == 'potion':
        variant = variant or 'small'
        cross = variant.endswith('_cross')
        im = potion_icon(color, variant.replace('_cross', ''))
        if cross:
            b = Brush(im)
            b.rect(7, 8, 8, 12, OUTLINE)
            b.rect(5, 10, 10, 11, OUTLINE)
            b.rect(7, 9, 8, 11, '#ffffff')
            b.rect(6, 10, 9, 10, '#ffffff')
            b.rect(8, 10, 8, 11, '#ffffff')
        return im
    if kind == 'spray':
        return spray_icon(color)
    if kind == 'status':
        return status_vial_icon(color, variant or 'poison')
    if kind == 'candy':
        return candy_icon()
    if kind == 'pp':
        return pp_up_icon()
    if kind == 'stone':
        return stone_icon(color, '#ffffff', '#303038', variant or 'normal')
    if kind == 'berry':
        return berry_icon(variant or 'oran')
    if kind == 'tm':
        return tm_card_icon(variant or 'normal', hm=False)
    if kind == 'hm':
        return tm_card_icon(variant or 'normal', hm=True)
    if kind == 'bicycle':
        return bicycle_icon()
    if kind == 'rod':
        return rod_icon()
    if kind == 'map':
        return map_icon()
    if kind == 'shell':
        return shell_icon()
    if kind == 'crystal':
        return crystal_icon()
    if kind == 'scale':
        return scale_icon()
    if kind == 'feather':
        return feather_icon()
    if kind == 'medallion':
        return medallion_icon()
    if kind == 'rope':
        return rope_icon()
    if kind == 'key':
        return key_icon()
    if kind == 'revive':
        return revive_item(variant == 'max')
    return potion_icon(color, 'small')


ITEM_ICONS = {
    'potion': ('potion', '#a050e0', 'small'),
    'superpotion': ('potion', '#7050d0', 'medium'),
    'hyperpotion': ('potion', '#e05030', 'large'),
    'maxpotion': ('potion', '#e0a020', 'max'),
    'fullrestore': ('potion', '#f0d040', 'max_cross'),
    'antidote': ('status', '#a060d0', 'poison'),
    'parlyz_heal': ('status', '#e0b020', 'electric'),
    'awakening': ('status', '#60a0e0', 'sleep'),
    'burn_heal': ('status', '#e07840', 'fire'),
    'ice_heal': ('status', '#70c8e0', 'ice'),
    'full_heal': ('potion', '#60c060', 'large_cross'),
    'revive': ('revive', '#f0d040', 'small'),
    'maxrevive': ('revive', '#f8f060', 'max'),
    'pp_up': ('pp', '#40b0a0', None),
    'repel': ('spray', '#8040b0', None),
    'super_repel': ('spray', '#4060c0', None),
    'max_repel': ('spray', '#c04060', None),
    'item_hm01': ('hm', '#508040', 'normal#1'),
    'item_hm02': ('hm', '#3070e0', 'water#2'),
    'item_hm03': ('hm', '#a06030', 'normal#3'),
    'item_hm04': ('hm', '#e0c020', 'normal#4'),
    'bicycle': ('bicycle', '#c0c0c8', None),
    'rod': ('rod', '#b07040', None),
    'escape_rope': ('rope', '#d8b040', None),
    'rare_candy': ('candy', '#e060a0', None),
    'ball': ('ball', '#e03030', 'poke'),
    'ball_great': ('ball', '#3060c0', 'great'),
    'ball_ultra': ('ball', '#242830', 'ultra'),
    'ball_master': ('ball', '#8030c0', 'master'),
    'fire_stone': ('stone', '#e05020', 'fire'),
    'water_stone': ('stone', '#3070e0', 'water'),
    'leaf_stone': ('stone', '#40a040', 'grass'),
    'chave_vila': ('key', '#d8b040', None),
    'oran_berry': ('berry', '#3070e0', 'oran'),
    'sitrus_berry': ('berry', '#e0b020', 'sitrus'),
    'cheri_berry': ('berry', '#e03030', 'cheri'),
    'chesto_berry': ('berry', '#8040b0', 'chesto'),
    'pecha_berry': ('berry', '#e078a0', 'pecha'),
    'rawst_berry': ('berry', '#40a040', 'rawst'),
    'moon_stone': ('stone', '#c0b040', 'moon'),
    'thunder_stone': ('stone', '#f0d020', 'electric'),
    'sun_stone': ('stone', '#e08020', 'sun'),
    'lum_berry': ('berry', '#80e040', 'lum'),
    'concha_prata': ('shell', '#c0d0e0', None),
    'escama_azul': ('scale', '#3070e0', None),
    'pluma_fenix': ('feather', '#e05020', None),
    'cristal_mar': ('crystal', '#40c0d0', None),
    'carta_marinha': ('map', '#d0c8a0', None),
    'amuleto_liga': ('medallion', '#e0c040', None),
}

TM_TYPES = {
    'item_tm01': 'ground', 'item_tm02': 'electric', 'item_tm03': 'ice',
    'item_tm04': 'psychic', 'item_tm05': 'fighting', 'item_tm06': 'ghost',
    'item_tm07': 'dragon', 'item_tm08': 'fighting', 'item_tm09': 'bug',
    'item_tm10': 'psychic', 'item_tm11': 'fighting', 'item_tm12': 'fire',
    'item_tm13': 'water', 'item_tm14': 'grass', 'item_tm15': 'electric',
    'item_tm16': 'psychic', 'item_tm17': 'ice', 'item_tm18': 'ghost',
    'item_tm19': 'rock', 'item_tm20': 'flying',
}
for item_id, type_id in TM_TYPES.items():
    number = int(item_id.removeprefix('item_tm'))
    ITEM_ICONS[item_id] = ('tm', TYPE_COLORS[type_id], f'{type_id}#{number}')

for item_id, (kind, color, variant) in ITEM_ICONS.items():
    item_icon(kind, color, variant).save(
        os.path.join(ITEMS_DIR, f'{item_id}.png'))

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


def badge_icon(main, light, emblem):
    im = canvas(16, 16)
    b = Brush(im)
    b.poly([(8, 1), (14, 4), (14, 10), (8, 15), (2, 10), (2, 4)], OUTLINE)
    b.poly([(8, 2), (13, 5), (13, 9), (8, 14), (3, 9), (3, 5)], main)
    b.poly([(8, 3), (12, 5), (12, 7), (8, 8), (4, 7), (4, 5)], light)
    w = '#ffffff'
    if emblem == 'rock':
        b.poly([(5, 10), (6, 6), (8, 4), (11, 7), (10, 10), (7, 11)], w)
        b.poly([(8, 5), (10, 7), (8, 9), (6, 7)], main)
    elif emblem == 'water':
        for y, x0 in [(6, 4), (8, 5), (10, 4)]:
            b.line(x0, y, 11, y, w)
            b.px(x0 - 1, y + 1, w)
    elif emblem == 'fire':
        b.poly([(8, 4), (10, 7), (12, 8), (10, 11), (6, 11), (4, 8),
                (7, 6)], w)
        b.poly([(8, 7), (9, 9), (8, 11), (6, 10)], main)
    elif emblem == 'leaf':
        b.poly([(5, 11), (5, 7), (8, 4), (11, 5), (10, 9), (7, 12)], w)
        b.line(6, 10, 10, 6, main)
    elif emblem == 'electric':
        b.poly([(8, 4), (11, 4), (9, 7), (11, 7), (7, 12), (8, 8),
                (6, 8)], w)
    elif emblem == 'flying':
        b.poly([(4, 10), (6, 5), (11, 4), (9, 7), (6, 8)], w)
        b.line(6, 9, 9, 11, w)
    elif emblem == 'ice':
        b.line(8, 4, 8, 11, w)
        b.line(5, 6, 11, 9, w)
        b.line(11, 6, 5, 9, w)
        b.px(8, 7, w)
    else:
        b.poly([(8, 4), (9, 7), (12, 7), (10, 9), (11, 12), (8, 10),
                (5, 12), (6, 9), (4, 7), (7, 7)], w)
        b.px(8, 7, main)
    b.px(6, 4, '#ffffff')
    return im


BADGE_EMBLEMS = ['rock', 'water', 'fire', 'leaf', 'electric', 'flying',
                 'ice', 'league']
for i, (main, light) in enumerate(BADGE_COLORS):
    badge_icon(main, light, BADGE_EMBLEMS[i]).save(
        os.path.join(BADGES_DIR, f'badge_{i}.png'))


# --------------------------------------------------------------- CENARIOS
BATTLE_THEMES = {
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


def battle_bg(theme='grass', height=144):
    p = BATTLE_THEMES.get(theme, BATTLE_THEMES['grass'])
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

    # As plataformas sao desenhadas pela UI, ancoradas nos pes do sprite
    # (ver battle_platform), para nunca ficarem presas ao fundo esticado.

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


def battle_platform(theme='grass'):
    """Plataforma isolada (56x12) desenhada sob os pés do sprite."""
    p = BATTLE_THEMES.get(theme, BATTLE_THEMES['grass'])
    im = canvas(56, 12)
    b = Brush(im)
    b.ell(1, 1, 54, 10, p['rim'])
    b.ell(2, 2, 53, 9, p['plat'])
    b.ell(8, 3, 47, 7, p['plat2'])
    b.ell(18, 4, 37, 6, p['plat'])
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
    """Fundo noturno da tela-título, 160x144, com alpha binário."""
    im = canvas(160, 144)
    b = Brush(im)
    top = rgba('#030712')
    mid = rgba('#0a2040')
    bot = rgba('#144a78')
    for y in range(144):
        t = y / 143.0
        if t < 0.62:
            k = t / 0.62
            c = tuple(int(top[i] + (mid[i] - top[i]) * k) for i in range(3))
        else:
            k = (t - 0.62) / 0.38
            c = tuple(int(mid[i] + (bot[i] - mid[i]) * k) for i in range(3))
        b.d.line([(0, y), (159, y)], fill=c + (255,))
    # estrelas e brilhos em cruz
    stars = [(8, 10), (20, 4), (34, 15), (54, 7), (76, 4), (98, 12),
             (122, 5), (148, 9), (154, 24), (132, 26), (110, 30),
             (64, 28), (42, 36), (14, 33), (4, 48), (144, 44),
             (128, 56), (58, 52), (24, 60), (86, 58), (152, 66)]
    for i, (x, y) in enumerate(stars):
        c = '#d8f4ff' if i % 3 else '#7cc4f0'
        b.px(x, y, c)
        if i % 4 == 0:
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                b.px(x + dx, y + dy, '#3c74a8')
    # lua/aura ditherizada atrás do logo
    for y in range(6, 62):
        for x in range(84, 152):
            dx, dy = x - 118, y - 34
            d = (dx * dx + dy * dy) ** 0.5
            if 12 <= d <= 23 and (x + y) % 2 == 0:
                b.px(x, y, '#123a64')
            elif d < 12 and (x + y) % 3 == 0:
                b.px(x, y, '#164674')
    # montanhas distantes e colinas
    b.ell(-30, 74, 74, 154, '#081a2e')
    b.ell(40, 80, 150, 164, '#0a2238')
    b.ell(102, 72, 214, 160, '#07182a')
    b.rect(0, 112, 159, 143, '#04101c')
    # contornos das colinas
    b.line(0, 108, 40, 96, '#102e48')
    b.line(40, 96, 86, 112, '#102e48')
    b.line(86, 112, 128, 98, '#102e48')
    b.line(128, 98, 159, 108, '#102e48')
    # tufos de grama e pontos de luz na base
    for x, y in [(6, 126), (12, 132), (20, 124), (30, 136), (42, 126),
                 (132, 128), (140, 122), (146, 134), (152, 126), (156, 138)]:
        b.px(x, y, '#0c2c3c')
        b.px(x + 1, y - 1, '#124050')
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
    store = os.path.join(BASE, '..', 'store')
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
    battle_platform(theme).save(
        os.path.join(OUT, f'battle_platform_{theme}.png'))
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
