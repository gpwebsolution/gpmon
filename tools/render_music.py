#!/usr/bin/env python3
"""Renderiza musicas do Pokemon Red a partir dos scripts do pokered.

O parser e a sintese ficam em ``tools/gb_music.py``. Este script escolhe as
faixas, grava WAV temporario, converte para OGG/Vorbis e separa intro/loop
para o backend de audio. Com ``--all`` ele substitui as trilhas genericas da
v1 pelas musicas reais do Red e atualiza o manifesto.

Uso:
    python3 tools/render_music.py --pokered /caminho/para/pokered --all
    python3 tools/render_music.py --pokered /caminho/para/pokered \
        --song titlescreen pallettown --out /tmp/music --split
"""

from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import tempfile
from pathlib import Path

import gb_music
import gb_sound

BASE = Path(__file__).resolve().parent.parent
OUT = BASE / "assets" / "audio"
MANIFEST = BASE / "assets" / "data" / "audio_manifest.json"

# ids usados pelo runtime -> script em audio/music/<song>.asm
TARGETS = {
    "bgm_title": "titlescreen",
    "bgm_world": "routes1",
    "bgm_city": "cities1",
    "bgm_forest": "dungeon2",
    "bgm_cave": "dungeon3",
    "bgm_league": "indigoplateau",
    "bgm_legendary": "finalbattle",
    "bgm_center": "pokecenter",
    "bgm_battle_wild": "wildbattle",
    "bgm_battle_trainer": "trainerbattle",
    "bgm_battle_leader": "gymleaderbattle",
    # Musicas exatas de data/maps/songs.asm (F50-T4).
    "bgm_pallettown": "pallettown",
    "bgm_cities2": "cities2",
    "bgm_celadon": "celadon",
    "bgm_cinnabar": "cinnabar",
    "bgm_cinnabarmansion": "cinnabarmansion",
    "bgm_dungeon1": "dungeon1",
    "bgm_gamecorner": "gamecorner",
    "bgm_gym": "gym",
    "bgm_lavender": "lavender",
    "bgm_oakslab": "oakslab",
    "bgm_pokemontower": "pokemontower",
    "bgm_routes2": "routes2",
    "bgm_routes3": "routes3",
    "bgm_routes4": "routes4",
    "bgm_safarizone": "safarizone",
    "bgm_silphco": "silphco",
    "bgm_ssanne": "ssanne",
    "bgm_vermilion": "vermilion",
    # Musicas de estado/eventos do Red (F50-T5).
    "bgm_bikeriding": "bikeriding",
    "bgm_surfing": "surfing",
    "bgm_hall_of_fame": "halloffame",
    "bgm_meeteviltrainer": "meeteviltrainer",
    "bgm_meetfemaletrainer": "meetfemaletrainer",
    "bgm_meetmaletrainer": "meetmaletrainer",
    "bgm_meetprofoak": "meetprofoak",
    "bgm_meetrival": "meetrival",
    "bgm_museumguy": "museumguy",
    "bgm_unusedsong": "unusedsong",
}

# Temas de vitoria sao jingles de uma passada (nao loopam no runtime).
VICTORY_TARGETS = {
    "bgm_victory_wild": "defeatedwildmon",
    "bgm_victory_trainer": "defeatedtrainer",
    "bgm_victory_leader": "defeatedgymleader",
}

# Outras musicas de uma passada (sem loop no manifesto).
ONESHOT_BGM_TARGETS = {
    **VICTORY_TARGETS,
    "bgm_intro_battle": "introbattle",
}

# Musicas curtas de evento/cura/créditos: tocam no canal de jingle.
JINGLE_TARGETS = {
    "jingle_heal": "pkmnhealed",
    "jingle_credits": "credits",
    "jingle_jigglypuff": "jigglypuffsong",
}

ALL_TARGETS = {**TARGETS, **ONESHOT_BGM_TARGETS, **JINGLE_TARGETS}

# Constantes MUSIC_* de constants/music_constants.asm -> asset do manifesto.
MUSIC_CONST_TARGETS = {
    "MUSIC_PALLET_TOWN": "bgm_pallettown",
    "MUSIC_CITIES1": "bgm_city",
    "MUSIC_CITIES2": "bgm_cities2",
    "MUSIC_CELADON": "bgm_celadon",
    "MUSIC_CINNABAR": "bgm_cinnabar",
    "MUSIC_CINNABAR_MANSION": "bgm_cinnabarmansion",
    "MUSIC_VERMILION": "bgm_vermilion",
    "MUSIC_LAVENDER": "bgm_lavender",
    "MUSIC_SS_ANNE": "bgm_ssanne",
    "MUSIC_SAFARI_ZONE": "bgm_safarizone",
    "MUSIC_ROUTES1": "bgm_world",
    "MUSIC_ROUTES2": "bgm_routes2",
    "MUSIC_ROUTES3": "bgm_routes3",
    "MUSIC_ROUTES4": "bgm_routes4",
    "MUSIC_INDIGO_PLATEAU": "bgm_league",
    "MUSIC_GYM": "bgm_gym",
    "MUSIC_POKECENTER": "bgm_center",
    "MUSIC_OAKS_LAB": "bgm_oakslab",
    "MUSIC_GAME_CORNER": "bgm_gamecorner",
    "MUSIC_DUNGEON1": "bgm_dungeon1",
    "MUSIC_DUNGEON2": "bgm_forest",
    "MUSIC_DUNGEON3": "bgm_cave",
    "MUSIC_POKEMON_TOWER": "bgm_pokemontower",
    "MUSIC_SILPH_CO": "bgm_silphco",
    "MUSIC_MEET_PROF_OAK": "bgm_meetprofoak",
    "MUSIC_MEET_RIVAL": "bgm_meetrival",
    "MUSIC_MUSEUM_GUY": "bgm_museumguy",
    "MUSIC_PKMN_HEALED": "jingle_heal",
    "MUSIC_BIKE_RIDING": "bgm_bikeriding",
    "MUSIC_SURFING": "bgm_surfing",
    "MUSIC_HALL_OF_FAME": "bgm_hall_of_fame",
    "MUSIC_JIGGLYPUFF_SONG": "jingle_jigglypuff",
    "MUSIC_INTRO_BATTLE": "bgm_intro_battle",
    "MUSIC_MEET_EVIL_TRAINER": "bgm_meeteviltrainer",
    "MUSIC_MEET_FEMALE_TRAINER": "bgm_meetfemaletrainer",
    "MUSIC_MEET_MALE_TRAINER": "bgm_meetmaletrainer",
    "MUSIC_CREDITS": "jingle_credits",
}

MIN_INTRO_SECONDS = 0.8


def _encode_ogg(wav: Path, ogg: Path, quality: int) -> int:
    args = [
        "ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
        "-i", str(wav),
        "-ar", str(gb_music.SAMPLE_RATE),
        "-ac", "1",
        "-c:a", "libvorbis",
        "-q:a", str(quality),
        str(ogg),
    ]
    subprocess.run(args, check=True)
    return ogg.stat().st_size


def _split(
    samples: list[float],
    loop_start: int,
    total_frames: int,
) -> tuple[list[float], list[float], bool]:
    """Devolve (intro, loop, tem_intro_propria)."""

    if 0 < loop_start < total_frames:
        cut = int(loop_start / total_frames * len(samples))
        return samples[:cut], samples[cut:], True
    # Sem intro no original: usa a cauda como turnaround, como na v1.
    count = max(1, int(MIN_INTRO_SECONDS * gb_music.SAMPLE_RATE))
    intro = list(samples[-count:]) if len(samples) > count else list(samples)
    fade = min(len(intro), int(0.03 * gb_music.SAMPLE_RATE))
    for i in range(fade):
        intro[i] *= i / fade
    return intro, list(samples), False


def render_track(
    pokered: Path,
    song: str,
    out: Path,
    *,
    asset_id: str | None = None,
    split: bool,
    quality: int,
    max_seconds: float | None,
    dry_run: bool,
) -> dict:
    source = pokered / "audio" / "music" / f"{song}.asm"
    if not source.is_file():
        raise SystemExit(f"musica nao encontrada: {source}")

    text = source.read_text(encoding="utf-8")
    channels = gb_music.parse_song(text, pokered)
    if not channels:
        raise SystemExit(f"sem canais em {source}")
    total_frames = max(channel.total_frames for channel in channels)
    loop_start = gb_music.song_loop_start(channels)
    looping = any(channel.loop_end is not None for channel in channels)
    duration = total_frames / gb_music.FRAME_RATE

    if max_seconds is not None and duration > max_seconds:
        total_frames = min(total_frames, int(max_seconds * gb_music.FRAME_RATE))
        duration = total_frames / gb_music.FRAME_RATE
        loop_start = min(loop_start, total_frames)

    info = {
        "song": song,
        "asset_id": asset_id,
        "duration": round(duration, 3),
        "loop_start": loop_start / gb_music.FRAME_RATE if looping else 0.0,
        "loop": looping,
        "split": bool(split and looping),
        "channels": [(ch.kind, len(ch.notes)) for ch in channels],
    }

    if dry_run:
        info["files"] = []
        info["bytes"] = 0
        return info

    samples = gb_music.render_channels(channels, total_frames)
    name = asset_id or song
    if split and looping:
        intro, loop, own_intro = _split(samples, loop_start, total_frames)
        parts = [("intro", intro), ("loop", loop)]
        info["introDuration"] = round(len(intro) / gb_music.SAMPLE_RATE, 3)
        info["loopDuration"] = round(len(loop) / gb_music.SAMPLE_RATE, 3)
        info["own_intro"] = own_intro
    else:
        parts = [("", samples)]

    out.mkdir(parents=True, exist_ok=True)
    total_bytes = 0
    info["files"] = []
    with tempfile.TemporaryDirectory(prefix="gbmusic-") as tmp:
        tmpdir = Path(tmp)
        for suffix, part in parts:
            if not part:
                continue
            filename = f"{name}{('_' + suffix) if suffix else ''}"
            wav = tmpdir / f"{filename}.wav"
            gb_sound.write_wav(wav, part)
            ogg = out / f"{filename}.ogg"
            total_bytes += _encode_ogg(wav, ogg, quality)
            info["files"].append(str(ogg))
    info["bytes"] = total_bytes
    return info


def _manifest_entry(info: dict, kind: str = "bgm") -> dict:
    asset_id = info["asset_id"]
    is_jingle = kind == "jingle"
    entry = {
        "asset": f"{asset_id}.ogg",
        "kind": kind,
        "format": "ogg",
        "codec": "vorbis",
        "sampleRate": gb_music.SAMPLE_RATE,
        "channels": 1,
        "duration": info["duration"],
        "loop": False,
        "volume": 1.0,
        "priority": 70 if is_jingle else 0,
        "channel": "jingle" if is_jingle else "bgm",
        "source": "pokered",
    }
    if info.get("split"):
        entry.update({
            "asset": f"{asset_id}_loop.ogg",
            "duration": info["loopDuration"],
            "loop": True,
            "intro": f"{asset_id}_intro.ogg",
            "introDuration": info["introDuration"],
        })
    return entry


def render_targets(
    pokered: Path,
    out: Path = OUT,
    manifest: Path = MANIFEST,
    *,
    only: list[str] | None = None,
    quality: int = 0,
    max_seconds: float | None = None,
    write_manifest: bool = True,
) -> dict[str, dict]:
    pokered = Path(pokered)
    out = Path(out)
    manifest = Path(manifest)
    all_targets = ALL_TARGETS
    targets = all_targets if not only else {k: all_targets[k] for k in only}
    entries: dict[str, dict] = {}
    for asset_id, song in targets.items():
        is_jingle = asset_id in JINGLE_TARGETS
        oneshot = is_jingle or asset_id in ONESHOT_BGM_TARGETS
        info = render_track(
            pokered,
            song,
            out,
            asset_id=asset_id,
            split=not oneshot,
            quality=quality,
            max_seconds=max_seconds,
            dry_run=False,
        )
        entries[asset_id] = _manifest_entry(
            info, "jingle" if is_jingle else "bgm"
        )
        if info.get("split"):
            print(
                f"{asset_id:18} <- {song:16} "
                f"{info['loopDuration']:7.2f}s loop, "
                f"intro {info['introDuration']:6.2f}s, "
                f"{info['bytes'] / 1000:.0f} kB"
            )
        else:
            print(
                f"{asset_id:18} <- {song:16} "
                f"{info['duration']:7.2f}s one-shot, "
                f"{info['bytes'] / 1000:.0f} kB"
            )
    if write_manifest:
        data = json.loads(manifest.read_text(encoding="utf-8"))
        data.setdefault("entries", {}).update(entries)
        manifest.write_text(
            json.dumps(data, ensure_ascii=False, indent=2) + "\n",
            encoding="utf-8",
        )
    return entries


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pokered", type=Path, required=True)
    parser.add_argument("--song", nargs="+", default=None)
    parser.add_argument(
        "--target",
        nargs="+",
        choices=sorted(ALL_TARGETS),
        default=None,
    )
    parser.add_argument("--all", action="store_true")
    parser.add_argument("--out", type=Path, default=OUT)
    parser.add_argument("--manifest", type=Path, default=None)
    parser.add_argument("--split", action="store_true", help="gera intro + loop")
    parser.add_argument("--quality", type=int, default=0)
    parser.add_argument("--max-seconds", type=float, default=None)
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()

    if not args.song and not args.target and not args.all:
        parser.error("use --song, --target ou --all")
    if args.song and (args.target or args.all):
        parser.error("--song nao pode ser combinado com --target/--all")
    if not shutil.which("ffmpeg") and not args.dry_run:
        raise SystemExit("ffmpeg e obrigatorio para gerar OGG/Vorbis")

    all_targets = ALL_TARGETS
    if args.all or args.target:
        if args.dry_run:
            targets = all_targets if args.all else {
                k: all_targets[k] for k in args.target
            }
            for asset_id, song in targets.items():
                is_jingle = asset_id in JINGLE_TARGETS
                oneshot = is_jingle or asset_id in ONESHOT_BGM_TARGETS
                info = render_track(
                    args.pokered,
                    song,
                    args.out,
                    asset_id=asset_id,
                    split=not oneshot,
                    quality=args.quality,
                    max_seconds=args.max_seconds,
                    dry_run=True,
                )
                print(
                    f"{asset_id:18} <- {song:16} {info['duration']:7.2f}s "
                    f"loop at {info['loop_start']:6.2f}s"
                )
        else:
            manifest = args.manifest
            if manifest is None and args.out.resolve() == OUT.resolve():
                manifest = MANIFEST
            if manifest is None:
                print("aviso: --out personalizado; manifesto nao atualizado")
            render_targets(
                args.pokered,
                args.out,
                manifest or (args.out / "audio_manifest.json"),
                only=None if args.all else args.target,
                quality=args.quality,
                max_seconds=args.max_seconds,
                write_manifest=manifest is not None,
            )
        return

    for song in args.song:
        info = render_track(
            args.pokered,
            song,
            args.out,
            split=args.split,
            quality=args.quality,
            max_seconds=args.max_seconds,
            dry_run=args.dry_run,
        )
        size = f"{info['bytes'] / 1000:.0f} kB" if info["bytes"] else "-"
        print(
            f"{info['song']:16} {info['duration']:7.2f}s "
            f"loop={info['loop']} at {info['loop_start']:6.2f}s "
            f"channels={info['channels']} size={size}"
        )


if __name__ == "__main__":
    main()
