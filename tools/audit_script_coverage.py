#!/usr/bin/env python3
"""Audita a cobertura das rotinas de texto do Red contra o pokered.

Percorre todas as entradas `dw_const label, TEXT_*` de
`/tmp/pokered/scripts/*.asm`, resolve os rótulos globais/externos e classifica
cada rotina como script vinculado, runtime, genérica (texto, treinador, item,
loja, enfermeira, troca, estático, PC, cabo) ou ausente. Gera o inventário em
ordem de jogo em `docs/evidencia/cobertura_scripts.md`.

Uma rotina `ausente` só é aceita quando o textId aparece justificado em
`docs/DECISOES.md` ou `docs/BUGS_ORIGINAIS.md` (na mesma linha, junto de termos
como "ausente", "não implementado", "fora do escopo" ou "ignorado").

Uso:
    python3 tools/audit_script_coverage.py --pokered /tmp/pokered [--check]
"""
from __future__ import annotations

import argparse
import json
import re
import sys
import unicodedata
from collections import Counter
from dataclasses import dataclass, field
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MAPS = ROOT / "assets/maps/gen1"
GEN1 = ROOT / "assets/data/gen1"
LIB = ROOT / "lib"
OUT = ROOT / "docs/evidencia/cobertura_scripts.md"
DECISOES = ROOT / "docs/DECISOES.md"
BUGS = ROOT / "docs/BUGS_ORIGINAIS.md"

# Rotinas atendidas pelo runtime por mapa/sprite, mesmo sem referência literal
# ao textId no Dart.
RUNTIME_SPECIAL_IDS = {
    "TEXT_SAFARIZONEGATE_SAFARI_ZONE_WORKER1",
    "TEXT_SAFARIZONEGATE_SAFARI_ZONE_WORKER1_1",
    "TEXT_SAFARIZONEGATE_SAFARI_ZONE_WORKER1_WOULD_YOU_LIKE_TO_JOIN",
    "TEXT_SAFARIZONEGATE_SAFARI_ZONE_WORKER1_LEAVING_EARLY",
    "TEXT_SAFARIZONEGATE_SAFARI_ZONE_WORKER1_GOOD_HAUL_COME_AGAIN",
    "TEXT_SAFARIZONEGATE_SAFARI_ZONE_WORKER2",
    "TEXT_POKEMONMANSION1F_SWITCH",
    "TEXT_POKEMONMANSION2F_SWITCH",
    "TEXT_POKEMONMANSION3F_SWITCH",
    "TEXT_POKEMONMANSIONB1F_SWITCH",
    "TEXT_POKEMONTOWER7F_GHOST",
}

ABSENCE_JUSTIFICATION_RE = re.compile(
    r"ausente|não implementad|nao implementad|não traduzid|nao traduzid|"
    r"fora do escopo|ignorad|congelad|adiad|deliberad",
    re.IGNORECASE,
)

TAG_PATTERNS: list[tuple[str, re.Pattern[str]]] = [
    ("battle", re.compile(
        r"TalkToTrainer|StartBattleScript|CheckFightingMapTrainers|"
        r"DisplayEnemyTrainerTextAndStartBattle"
    )),
    ("check", re.compile(
        r"\b(?:CheckEvent|CheckAndSetEvent|CheckAndResetEvent|"
        r"CheckEventReuseA|CheckEventReuseHL|CheckFacingObject|"
        r"CheckPlayerCoords|ArePlayerCoordsInArray)\b"
    )),
    ("set", re.compile(r"\b(?:SetEvent|ResetEvent|ResetEventReuseHL)\b")),
    ("yesno", re.compile(r"\bYesNoChoice\b")),
    ("giveitem", re.compile(r"\bGiveItem\b")),
    ("cry", re.compile(r"PlayCry")),
    ("dex", re.compile(
        r"\b(?:DisplayDexRating|ShowPokedex|DisplayPokedex|DexRating)\b"
    )),
    ("menu", re.compile(r"\b(?:LoadItemList|DisplayListMenuID)\b")),
    ("itemcheck", re.compile(
        r"\b(?:GetQuantityOfItemInBag|CheckBag)\b"
    )),
    ("badge", re.compile(r"wBeatGymFlags|BIT_[A-Z_]*BADGE")),
    ("displayid", re.compile(r"\bDisplayTextID\b")),
    ("joypad", re.compile(
        r"\b(?:SimulateJoypad|StartSimulatingJoypadStates|AutoWalk)\b"
    )),
    ("move", re.compile(r"\b(?:MovePlayer|ApplyMovement|NPC_MOVEMENT_)\b")),
    ("gfx", re.compile(r"\b(?:HideObject|ShowObject|DisplayDiploma)\b")),
    ("warp", re.compile(r"\b(?:Warp|warp)\w*")),
    ("random", re.compile(
        r"\b(?:Random|BattleRandom)\b|hRandom(?:Add|Sub)"
    )),
    ("facing", re.compile(
        r"wSpritePlayerStateData1FacingDirection|SPRITE_FACING|"
        r"FacingUp|PrintIfFacingUp"
    )),
    ("textid", re.compile(r"\bhTextID\b")),
    ("sound", re.compile(r"\b(?:PlaySound|PlayMusic|PlayCry|SFX_|sfx_)\w*")),
]

_CALL_RE = re.compile(r"\b(?:call|predef)\s+([A-Za-z_]\w*)")
_JUMP_RE = re.compile(
    r"\b(?:jr|jp)\s+(?:(?:z|nz|c|nc)\s*,\s*)?([A-Za-z_]\w*)"
)
_GLOBAL_LABEL_RE = re.compile(r"^([A-Za-z_]\w*):{1,2}\s*(.*)$")
_DW_CONST_RE = re.compile(
    r"^\s*dw_const\s+(\.?[A-Za-z_][\w.]*)\s*,\s*(TEXT_[A-Z0-9_]+)",
    re.MULTILINE,
)
_TEXT_ID_RE = re.compile(r"\bTEXT_[A-Z0-9_]+\b")

IGNORED_CODE_PREFIXES = (
    "text_",
    "text ",
    "text\t",
    "db ",
    "dw ",
    "sound_",
    "done",
    "line",
    "cont",
    "para",
    "page",
    "next",
    "dex ",
)
IGNORED_CALLS = {
    "z",
    "nz",
    "c",
    "nc",
    "PrintText",
    "TextScriptEnd",
    "EnableAutoTextBoxDrawing",
    "UpdateSprites",
    "Delay3",
    "DelayFrames",
    "PlaySound",
    "PlaySoundWaitForCurrent",
    "WaitForSoundToFinish",
    "PlayDefaultMusic",
}


@dataclass
class Entry:
    text_id: str
    label: str
    source_file: str
    file_order: int
    raw_body: str = ""
    body_found: bool = False
    category: str = ""
    note: str = ""
    tags: list[str] = field(default_factory=list)
    calls: list[str] = field(default_factory=list)


def _load_json(path: Path, default):
    if not path.is_file():
        return default
    return json.loads(path.read_text(encoding="utf-8"))


def _norm(value: str) -> str:
    text = unicodedata.normalize("NFKD", value)
    text = text.encode("ascii", "ignore").decode("ascii")
    return re.sub(r"[^a-z0-9]+", "", text.lower())


def _props(obj: dict) -> dict:
    out = {}
    for prop in obj.get("properties", []):
        if isinstance(prop, dict) and "name" in prop:
            out[str(prop["name"])] = prop.get("value")
    return out


def _strip_comment(line: str) -> str:
    return line.split(";", 1)[0].strip()


def _parse_asm_blocks(text: str) -> dict[str, str]:
    """Lê rótulos globais e mantém os locais dentro do corpo do global."""
    blocks: dict[str, str] = {}
    current: str | None = None
    body: list[str] = []
    for raw in text.splitlines():
        match = _GLOBAL_LABEL_RE.match(raw)
        if match:
            if current is not None:
                blocks[current] = "\n".join(body)
            current = match.group(1)
            body = []
            rest = _strip_comment(match.group(2))
            if rest:
                body.append(rest)
        elif current is not None:
            body.append(raw)
    if current is not None:
        blocks[current] = "\n".join(body)
    return blocks


def _load_external_blocks(pokered: Path) -> dict[str, str]:
    blocks: dict[str, str] = {}
    scripts = pokered / "scripts"
    for path in sorted(pokered.rglob("*.asm")):
        if scripts in path.parents:
            continue
        for label, body in _parse_asm_blocks(
            path.read_text(encoding="utf-8", errors="replace")
        ).items():
            blocks.setdefault(label, body)
    return blocks


def _load_maps():
    index = _load_json(MAPS / "index.json", [])
    refs: dict[str, list[tuple[int, int, str, dict]]] = {}
    map_static_ids: set[str] = set()
    map_name_to_order: dict[str, int] = {}
    for map_order, slug in enumerate(index):
        data = _load_json(MAPS / f"{slug}.json", {})
        if not isinstance(data, dict):
            continue
        names = [
            slug,
            str(data.get("name") or ""),
            str(data.get("displayName") or ""),
        ]
        for prop in data.get("properties", []):
            if (
                isinstance(prop, dict)
                and prop.get("name") in {"mapConst", "displayName"}
                and isinstance(prop.get("value"), str)
            ):
                names.append(prop["value"])
        for name in names:
            if name:
                map_name_to_order.setdefault(_norm(name), map_order)

        object_index = 0
        for layer in data.get("layers", []):
            if layer.get("type") != "objectgroup":
                continue
            for obj in layer.get("objects", []):
                object_index += 1
                props = _props(obj)
                text_id = props.get("textId")
                if not isinstance(text_id, str) or not text_id:
                    continue
                if props.get("staticSpecies"):
                    map_static_ids.add(text_id)
                refs.setdefault(text_id, []).append(
                    (map_order, object_index, slug, obj)
                )
    return refs, map_static_ids, map_name_to_order


def _load_bindings() -> dict[str, str]:
    doc = _load_json(GEN1 / "script_bindings.json", {})
    raw = doc.get("bindings", {})
    if not isinstance(raw, dict):
        return {}
    return {
        str(k): str(v)
        for k, v in raw.items()
        if isinstance(k, str) and isinstance(v, str)
    }


def _load_text_set(name: str, key: str, id_key: str = "textId") -> set[str]:
    doc = _load_json(GEN1 / name, {})
    raw = doc.get(key, [])
    if not isinstance(raw, list):
        return set()
    return {
        str(item[id_key])
        for item in raw
        if isinstance(item, dict) and isinstance(item.get(id_key), str)
    }


def _load_runtime_ids() -> set[str]:
    out: set[str] = set()
    for path in sorted(LIB.rglob("*.dart")):
        out.update(_TEXT_ID_RE.findall(path.read_text(encoding="utf-8")))
    return out


def _local_body(full_body: str, local: str) -> str | None:
    lines = full_body.splitlines()
    start = None
    for index, line in enumerate(lines):
        if re.match(rf"^\.{re.escape(local)}\s*:?\s*(?:;.*)?$", line.strip()):
            start = index + 1
            break
    if start is None:
        return None
    out: list[str] = []
    for line in lines[start:]:
        if re.match(r"^[A-Za-z_.]\w*:", line.strip()):
            break
        out.append(line)
    return "\n".join(out)


def _load_entries(pokered: Path) -> tuple[list[Entry], list[str]]:
    scripts = pokered / "scripts"
    entries: list[Entry] = []
    problems: list[str] = []
    file_blocks: list[tuple[str, dict[str, str], str]] = []

    files = sorted(scripts.glob("*.asm"))
    for file_order, path in enumerate(files):
        text = path.read_text(encoding="utf-8", errors="replace")
        blocks = _parse_asm_blocks(text)
        file_blocks.append((path.stem, blocks, text))
        for match in _DW_CONST_RE.finditer(text):
            label = match.group(1)
            text_id = match.group(2)
            body = blocks.get(label)
            entries.append(
                Entry(
                    text_id=text_id,
                    label=label,
                    source_file=path.stem,
                    file_order=file_order,
                    raw_body=body or "",
                    body_found=body is not None,
                )
            )

    script_lookup: dict[str, str] = {}
    for _, blocks, _ in file_blocks:
        for label, body in blocks.items():
            script_lookup.setdefault(label, body)

    missing = {e.label for e in entries if not e.body_found}
    if missing:
        external = _load_external_blocks(pokered)
        for entry in entries:
            if entry.body_found:
                continue
            body = script_lookup.get(entry.label)
            if body is None:
                body = external.get(entry.label)
            if body is not None:
                entry.raw_body = body
                entry.body_found = True

    # Rótulos locais usados como entrada (`Global.Local`): procura o corpo
    # global no próprio arquivo e recorta apenas o sub-rótulo.
    for entry in entries:
        if entry.body_found or "." not in entry.label:
            continue
        scope, _, local = entry.label.partition(".")
        ordered = sorted(
            file_blocks,
            key=lambda item: (item[0] != entry.source_file, item[0]),
        )
        for _, blocks, _ in ordered:
            body = blocks.get(scope)
            if not body:
                continue
            sub = _local_body(body, local)
            if sub is not None:
                entry.raw_body = sub
                entry.body_found = True
                break

    for entry in entries:
        if not entry.body_found:
            problems.append(
                f"corpo não localizado para {entry.text_id} "
                f"(rótulo {entry.label}, {entry.source_file}.asm)"
            )
    return entries, problems


def _code_lines(raw_body: str) -> list[str]:
    lines: list[str] = []
    for raw in raw_body.splitlines():
        code = _strip_comment(raw)
        if not code:
            continue
        if re.match(r"^[A-Za-z_.]\w*:\s*$", code):
            continue
        if re.match(r"^\.[A-Za-z_]\w*\s*$", code):
            continue
        if code.startswith(IGNORED_CODE_PREFIXES):
            continue
        lines.append(code)
    return lines


def _is_plain_text(raw_body: str) -> bool:
    if not raw_body.strip():
        return False
    for line in _code_lines(raw_body):
        if line in {"text_asm", "end", "ret"}:
            continue
        if re.match(r"^(?:jp\s+)?TextScriptEnd$", line):
            continue
        if re.match(r"^(?:call\s+PrintText)$", line):
            continue
        if re.match(r"^ld\s+hl,\s*\S+$", line):
            continue
        if re.match(r"^ld\s+de,\s*\S+$", line):
            continue
        return False
    return True


def _tags(raw_body: str) -> list[str]:
    tags: list[str] = []
    for name, pattern in TAG_PATTERNS:
        if pattern.search(raw_body):
            tags.append(name)
    return tags


def _helper_calls(raw_body: str) -> list[str]:
    calls: list[str] = []
    for name in _CALL_RE.findall(raw_body) + _JUMP_RE.findall(raw_body):
        if name in IGNORED_CALLS or name in calls:
            continue
        calls.append(name)
    return calls


def _classify(
    entry: Entry,
    bindings: dict[str, str],
    trades: set[str],
    prizes: set[str],
    runtime_ids: set[str],
    static_ids: set[str],
) -> tuple[str, str]:
    text_id = entry.text_id
    raw = entry.raw_body
    if text_id in bindings:
        return "ligado_script", f"script `{bindings[text_id]}`"
    if text_id in trades:
        return "generico_trade", "troca in-game"
    if text_id in prizes:
        return "ligado_premio", "lista de prêmios do Cassino"
    if entry.label == "PickUpItemText":
        return "generico_item", "rotina PickUpItemText"
    if "script_mart" in raw:
        return "generico_loja", "macro script_mart"
    if "script_pokecenter_nurse" in raw:
        return "generico_enfermeira", "macro script_pokecenter_nurse"
    if "script_cable_club_receptionist" in raw:
        return "nao_aplicavel_cabo", "macro script_cable_club_receptionist"
    if "script_bills_pc" in raw:
        return "generico_pc", "macro script_bills_pc"
    if text_id in runtime_ids:
        return "ligado_runtime", "referência literal no runtime"
    if text_id in RUNTIME_SPECIAL_IDS:
        return "ligado_runtime", "handler por mapa/sprite no runtime"
    if text_id in static_ids:
        return "generico_estatico", "objeto com staticSpecies"
    if "TalkToTrainer" in raw:
        return "generico_treinador", "helper TalkToTrainer"
    if _is_plain_text(raw):
        return "generico_texto_simples", "texto sem efeitos colaterais"
    return "ausente", ""


def _load_justifications() -> dict[str, str]:
    out: dict[str, str] = {}
    for path in (DECISOES, BUGS):
        if not path.is_file():
            continue
        for lineno, line in enumerate(
            path.read_text(encoding="utf-8").splitlines(), start=1
        ):
            if not ABSENCE_JUSTIFICATION_RE.search(line):
                continue
            for text_id in _TEXT_ID_RE.findall(line):
                out.setdefault(text_id, f"{path.name}:{lineno}")
    return out


def _format_origin(
    entry: Entry,
    refs: dict[str, list[tuple[int, int, str, dict]]],
) -> str:
    objects = refs.get(entry.text_id)
    if not objects:
        return f"aux:{entry.source_file}.asm"
    _, _, slug, obj = objects[0]
    origin = f"{slug}@{obj.get('x', 0)},{obj.get('y', 0)}"
    if len(objects) > 1:
        origin += f" (+{len(objects) - 1})"
    return origin


def _sort_key(
    entry: Entry,
    refs: dict[str, list[tuple[int, int, str, dict]]],
    map_name_to_order: dict[str, int],
) -> tuple:
    objects = refs.get(entry.text_id)
    if objects:
        map_order, object_index, _, _ = objects[0]
        return (map_order, 0, object_index, 0, entry.text_id)
    aux_map_order = map_name_to_order.get(_norm(entry.source_file))
    if aux_map_order is not None:
        return (aux_map_order, 1, 0, entry.file_order, entry.text_id)
    return (10**6, 1, 0, entry.file_order, entry.text_id)


def _absence_note(entry: Entry) -> str:
    parts: list[str] = []
    if entry.tags:
        parts.append("tags: " + ", ".join(entry.tags))
    if entry.calls:
        parts.append("chamadas: " + ", ".join(entry.calls))
    return " | ".join(parts) if parts else "sem tags/chamadas reconhecidas"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pokered", type=Path, required=True)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--out", type=Path, default=OUT)
    args = parser.parse_args()

    pokered = args.pokered
    if not (pokered / "scripts").is_dir():
        parser.error(f"diretório scripts/ não encontrado em {pokered}")

    entries, problems = _load_entries(pokered)
    errors: list[str] = list(problems)

    refs, static_ids, map_name_to_order = _load_maps()
    bindings = _load_bindings()
    trades = _load_text_set("trades.json", "trades")
    prizes = _load_text_set("prizes.json", "vendors")
    runtime_ids = _load_runtime_ids()
    justifications = _load_justifications()

    for entry in entries:
        category, note = _classify(
            entry,
            bindings,
            trades,
            prizes,
            runtime_ids,
            static_ids,
        )
        entry.category = category
        entry.note = note
        if category == "ausente":
            entry.tags = _tags(entry.raw_body)
            entry.calls = _helper_calls(entry.raw_body)
            justification = justifications.get(entry.text_id)
            if justification:
                entry.note = f"justificado em {justification}"
            else:
                entry.note = _absence_note(entry)
                errors.append(
                    f"{entry.source_file}: {entry.text_id} "
                    f"({entry.label}) ausente sem justificativa "
                    f"({_absence_note(entry)})"
                )

    entry_ids = {entry.text_id for entry in entries}
    map_only_ids = sorted(set(refs) - entry_ids)
    map_only_rows: list[tuple[str, str, str]] = []
    for text_id in map_only_ids:
        if text_id in runtime_ids:
            reason = "referência literal no runtime"
        elif text_id in RUNTIME_SPECIAL_IDS:
            reason = "handler por mapa/sprite no runtime"
        elif text_id in justifications:
            reason = f"justificado em {justifications[text_id]}"
        else:
            reason = "sem rotina no pokered e sem justificativa"
            errors.append(
                f"textId de mapa sem rotina no pokered: {text_id} ({reason})"
            )
        map_only_rows.append((text_id, reason, "sem rotina"))

    entries.sort(
        key=lambda entry: _sort_key(entry, refs, map_name_to_order)
    )
    counts = Counter(entry.category for entry in entries)
    total_aux = sum(1 for entry in entries if entry.text_id not in refs)
    total_map = len(entries) - total_aux
    unique_labels = len({entry.label for entry in entries})
    absent = [entry for entry in entries if entry.category == "ausente"]
    absent_justified = [
        entry for entry in absent if entry.note.startswith("justificado")
    ]
    absent_unjustified = [
        entry for entry in absent if not entry.note.startswith("justificado")
    ]

    lines = [
        "# Cobertura dos scripts de texto do Red",
        "",
        "Gerado por `python3 tools/audit_script_coverage.py "
        f"--pokered {pokered}`.",
        "",
        f"- Entradas `dw_const`: **{len(entries)}**.",
        f"- TextIds únicos: **{len(entry_ids)}**.",
        f"- Rótulos únicos: **{unique_labels}**.",
        f"- Entradas com objeto de mapa: **{total_map}**; auxiliares "
        f"sem objeto: **{total_aux}**.",
        f"- TextIds de mapa sem rotina no pokered: **{len(map_only_rows)}**.",
        f"- Corpos não resolvidos: **{len(problems)}**.",
        f"- Rotinas ausentes: **{len(absent)}** "
        f"({len(absent_justified)} justificadas, "
        f"{len(absent_unjustified)} sem justificativa).",
        f"- Divergências: **{len(errors)}**.",
        "",
        "## Cobertura por categoria",
        "",
        "| Categoria | Total |",
        "|---|---:|",
    ]
    for category, count in sorted(
        counts.items(), key=lambda item: (-item[1], item[0])
    ):
        lines.append(f"| `{category}` | {count} |")

    lines += [
        "",
        "## Critério de classificação",
        "",
        "- `ligado_script`: textId com vínculo em `script_bindings.json`.",
        "- `ligado_runtime`: textId referenciado no runtime Dart ou atendido "
        "por handler de mapa/sprite (Safari, Mansão, fantasma).",
        "- `ligado_premio`: vendedor de prêmios do Cassino.",
        "- `generico_treinador`: rotina que chama o helper `TalkToTrainer` "
        "(batalha e falas vêm de `trainer_instances.json`).",
        "- `generico_item`: rotina `PickUpItemText` (itens de mapa).",
        "- `generico_loja`: macro `script_mart`.",
        "- `generico_enfermeira`: macro `script_pokecenter_nurse`.",
        "- `nao_aplicavel_cabo`: macro `script_cable_club_receptionist` "
        "(link/cabo não existe no single-player).",
        "- `generico_trade`: troca in-game de `trades.json`.",
        "- `generico_estatico`: objeto com `staticSpecies` no mapa.",
        "- `generico_pc`: macro `script_bills_pc`.",
        "- `generico_texto_simples`: rotina sem efeitos colaterais além de "
        "exibir texto; usa as `lines` do mapa.",
        "- `ausente`: rotina com lógica não coberta; só passa com justificativa "
        "em `docs/DECISOES.md` ou `docs/BUGS_ORIGINAIS.md`.",
        "",
        "## TextIds de mapa sem rotina no pokered",
        "",
    ]
    if map_only_rows:
        lines += [
            "| TextId | Situação | Classificação |",
            "|---|---|---|",
        ]
        for text_id, reason, _ in map_only_rows:
            lines.append(f"| `{text_id}` | {reason} | sem rotina |")
    else:
        lines.append("Nenhum.")

    if absent_unjustified:
        lines += [
            "",
            "## Rotinas ausentes sem justificativa",
            "",
            "| Origem | TextId | Rótulo | Diagnóstico |",
            "|---|---|---|---|",
        ]
        for entry in absent_unjustified:
            lines.append(
                f"| {_format_origin(entry, refs)} | `{entry.text_id}` | "
                f"`{entry.label}` | {entry.note} |"
            )
    if absent_justified:
        lines += [
            "",
            "## Rotinas ausentes justificadas",
            "",
            "| Origem | TextId | Rótulo | Justificativa |",
            "|---|---|---|---|",
        ]
        for entry in absent_justified:
            lines.append(
                f"| {_format_origin(entry, refs)} | `{entry.text_id}` | "
                f"`{entry.label}` | {entry.note} |"
            )

    lines += [
        "",
        "## Inventário em ordem de jogo",
        "",
        "| # | Origem | TextId | Rótulo | Categoria | Notas |",
        "|---:|---|---|---|---|---|",
    ]
    for number, entry in enumerate(entries, start=1):
        note = entry.note if entry.note else "—"
        lines.append(
            f"| {number} | {_format_origin(entry, refs)} | "
            f"`{entry.text_id}` | `{entry.label}` | "
            f"`{entry.category}` | {note} |"
        )

    if errors:
        lines += ["", "## Falhas", ""]
        lines += [f"- {error}" for error in errors]

    report = "\n".join(lines) + "\n"
    if not args.check:
        args.out.parent.mkdir(parents=True, exist_ok=True)
        args.out.write_text(report, encoding="utf-8")

    if errors:
        for error in errors:
            print(error, file=sys.stderr)
        print(
            f"Cobertura dos scripts: FALHOU ({len(errors)} divergências, "
            f"{len(absent_unjustified)} ausentes sem justificativa)",
            file=sys.stderr,
        )
        return 1
    print(
        "Cobertura dos scripts: OK "
        f"({len(entries)} entradas, {len(absent)} ausentes justificadas)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
