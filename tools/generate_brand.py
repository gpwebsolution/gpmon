#!/usr/bin/env python3
"""Gera os assets de marca do GPMON a partir de assets/brand/gpmon.png.

A logo oficial é a arte fornecida em `assets/brand/gpmon.png` (GPMON com letras
amarelas, contorno azul, esfera vermelha/branca e energia azul). O script só
redimensiona com LANCZOS, preserva a proporção e nunca apaga a fonte.

Uso: python3 tools/generate_brand.py
"""
import os

from PIL import Image, ImageDraw, ImageFont

BASE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(BASE, '..'))
IMAGES = os.path.join(ROOT, 'assets', 'images')
BRAND = os.path.join(ROOT, 'assets', 'brand')
STORE = os.path.join(ROOT, 'assets', 'store')
RES = os.path.join(ROOT, 'android', 'app', 'src', 'main', 'res')
WINDOWS = os.path.join(ROOT, 'windows', 'runner', 'resources')
SRC = os.path.join(BRAND, 'gpmon.png')
FONT_BOLD = os.path.join(ROOT, 'assets', 'fonts', 'PixelifySans-Bold.ttf')

T = (0, 0, 0, 0)
NAVY = (10, 23, 48, 255)
GOLD = (255, 210, 63, 255)


def load_logo():
    if not os.path.exists(SRC):
        raise SystemExit(f'Logo oficial ausente: {SRC}')
    logo = Image.open(SRC).convert('RGBA')
    if logo.getchannel('A').getextrema()[0] > 0:
        # Fundo opaco: remove apenas o externo claro (sem tocar no miolo).
        rgba = logo.load()
        w, h = logo.size
        for y in range(h):
            for x in range(w):
                r, g, b, a = rgba[x, y]
                if a and r > 235 and g > 235 and b > 235:
                    rgba[x, y] = (r, g, b, 0)
        logo = logo.crop(logo.getbbox() or (0, 0, w, h))
    return logo


def fit(im, max_w, max_h):
    scale = min(max_w / im.width, max_h / im.height)
    size = (max(1, round(im.width * scale)), max(1, round(im.height * scale)))
    return im.resize(size, Image.LANCZOS)


def opaque_bbox(im, threshold=200):
    mask = im.getchannel('A').point(lambda a: 255 if a > threshold else 0)
    return mask.getbbox() or (0, 0, im.width, im.height)


def wordmark(logo):
    return fit(logo, 1024, 1024)


def square_icon(logo, size=1024):
    im = Image.new('RGBA', (size, size), NAVY)
    d = ImageDraw.Draw(im)
    top, bot = (7, 16, 34), (10, 38, 78)
    for y in range(size):
        t = y / (size - 1)
        d.line([(0, y), (size, y)],
               fill=tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3))
               + (255,))
    art = fit(logo, round(size * 0.84), round(size * 0.84))
    im.alpha_composite(art, ((size - art.width) // 2,
                             (size - art.height) // 2))
    return im


def foreground(logo, size=1024):
    im = Image.new('RGBA', (size, size), T)
    bx0, by0, bx1, by1 = opaque_bbox(logo)
    bw, bh = bx1 - bx0, by1 - by0
    safe_diag = 2 * (size * 33 / 108) * 1.08
    diag = (bw ** 2 + bh ** 2) ** 0.5
    scale = safe_diag / diag if diag else 1
    art = logo.resize((max(1, round(logo.width * scale)),
                       max(1, round(logo.height * scale))), Image.LANCZOS)
    cx = (bx0 + bx1) / 2 * scale
    cy = (by0 + by1) / 2 * scale
    im.alpha_composite(art, (round(size / 2 - cx), round(size / 2 - cy)))
    return im


def monochrome(size=432):
    im = Image.new('RGBA', (size, size), T)
    d = ImageDraw.Draw(im)
    text = 'GPMON'
    font_size = int(size * 0.34)
    font = ImageFont.truetype(FONT_BOLD, font_size)
    while font.getbbox(text)[2] > size * 0.62 and font_size > 8:
        font_size -= 2
        font = ImageFont.truetype(FONT_BOLD, font_size)
    box = font.getbbox(text)
    tx = (size - (box[2] - box[0])) // 2
    ty = (size - (box[3] - box[1])) // 2 - box[1]
    d.text((tx, ty), text, font=font, fill=(255, 255, 255, 255))
    return im


def save_splash(logo):
    sizes = {'mdpi': 1.0, 'hdpi': 1.5, 'xhdpi': 2.0,
             'xxhdpi': 3.0, 'xxxhdpi': 4.0}
    for name, scale in sizes.items():
        d = os.path.join(RES, 'drawable-' + name)
        os.makedirs(d, exist_ok=True)
        w = round(200 * scale)
        fit(logo, w, w * 4).save(os.path.join(d, 'splash_logo.png'))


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
    icon.resize((512, 512), Image.LANCZOS).save(
        os.path.join(STORE, 'icon_512.png'))
    im = Image.new('RGBA', (1024, 500), T)
    d = ImageDraw.Draw(im)
    for y in range(500):
        t = y / 499
        d.line([(0, y), (1023, y)],
               fill=tuple(int((5, 9, 20)[i] + ((10, 30, 62)[i] - (5, 9, 20)[i]) * t)
                          for i in range(3)) + (255,))
    for x in range(-100, 1124, 64):
        d.line([(x, 500), (x + 180, 0)], fill=(13, 42, 82, 255))
    art = fit(logo, 760, 420)
    im.alpha_composite(art, ((1024 - art.width) // 2,
                             (500 - art.height) // 2))
    im.save(os.path.join(STORE, 'feature_1024x500.png'))


def save_windows(icon):
    os.makedirs(WINDOWS, exist_ok=True)
    icon.resize((256, 256), Image.LANCZOS).save(
        os.path.join(WINDOWS, 'app_icon.ico'), format='ICO',
        sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64),
               (128, 128), (256, 256)])


def main():
    os.makedirs(BRAND, exist_ok=True)
    logo = load_logo()
    wordmark(logo).save(os.path.join(IMAGES, 'logo.png'))

    icon = square_icon(logo)
    icon.save(os.path.join(BRAND, 'icon.png'))
    save_android_icons(icon, foreground(logo), monochrome())
    save_splash(logo)
    save_store(icon, logo)
    save_windows(icon)
    print('Marca GPMON gerada a partir de assets/brand/gpmon.png.')


if __name__ == '__main__':
    main()
