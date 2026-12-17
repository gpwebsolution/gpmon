#!/usr/bin/env python3
"""Gera os SFX fieis do Pokemon Red (OGG/Vorbis) a partir do pokered.

Uso: python3 tools/render_sfx.py --pokered CAMINHO [--target ID ...] [--all]
"""

from __future__ import annotations

import argparse
import json
import os
import subprocess
import tempfile
from pathlib import Path

import gb_sound
from gb_music import FRAME_RATE, SAMPLE_RATE
from gb_sfx import SfxLibrary

BASE = Path(__file__).resolve().parent
DEFAULT_OUT = BASE.parent / "assets" / "audio"
DEFAULT_MANIFEST = BASE.parent / "assets" / "data" / "audio_manifest.json"

SFX_TARGETS = {
    # menu, mundo e interface
    "sfx_select": "SFX_Press_AB_2",
    "sfx_cancel": "SFX_Press_AB_2",
    "sfx_cursor": "SFX_Start_Menu_1",
    "sfx_move": "SFX_Arrow_Tiles_1",
    "sfx_menu_error": "SFX_Denied_1",
    "sfx_save": "SFX_Save_1",
    "sfx_buy": "SFX_Purchase_1",
    "sfx_coin": "SFX_Tink_1",
    "sfx_heal": "SFX_Heal_HP_1",
    "sfx_switch": "SFX_Switch_1",
    "sfx_warp": "SFX_Teleport_Enter1_1",
    "sfx_alert": "SFX_Battle_09",
    "sfx_encounter": "SFX_Trainer_Appeared",
    "sfx_levelup": "SFX_Level_Up",
    "sfx_evolve": "SFX_Get_Item2_1",
    "sfx_shiny": "SFX_Tink_2",
    "sfx_fail": "SFX_Denied_1",
    "sfx_low_hp": "SFX_Poisoned_3",
    # mundo, itens e sistemas do Red
    "sfx_collision": "SFX_Collision_1",
    "sfx_ledge": "SFX_Ledge_1",
    "sfx_strength": "SFX_Push_Boulder_1",
    "sfx_cut": "SFX_Cut_1",
    "sfx_door_enter": "SFX_Go_Inside_1",
    "sfx_door_exit": "SFX_Go_Outside_1",
    "sfx_run": "SFX_Run",
    "sfx_item": "SFX_Get_Item1_1",
    "sfx_item_2": "SFX_Get_Item2_1",
    "sfx_key_item": "SFX_Get_Key_Item_1",
    "sfx_badge": "SFX_Get_Item1_1",
    "sfx_dex_added": "SFX_Dex_Page_Added",
    "sfx_pc_on": "SFX_Turn_On_PC_1",
    "sfx_pc_off": "SFX_Turn_Off_PC_1",
    "sfx_pc_enter": "SFX_Enter_PC_1",
    "sfx_pc_exchange": "SFX_Withdraw_Deposit_1",
    "sfx_swap": "SFX_Swap_1",
    "sfx_heal_ailment": "SFX_Heal_Ailment_1",
    "sfx_healing_machine": "SFX_Healing_Machine_1",
    "sfx_teleport_exit": "SFX_Teleport_Exit1_1",
    "sfx_teleport_enter": "SFX_Teleport_Enter2_1",
    "sfx_fly": "SFX_Fly_1",
    "sfx_trade": "SFX_Trade_Machine_1",
    "sfx_shrink": "SFX_Shrink_1",
    "sfx_faint_thud": "SFX_Faint_Thud",
    "sfx_pokeflute": "SFX_Pokeflute",
    "sfx_safari_pa": "SFX_Safari_Zone_PA",
    "sfx_ss_anne_horn": "SFX_SS_Anne_Horn_1",
    "sfx_pokedex_rating": "SFX_Pokedex_Rating_1",
    "sfx_slots_spin": "SFX_Slots_New_Spin",
    "sfx_slots_stop": "SFX_Slots_Stop_Wheel",
    "sfx_slots_reward": "SFX_Slots_Reward",
    "sfx_shooting_star": "SFX_Shooting_Star",
    # batalha e status
    "sfx_attack": "SFX_Battle_09",
    "sfx_hit": "SFX_Damage",
    "sfx_hit_normal": "SFX_Damage",
    "sfx_hit_super": "SFX_Super_Effective",
    "sfx_hit_weak": "SFX_Not_Very_Effective",
    "sfx_crit": "SFX_Super_Effective",
    "sfx_miss": "SFX_Battle_0B",
    "sfx_faint": "SFX_Faint_Fall",
    "sfx_stat_up": "SFX_Battle_32",
    "sfx_stat_down": "SFX_Battle_31",
    "sfx_status": "SFX_Battle_21",
    "sfx_status_poison": "SFX_Poisoned_1",
    "sfx_status_burn": "SFX_Battle_19",
    "sfx_status_paralysis": "SFX_Battle_2F",
    "sfx_status_sleep": "SFX_Battle_1C",
    "sfx_status_freeze": "SFX_Battle_28",
    "sfx_capture": "SFX_Caught_Mon",
    "sfx_throw": "SFX_Ball_Toss",
    "sfx_shake": "SFX_Battle_0C",
    "sfx_ball_throw": "SFX_Ball_Toss",
    "sfx_ball_open": "SFX_Ball_Poof",
    "sfx_ball_shake": "SFX_Battle_0B",
    "sfx_ball_click": "SFX_Press_AB_1",
    "sfx_ball_break": "SFX_Battle_0C",
    "sfx_ball_success": "SFX_Tink_2",
    # categorias de golpe usadas por move_anims.json
    "sfx_move": "SFX_Arrow_Tiles_1",
    "sfx_move_contact": "SFX_Super_Effective",
    "sfx_move_fire": "SFX_Battle_19",
    "sfx_move_water": "SFX_Battle_24",
    "sfx_move_grass": "SFX_Vine_Whip",
    "sfx_move_electric": "SFX_Battle_2F",
    "sfx_move_ice": "SFX_Battle_28",
    "sfx_move_fighting": "SFX_Battle_23",
    "sfx_move_poison": "SFX_Battle_0F",
    "sfx_move_ground": "SFX_Battle_29",
    "sfx_move_flying": "SFX_Battle_12",
    "sfx_move_psychic": "SFX_Psychic_M",
    "sfx_move_bug": "SFX_Battle_1B",
    "sfx_move_rock": "SFX_Battle_14",
    "sfx_move_ghost": "SFX_Battle_09",
    "sfx_move_dragon": "SFX_Battle_29",
    "sfx_move_status": "SFX_Battle_21",
    "sfx_move_multi": "SFX_Doubleslap",
    "sfx_move_quick": "SFX_Battle_25",
}

# Jingles de evento que sao SFX originais do Red tocados no canal de jingle.
JINGLE_SFX_TARGETS = {
    "jingle_levelup": "SFX_Level_Up",
    "jingle_capture": "SFX_Caught_Mon",
    "jingle_key": "SFX_Get_Key_Item_1",
    "jingle_badge": "SFX_Get_Item1_1",
}


def _encode_ogg(samples: list[float], path: Path, quality: str = "4") -> None:
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        wav_path = Path(tmp.name)
    try:
        gb_sound.write_wav(wav_path, samples)
        subprocess.run(
            [
                "ffmpeg", "-y", "-loglevel", "error", "-i", str(wav_path),
                "-c:a", "libvorbis", "-q:a", quality, "-ar", str(SAMPLE_RATE),
                "-ac", "1", str(path),
            ],
            check=True,
        )
    finally:
        wav_path.unlink(missing_ok=True)


def _update_manifest(
    manifest_path: Path,
    updates: dict[str, dict],
) -> None:
    with manifest_path.open(encoding="utf-8") as handle:
        data = json.load(handle)
    entries = data.setdefault("entries", {})
    for asset_id, value in updates.items():
        entry = entries.setdefault(asset_id, {})
        entry.update(value)
    with manifest_path.open("w", encoding="utf-8") as handle:
        json.dump(data, handle, ensure_ascii=False, indent=2)
        handle.write("\n")


def render_sfx_targets(
    pokered: str | Path,
    out: str | Path = DEFAULT_OUT,
    manifest: str | Path = DEFAULT_MANIFEST,
    targets: list[str] | None = None,
    quality: str = "4",
    write_manifest: bool = True,
) -> dict[str, dict]:
    out_path = Path(out)
    manifest_path = Path(manifest)
    out_path.mkdir(parents=True, exist_ok=True)
    library = SfxLibrary(pokered)
    if targets is not None:
        requested = targets
    else:
        requested = [*SFX_TARGETS, *JINGLE_SFX_TARGETS]
    updates: dict[str, dict] = {}
    for asset_id in requested:
        is_jingle = asset_id in JINGLE_SFX_TARGETS
        if is_jingle:
            source = JINGLE_SFX_TARGETS[asset_id]
        elif asset_id in SFX_TARGETS:
            source = SFX_TARGETS[asset_id]
        else:
            raise SystemExit(f"SFX alvo desconhecido: {asset_id}")
        samples, frames = library.render(source)
        asset = f"{asset_id}.ogg"
        _encode_ogg(samples, out_path / asset, quality)
        updates[asset_id] = {
            "asset": asset,
            "kind": "jingle" if is_jingle else "sfx",
            "format": "ogg",
            "codec": "vorbis",
            "sampleRate": SAMPLE_RATE,
            "channels": 1,
            "duration": round(frames / FRAME_RATE, 3),
            "loop": False,
            "channel": "jingle" if is_jingle else "sfx",
            "source": "pokered",
        }
    if write_manifest:
        _update_manifest(manifest_path, updates)
    return updates


def main(argv=None) -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pokered", default=os.environ.get("POKERED"))
    parser.add_argument("--out", default=str(DEFAULT_OUT))
    parser.add_argument("--manifest", default=str(DEFAULT_MANIFEST))
    parser.add_argument("--target", action="append", dest="targets")
    parser.add_argument("--all", action="store_true")
    parser.add_argument("--quality", default="4")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args(argv)
    if not args.pokered:
        raise SystemExit("Informe --pokered CAMINHO (ou POKERED).")
    if not Path(args.pokered, "audio", "sfx").is_dir():
        raise SystemExit(f"pokered invalido: {args.pokered}")
    targets = args.targets
    if args.all or not targets:
        targets = [*SFX_TARGETS, *JINGLE_SFX_TARGETS]
    if args.dry_run:
        library = SfxLibrary(args.pokered)
        for asset_id in targets:
            source = JINGLE_SFX_TARGETS.get(asset_id, SFX_TARGETS.get(asset_id))
            if source is None:
                raise SystemExit(f"SFX alvo desconhecido: {asset_id}")
            samples, frames = library.render(source)
            peak = max((abs(v) for v in samples), default=0.0)
            print(
                f"{asset_id}: {source} "
                f"{frames / FRAME_RATE:.3f}s peak={peak:.3f}"
            )
        return
    updates = render_sfx_targets(
        args.pokered,
        args.out,
        args.manifest,
        targets=targets,
        quality=args.quality,
    )
    print(f"{len(updates)} SFX gerados em {Path(args.out).resolve()}")


if __name__ == "__main__":
    main()
