#!/usr/bin/env python3
"""Importa os sprites de Pokémon do Red para o bundle.

Fonte primária: `assets_src/pokemon_front/` e `assets_src/pokemon_back/`
(nativos RB). Enquanto o autor não fornece os originais, usa o fallback
`assets_src/pokemon_raw/` (miniaturas RG) e marca tudo como placeholder.

Pipeline:
  1. escolhe a maior miniatura RG de cada nº da Pokédex;
  2. binariza o alpha e recorta a margem transparente;
  3. reduz com vizinho-mais-próximo para 56×56 (frente) e 32×32 (costas);
  4. quantiza para os 4 tons da paleta DMG;
  5. gera `manifest.json` e as folhas de conferência em `docs/galeria/`.

Uso:
    python3 tools/import_assets.py
    python3 tools/import_assets.py --src assets_src/pokemon_raw
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

try:
    from PIL import Image
except ImportError:  # pragma: no cover - dependência de desenvolvimento
    print("Pillow é necessário: pip install pillow", file=sys.stderr)
    raise SystemExit(2)

ROOT = Path(__file__).resolve().parent.parent
DEX_RE = re.compile(r"^(?:(\d+)px-)?0*(\d{1,3})(?!px-)([A-Za-z_].*)\.png$")
FRONT_SIZE = 56
BACK_SIZE = 32
PALETTE = [(15, 56, 15), (48, 98, 48), (139, 172, 15), (155, 188, 15)]
ALPHA_THRESHOLD = 128
GALLERY_DIR = ROOT / "docs" / "galeria"


def load_dex() -> dict[int, dict]:
    data = json.loads(
        (ROOT / "assets/data/gen1/species.json").read_text(encoding="utf-8")
    )
    return {s["dexNumber"]: s for s in data["species"]}


def pick_sources(src: Path) -> dict[int, Path]:
    """Maior arquivo RG por número da Pokédex (1..151)."""
    found: dict[int, Path] = {}
    for path in sorted(src.glob("*.png")):
        m = DEX_RE.match(path.name)
        if not m:
            continue
        dex = int(m.group(2))
        if not 1 <= dex <= 151:
            continue
        current = found.get(dex)
        if current is None or path.stat().st_size > current.stat().st_size:
            found[dex] = path
    missing = [i for i in range(1, 152) if i not in found]
    if missing:
        raise SystemExit(f"faltam sprites para: {missing}")
    return found


def _binarize_alpha(im: Image.Image) -> Image.Image:
    rgba = im.convert("RGBA")
    pixels = rgba.load()
    width, height = rgba.size
    for y in range(height):
        for x in range(width):
            r, g, b, a = pixels[x, y]
            pixels[x, y] = (r, g, b, 255) if a >= ALPHA_THRESHOLD else (0, 0, 0, 0)
    return rgba.crop(rgba.getchannel("A").getbbox())


def _nearest_palette(pixel: tuple[int, int, int]) -> tuple[int, int, int]:
    r, g, b = pixel
    return min(
        PALETTE,
        key=lambda p: (p[0] - r) ** 2 + (p[1] - g) ** 2 + (p[2] - b) ** 2,
    )


def _quantize(im: Image.Image) -> Image.Image:
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    src = im.load()
    dst = out.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = src[x, y]
            if a < ALPHA_THRESHOLD:
                continue
            dst[x, y] = (*_nearest_palette((r, g, b)), 255)
    return out


def _fit(im: Image.Image, target: int) -> Image.Image:
    width, height = im.size
    scale = min(target / width, target / height)
    return im.resize(
        (max(1, round(width * scale)), max(1, round(height * scale))),
        Image.Resampling.NEAREST,
    )


def _center(im: Image.Image, target: int) -> Image.Image:
    canvas = Image.new("RGBA", (target, target), (0, 0, 0, 0))
    canvas.paste(
        im,
        ((target - im.width) // 2, (target - im.height) // 2),
    )
    return canvas


def front_sprite(source: Path) -> Image.Image:
    return _center(_quantize(_fit(_binarize_alpha(Image.open(source)), FRONT_SIZE)), FRONT_SIZE)


def back_sprite(front: Image.Image) -> Image.Image:
    """Placeholder: frente espelhada e um tom mais escura, reduzida a 32×32."""
    flipped = front.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    scaled = _quantize(_fit(flipped, BACK_SIZE))
    index = {color: i for i, color in enumerate(PALETTE)}
    out = Image.new("RGBA", scaled.size, (0, 0, 0, 0))
    src = scaled.load()
    dst = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = src[x, y]
            if a == 0:
                continue
            tone = index.get((r, g, b), 0)
            dst[x, y] = (*PALETTE[max(0, tone - 1)], 255)
    return _center(out, BACK_SIZE)


def contact_sheet(images: list[Image.Image], cell: int = 64, columns: int = 10) -> Image.Image:
    rows = (len(images) + columns - 1) // columns
    sheet = Image.new("RGBA", (columns * cell, rows * cell), (240, 240, 240, 255))
    for i, image in enumerate(images):
        x = (i % columns) * cell + (cell - image.width) // 2
        y = (i // columns) * cell + (cell - image.height) // 2
        sheet.alpha_composite(image, (x, y))
    return sheet


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--src", type=Path, default=ROOT / "assets_src/pokemon_raw")
    parser.add_argument(
        "--out", type=Path, default=ROOT / "assets/images/pokemon"
    )
    args = parser.parse_args()

    if not args.src.is_dir():
        print(f"fonte ausente: {args.src}", file=sys.stderr)
        return 2

    dex = load_dex()
    sources = pick_sources(args.src)
    fronts_dir = args.out / "front"
    backs_dir = args.out / "back"
    fronts_dir.mkdir(parents=True, exist_ok=True)
    backs_dir.mkdir(parents=True, exist_ok=True)

    manifest = []
    fronts: list[Image.Image] = []
    backs: list[Image.Image] = []
    for number in range(1, 152):
        front = front_sprite(sources[number])
        back = back_sprite(front)
        name = f"{number:03d}.png"
        front.save(fronts_dir / name)
        back.save(backs_dir / name)
        fronts.append(front)
        backs.append(back)
        entry = dex[number]
        manifest.append(
            {
                "dex": number,
                "key": entry["key"],
                "name": entry["name"],
                "front": f"assets/images/pokemon/front/{name}",
                "back": f"assets/images/pokemon/back/{name}",
                "source": sources[number].name,
                "frontPlaceholder": True,
                "backPlaceholder": True,
            }
        )

    payload = {
        "meta": {
            "generatedBy": "tools/import_assets.py",
            "source": "RG fallback (assets_src/pokemon_raw)",
            "frontSize": FRONT_SIZE,
            "backSize": BACK_SIZE,
            "palette": ["#%02X%02X%02X" % color for color in PALETTE],
            "count": len(manifest),
        },
        "pokemon": manifest,
    }
    (args.out / "manifest.json").write_text(
        json.dumps(payload, indent=2, ensure_ascii=False) + "\n",
        encoding="utf-8",
    )

    GALLERY_DIR.mkdir(parents=True, exist_ok=True)
    contact_sheet(fronts).save(GALLERY_DIR / "front.png")
    contact_sheet(backs).save(GALLERY_DIR / "back.png")

    print(f"front: {len(fronts)} sprites em {fronts_dir}")
    print(f"back: {len(backs)} sprites em {backs_dir}")
    print(f"manifesto: {args.out / 'manifest.json'}")
    print(f"galeria: {GALLERY_DIR}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
