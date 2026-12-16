#!/usr/bin/env python3
"""Renderiza os 151 gritos fiéis do Pokemon Red a partir do pokered.

Cada grito usa a tabela ``data/pokemon/cries.asm`` (base, pitch e tempo) e o
script de SFX correspondente em ``audio/sfx/cryXX_1.asm``. A sintese fica em
``tools/gb_sound.py``; aqui cuidamos da tabela, do manifesto e do OGG.

Uso:
    python3 tools/render_cries.py --pokered /caminho/para/pokered

Os arquivos sao gravados em ``assets/audio/cry_<slug>.ogg`` e as entradas sao
mescladas em ``assets/data/audio_manifest.json`` sem tocar no audio da v1.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
from pathlib import Path

import gb_sound

BASE = Path(__file__).resolve().parent.parent
OUT = BASE / "assets" / "audio"
MANIFEST = BASE / "assets" / "data" / "audio_manifest.json"
SPECIES = BASE / "assets" / "data" / "gen1" / "species.json"

_MON_CRY_RE = re.compile(
    r"mon_cry\s+SFX_CRY_([0-9A-Fa-f]+)\s*,\s*(\S+)\s*,\s*(\S+)"
)


def load_cry_table(pokered: Path) -> list[tuple[int, int, int]]:
    """Le ``CryData`` na ordem dos indices internos (1 = Rhydon)."""

    path = pokered / "data" / "pokemon" / "cries.asm"
    entries: list[tuple[int, int, int]] = []
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.split(";", 1)[0]
        match = _MON_CRY_RE.search(line)
        if not match:
            continue
        entries.append(
            (
                int(match.group(1), 16),
                gb_sound.asm_int(match.group(2)),
                gb_sound.asm_int(match.group(3)),
            )
        )
    if len(entries) < 190:
        raise SystemExit(f"tabela de gritos incompleta: {len(entries)} entradas")
    return entries


def load_species() -> list[dict]:
    data = json.loads(SPECIES.read_text(encoding="utf-8"))
    species = data.get("species", [])
    if len(species) != 151:
        raise SystemExit(f"esperadas 151 especies, encontradas {len(species)}")
    return species


def evolution_stages(species: list[dict]) -> dict[str, int]:
    """Profundidade de cada especie na propria linha evolutiva (0, 1, 2)."""

    by_key = {sp["key"]: sp for sp in species}
    parents: dict[str, list[str]] = {}
    for sp in species:
        for evo in sp.get("evolutions") or []:
            target = evo.get("species")
            if target in by_key:
                parents.setdefault(target, []).append(sp["key"])

    def depth(key: str, seen: frozenset[str]) -> int:
        if key in seen:
            return 0
        ps = parents.get(key)
        if not ps:
            return 0
        return 1 + max(depth(parent, seen | {key}) for parent in ps)

    return {sp["slug"]: depth(sp["key"], frozenset()) for sp in species}


def _encode_ogg(wav: Path, ogg: Path, quality: int) -> None:
    args = [
        "ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
        "-i", str(wav),
        "-ar", str(gb_sound.SAMPLE_RATE),
        "-ac", "1",
        "-c:a", "libvorbis",
        "-q:a", str(quality),
        str(ogg),
    ]
    subprocess.run(args, check=True)
    wav.unlink(missing_ok=True)


def render_gen1_cries(
    pokered: Path,
    out: Path = OUT,
    manifest: Path = MANIFEST,
    quality: int = 0,
) -> dict[str, dict]:
    """Gera todos os gritos e devolve as entradas adicionadas ao manifesto."""

    if not shutil.which("ffmpeg"):
        raise SystemExit("ffmpeg e obrigatorio para gerar OGG/Vorbis")
    pokered = Path(pokered)
    out = Path(out)
    manifest = Path(manifest)
    if not (pokered / "audio" / "sfx").is_dir():
        raise SystemExit(f"pokered invalido: {pokered}")

    table = load_cry_table(pokered)
    species = load_species()
    stages = evolution_stages(species)
    out.mkdir(parents=True, exist_ok=True)

    entries: dict[str, dict] = {}
    for sp in species:
        slug = sp["slug"]
        index = int(sp["internalIndex"])
        if not 1 <= index <= len(table):
            raise SystemExit(f"indice interno invalido para {slug}: {index}")
        base, pitch, tempo = table[index - 1]
        source = pokered / "audio" / "sfx" / f"cry{base:02x}_1.asm"
        if not source.exists():
            source = source.with_name(f"cry{base:02x}_2.asm")
        if not source.exists():
            raise SystemExit(f"SFX ausente para {slug}: {source}")
        samples = gb_sound.render_cry(
            source.read_text(encoding="utf-8"), pitch, tempo
        )
        wav = out / f"cry_{slug}.wav"
        ogg = out / f"cry_{slug}.ogg"
        gb_sound.write_wav(wav, samples)
        _encode_ogg(wav, ogg, quality)
        types = sp.get("types") or ["NORMAL"]
        entries[f"cry_{slug}"] = {
            "asset": ogg.name,
            "kind": "cry",
            "format": "ogg",
            "codec": "vorbis",
            "sampleRate": gb_sound.SAMPLE_RATE,
            "channels": 1,
            "duration": round(len(samples) / gb_sound.SAMPLE_RATE, 3),
            "loop": False,
            "volume": 1.0,
            "priority": 90,
            "channel": "cry",
            "stage": stages.get(slug, 0),
            "form": types[0].lower(),
            "source": "pokered",
        }

    merge_manifest(entries, manifest)
    print(f"gritos Gen 1: {len(entries)} renderizados em {out}")
    return entries


def merge_manifest(entries: dict[str, dict], path: Path = MANIFEST) -> None:
    data = json.loads(path.read_text(encoding="utf-8"))
    data.setdefault("entries", {}).update(entries)
    path.write_text(
        json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )


def preserved_gen1_entries(path: Path = MANIFEST) -> dict[str, dict]:
    """Entradas de grito Gen 1 para sobreviver a uma regeracao sem pokered."""

    if not path.exists():
        return {}
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return {}
    return {
        key: value
        for key, value in (data.get("entries") or {}).items()
        if value.get("source") == "pokered"
    }


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--pokered",
        type=Path,
        default=os.environ.get("POKERED"),
        help="caminho do clone do pokered (ou variavel POKERED)",
    )
    parser.add_argument(
        "--quality", type=int, default=0, help="qualidade Vorbis (padrao 0)"
    )
    args = parser.parse_args()
    if not args.pokered:
        raise SystemExit("informe --pokered ou defina POKERED")
    render_gen1_cries(Path(args.pokered), quality=args.quality)


if __name__ == "__main__":
    main()
