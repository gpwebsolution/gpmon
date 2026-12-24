#!/usr/bin/env python3
"""Audita falas de NPCs e placas dos 222 mapas Gen 1.

Falha quando um NPC interativo ou uma placa fica sem texto e sem um handler
explícito de runtime/script. Grava o relatório em `docs/evidencia/npc_text.md`.

Uso:
    python3 tools/audit_npc_text.py [--check]
"""
from __future__ import annotations

import argparse
import json
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MAPS = ROOT / "assets/maps/gen1"
BINDINGS = ROOT / "assets/data/gen1/script_bindings.json"
TRADES = ROOT / "assets/data/gen1/trades.json"
TRAINER_INSTANCES = ROOT / "assets/data/gen1/trainer_instances.json"
SILENT_NPCS = ROOT / "assets/data/gen1/silent_npcs.json"
OUT = ROOT / "docs/evidencia/npc_text.md"

# Placas sem texto no Red atendidas diretamente pelo runtime.
RUNTIME_SIGN_TEXT_IDS = {
    "TEXT_CELADONMARTELEVATOR",
    "TEXT_GAMECORNERPRIZEROOM_PRIZE_VENDOR_1",
    "TEXT_GAMECORNERPRIZEROOM_PRIZE_VENDOR_2",
    "TEXT_GAMECORNERPRIZEROOM_PRIZE_VENDOR_3",
}

# NPCs sem texto no Red, mas com handler de runtime ou efeito fora do diálogo.
RUNTIME_NPC_TEXT_IDS = {
    "TEXT_MTMOONPOKECENTER_CLIPBOARD",
    "TEXT_ROUTE23_GUARD1",
    "TEXT_ROUTE23_GUARD2",
    "TEXT_POKEMONTOWER7F_GHOST",
    "TEXT_POWERPLANT_VOLTORB1",
    "TEXT_POWERPLANT_VOLTORB2",
}

BUILTIN_NPC_ROLES = {"shop", "pc", "dex", "nurse", "prof", "trigger", "pokeball"}


def _props(obj: dict) -> dict:
    out = {}
    for prop in obj.get("properties", []):
        if isinstance(prop, dict) and "name" in prop:
            out[str(prop["name"])] = prop.get("value")
    return out


def _load_json(path: Path, default):
    if not path.is_file():
        return default
    return json.loads(path.read_text(encoding="utf-8"))


def _text(value: object) -> str:
    return value.strip() if isinstance(value, str) else ""


def _has_lines(value: object) -> bool:
    if _text(value):
        return True
    if isinstance(value, list):
        return any(_text(line) for line in value)
    return False


def _silent_npc_justifications() -> dict[tuple[str, str], str]:
    doc = _load_json(SILENT_NPCS, {})
    out: dict[tuple[str, str], str] = {}
    for entry in doc.get("npcs", []):
        if not isinstance(entry, dict):
            continue
        map_id = entry.get("mapId")
        text_id = entry.get("textId")
        justification = entry.get("justification")
        if not all(isinstance(v, str) and v.strip() for v in (map_id, text_id, justification)):
            continue
        out[(map_id.strip(), text_id.strip())] = f"silent_npcs: {justification.strip()}"
    return out


def _npc_justification(
    map_id: str,
    npc: dict,
    bindings: set[str],
    trade_ids: set[str],
    trainer_ready: bool,
    silent_npcs: dict[tuple[str, str], str] | None = None,
) -> str | None:
    text_id = str(npc.get("textId") or "")
    role = str(npc.get("role") or "talk")
    script = str(npc.get("script") or "")
    sprite = str(npc.get("originalSprite") or "")
    if silent_npcs and (map_id, text_id) in silent_npcs:
        return silent_npcs[(map_id, text_id)]
    if script:
        return "script explícito"
    if text_id and text_id in bindings:
        return "script vinculado ao textId"
    if role in BUILTIN_NPC_ROLES:
        return f"role {role}"
    if role == "trainer":
        if trainer_ready and npc.get("trainerId"):
            return "batalha de treinador (fallback)"
        return None
    if text_id and text_id in trade_ids:
        return "troca in-game"
    if text_id in RUNTIME_NPC_TEXT_IDS:
        return "handler de runtime"
    if text_id.endswith("_LINK_RECEPTIONIST") or sprite == "SPRITE_CLIPBOARD":
        return "handler de runtime"
    if sprite in ("SPRITE_BOULDER", "SPRITE_GHOST", "SPRITE_SNORLAX"):
        return f"interação {sprite}"
    if npc.get("staticSpecies"):
        return "encontro estático"
    # Handlers já existentes para guardas/auxiliares mesmo que o mapa venha a
    # perder o texto por regeneração.
    if text_id.startswith("TEXT_ROUTE23_") or text_id in {
        "TEXT_DAYCARE_GENTLEMAN",
        "TEXT_CELADONMARTROOF_LITTLE_GIRL",
    }:
        return "handler de runtime"
    _ = map_id
    return None


def _trainer_ids() -> set[str]:
    doc = _load_json(TRAINER_INSTANCES, {})
    out: set[str] = set()
    for entry in doc.get("trainers", []):
        if not isinstance(entry, dict):
            continue
        trainer_id = entry.get("id")
        if isinstance(trainer_id, str) and trainer_id:
            out.add(trainer_id)
            continue
        event = entry.get("event")
        if isinstance(event, str) and event:
            out.add(event.lower())
            continue
        map_id = entry.get("mapId")
        if not map_id and isinstance(entry.get("map"), str):
            map_id = entry["map"].lower()
        if map_id:
            out.add(f"trainer_{map_id}_{entry.get('x', 0)}_{entry.get('y', 0)}")
    return out


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()

    bindings_doc = _load_json(BINDINGS, {})
    bindings = {
        str(k) for k in bindings_doc.get("bindings", {}).keys()
        if isinstance(k, str)
    }
    trades_doc = _load_json(TRADES, {})
    trade_ids = {
        str(t.get("textId"))
        for t in trades_doc.get("trades", [])
        if isinstance(t, dict) and t.get("textId")
    }
    trainer_ids = _trainer_ids()
    silent_npcs = _silent_npc_justifications()

    errors: list[str] = []
    reasons: Counter[str] = Counter()
    maps = 0
    npc_count = 0
    with_text = 0
    justified = 0
    signs = 0
    signs_text = 0
    signs_runtime = 0
    empty_rows: list[tuple[str, str, str, str]] = []

    for path in sorted(MAPS.glob("*.json")):
        data = json.loads(path.read_text(encoding="utf-8"))
        if not isinstance(data, dict) or data.get("type") != "map":
            continue
        maps += 1
        map_id = str(data.get("id") or path.stem)
        for layer in data.get("layers", []):
            if layer.get("type") != "objectgroup":
                continue
            for obj in layer.get("objects", []):
                kind = obj.get("type")
                if kind == "sign":
                    signs += 1
                    props = _props(obj)
                    text = _text(props.get("text"))
                    text_id = str(props.get("textId") or "")
                    if text:
                        signs_text += 1
                    elif (
                        text_id in RUNTIME_SIGN_TEXT_IDS
                        or text_id in bindings
                    ):
                        signs_runtime += 1
                    else:
                        errors.append(
                            f"{map_id}: placa {obj.get('name')} "
                            f"({text_id or 'sem textId'}) sem texto"
                        )
                elif kind == "npc":
                    npc_count += 1
                    props = _props(obj)
                    npc = {
                        "textId": props.get("textId"),
                        "role": props.get("role"),
                        "script": props.get("script"),
                        "originalSprite": props.get("originalSprite"),
                        "staticSpecies": props.get("staticSpecies"),
                        "trainerId": props.get("trainer"),
                    }
                    if _has_lines(props.get("lines")):
                        with_text += 1
                        continue
                    reason = _npc_justification(
                        map_id,
                        npc,
                        bindings,
                        trade_ids,
                        bool(npc["trainerId"] in trainer_ids),
                        silent_npcs,
                    )
                    if reason is None:
                        errors.append(
                            f"{map_id}: NPC {obj.get('name')} "
                            f"({props.get('textId') or 'sem textId'}) sem fala"
                        )
                    else:
                        justified += 1
                        reasons[reason] += 1
                        empty_rows.append(
                            (
                                map_id,
                                str(props.get("textId") or obj.get("name") or ""),
                                str(props.get("role") or "talk"),
                                reason,
                            )
                        )

    lines = [
        "# Falas de NPCs e placas (hotfix)",
        "",
        "Gerado por `python3 tools/audit_npc_text.py`.",
        "",
        f"- Mapas auditados: **{maps}**.",
        f"- NPCs: **{npc_count}** ({with_text} com falas próprias, "
        f"{justified} sem texto justificados por handler/script).",
        f"- Placas: **{signs}** ({signs_text} com texto, "
        f"{signs_runtime} resolvidas por handler/script).",
        f"- Interações sem fala e sem justificativa: **{len(errors)}**.",
        "",
        "## Justificativas para NPCs sem texto no mapa",
        "",
        "| Mapa | TextId / objeto | Role | Justificativa |",
        "|---|---|---|---|",
    ]
    for map_id, text_id, role, reason in empty_rows:
        lines.append(f"| `{map_id}` | `{text_id}` | {role} | {reason} |")
    lines += ["", "## Resumo das justificativas", "", "| Motivo | Total |", "|---|---:|"]
    for reason, count in sorted(reasons.items(), key=lambda r: (-r[1], r[0])):
        lines.append(f"| {reason} | {count} |")
    if errors:
        lines += ["", "## Falhas", ""]
        lines += [f"- {error}" for error in errors]
    if not args.check:
        OUT.parent.mkdir(parents=True, exist_ok=True)
        OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")

    if errors:
        for error in errors:
            print(error, file=sys.stderr)
        print(f"Auditoria de falas: FALHOU ({len(errors)} erros)", file=sys.stderr)
        return 1
    print(
        "Auditoria de falas: OK "
        f"({maps} mapas, {npc_count} NPCs, {signs} placas)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
