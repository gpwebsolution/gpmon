#!/usr/bin/env python3
"""Audita o pacote de audio: manifesto, fidelidade ao Red, clipping e orcamento.

Uso:
    python3 tools/check_audio.py
    python3 tools/check_audio.py --pokered /tmp/pokered

Sem ``--pokered`` o script confere manifesto, arquivos, orcamento e (se houver
ffmpeg) pico/sample rate dos OGGs. Com ``--pokered`` tambem valida os mapas de
SFX, musicas e gritos contra o repositorio pret/pokered.
"""

from __future__ import annotations

import argparse
import ast
import array
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TOOLS = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOLS))

import render_cries  # noqa: E402
import render_music  # noqa: E402
import render_sfx  # noqa: E402

MANIFEST = ROOT / "assets" / "data" / "audio_manifest.json"
AUDIO = ROOT / "assets" / "audio"
SPECIES = ROOT / "assets" / "data" / "gen1" / "species.json"
BUDGET_BYTES = 12_000_000
MAX_PEAK = 0.9
PEAK_TOLERANCE = 0.001


def _load_entries() -> dict[str, dict]:
    data = json.loads(MANIFEST.read_text(encoding="utf-8"))
    return data.get("entries") or {}


def _decode_peak(path: Path) -> float:
    result = subprocess.run(
        [
            "ffmpeg", "-hide_banner", "-loglevel", "error",
            "-i", str(path), "-f", "f32le", "-acodec", "pcm_f32le", "-",
        ],
        capture_output=True,
        check=True,
    )
    samples = array.array("f")
    samples.frombytes(result.stdout)
    if not samples:
        return 0.0
    return max(max(samples), -min(samples))


def _probe(path: Path) -> tuple[int, int]:
    result = subprocess.run(
        [
            "ffprobe", "-v", "error", "-select_streams", "a:0",
            "-show_entries", "stream=sample_rate,channels",
            "-of", "json", str(path),
        ],
        capture_output=True,
        text=True,
        check=True,
    )
    stream = json.loads(result.stdout)["streams"][0]
    return int(stream["sample_rate"]), int(stream["channels"])


def _duplicate_literal_keys(path: Path, variable: str) -> list[str]:
    tree = ast.parse(path.read_text(encoding="utf-8"))
    duplicates: list[str] = []
    for node in ast.walk(tree):
        if not isinstance(node, ast.Assign):
            continue
        if not any(
            isinstance(target, ast.Name) and target.id == variable
            for target in node.targets
        ):
            continue
        if not isinstance(node.value, ast.Dict):
            continue
        seen: set[str] = set()
        for key in node.value.keys:
            if isinstance(key, ast.Constant) and isinstance(key.value, str):
                if key.value in seen:
                    duplicates.append(key.value)
                seen.add(key.value)
    return duplicates


def check_package(entries: dict[str, dict], decode: bool) -> list[str]:
    errors: list[str] = []
    files = sorted(
        path for path in AUDIO.iterdir() if path.suffix == ".ogg"
    )
    by_name = {path.name: path for path in files}
    referenced: set[str] = set()
    kind_counts: dict[str, int] = {}
    pokered_counts: dict[str, int] = {}
    total = sum(path.stat().st_size for path in files)

    for key, entry in entries.items():
        kind = entry.get("kind", "?")
        kind_counts[kind] = kind_counts.get(kind, 0) + 1
        if entry.get("source") == "pokered":
            pokered_counts[kind] = pokered_counts.get(kind, 0) + 1
        for field in ("asset", "intro"):
            name = entry.get(field)
            if not name:
                continue
            referenced.add(name)
            path = by_name.get(name)
            if path is None:
                errors.append(f"{key}: arquivo ausente {name}")
        if entry.get("source") == "pokered":
            if entry.get("sampleRate") != 16000:
                errors.append(f"{key}: source pokered deveria ser 16 kHz")

    orphans = sorted(set(by_name) - referenced)
    if orphans:
        errors.append(f"OGGs orfaos: {orphans}")
    if total > BUDGET_BYTES:
        errors.append(f"orcamento excedido: {total} > {BUDGET_BYTES} bytes")

    expected_kinds = {"cry": 151, "sfx": 93, "bgm": 42, "jingle": 7}
    if kind_counts != expected_kinds:
        errors.append(f"contagem por tipo inesperada: {kind_counts}")
    expected_pokered = expected_kinds
    if pokered_counts != expected_pokered:
        errors.append(f"contagem pokered inesperada: {pokered_counts}")

    species = json.loads(SPECIES.read_text(encoding="utf-8"))["species"]
    if len(species) != 151:
        errors.append(f"species.json tem {len(species)} especies, esperado 151")
    for sp in species:
        key = f"cry_{sp['slug']}"
        entry = entries.get(key)
        if not entry or entry.get("source") != "pokered":
            errors.append(f"grito Gen 1 ausente ou sem fonte: {key}")

    duplicates = _duplicate_literal_keys(TOOLS / "render_sfx.py", "SFX_TARGETS")
    if duplicates:
        errors.append(f"chaves duplicadas em SFX_TARGETS: {duplicates}")

    peaks: dict[str, float] = {}
    if decode:
        if not shutil.which("ffmpeg") or not shutil.which("ffprobe"):
            errors.append("ffmpeg/ffprobe ausente para auditar clipping")
        else:
            for key, entry in entries.items():
                name = entry["asset"]
                path = by_name.get(name)
                if path is None:
                    continue
                try:
                    peak = _decode_peak(path)
                    rate, channels = _probe(path)
                except Exception as exc:  # noqa: BLE001
                    errors.append(f"{name}: falha ao decodificar: {exc}")
                    continue
                peaks[name] = peak
                if peak > MAX_PEAK + PEAK_TOLERANCE:
                    errors.append(
                        f"{name}: pico {peak:.3f} > {MAX_PEAK:.2f}"
                    )
                if rate != entry.get("sampleRate"):
                    errors.append(
                        f"{name}: sample rate {rate} != {entry.get('sampleRate')}"
                    )
                if channels != 1:
                    errors.append(f"{name}: {channels} canais (esperado mono)")

    peak_text = (
        f"pico maximo {max(peaks.values()):.3f}" if peaks else "picos nao medidos"
    )
    print(
        f"audio: {len(entries)} entradas, {len(files)} OGGs, "
        f"{total} bytes ({total / 1_000_000:.2f} MB), {peak_text}"
    )
    print(f"tipos: {kind_counts}; pokered: {pokered_counts}")
    return errors


def check_sfx(pokered: Path, entries: dict[str, dict]) -> list[str]:
    errors: list[str] = []
    headers = set()
    for path in sorted((pokered / "audio" / "headers").glob("sfxheaders*.asm")):
        for line in path.read_text(encoding="utf-8").splitlines():
            line = line.split(";", 1)[0]
            for match in re.finditer(r"\b(SFX_[A-Za-z0-9_]+)\s*::?", line):
                headers.add(match.group(1))

    targets = dict(render_sfx.SFX_TARGETS)
    jingles = dict(render_sfx.JINGLE_SFX_TARGETS)
    if len(targets) != 93:
        errors.append(f"SFX_TARGETS tem {len(targets)} chaves, esperado 93")
    if len(jingles) != 4:
        errors.append(f"JINGLE_SFX_TARGETS tem {len(jingles)}, esperado 4")
    for target, symbol in {**targets, **jingles}.items():
        if symbol not in headers:
            errors.append(f"{target}: {symbol} ausente nos sfxheaders")

    manifest_sfx = {
        key for key, value in entries.items() if value.get("kind") == "sfx"
    }
    if manifest_sfx != set(targets):
        errors.append(
            "manifesto sfx difere de SFX_TARGETS: "
            f"faltando={sorted(set(targets) - manifest_sfx)} "
            f"extra={sorted(manifest_sfx - set(targets))}"
        )
    for key in jingles:
        entry = entries.get(key)
        if not entry or entry.get("source") != "pokered":
            errors.append(f"jingle SFX ausente/sem fonte: {key}")
    return errors


def check_music(pokered: Path, entries: dict[str, dict]) -> list[str]:
    errors: list[str] = []
    targets = dict(render_music.ALL_TARGETS)
    if len(targets) != 45:
        errors.append(
            f"ALL_TARGETS tem {len(targets)} chaves, esperado 45"
        )
    songs = {path.stem for path in (pokered / "audio" / "music").glob("*.asm")}
    # `finalbattle.asm` só era usado pela trilha lendária extra (removida em 4.3).
    unmapped = {"finalbattle"}
    mapped = set(targets.values())
    if mapped != songs - unmapped:
        errors.append(
            "mapa de musicas difere de audio/music/*.asm: "
            f"faltando={sorted((songs - unmapped) - mapped)} "
            f"extra={sorted(mapped - (songs - unmapped))}"
        )
    for key, song in targets.items():
        if not (pokered / "audio" / "music" / f"{song}.asm").is_file():
            errors.append(f"{key}: fonte ausente audio/music/{song}.asm")
        entry = entries.get(key)
        if not entry:
            errors.append(f"{key}: ausente no manifesto")
            continue
        expected_kind = (
            "jingle" if key in render_music.JINGLE_TARGETS else "bgm"
        )
        if entry.get("kind") != expected_kind:
            errors.append(f"{key}: kind {entry.get('kind')} != {expected_kind}")
        if entry.get("source") != "pokered":
            errors.append(f"{key}: sem source pokered")

    constants_text = (
        pokered / "constants" / "music_constants.asm"
    ).read_text(encoding="utf-8")
    constants = set(re.findall(r"\bMUSIC_[A-Z0-9_]+\b", constants_text))
    for constant, asset_id in render_music.MUSIC_CONST_TARGETS.items():
        if constant not in constants:
            errors.append(f"{constant}: ausente em music_constants.asm")
        if asset_id not in entries:
            errors.append(f"{constant}: asset {asset_id} ausente no manifesto")
    return errors


def check_cries(pokered: Path, entries: dict[str, dict]) -> list[str]:
    errors: list[str] = []
    table = render_cries.load_cry_table(pokered)
    if len(table) != 190:
        errors.append(f"CryData tem {len(table)} entradas, esperado 190")
    species = render_cries.load_species()
    if len(species) != 151:
        errors.append(f"especies Gen 1: {len(species)}, esperado 151")
    for sp in species:
        slug = sp["slug"]
        index = int(sp["internalIndex"])
        if not 1 <= index <= len(table):
            errors.append(f"{slug}: internalIndex {index} fora da CryData")
            continue
        base, pitch, tempo = table[index - 1]
        source = pokered / "audio" / "sfx" / f"cry{base:02x}_1.asm"
        if not source.is_file():
            source = source.with_name(f"cry{base:02x}_2.asm")
        if not source.is_file():
            errors.append(f"{slug}: script cry{base:02x} ausente")
            continue
        samples = render_cries.gb_sound.render_cry(
            source.read_text(encoding="utf-8"), pitch, tempo
        )
        expected = round(len(samples) / render_cries.gb_sound.SAMPLE_RATE, 3)
        entry = entries.get(f"cry_{slug}")
        if not entry:
            errors.append(f"cry_{slug}: ausente no manifesto")
            continue
        if abs(float(entry["duration"]) - expected) > 0.001:
            errors.append(
                f"cry_{slug}: duracao {entry['duration']} != {expected}"
            )
    return errors


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pokered", type=Path)
    parser.add_argument(
        "--no-decode",
        action="store_true",
        help="pula a decodificacao dos OGGs (nao verifica clipping)",
    )
    args = parser.parse_args()

    entries = _load_entries()
    errors = check_package(entries, decode=not args.no_decode)
    if args.pokered is not None:
        pokered = args.pokered
        if not (pokered / "audio" / "sfx").is_dir():
            errors.append(f"pokered invalido: {pokered}")
        else:
            errors += check_sfx(pokered, entries)
            errors += check_music(pokered, entries)
            errors += check_cries(pokered, entries)
    if errors:
        for error in errors:
            print(f"ERRO: {error}")
        raise SystemExit(1)
    print("audio OK")


if __name__ == "__main__":
    main()
