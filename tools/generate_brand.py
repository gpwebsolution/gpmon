#!/usr/bin/env python3
"""Gera a marca GPMON original (logo, ícone, splash e esferas).

A marca do jogo é o logotipo **GPMON**, acompanhado de uma gema hexagonal
facetada com estrela (sem esfera bipartida nem botão central). O emblema do
ícone adaptativo mantém gema + palavra dentro da zona segura de 66dp/72dp para
não ser cortado pela máscara do launcher.

Uso: python3 tools/generate_brand.py
"""
import math
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

BASE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(BASE, '..'))
IMAGES = os.path.join(ROOT, 'assets', 'images')
BRAND = os.path.join(ROOT, 'assets', 'brand')
STORE = os.path.join(ROOT, 'assets', 'store')
ITEMS = os.path.join(IMAGES, 'items')
FONT_BOLD = os.path.join(ROOT, 'assets', 'fonts', 'PixelifySans-Bold.ttf')
RES = os.path.join(ROOT, 'android', 'app', 'src', 'main', 'res')

T = (0, 0, 0, 0)
NAVY = (10, 23, 48, 255)
GOLD = (255, 210, 63, 255)
GOLD_LIGHT = (255, 240, 170, 255)
CYAN = (64, 224, 255, 255)


def rgba(value, alpha=255):
    if isinstance(value, tuple):
        return value[:3] + (alpha,)
    v = value.lstrip('#')
    return (int(v[0:2], 16), int(v[2:4], 16), int(v[4:6], 16), alpha)


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3)) + (255,)


def glow(canvas, cx, cy, radius, color, strength=90, blur=24):
    layer = Image.new('RGBA', canvas.size, T)
    d = ImageDraw.Draw(layer)
    for r in range(int(radius), 0, -3):
        a = max(0, int(strength * (1 - r / radius) ** 2))
        d.ellipse([cx - r, cy - r, cx + r, cy + r],
                  fill=rgba(color, a))
    canvas.alpha_composite(layer.filter(ImageFilter.GaussianBlur(blur)))


def gem(canvas, cx, cy, radius, main='#2ec6ff', light='#b9f6ff',
        dark='#0b4f9c', star='#fff7c8'):
    """Gema hexagonal facetada com estrela — a marca visual do GPMON."""
    d = ImageDraw.Draw(canvas)
    r = radius
    outer = [
        (cx, cy - r),
        (cx + r * 0.74, cy - r * 0.30),
        (cx + r * 0.64, cy + r * 0.70),
        (cx, cy + r),
        (cx - r * 0.64, cy + r * 0.70),
        (cx - r * 0.74, cy - r * 0.30),
    ]
    d.polygon(outer, fill=rgba(dark), outline=rgba(NAVY))
    inner = [
        (cx, cy - r * 0.82),
        (cx + r * 0.60, cy - r * 0.24),
        (cx + r * 0.52, cy + r * 0.57),
        (cx, cy + r * 0.82),
        (cx - r * 0.52, cy + r * 0.57),
        (cx - r * 0.60, cy - r * 0.24),
    ]
    d.polygon(inner, fill=rgba(main))
    # Facetas: metade clara à esquerda, sombra à direita.
    d.polygon([(cx, cy - r * 0.82), (cx, cy + r * 0.82),
               (cx - r * 0.52, cy + r * 0.57),
               (cx - r * 0.60, cy - r * 0.24)], fill=rgba(light, 210))
    d.polygon([(cx, cy - r * 0.82), (cx + r * 0.60, cy - r * 0.24),
               (cx + r * 0.52, cy + r * 0.02)], fill=rgba(light, 130))
    d.polygon([(cx + r * 0.52, cy + r * 0.57), (cx, cy + r * 0.82),
               (cx + r * 0.10, cy + r * 0.20)], fill=rgba(NAVY, 70))
    # Estrela de quatro pontas no centro.
    s = r * 0.52
    d.polygon([(cx, cy - s), (cx + s * 0.20, cy - s * 0.20),
               (cx + s, cy), (cx + s * 0.20, cy + s * 0.20),
               (cx, cy + s), (cx - s * 0.20, cy + s * 0.20),
               (cx - s, cy), (cx - s * 0.20, cy - s * 0.20)],
              fill=rgba(star))
    d.ellipse([cx - r * 0.10, cy - r * 0.10,
               cx + r * 0.10, cy + r * 0.10], fill=(255, 255, 255, 235))


def energy_ring(canvas, cx, cy, radius, color='#1e8cff'):
    layer = Image.new('RGBA', canvas.size, T)
    d = ImageDraw.Draw(layer)
    for w, a in ((radius * 0.20, 45), (radius * 0.09, 150),
                 (radius * 0.035, 230)):
        d.ellipse([cx - radius, cy - radius, cx + radius, cy + radius],
                  outline=rgba(color, a), width=max(1, int(w)))
    canvas.alpha_composite(layer.filter(ImageFilter.GaussianBlur(6)))


def fit_font(text, max_width, max_size, path=FONT_BOLD):
    size = max_size
    while size > 8:
        font = ImageFont.truetype(path, size)
        box = font.getbbox(text)
        if box[2] - box[0] <= max_width:
            return font
        size -= 2
    return ImageFont.truetype(path, 8)


def wordmark():
    """Logo horizontal do jogo: GPMON + gema (sem esfera registrada)."""
    w, h = 1024, 360
    im = Image.new('RGBA', (w, h), T)
    gem_cx, gem_cy, gem_r = 760, 180, 150
    glow(im, gem_cx, gem_cy, gem_r * 1.9, '#1e8cff', strength=80, blur=34)
    energy_ring(im, gem_cx, gem_cy, gem_r * 0.92)
    gem(im, gem_cx, gem_cy, gem_r)

    text = 'GPMON'
    font = fit_font(text, 620, 230)
    box = font.getbbox(text)
    tx = 60
    ty = (h - (box[3] - box[1])) // 2 - box[1]
    layer = Image.new('RGBA', (w, h), T)
    d = ImageDraw.Draw(layer)
    d.text((tx, ty), text, font=font, fill=GOLD, stroke_width=10,
           stroke_fill=NAVY)
    d.text((tx, ty), text, font=font, fill=GOLD, stroke_width=2,
           stroke_fill=GOLD_LIGHT)
    im.alpha_composite(layer)
    return im


def app_icon():
    s = 1024
    im = Image.new('RGBA', (s, s), T)
    d = ImageDraw.Draw(im)
    top, bot = (7, 16, 34), (10, 38, 78)
    for y in range(s):
        d.line([(0, y), (s, y)],
               fill=mix(top, bot, y / (s - 1)))
    d.rounded_rectangle([0, 0, s - 1, s - 1], radius=190,
                        outline=rgba('#123a6e'), width=8)
    gem_cy = int(s * 0.40)
    gem_r = int(s * 0.25)
    glow(im, s // 2, gem_cy, int(s * 0.40), '#1e8cff', strength=90, blur=28)
    energy_ring(im, s // 2, gem_cy, gem_r * 1.04)
    gem(im, s // 2, gem_cy, gem_r)
    text = 'GPMON'
    font = fit_font(text, int(s * 0.62), 180)
    box = font.getbbox(text)
    tx = (s - (box[2] - box[0])) // 2
    ty = int(s * 0.71) - (box[3] - box[1]) // 2 - box[1]
    d.text((tx, ty), text, font=font, fill=GOLD,
           stroke_width=8, stroke_fill=NAVY)
    d.text((tx, ty), text, font=font, fill=GOLD,
           stroke_width=2, stroke_fill=GOLD_LIGHT)
    return im


def foreground_icon():
    """Emblema (gema + GPMON) dentro da zona segura de 66dp do ícone."""
    s = 1024
    im = Image.new('RGBA', (s, s), T)
    gem_cy = int(s * 0.43)
    gem_r = int(s * 0.155)
    glow(im, s // 2, gem_cy, int(s * 0.22), '#1e8cff', strength=70, blur=18)
    energy_ring(im, s // 2, gem_cy, gem_r * 1.06)
    gem(im, s // 2, gem_cy, gem_r)
    text = 'GPMON'
    font = fit_font(text, int(s * 0.40), 130)
    box = font.getbbox(text)
    tx = (s - (box[2] - box[0])) // 2
    ty = int(s * 0.655) - (box[3] - box[1]) // 2 - box[1]
    layer = Image.new('RGBA', (s, s), T)
    d = ImageDraw.Draw(layer)
    d.text((tx, ty), text, font=font, fill=GOLD,
           stroke_width=7, stroke_fill=NAVY)
    d.text((tx, ty), text, font=font, fill=GOLD,
           stroke_width=2, stroke_fill=GOLD_LIGHT)
    im.alpha_composite(layer)
    return im


def monochrome():
    s = 432
    im = Image.new('RGBA', (s, s), T)
    gem(im, s // 2, s // 2, int(s * 0.26), main='#ffffff', light='#ffffff',
        dark='#ffffff', star='#ffffff')
    return im


def ball_icon(main, light):
    """Esfera de captura: gema/cápsula diagonal, sem botão central."""
    im = Image.new('RGBA', (16, 16), T)
    d = ImageDraw.Draw(im)
    d.polygon([(8, 0), (15, 6), (11, 15), (5, 15), (1, 6)],
              fill=rgba(NAVY), outline=rgba(NAVY))
    d.polygon([(8, 2), (13, 6), (10, 13), (6, 13), (3, 6)],
              fill=rgba(main))
    d.polygon([(8, 2), (13, 6), (8, 8), (3, 6)], fill=rgba(light, 220))
    d.line([(5, 12), (11, 6)], fill=rgba(light, 180))
    d.polygon([(8, 4), (9, 7), (12, 8), (9, 9), (8, 12), (7, 9),
               (4, 8), (7, 7)], fill=(255, 255, 255, 235))
    return im


def save_splash(logo):
    sizes = {'mdpi': 1.0, 'hdpi': 1.5, 'xhdpi': 2.0,
             'xxhdpi': 3.0, 'xxxhdpi': 4.0}
    for name, scale in sizes.items():
        d = os.path.join(RES, 'drawable-' + name)
        os.makedirs(d, exist_ok=True)
        w = round(200 * scale)
        h = max(1, round(logo.height * w / logo.width))
        logo.resize((w, h), Image.LANCZOS).save(
            os.path.join(d, 'splash_logo.png'))


def save_android_icons(icon, fg, mono):
    sizes = {'mdpi': 1.0, 'hdpi': 1.5, 'xhdpi': 2.0,
             'xxhdpi': 3.0, 'xxxhdpi': 4.0}
    for name, scale in sizes.items():
        d = os.path.join(RES, 'mipmap-' + name)
        os.makedirs(d, exist_ok=True)
        n = round(48 * scale)
        icon.resize((n, n), Image.LANCZOS).save(
            os.path.join(d, 'ic_launcher.png'))
        fg.resize((round(n * 9 / 4), round(n * 9 / 4)), Image.LANCZOS).save(
            os.path.join(d, 'ic_launcher_foreground.png'))
        mono.resize((round(108 * scale), round(108 * scale)), Image.LANCZOS).save(
            os.path.join(d, 'ic_launcher_monochrome.png'))


def save_store(icon, logo):
    os.makedirs(STORE, exist_ok=True)
    icon.resize((512, 512), Image.LANCZOS).save(os.path.join(STORE, 'icon_512.png'))
    im = Image.new('RGBA', (1024, 500), T)
    d = ImageDraw.Draw(im)
    for y in range(500):
        d.line([(0, y), (1023, y)], fill=mix((5, 9, 20), (10, 30, 62),
                                              y / 499))
    for x in range(-100, 1124, 64):
        d.line([(x, 500), (x + 180, 0)], fill=rgba('#0d2a52'))
    glow(im, 820, 250, 190, '#1e8cff', strength=70, blur=22)
    lw = 560
    lim = logo.resize((lw, round(logo.height * lw / logo.width)), Image.LANCZOS)
    im.alpha_composite(lim, (40, (500 - lim.height) // 2))
    gem(im, 830, 250, 130)
    im.save(os.path.join(STORE, 'feature_1024x500.png'))


def main():
    os.makedirs(BRAND, exist_ok=True)
    logo = wordmark()
    logo.save(os.path.join(IMAGES, 'logo.png'))
    logo.save(os.path.join(BRAND, 'gpmon1.png'))

    icon = app_icon()
    icon.save(os.path.join(BRAND, 'icon.png'))
    save_android_icons(icon, foreground_icon(), monochrome())
    save_splash(logo)
    save_store(icon, logo)

    palette = {
        'ball': ('#2ec6ff', '#b9f6ff'),
        'ball_great': ('#3b6bff', '#b9c8ff'),
        'ball_ultra': ('#f5c430', '#fff0a8'),
        'ball_master': ('#a65cff', '#e6ccff'),
    }
    for item, (main_color, light_color) in palette.items():
        ball_icon(main_color, light_color).save(
            os.path.join(ITEMS, item + '.png'))

    legacy = os.path.join(BRAND, 'gpmon.png')
    if os.path.exists(legacy):
        os.remove(legacy)

    print('Marca GPMON gerada (logo, ícone, splash, loja e esferas).')


if __name__ == '__main__':
    main()
