#!/usr/bin/env python3
"""Gera evidências da Fase 5 V4 (jogador, NPCs e telas nativas SGB).

Saídas:
  * docs/evidencia/jogador.png
  * docs/evidencia/fase5_npcs.png
  * docs/evidencia/fase5_telas.png

Uso:
    python3 tools/render_phase5_evidence.py
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
EVIDENCIA = ROOT / "docs" / "evidencia"
FONT = ROOT / "assets" / "fonts" / "PixelifySans-Bold.ttf"
BG = (20, 24, 32, 255)
PANEL = (28, 34, 46, 255)
INK = (232, 236, 224, 255)
DIM = (150, 162, 176, 255)
LINE = (38, 46, 60, 255)

# Tons DMG gerados por tools/import_assets.py: lightest, light, dark, darkest.
DMG = {
    (155, 188, 15): 0,
    (139, 172, 15): 1,
    (48, 98, 48): 2,
    (15, 56, 15): 3,
}
# PAL_REDMON (SuperPalettes / sgb_palettes.asm).
PAL_REDMON = ((255, 239, 255), (255, 165, 90), (214, 82, 49), (24, 16, 16))
# Tons fixos dos sprites de NPC (SPRITE_COLORS de tools/import_assets.py).
NPC_COLORS = ((24, 24, 24), (136, 80, 48), (248, 216, 168))


def font(size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(FONT), size)


def load(rel: str) -> Image.Image:
    return Image.open(ROOT / rel).convert("RGBA")


def recolor(im: Image.Image, palette: tuple[tuple[int, int, int], ...]) -> Image.Image:
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    src = im.load()
    dst = out.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = src[x, y]
            if a == 0:
                continue
            tone = DMG.get((r, g, b))
            if tone is None:
                lum = 0.299 * r + 0.587 * g + 0.114 * b
                tone = min(
                    range(4),
                    key=lambda i: abs(
                        0.299 * DMG_INV[i][0]
                        + 0.587 * DMG_INV[i][1]
                        + 0.114 * DMG_INV[i][2]
                        - lum
                    ),
                )
            pr, pg, pb = palette[tone]
            dst[x, y] = (pr, pg, pb, 255)
    return out


DMG_INV = (
    (155, 188, 15),
    (139, 172, 15),
    (48, 98, 48),
    (15, 56, 15),
)


def scale(im: Image.Image, factor: int) -> Image.Image:
    return im.resize((im.width * factor, im.height * factor), Image.NEAREST)


def label(d: ImageDraw.ImageDraw, xy: tuple[int, int], text: str,
          size: int = 12, color: tuple[int, int, int, int] = INK) -> None:
    d.text(xy, text, font=font(size), fill=color)


def panel(d: ImageDraw.ImageDraw, box: tuple[int, int, int, int]) -> None:
    d.rectangle(box, fill=PANEL, outline=LINE)


def player_evidence() -> None:
    sheet = Image.new("RGBA", (900, 830), BG)
    d = ImageDraw.Draw(sheet)
    label(d, (12, 8), "JOGADOR — DMG original x COR (PAL_REDMON)", 16)
    label(d, (12, 28), "PAL_REDMON: #FFEFFF  #FFA55A  #D65231  #181010", 11, DIM)
    for i, color in enumerate(PAL_REDMON):
        d.rectangle([560 + i * 76, 8, 620 + i * 76, 22], fill=(*color, 255),
                    outline=LINE)

    rows = [
        ("A PÉ", "assets/images/overworld/red_walk.png"),
        ("BICICLETA", "assets/images/overworld/red_bike.png"),
        ("SURF", "assets/images/overworld/red_surf.png"),
    ]
    for i, (name, rel) in enumerate(rows):
        y = 58 + i * 226
        im = load(rel)
        label(d, (12, y + 4), name, 12)
        label(d, (112, y + 4), "DMG", 10, DIM)
        label(d, (422, y + 4), "COR", 10, DIM)
        panel(d, (110, y + 22, 110 + im.width * 2 + 8, y + 22 + im.height * 2 + 8))
        sheet.alpha_composite(scale(im, 2), (114, y + 26))
        cor = recolor(im, PAL_REDMON)
        panel(d, (420, y + 22, 420 + im.width * 2 + 8, y + 22 + im.height * 2 + 8))
        sheet.alpha_composite(scale(cor, 2), (424, y + 26))

    label(d, (700, 58), "RETRATOS (COR)", 11)
    for name, factor, y in (
        ("player_red.png", 2, 82),
        ("player_redb.png", 2, 290),
    ):
        im = load(f"assets/images/overworld/{name}")
        cor = recolor(im, PAL_REDMON)
        panel(d, (696, y - 4, 704 + im.width * factor, y + im.height * factor + 4))
        sheet.alpha_composite(scale(cor, factor), (700, y))
        label(d, (700, y + im.height * factor + 4), name.replace(".png", ""), 9, DIM)

    y = 746
    label(d, (12, y), "PESCA (frente/costas/lado)", 11)
    fish_names = ["red_fish_front.png", "red_fish_back.png", "red_fish_side.png"]
    stripe = Image.new("RGBA", (48, 8), (0, 0, 0, 0))
    for i, name in enumerate(fish_names):
        stripe.alpha_composite(load(f"assets/images/overworld/{name}"), (i * 16, 0))
    label(d, (112, y + 16), "DMG", 9, DIM)
    label(d, (300, y + 16), "COR", 9, DIM)
    panel(d, (110, y + 32, 110 + 48 * 3 + 6, y + 32 + 8 * 3 + 6))
    sheet.alpha_composite(scale(stripe, 3), (113, y + 35))
    panel(d, (296, y + 32, 296 + 48 * 3 + 6, y + 32 + 8 * 3 + 6))
    sheet.alpha_composite(scale(recolor(stripe, PAL_REDMON), 3), (299, y + 35))

    EVIDENCIA.mkdir(parents=True, exist_ok=True)
    sheet.save(EVIDENCIA / "jogador.png")

def npc_evidence() -> None:
    names = [
        "oak", "girl", "blue", "nurse", "mom", "clerk", "cooltrainer_m",
        "beauty", "biker", "fisher", "rocket", "swimmer",
    ]
    sheet = Image.new("RGBA", (900, 540), BG)
    d = ImageDraw.Draw(sheet)
    label(d, (12, 8), "NPCs — 67 sprites do Red já coloridos pelo gerador", 16)
    label(d, (12, 28),
          "Tons fixos: #181818  #885030  #F8D8A8 (SPRITE_COLORS; Red não varia por instância)",
          10, DIM)
    for i, color in enumerate(NPC_COLORS):
        d.rectangle([690 + i * 62, 8, 742 + i * 62, 22], fill=(*color, 255),
                    outline=LINE)
    cols = 4
    cw, ch = 216, 150
    for i, name in enumerate(names):
        x = 12 + (i % cols) * cw
        y = 58 + (i // cols) * ch
        panel(d, (x, y, x + cw - 12, y + ch - 12))
        im = load(f"assets/images/chars/gen1/{name}.png")
        frame = im.crop((0, 0, 16, 16))
        sheet.alpha_composite(scale(frame, 6), (x + 12, y + 16))
        frame2 = im.crop((16, 0, 32, 16))
        sheet.alpha_composite(scale(frame2, 6), (x + 118, y + 16))
        label(d, (x + 10, y + ch - 36), name, 11)
    sheet.save(EVIDENCIA / "fase5_npcs.png")


def screens_evidence() -> None:
    items = [
        ("Título Vermelho — COR", "title_red_cor.png"),
        ("Título Azul — COR", "title_blue_cor.png"),
        ("Slots Vermelho — COR", "slots_red_cor.png"),
        ("Slots Azul — COR", "slots_blue_cor.png"),
        ("Ficha do Treinador — COR", "trainer_card_cor.png"),
        ("Troca — COR", "trade_cor.png"),
        ("Mapa-múndi — COR", "town_map_cor.png"),
        ("Intro — COR", "intro_cor.png"),
        ("Créditos — COR", "ending_cor.png"),
    ]
    w, h = 312, 306
    cols = 3
    rows = (len(items) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * w, rows * h + 8), BG)
    d = ImageDraw.Draw(sheet)
    for i, (name, file) in enumerate(items):
        x = (i % cols) * w
        y = 6 + (i // cols) * h
        panel(d, (x + 4, y, x + w - 4, y + h - 8))
        label(d, (x + 10, y + 6), name, 12)
        im = load(f"test/goldens/phase5/{file}")
        big = scale(im, 2)
        sheet.alpha_composite(big, (x + (w - big.width) // 2, y + 26))
    sheet.save(EVIDENCIA / "fase5_telas.png")


def main() -> None:
    player_evidence()
    npc_evidence()
    screens_evidence()
    print("evidências da Fase 5 geradas")


if __name__ == "__main__":
    main()
