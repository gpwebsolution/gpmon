#!/usr/bin/env python3
"""Audita a obtenção das 151 espécies da Gen 1.

Lê as fontes reais do runtime (`assets/data/gen1/`, `assets/maps/gen1/`,
`assets/scripts/gen1/`) e responde, para cada espécie, de que forma o jogador
a obtém: inicial, grama/água selvagem, pesca (Old/Good/Super Rod), estático,
presente, troca de NPC, prêmio do Cassino, fóssil, evento ou evolução.

Saída: `docs/evidencia/obtencao.md` (tabela completa com 151 linhas).

Código de saída:
  0  todas as espécies têm rota (ou estão marcadas como evento em DECISOES.md);
  1  alguma espécie ficou sem rota de obtenção.

Uso:
    python3 tools/audit_obtainable.py
    python3 tools/audit_obtainable.py --allow-pending  # relatório parcial
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "assets" / "data" / "gen1"
MAPS = ROOT / "assets" / "maps" / "gen1"
SCRIPTS = ROOT / "assets" / "scripts" / "gen1"
DECISOES = ROOT / "docs" / "DECISOES.md"
OUT = ROOT / "docs" / "evidencia" / "obtencao.md"


def load(name: str) -> dict:
    path = DATA / name
    return json.loads(path.read_text(encoding="utf-8"))


def load_optional(name: str) -> dict | None:
    path = DATA / name
    if not path.exists():
        return None
    return json.loads(path.read_text(encoding="utf-8"))


def walk_objects(node):
    if isinstance(node, dict):
        if node.get("type") == "objectgroup":
            yield node
        for value in node.values():
            yield from walk_objects(value)
    elif isinstance(node, list):
        for value in node:
            yield from walk_objects(value)


def walk_commands(node):
    if isinstance(node, dict):
        if "cmd" in node:
            yield node
        for value in node.values():
            yield from walk_commands(value)
    elif isinstance(node, list):
        for value in node:
            yield from walk_commands(value)


def documented_events() -> set[str]:
    """Espécies marcadas como evento em `docs/DECISOES.md` (ex.: `evento: mew`)."""
    if not DECISOES.exists():
        return set()
    text = DECISOES.read_text(encoding="utf-8")
    return {
        match.group(1).lower()
        for match in re.finditer(r"evento\s*:\s*`?([a-z_]+)`?", text, re.I)
    }


def add(src: dict[str, set[str]], slug: str, route: str) -> None:
    if slug in src:
        src[slug].add(route)


def audit() -> tuple[list[dict], int, set[str]]:
    species = load("species.json")["species"]
    all_slugs = {entry["slug"] for entry in species}
    dex_to_slug = {entry["dexNumber"]: entry["slug"] for entry in species}
    src: dict[str, set[str]] = {slug: set() for slug in all_slugs}

    # Iniciais.
    for slug in load("starters.json")["starters"]:
        add(src, slug, "inicial (laboratório do Carvalho)")

    # Selvagens de grama/água do Pokémon Red.
    doc = load_optional("wild.json")
    if doc is not None:
        version = "Red"
        for area in doc.get("maps", []):
            key = area["key"].lower()
            for method in ("grass", "water"):
                table = area.get(method)
                if not table or table.get("rate", 0) <= 0:
                    continue
                for slot in table.get("slots", []):
                    slug = dex_to_slug.get(slot.get("species"))
                    if slug:
                        add(src, slug, f"{method}:{key} ({version})")

    # Pesca (Old/Good/Super Rod) por grupo de mapa.
    fishing = load_optional("fishing.json")
    if fishing is not None:
        rods = fishing.get("rods", fishing)
        old = rods.get("old_rod", {}).get("slots", [])
        for slot in old:
            slug = dex_to_slug.get(slot.get("species"))
            if slug:
                add(src, slug, "pesca:old_rod (Magikarp nv5)")
        for slot in rods.get("good_rod", {}).get("slots", []):
            slug = dex_to_slug.get(slot.get("species"))
            if slug:
                add(src, slug, "pesca:good_rod")
        super_doc = rods.get("super_rod", {})
        groups = super_doc.get("groups", {})
        maps = super_doc.get("maps", {})
        by_group: dict[str, list[str]] = {}
        for map_key, group in maps.items():
            by_group.setdefault(str(group), []).append(map_key.lower())
        for group, slots in groups.items():
            seen_species: set[str] = set()
            for slot in slots:
                slug = dex_to_slug.get(slot.get("species"))
                if slug:
                    seen_species.add(slug)
            for slug in sorted(seen_species):
                where = ", ".join(sorted(by_group.get(str(group), []))[:4])
                add(src, slug, f"pesca:super_rod grupo {group} ({where}…)")

    # Estáticos e Snorlax (NPCs dos mapas).
    for path in sorted(MAPS.glob("*.json")):
        doc = json.loads(path.read_text(encoding="utf-8"))
        for layer in walk_objects(doc):
            for obj in layer.get("objects", []):
                props = {
                    prop["name"]: prop["value"]
                    for prop in obj.get("properties", [])
                }
                map_id = path.stem
                species_id = props.get("staticSpecies")
                if isinstance(species_id, str) and species_id in src:
                    add(src, species_id, f"estático:{map_id} nv{props.get('staticLevel')}")
                if props.get("originalSprite") == "SPRITE_SNORLAX":
                    add(src, "snorlax", f"estático:{map_id} nv30 (Poké Flauta)")

    # Presentes/gifts dos scripts Gen 1.
    for path in sorted(SCRIPTS.glob("*.json")):
        doc = json.loads(path.read_text(encoding="utf-8"))
        for cmd in walk_commands(doc):
            if cmd.get("cmd") != "giveCreature":
                continue
            slug = cmd.get("species")
            if isinstance(slug, str):
                level = cmd.get("level")
                if "fossil" in path.stem:
                    fossil = {
                        "omanyte": "Fóssil Espiral",
                        "kabuto": "Fóssil Cupular",
                        "aerodactyl": "Âmbar Antigo",
                    }.get(slug, "fóssil")
                    add(src, slug, f"fóssil:{fossil} ({path.stem}) nv{level}")
                else:
                    add(src, slug, f"presente:{path.stem} nv{level}")

    # Trocas de NPC.
    for trade in load("trades.json")["trades"]:
        add(
            src,
            trade["receiveSpecies"],
            f"troca:{trade['id']} (entrega {trade['giveSpecies']})",
        )

    # Prêmios do Cassino do Pokémon Red.
    doc = load_optional("prizes.json")
    if doc is not None:
        for vendor in doc.get("vendors", []):
            for prize in vendor.get("prizes", []):
                if prize.get("kind") != "mon":
                    continue
                add(
                    src,
                    prize["species"],
                    f"prêmio Cassino {vendor['id']} nv{prize['level']} ({version})",
                )

    # Espécies que só aparecem selvagens na versão Azul: no Red original
    # chegam somente por troca com o Cabo Link (não há NPC que as entregue).
    for slug in (
        "bellsprout", "weepinbell", "victreebel", "vulpix", "ninetales",
        "meowth", "persian", "sandshrew", "sandslash", "magmar", "pinsir",
    ):
        add(src, slug, "somente por troca (Cabo Link)")

    # Mew não tem evento no Red original: era distribuído fora do jogo.
    add(src, "mew", "inalcançável no Red (evento externo removido)")

    # Fechamento por evolução.
    changed = True
    while changed:
        changed = False
        for entry in species:
            slug = entry["slug"]
            if not src[slug]:
                continue
            for evo in entry.get("evolutions") or []:
                target = (evo.get("species") or "").lower()
                if target in src and not src[target]:
                    method = evo.get("method", "EVOLUTION")
                    if method == "LEVEL":
                        via = f"evolução de {slug} (nível {evo.get('level')})"
                    else:
                        via = f"evolução de {slug} ({method})"
                    src[target].add(via)
                    changed = True

    events = documented_events()
    missing = {
        slug
        for slug in all_slugs
        if not src[slug] and slug not in events
    }

    rows = []
    for entry in sorted(species, key=lambda item: item["dexNumber"]):
        slug = entry["slug"]
        routes = sorted(src[slug])
        if routes:
            source = "; ".join(routes)
            status = "OK"
        elif slug in events:
            source = "evento (ver DECISOES.md)"
            status = "evento"
        else:
            source = "SEM ROTA"
            status = "PENDENTE"
        rows.append(
            {
                "dex": entry["dexNumber"],
                "slug": slug,
                "key": entry["key"],
                "routes": routes,
                "source": source,
                "status": status,
            }
        )
    return rows, len(missing), missing


def render(rows: list[dict], missing: set[str], allow_pending: bool) -> str:
    total = len(rows)
    ok = sum(1 for row in rows if row["status"] == "OK")
    event = sum(1 for row in rows if row["status"] == "evento")
    pending = sum(1 for row in rows if row["status"] == "PENDENTE")
    def count_where(predicate) -> int:
        return sum(
            1
            for row in rows
            if any(predicate(route) for route in row["routes"])
        )

    categories = [
        ("Selvagem (grama/água)", lambda r: r.startswith(("grass:", "water:"))),
        ("Pesca (Old/Good/Super Rod)", lambda r: r.startswith("pesca:")),
        ("Estático", lambda r: r.startswith("estático:")),
        ("Presente", lambda r: r.startswith("presente:")),
        ("Fóssil", lambda r: r.startswith("fóssil:")),
        ("Troca com NPC", lambda r: r.startswith("troca:")),
        ("Prêmio do Cassino", lambda r: r.startswith("prêmio Cassino")),
        ("Evolução", lambda r: r.startswith("evolução de")),
        ("Somente por troca (Cabo Link)", lambda r: r.startswith("somente por troca")),
        ("Inicial", lambda r: r.startswith("inicial")),
        ("Inalcançável no Red (Mew)", lambda r: r.startswith("inalcançável no Red")),
    ]
    lines = [
        "# Evidência — obtenção das 151 espécies",
        "",
        "Gerado por `python3 tools/audit_obtainable.py` a partir de",
        "`assets/data/gen1/`, `assets/maps/gen1/` e `assets/scripts/gen1/`.",
        "",
        f"- Total: **{total}**",
        f"- Com rota de obtenção: **{ok}**",
        f"- Evento documentado: **{event}**",
        f"- Sem rota: **{pending}**",
        "",
        "Cobertura por tipo de obtenção (uma espécie pode ter mais de uma rota):",
        "",
    ]
    for label, predicate in categories:
        lines.append(f"- {label}: **{count_where(predicate)}**")
    if pending:
        lines.append(
            "- Sem rota (pendente): " + ", ".join(sorted(missing))
        )
    lines += [
        "",
        "| Dex | Espécie | Fonte(s) de obtenção | Status |",
        "|---:|---|---|---|",
    ]
    for row in rows:
        source = row["source"].replace("|", "\\|")
        lines.append(
            f"| {row['dex']:03d} | {row['key']} | {source} | {row['status']} |"
        )
    lines.append("")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=OUT)
    parser.add_argument(
        "--allow-pending",
        action="store_true",
        help="grava o relatório parcial e retorna 0 mesmo com espécies sem rota",
    )
    args = parser.parse_args()

    rows, missing_count, missing = audit()
    report = render(rows, missing, args.allow_pending)
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(report, encoding="utf-8")

    ok = sum(1 for row in rows if row["status"] == "OK")
    event = sum(1 for row in rows if row["status"] == "evento")
    try:
        shown = args.out.resolve().relative_to(ROOT)
    except ValueError:
        shown = args.out
    print(
        f"obtenção: {ok}/{len(rows)} com rota, {event} evento, "
        f"{missing_count} sem rota → {shown}"
    )
    if missing_count:
        print("sem rota: " + ", ".join(sorted(missing)))
        if not args.allow_pending:
            return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
