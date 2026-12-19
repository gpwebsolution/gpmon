#!/usr/bin/env python3
"""Gera FX de batalha, HUD, tiles animados e treinadores (arte original).

Requer Pillow. Tudo é determinístico (seeds fixas) e reprodutível:

    python3 tools/generate_battle_fx.py

Saídas:
  * assets/images/fx/*.png      — sheets de sprites/efeitos
  * assets/data/fx_atlas.json   — atlas (image, x, y, w, h, frames, fps)
  * assets/data/pixel_font.json — fonte bitmap 8x8 (mapa caractere → célula)

Nenhuma arte é copiada/ripada: as formas são desenhadas do zero com paleta
curta e contorno escuro, no espírito do Game Boy.
"""
import json
import math
import os
from PIL import Image, ImageDraw, ImageFilter, ImageOps

BASE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(BASE)
OUT = os.path.join(ROOT, 'assets', 'images', 'fx')
DATA = os.path.join(ROOT, 'assets', 'data')
os.makedirs(OUT, exist_ok=True)
os.makedirs(DATA, exist_ok=True)

T = (0, 0, 0, 0)
OUTLINE = '#1b241a'
WHITE = '#ffffff'
HUD_INK = '#201c18'
HUD_BG = '#fff8e8'
HUD_TRACK = '#e8dfc8'
HUD_TRACK_LINE = '#d4c8aa'

ATLAS = {
    'version': 1,
    'generatedBy': 'tools/generate_battle_fx.py',
    'images': {},
    'sprites': {},
}


def hexc(h, a=255):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


class Brush:
    def __init__(self, im):
        self.im = im
        self.d = ImageDraw.Draw(im)

    def px(self, x, y, c, a=255):
        if 0 <= x < self.im.width and 0 <= y < self.im.height:
            self.im.putpixel((int(x), int(y)), hexc(c, a))

    def rect(self, x0, y0, x1, y1, c, a=255):
        self.d.rectangle([x0, y0, x1, y1], fill=hexc(c, a))

    def ell(self, x0, y0, x1, y1, c, a=255):
        self.d.ellipse([x0, y0, x1, y1], fill=hexc(c, a))

    def poly(self, pts, c, a=255):
        self.d.polygon(pts, fill=hexc(c, a))

    def line(self, x0, y0, x1, y1, c, w=1, a=255):
        self.d.line([x0, y0, x1, y1], fill=hexc(c, a), width=w)

    def arc(self, x0, y0, x1, y1, start, end, c, w=1, a=255):
        self.d.arc([x0, y0, x1, y1], start=start, end=end,
                   fill=hexc(c, a), width=w)


def canvas(w, h):
    return Image.new('RGBA', (w, h), T)


def outlined(im, color=OUTLINE):
    alpha = im.split()[3].filter(ImageFilter.MaxFilter(3))
    layer = Image.new('RGBA', im.size, hexc(color))
    layer.putalpha(alpha)
    layer.alpha_composite(im)
    return layer


def mirror(im):
    return ImageOps.mirror(im)


def register_image(key, filename):
    ATLAS['images'][key] = f'assets/images/fx/{filename}'


def add_sprite(name, image_key, x, y, w, h, frames=1, fps=12):
    ATLAS['sprites'][name] = {
        'image': image_key,
        'x': int(x),
        'y': int(y),
        'w': int(w),
        'h': int(h),
        'frames': int(frames),
        'columns': int(frames),
        'rows': 1,
        'fps': int(fps),
    }


class Packer:
    """Empacota imagens em linhas dentro de um sheet de largura fixa."""

    def __init__(self, width, margin=1):
        self.width = width
        self.margin = margin
        self.x = margin
        self.y = margin
        self.row_h = 0
        self.items = []

    def place(self, name, im, frames=1, fps=12):
        w, h = im.size
        fw = w // frames
        if self.x + w + self.margin > self.width and self.x > self.margin:
            self.x = self.margin
            self.y += self.row_h + self.margin
            self.row_h = 0
        self.items.append((name, im, self.x, self.y, fw, h, frames, fps))
        self.x += w + self.margin
        self.row_h = max(self.row_h, h)

    def build(self):
        height = max(self.y + self.row_h + self.margin, 1)
        sheet = Image.new('RGBA', (self.width, height), T)
        for _, im, x, y, _, _, _, _ in self.items:
            sheet.alpha_composite(im, (x, y))
        return sheet

    def register(self, image_key):
        for name, _, x, y, fw, h, frames, fps in self.items:
            add_sprite(name, image_key, x, y, fw, h, frames, fps)


# ==========================================================================
# POKÉ BOLAS (8 tipos clássicos/temáticos; sprites 8x8 e ícones 16x16)
# ==========================================================================
BALL_STYLES = {
    'poke': ('#e03030', '#ff8a70', '#f8f8e8', '#c8c8b8'),
    'safari': ('#3ca048', '#9ae070', '#f8f8e8', '#b8c8a8'),
    'great': ('#3060c0', '#8ab8ff', '#f8f8e8', '#a8b8c8'),
    'ultra': ('#242830', '#f0c020', '#f8f8e8', '#b8c020'),
    'master': ('#8030c0', '#e0a0ff', '#f8f8e8', '#c090d0'),
    'ember': ('#e84830', '#ffb060', '#f8f8e8', '#c89080'),
    'leaf': ('#3ca048', '#a8e080', '#f8f8e8', '#90b890'),
    'drop': ('#3070d8', '#a8d8ff', '#f8f8e8', '#90a8c8'),
    'gale': ('#40b0a8', '#d0fff8', '#f8f8e8', '#90c0b8'),
    'volt': ('#e0b020', '#fff080', '#f8f8e8', '#c0b050'),
}


def _ball_pixels(size, kind, frame=0, dim=False, open_ball=False):
    top, hi, bottom, shade = BALL_STYLES[kind]
    if dim:
        top, hi, bottom, shade = '#303030', '#505050', '#606060', '#404040'
    im = canvas(size, size)
    px = im.load()
    c = size / 2 - 0.5
    outer = size / 2 - 0.4
    inner = outer - (0.95 if size <= 8 else 1.25)
    button_out = 1.55 if size <= 8 else 2.25
    button_in = 0.75 if size <= 8 else 1.25
    band = 0.62 if size <= 8 else 0.78
    ang = 2 * math.pi * frame / 8
    ca, sa = math.cos(ang), math.sin(ang)
    for y in range(size):
        for x in range(size):
            dx, dy = x - c, y - c
            d = (dx * dx + dy * dy) ** 0.5
            if d > outer:
                continue
            if open_ball:
                if 2 < y < size - 3:
                    continue
                if d > inner:
                    color = OUTLINE
                elif y <= 2:
                    color = top if (x + y) % 3 else hi
                else:
                    color = bottom if (x + y) % 4 else shade
                px[x, y] = hexc(color)
                continue
            if d > inner:
                color = OUTLINE
            elif d <= button_out:
                color = OUTLINE if d > button_in else '#ffffff'
            else:
                ux = dx * ca + dy * sa
                uy = -dx * sa + dy * ca
                if abs(uy) <= band:
                    color = OUTLINE
                elif uy < 0:
                    color = top
                    if kind == 'ultra' and ux < -0.5 and uy < -1.0 and d < inner - 1.0:
                        color = hi
                    elif ux < -0.8 and uy < -0.8 and d < inner * 0.68:
                        color = hi
                else:
                    color = bottom
                    if ux > 0.8 and uy > 0.8 and d < inner * 0.72:
                        color = shade
            px[x, y] = hexc(color)
    return im


def sphere_small(kind, frame):
    if frame == 8:
        return _ball_pixels(8, kind, open_ball=True)
    if frame == 9:
        return _ball_pixels(8, kind, frame=6)
    if frame == 10:
        return _ball_pixels(8, kind, frame=2)
    if frame == 11:
        return _ball_pixels(8, kind, dim=True)
    return _ball_pixels(8, kind, frame=frame)


def sphere_icon(kind):
    return _ball_pixels(16, kind)


def gen_spheres():
    for kind in BALL_STYLES:
        frames = [sphere_small(kind, i) for i in range(12)]
        sheet = canvas(8 * 12, 8)
        for i, fr in enumerate(frames):
            sheet.alpha_composite(fr, (i * 8, 0))
        sheet.save(os.path.join(OUT, f'sphere_{kind}.png'))
        key = f'sphere_{kind}'
        register_image(key, f'sphere_{kind}.png')
        add_sprite(f'{key}_closed', key, 0, 0, 8, 8, 8, 12)
        add_sprite(f'{key}_open', key, 64, 0, 8, 8, 1, 12)
        add_sprite(f'{key}_swing_l', key, 72, 0, 8, 8, 1, 12)
        add_sprite(f'{key}_swing_r', key, 80, 0, 8, 8, 1, 12)
        add_sprite(f'{key}_dim', key, 88, 0, 8, 8, 1, 12)

        icon = sphere_icon(kind)
        icon.save(os.path.join(OUT, f'sphere_{kind}_icon.png'))
        ikey = f'sphere_{kind}_icon'
        register_image(ikey, f'sphere_{kind}_icon.png')
        add_sprite(ikey, ikey, 0, 0, 16, 16, 1, 12)


# ==========================================================================
# PARTÍCULAS
# ==========================================================================
def star_shape(b, cx, cy, r, color, inner=0.45, points=5):
    pts = []
    for i in range(points * 2):
        ang = -math.pi / 2 + i * math.pi / points
        rr = r if i % 2 == 0 else r * inner
        pts.append((cx + math.cos(ang) * rr, cy + math.sin(ang) * rr))
    b.poly(pts, color)


def gen_particle_group(name, size, frames, draw_fn, fps=12, width=256):
    ims = []
    for i in range(frames):
        im = canvas(size, size)
        b = Brush(im)
        draw_fn(b, i, frames, size)
        ims.append(im)
    sheet = canvas(size * frames, size)
    for i, im in enumerate(ims):
        sheet.alpha_composite(im, (i * size, 0))
    return sheet


def _star_draw(maxr, color='#fff070', edge='#f0b020'):
    def draw(b, i, n, size):
        t = (i + 1) / n
        r = maxr * (0.55 + 0.45 * math.sin(math.pi * t))
        cx = cy = (size - 1) / 2
        star_shape(b, cx, cy, r, edge)
        star_shape(b, cx, cy, r * 0.72, color)
        b.px(cx, cy, WHITE)
    return draw


def _spark_draw(b, i, n, size):
    cx = cy = (size - 1) / 2
    r = 2 + (i % 3)
    for k in range(4):
        ang = math.pi / 4 + k * math.pi / 2
        x = cx + math.cos(ang) * r
        y = cy + math.sin(ang) * r
        b.line(cx, cy, x, y, '#fff8b0')
    b.px(cx, cy, WHITE)


def _flame_draw(b, i, n, size):
    cx = size / 2
    sway = math.sin(i * math.pi / max(1, n - 1)) * 1.5
    b.poly([(cx, 1), (cx + 4, size * 0.55), (cx + 2, size - 1),
            (cx - 2, size - 1), (cx - 4, size * 0.55)], '#e05020')
    b.poly([(cx + sway, 3), (cx + 2, size * 0.5), (cx, size - 2),
            (cx - 2, size * 0.5)], '#ffb040')
    b.poly([(cx + sway, size * 0.4), (cx + 1, size * 0.7), (cx, size - 2),
            (cx - 1, size * 0.7)], '#fff0a0')


def _drop_draw(b, i, n, size):
    cx = size / 2
    y = 2 + i * (size - 5) / max(1, n - 1)
    b.poly([(cx, y - 2), (cx + 3, y + 3), (cx, y + 6), (cx - 3, y + 3)],
           '#60a0f0')
    b.px(cx, y + 1, '#d0f0ff')
    b.px(cx - 1, y + 2, '#a8d8ff')


def _bubble_draw(b, i, n, size):
    cx = size / 2
    y = size - 3 - i * (size - 5) / max(1, n - 1)
    r = 2 + i // 2
    b.ell(cx - r, y - r, cx + r, y + r, '#a8d8ff')
    b.ell(cx - r + 1, y - r + 1, cx + r - 1, y + r - 1, '#3070d8')
    b.px(cx - 1, y - 1, WHITE)


def _wave_draw(b, i, n, size):
    for k in range(2):
        y = 5 + k * 5
        off = i * 1.5
        b.arc(-4 + off, y - 3, size - 1, y + 3, 200, 340, '#a8d8ff')
        b.arc(-4 + off, y - 2, size - 1, y + 4, 200, 340, '#3070d8')
    b.px(3 + i, 3, WHITE)


def _leaf_draw(b, i, n, size):
    base = canvas(size, size)
    bb = Brush(base)
    bb.ell(3, 2, size - 4, size - 4, '#3ca048')
    bb.poly([(3, size // 2), (size - 4, 2), (size - 4, size - 3)], '#60c060')
    bb.line(4, size - 4, size - 5, 3, '#2f7a34')
    rotated = base.rotate(-i * 360 / n, resample=Image.Resampling.NEAREST)
    b.im.alpha_composite(rotated)


def _bolt_draw(variant, color):
    def draw(b, i, n, size):
        jitter = (i % 3) - 1
        x = size / 2 + jitter
        pts = [(x, 1), (x - 3, size * 0.4), (x + 1, size * 0.4),
               (x - 2, size * 0.7), (x + 3, size * 0.7), (x - 1, size - 1)]
        if variant == 1:
            pts = [(x + 2, 1), (x - 2, size * 0.35), (x + 2, size * 0.35),
                   (x - 3, size * 0.65), (x + 2, size * 0.65),
                   (x - 1, size - 1)]
        elif variant == 2:
            pts = [(x - 2, 1), (x + 3, size * 0.3), (x - 1, size * 0.3),
                   (x + 3, size * 0.6), (x - 2, size * 0.6),
                   (x + 1, size - 1)]
        b.line(pts[0][0], pts[0][1], pts[1][0], pts[1][1], color, 3)
        for p, q in zip(pts[1:], pts[2:]):
            b.line(p[0], p[1], q[0], q[1], color, 2)
        b.px(pts[1][0], pts[1][1], WHITE)
    return draw


def _ice_draw(b, i, n, size):
    cx = cy = (size - 1) / 2
    for k in range(5):
        ang = k * 2 * math.pi / 5 + i * 0.3
        r = 3 + (k % 2) * 2
        x = cx + math.cos(ang) * r
        y = cy + math.sin(ang) * r
        b.poly([(cx, cy), (x, y - 1), (x + 1, y + 1)], '#a8e8ff')
        b.px(x, y, WHITE)
    b.px(cx, cy, '#60c8d8')


def _pebble_draw(b, i, n, size):
    cx = size / 2
    off = i * 1.5
    for k, (dx, dy, r) in enumerate([(-3, 2, 2), (2, -1, 2), (0, 3, 1)]):
        x = cx + dx + off * (0.5 if k == 1 else 1)
        y = size / 2 + dy + i
        b.ell(x - r, y - r, x + r, y + r, '#a08840')
        b.px(x - 1, y - 1, '#d8c080')


def _psychic_draw(b, i, n, size):
    cx = cy = (size - 1) / 2
    for k in range(3):
        rr = 2 + k * 3 + i
        if rr >= size / 2:
            continue
        outer = ('#ff9ac0', '#f070a8', '#d04888', '#a83070')[i % 4]
        inner = ('#e05090', '#c03878', '#982860', '#701848')[i % 4]
        b.ell(cx - rr, cy - rr, cx + rr, cy + rr, outer)
        b.ell(cx - rr + 1, cy - rr + 1, cx + rr - 1, cy + rr - 1, inner)


def _poison_draw(b, i, n, size):
    for k in range(3):
        r = 1 + (i + k) % 3
        x = 4 + k * 4
        y = size - 3 - ((i * 2 + k * 3) % (size - 4))
        b.ell(x - r, y - r, x + r, y + r, '#9040a0')
        b.ell(x - r + 1, y - r + 1, x + r - 1, y + r - 1, '#c060c0')
        b.px(x, y - 1, '#e0a0e0')


def _zzz_draw(scale):
    def draw(b, i, n, size):
        z = max(3, scale)
        x = 2 + i
        y = size - 3 - z - i * 2
        b.line(x, y, x + z, y, '#7080d0', 1)
        b.line(x + z, y, x, y + z, '#7080d0', 1)
        b.line(x, y + z, x + z, y + z, '#7080d0', 1)
        b.px(x, y, '#c0d0ff')
    return draw


def _arrow_draw(up):
    def draw(b, i, n, size):
        cx = size / 2
        y0 = 2 if not up else size - 3
        y1 = size - 3 if not up else 2
        b.line(cx, y0, cx, y1, '#f8f8d8', 2)
        d = 1 if (not up) else -1
        b.poly([(cx, y1), (cx - 3, y1 - 3 * d), (cx + 3, y1 - 3 * d)],
               '#f8f8d8')
        b.px(cx, (y0 + y1) // 2, WHITE)
    return draw


def _sweat_draw(b, i, n, size):
    cx = size / 2
    y = 3 + i
    b.poly([(cx, y - 2), (cx + 2, y + 2), (cx, y + 5), (cx - 2, y + 2)],
           '#a8e0ff')
    b.px(cx, y, WHITE)


def _confuse_draw(b, i, n, size):
    cx = cy = (size - 1) / 2
    ang = i * 2 * math.pi / n
    x = cx + math.cos(ang) * 4
    y = cy + math.sin(ang) * 3
    star_shape(b, x, y, 2.5, '#fff070', points=4)


def _heart_draw(b, i, n, size):
    r = 2 + (i % 2)
    cx, cy = size / 2, size / 2 + 1
    b.ell(cx - r, cy - r, cx, cy, '#f06090')
    b.ell(cx, cy - r, cx + r, cy, '#f06090')
    b.poly([(cx - r, cy), (cx + r, cy), (cx, cy + r + 1)], '#f06090')
    b.px(cx - 1, cy - 1, WHITE)


def _heal_draw(b, i, n, size):
    cx = cy = (size - 1) / 2
    r = 2 + i
    b.rect(cx - 1, cy - r, cx + 1, cy + r, '#a0ffb0')
    b.rect(cx - r, cy - 1, cx + r, cy + 1, '#a0ffb0')
    b.px(cx, cy, WHITE)
    b.px(cx + r, cy - r, '#fff8b0')


def _cloud_draw(b, i, n, size):
    cx = size / 2
    r = 3 + i * 1.5
    color = '#e8e8f0'
    for ang in range(0, 360, 60):
        x = cx + math.cos(math.radians(ang)) * r * 0.7
        y = size / 2 + math.sin(math.radians(ang)) * r * 0.5
        b.ell(x - 3, y - 3, x + 3, y + 3, color)
    b.ell(cx - 4, size / 2 - 4, cx + 4, size / 2 + 4, color)
    b.px(cx - 1, size / 2 - 1, WHITE)


def _explosion_draw(b, i, n, size):
    cx = cy = (size - 1) / 2
    t = (i + 1) / n
    for k in range(10):
        ang = k * 2 * math.pi / 10
        length = size * (0.25 + 0.35 * t)
        x = cx + math.cos(ang) * length
        y = cy + math.sin(ang) * length
        b.line(cx, cy, x, y, '#ff8020', 3 if t < 0.7 else 2)
    r = size * (0.1 + 0.22 * t)
    b.ell(cx - r, cy - r, cx + r, cy + r, '#fff070')
    b.ell(cx - r * 0.6, cy - r * 0.6, cx + r * 0.6, cy + r * 0.6, WHITE)


def _speed_draw(b, i, n, size):
    for k in range(3):
        y = 3 + k * 4
        x0 = (i * 2 + k) % (size // 2)
        b.line(x0, y, size - 2, y, '#fff8c0', 1)
        b.px(size - 2, y, WHITE)


def _thread_draw(b, i, n, size):
    for k in range(size):
        x = size / 2 + math.sin((k + i * 2) * 0.8) * (1 + k * 0.2)
        b.px(x, k, '#fff8b0')
        b.px(x + 1, k, WHITE)
    b.px(size / 2, i * 2 % size, '#ff7050')


PARTICLES = [
    ('star_small', 8, 4, _star_draw(3.0)),
    ('star_mid', 12, 4, _star_draw(5.0)),
    ('star_large', 16, 4, _star_draw(7.0)),
    ('spark', 8, 4, _spark_draw),
    ('flame', 16, 4, _flame_draw),
    ('drop', 8, 4, _drop_draw),
    ('bubble', 8, 4, _bubble_draw),
    ('wave', 16, 4, _wave_draw),
    ('leaf', 16, 8, _leaf_draw, 16),
    ('bolt_a', 16, 4, _bolt_draw(0, '#fff070')),
    ('bolt_b', 16, 4, _bolt_draw(1, '#a8e0ff')),
    ('bolt_c', 16, 4, _bolt_draw(2, '#ffd050')),
    ('ice', 12, 4, _ice_draw),
    ('pebble', 12, 4, _pebble_draw),
    ('psychic_ring', 16, 4, _psychic_draw),
    ('poison_bubble', 12, 4, _poison_draw),
    ('zzz_small', 8, 4, _zzz_draw(3)),
    ('zzz_mid', 12, 4, _zzz_draw(5)),
    ('zzz_large', 16, 4, _zzz_draw(7)),
    ('arrow_down_s', 8, 2, _arrow_draw(False)),
    ('arrow_down_l', 16, 2, _arrow_draw(False)),
    ('arrow_up_s', 8, 2, _arrow_draw(True)),
    ('arrow_up_l', 16, 2, _arrow_draw(True)),
    ('sweat', 8, 4, _sweat_draw),
    ('confuse_star', 12, 4, _confuse_draw),
    ('heart', 12, 4, _heart_draw),
    ('heal_shine', 12, 4, _heal_draw),
    ('send_cloud', 24, 6, _cloud_draw),
    ('explosion', 32, 6, _explosion_draw),
    ('speed_line', 16, 4, _speed_draw),
    ('capture_thread', 8, 6, _thread_draw),
]


def gen_particles():
    packer = Packer(320, 1)
    for spec in PARTICLES:
        name, size, frames = spec[0], spec[1], spec[2]
        fps = spec[4] if len(spec) > 4 else 12
        draw_fn = spec[3]
        sheet = gen_particle_group(name, size, frames, draw_fn, fps)
        packer.place(name, sheet, frames, fps)
    sheet = packer.build()
    sheet.save(os.path.join(OUT, 'particles.png'))
    register_image('particles', 'particles.png')
    packer.register('particles')


# ==========================================================================
# TREINADORES DE BATALHA (56x56)
# ==========================================================================
TRAINERS = [
    ('player_back', dict(shirt='#d83c3c', pants='#3050a0', hair='#202020',
                         hat='cap', hat_color='#d83c3c', brim='#f4f0e0'),
     True, 5),
    ('player_front', dict(shirt='#d83c3c', pants='#3050a0', hair='#202020',
                          hat='cap', hat_color='#d83c3c', brim='#f4f0e0'),
     False, 1),
    ('rival', dict(shirt='#3a9a4a', pants='#303030', hair='#a06030',
                   hat='cap', hat_color='#3060c0', brim='#f4f0e0'),
     False, 1),
    ('professor', dict(shirt='#ffffff', pants='#7a6a4a', hair='#c0c0c0',
                       hat='none', glasses=True),
     False, 1),
    ('class_bug', dict(shirt='#5aa040', pants='#405020', hair='#302010',
                       hat='cap', hat_color='#5aa040', accent='#d0e080'),
     False, 1),
    ('class_lass', dict(shirt='#f07898', pants='#f0e0f0', hair='#7a4a22',
                        hat='none', dress=True),
     False, 1),
    ('class_youngster', dict(shirt='#f0d050', pants='#3050a0',
                             hair='#302010', hat='cap',
                             hat_color='#f0d050', shorts=True),
     False, 1),
    ('class_hiker', dict(shirt='#a07040', pants='#4a3a22', hair='#5a3a20',
                         hat='wide', hat_color='#7a5a30', beard='#5a3a20',
                         backpack='#7a4a20'),
     False, 1),
    ('class_swimmer', dict(shirt='#3070d8', pants='#3070d8', hair='#202020',
                           hat='swim', hat_color='#60c8f8', goggles=True),
     False, 1),
    ('class_psychic', dict(shirt='#9040a0', pants='#4a2050', hair='#202020',
                           hat='none', robe=True),
     False, 1),
    ('class_sailor', dict(shirt='#f8f8f8', pants='#203060', hair='#202020',
                          hat='sailor', hat_color='#f8f8f8', stripes=True),
     False, 1),
    ('class_rocket', dict(shirt='#303030', pants='#202020', hair='#202020',
                          hat='cap', hat_color='#303030', accent='#e03030'),
     False, 1),
    ('leader_rock', dict(shirt='#a08840', pants='#5a4a22', hair='#5a3a20',
                         hat='helmet', hat_color='#8a7030', beard='#5a3a20'),
     False, 1),
    ('leader_water', dict(shirt='#3070d8', pants='#204080', hair='#202020',
                          hat='swim', hat_color='#60c8f8', goggles=True),
     False, 1),
    ('leader_electric', dict(shirt='#e0b020', pants='#403020',
                             hair='#f0d050', hat='none', spiky=True),
     False, 1),
    ('leader_grass', dict(shirt='#3ca048', pants='#204020', hair='#7a4a22',
                          hat='wide', hat_color='#3ca048'),
     False, 1),
    ('leader_poison', dict(shirt='#9040a0', pants='#4a2050', hair='#202020',
                           hat='hood', hat_color='#703080'),
     False, 1),
    ('leader_psychic', dict(shirt='#e05090', pants='#702040', hair='#202020',
                            hat='none', robe=True),
     False, 1),
    ('leader_fire', dict(shirt='#e05020', pants='#402020', hair='#f06030',
                         hat='none', spiky=True),
     False, 1),
    ('leader_ground', dict(shirt='#c09040', pants='#5a4022', hair='#3a2a1a',
                           hat='helmet', hat_color='#c09040',
                           beard='#3a2a1a'),
     False, 1),
    ('elite', dict(shirt='#304070', pants='#1a2040', hair='#202020',
                   hat='none', cape='#1a2040', accent='#8090c0'),
     False, 1),
    ('champion', dict(shirt='#f0d050', pants='#504020', hair='#5a3a20',
                      hat='none', cape='#f8f8f8', accent='#e03030'),
     False, 1),
]


def draw_hat(b, p, cx, top):
    style = p.get('hat', 'none')
    hc = p.get('hat_color', p['shirt'])
    if style == 'cap':
        b.ell(cx - 12, top - 6, cx + 12, top + 6, OUTLINE)
        b.ell(cx - 11, top - 5, cx + 11, top + 5, hc)
        b.rect(cx - 13, top + 3, cx + 13, top + 5, OUTLINE)
        b.rect(cx - 11, top + 3, cx + 11, top + 4, hc)
        brim = p.get('brim')
        if brim:
            b.rect(cx - 14, top + 5, cx + 14, top + 7, OUTLINE)
            b.rect(cx - 13, top + 5, cx + 13, top + 6, brim)
    elif style == 'wide':
        b.ell(cx - 16, top - 2, cx + 16, top + 7, OUTLINE)
        b.ell(cx - 15, top - 1, cx + 15, top + 6, hc)
        b.ell(cx - 8, top - 7, cx + 8, top + 2, OUTLINE)
        b.ell(cx - 7, top - 6, cx + 7, top + 1, hc)
    elif style == 'helmet':
        b.ell(cx - 12, top - 6, cx + 12, top + 8, OUTLINE)
        b.ell(cx - 11, top - 5, cx + 11, top + 7, hc)
        b.rect(cx - 11, top + 2, cx + 11, top + 3, '#5a4a22')
        b.rect(cx - 10, top - 4, cx + 10, top - 3, '#d8c080')
    elif style == 'swim':
        b.ell(cx - 12, top - 4, cx + 12, top + 3, OUTLINE)
        b.ell(cx - 11, top - 3, cx + 11, top + 2, hc)
    elif style == 'sailor':
        b.ell(cx - 12, top - 4, cx + 12, top + 4, OUTLINE)
        b.ell(cx - 11, top - 3, cx + 11, top + 3, hc)
        b.rect(cx - 10, top - 1, cx + 10, top, '#3070d8')
    elif style == 'hood':
        b.ell(cx - 14, top - 6, cx + 14, top + 10, OUTLINE)
        b.ell(cx - 13, top - 5, cx + 13, top + 9, hc)
    elif style == 'none':
        if p.get('spiky'):
            for k in range(5):
                x = cx - 10 + k * 5
                b.poly([(x, top - 2), (x + 2, top - 10), (x + 4, top - 2)],
                       p.get('hair', '#202020'))
        else:
            b.ell(cx - 12, top - 5, cx + 12, top + 4, p.get('hair', '#202020'))


def trainer_frame(p, back=False, frame=0):
    im = canvas(56, 56)
    b = Brush(im)
    skin = p.get('skin', '#f8c898')
    shirt = p['shirt']
    pants = p['pants']
    hair = p.get('hair', '#202020')
    cx = 28
    top = 14

    # capa atrás do corpo
    if p.get('cape'):
        b.poly([(cx - 16, 28), (cx + 16, 28), (cx + 20, 54), (cx - 20, 54)],
               OUTLINE)
        b.poly([(cx - 15, 28), (cx + 15, 28), (cx + 18, 53), (cx - 18, 53)],
               p['cape'])

    # pernas
    if p.get('robe') or p.get('dress'):
        b.poly([(cx - 9, 44), (cx + 9, 44), (cx + 14, 54), (cx - 14, 54)],
               OUTLINE)
        b.poly([(cx - 8, 44), (cx + 8, 44), (cx + 12, 53), (cx - 12, 53)],
               pants)
    else:
        b.rect(cx - 10, 42, cx - 3, 54, OUTLINE)
        b.rect(cx - 9, 42, cx - 4, 53, pants)
        b.rect(cx + 3, 42, cx + 10, 54, OUTLINE)
        b.rect(cx + 4, 42, cx + 9, 53, pants)
        b.rect(cx - 11, 52, cx - 2, 55, OUTLINE)
        b.rect(cx + 2, 52, cx + 11, 55, OUTLINE)
        b.rect(cx - 10, 52, cx - 3, 54, '#303030')
        b.rect(cx + 3, 52, cx + 10, 54, '#303030')
        if p.get('shorts'):
            b.rect(cx - 9, 43, cx - 4, 46, pants)

    # tronco
    b.rect(cx - 11, 28, cx + 11, 45, OUTLINE)
    b.rect(cx - 10, 28, cx + 10, 44, shirt)
    if p.get('stripes'):
        for y in range(30, 44, 4):
            b.rect(cx - 10, y, cx + 10, y + 1, '#3070d8')
    if p.get('accent'):
        b.rect(cx - 2, 30, cx + 2, 43, p['accent'])
    if p.get('backpack'):
        b.rect(cx - 15, 30, cx - 8, 43, OUTLINE)
        b.rect(cx - 14, 31, cx - 9, 42, p['backpack'])

    # braços
    if back and p.get('hat') == 'cap' and frame > 0:
        arm = [(cx - 12, 31), (cx + 13, 31), (cx + 15, 16),
               (cx + 17, 14), (cx + 18, 30)][min(frame, 4)]
        b.line(cx + 8, 32, arm[0], arm[1], OUTLINE, 7)
        b.line(cx + 8, 32, arm[0], arm[1], shirt, 5)
        b.ell(arm[0] - 3, arm[1] - 3, arm[0] + 3, arm[1] + 3, OUTLINE)
        b.ell(arm[0] - 2, arm[1] - 2, arm[0] + 2, arm[1] + 2, skin)
        if frame in (1, 2):
            b.ell(arm[0] - 2, arm[1] - 5, arm[0] + 2, arm[1] - 1, OUTLINE)
            b.ell(arm[0] - 1, arm[1] - 4, arm[0] + 1, arm[1] - 2, '#f8f8f8')
            b.rect(arm[0] - 1, arm[1] - 3, arm[0] + 1, arm[1] - 2, '#e03030')
    else:
        b.line(cx - 10, 31, cx - 15, 43, OUTLINE, 7)
        b.line(cx - 10, 31, cx - 15, 43, shirt, 5)
        b.line(cx + 10, 31, cx + 15, 43, OUTLINE, 7)
        b.line(cx + 10, 31, cx + 15, 43, shirt, 5)
        for hx in (cx - 15, cx + 15):
            b.ell(hx - 2, 42, hx + 2, 46, OUTLINE)
            b.ell(hx - 1, 43, hx + 1, 45, skin)
        if back and frame in (0, 1, 2):
            b.ell(cx + 14, 39, cx + 19, 44, OUTLINE)
            b.ell(cx + 15, 40, cx + 18, 43, '#f8f8f8')
            b.rect(cx + 15, 41, cx + 18, 42, '#e03030')

    # cabeça
    b.ell(cx - 12, top, cx + 12, top + 16, OUTLINE)
    b.ell(cx - 11, top + 1, cx + 11, top + 15, skin)
    if back:
        b.ell(cx - 11, top - 1, cx + 11, top + 10, hair)
        draw_hat(b, p, cx, top)
    else:
        # orelhas
        b.ell(cx - 13, top + 7, cx - 10, top + 11, skin)
        b.ell(cx + 10, top + 7, cx + 13, top + 11, skin)
        draw_hat(b, p, cx, top)
        # olhos
        if p.get('goggles'):
            b.rect(cx - 9, top + 6, cx - 2, top + 9, OUTLINE)
            b.rect(cx + 2, top + 6, cx + 9, top + 9, OUTLINE)
            b.rect(cx - 8, top + 7, cx - 3, top + 8, '#a8e0ff')
            b.rect(cx + 3, top + 7, cx + 8, top + 8, '#a8e0ff')
            b.rect(cx - 2, top + 7, cx + 2, top + 8, '#303030')
        elif p.get('glasses'):
            b.rect(cx - 9, top + 6, cx - 2, top + 9, OUTLINE)
            b.rect(cx + 2, top + 6, cx + 9, top + 9, OUTLINE)
            b.rect(cx - 8, top + 7, cx - 3, top + 8, '#a8d8f8')
            b.rect(cx + 3, top + 7, cx + 8, top + 8, '#a8d8f8')
            b.rect(cx - 2, top + 7, cx + 2, top + 8, '#303030')
        else:
            b.rect(cx - 7, top + 6, cx - 5, top + 8, '#151515')
            b.rect(cx + 5, top + 6, cx + 7, top + 8, '#151515')
            b.px(cx - 6, top + 6, WHITE)
            b.px(cx + 6, top + 6, WHITE)
        # boca
        b.rect(cx - 2, top + 12, cx + 2, top + 13, '#b07050')
        if p.get('beard'):
            b.poly([(cx - 8, top + 10), (cx + 8, top + 10),
                    (cx + 5, top + 17), (cx, top + 18),
                    (cx - 5, top + 17)], p['beard'])
    return im


def gen_trainers():
    packer = Packer(340, 2)
    for name, pal, back, frames in TRAINERS:
        if frames == 1:
            ims = [trainer_frame(pal, back=back, frame=0)]
        else:
            ims = [trainer_frame(pal, back=back, frame=i)
                   for i in range(frames)]
        w = 56 * frames
        sheet = canvas(w, 56)
        for i, im in enumerate(ims):
            sheet.alpha_composite(im, (i * 56, 0))
        packer.place(f'trainer_{name}', sheet, frames, 8)
    sheet = packer.build()
    sheet.save(os.path.join(OUT, 'trainers.png'))
    register_image('trainers', 'trainers.png')
    packer.register('trainers')


# ==========================================================================
# HUD (tiles 8x8 e ícones)
# ==========================================================================
def box_tile(style, fill, edge, part):
    im = canvas(8, 8)
    b = Brush(im)
    b.rect(0, 0, 7, 7, fill)
    if part == 'tl':
        b.rect(0, 0, 7, 1, edge)
        b.rect(0, 0, 1, 7, edge)
    elif part == 't':
        b.rect(0, 0, 7, 1, edge)
    elif part == 'tr':
        b.rect(0, 0, 7, 1, edge)
        b.rect(6, 0, 7, 7, edge)
    elif part == 'l':
        b.rect(0, 0, 1, 7, edge)
    elif part == 'r':
        b.rect(6, 0, 7, 7, edge)
    elif part == 'bl':
        b.rect(0, 6, 7, 7, edge)
        b.rect(0, 0, 1, 7, edge)
    elif part == 'b':
        b.rect(0, 6, 7, 7, edge)
    elif part == 'br':
        b.rect(0, 6, 7, 7, edge)
        b.rect(6, 0, 7, 7, edge)
    if style == 'info':
        if part in ('tl', 'bl'):
            b.rect(2, 2, 2, 5, edge)
        if part in ('tr', 'br'):
            b.rect(5, 2, 5, 5, edge)
        if part == 't':
            b.rect(2, 2, 5, 2, edge)
        if part == 'b':
            b.rect(2, 5, 5, 5, edge)
    return im


def hp_tile(fill, part, color, n=8):
    hi = {'#38b838': '#88f068', '#e8c020': '#fff080',
          '#e03030': '#ff8870'}.get(color, color)
    lo = {'#38b838': '#208020', '#e8c020': '#b08810',
          '#e03030': '#a02020'}.get(color, color)
    im = canvas(8, 8)
    b = Brush(im)
    b.rect(0, 0, 7, 7, HUD_TRACK)
    b.rect(0, 0, 7, 0, HUD_INK)
    b.rect(0, 7, 7, 7, HUD_INK)
    if part == 'left':
        b.rect(0, 0, 0, 7, HUD_INK)
    elif part == 'right':
        b.rect(7, 0, 7, 7, HUD_INK)
    elif part == 'mid':
        b.rect(0, 1, 7, 1, HUD_TRACK_LINE)
    elif part == 'fill':
        b.rect(0, 1, 7, 6, color)
        b.rect(0, 1, 7, 1, hi)
        b.rect(0, 6, 7, 6, lo)
    elif part == 'partial':
        w = max(1, min(7, n))
        b.rect(0, 1, w, 6, color)
        b.rect(0, 1, w, 1, hi)
        b.rect(0, 6, w, 6, lo)
    return im


def exp_tile(part, n=8):
    im = canvas(8, 8)
    b = Brush(im)
    b.rect(0, 0, 7, 7, HUD_TRACK)
    b.rect(0, 0, 7, 0, HUD_INK)
    b.rect(0, 5, 7, 5, HUD_INK)
    if part == 'left':
        b.rect(0, 0, 0, 5, HUD_INK)
    elif part == 'right':
        b.rect(7, 0, 7, 5, HUD_INK)
    elif part == 'mid':
        b.rect(0, 1, 7, 1, HUD_TRACK_LINE)
    elif part == 'fill':
        b.rect(0, 1, 7, 4, '#3068e0')
        b.rect(0, 1, 7, 1, '#78b8ff')
        b.rect(0, 4, 7, 4, '#2048a8')
    else:
        w = max(1, min(7, n))
        b.rect(0, 1, w, 4, '#3068e0')
        b.rect(0, 1, w, 1, '#78b8ff')
        b.rect(0, 4, w, 4, '#2048a8')
    return im


def cursor_tile(shape):
    im = canvas(8, 8)
    b = Brush(im)
    if shape == 'right':
        b.poly([(1, 0), (7, 4), (1, 7)], HUD_INK)
        b.poly([(2, 2), (5, 4), (2, 5)], HUD_INK)
    elif shape == 'right_open':
        b.poly([(1, 0), (7, 4), (1, 7)], HUD_INK)
        b.poly([(2, 2), (5, 4), (2, 5)], HUD_BG)
    elif shape == 'down':
        b.poly([(0, 4), (7, 4), (4, 7)], HUD_INK)
        b.poly([(2, 5), (5, 5), (4, 6)], HUD_INK)
    elif shape == 'down_off':
        pass
    elif shape == 'up':
        b.poly([(0, 3), (7, 3), (4, 0)], HUD_INK)
        b.poly([(2, 2), (5, 2), (4, 1)], HUD_INK)
    return im



STATUS = {
    'psn': ('#9040a0', 'P'),
    'brn': ('#e05020', 'B'),
    'par': ('#e0b020', 'P'),
    'slp': ('#7080d0', 'S'),
    'frz': ('#60c8d8', 'F'),
}


def status_tile(key):
    color, letter = STATUS[key]
    im = canvas(8, 8)
    b = Brush(im)
    b.rect(0, 0, 7, 7, HUD_INK)
    b.rect(1, 1, 6, 6, color)
    if key == 'psn':
        b.ell(2, 2, 5, 5, '#e0a0e0')
        b.px(3, 3, '#202020')
        b.px(4, 3, '#202020')
    elif key == 'brn':
        b.poly([(4, 1), (6, 4), (4, 6), (2, 4)], '#ffd050')
        b.px(4, 3, WHITE)
    elif key == 'par':
        b.line(5, 1, 3, 4, '#fff070', 2)
        b.line(3, 4, 5, 7, '#fff070', 2)
    elif key == 'slp':
        b.line(2, 2, 5, 2, WHITE, 1)
        b.line(5, 2, 2, 5, WHITE, 1)
        b.line(2, 5, 5, 5, WHITE, 1)
    elif key == 'frz':
        b.line(4, 1, 4, 6, WHITE, 1)
        b.line(1, 4, 6, 4, WHITE, 1)
        b.px(2, 2, WHITE)
        b.px(5, 5, WHITE)
    return im


def symbol_tile(kind):
    im = canvas(8, 8)
    b = Brush(im)
    if kind == 'male':
        b.ell(1, 3, 5, 7, '#3070d8')
        b.line(4, 4, 6, 2, '#3070d8', 1)
        b.line(6, 2, 6, 1, '#3070d8', 1)
        b.line(6, 2, 7, 2, '#3070d8', 1)
    else:
        b.ell(2, 1, 6, 7, '#e05090')
        b.line(4, 8, 4, 5, '#e05090', 1)
        b.line(2, 7, 6, 7, '#e05090', 1)
    return im


def level_tile():
    im = canvas(16, 8)
    b = Brush(im)
    b.px(0, 3, HUD_INK)
    b.px(0, 5, HUD_INK)
    b.rect(2, 1, 3, 7, HUD_INK)
    b.rect(2, 6, 7, 7, HUD_INK)
    return im


def gen_hud():
    packer = Packer(168, 1)
    for style, fill, edge in [
        ('box', HUD_BG, HUD_INK),
        ('info', HUD_BG, HUD_INK),
    ]:
        for part in ('tl', 't', 'tr', 'l', 'c', 'r', 'bl', 'b', 'br'):
            packer.place(f'hud_{style}_{part}', box_tile(style, fill, edge, part))
    for color_name, color in [('green', '#38b838'), ('yellow', '#e8c020'),
                              ('red', '#e03030')]:
        packer.place(f'hud_hp_{color_name}_left', hp_tile(True, 'left', color))
        packer.place(f'hud_hp_{color_name}_mid', hp_tile(True, 'mid', color))
        packer.place(f'hud_hp_{color_name}_right', hp_tile(True, 'right', color))
        packer.place(f'hud_hp_{color_name}_fill', hp_tile(True, 'fill', color))
        for n in range(1, 8):
            packer.place(f'hud_hp_{color_name}_p{n}',
                         hp_tile(True, 'partial', color, n))
    packer.place('hud_exp_left', exp_tile('left'))
    packer.place('hud_exp_mid', exp_tile('mid'))
    packer.place('hud_exp_right', exp_tile('right'))
    packer.place('hud_exp_fill', exp_tile('fill'))
    for n in range(1, 8):
        packer.place(f'hud_exp_p{n}', exp_tile('partial', n))
    for shape in ('right', 'right_open', 'down', 'up'):
        packer.place(f'hud_cursor_{shape}', cursor_tile(shape))
    packer.place('hud_cursor_right_a', cursor_tile('right'))
    packer.place('hud_cursor_right_b', cursor_tile('right_open'))
    packer.place('hud_arrow_down_a', cursor_tile('down'))
    packer.place('hud_arrow_down_b', cursor_tile('down_off'))
    for key in STATUS:
        packer.place(f'hud_status_{key}', status_tile(key))
    packer.place('hud_symbol_male', symbol_tile('male'))
    packer.place('hud_symbol_female', symbol_tile('female'))
    packer.place('hud_level', level_tile())
    sheet = packer.build()
    sheet.save(os.path.join(OUT, 'hud.png'))
    register_image('hud', 'hud.png')
    packer.register('hud')


# ==========================================================================
# FONTE BITMAP 8x8
# ==========================================================================
FONT5x7 = {
    'A': '01110/10001/10001/11111/10001/10001/10001',
    'B': '11110/10001/10001/11110/10001/10001/11110',
    'C': '01110/10001/10000/10000/10000/10001/01110',
    'D': '11110/10001/10001/10001/10001/10001/11110',
    'E': '11111/10000/10000/11110/10000/10000/11111',
    'F': '11111/10000/10000/11110/10000/10000/10000',
    'G': '01110/10001/10000/10111/10001/10001/01110',
    'H': '10001/10001/10001/11111/10001/10001/10001',
    'I': '11111/00100/00100/00100/00100/00100/11111',
    'J': '00111/00010/00010/00010/10010/10010/01100',
    'K': '10001/10010/10100/11000/10100/10010/10001',
    'L': '10000/10000/10000/10000/10000/10000/11111',
    'M': '10001/11011/10101/10101/10001/10001/10001',
    'N': '10001/11001/10101/10011/10001/10001/10001',
    'O': '01110/10001/10001/10001/10001/10001/01110',
    'P': '11110/10001/10001/11110/10000/10000/10000',
    'Q': '01110/10001/10001/10001/10101/10010/01101',
    'R': '11110/10001/10001/11110/10100/10010/10001',
    'S': '01111/10000/10000/01110/00001/00001/11110',
    'T': '11111/00100/00100/00100/00100/00100/00100',
    'U': '10001/10001/10001/10001/10001/10001/01110',
    'V': '10001/10001/10001/10001/10001/01010/00100',
    'W': '10001/10001/10001/10101/10101/10101/01010',
    'X': '10001/10001/01010/00100/01010/10001/10001',
    'Y': '10001/10001/01010/00100/00100/00100/00100',
    'Z': '11111/00001/00010/00100/01000/10000/11111',
    '0': '01110/10001/10011/10101/11001/10001/01110',
    '1': '00100/01100/00100/00100/00100/00100/01110',
    '2': '01110/10001/00001/00010/00100/01000/11111',
    '3': '11111/00010/00100/00010/00001/10001/01110',
    '4': '00010/00110/01010/10010/11111/00010/00010',
    '5': '11111/10000/11110/00001/00001/10001/01110',
    '6': '00110/01000/10000/11110/10001/10001/01110',
    '7': '11111/00001/00010/00100/01000/01000/01000',
    '8': '01110/10001/10001/01110/10001/10001/01110',
    '9': '01110/10001/10001/01111/00001/00010/01100',
    '.': '00000/00000/00000/00000/00000/00110/00110',
    ',': '00000/00000/00000/00000/00110/00110/01100',
    ':': '00000/00110/00110/00000/00110/00110/00000',
    '!': '00100/00100/00100/00100/00100/00000/00100',
    '?': '01110/10001/00001/00010/00100/00000/00100',
    '-': '00000/00000/00000/11111/00000/00000/00000',
    '/': '00001/00010/00010/00100/01000/01000/10000',
    "'": '00100/00100/00000/00000/00000/00000/00000',
    '(': '00010/00100/01000/01000/01000/00100/00010',
    ')': '01000/00100/00010/00010/00010/00100/01000',
    '+': '00000/00100/00100/11111/00100/00100/00000',
    '%': '11001/11010/00010/00100/01000/01011/10011',
    '<': '00010/00100/01000/10000/01000/00100/00010',
    '>': '01000/00100/00010/00001/00010/00100/01000',
    '=': '00000/00000/11111/00000/11111/00000/00000',
    '*': '00000/10101/01110/11111/01110/10101/00000',
    ' ': '00000/00000/00000/00000/00000/00000/00000',
}


def gen_font():
    chars = list(FONT5x7.keys())
    cols = 16
    rows = math.ceil(len(chars) / cols)
    cell = 8
    sheet = canvas(cols * cell, rows * cell)
    mapping = {}
    for idx, ch in enumerate(chars):
        cx = (idx % cols) * cell
        cy = (idx // cols) * cell
        b = Brush(sheet)
        pattern = FONT5x7[ch].split('/')
        for y, row in enumerate(pattern):
            for x, bit in enumerate(row):
                if bit == '1':
                    b.px(cx + 1 + x, cy + y, '#202820')
        mapping[ch] = {
            'x': cx,
            'y': cy,
            'w': cell,
            'h': cell,
            'advance': 6,
        }
    sheet.save(os.path.join(OUT, 'pixel_font.png'))
    register_image('pixel_font', 'pixel_font.png')
    with open(os.path.join(DATA, 'pixel_font.json'), 'w', encoding='utf-8') as f:
        json.dump({
            'image': 'assets/images/fx/pixel_font.png',
            'cellW': cell,
            'cellH': cell,
            'glyphs': mapping,
        }, f, ensure_ascii=False, indent=2)


# ==========================================================================
# TILES ANIMADOS DO MUNDO
# ==========================================================================
def water_tile(i):
    im = canvas(16, 16)
    b = Brush(im)
    b.rect(0, 0, 15, 15, '#3c8ce8')
    for k in range(3):
        y = 3 + k * 5
        off = (i * 2 + k * 3) % 8
        b.rect(off, y, off + 3, y, '#a8d8f8')
        b.rect(off + 4, y + 2, off + 6, y + 2, '#1c4fb0')
    b.px(2 + i, 12, '#a8d8f8')
    return im


def flower_tile(i):
    im = canvas(16, 16)
    b = Brush(im)
    b.rect(0, 0, 15, 15, '#8ec66e')
    for k, (x, y, c) in enumerate([(4, 6, '#f06090'), (10, 4, '#f8e048'),
                                   (7, 11, '#ffffff')]):
        sway = [0, 1, -1][(i + k) % 3]
        b.rect(x, y + 3, x + 1, y + 6, '#5a9a44')
        b.ell(x - 1 + sway, y - 1, x + 2 + sway, y + 2, c)
        b.px(x + sway, y, '#fff6c0')
    return im


def tree_tile(i):
    im = canvas(16, 16)
    b = Brush(im)
    b.rect(0, 0, 15, 15, '#8ec66e')
    sway = [0, 1, 0][i % 3]
    b.ell(0, 0, 15, 14, OUTLINE)
    b.ell(1, 1, 14, 13, '#1d5c22')
    b.ell(2 + sway, 2, 13 + sway, 12, '#2f8f38')
    b.ell(3 + sway, 2, 10 + sway, 8, '#5ac452')
    b.ell(9 + sway, 5, 13 + sway, 9, '#5ac452')
    b.rect(6, 10, 9, 15, OUTLINE)
    b.rect(7, 10, 8, 15, '#8a5a2a')
    return im


def grass_tile(i):
    im = canvas(16, 16)
    b = Brush(im)
    b.rect(0, 0, 15, 15, '#4e9a3c')
    sway = [0, 1, -1][i % 3]
    for (x, y) in [(1, 4), (5, 3), (10, 5), (13, 9), (3, 10), (8, 11),
                   (12, 13)]:
        b.rect(x + sway, y, x + sway, y + 4, '#2f6a24')
        b.px(x + 1 + sway, y - 1, '#7ac460')
        b.px(x + 1 + sway, y + 2, '#7ac460')
        b.px(x - 1 + sway, y + 3, '#2f6a24')
    for (x, y) in [(2, 8), (10, 1)]:
        b.rect(x, y, x + 1, y, '#2f6a24')
        b.px(x, y - 1, '#7ac460')
    return im


def door_tile(i):
    im = canvas(16, 16)
    b = Brush(im)
    b.rect(0, 0, 15, 15, '#f4e6c4')
    b.rect(0, 0, 15, 1, '#c8b488')
    if i == 0:
        b.rect(2, 4, 13, 15, OUTLINE)
        b.rect(3, 5, 12, 15, '#7a4a20')
        b.rect(4, 6, 11, 15, '#a06a30')
        b.px(10, 10, '#f8d038')
    elif i == 1:
        b.rect(2, 4, 13, 15, OUTLINE)
        b.rect(3, 5, 8, 15, '#7a4a20')
        b.rect(4, 6, 7, 15, '#a06a30')
        b.rect(9, 5, 12, 15, '#5a3616')
        b.px(7, 10, '#f8d038')
    else:
        b.rect(2, 4, 13, 15, OUTLINE)
        b.rect(3, 5, 12, 15, '#201810')
        b.rect(2, 4, 3, 15, '#7a4a20')
    return im


def stairs_tile(i):
    im = canvas(16, 16)
    b = Brush(im)
    b.rect(0, 0, 15, 15, '#d8c8a0')
    b.rect(0, 0, 15, 1, '#b8a880')
    b.rect(1, 1, 14, 15, OUTLINE)
    b.rect(2, 2, 13, 14, '#8a5a2a')
    b.rect(2, 2, 13, 2, '#c89850')
    for k in range(4):
        y = 3 + k * 3
        b.rect(2, y, 13, y + 1, '#5a3616')
        b.rect(2, y + 1, 13, y + 2, '#c89850')
    glint = 4 + (i % 3) * 3
    b.rect(4, glint, 11, glint, '#f8e0a0')
    return im


def tower_tile(i):
    im = canvas(16, 16)
    b = Brush(im)
    b.rect(0, 0, 15, 15, '#3a3440')
    b.rect(4, 2, 11, 15, OUTLINE)
    b.rect(5, 3, 10, 15, '#6a6070')
    glow = [1, 2, 3, 2][i % 4]
    b.rect(6, 5, 9, 8 + glow, '#f8e060')
    b.px(7, 6, WHITE)
    b.rect(5, 3, 10, 3, '#9a90a0')
    return im


def coast_tile(i):
    im = canvas(16, 16)
    b = Brush(im)
    b.rect(0, 0, 15, 15, '#e8d2a2')
    b.rect(0, 8, 15, 15, '#3c8ce8')
    off = (i * 2) % 6
    for k in range(2):
        b.arc(-4 + off + k * 6, 8, 6 + off + k * 6, 15, 200, 340, '#a8d8f8')
    b.px(3, 11 + (i % 2), WHITE)
    return im


def coast_mask_tile(mask):
    """Máscara de costa 8-direções (N,NE,E,SE,S,SW,W,NW) sobre a água."""
    im = canvas(16, 16)
    b = Brush(im)
    for y in range(16):
        for x in range(16):
            d = 99
            if mask & 1:
                d = min(d, y)
            if mask & 2:
                d = min(d, max(15 - x, y))
            if mask & 4:
                d = min(d, 15 - x)
            if mask & 8:
                d = min(d, max(15 - x, 15 - y))
            if mask & 16:
                d = min(d, 15 - y)
            if mask & 32:
                d = min(d, max(x, 15 - y))
            if mask & 64:
                d = min(d, x)
            if mask & 128:
                d = min(d, max(x, y))
            if d <= 1:
                b.px(x, y, '#e8d2a2')
            elif d == 2:
                b.px(x, y, '#a8d8f8')
            elif d == 3 and (x + y) % 2 == 0:
                b.px(x, y, WHITE)
    return im


def gen_water_coast():
    sheet = canvas(256, 256)
    for mask in range(256):
        sheet.alpha_composite(
            coast_mask_tile(mask),
            ((mask % 16) * 16, (mask // 16) * 16),
        )
    out = os.path.join(os.path.dirname(OUT), 'tilesets')
    os.makedirs(out, exist_ok=True)
    sheet.save(os.path.join(out, 'water_coast.png'))


def heal_machine_tile(i):
    im = canvas(16, 16)
    b = Brush(im)
    b.rect(0, 0, 15, 15, '#d8c8a0')
    b.rect(1, 1, 14, 14, OUTLINE)
    b.rect(2, 2, 13, 13, '#f0f0f0')
    b.rect(2, 2, 13, 4, '#b03030')
    for k in range(4):
        x = 4 + k * 3
        on = (i + k) % 4 == 0
        b.rect(x, 7, x + 1, 8, '#40c040' if on else '#306030')
    b.rect(4, 10, 11, 12, '#6080c0')
    return im


def pc_tile(i):
    im = canvas(16, 16)
    b = Brush(im)
    b.rect(0, 0, 15, 15, '#d8c8a0')
    b.rect(2, 2, 13, 10, OUTLINE)
    b.rect(3, 3, 12, 9, '#203040' if i == 0 else '#60c8f8')
    if i == 0:
        b.px(4, 4, '#a0a0a0')
    else:
        b.rect(4, 5, 11, 6, '#a8e8ff')
        b.px(5, 7, WHITE)
    b.rect(4, 11, 11, 14, '#808080')
    return im


def counter_tile():
    im = canvas(16, 16)
    b = Brush(im)
    b.rect(0, 0, 15, 15, '#d8c8a0')
    b.rect(0, 2, 15, 12, OUTLINE)
    b.rect(1, 3, 14, 11, '#a06a30')
    b.rect(1, 3, 14, 4, '#e8c070')
    b.rect(2, 6, 13, 7, '#8a5a2a')
    return im


def shadow_tile():
    im = canvas(16, 16)
    px = im.load()
    for y in range(16):
        for x in range(16):
            dx = (x - 7.5) / 5.2
            dy = (y - 13.0) / 2.4
            if dx * dx + dy * dy <= 1.0 and (x + y) % 2 == 0:
                px[x, y] = hexc('#202820')
    return im


def plate_tile(frame):
    im = canvas(16, 16)
    b = Brush(im)
    pressed = frame >= 2
    pulse = frame % 2
    b.ell(2, 5, 13, 14, '#3a3a44')
    b.ell(3, 6, 12, 13, '#60606c')
    b.ell(4, 7, 11, 12, '#8a8a98')
    rim = '#f8d038' if pressed else '#d8b040'
    if pulse:
        rim = '#fff6a0' if pressed else '#f0d060'
    b.rect(5, 8, 10, 10, rim)
    b.rect(6, 9, 9, 9, '#fff6d0' if pressed and pulse else '#604020')
    if pressed:
        b.rect(5, 9, 10, 10, '#40b060')
        b.px(7, 9, '#b8ffc0')
    return im


def sign_tile(frame):
    im = canvas(16, 16)
    b = Brush(im)
    b.rect(7, 9, 8, 15, OUTLINE)
    b.rect(7, 9, 8, 15, '#8a5a2a')
    b.rect(1, 1, 14, 9, OUTLINE)
    b.rect(2, 2, 13, 8, '#c89850')
    b.rect(2, 2, 13, 2, '#e8c070')
    b.rect(4, 4, 11, 4, '#604020')
    b.rect(4, 6, 10, 6, '#604020')
    if frame == 1:
        b.px(12, 3, '#fff6c0')
        b.px(11, 4, '#f0d060')
    elif frame == 2:
        b.px(12, 3, '#f0d060')
        b.px(13, 2, '#fff6c0')
        b.px(11, 5, '#fff6c0')
    return im


def gen_world_anim():
    packer = Packer(200, 1)
    groups = [
        ('world_water', [water_tile(i) for i in range(4)], 4, 6),
        ('world_flower', [flower_tile(i) for i in range(3)], 3, 4),
        ('world_tree', [tree_tile(i) for i in range(3)], 3, 4),
        ('world_grass', [grass_tile(i) for i in range(3)], 3, 4),
        ('world_door', [door_tile(i) for i in range(3)], 3, 8),
        ('world_stairs', [stairs_tile(i) for i in range(3)], 3, 4),
        ('world_tower', [tower_tile(i) for i in range(4)], 4, 6),
        ('world_coast', [coast_tile(i) for i in range(4)], 4, 6),
        ('world_heal_machine', [heal_machine_tile(i) for i in range(4)], 4, 6),
        ('world_pc', [pc_tile(i) for i in range(2)], 2, 2),
        ('world_counter', [counter_tile()], 1, 1),
        ('world_shadow', [shadow_tile()], 1, 1),
        ('world_plate', [plate_tile(i) for i in range(4)], 4, 6),
        ('world_sign', [sign_tile(i) for i in range(3)], 3, 3),
    ]
    for name, frames, count, fps in groups:
        w = 16 * count
        sheet = canvas(w, 16)
        for i, fr in enumerate(frames):
            sheet.alpha_composite(fr, (i * 16, 0))
        packer.place(name, sheet, count, fps)
    sheet = packer.build()
    sheet.save(os.path.join(OUT, 'world_anim.png'))
    register_image('world_anim', 'world_anim.png')
    packer.register('world_anim')


# ==========================================================================
# PERSONAGENS DO MUNDO AMPLIADOS (3 frames por direção + poses)
# ==========================================================================
WORLD_CHARS = {
    'player': dict(cap='#d83c3c', brim='#f4f0e0', hair='#202020',
                   shirt='#d83c3c', pants='#3050a0'),
    'player_f': dict(cap='#f0e0f0', brim='#e07090', hair='#a06030',
                     shirt='#f07898', pants='#f8f0f0'),
    'rival': dict(cap='#3060c0', brim='#f4f0e0', hair='#a06030',
                  shirt='#3a9a4a', pants='#303030'),
    'villager': dict(cap=None, brim=None, hair='#7a4a22', shirt='#3a9a4a',
                     pants='#6a4a2a'),
    'nurse': dict(cap='#ffffff', brim='#f0a0b8', hair='#f07898',
                  shirt='#ffffff', pants='#f0f0f0', cross='#e03030'),
    'prof': dict(cap=None, brim=None, hair='#c0c0c0', shirt='#ffffff',
                 pants='#7a6a4a', glasses=True),
    'trainer': dict(cap='#8040b0', brim='#202020', hair='#202020',
                    shirt='#8040b0', pants='#303030'),
    'shop': dict(cap=None, hair='#5a3a1a', shirt='#f0e0c0',
                 pants='#6a4a2a', apron='#c84a30'),
    'sailor': dict(cap='#f0f0f0', brim='#3060c0', hair='#202020',
                   shirt='#3060c0', pants='#f0f0f0'),
    'miner': dict(cap='#f0c030', brim='#a07010', hair='#5a3a1a',
                  shirt='#b06030', pants='#3a4a6a', beard='#5a3a1a',
                  lamp='#fff6a0'),
    'explorer': dict(cap='#c8a060', brim='#8a5a2a', hair='#7a4a22',
                     shirt='#a07040', pants='#4a5a2a', beard='#7a4a22'),
    'guide': dict(cap='#d0d0d0', brim='#f0e0c0', hair='#202020',
                  shirt='#3a6a9a', pants='#303030'),
    'mom': dict(cap=None, hair='#7a4a22', shirt='#e07090',
                pants='#6a4a8a', apron='#f8e0e8'),
    'kid': dict(cap='#f0c030', brim='#d09010', hair='#202020',
                shirt='#f0a030', pants='#3050a0'),
    'guard': dict(cap='#606060', brim='#303030', hair='#202020',
                  shirt='#4060a0', pants='#303030', lamp='#f8d038'),
    'fisher': dict(cap='#a8d8f8', brim='#f0f0f0', hair='#7a4a22',
                   shirt='#f0e0a0', pants='#3a6a4a', beard='#7a4a22'),
    'traveler': dict(cap=None, hair='#a06030', shirt='#c06030',
                     pants='#5a3a1a'),
    'leader': dict(cap='#3060c0', brim='#f0f0f0', hair='#202020',
                   shirt='#3060c0', pants='#303030'),
    'elite': dict(cap='#d0b040', brim='#202020', hair='#202020',
                  shirt='#d0b040', pants='#303030'),
    'champion': dict(cap='#f0d038', brim='#b08010', hair='#202020',
                     shirt='#f0d038', pants='#202060'),
}


def world_char_frame(dr, pose, p):
    im = canvas(16, 16)
    b = Brush(im)
    skin = p.get('skin', '#f8c898')
    cap = p.get('cap')
    brim = p.get('brim')
    hair = p.get('hair', '#202020')
    shirt = p.get('shirt', '#d83c3c')
    pants = p.get('pants', '#3050a0')
    shoe = '#303030'
    bob = 0 if pose == 0 else 1
    top = 1 + bob

    # pernas: idle / passo A / passo B (pose própria, sem espelhar o rosto)
    if pose == 0:
        b.rect(5, 12, 6, 15, pants)
        b.rect(8, 12, 9, 15, pants)
        b.rect(5, 15, 6, 15, shoe)
        b.rect(8, 15, 9, 15, shoe)
    elif pose == 1:
        b.rect(4, 12, 5, 14, pants)
        b.rect(9, 12, 10, 15, pants)
        b.rect(4, 14, 5, 14, shoe)
        b.rect(9, 15, 10, 15, shoe)
    else:
        b.rect(5, 12, 6, 15, pants)
        b.rect(10, 12, 11, 14, pants)
        b.rect(5, 15, 6, 15, shoe)
        b.rect(10, 14, 11, 14, shoe)

    b.rect(4, 8 + bob, 11, 12 + bob, shirt)
    b.rect(3, 9 + bob, 4, 12 + bob, shirt)
    b.rect(11, 9 + bob, 12, 12 + bob, shirt)
    b.px(3, 12 + bob, skin)
    b.px(12, 12 + bob, skin)
    if p.get('apron'):
        b.rect(5, 9 + bob, 10, 12 + bob, p['apron'])
        b.rect(5, 9 + bob, 5, 12 + bob, p['apron'])

    b.ell(4, top, 11, 7 + bob, skin)
    if dr == 'up':
        b.rect(4, top, 11, 7 + bob, hair)
    else:
        b.rect(3, top, 4, 6 + bob, hair)
        b.rect(11, top, 12, 6 + bob, hair)
        b.rect(4, top, 11, top + 1, hair)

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
        if p.get('lamp') and dr != 'up':
            b.px(7, top + 1, p['lamp'])
            b.px(8, top + 1, '#fff6d0')
    else:
        b.rect(4, top, 11, top + 1, hair)

    im = outlined(im)
    b = Brush(im)

    ey = 5 + bob
    if dr == 'down':
        if p.get('glasses'):
            b.rect(5, ey, 6, ey, '#151515')
            b.rect(9, ey, 10, ey, '#151515')
        else:
            b.px(6, ey, '#151515')
            b.px(9, ey, '#151515')
        b.rect(7, ey + 2, 8, ey + 2, '#b07050')
        if p.get('beard'):
            b.rect(5, ey + 3, 10, ey + 3, p['beard'])
            b.px(4, ey + 2, p['beard'])
            b.px(11, ey + 2, p['beard'])
    elif dr == 'left':
        b.px(5, ey, '#151515')
    elif dr == 'right':
        b.px(10, ey, '#151515')

    if p.get('cross') and dr != 'up':
        b.rect(7, 8 + bob, 8, 11 + bob, p['cross'])
        b.rect(5, 9 + bob, 10, 10 + bob, p['cross'])
    return im


def world_special(pose, p):
    im = canvas(16, 16)
    b = Brush(im)
    skin = p.get('skin', '#f8c898')
    shirt = p.get('shirt', '#d83c3c')
    pants = p.get('pants', '#3050a0')
    if pose == 'ledge':
        b.ell(5, 8, 10, 13, skin)
        b.rect(5, 10, 10, 13, shirt)
        b.rect(4, 13, 6, 15, pants)
        b.rect(9, 13, 11, 15, pants)
        b.rect(6, 4, 9, 8, skin)
    elif pose == 'surf':
        b.ell(2, 12, 13, 15, '#a06a30')
        b.rect(3, 9, 12, 13, shirt)
        b.rect(6, 4, 9, 9, skin)
        b.rect(5, 6, 6, 8, p.get('hair', '#202020'))
        b.rect(2, 13, 13, 14, '#a8d8f8')
    elif pose == 'bike':
        b.ell(1, 10, 6, 15, OUTLINE)
        b.ell(2, 11, 5, 14, '#606060')
        b.ell(10, 10, 15, 15, OUTLINE)
        b.ell(11, 11, 14, 14, '#606060')
        b.line(3, 12, 9, 9, '#303030', 1)
        b.line(9, 9, 12, 12, '#303030', 1)
        b.rect(6, 5, 10, 10, shirt)
        b.rect(5, 1, 9, 6, skin)
        b.rect(4, 2, 6, 4, p.get('hair', '#202020'))
    elif pose.startswith('fish'):
        stage = int(pose[-1])
        b.rect(6, 6, 10, 12, shirt)
        b.rect(5, 2, 9, 6, skin)
        b.rect(4, 3, 6, 5, p.get('hair', '#202020'))
        b.rect(5, 12, 7, 15, pants)
        b.rect(8, 12, 10, 15, pants)
        if stage == 0:
            b.line(10, 6, 14, 1, '#a06a30', 1)
            b.line(14, 1, 14, 8, '#d0d0d0', 1)
        elif stage == 1:
            b.line(10, 6, 15, 4, '#a06a30', 1)
            b.line(15, 4, 15, 10, '#d0d0d0', 1)
        else:
            b.line(10, 6, 15, 4, '#a06a30', 1)
            b.line(15, 4, 15, 12, '#d0d0d0', 1)
            b.rect(14, 11, 15, 13, '#f8d038')
    return outlined(im)


def gen_world_chars():
    packer = Packer(310, 1)
    for name, pal in WORLD_CHARS.items():
        frames = []
        for dr in ('down', 'up', 'left', 'right'):
            idle = world_char_frame(dr, 0, pal)
            step_a = world_char_frame(dr, 1, pal)
            step_b = world_char_frame(dr, 2, pal)
            frames.extend([idle, step_a, step_b])
        sheet = canvas(16 * 12, 16)
        for i, fr in enumerate(frames):
            sheet.alpha_composite(fr, (i * 16, 0))
        packer.place(f'world_{name}', sheet, 12, 8)

        specials = ['ledge', 'surf', 'bike', 'fish0', 'fish1', 'fish2']
        ssheet = canvas(16 * len(specials), 16)
        for i, pose in enumerate(specials):
            ssheet.alpha_composite(world_special(pose, pal), (i * 16, 0))
        base = f'world_{name}'
        packer.place(f'{base}_special', ssheet, len(specials), 6)
    sheet = packer.build()
    sheet.save(os.path.join(OUT, 'world_chars.png'))
    register_image('world_chars', 'world_chars.png')
    packer.register('world_chars')


# ==========================================================================
# MAIN
# ==========================================================================
def main():
    gen_spheres()
    gen_particles()
    gen_trainers()
    gen_hud()
    gen_font()
    gen_world_anim()
    gen_world_chars()
    gen_water_coast()

    with open(os.path.join(DATA, 'fx_atlas.json'), 'w', encoding='utf-8') as f:
        json.dump(ATLAS, f, ensure_ascii=False, indent=2)
    print(f'OK: {len(ATLAS["images"])} imagens, '
          f'{len(ATLAS["sprites"])} sprites')
    print(f'Atlas: assets/data/fx_atlas.json')
    print(f'Preview: python3 tools/preview_fx.py')


if __name__ == '__main__':
    main()
