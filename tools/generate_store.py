#!/usr/bin/env python3
"""Gera capturas de tela para a loja a partir dos goldens do jogo.

Os goldens ficam em `test/goldens/` (renders reais do jogo). Aqui eles são
ampliados com vizinho mais próximo para preservar o pixel art e emoldurados em
um fundo 1080×1920.
"""
import os

from PIL import Image, ImageDraw, ImageFilter

BASE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(BASE, '..'))
GOLDENS = os.path.join(ROOT, 'test', 'goldens')
OUT = os.path.join(ROOT, 'assets', 'store', 'screenshots')
T = (0, 0, 0, 0)


def background(w=1080, h=1920):
    im = Image.new('RGBA', (w, h), T)
    d = ImageDraw.Draw(im)
    top, bot = (5, 9, 20), (12, 38, 78)
    for y in range(h):
        t = y / (h - 1)
        d.line([(0, y), (w, y)],
               fill=tuple(int(top[i] + (bot[i] - top[i]) * t)
                          for i in range(3)) + (255,))
    for x in range(-200, w + 200, 96):
        d.line([(x, h), (x + 260, 0)], fill=(16, 52, 96, 90))
    return im


def frame(screen, canvas_w=1080, canvas_h=1920, width=1000):
    im = background(canvas_w, canvas_h)
    ratio = screen.width / screen.height
    w = width
    h = round(w / ratio)
    if h > 1600:
        h = 1600
        w = round(h * ratio)
    shot = screen.resize((w, h), Image.NEAREST)

    pad = 18
    box = Image.new('RGBA', (w + pad * 2, h + pad * 2), T)
    bd = ImageDraw.Draw(box)
    bd.rounded_rectangle([0, 0, box.width - 1, box.height - 1], radius=26,
                         fill=(6, 16, 34, 255), outline=(40, 150, 255, 220),
                         width=4)
    box.alpha_composite(shot, (pad, pad))

    shadow = Image.new('RGBA', im.size, T)
    ImageDraw.Draw(shadow).rounded_rectangle(
        [40, 40, im.width - 40, im.height - 40], radius=40,
        fill=(20, 120, 255, 70))
    im.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(40)))
    im.alpha_composite(box, ((canvas_w - box.width) // 2,
                             (canvas_h - box.height) // 2))
    return im.convert('RGB')


def main():
    os.makedirs(OUT, exist_ok=True)
    items = [
        ('01_titulo.png', 'title_screen.png'),
        ('02_mapa.png', os.path.join('maps', 'route1.png')),
        ('03_batalha.png', os.path.join('battle', '540_780.png')),
        ('04_ginasio.png', os.path.join('maps', 'gym.png')),
    ]
    for name, rel in items:
        src = Image.open(os.path.join(GOLDENS, rel)).convert('RGBA')
        frame(src).save(os.path.join(OUT, name), quality=95)
        print('captura', name)
    print('Capturas de loja em', os.path.abspath(OUT))


if __name__ == '__main__':
    main()
