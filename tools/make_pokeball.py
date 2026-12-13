#!/usr/bin/env python3
"""Gera a Pokébola da splash (Flutter e Android) no estilo do Pokémon Red.

A arte é desenhada em uma grade 32×32 com vizinho-mais-próximo, mantendo o
aspecto pixelado do Red: metade superior vermelha, inferior branca, contorno e
faixa pretos e botão branco central.

Saídas:
  - assets/images/pokeball.png (512×512)
  - android/app/src/main/res/drawable-{m,h,x,xx,xxx}xhdpi/splash_logo.png

Uso:
    python3 tools/make_pokeball.py
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

try:
    from PIL import Image
except ImportError:  # pragma: no cover - ambiente sem Pillow
    print("Pillow é necessário: pip install pillow", file=sys.stderr)
    raise SystemExit(1)

ROOT = Path(__file__).resolve().parent.parent

GRID = 32
OUTLINE = (30, 28, 30, 255)
RED = (226, 58, 44, 255)
RED_HI = (255, 146, 128, 255)
WHITE = (246, 246, 246, 255)
WHITE_SH = (206, 207, 211, 255)

# Largura de cada splash_logo.png (o teste valida apenas a largura).
DENSITIES = {
    "mdpi": 200,
    "hdpi": 300,
    "xhdpi": 400,
    "xxhdpi": 600,
    "xxxhdpi": 800,
}


def draw_ball() -> Image.Image:
    img = Image.new("RGBA", (GRID, GRID), (0, 0, 0, 0))
    px = img.load()
    c = GRID / 2
    radius = GRID * 0.475
    ring = max(1.0, GRID * 0.075)
    band = max(1.0, GRID * 0.075)
    button_out = GRID * 0.17
    button_in = GRID * 0.10

    for y in range(GRID):
        for x in range(GRID):
            dx, dy = x + 0.5 - c, y + 0.5 - c
            d = math.hypot(dx, dy)
            if d > radius:
                continue
            if d > radius - ring:
                px[x, y] = OUTLINE
            elif d <= button_out:
                px[x, y] = WHITE if d <= button_in else OUTLINE
            elif abs(dy) <= band / 2:
                px[x, y] = OUTLINE
            else:
                px[x, y] = RED if dy < 0 else WHITE

    # Brilho no canto superior esquerdo da metade vermelha.
    hx, hy = c - GRID * 0.26, c - GRID * 0.33
    hr = GRID * 0.14
    # Sombra sutil no canto inferior direito da metade branca.
    sx, sy = c + GRID * 0.22, c + GRID * 0.26
    sr = GRID * 0.12
    for y in range(GRID):
        for x in range(GRID):
            if px[x, y] == RED and math.hypot(x + 0.5 - hx, y + 0.5 - hy) <= hr:
                px[x, y] = RED_HI
            elif (
                px[x, y] == WHITE
                and math.hypot(x + 0.5 - sx, y + 0.5 - sy) <= sr
            ):
                px[x, y] = WHITE_SH
    return img


def pixel_scaled(base: Image.Image, size: int) -> Image.Image:
    """Amplia por fator inteiro e centraliza, sem borrar pixels."""
    factor = max(1, size // base.width)
    scaled = base.resize(
        (base.width * factor, base.height * factor), Image.NEAREST
    )
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    canvas.alpha_composite(
        scaled,
        ((size - scaled.width) // 2, (size - scaled.height) // 2),
    )
    return canvas


def main() -> int:
    base = draw_ball()
    dest = ROOT / "assets/images/pokeball.png"
    dest.parent.mkdir(parents=True, exist_ok=True)
    pixel_scaled(base, 512).save(dest)
    print(f"escrito {dest.relative_to(ROOT)}")

    for density, width in DENSITIES.items():
        out = ROOT / f"android/app/src/main/res/drawable-{density}/splash_logo.png"
        out.parent.mkdir(parents=True, exist_ok=True)
        pixel_scaled(base, width).save(out)
        print(f"escrito {out.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
