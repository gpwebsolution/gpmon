#!/usr/bin/env python3
"""Gera evidências antes/depois e galeria da Fase C (UI, itens e efeitos).

Compara os assets/goldens da Fase B (commit 78fef39) com os atuais e grava:
  * docs/evidencia/fase_c_itens_antes_depois.png
  * docs/evidencia/fase_c_pokebolas_antes_depois.png
  * docs/evidencia/fase_c_titulo_antes_depois.png
  * docs/evidencia/fase_c_hud_antes_depois.png
  * docs/evidencia/fase_c_time_antes_depois.png
  * docs/galeria/fase_c_ui.png

Uso:
    python3 tools/render_phase_c_evidence.py
"""
from __future__ import annotations

import io
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
BASE = "78fef39"
EVIDENCIA = ROOT / "docs" / "evidencia"
GALERIA = ROOT / "docs" / "galeria"
FONT = ROOT / "assets" / "fonts" / "PixelifySans-Bold.ttf"
BG = (20, 24, 32, 255)
PANEL = (28, 34, 46, 255)
INK = (232, 236, 224, 255)
DIM = (150, 162, 176, 255)


def font(size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(FONT), size)


def load(rel: str) -> Image.Image:
    return Image.open(ROOT / rel).convert("RGBA")


def load_base(rel: str) -> Image.Image:
    raw = subprocess.check_output(
        ["git", "show", f"{BASE}:{rel}"], cwd=ROOT
    )
    return Image.open(io.BytesIO(raw)).convert("RGBA")


def scale(im: Image.Image, factor: int) -> Image.Image:
    return im.resize((im.width * factor, im.height * factor), Image.NEAREST)


def paste_panel(sheet: Image.Image, im: Image.Image, x: int, y: int,
                w: int, h: int, label: str, factor: int,
                sub: str = "") -> None:
    d = ImageDraw.Draw(sheet)
    d.rectangle([x, y, x + w - 1, y + h - 1], fill=PANEL)
    d.text((x + 8, y + 6), label, font=font(13), fill=INK)
    if sub:
        d.text((x + 8, y + 22), sub, font=font(10), fill=DIM)
    big = scale(im, factor)
    ox = x + (w - big.width) // 2
    oy = y + 40 + (h - 40 - big.height) // 2
    sheet.alpha_composite(big, (ox, oy))


def items_evidence() -> None:
    rows = [
        "ball", "ball_great", "ball_ultra", "ball_master",
        "potion", "superpotion", "hyperpotion", "fullrestore",
        "maxpotion", "repel", "fire_stone", "water_stone",
        "leaf_stone", "thunder_stone",
    ]
    factor = 4
    cell = 16 * factor
    row_h = cell + 18
    width = 460
    sheet = Image.new("RGBA", (width, 44 + len(rows) * row_h + 10), BG)
    d = ImageDraw.Draw(sheet)
    d.text((10, 8), "ITENS — ANTES (Fase B)  x  DEPOIS (Fase C)", font=font(15), fill=INK)
    d.text((155, 32), "ANTES", font=font(11), fill=DIM)
    d.text((305, 32), "DEPOIS", font=font(11), fill=DIM)
    for i, item in enumerate(rows):
        rel = f"assets/images/items/{item}.png"
        y = 46 + i * row_h
        d.text((10, y + 22), item, font=font(12), fill=INK)
        for x, im in ((155, load_base(rel)), (305, load(rel))):
            d.rectangle([x, y, x + cell, y + cell], fill=PANEL)
            sheet.alpha_composite(scale(im, factor), (x, y))
        d.line([10, y + cell + 4, width - 10, y + cell + 4], fill=(38, 46, 60, 255))
    EVIDENCIA.mkdir(parents=True, exist_ok=True)
    sheet.save(EVIDENCIA / "fase_c_itens_antes_depois.png")


def balls_evidence() -> None:
    kinds = ["great", "ultra", "master", "ember", "leaf", "drop", "gale", "volt"]
    new_only = ["poke", "safari"]
    factor = 4
    icon = 16 * factor
    sprite = 8 * 8
    row_h = 70
    width = 620
    rows = kinds + new_only
    sheet = Image.new("RGBA", (width, 48 + len(rows) * row_h + 10), BG)
    d = ImageDraw.Draw(sheet)
    d.text((10, 8), "POKÉ BOLAS E ESFERAS — ANTES (Fase B) x DEPOIS (Fase C)",
           font=font(15), fill=INK)
    for x, label in ((118, "ÍCONE ANTES"), (238, "ÍCONE DEPOIS"),
                     (372, "SPRITE ANTES"), (500, "SPRITE DEPOIS")):
        d.text((x, 32), label, font=font(10), fill=DIM)
    for i, kind in enumerate(rows):
        y = 50 + i * row_h
        d.text((10, y + 24), kind.upper(), font=font(12), fill=INK)
        has_old = kind in kinds
        cells = [
            (118, load_base(f"assets/images/fx/sphere_{kind}_icon.png") if has_old else None, factor),
            (238, load(f"assets/images/fx/sphere_{kind}_icon.png"), factor),
            (372, load_base(f"assets/images/fx/sphere_{kind}.png").crop((0, 0, 8, 8)) if has_old else None, 8),
            (500, load(f"assets/images/fx/sphere_{kind}.png").crop((0, 0, 8, 8)), 8),
        ]
        for x, im, f in cells:
            if im is not None:
                sheet.alpha_composite(scale(im, f), (x, y))
        d.line([10, y + row_h - 4, width - 10, y + row_h - 4],
               fill=(38, 46, 60, 255))
    sheet.save(EVIDENCIA / "fase_c_pokebolas_antes_depois.png")


def title_evidence() -> None:
    panels = [
        ("Fundo do título ANTES", load_base("assets/images/title_bg.png")),
        ("Fundo do título DEPOIS", load("assets/images/title_bg.png")),
        ("Tela-título ANTES (golden)", load_base("test/goldens/title_screen.png")),
        ("Tela-título DEPOIS (golden)", load("test/goldens/title_screen.png")),
        ("Título Gen 1 — COR", load("test/goldens/ui_c_title_cor.png")),
        ("Título Gen 1 — VERDE", load("test/goldens/ui_c_title_verde.png")),
    ]
    cols = 3
    pw, ph = 340, 350
    sheet = Image.new("RGBA", (cols * pw, 2 * ph), BG)
    for i, (label, im) in enumerate(panels):
        paste_panel(sheet, im, (i % cols) * pw, (i // cols) * ph,
                    pw, ph, label, 2)
    sheet.save(EVIDENCIA / "fase_c_titulo_antes_depois.png")


def ui_evidence() -> None:
    # HUD: golden legado antes/depois + HUD bonito em COR e VERDE (Gen 1).
    hud_panels = [
        ("HUD ANTES (golden Fase B)", load_base("test/goldens/hud.png")),
        ("HUD DEPOIS (golden)", load("test/goldens/hud.png")),
        ("HUD Gen 1 — COR", load("test/goldens/ui_c_hud_cor.png")),
        ("HUD Gen 1 — VERDE", load("test/goldens/ui_c_hud_verde.png")),
    ]
    pw, ph = 340, 350
    sheet = Image.new("RGBA", (2 * pw, 2 * ph), BG)
    for i, (label, im) in enumerate(hud_panels):
        paste_panel(sheet, im, (i % 2) * pw, (i // 2) * ph, pw, ph, label, 2)
    sheet.save(EVIDENCIA / "fase_c_hud_antes_depois.png")

    team_panels = [
        ("TIME ANTES (golden Fase B)", load_base("test/goldens/party.png")),
        ("TIME DEPOIS (golden)", load("test/goldens/party.png")),
        ("TIME Gen 1 — COR", load("test/goldens/ui_c_party_cor.png")),
        ("TIME Gen 1 — VERDE", load("test/goldens/ui_c_party_verde.png")),
        ("RESUMO Gen 1 — COR", load("test/goldens/ui_c_summary_cor.png")),
        ("RESUMO Gen 1 — VERDE", load("test/goldens/ui_c_summary_verde.png")),
    ]
    sheet = Image.new("RGBA", (3 * pw, 2 * ph), BG)
    for i, (label, im) in enumerate(team_panels):
        paste_panel(sheet, im, (i % 3) * pw, (i // 3) * ph, pw, ph, label, 2)
    sheet.save(EVIDENCIA / "fase_c_time_antes_depois.png")

    gallery_items = [
        ("Título — COR", "ui_c_title_cor"),
        ("Título — VERDE", "ui_c_title_verde"),
        ("HUD — COR", "ui_c_hud_cor"),
        ("HUD — VERDE", "ui_c_hud_verde"),
        ("Time — COR", "ui_c_party_cor"),
        ("Time — VERDE", "ui_c_party_verde"),
        ("Resumo — COR", "ui_c_summary_cor"),
        ("Resumo — VERDE", "ui_c_summary_verde"),
        ("Fase 5: Título Vermelho — COR", "phase5/title_red_cor"),
        ("Fase 5: Título Azul — COR", "phase5/title_blue_cor"),
        ("Fase 5: Slots Vermelho — COR", "phase5/slots_red_cor"),
        ("Fase 5: Slots Azul — COR", "phase5/slots_blue_cor"),
        ("Fase 5: Ficha do Treinador — COR", "phase5/trainer_card_cor"),
        ("Fase 5: Troca — COR", "phase5/trade_cor"),
        ("Fase 5: Mapa-múndi — COR", "phase5/town_map_cor"),
        ("Fase 5: Intro — COR", "phase5/intro_cor"),
        ("Fase 5: Créditos — COR", "phase5/ending_cor"),
    ]
    GALERIA.mkdir(parents=True, exist_ok=True)
    cols = 4
    rows = (len(gallery_items) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * pw, rows * ph), BG)
    for i, (label, name) in enumerate(gallery_items):
        paste_panel(sheet, load(f"test/goldens/{name}.png"),
                    (i % cols) * pw, (i // cols) * ph, pw, ph, label, 2)
    sheet.save(GALERIA / "fase_c_ui.png")


def main() -> None:
    items_evidence()
    balls_evidence()
    title_evidence()
    ui_evidence()
    print("evidências e galeria da Fase C geradas")


if __name__ == "__main__":
    main()
