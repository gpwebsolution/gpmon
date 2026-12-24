#!/usr/bin/env python3
"""Audita o escopo Red-only e a remoção de extras das fases anteriores.

Falha quando recursos fora do Pokémon Red reaparecem no runtime:
  * versão Azul/seletor de versão (`gameVersion`, `wild_blue`, `prizes_blue`, textos);
  * shiny/brilhantes, raridade, filtro RARAS, selos RARA/LEND. e ONDE ENCONTRAR;
  * evento pós-jogo de Mew (`event_mew`, `postgameOnly`, `rareEncounterId`);
  * dia/noite e clima extras (motor, campos de batalha e opções);
  * referências a GBC no runtime ou textos;
  * Modo Teste no save/menu normal (QA só por `kDebugMode` ou `GPMON_QA`).

Uso:
    python3 tools/audit_scope.py
    python3 tools/audit_scope.py --out /tmp/escopo.md
"""

from __future__ import annotations

import argparse
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "docs" / "evidencia" / "escopo.md"

RUNTIME_DIRS = [
    ROOT / "lib",
    ROOT / "assets" / "data" / "gen1",
    ROOT / "assets" / "maps" / "gen1",
    ROOT / "assets" / "scripts" / "gen1",
]
STRING_FILES = [
    ROOT / "assets" / "data" / "strings_pt.json",
    ROOT / "assets" / "data" / "strings_en.json",
]

FORBIDDEN_FILES = [
    "assets/data/gen1/rarity.json",
    "assets/data/gen1/wild_blue.json",
    "assets/data/gen1/prizes_blue.json",
    "lib/game/dex_sources.dart",
    "lib/game/shiny.dart",
    "lib/game/world/day_cycle.dart",
    "lib/game/world/weather.dart",
    "lib/ui/battle/battle_climate.dart",
    "tools/build_rarity.py",
]

FORBIDDEN_FILE_NAMES = re.compile(
    r"(rarity|shiny|wild_blue|prizes_blue|dex_sources|day_cycle|weather|battle_climate)",
    re.I,
)

# Linhas permitidas apenas como limpeza de saves/opções legadas.
ALLOWED_CLEANUP_LINES = {
    "merged.remove('dayNight');",
    "merged.remove('weather');",
    "merged.remove('shinyEnabled');",
    "merged.remove('testMode');",
}

RUNTIME_FORBIDDEN = re.compile(
    r"gameVersion|wild_blue|prizes_blue|shinyEnabled|shinyPalette|\bshiny\b|"
    r"rarity\.json|\brarity\b|dex_sources|rareEncounterId|postgameOnly|"
    r"event_mew|mew_event_object|MEW_EVENT_FLAG|WeatherKind|DayPhase|"
    r"battleWeather|battleDayPhase|dayNight|\bweather\b|\bGBC\b|\bgbc\b",
    re.I,
)

# Arquivos de QA que podem citar testMode (portão de compilação no controller).
TESTMODE_ALLOWED = {
    "lib/game/controller.dart",
    "lib/game/test_mode_logic.dart",
    "lib/ui/test_panel_overlay.dart",
}
TESTMODE_PATTERN = re.compile(r"\btestMode\b", re.I)

FORBIDDEN_STRING_KEYS = re.compile(
    r"(shiny|rarity|raras?|onde_encontrar|game_?version|newgame_version|"
    r"newgame_red|newgame_blue|opt_test_mode|help_test_mode|pause_test|"
    r"save_test_marker|test_mode_banner)",
    re.I,
)
FORBIDDEN_STRING_VALUES = re.compile(
    r"ONDE ENCONTRAR|\bBRILHANT\w*|\bSHINY\b|\bRARAS\b|\bLEND\.|"
    r"MODO TESTE|TEST MODE|\bVERS[ÃA]O\b|\bVERSIONS?\b",
    re.I,
)

EXCEPTIONS = [
    "`SPRITE_BLUE`, `blues_house.json`, `PAL_BLUEMON` e `PAL_GREENMON` são "
    "nomes do rival e paletas SGB do próprio Red, não conteúdo da versão Azul.",
    "`assets/data/gen1/green_budget.json` mede pixels verdes da auditoria "
    "visual; não é a versão Green.",
    "`POKéMON`/`Pokémon` e classes internas `PokemonType` são terminologia "
    "aceita (D31); não indicam versão Azul/Verde.",
    "As quatro linhas `merged.remove(...)` em `lib/game/options.dart` são "
    "limpeza de campos legados de saves antigos, não opções ativas.",
    "`testMode` só existe em `controller.dart`, `test_mode_logic.dart` e "
    "`test_panel_overlay.dart`, atrás de `kDebugMode`/`GPMON_QA`, sem UI de "
    "pausa e sem gravação no save.",
    "Textos do Red que usam “brilhante”, “raras” ou o diário sobre Mew são "
    "conteúdo original do jogo e permanecem permitidos.",
    "`docs/historico/`, docs de decisões e evidências antigas não são runtime.",
]


def runtime_files() -> list[Path]:
    files: list[Path] = []
    for base in RUNTIME_DIRS:
        if base.is_dir():
            files.extend(
                p for p in sorted(base.rglob("*"))
                if p.is_file() and p.suffix in {".dart", ".json"}
            )
    files.extend(p for p in STRING_FILES if p.is_file())
    return files


def scan() -> tuple[list[str], dict[str, int]]:
    errors: list[str] = []
    stats = {
        "arquivos_runtime": 0,
        "arquivos_proibidos": 0,
        "ocorrencias_runtime": 0,
        "strings_pt": 0,
        "strings_en": 0,
        "mapas": 0,
    }

    for rel in FORBIDDEN_FILES:
        if (ROOT / rel).exists():
            errors.append(f"artefato proibido presente: {rel}")
    stats["arquivos_proibidos"] = len(FORBIDDEN_FILES)

    files = runtime_files()
    stats["arquivos_runtime"] = len(files)
    for path in files:
        rel = path.relative_to(ROOT).as_posix()
        if path.suffix == ".json" and "/maps/" in f"/{rel}":
            stats["mapas"] += 1
        if path in STRING_FILES:
            continue
        if FORBIDDEN_FILE_NAMES.search(path.stem):
            errors.append(f"nome de arquivo proibido no runtime: {rel}")
        try:
            lines = path.read_text(encoding="utf-8", errors="ignore").splitlines()
        except OSError as exc:
            errors.append(f"falha lendo {rel}: {exc}")
            continue
        for no, line in enumerate(lines, 1):
            if line.strip() in ALLOWED_CLEANUP_LINES:
                continue
            if RUNTIME_FORBIDDEN.search(line):
                stats["ocorrencias_runtime"] += 1
                errors.append(
                    f"termo fora do escopo em {rel}:{no}: {line.strip()[:120]}"
                )
            if TESTMODE_PATTERN.search(line) and rel not in TESTMODE_ALLOWED:
                stats["ocorrencias_runtime"] += 1
                errors.append(
                    f"testMode fora do portão de QA em {rel}:{no}: "
                    f"{line.strip()[:120]}"
                )

    for rel in ("lib/game/models.dart", "lib/game/save_storage.dart"):
        path = ROOT / rel
        if path.exists() and TESTMODE_PATTERN.search(
            path.read_text(encoding="utf-8", errors="ignore")
        ):
            errors.append(f"testMode não pode existir no save/modelo: {rel}")

    controller = ROOT / "lib/game/controller.dart"
    ctrl_text = controller.read_text(encoding="utf-8") if controller.exists() else ""
    for required in ("kDebugMode", "GPMON_QA"):
        if required not in ctrl_text:
            errors.append(f"portão de QA ausente em controller.dart: {required}")

    pause = ROOT / "lib/ui/pause_overlay.dart"
    pause_text = pause.read_text(encoding="utf-8") if pause.exists() else ""
    for forbidden in ("openTestPanel", "_MenuItem.test", "MODO TESTE"):
        if forbidden in pause_text:
            errors.append(f"entrada de Modo Teste no menu de pausa: {forbidden}")

    for path in STRING_FILES:
        if not path.is_file():
            errors.append(f"arquivo de strings ausente: {path.name}")
            continue
        data = json.loads(path.read_text(encoding="utf-8"))
        strings = data.get("strings", data)
        lang = path.stem.replace("strings_", "")
        stats[f"strings_{lang}"] = len(strings)
        for key, value in strings.items():
            if FORBIDDEN_STRING_KEYS.search(str(key)):
                errors.append(f"chave proibida em {path.name}: {key}")
            if not isinstance(value, str):
                continue
            if key.startswith("test_") and value in {
                "MODO TESTE", "TEST MODE", "QA — BUILD DE TESTE", "QA — TEST BUILD"
            }:
                continue
            if FORBIDDEN_STRING_VALUES.search(value):
                errors.append(f"texto proibido em {path.name}:{key}: {value!r}")

    return errors, stats


def render(errors: list[str], stats: dict[str, int]) -> str:
    status = "OK" if not errors else "FALHA"
    lines = [
        "# Evidência — auditoria de escopo Red-only",
        "",
        "Gerado por `python3 tools/audit_scope.py`.",
        "",
        f"- Resultado: **{status}**",
        f"- Arquivos de runtime auditados: **{stats['arquivos_runtime']}** "
        f"({stats['mapas']} mapas)",
        f"- Artefatos proibidos verificados ausentes: "
        f"**{stats['arquivos_proibidos']}**",
        f"- Strings PT/EN: **{stats['strings_pt']}/{stats['strings_en']}**",
        f"- Ocorrências proibidas no runtime: **{stats['ocorrencias_runtime']}**",
        "",
        "## Regras verificadas",
        "",
        "- Sem `rarity.json`, `wild_blue.json`, `prizes_blue.json`, "
        "`dex_sources.dart`, `shiny.dart` ou motores extras de dia/noite e clima.",
        "- Sem `gameVersion`, seleção Azul/Verde, shiny, raridade, filtro RARAS, "
        "selos RARA/LEND., ONDE ENCONTRAR ou referências GBC no runtime.",
        "- Sem evento pós-jogo de Mew (`event_mew`, `postgameOnly`, "
        "`rareEncounterId`); a rota de obtenção é coberta por "
        "`audit_obtainable.py` (Mew inalcançável no Red).",
        "- Modo Teste restrito a `kDebugMode`/`GPMON_QA`, fora do menu de pausa "
        "e sem campo no save/modelo.",
        "",
        "## Exceções documentadas",
        "",
    ]
    lines += [f"- {entry}" for entry in EXCEPTIONS]
    lines += ["", "## Ocorrências", ""]
    if errors:
        lines += [f"- {err}" for err in errors]
    else:
        lines.append("Nenhuma ocorrência fora do escopo.")
    lines.append("")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=OUT)
    args = parser.parse_args()

    errors, stats = scan()
    report = render(errors, stats)
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(report, encoding="utf-8")
    try:
        shown = args.out.resolve().relative_to(ROOT)
    except ValueError:
        shown = args.out
    print(
        f"escopo: {stats['arquivos_runtime']} arquivos, "
        f"{len(errors)} falhas → {shown}"
    )
    if errors:
        for err in errors:
            print("  - " + err)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
