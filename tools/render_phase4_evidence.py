#!/usr/bin/env python3
"""Gera evidências antes/depois e galeria da Fase 4 V4 (batalha clássica).

Compara os goldens da Fase 3 (`83e62b9`) com os goldens V4 em COR e VERDE e
grava:
  * docs/evidencia/fase4_batalha_antes_depois.png
  * docs/evidencia/fase4_ui_antes_depois.png
  * docs/galeria/fase4_batalha.png

Uso:
    python3 tools/render_phase4_evidence.py
"""
from __future__ import annotations

import io
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
BASE = "83e62b9"
EVIDENCIA = ROOT / "docs" / "evidencia"
GALERIA = ROOT / "docs" / "galeria"
FONT = ROOT / "assets" / "fonts" / "PixelifySans-Bold.ttf"
BG = (20, 24, 32, 255)
PANEL = (28, 34, 46, 255)
INK = (232, 236, 224, 255)
DIM = (150, 162, 176, 255)
GOLDEN = ROOT / "test" / "goldens"


def font(size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(FONT), size)


def load(rel: str) -> Image.Image:
    return Image.open(ROOT / rel).convert("RGBA")


def load_base(rel: str) -> Image.Image:
    raw = subprocess.check_output(["git", "show", f"{BASE}:{rel}"], cwd=ROOT)
    return Image.open(io.BytesIO(raw)).convert("RGBA")


def fit(im: Image.Image, max_w: int, max_h: int) -> Image.Image:
    scale = min(max_w / im.width, max_h / im.height)
    w = max(1, round(im.width * scale))
    h = max(1, round(im.height * scale))
    return im.resize((w, h), Image.NEAREST)


def paste_panel(sheet: Image.Image, im: Image.Image, x: int, y: int,
                w: int, h: int, label: str, sub: str = "") -> None:
    d = ImageDraw.Draw(sheet)
    d.rectangle([x, y, x + w - 1, y + h - 1], fill=PANEL)
    d.text((x + 8, y + 6), label, font=font(13), fill=INK)
    if sub:
        d.text((x + 8, y + 22), sub, font=font(10), fill=DIM)
    pad_top = 40 if sub else 28
    big = fit(im, w - 16, h - pad_top - 10)
    ox = x + (w - big.width) // 2
    oy = y + pad_top + (h - pad_top - big.height) // 2
    sheet.alpha_composite(big, (ox, oy))


def battle_evidence() -> None:
    panels = [
        ("Batalha ANTES (golden Fase 3)", load_base("test/goldens/battle/540_780.png")),
        ("Batalha DEPOIS — COR", load("test/goldens/battle/v4_selvagem_cor.png")),
        ("Batalha DEPOIS — VERDE", load("test/goldens/battle/v4_selvagem_verde.png")),
    ]
    pw, ph = 420, 650
    sheet = Image.new("RGBA", (len(panels) * pw, ph), BG)
    for i, (label, im) in enumerate(panels):
        paste_panel(sheet, im, i * pw, 0, pw, ph, label)
    EVIDENCIA.mkdir(parents=True, exist_ok=True)
    sheet.save(EVIDENCIA / "fase4_batalha_antes_depois.png")


def ui_evidence() -> None:
    panels = [
        ("HUD ANTES", load_base("test/goldens/hud.png")),
        ("HUD DEPOIS", load("test/goldens/hud.png")),
        ("Título ANTES", load_base("test/goldens/title_screen.png")),
        ("Título DEPOIS", load("test/goldens/title_screen.png")),
        ("Time ANTES", load_base("test/goldens/party.png")),
        ("Time DEPOIS", load("test/goldens/party.png")),
    ]
    pw, ph = 340, 350
    sheet = Image.new("RGBA", (3 * pw, 2 * ph), BG)
    for i, (label, im) in enumerate(panels):
        paste_panel(sheet, im, (i % 3) * pw, (i // 3) * ph, pw, ph, label)
    sheet.save(EVIDENCIA / "fase4_ui_antes_depois.png")


def battle_gallery() -> None:
    scenarios = [
        ("selvagem", "Selvagem"),
        ("treinador", "Treinador"),
        ("lider", "Líder"),
        ("campeao", "Campeão"),
        ("captura", "Captura"),
        ("evolucao", "Evolução"),
        ("pokedex", "Pokédex"),
    ]
    pw, ph = 300, 430
    rows = (len(scenarios) + 1) // 2
    sheet = Image.new("RGBA", (4 * pw, rows * ph), BG)
    for i, (slug, name) in enumerate(scenarios):
        row, col = divmod(i, 2)
        for j, (mode, tag) in enumerate((("COR", "cor"), ("VERDE", "verde"))):
            im = load(f"test/goldens/battle/v4_{slug}_{tag}.png")
            paste_panel(
                sheet,
                im,
                (col * 2 + j) * pw,
                row * ph,
                pw,
                ph,
                f"{name} — {mode}",
            )
    GALERIA.mkdir(parents=True, exist_ok=True)
    sheet.save(GALERIA / "fase4_batalha.png")


def main() -> None:
    battle_evidence()
    ui_evidence()
    battle_gallery()
    print("evidências e galeria da Fase 4 geradas")


if __name__ == "__main__":
    main()
