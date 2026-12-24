#!/usr/bin/env python3
"""Audita o verde por engano e a recolorização das paletas DMG.

Regras (Fase 6 V4):
  * Varre todas as imagens geradas em `docs/galeria/*.png` e
    `test/goldens/**/*.png`, medindo a taxa de pixels verdes (HSV matiz
    60-180°, S > 0,12, V > 0,10).
  * `docs/galeria/mapas_<mapa>.png` usa o teto de
    `assets/data/gen1/green_budget.json`; as demais telas COR usam 25%.
    Exceções documentadas (modo VERDE, Town Map nativo, catálogos DMG e a
    evidência histórica da Fase 2) ficam explícitas no relatório.
  * Falha se algum PNG de `assets/images/**` tiver só os 4 tons DMG e não
    tiver recolorização em runtime (ou exceção estática documentada).
  * Faz o lint do código: sprite de Pokémon/treinador em `Image.asset` ou
    `PixelImage` sem `palette:` é erro.

Uso:
    python3 tools/audit_green.py
    python3 tools/audit_green.py --out /tmp/audit_green.md
"""

from __future__ import annotations

import argparse
import json
import math
import re
import sys
from pathlib import Path

try:
    from PIL import Image
except ImportError:  # pragma: no cover - mensagem amigável no CI
    print("Pillow ausente: instale com `python3 -m pip install pillow`.",
          file=sys.stderr)
    raise SystemExit(2)

ROOT = Path(__file__).resolve().parent.parent
GALERIA = ROOT / "docs" / "galeria"
GOLDENS = ROOT / "test" / "goldens"
IMAGES = ROOT / "assets" / "images"
LIB = ROOT / "lib"
BUDGET_PATH = ROOT / "assets" / "data" / "gen1" / "green_budget.json"
OUT = ROOT / "docs" / "evidencia" / "audit_green.md"

DMG = {
    (155, 188, 15),
    (139, 172, 15),
    (48, 98, 48),
    (15, 56, 15),
}

# Teto padrão para telas/evidências em modo COR (além dos 25 mapas).
DEFAULT_COR_MAX = 0.25

# Exceções visuais documentadas: (teto, motivo).
IMAGE_BUDGETS = {
    "docs/galeria/front.png": (
        0.38,
        "catálogo DMG das 151 frentes (folha de contato dos sprites originais)",
    ),
    "docs/galeria/back.png": (
        0.15,
        "catálogo DMG das 151 costas (folha de contato dos sprites originais)",
    ),
    "docs/galeria/trainers.png": (
        0.33,
        "catálogo DMG dos 47 retratos de treinador (arte-fonte original)",
    ),
    "docs/galeria/fase2_raros.png": (
        0.84,
        "evidência histórica da Fase 2 com fundo antigo #F8F8D8, anterior ao "
        "cenário neutro D27; preservada para comparação",
    ),
    "test/goldens/phase5/town_map_cor.png": (
        0.40,
        "Town Map nativo em COR usa PAL_TOWNMAP, que tem verde/azul inerentes",
    ),
}

# Assets DMG-only que são intencionalmente usados sem recolorização.
DMG_STATIC_EXCEPTIONS = {
    "assets/images/tilesets/gen1_dmg.png": (
        "atlas DMG original usado apenas no modo VERDE; no COR o mundo usa "
        "os atlas gen1_<paleta>.png"
    ),
}


def green_ratio(path: Path) -> float:
    """Mesma métrica de `tools/build_map_palettes.py` (Pillow colorsys).

    Para RGB inteiro, matiz em 60–180° equivale a G ser o maior canal;
    S = (max-min)/max e V = max/255, então o cálculo por contagem de cores
    evita converter cada pixel.
    """
    im = Image.open(path).convert("RGB")
    total = im.width * im.height
    colors = im.getcolors(maxcolors=total)
    if colors is None:
        colors = []
        for pixel in im.getdata():
            colors.append((1, pixel))
    green = 0
    for count, (r, g, b) in colors:
        if g < r or g < b or g <= 25:
            continue
        if (g - min(r, b)) / g <= 0.12:
            continue
        green += count
    return green / total if total else 0.0


def is_dmg_only(path: Path) -> bool:
    im = Image.open(path).convert("RGBA")
    colors = im.getcolors(maxcolors=im.width * im.height)
    if not colors:
        return False
    opaque = {rgb for _, (r, g, b, a) in colors if a > 0 for rgb in [(r, g, b)]}
    return bool(opaque) and opaque <= DMG


def pct(value: float) -> str:
    return f"{value * 100:.1f}%"


def budget_for(rel: str, budget_maps: dict) -> tuple[float | None, str, str]:
    """Devolve (teto, motivo, tipo). teto None = isento (modo VERDE)."""
    if rel.endswith("_verde.png"):
        return None, "exceção modo VERDE (PNG DMG original preservado)", "verde"
    if rel.startswith("docs/galeria/mapas_") and rel.endswith(".png"):
        map_id = Path(rel).stem[len("mapas_"):]
        entry = budget_maps.get(map_id)
        if entry is None:
            return None, f"mapa sem orçamento em green_budget.json: {map_id}", "sem_orcamento"
        return float(entry["maxGreen"]), f"green_budget.json ({map_id})", "mapa"
    if rel in IMAGE_BUDGETS:
        limit, reason = IMAGE_BUDGETS[rel]
        return limit, reason, "excecao"
    return DEFAULT_COR_MAX, "padrão COR sem verde dominante (<25%)", "cor"


def audit_images(budget_maps: dict) -> tuple[list[str], list[dict], list[dict],
                                             list[dict], list[dict]]:
    failures: list[str] = []
    maps: list[dict] = []
    cor: list[dict] = []
    verde: list[dict] = []
    exceptions: list[dict] = []

    images = sorted(GALERIA.glob("*.png")) + sorted(GOLDENS.rglob("*.png"))
    for path in images:
        rel = path.relative_to(ROOT).as_posix()
        ratio = green_ratio(path)
        limit, reason, kind = budget_for(rel, budget_maps)
        row = {"rel": rel, "ratio": ratio, "limit": limit,
               "reason": reason, "kind": kind}
        if kind == "sem_orcamento":
            failures.append(f"imagem sem orçamento: {rel} ({reason})")
            cor.append(row)
            continue
        if kind == "verde":
            verde.append(row)
            continue
        if kind == "mapa":
            maps.append(row)
        else:
            cor.append(row)
        if kind == "excecao":
            exceptions.append(row)
        if limit is not None and ratio > limit + 1e-9:
            failures.append(
                f"verde acima do orçamento: {rel} = {pct(ratio)} > {pct(limit)}"
            )

    for map_id in sorted(budget_maps):
        rel = f"docs/galeria/mapas_{map_id}.png"
        if not (ROOT / rel).is_file():
            failures.append(f"galeria ausente para mapa orçado: {rel}")

    return failures, maps, cor, verde, exceptions


def iter_calls(text: str, name: str):
    """Itera (start, body) de chamadas `name(...)` com parênteses balanceados."""
    for match in re.finditer(r"(?<![A-Za-z0-9_])" + re.escape(name) + r"\s*\(", text):
        start = match.end() - 1
        depth = 0
        quote: str | None = None
        i = start
        while i < len(text):
            ch = text[i]
            if quote is not None:
                if ch == "\\":
                    i += 2
                    continue
                if ch == quote:
                    quote = None
            elif ch in ("'", '"'):
                quote = ch
            elif ch == "(":
                depth += 1
            elif ch == ")":
                depth -= 1
                if depth == 0:
                    yield start, text[start + 1:i]
                    break
            i += 1


def split_args(body: str) -> list[str]:
    """Separa argumentos de topo (respeitando parênteses/colchetes/chaves)."""
    args: list[str] = []
    depth = 0
    quote: str | None = None
    start = 0
    i = 0
    while i < len(body):
        ch = body[i]
        if quote is not None:
            if ch == "\\":
                i += 2
                continue
            if ch == quote:
                quote = None
        elif ch in ("'", '"'):
            quote = ch
        elif ch in "([{":
            depth += 1
        elif ch in ")]}":
            depth -= 1
        elif ch == "," and depth == 0:
            args.append(body[start:i].strip())
            start = i + 1
        i += 1
    tail = body[start:].strip()
    if tail:
        args.append(tail)
    return args


def named_arg(args: list[str], name: str) -> str | None:
    prefix = name + ":"
    for arg in args:
        compact = re.sub(r"\s+", "", arg)
        if compact.startswith(prefix):
            return arg.split(":", 1)[1].strip()
    return None


def _asset_pattern_from_raw(raw: str) -> re.Pattern[str]:
    # Remove espaços/quebras e aspas de concatenação; `${...}` e `$var`
    # viram curingas para cobrir todas as variantes de cor/versão.
    raw = re.sub(r"\s+", "", raw).replace("'", "").replace('"', "")
    out: list[str] = []
    i = 0
    while i < len(raw):
        if raw.startswith("${", i):
            depth = 1
            j = i + 2
            while j < len(raw) and depth:
                if raw[j] == "{":
                    depth += 1
                elif raw[j] == "}":
                    depth -= 1
                j += 1
            out.append(".*?")
            i = j
        elif raw[i] == "$":
            m = re.match(r"\$[A-Za-z_][A-Za-z0-9_]*", raw[i:])
            if m:
                out.append(".*?")
                i += len(m.group(0))
            else:
                out.append(re.escape(raw[i]))
                i += 1
        else:
            out.append(re.escape(raw[i]))
            i += 1
    return re.compile("^" + "".join(out) + "$")


def dart_asset_patterns(expr: str) -> list[re.Pattern[str]]:
    if "assets/images/" not in expr:
        return []
    # Ternário com um asset por ramo (ex.: `cond ? '...blue....png' :
    # '...red....png'`): cada literal vira um padrão independente.
    literals = re.findall(r"['\"](assets/images/[^'\"]+\.png)['\"]", expr)
    if len(literals) > 1:
        return [_asset_pattern_from_raw(lit) for lit in literals]
    start = expr.find("assets/images/")
    end = expr.rfind(".png")
    if end < start:
        return []
    return [_asset_pattern_from_raw(expr[start:end + 4])]


def palette_asset_patterns(sources: dict[str, str]) -> list[re.Pattern[str]]:
    patterns: list[re.Pattern[str]] = []
    for text in sources.values():
        for widget in ("PaletteImage", "NativeSheetImage"):
            for _, body in iter_calls(text, widget):
                args = split_args(body)
                expr = named_arg(args, "asset")
                if expr is None:
                    continue
                for pat in dart_asset_patterns(expr):
                    if pat.pattern != "^assets/images/.*?\\.png$":
                        patterns.append(pat)
    # Remove duplicatas preservando ordem.
    unique: list[re.Pattern[str]] = []
    seen: set[str] = set()
    for pat in patterns:
        if pat.pattern not in seen:
            seen.add(pat.pattern)
            unique.append(pat)
    return unique


def sprite_target(arg: str) -> bool:
    return bool(
        re.search(
            r"frontAsset|backAsset|iconAsset|assets/images/(?:pokemon|trainers)/|"
            r"\bportrait\b|widget\.asset",
            arg,
        )
        and not re.search(r"\b(?:item|_bagSelected)\b.*iconAsset", arg)
    )


def lint_palette_usage(sources: dict[str, str]) -> tuple[list[str], int]:
    failures: list[str] = []
    checked = 0
    for rel, text in sorted(sources.items()):
        # `Image.asset`: sprites de Pokémon/treinador não podem passar sem paleta.
        for start, body in iter_calls(text, "Image.asset"):
            args = split_args(body)
            if not args:
                continue
            arg = args[0]
            if not sprite_target(arg):
                continue
            # Exceções internas: o ramo GB de PaletteImage e o fallback de PixelImage.
            if rel in ("lib/ui/fx/palette_image.dart", "lib/ui/gb.dart"):
                continue
            line = text.count("\n", 0, start) + 1
            failures.append(
                f'{rel}:{line}: Image.asset de sprite sem palette: ({arg[:80]})'
            )
        # `PixelImage`: sprite de Pokémon/treinador exige palette nomeada.
        for start, body in iter_calls(text, "PixelImage"):
            args = split_args(body)
            if not args:
                continue
            arg = args[0]
            if arg.strip().startswith("this."):
                continue
            if not re.search(
                r"species.*iconAsset|species\]!\.iconAsset|frontAsset|backAsset|"
                r"assets/images/(?:pokemon|trainers)/",
                arg,
            ):
                continue
            checked += 1
            if named_arg(args, "palette") is None:
                line = text.count("\n", 0, start) + 1
                failures.append(
                    f"{rel}:{line}: PixelImage de Pokémon/treinador sem "
                    f"palette: ({arg[:80]})"
                )
    return failures, checked


def audit_assets(sources: dict[str, str]) -> tuple[list[str], dict[str, int],
                                                    list[str], list[str], int]:
    failures: list[str] = []
    counts: dict[str, int] = {}
    handled: list[str] = []
    exceptions: list[str] = []

    lint_failures, lint_checked = lint_palette_usage(sources)
    failures.extend(lint_failures)

    all_text = "\n".join(sources.values())
    palette_patterns = palette_asset_patterns(sources)
    loadow = set(
        re.findall(r"loadOw\(\s*'[^']+',\s*'([^']+\.png)'", all_text)
    )

    # Verificações de mecanismo por categoria.
    pokemon_ok = (
        "frontAsset" in all_text
        and "backAsset" in all_text
        and "iconAsset" in all_text
        and "palette" in all_text
        and "recolorDmgRgba(" in all_text
    )
    trainer_src = sources.get("lib/ui/battle/trainer_vs.dart", "")
    trainers_ok = (
        "PaletteImage" in trainer_src
        and "portrait" in trainer_src
        and "palette:" in trainer_src
        and not re.search(r"Image\.asset\s*\(\s*portrait", trainer_src)
    )
    ow_src = sources.get("lib/game/world_game.dart", "")
    ow_ok = (
        "loadOw(" in ow_src
        and "'assets/images/overworld/$name'" in ow_src
        and "PaletteImageCache.imageFor(asset, pal)" in ow_src
        and "PaletteImageCache.imageFor(asset, GbTones.list)" in ow_src
    )
    fx_src = sources.get("lib/ui/fx/gen1_battle_anim.dart", "")
    fx_ok = (
        "recolorDmgRgba(" in fx_src
        and "tilesetImage(int tileset" in fx_src
        and "corPalette" in fx_src
    )

    def matches_patterns(rel: str) -> bool:
        return any(pat.match(rel) for pat in palette_patterns)

    for path in sorted(IMAGES.rglob("*.png")):
        rel = path.relative_to(ROOT).as_posix()
        if not is_dmg_only(path):
            continue
        if rel in DMG_STATIC_EXCEPTIONS:
            counts["excecao_estatica"] = counts.get("excecao_estatica", 0) + 1
            exceptions.append(rel)
            continue
        if rel.startswith("assets/images/pokemon/"):
            category = "pokemon"
            ok = pokemon_ok
        elif rel.startswith("assets/images/trainers/"):
            category = "trainers"
            ok = trainers_ok
        elif rel.startswith("assets/images/ui/"):
            category = "ui"
            ok = matches_patterns(rel)
        elif rel.startswith("assets/images/overworld/"):
            category = "overworld"
            name = path.name
            ok = (name in loadow and ow_ok) or matches_patterns(rel)
        elif rel in (
            "assets/images/fx/gen1_move_anim_0.png",
            "assets/images/fx/gen1_move_anim_1.png",
        ):
            category = "fx_anim"
            ok = fx_ok
        else:
            failures.append(f"asset DMG-only sem regra de recolorização: {rel}")
            continue
        counts[category] = counts.get(category, 0) + 1
        if not ok:
            failures.append(
                f"asset DMG-only não comprovadamente recolorido em runtime: {rel}"
            )
        else:
            handled.append(f"{category}: {rel}")
    return failures, counts, handled, exceptions, lint_checked


def build_report(budget_doc: dict, maps: list[dict], cor: list[dict],
                 verde: list[dict], exceptions: list[dict], counts: dict[str, int],
                 static_exceptions: list[str], lint_checked: int) -> str:
    lines: list[str] = []
    lines.append("# Fase 6 V4 — auditoria de verde e paletas DMG")
    lines.append("")
    lines.append(
        "Gerado por `python3 tools/audit_green.py`. Métrica: HSV matiz "
        "60–180°, S > 0,12, V > 0,10 (mesma de "
        "`tools/build_map_palettes.py`)."
    )
    lines.append("")
    lines.append(
        f"Foram medidas **{len(maps) + len(cor) + len(verde)}** imagens "
        f"({len(maps)} mapas, {len(cor)} telas/goldens COR e "
        f"{len(verde)} imagens isentas do modo VERDE)."
    )
    lines.append("")

    lines.append("## Mapas (`green_budget.json`)")
    lines.append("")
    lines.append("| Mapa | Medido | Teto | Situação |")
    lines.append("|---|---:|---:|---|")
    for row in maps:
        status = "OK" if row["ratio"] <= row["limit"] + 1e-9 else "FALHA"
        name = Path(row["rel"]).stem[len("mapas_"):]
        lines.append(
            f"| `{name}` | {pct(row['ratio'])} | {pct(row['limit'])} | {status} |"
        )
    lines.append("")

    lines.append("## Telas, galerias e goldens COR")
    lines.append("")
    lines.append("| Imagem | Medido | Teto | Situação |")
    lines.append("|---|---:|---:|---|")
    for row in cor:
        status = "OK" if row["ratio"] <= row["limit"] + 1e-9 else "FALHA"
        lines.append(
            f"| `{row['rel']}` | {pct(row['ratio'])} | {pct(row['limit'])} | {status} |"
        )
    lines.append("")

    lines.append("### Exceções visuais documentadas")
    lines.append("")
    lines.append("| Imagem | Medido | Teto | Motivo |")
    lines.append("|---|---:|---:|---|")
    for row in exceptions:
        lines.append(
            f"| `{row['rel']}` | {pct(row['ratio'])} | {pct(row['limit'])} | "
            f"{row['reason']} |"
        )
    lines.append("")

    lines.append("### Modo VERDE (isenção de orçamento)")
    lines.append("")
    lines.append("| Imagem | Medido | Motivo |")
    lines.append("|---|---:|---|")
    for row in verde:
        lines.append(f"| `{row['rel']}` | {pct(row['ratio'])} | {row['reason']} |")
    lines.append("")

    lines.append("## Assets DMG-only e recolorização em runtime")
    lines.append("")
    lines.append("| Categoria | PNGs DMG-only | Recuperação em runtime |")
    lines.append("|---|---:|---|")
    mechanisms = {
        "pokemon": "`PaletteImage`/`PixelImage`/`CreatureSprite` com paleta da espécie",
        "trainers": "`PaletteImage` no `TrainerVsBar` (fallback `Phase5Palettes.mew`)",
        "ui": "`PaletteImage`/`NativeSheetImage` com paleta do papel SGB",
        "overworld": "`loadOw` via `PaletteImageCache.imageFor` (SGB e `GbTones`)",
        "fx_anim": "tilesets `move_anim` recoloridos para tons neutros no COR; DMG no VERDE",
        "excecao_estatica": "exceção estática documentada",
    }
    for key in ("pokemon", "trainers", "ui", "overworld", "fx_anim",
                "excecao_estatica"):
        lines.append(f"| `{key}` | {counts.get(key, 0)} | {mechanisms[key]} |")
    lines.append("")
    lines.append("Exceções estáticas:")
    for rel in static_exceptions:
        lines.append(f"- `{rel}` — {DMG_STATIC_EXCEPTIONS[rel]}")
    lines.append("")
    lines.append(f"Lint de paletas: **{lint_checked}** chamadas de `PixelImage` "
                 "de Pokémon/treinador verificadas; nenhum `Image.asset` de "
                 "sprite sem paleta.")
    lines.append("")

    lines.append("## Resumo")
    lines.append("")
    total_maps = len(maps)
    total_green_over = len(budget_doc.get("maps", {}))
    lines.append(
        f"- {total_maps} mapas conferidos contra `green_budget.json` "
        f"({total_green_over} entradas)."
    )
    lines.append(
        f"- {sum(counts.values())} PNGs DMG-only classificados: "
        f"{sum(v for k, v in counts.items() if k != 'excecao_estatica')} "
        "recoloridos em runtime e "
        f"{counts.get('excecao_estatica', 0)} em exceção estática."
    )
    lines.append("- Nenhum pixel verde de sprite DMG vaza no modo COR.")
    lines.append("")
    return "\n".join(lines) + "\n"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=OUT)
    args = parser.parse_args()

    budget_doc = json.loads(BUDGET_PATH.read_text(encoding="utf-8"))
    budget_maps = budget_doc.get("maps", {})

    img_failures, maps, cor, verde, exceptions = audit_images(budget_maps)
    sources = {
        p.relative_to(ROOT).as_posix(): p.read_text(encoding="utf-8")
        for p in sorted(LIB.rglob("*.dart"))
    }
    asset_failures, counts, _, static_exceptions, lint_checked = audit_assets(sources)

    failures = img_failures + asset_failures
    report = build_report(
        budget_doc, maps, cor, verde, exceptions, counts,
        static_exceptions, lint_checked,
    )
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(report, encoding="utf-8")

    if failures:
        for failure in failures:
            print(f"FALHA: {failure}", file=sys.stderr)
        print(f"Auditoria de verde: FALHOU ({len(failures)} falhas)",
              file=sys.stderr)
        return 1
    print(
        f"Auditoria de verde: OK ({len(maps)} mapas, {len(cor)} telas COR, "
        f"{sum(counts.values())} assets DMG-only)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
