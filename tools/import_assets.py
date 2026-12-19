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
  5. grava `manifest.json` com o commit do pokered e as folhas de conferência;
  6. importa os 47 retratos de treinador de `gfx/trainers/` (56×56) para
     `assets/images/trainers/<classe>.png`, na ordem de
     `data/trainers/pic_pointers_money.asm`;
  7. importa os ícones 16×16 de party/PC a partir de `data/icon_pointers.asm`
     e `data/pokemon/menu_icons.asm` para `assets/images/pokemon/icons/`;
  8. importa os gráficos nativos da Fase 5 (Town Map, ficha, caça-níqueis,
     troca, emotes, título, splash, intro, créditos e overworld) para
     `assets/images/ui/` e `assets/images/overworld/`.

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
TRAINER_SIZE = 56
ICON_SIZE = 16
from palette import DMG  # noqa: E402

# Ordem escuro -> claro usada pelo importador (tons 0..255).
PALETTE = list(reversed(DMG))
ALPHA_THRESHOLD = 128
GALLERY_DIR = ROOT / "docs" / "galeria"
TRAINERS_DIR = ROOT / "assets" / "images" / "trainers"
CHARS_DIR = ROOT / "assets" / "images" / "chars" / "gen1"
FX_DIR = ROOT / "assets" / "images" / "fx"
UI_DIR = ROOT / "assets" / "images" / "ui"
OVERWORLD_DIR = ROOT / "assets" / "images" / "overworld"
# Ícones de party/PC do Red: 9 formas simétricas (metade esquerda + XFLIP) e o
# fóssil/helix, que usa os 4 tiles sem espelhamento.
ICON_SHAPES = {
    "mon": ("sprites/monster.png", 48, True),
    "ball": ("sprites/poke_ball.png", 0, True),
    "helix": ("sprites/fossil.png", 0, False),
    "fairy": ("sprites/fairy.png", 48, True),
    "bird": ("sprites/bird.png", 48, True),
    "water": ("sprites/seel.png", 0, True),
    "bug": ("icons/bug.png", 16, True),
    "grass": ("icons/plant.png", 16, True),
    "snake": ("icons/snake.png", 0, True),
    "quadruped": ("icons/quadruped.png", 0, True),
}
ICON_NAMES = {
    "ICON_MON": "mon",
    "ICON_BALL": "ball",
    "ICON_HELIX": "helix",
    "ICON_FAIRY": "fairy",
    "ICON_BIRD": "bird",
    "ICON_WATER": "water",
    "ICON_BUG": "bug",
    "ICON_GRASS": "grass",
    "ICON_SNAKE": "snake",
    "ICON_QUADRUPED": "quadruped",
}
# Tons de cinza usados pelo pokered (4 cores) → paleta DMG (escuro → claro).
GRAY_TO_DMG = {0: PALETTE[0], 85: PALETTE[1], 170: PALETTE[2], 255: PALETTE[3]}
# Nomes de arquivo do pokered que não seguem o slug.
POKERED_NAME_OVERRIDES = {
    "mrmime": "mr.mime",
}
# Retrato de `gfx/trainers/` por classe, na ordem de `pic_pointers_money.asm`.
# `CHIEF` não tem INCBIN próprio e herda o retrato do cientista no Red.
TRAINER_PIC_FILES = {
    "YOUNGSTER": "youngster",
    "BUG_CATCHER": "bugcatcher",
    "LASS": "lass",
    "SAILOR": "sailor",
    "JR_TRAINER_M": "jr.trainerm",
    "JR_TRAINER_F": "jr.trainerf",
    "POKEMANIAC": "pokemaniac",
    "SUPER_NERD": "supernerd",
    "HIKER": "hiker",
    "BIKER": "biker",
    "BURGLAR": "burglar",
    "ENGINEER": "engineer",
    "UNUSED_JUGGLER": "juggler",
    "FISHER": "fisher",
    "SWIMMER": "swimmer",
    "CUE_BALL": "cueball",
    "GAMBLER": "gambler",
    "BEAUTY": "beauty",
    "PSYCHIC_TR": "psychic",
    "ROCKER": "rocker",
    "JUGGLER": "juggler",
    "TAMER": "tamer",
    "BIRD_KEEPER": "birdkeeper",
    "BLACKBELT": "blackbelt",
    "RIVAL1": "rival1",
    "PROF_OAK": "prof.oak",
    "CHIEF": "scientist",
    "SCIENTIST": "scientist",
    "GIOVANNI": "giovanni",
    "ROCKET": "rocket",
    "COOLTRAINER_M": "cooltrainerm",
    "COOLTRAINER_F": "cooltrainerf",
    "BRUNO": "bruno",
    "BROCK": "brock",
    "MISTY": "misty",
    "LT_SURGE": "lt.surge",
    "ERIKA": "erika",
    "KOGA": "koga",
    "BLAINE": "blaine",
    "SABRINA": "sabrina",
    "GENTLEMAN": "gentleman",
    "RIVAL2": "rival2",
    "RIVAL3": "rival3",
    "LORELEI": "lorelei",
    "CHANNELER": "channeler",
    "AGATHA": "agatha",
    "LANCE": "lance",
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


def load_trainer_classes() -> list[dict]:
    data = json.loads(
        (ROOT / "assets/data/gen1/trainers.json").read_text(encoding="utf-8")
    )
    return data["classes"]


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


def load_icon_shapes(pokered: Path) -> list[str]:
    """Lê os 151 nybbles de `menu_icons.asm` na ordem da Pokédex."""
    source = pokered / "data/pokemon/menu_icons.asm"
    if not source.is_file():
        raise SystemExit(f"pokered: falta {source}")
    constants = re.findall(r"\bnybble\s+(ICON_[A-Z_]+)", source.read_text())
    if len(constants) != 151:
        raise SystemExit(
            f"pokered: menu_icons.asm tem {len(constants)} ícones, esperado 151"
        )
    shapes = []
    for constant in constants:
        shape = ICON_NAMES.get(constant)
        if shape is None:
            raise SystemExit(f"pokered: ícone desconhecido em menu_icons: {constant}")
        shapes.append(shape)
    return shapes


def native_icon(pokered: Path, shape: str) -> Image.Image:
    relative, offset_y, symmetric = ICON_SHAPES[shape]
    source = Image.open(pokered / "gfx" / relative)
    if symmetric:
        frame = source.crop((0, offset_y, 8, offset_y + ICON_SIZE))
        left = _transparent_background(frame).crop((0, 0, 8, ICON_SIZE))
        icon = Image.new("RGBA", (ICON_SIZE, ICON_SIZE), (0, 0, 0, 0))
        icon.paste(left, (0, 0))
        icon.paste(left.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (8, 0))
        return icon
    frame = source.crop((0, offset_y, ICON_SIZE, offset_y + ICON_SIZE))
    return _transparent_background(frame)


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


def native_trainer(source: Path) -> Image.Image:
    """Retrato de treinador (56×56) já no tamanho do Red."""
    sprite = _transparent_background(Image.open(source))
    if sprite.size == (TRAINER_SIZE, TRAINER_SIZE):
        return sprite
    canvas = Image.new("RGBA", (TRAINER_SIZE, TRAINER_SIZE), (0, 0, 0, 0))
    canvas.paste(
        sprite,
        ((TRAINER_SIZE - sprite.width) // 2, TRAINER_SIZE - sprite.height),
    )
    return canvas


def import_move_anim_tiles(pokered: Path) -> list[Image.Image]:
    """Converte `gfx/battle/move_anim_{0,1}.png` em atlas 8×8 RGBA.

    As animações do Red desenham os tiles como sprites OAM: o tom mais claro
    (índice 0) é transparente; os demais entram na paleta DMG canônica.
    """
    out = []
    for index in (0, 1):
        source = pokered / f"gfx/battle/move_anim_{index}.png"
        gray = Image.open(source).convert("L")
        rgba = Image.new("RGBA", gray.size, (0, 0, 0, 0))
        pixels = rgba.load()
        for y in range(gray.height):
            for x in range(gray.width):
                tone = gray.getpixel((x, y))
                if tone >= 255:
                    continue
                pixels[x, y] = (*GRAY_TO_DMG[tone], 255)
        rgba.save(FX_DIR / f"gen1_move_anim_{index}.png")
        out.append(rgba)
    return out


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


# Cores dos sprites de overworld do Red: 255 é fundo transparente.
SPRITE_COLORS = {
    0: (24, 24, 24),
    85: (136, 80, 48),
    170: (248, 216, 168),
}


def native_world_sprite(path: Path) -> Image.Image:
    """Converte um sheet 16xN do Red para 8 poses (down/up/left/right)."""
    src = Image.open(path).convert("L")
    frame_count = src.height // 16
    frames = [
        src.crop((0, i * 16, 16, i * 16 + 16))
        for i in range(frame_count)
    ]
    if frame_count >= 6:
        order = [0, 1, 2, 3, 4, 4, 5, 5]
    elif frame_count == 3:
        order = [0, 0, 1, 1, 2, 2, 2, 2]
    else:
        order = [0] * 8
    sheet = Image.new("RGBA", (16 * len(order), 16), (0, 0, 0, 0))
    for index, source_index in enumerate(order):
        frame = frames[source_index]
        if frame_count == 3 and index >= 6:
            frame = frame.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        for y in range(16):
            for x in range(16):
                value = frame.getpixel((x, y))
                if value == 255:
                    continue
                color = SPRITE_COLORS.get(value, SPRITE_COLORS[0])
                sheet.putpixel((index * 16 + x, y), (*color, 255))
    return sheet


def import_world_sprites(pokered: Path) -> int:
    source_dir = pokered / "gfx" / "sprites"
    if not source_dir.is_dir():
        raise SystemExit(f"pokered: falta {source_dir}")
    CHARS_DIR.mkdir(parents=True, exist_ok=True)
    sprites = []
    for path in sorted(source_dir.glob("*.png")):
        slug = path.stem
        sheet = native_world_sprite(path)
        sheet.save(CHARS_DIR / f"{slug}.png")
        sprites.append(
            {
                "id": slug,
                "source": f"gfx/sprites/{path.name}",
                "frames": 8,
            }
        )
    payload = {
        "meta": {
            "generatedBy": "tools/import_assets.py",
            "source": "pret/pokered:gfx/sprites",
            "frameWidth": 16,
            "frameHeight": 16,
            "framesPerSprite": 8,
            "count": len(sprites),
        },
        "sprites": sprites,
    }
    (CHARS_DIR / "manifest.json").write_text(
        json.dumps(payload, indent=2, ensure_ascii=False) + "\n",
        encoding="utf-8",
    )
    print(f"world sprites: {len(sprites)} personagens em {CHARS_DIR}")
    return len(sprites)



PHASE5_UI = {
    "town_map/town_map_cursor.png": "town_map_cursor.png",
    "town_map/mon_nest_icon.png": "mon_nest_icon.png",
    "trainer_card/trainer_info.png": "trainer_info.png",
    "trainer_card/badges.png": "badges.png",
    "trainer_card/badge_numbers.png": "badge_numbers.png",
    "trainer_card/blank_leader_names.png": "blank_leader_names.png",
    "trainer_card/circle_tile.png": "circle_tile.png",
    "slots/red_slots_1.png": "slots_red_1.png",
    "slots/red_slots_2.png": "slots_red_2.png",
    "slots/blue_slots_1.png": "slots_blue_1.png",
    "slots/blue_slots_2.png": "slots_blue_2.png",
    "slots/green_slots_1.png": "slots_green_1.png",
    "slots/green_slots_2.png": "slots_green_2.png",
    "trade/game_boy.png": "trade_game_boy.png",
    "trade/link_cable.png": "trade_link_cable.png",
    "trade/bubble.png": "trade_bubble.png",
    "trade/cable_ball.png": "trade_cable_ball.png",
    "title/pokemon_logo.png": "title_pokemon_logo.png",
    "title/red_version.png": "title_red_version.png",
    "title/blue_version.png": "title_blue_version.png",
    "title/player.png": "title_player.png",
    "title/gamefreak_inc.png": "title_gamefreak_inc.png",
    "splash/copyright.png": "splash_copyright.png",
    "splash/gamefreak_presents.png": "splash_gamefreak_presents.png",
    "splash/gamefreak_logo.png": "splash_gamefreak_logo.png",
    "splash/falling_star.png": "splash_falling_star.png",
    "intro/gengar.png": "intro_gengar.png",
    "intro/red_nidorino_1.png": "intro_red_nidorino_1.png",
    "intro/red_nidorino_2.png": "intro_red_nidorino_2.png",
    "intro/red_nidorino_3.png": "intro_red_nidorino_3.png",
    "intro/blue_jigglypuff_1.png": "intro_blue_jigglypuff_1.png",
    "intro/blue_jigglypuff_2.png": "intro_blue_jigglypuff_2.png",
    "intro/blue_jigglypuff_3.png": "intro_blue_jigglypuff_3.png",
    "credits/the_end.png": "credits_the_end.png",
}
PHASE5_OVERWORLD = {
    "emotes/question.png": "emote_question.png",
    "emotes/happy.png": "emote_happy.png",
    "emotes/shock.png": "emote_shock.png",
    "overworld/battle_transition.png": "battle_transition.png",
    "overworld/fishing_rod.png": "fishing_rod.png",
    "overworld/heal_machine.png": "heal_machine.png",
    "overworld/red_fish_front.png": "red_fish_front.png",
    "overworld/red_fish_back.png": "red_fish_back.png",
    "overworld/red_fish_side.png": "red_fish_side.png",
    "overworld/shadow.png": "shadow.png",
    "overworld/smoke.png": "smoke.png",
    "overworld/spinners.png": "spinners.png",
    "player/red.png": "player_red.png",
    "player/redb.png": "player_redb.png",
    "player/shrink1.png": "player_shrink1.png",
    "player/shrink2.png": "player_shrink2.png",
    "sprites/red.png": "red_walk.png",
    "sprites/red_bike.png": "red_bike.png",
    "sprites/seel.png": "red_surf.png",
    "pokedex/pokedex.png": "pokedex.png",
}

# Sprites de UI/overworld em que o branco externo deve ficar transparente.
PHASE5_TRANSPARENT = {
    "emote_question.png", "emote_happy.png", "emote_shock.png",
    "battle_transition.png", "fishing_rod.png", "heal_machine.png",
    "red_fish_front.png", "red_fish_back.png", "red_fish_side.png",
    "shadow.png", "smoke.png", "spinners.png", "red_walk.png", "red_bike.png",
    "player_red.png", "player_redb.png", "player_shrink1.png",
    "player_shrink2.png", "pokedex.png", "red_surf.png",
    "town_map_cursor.png", "mon_nest_icon.png",
    "title_player.png", "title_pokemon_logo.png",
    "title_red_version.png", "title_blue_version.png",
    "title_gamefreak_inc.png", "splash_copyright.png",
    "splash_gamefreak_presents.png", "splash_gamefreak_logo.png",
    "splash_falling_star.png", "trade_game_boy.png", "trade_link_cable.png",
    "trade_bubble.png", "trade_cable_ball.png",
    "slots_red_1.png", "slots_red_2.png", "slots_blue_1.png",
    "slots_blue_2.png", "slots_green_1.png", "slots_green_2.png",
    "credits_the_end.png",
}


def _native_rgba(src: Path, *, transparent: bool) -> Image.Image:
    """Converte um PNG nativo (4 tons ou 1 bit) para RGBA na paleta DMG."""
    if transparent:
        return _transparent_background(Image.open(src))
    gray = Image.open(src).convert("L")
    out = Image.new("RGBA", gray.size, (0, 0, 0, 255))
    pixels = out.load()
    for y in range(gray.height):
        for x in range(gray.width):
            value = gray.getpixel((x, y))
            tone = min(GRAY_TO_DMG, key=lambda level: abs(level - value))
            pixels[x, y] = (*GRAY_TO_DMG[tone], 255)
    return out


def _rle_town_map(pokered: Path) -> Image.Image:
    """Expande `town_map.rle` nos 20×18 tiles usando o atlas 4×4 de 8×8."""
    atlas = Image.open(pokered / "gfx/town_map/town_map.png").convert("L")
    tiles = [
        atlas.crop(((i % 4) * 8, (i // 4) * 8, (i % 4) * 8 + 8, (i // 4) * 8 + 8))
        for i in range(16)
    ]
    raw = (pokered / "gfx/town_map/town_map.rle").read_bytes()
    indices: list[int] = []
    i = 0
    while i < len(raw):
        value = raw[i]
        i += 1
        if value == 0:
            break
        tile, count = value >> 4, value & 0x0F
        indices.extend([tile] * count)
    if len(indices) != 360:
        raise SystemExit(
            f"pokered: town_map.rle expandiu {len(indices)} tiles, esperado 360"
        )
    out = Image.new("L", (160, 144), 255)
    for index, tile in enumerate(indices):
        out.paste(tiles[tile], ((index % 20) * 8, (index // 20) * 8))
    tmp = UI_DIR / ".town_map.tmp.png"
    out.save(tmp)
    image = _native_rgba(tmp, transparent=False)
    tmp.unlink()
    return image


def _slot_map(pokered: Path, version: str) -> Image.Image:
    """Compõe a tela do caça-níqueis a partir do tilemap nativo 20×12."""
    sheet = Image.open(pokered / f"gfx/slots/{version}_slots_1.png").convert("RGBA")
    raw = (pokered / "gfx/slots/slots.tilemap").read_bytes()
    if len(raw) != 240:
        raise SystemExit(
            f"pokered: slots.tilemap tem {len(raw)} bytes, esperado 240"
        )
    out = Image.new("L", (160, 144), 255)
    dp = out.load()
    cols = sheet.width // 8
    for index, tile_index in enumerate(raw):
        tx = (tile_index % cols) * 8
        ty = (tile_index // cols) * 8
        for y in range(8):
            for x in range(8):
                value = sheet.getpixel((tx + x, ty + y))
                gray = value[0] if isinstance(value, tuple) else value
                dp[(index % 20) * 8 + x, (index // 20) * 8 + y] = gray
    return out


def import_phase5_assets(pokered: Path) -> int:
    """Importa os gráficos nativos da Fase 5."""
    UI_DIR.mkdir(parents=True, exist_ok=True)
    OVERWORLD_DIR.mkdir(parents=True, exist_ok=True)
    count = 0
    for relative, name in PHASE5_UI.items():
        source = pokered / "gfx" / relative
        if not source.is_file():
            raise SystemExit(f"pokered: falta {source}")
        image = _native_rgba(source, transparent=name in PHASE5_TRANSPARENT)
        image.save(UI_DIR / name)
        count += 1
    for relative, name in PHASE5_OVERWORLD.items():
        source = pokered / "gfx" / relative
        if not source.is_file():
            raise SystemExit(f"pokered: falta {source}")
        image = _native_rgba(source, transparent=name in PHASE5_TRANSPARENT)
        image.save(OVERWORLD_DIR / name)
        count += 1

    town_map = _rle_town_map(pokered)
    town_map.save(UI_DIR / "town_map.png")
    count += 1
    for version in ("red", "blue", "green"):
        map_img = _slot_map(pokered, version)
        # Converte tons 0/85/170/255 para a paleta DMG canônica.
        rgba = Image.new("RGBA", map_img.size, (0, 0, 0, 255))
        pixels = rgba.load()
        for y in range(map_img.height):
            for x in range(map_img.width):
                value = map_img.getpixel((x, y))
                tone = min(GRAY_TO_DMG, key=lambda level: abs(level - value))
                pixels[x, y] = (*GRAY_TO_DMG[tone], 255)
        rgba.save(UI_DIR / f"slots_{version}_bg.png")
        count += 1
    print(f"fase 5: {count} gráficos nativos em {UI_DIR} e {OVERWORLD_DIR}")
    return count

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
    icons_dir = args.out / "icons"
    fronts_dir.mkdir(parents=True, exist_ok=True)
    backs_dir.mkdir(parents=True, exist_ok=True)
    icons_dir.mkdir(parents=True, exist_ok=True)

    manifest = []
    fronts: list[Image.Image] = []
    backs: list[Image.Image] = []
    icons: list[Image.Image] = []
    if native:
        icon_shapes = load_icon_shapes(args.pokered)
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
            shape = icon_shapes[number - 1]
            icon = native_icon(args.pokered, shape)
            icon.save(icons_dir / name)
            icons.append(icon)
            manifest.append(
                {
                    "dex": number,
                    "key": entry["key"],
                    "name": entry["name"],
                    "front": f"assets/images/pokemon/front/{name}",
                    "back": f"assets/images/pokemon/back/{name}",
                    "icon": f"assets/images/pokemon/icons/{name}",
                    "source": f"pret/pokered@{commit}:gfx/pokemon/front/"
                    f"{front_src.name}",
                    "iconShape": shape,
                    "iconSource": f"pret/pokered@{commit}:gfx/"
                    f"{ICON_SHAPES[shape][0]}",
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
            "iconSize": ICON_SIZE,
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
    if icons:
        contact_sheet(icons).save(GALLERY_DIR / "icons.png")

    print(f"front: {len(fronts)} sprites em {fronts_dir}")
    print(f"back: {len(backs)} sprites em {backs_dir}")
    if icons:
        print(f"icons: {len(icons)} ícones em {icons_dir}")
    print(f"manifesto: {args.out / 'manifest.json'}")

    if native:
        trainer_root = args.pokered / "gfx/trainers"
        if not trainer_root.is_dir():
            print(f"pokered ausente: {trainer_root}", file=sys.stderr)
            return 2
        TRAINERS_DIR.mkdir(parents=True, exist_ok=True)
        trainer_manifest = []
        portraits: list[Image.Image] = []
        for entry in load_trainer_classes():
            number = int(entry["id"])
            key = entry["key"]
            pic = TRAINER_PIC_FILES.get(key)
            if pic is None:
                raise SystemExit(f"retrato de treinador sem mapa: {key}")
            source = trainer_root / f"{pic}.png"
            if not source.is_file():
                raise SystemExit(f"pokered: falta retrato de {key} ({pic}.png)")
            portrait = native_trainer(source)
            name = f"{number:03d}.png"
            portrait.save(TRAINERS_DIR / name)
            portraits.append(portrait)
            trainer_manifest.append(
                {
                    "number": number,
                    "key": key,
                    "name": entry["name"],
                    "portrait": f"assets/images/trainers/{name}",
                    "source": f"pret/pokered@{commit}:gfx/trainers/{pic}.png",
                }
            )
        trainer_payload = {
            "meta": {
                "generatedBy": "tools/import_assets.py",
                "source": source_label,
                **({"pokeredCommit": commit} if commit else {}),
                "portraitSize": TRAINER_SIZE,
                "palette": ["#%02X%02X%02X" % color for color in PALETTE],
                "count": len(trainer_manifest),
            },
            "trainers": trainer_manifest,
        }
        (TRAINERS_DIR / "manifest.json").write_text(
            json.dumps(trainer_payload, indent=2, ensure_ascii=False) + "\n",
            encoding="utf-8",
        )
        contact_sheet(portraits).save(GALLERY_DIR / "trainers.png")
        print(f"trainers: {len(portraits)} retratos em {TRAINERS_DIR}")
        print(f"manifesto: {TRAINERS_DIR / 'manifest.json'}")

        import_world_sprites(args.pokered)

        FX_DIR.mkdir(parents=True, exist_ok=True)
        tiles = import_move_anim_tiles(args.pokered)
        for index, image in enumerate(tiles):
            print(
                f"move tiles: {image.width}×{image.height} em "
                f"{FX_DIR / f'gen1_move_anim_{index}.png'}"
            )

        import_phase5_assets(args.pokered)

    print(f"galeria: {GALLERY_DIR}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
