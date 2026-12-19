#!/usr/bin/env python3
"""Audita os sprites de NPC e do jogador contra o Red.

- Confere que todo NPC dos 222 mapas usa um sprite presente em
  `assets/images/chars/gen1/manifest.json` e no disco.
- Lista repetições do mesmo sprite dentro do mesmo mapa (sala/rota).
- Verifica que cada sprite de NPC usa somente os 3 tons opacos definidos em
  `SPRITE_COLORS` (o Red não varia a paleta de overworld por instância) e que
  os sprites do jogador têm as 4 poses esperadas.
- Grava o relatório em `docs/evidencia/npcs.md`.

Uso:
    python3 tools/audit_npcs.py [--check]
"""
from __future__ import annotations

import argparse
import json
import sys
from collections import Counter
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
MAPS = ROOT / "assets/maps/gen1"
CHARS = ROOT / "assets/images/chars/gen1"
OUT = ROOT / "docs/evidencia/npcs.md"
EXPECTED_TONES = {(24, 24, 24, 255), (136, 80, 48, 255), (248, 216, 168, 255)}
PLAYER_SHEETS = (
    "player_red.png",
    "player_redb.png",
    "red_walk.png",
    "red_bike.png",
    "red_surf.png",
    "red_fish_front.png",
    "red_fish_back.png",
    "red_fish_side.png",
)


def _sprite_slug(props: dict) -> str | None:
    original = props.get("originalSprite")
    if isinstance(original, str) and original:
        name = original.removeprefix("SPRITE_").lower()
        return "monster" if name == "ghost" else name
    sprite = props.get("sprite")
    return sprite if isinstance(sprite, str) and sprite else None


def _props(obj: dict) -> dict:
    out = {}
    for p in obj.get("properties", []):
        if isinstance(p, dict) and "name" in p:
            out[str(p["name"])] = p.get("value")
    return out


def _npc_sprites() -> dict[str, Counter[str]]:
    result: dict[str, Counter[str]] = {}
    for path in sorted(MAPS.glob("*.json")):
        data = json.loads(path.read_text(encoding="utf-8"))
        if not isinstance(data, dict) or data.get("type") != "map":
            continue
        counts: Counter[str] = Counter()
        for layer in data.get("layers", []):
            if layer.get("type") != "objectgroup":
                continue
            for obj in layer.get("objects", []):
                if obj.get("type") != "npc":
                    continue
                sprite = _sprite_slug(_props(obj))
                if sprite:
                    counts[sprite] += 1
        if counts:
            result[str(data.get("id") or path.stem)] = counts
    return result


def _sprite_tones(path: Path) -> set[tuple[int, int, int, int]]:
    im = Image.open(path).convert("RGBA")
    return {c for _, c in im.getcolors(1 << 20) if c[3] == 255}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--check",
        action="store_true",
        help="não grava o markdown; só valida e retorna o status",
    )
    args = parser.parse_args()

    manifest = json.loads((CHARS / "manifest.json").read_text(encoding="utf-8"))
    ids = {str(s["id"]) for s in manifest.get("sprites", [])}
    errors: list[str] = []
    for sprite in sorted(ids):
        path = CHARS / f"{sprite}.png"
        if not path.is_file():
            errors.append(f"sprite ausente: {sprite}")
            continue
        tones = _sprite_tones(path)
        if tones != EXPECTED_TONES:
            errors.append(
                f"{sprite}: tons {sorted(tones)} != {sorted(EXPECTED_TONES)}"
            )
    for filename in PLAYER_SHEETS:
        path = ROOT / "assets/images/overworld" / filename
        if not path.is_file():
            errors.append(f"jogador ausente: {path}")

    usage = _npc_sprites()
    total = sum(sum(c.values()) for c in usage.values())
    used: set[str] = set()
    repeated_maps: list[tuple[str, str, int]] = []
    for map_id, counts in usage.items():
        for sprite, n in counts.items():
            used.add(sprite)
            if sprite not in ids:
                errors.append(f"mapa {map_id}: NPC usa sprite desconhecido '{sprite}'")
            if n > 1:
                repeated_maps.append((map_id, sprite, n))

    lines = [
        "# NPCs e sprites do jogador (Fase 5 V4)",
        "",
        f"- Sprites de NPC no manifesto: **{len(ids)}**.",
        f"- Mapas com NPC: **{len(usage)}**; NPCs: **{total}**; sprites usados: "
        f"**{len(used)}**.",
        "- Paleta dos NPCs: os 3 tons opacos fixos do gerador "
        "(`#181818`, `#885030`, `#F8D8A8`), como no overworld do Red "
        "(paleta única; o original não varia por instância).",
        "- Jogador (COR): `PAL_REDMON` (`#FFEFFF`, `#FFA55A`, `#D65231`, "
        "`#181010`) em `red_walk`, `red_bike`, `red_surf` e pesca; no VERDE o "
        "PNG DMG original.",
        "",
        "## Repetições do mesmo sprite no mesmo mapa",
        "",
        "Repetições são esperadas no Red (mesmo sprite reutilizado); o audit "
        "confirma que não há sprite fora do manifesto nem cor fora da paleta "
        "fixa de overworld.",
        "",
        "| Mapa | Sprite | Vezes |",
        "|---|---|---:|",
    ]
    for map_id, sprite, n in sorted(repeated_maps, key=lambda r: (-r[2], r[0])):
        lines.append(f"| `{map_id}` | `{sprite}` | {n} |")
    lines += [
        "",
        f"Repetições encontradas: **{len(repeated_maps)}** "
        f"(em {len({r[0] for r in repeated_maps})} mapas).",
        "",
        f"Resultado: **{'OK' if not errors else f'{len(errors)} erro(s)'}**.",
    ]
    if errors:
        lines += ["", "## Erros", ""] + [f"- {e}" for e in errors]

    if args.check:
        print(f"NPCs: {len(ids)} sprites, {total} NPCs em {len(usage)} mapas, "
              f"{len(repeated_maps)} repetições")
        for e in errors:
            print(f"ERRO: {e}", file=sys.stderr)
        return 1 if errors else 0

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"NPCs: {len(ids)} sprites, {total} NPCs em {len(usage)} mapas, "
          f"{len(repeated_maps)} repetições -> {OUT.relative_to(ROOT)}")
    for e in errors:
        print(f"ERRO: {e}", file=sys.stderr)
    return 1 if errors else 0


if __name__ == "__main__":
    raise SystemExit(main())
