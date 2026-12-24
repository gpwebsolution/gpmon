#!/usr/bin/env python3
"""Gera todo o áudio fiel do Pokémon Red (OGG/Vorbis) a partir do pokered.

Chama os três geradores nativos:
  * ``render_cries.py`` — 151 gritos de ``data/pokemon/cries.asm``;
  * ``render_music.py`` — 46 músicas de ``audio/music/*.asm``;
  * ``render_sfx.py``   — 94 SFX de ``audio/sfxheaders*.asm``.

Depois remove do manifesto e de ``assets/audio/`` qualquer entrada/arquivo que
não seja da fonte ``pokered`` (legado v1).

Uso: python3 tools/generate_audio.py --pokered /tmp/pokered
"""
from __future__ import annotations

import argparse
import json
import os
import sys
from pathlib import Path

BASE = Path(__file__).resolve().parent
ROOT = BASE.parent
OUT = ROOT / "assets" / "audio"
MANIFEST = ROOT / "assets" / "data" / "audio_manifest.json"
sys.path.insert(0, str(BASE))


def prune_to_pokered(manifest: Path = MANIFEST, out: Path = OUT) -> None:
    data = json.loads(manifest.read_text(encoding="utf-8"))
    entries = {
        key: value
        for key, value in (data.get("entries") or {}).items()
        if value.get("source") == "pokered"
    }
    data["entries"] = entries
    manifest.write_text(
        json.dumps(data, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    referenced = set()
    for entry in entries.values():
        for field in ("asset", "intro"):
            if entry.get(field):
                referenced.add(entry[field])
    for path in out.iterdir():
        if path.suffix == ".ogg" and path.name not in referenced:
            path.unlink()


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--pokered",
        default=os.environ.get("POKERED"),
        help="clone do pret/pokered (ou variável POKERED)",
    )
    args = parser.parse_args(argv)
    if not args.pokered:
        raise SystemExit("informe --pokered ou defina POKERED")
    pokered = Path(args.pokered)
    if not (pokered / "audio" / "sfx").is_dir():
        raise SystemExit(f"pokered invalido: {pokered}")

    from render_cries import render_gen1_cries
    from render_music import render_targets
    from render_sfx import render_sfx_targets

    OUT.mkdir(parents=True, exist_ok=True)
    render_gen1_cries(pokered, OUT, MANIFEST)
    render_targets(pokered, OUT, MANIFEST)
    render_sfx_targets(pokered, OUT, MANIFEST)
    prune_to_pokered()
    print("Áudio Gen 1 gerado em", OUT)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
