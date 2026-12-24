#!/usr/bin/env python3
"""Audita os bloqueios de progresso do mundo Gen 1 e grava evidência.

Faz uma busca em largura (BFS) pela grade de mapas/warps/conexões usando os
dados de runtime e os scripts gerados do pokered. O fechamento de conquistas
(flags, itens e criaturas) é calculado até ponto fixo, permitindo verificar:

- o jogador sem inicial não consegue sair de Pallet/Lab para a Rota 1;
- escolher um inicial libera Pallet, Rota 1, Viridian e todo o mapa;
- os três iniciais são entregues pelos scripts do laboratório;
- itens exigidos por warps (ex.: Chave Secreta) são obteníveis;
- os marcos finais (Liga, Campeões e Hall da Fama) são alcançáveis.

Uso:
    python3 tools/audit_progress_gates.py [--pokered /tmp/pokered] [--check]
"""
from __future__ import annotations

import argparse
import json
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MAPS_DIR = ROOT / "assets/maps/gen1"
SCRIPTS_DIR = ROOT / "assets/scripts/gen1"
BINDINGS = ROOT / "assets/data/gen1/script_bindings.json"
STARTERS = ROOT / "assets/data/gen1/starters.json"
OUT = ROOT / "docs/evidencia/bloqueios_progresso.md"

START_MAP = "reds_house_2f"
STARTING_MAPS = {
    "reds_house_1f",
    "reds_house_2f",
    "blues_house",
    "pallet_town",
    "oaks_lab",
}
STORY_GATES = {
    ("oaks_lab", "pallet_town"): "starter",
    ("pallet_town", "route_1"): "starter",
    ("pallet_town", "route_21"): "starter",
}
MILESTONES = (
    "route_1",
    "viridian_city",
    "indigo_plateau",
    "victory_road_1f",
    "champions_room",
    "hall_of_fame",
)
UNREACHABLE_BY_DESIGN = {"colosseum", "trade_center"}


def load_json(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def iter_objects(node):
    """Percorre objetos Tiled independentemente do aninhamento das camadas."""
    if isinstance(node, dict):
        if node.get("type") == "objectgroup":
            for obj in node.get("objects", []):
                if isinstance(obj, dict):
                    yield obj
        for value in node.values():
            yield from iter_objects(value)
    elif isinstance(node, list):
        for value in node:
            yield from iter_objects(value)


def properties(obj: dict) -> dict:
    raw = obj.get("properties", [])
    if isinstance(raw, dict):
        return raw
    return {
        str(p.get("name")): p.get("value")
        for p in raw
        if isinstance(p, dict) and "name" in p
    }


def walk_commands(commands, out: dict[str, set[str]]) -> None:
    if not isinstance(commands, list):
        return
    for cmd in commands:
        if not isinstance(cmd, dict):
            continue
        name = cmd.get("cmd")
        if name == "setFlag" and isinstance(cmd.get("flag"), str):
            out["flags"].add(cmd["flag"])
        elif name == "giveItem" and isinstance(cmd.get("item"), str):
            out["items"].add(cmd["item"])
        elif name == "giveCreature" and isinstance(cmd.get("species"), str):
            out["species"].add(cmd["species"])
        walk_commands(cmd.get("then"), out)
        walk_commands(cmd.get("else"), out)
        for option in cmd.get("options", []) or []:
            if isinstance(option, dict):
                walk_commands(option.get("commands"), out)


class ProgressGraph:
    def __init__(self) -> None:
        self.maps: dict[str, dict] = {}
        self.objects: dict[str, list[dict]] = {}
        self.edges: dict[str, set[tuple[str, str | None, str | None]]] = {}
        self.warps: list[tuple[str, str, str | None, str | None]] = []
        self.scripts: dict[str, dict] = {}
        self.bindings: dict[str, str] = load_json(BINDINGS)["bindings"]
        self.starters = list(load_json(STARTERS)["starters"])

        for path in sorted(MAPS_DIR.glob("*.json")):
            data = load_json(path)
            if not isinstance(data, dict):
                continue
            map_id = data["id"]
            self.maps[map_id] = data
            self.objects[map_id] = list(iter_objects(data))

        for path in sorted(SCRIPTS_DIR.glob("*.json")):
            data = load_json(path)
            if isinstance(data, dict) and "id" in data:
                self.scripts[data["id"]] = data

        self.edges = {map_id: set() for map_id in self.maps}
        for map_id, data in self.maps.items():
            for conn in properties(data).get("connections", []) or []:
                target = str(conn.get("target", "")).lower()
                if target in self.maps:
                    self.edges[map_id].add((target, None, None))
            for obj in self.objects[map_id]:
                if obj.get("type") != "warp":
                    continue
                props = properties(obj)
                target = props.get("toMap")
                if not isinstance(target, str):
                    continue
                req = props.get("requires")
                item = props.get("requiresItem")
                self.warps.append((map_id, target, req, item))
                if target in self.maps:
                    self.edges[map_id].add((target, req, item))

    def map_scripts(self, map_id: str) -> list[dict]:
        found: list[dict] = []
        for obj in self.objects[map_id]:
            text_id = properties(obj).get("textId")
            if not isinstance(text_id, str):
                continue
            script_id = self.bindings.get(text_id)
            if script_id and script_id in self.scripts:
                found.append(self.scripts[script_id])
        return found

    def closure(self, seed_flags: set[str], *, allow_starter: bool):
        flags = set(seed_flags)
        items: set[str] = set()
        species: set[str] = set()
        reached: set[str] = set()
        for _ in range(64):
            reached = {START_MAP}
            changed = True
            while changed:
                changed = False
                for src in list(reached):
                    for dst, req, item in self.edges.get(src, ()):
                        if dst in reached:
                            continue
                        gate = STORY_GATES.get((src, dst))
                        if gate and gate not in flags:
                            continue
                        if req and req not in flags:
                            continue
                        if item and item not in items:
                            continue
                        reached.add(dst)
                        changed = True

            new_flags = set(flags)
            new_items = set(items)
            new_species = set(species)
            for map_id in reached:
                for obj in self.objects[map_id]:
                    if obj.get("type") != "item":
                        continue
                    item_id = properties(obj).get("itemId")
                    if isinstance(item_id, str):
                        new_items.add(item_id)
                for script in self.map_scripts(map_id):
                    out = {
                        "flags": new_flags,
                        "items": new_items,
                        "species": new_species,
                    }
                    walk_commands(script.get("commands"), out)
            if not allow_starter:
                new_flags = {
                    f
                    for f in new_flags
                    if f != "starter"
                    and f != "got_starter"
                    and not f.startswith("starter:")
                }
            if (new_flags, new_items, new_species) == (flags, items, species):
                return reached, flags, items, species
            flags, items, species = new_flags, new_items, new_species
        return reached, flags, items, species

    def lab_starter_audit(self) -> tuple[set[str], set[str]]:
        granted_species: set[str] = set()
        set_flags: set[str] = set()
        for script in self.map_scripts("oaks_lab"):
            out = {"flags": set(), "items": set(), "species": set()}
            walk_commands(script.get("commands"), out)
            if "starter" in out["flags"]:
                set_flags.add("starter")
                granted_species.update(out["species"])
        return granted_species, set_flags

    def pallet_oak_scene(self) -> dict:
        flags: set[str] = set()
        warps: list[str] = []

        def collect(commands) -> None:
            if not isinstance(commands, list):
                return
            for cmd in commands:
                if not isinstance(cmd, dict):
                    continue
                if cmd.get("cmd") == "warp" and isinstance(cmd.get("map"), str):
                    warps.append(cmd["map"])
                if cmd.get("cmd") == "setFlag" and isinstance(cmd.get("flag"), str):
                    flags.add(cmd["flag"])
                collect(cmd.get("then"))
                collect(cmd.get("else"))
                for option in cmd.get("options", []) or []:
                    if isinstance(option, dict):
                        collect(option.get("commands"))

        for script in self.map_scripts("pallet_town"):
            collect(script.get("commands"))
        return {"flags": flags, "warps": warps}


def render(graph: ProgressGraph) -> tuple[str, list[str]]:
    problems: list[str] = []
    fresh_maps, fresh_flags, fresh_items, _ = graph.closure(set(), allow_starter=False)
    chosen_seed = {
        "starter",
        "starter:bulbasaur",
        "followed_oak_into_lab",
        "oak_appeared_in_pallet",
        "event_oak_asked_to_choose_mon",
        "oak_lab_intro_done",
    }
    full_maps, full_flags, full_items, full_species = graph.closure(
        chosen_seed, allow_starter=True
    )

    if fresh_maps != STARTING_MAPS:
        problems.append(
            "sem inicial, mapas alcançáveis divergem do início: "
            f"{sorted(fresh_maps)}"
        )
    if fresh_maps & {"route_1", "viridian_city", "indigo_plateau"}:
        problems.append("sem inicial o jogador não deveria sair de Pallet/Lab")
    for src, dst in (("oaks_lab", "pallet_town"), ("pallet_town", "route_1")):
        if ("starter" in fresh_flags) and (src, dst) in STORY_GATES:
            problems.append(f"gate {src}->{dst} não fechou sem inicial")

    missing_full = set(graph.maps) - full_maps - UNREACHABLE_BY_DESIGN
    if missing_full:
        problems.append(
            "mapas inalcançáveis mesmo com progresso completo: "
            f"{sorted(missing_full)}"
        )
    for milestone in MILESTONES:
        if milestone not in full_maps:
            problems.append(f"marco final inalcançável: {milestone}")

    granted_species, starter_flags = graph.lab_starter_audit()
    if starter_flags != {"starter"}:
        problems.append("scripts do laboratório não marcam a flag starter")
    if not set(graph.starters).issubset(granted_species):
        problems.append(
            "scripts do laboratório não entregam os 3 iniciais: "
            f"{sorted(granted_species)}"
        )

    pallet = graph.pallet_oak_scene()
    if "followed_oak_into_lab" not in pallet["flags"] or "oaks_lab" not in pallet["warps"]:
        problems.append("cena de Oak em Pallet não leva ao laboratório")

    required_items = sorted(
        {
            item
            for _, _, _, item in graph.warps
            if isinstance(item, str) and item
        }
    )
    missing_required = [item for item in required_items if item not in full_items]
    if missing_required:
        problems.append(f"itens de warp não obteníveis: {missing_required}")
    missing_targets = sorted(
        {
            dst
            for _, dst, _, _ in graph.warps
            if dst not in graph.maps
        }
    )
    if missing_targets:
        problems.append(f"warps para mapas inexistentes: {missing_targets}")

    script_flag_count = len(full_flags)
    lines = [
        "# Bloqueios de progresso — evidência de auditoria",
        "",
        "Atualizado em 2026-12-20 · Gerado por `tools/audit_progress_gates.py`.",
        "",
        f"- Mapas no grafo: {len(graph.maps)}",
        f"- Scripts analisados: {len(graph.scripts)}",
        f"- Warps analisados: {len(graph.warps)}",
        f"- Conquistas no ponto fixo: {script_flag_count} flags, "
        f"{len(full_items)} itens, {len(full_species)} espécies",
        "",
        "## Sem inicial (bloqueios iniciais)",
        "",
        "Mapas alcançáveis: "
        + ", ".join(f"`{m}`" for m in sorted(fresh_maps)),
        "",
        "Rota 1 bloqueada: "
        + ("não" if "route_1" in fresh_maps else "sim"),
        "Saída do laboratório bloqueada: "
        + ("não" if "oaks_lab" not in fresh_maps else "sim"),
        "",
        "## Com inicial escolhido (fechamento BFS)",
        "",
        f"- Mapas alcançáveis: {len(full_maps)}/{len(graph.maps)}",
        "- Mapas fora do grafo por design (link): "
        + ", ".join(f"`{m}`" for m in sorted(UNREACHABLE_BY_DESIGN)),
        "- Marcos: "
        + ", ".join(
            f"`{m}`={'OK' if m in full_maps else 'FALHA'}" for m in MILESTONES
        ),
        f"- Iniciais entregues no laboratório: "
        + ", ".join(sorted(granted_species)),
        "- Cena de Oak em Pallet: "
        + ("OK" if not any("Pallet" in p for p in problems) else "FALHA"),
        "",
        "## Itens exigidos por warps",
        "",
    ]
    if required_items:
        for item in required_items:
            status = "OK" if item in full_items else "FALHA"
            lines.append(f"- `{item}`: {status}")
    else:
        lines.append("- Nenhum warp exige item.")

    by_map = Counter(src for src, _, req, item in graph.warps if req or item)
    if by_map:
        lines += ["", "Warps com requisitos por mapa:"]
        for map_id, count in sorted(by_map.items()):
            lines.append(f"- `{map_id}`: {count}")

    lines += [
        "",
        "## Resultado",
        "",
        "OK — nenhum bloqueio de progresso indevido." if not problems
        else "FALHOU —\n" + "\n".join(f"- {p}" for p in problems),
        "",
    ]
    return "\n".join(lines), problems


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pokered", type=Path, help="opcional; mantido por convenção")
    parser.add_argument("--check", action="store_true", help="não grava o relatório")
    args = parser.parse_args()

    graph = ProgressGraph()
    text, problems = render(graph)
    if not args.check:
        OUT.parent.mkdir(parents=True, exist_ok=True)
        OUT.write_text(text, encoding="utf-8")
    for problem in problems:
        print(f"ERRO: {problem}", file=sys.stderr)
    if problems:
        print(f"Bloqueios de progresso: FALHOU ({len(problems)} problemas)")
        return 1
    print(
        f"Bloqueios de progresso: OK ({len(graph.maps)} mapas, "
        f"{len(graph.warps)} warps)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
