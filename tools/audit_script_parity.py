#!/usr/bin/env python3
"""Audita scripts de evento, vínculos e referências contra o pokered.

Valida os scripts de `assets/scripts/gen1/`, o índice de vínculos
`script_bindings.json` e todas as referências de comandos (itens, espécies,
treinadores, mapas/warps, lojas e áudio) contra os dados Gen 1 e, com
`--pokered`, contra os rótulos de texto do disassembly. Grava o relatório em
`docs/evidencia/paridade_scripts.md`.

Uso:
    python3 tools/audit_script_parity.py --pokered /tmp/pokered [--check]
"""
from __future__ import annotations

import argparse
import json
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import build_data_from_pokered as data_src  # noqa: E402

SCRIPTS = ROOT / "assets/scripts/gen1"
MAPS = ROOT / "assets/maps/gen1"
GEN1 = ROOT / "assets/data/gen1"
AUDIO = ROOT / "assets/data/audio_manifest.json"
OUT = ROOT / "docs/evidencia/paridade_scripts.md"

SUPPORTED = {
    "text", "choice", "yesNo", "setFlag", "clearFlag", "ifFlag", "ifBadge",
    "ifBadgeBit", "ifFacing", "ifRandom", "ifDexOwned", "ifTextId", "ifItem",
    "ifSpecies", "ifMoney", "giveItem", "takeItem", "takeSpecies",
    "giveCreature", "giveMoney", "takeMoney", "battle", "warp", "heal",
    "playBgm", "playSfx", "playJingle", "cry", "face", "starterDex", "emote",
    "wait", "shop", "pc", "dex", "badgeMenu", "diploma", "fadeOut", "fadeIn",
    "end",
}
BRANCH_COMMANDS = {
    "ifFlag", "ifBadge", "ifBadgeBit", "ifFacing", "ifRandom", "ifDexOwned",
    "ifTextId", "ifItem", "ifSpecies", "ifMoney", "yesNo",
}
# Textos auxiliares chamados por scripts de mapa, sem objeto/NPC próprio.
AUXILIARY_TEXT_IDS = {
    "TEXT_CHAMPIONSROOM_OAK_CONGRATULATES_PLAYER",
    "TEXT_POKEMONTOWER6F_MAROWAK_DEPARTED",
}
# Scripts gerados pelo tradutor conservador, mas atendidos pelo handler
# nativo de interruptores da Mansão (ver `world_game._toggleMansionSwitch`).
ORPHANS = {
    "gen1_pokemonmansion1fswitchtext": "interruptor da Mansão tratado no runtime",
    "gen1_pokemonmansion2fswitchtext": "interruptor da Mansão tratado no runtime",
    "gen1_oakslabentry": "cena de entrada do laboratório disparada por onMapEntered",
}
DIRECTIONS = {"up", "down", "left", "right"}


def load_json(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def load_maps() -> tuple[set[str], dict[str, tuple[int, int]], set[str], dict[str, list[int]]]:
    index = load_json(MAPS / "index.json")
    sizes: dict[str, tuple[int, int]] = {}
    text_ids: set[str] = set()
    collisions: dict[str, list[int]] = {}
    for slug in index:
        doc = load_json(MAPS / f"{slug}.json")
        sizes[slug] = (int(doc.get("width", 0)), int(doc.get("height", 0)))
        for layer in doc.get("layers", []):
            if layer.get("type") == "tilelayer" and layer.get("name") == "collision":
                collisions[slug] = layer.get("data", [])
            if layer.get("type") != "objectgroup":
                continue
            for obj in layer.get("objects", []):
                props = {
                    str(p["name"]): p.get("value")
                    for p in obj.get("properties", [])
                    if isinstance(p, dict) and "name" in p
                }
                text_id = props.get("textId")
                if isinstance(text_id, str) and text_id:
                    text_ids.add(text_id)
    return set(index), sizes, text_ids, collisions


def is_int(value: object) -> bool:
    return isinstance(value, int) and not isinstance(value, bool)


def has_command(commands: list, name: str) -> bool:
    for cmd in commands:
        if not isinstance(cmd, dict):
            continue
        if cmd.get("cmd") == name:
            return True
        for branch in ("then", "else"):
            items = cmd.get(branch)
            if isinstance(items, list) and has_command(items, name):
                return True
        options = cmd.get("options")
        if isinstance(options, list):
            for option in options:
                if isinstance(option, dict) and has_command(
                    option.get("commands", []), name
                ):
                    return True
    return False


def validate_script(
    script_id: str,
    commands: list,
    refs: dict,
    errors: list[str],
    stats: Counter,
) -> None:
    if not isinstance(commands, list) or not commands:
        errors.append(f"{script_id}: lista de comandos ausente/vazia")
        return

    def walk(items: object, path: str, depth: int = 0) -> None:
        if depth > 64:
            errors.append(f"{path}: aninhamento excessivo")
            return
        if not isinstance(items, list):
            errors.append(f"{path}: comandos não são lista")
            return
        for i, cmd in enumerate(items):
            where = f"{path}[{i}]"
            if not isinstance(cmd, dict):
                errors.append(f"{where}: comando não é objeto")
                continue
            name = cmd.get("cmd")
            if name not in SUPPORTED:
                errors.append(f"{where}: comando não suportado {name!r}")
                continue
            stats[str(name)] += 1

            if name == "text":
                pages = cmd.get("text")
                if not isinstance(pages, list) or not pages:
                    errors.append(f"{where}: text sem páginas")
                elif any(not isinstance(p, str) or not p.strip() for p in pages):
                    errors.append(f"{where}: text com página vazia")
            elif name == "yesNo":
                pages = cmd.get("text")
                labels = cmd.get("labels")
                if not isinstance(pages, list) or not pages:
                    errors.append(f"{where}: yesNo sem texto")
                if not isinstance(labels, list) or len(labels) != 2:
                    errors.append(f"{where}: yesNo precisa de dois rótulos")
            elif name == "choice":
                options = cmd.get("options")
                if not isinstance(options, list) or not options:
                    errors.append(f"{where}: choice sem opções")
                else:
                    for j, option in enumerate(options):
                        if not isinstance(option, dict):
                            errors.append(f"{where}.options[{j}]: inválida")
                            continue
                        if not str(option.get("label", "")).strip():
                            errors.append(f"{where}.options[{j}]: rótulo vazio")
                        walk(option.get("commands", []), f"{where}.options[{j}]", depth + 1)
            elif name in ("setFlag", "clearFlag", "ifFlag"):
                if not isinstance(cmd.get("flag"), str) or not cmd.get("flag"):
                    errors.append(f"{where}: {name} sem flag")
            elif name in ("giveItem", "takeItem", "ifItem"):
                item = cmd.get("item")
                if item not in refs["items"]:
                    errors.append(f"{where}: item inexistente {item!r}")
                count = cmd.get("count", 1)
                if not is_int(count) or count < 1:
                    errors.append(f"{where}: count inválido {count!r}")
            elif name in (
                "giveCreature", "ifSpecies", "takeSpecies", "starterDex",
            ):
                species = cmd.get("species")
                if species not in refs["species"]:
                    errors.append(f"{where}: espécie inexistente {species!r}")
                if name == "giveCreature":
                    level = cmd.get("level", 5)
                    if not is_int(level) or not 1 <= level <= 100:
                        errors.append(f"{where}: nível inválido {level!r}")
            elif name == "ifBadge":
                count = cmd.get("count")
                if not is_int(count) or not 0 <= count <= 8:
                    errors.append(f"{where}: ifBadge count inválido {count!r}")
            elif name == "ifBadgeBit":
                bit = cmd.get("bit")
                if not is_int(bit) or not 0 <= bit <= 7:
                    errors.append(f"{where}: ifBadgeBit bit inválido {bit!r}")
            elif name == "ifFacing":
                if cmd.get("dir") not in DIRECTIONS:
                    errors.append(
                        f"{where}: ifFacing direção inválida {cmd.get('dir')!r}"
                    )
            elif name == "ifRandom":
                op = cmd.get("op", "ge")
                value = cmd.get("value")
                if op not in {"ge", "lt", "eq", "bit"}:
                    errors.append(f"{where}: ifRandom op inválido {op!r}")
                limit = 8 if op == "bit" else 256
                if not is_int(value) or not 0 <= value < limit:
                    errors.append(f"{where}: ifRandom value inválido {value!r}")
            elif name == "ifDexOwned":
                count = cmd.get("count")
                if not is_int(count) or not 0 <= count <= 151:
                    errors.append(f"{where}: ifDexOwned count inválido {count!r}")
            elif name == "ifTextId":
                if not isinstance(cmd.get("textId"), str) or not cmd.get("textId"):
                    errors.append(f"{where}: ifTextId sem textId")
            elif name == "cry":
                species = cmd.get("species")
                if species not in refs["species"]:
                    errors.append(f"{where}: cry espécie inexistente {species!r}")
            elif name == "dex":
                species = cmd.get("species")
                if species is not None and (
                    not isinstance(species, str)
                    or (species and species not in refs["species"])
                ):
                    errors.append(f"{where}: dex espécie inválida {species!r}")
            elif name == "badgeMenu":
                for key in ("intro", "prompt", "labels", "farewell"):
                    value = cmd.get(key)
                    if not isinstance(value, list) or not value or any(
                        not isinstance(v, str) or not v.strip() for v in value
                    ):
                        errors.append(f"{where}: badgeMenu {key} inválido")
                descriptions = cmd.get("descriptions")
                if not isinstance(descriptions, list) or not descriptions or any(
                    not isinstance(d, list)
                    or not d
                    or any(not isinstance(v, str) or not v.strip() for v in d)
                    for d in descriptions
                ):
                    errors.append(f"{where}: badgeMenu descriptions inválido")
                elif isinstance(cmd.get("labels"), list) and len(descriptions) != len(
                    cmd.get("labels")
                ):
                    errors.append(f"{where}: badgeMenu labels/descriptions divergem")
            elif name in ("giveMoney", "takeMoney", "ifMoney"):
                amount = cmd.get("amount")
                if not is_int(amount) or amount < 0:
                    errors.append(f"{where}: valor inválido {amount!r}")
            elif name == "battle":
                trainer = cmd.get("trainer")
                if trainer not in refs["trainers"]:
                    errors.append(f"{where}: treinador inexistente {trainer!r}")
            elif name == "warp":
                map_id = cmd.get("map")
                if map_id not in refs["maps"]:
                    errors.append(f"{where}: mapa inexistente {map_id!r}")
                else:
                    width, height = refs["sizes"][map_id]
                    x, y = cmd.get("x", 0), cmd.get("y", 0)
                    if not is_int(x) or not is_int(y) or not (
                        0 <= x < width and 0 <= y < height
                    ):
                        errors.append(f"{where}: destino fora do mapa ({x},{y})")
                    elif refs["collisions"].get(map_id, [])[y * width + x] != 0:
                        errors.append(f"{where}: destino bloqueado ({x},{y})")
                direction = cmd.get("dir", "down")
                if direction not in DIRECTIONS:
                    errors.append(f"{where}: direção inválida {direction!r}")
            elif name == "shop":
                if cmd.get("id") not in refs["shops"]:
                    errors.append(f"{where}: loja inexistente {cmd.get('id')!r}")
            elif name == "face":
                if not isinstance(cmd.get("npc"), str) or not cmd.get("npc"):
                    errors.append(f"{where}: face sem npc")
                if cmd.get("dir", "down") not in DIRECTIONS:
                    errors.append(
                        f"{where}: direção inválida {cmd.get('dir')!r}"
                    )
            elif name in ("playSfx", "playBgm", "playJingle"):
                asset = cmd.get("asset")
                if asset not in refs["audio"]:
                    errors.append(f"{where}: áudio inexistente {asset!r}")
            elif name == "wait":
                frames = cmd.get("frames", 30)
                if not is_int(frames) or frames < 0:
                    errors.append(f"{where}: wait frames inválido {frames!r}")

            if name in BRANCH_COMMANDS:
                for branch in ("then", "else"):
                    if branch in cmd:
                        walk(cmd.get(branch), f"{where}.{branch}", depth + 1)

    walk(commands, script_id)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pokered", type=Path)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()

    errors: list[str] = []
    stats: Counter = Counter()

    index = load_json(SCRIPTS / "index.json")
    files = sorted(p.stem for p in SCRIPTS.glob("*.json") if p.name != "index.json")
    if index != sorted(files):
        errors.append(
            f"index.json divergente: {len(index)} entradas vs {len(files)} arquivos"
        )
    for script_id in files:
        doc = load_json(SCRIPTS / f"{script_id}.json")
        if doc.get("id") != script_id:
            errors.append(f"{script_id}: id interno {doc.get('id')!r} divergente")

    binding_doc = load_json(GEN1 / "script_bindings.json")
    bindings = binding_doc.get("bindings", {})
    if binding_doc.get("meta", {}).get("count") != len(bindings):
        errors.append("script_bindings.json: meta.count divergente")
    maps, sizes, map_text_ids, collisions = load_maps()
    by_script: dict[str, list[str]] = {}
    for text_id, script_id in bindings.items():
        by_script.setdefault(script_id, []).append(text_id)
    for script_id, text_ids in by_script.items():
        if len(text_ids) < 2 or script_id not in files:
            continue
        doc = load_json(SCRIPTS / f"{script_id}.json")
        if not has_command(doc.get("commands", []), "ifTextId"):
            errors.append(
                f"vínculo {script_id}: compartilhado por {sorted(text_ids)} "
                "sem ifTextId"
            )
    if args.pokered:
        labels = data_src.parse_text_label_map(args.pokered)
        for text_id in bindings:
            if text_id not in labels:
                errors.append(f"vínculo {text_id}: rótulo ausente no pokered")
    for text_id, script_id in bindings.items():
        if text_id not in map_text_ids and text_id not in AUXILIARY_TEXT_IDS:
            errors.append(f"vínculo {text_id}: textId não existe em nenhum mapa")
        if script_id not in files:
            errors.append(f"vínculo {text_id}: script {script_id!r} ausente")

    orphans = sorted(set(files) - set(bindings.values()))
    for script_id in orphans:
        if script_id not in ORPHANS:
            errors.append(f"{script_id}: script órfão sem justificativa")

    items_doc = load_json(GEN1 / "items.json")
    items = {str(i["key"]).lower() for i in items_doc["items"]}
    items |= {f"tm{m['number']:02d}" for m in items_doc["machines"] if m.get("kind") == "TM"}
    items |= {f"hm{m['number']:02d}" for m in items_doc["machines"] if m.get("kind") == "HM"}
    species = {s["slug"] for s in load_json(GEN1 / "species.json")["species"]}

    trainers = set()
    for entry in load_json(GEN1 / "trainer_instances.json")["trainers"]:
        map_id = entry.get("mapId", "")
        event = entry.get("event")
        if entry.get("id"):
            trainers.add(entry["id"])
        elif event:
            trainers.add(str(event).lower())
        else:
            trainers.add(f"trainer_{map_id}_{entry.get('x', 0)}_{entry.get('y', 0)}")
    shops = {str(m["key"]).lower() for m in load_json(GEN1 / "marts.json")["marts"]}
    audio_entries = load_json(AUDIO).get("entries", {})
    audio = {str(k) for k in audio_entries}

    refs = {
        "items": items,
        "species": species,
        "trainers": trainers,
        "maps": maps,
        "sizes": sizes,
        "collisions": collisions,
        "shops": shops,
        "audio": audio,
    }

    for script_id in files:
        doc = load_json(SCRIPTS / f"{script_id}.json")
        validate_script(script_id, doc.get("commands"), refs, errors, stats)

    reachable = {script_id for script_id in bindings.values() if script_id in files}
    lines = [
        "# Paridade dos scripts de evento",
        "",
        "Gerado por `python3 tools/audit_script_parity.py --pokered /tmp/pokered`.",
        "",
        f"- Scripts: **{len(files)}** ({len(reachable)} alcançáveis, "
        f"{len(orphans)} órfãos justificados).",
        f"- Vínculos de texto: **{len(bindings)}** "
        f"({len(set(bindings.values()))} scripts vinculados).",
        f"- Comandos auditados: **{sum(stats.values())}** em "
        f"**{len(stats)}** tipos suportados.",
        f"- Divergências: **{len(errors)}**.",
        "",
        "## Escopo",
        "",
        "O audit confere o índice e os IDs dos scripts, os vínculos de texto dos",
        "mapas (e sua origem no `pret/pokered`), comandos suportados pelo",
        "`ScriptEngine`, formato dos argumentos, aninhamento de escolhas/ramos,",
        "referências de itens, espécies, treinadores, mapas/warps, lojas e",
        "assets de áudio. Scripts órfãos só passam se constarem na lista de",
        "justificativas nativas (interruptores da Mansão).",
        "",
        "## Comandos por tipo",
        "",
        "| Comando | Ocorrências |",
        "|---|---:|",
    ]
    for name, count in sorted(stats.items()):
        lines.append(f"| `{name}` | {count} |")
    lines += [
        "",
        "## Scripts órfãos justificados",
        "",
        "| Script | Justificativa |",
        "|---|---|",
    ]
    for script_id in orphans:
        lines.append(f"| `{script_id}` | {ORPHANS.get(script_id, '')} |")
    if errors:
        lines += ["", "## Falhas", ""]
        lines += [f"- {error}" for error in errors]

    if not args.check:
        OUT.parent.mkdir(parents=True, exist_ok=True)
        OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")

    if errors:
        for error in errors:
            print(error, file=sys.stderr)
        print(
            f"Paridade dos scripts: FALHOU ({len(errors)} divergências)",
            file=sys.stderr,
        )
        return 1
    print(
        "Paridade dos scripts: OK "
        f"({len(files)} scripts, {len(bindings)} vínculos, "
        f"{sum(stats.values())} comandos)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
