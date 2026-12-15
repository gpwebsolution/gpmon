#!/usr/bin/env python3
"""Importa os sprites de Pokémon do Red para o bundle.

Modo nativo (recomendado): lê o disassembly pret/pokered e usa os sprites
4-tons de `gfx/pokemon/front/` e `gfx/pokemon/back/`, sem reamostragem.
Modo fallback: `assets_src/pokemon_front/`/`pokemon_back/` (RB do autor) ou
`assets_src/pokemon_raw/` (miniaturas RG), marcado como placeholder.

Pipeline nativo:
  1. mapeia slug → arquivo do pokered (nidoranm/nidoranf/mr.mime);
  2. torna transparente só o fundo externo (flood fill a partir das bordas);
  3. centraliza a frente na horizontal e alinha pela base em 56×56;
     as costas (32×32) entram direto;
  4. mapeia os 4 tons de cinza para a paleta DMG canônica;
  5. grava `manifest.json` com o commit do pokered e as folhas de conferência.

Uso:
    python3 tools/import_assets.py --pokered /tmp/pokered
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
# Tons de cinza usados pelo pokered (4 cores) → paleta DMG (escuro → claro).
GRAY_TO_DMG = {0: PALETTE[0], 85: PALETTE[1], 170: PALETTE[2], 255: PALETTE[3]}
# Nomes de arquivo do pokered que não seguem o slug.
POKERED_NAME_OVERRIDES = {
    "mrmime": "mr.mime",
}


def load_dex() -> dict[int, dict]:
    data = json.loads(
        (ROOT / "assets/data/gen1/species.json").read_text(encoding="utf-8")
    )
    return {s["dexNumber"]: s for s in data["species"]}


def load_dex_by_slug() -> dict[str, dict]:
    data = json.loads(
        (ROOT / "assets/data/gen1/species.json").read_text(encoding="utf-8")
    )
    return {s["slug"]: s for s in data["species"]}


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


def pokered_name(slug: str) -> str:
    return POKERED_NAME_OVERRIDES.get(slug, slug)


def _transparent_background(im: Image.Image) -> Image.Image:
    """Torna transparente apenas o branco conectado às bordas.

    O branco interno (olhos, barriga) é preservado; o fundo externo vira alpha
    zero. O PNG do pokered é `L` com 4 tons (0/85/170/255).
    """
    gray = im.convert("L")
    width, height = gray.size
    pixels = gray.load()
    out = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    dst = out.load()

    def is_paper(x: int, y: int) -> bool:
        return pixels[x, y] >= 250

    visited = bytearray(width * height)
    stack: list[tuple[int, int]] = []
    for x in range(width):
        stack.append((x, 0))
        stack.append((x, height - 1))
    for y in range(height):
        stack.append((0, y))
        stack.append((width - 1, y))
    while stack:
        x, y = stack.pop()
        if x < 0 or y < 0 or x >= width or y >= height:
            continue
        index = y * width + x
        if visited[index] or not is_paper(x, y):
            continue
        visited[index] = 1
        stack.append((x + 1, y))
        stack.append((x - 1, y))
        stack.append((x, y + 1))
        stack.append((x, y - 1))

    for y in range(height):
        for x in range(width):
            if visited[y * width + x]:
                continue
            value = pixels[x, y]
            tone = min(GRAY_TO_DMG, key=lambda level: abs(level - value))
            dst[x, y] = (*GRAY_TO_DMG[tone], 255)
    return out


def native_front(source: Path, pokered: Path) -> Image.Image:
    sprite = _transparent_background(Image.open(source))
    canvas = Image.new("RGBA", (FRONT_SIZE, FRONT_SIZE), (0, 0, 0, 0))
    # Centraliza na horizontal e alinha pela base, como o Red.
    canvas.paste(
        sprite,
        ((FRONT_SIZE - sprite.width) // 2, FRONT_SIZE - sprite.height),
    )
    return canvas


def native_back(source: Path) -> Image.Image:
    sprite = _transparent_background(Image.open(source))
    canvas = Image.new("RGBA", (BACK_SIZE, BACK_SIZE), (0, 0, 0, 0))
    canvas.paste(sprite, (0, 0))
    return canvas


def contact_sheet(images: list[Image.Image], cell: int = 64, columns: int = 10) -> Image.Image:
    rows = (len(images) + columns - 1) // columns
    sheet = Image.new("RGBA", (columns * cell, rows * cell), (240, 240, 240, 255))
    for i, image in enumerate(images):
        x = (i % columns) * cell + (cell - image.width) // 2
        y = (i // columns) * cell + (cell - image.height) // 2
        sheet.alpha_composite(image, (x, y))
    return sheet


def pokered_commit(pokered: Path) -> str:
    import subprocess

    try:
        return subprocess.check_output(
            ["git", "-C", str(pokered), "rev-parse", "HEAD"],
            text=True,
        ).strip()
    except (OSError, subprocess.CalledProcessError):
        return "unknown"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--src", type=Path, default=ROOT / "assets_src/pokemon_raw")
    parser.add_argument("--pokered", type=Path, default=None)
    parser.add_argument(
        "--out", type=Path, default=ROOT / "assets/images/pokemon"
    )
    args = parser.parse_args()

    native = args.pokered is not None
    if native:
        source_root = args.pokered / "gfx/pokemon"
        if not source_root.is_dir():
            print(f"pokered ausente: {args.pokered}", file=sys.stderr)
            return 2
        sources = None
        dex = load_dex_by_slug()
        source_label = "pret/pokered"
        commit = pokered_commit(args.pokered)
    else:
        if not args.src.is_dir():
            print(f"fonte ausente: {args.src}", file=sys.stderr)
            return 2
        sources = pick_sources(args.src)
        dex = load_dex()
        source_label = "RG fallback (assets_src/pokemon_raw)"
        commit = None

    fronts_dir = args.out / "front"
    backs_dir = args.out / "back"
    fronts_dir.mkdir(parents=True, exist_ok=True)
    backs_dir.mkdir(parents=True, exist_ok=True)

    manifest = []
    fronts: list[Image.Image] = []
    backs: list[Image.Image] = []
    if native:
        order = sorted(dex.values(), key=lambda entry: entry["dexNumber"])
        for entry in order:
            number = entry["dexNumber"]
            file_name = pokered_name(entry["slug"])
            front_src = source_root / "front" / f"{file_name}.png"
            back_src = source_root / "back" / f"{file_name}b.png"
            if not front_src.is_file() or not back_src.is_file():
                raise SystemExit(
                    f"pokered: faltam sprites de {entry['slug']} "
                    f"({front_src.name}/{back_src.name})"
                )
            front = native_front(front_src, args.pokered)
            back = native_back(back_src)
            name = f"{number:03d}.png"
            front.save(fronts_dir / name)
            back.save(backs_dir / name)
            fronts.append(front)
            backs.append(back)
            manifest.append(
                {
                    "dex": number,
                    "key": entry["key"],
                    "name": entry["name"],
                    "front": f"assets/images/pokemon/front/{name}",
                    "back": f"assets/images/pokemon/back/{name}",
                    "source": f"pret/pokered@{commit}:gfx/pokemon/front/"
                    f"{front_src.name}",
                    "frontPlaceholder": False,
                    "backPlaceholder": False,
                }
            )
    else:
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
            "source": source_label,
            **({"pokeredCommit": commit} if commit else {}),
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
