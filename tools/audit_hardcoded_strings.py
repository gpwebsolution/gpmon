#!/usr/bin/env python3
"""Audita textos de jogo literais em `lib/` (fora de strings_*.json).

Regras:
  * listra toda string com aparência de português encontrada em `lib/` fora de
    comentários;
  * isenta erros/exceções/logs técnicos e fallbacks de localização cujo código
    já existe em `assets/data/strings_pt.json` (Data.string/Data.format/_t/_s…);
  * falha se surgir texto de jogo fixo novo (fora de
    `tools/hardcoded_strings_baseline.json`) ou termo da v1 proibido.

Uso:
    python3 tools/audit_hardcoded_strings.py
    python3 tools/audit_hardcoded_strings.py --out docs/evidencia/hardcoded_strings.md
    python3 tools/audit_hardcoded_strings.py --update-baseline
"""

from __future__ import annotations

import argparse
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BASELINE = ROOT / "tools" / "hardcoded_strings_baseline.json"
DEFAULT_OUT = ROOT / "docs" / "evidencia" / "hardcoded_strings.md"

PT_WORD = re.compile(
    r"[áàâãéêíóôõúüçÁÀÂÃÉÊÍÓÔÕÚÇ]|"
    r"\b(voce|você|nao|não|sim|uma|um|para|com|que|seu|sua|dos|das|"
    r"esta|está|tem|foi|são|sao|poke|poké|pokémon|batalha|mundo|menu|"
    r"opção|opções|voltar|salvar|jogo|item|itens|usar|usou|recebeu|"
    r"ganhou|encontrou|nível|nivel|de|do|da|os|as|em|no|na|ao|é|se|"
    r"por|mais|já|também|aqui|isso|esse|essa)\b",
    re.I,
)
STRING_RE = re.compile(r"""('([^'\\\n]*(?:\\.[^'\\\n]*)*)'|"([^"\\\n]*(?:\\.[^"\\\n]*)*)")""")
KEY_RE = re.compile(r"""['"]([a-z0-9_]+)['"]""")

# Arquivos técnicos: mensagens de erro/carga/configuração interna.
TECH_FILES = {
    "lib/game/data.dart",
    "lib/game/data/gen1_adapter.dart",
    "lib/game/data/gen1_loader.dart",
    "lib/game/data/models.dart",
    "lib/game/world/tiled_loader.dart",
    "lib/game/world/encounters.dart",
    "lib/game/world/fishing.dart",
    "lib/game/crash_log.dart",
    "lib/game/key_bindings.dart",
    "lib/game/script/scripts.dart",
    "lib/game/test_mode_logic.dart",
    "lib/game/map_names.dart",
    "lib/game/options.dart",
    "lib/ui/safe_overlay.dart",
    "lib/ui/crash_screen.dart",
    "lib/ui/boot_splash.dart",
    "lib/ui/fx/move_anims.dart",
    "lib/ui/fx/gen1_battle_anim.dart",
    "lib/ui/fx/atlas.dart",
    "lib/ui/fx/red_font.dart",
    "lib/ui/fx/timings.dart",
    "lib/ui/fx/palette.dart",
    "lib/ui/fx/palette_image.dart",
    "lib/ui/fx/frame_clock.dart",
    "lib/ui/fx/native_sheet.dart",
    "lib/ui/fx/creature_sprite.dart",
}

TECH_LINE = re.compile(
    r"throw |Exception|assert\(|CrashLog|debugPrint|\.note\(|Error\(|"
    r"errorBuilder|DataException|StateError|FormatException|CrashApp|log\("
)
V1_FORBIDDEN = re.compile(
    r"\bEsferas?\b|\bESFERAS?\b|Líder Rocha|parceiro inicial|"
    r"Escolha seu parceiro|Use Esferas|Explore a Rota 1"
)


def strip_comments(src: str) -> str:
    # preserva quebras de linha para manter os offsets por linha estáveis
    src = re.sub(r"/\*.*?\*/", lambda m: "\n" * m.group(0).count("\n"), src, flags=re.S)
    src = re.sub(r"(?m)//[^\n]*", "", src)
    return src


def load_keys() -> set[str]:
    keys: set[str] = set()
    for rel in ("assets/data/strings_pt.json", "assets/data/strings_en.json"):
        path = ROOT / rel
        if path.exists():
            keys.update(json.loads(path.read_text(encoding="utf-8"))["strings"].keys())
    return keys


def localized_fallback_offsets(src: str, keys: set[str]) -> dict[int, str]:
    """Offsets de literais usados como fallback de chamadas com chave localizada."""
    spans: dict[int, str] = {}
    for km in KEY_RE.finditer(src):
        key = km.group(1)
        if key not in keys:
            continue
        pre = src[max(0, km.start() - 90):km.start()]
        if not re.search(r"[A-Za-z_][A-Za-z0-9_.]*\(\s*$", pre):
            continue
        seg = src[km.end():km.end() + 320]
        for lm in STRING_RE.finditer(seg):
            lit = lm.group(2) if lm.group(2) is not None else lm.group(3)
            if lit == key or lit is None:
                continue
            spans[km.end() + lm.start()] = key
    return spans


def scan() -> tuple[list[dict], dict[str, int]]:
    keys = load_keys()
    entries: list[dict] = []
    stats = {
        "arquivos": 0,
        "literais_pt": 0,
        "fallbacks": 0,
        "tecnicos": 0,
        "pendentes": 0,
    }
    for path in sorted((ROOT / "lib").rglob("*.dart")):
        rel = path.relative_to(ROOT).as_posix()
        stats["arquivos"] += 1
        src = strip_comments(path.read_text(encoding="utf-8"))
        fallbacks = localized_fallback_offsets(src, keys)
        for m in STRING_RE.finditer(src):
            start, end = m.span()
            lit = m.group(2) if m.group(2) is not None else m.group(3)
            if not lit or len(lit) < 3:
                continue
            if not PT_WORD.search(lit):
                continue
            if re.match(r"^[\w./-]+\.(json|png|ogg|dart|mp3|wav)$", lit):
                continue
            if re.match(r"^[A-Z0-9_]+$", lit):
                continue
            if re.fullmatch(r"(?:<[A-Za-z0-9_]+>)+", lit):
                continue
            stats["literais_pt"] += 1
            line_no = src.count("\n", 0, start) + 1
            line_start = src.rfind("\n", 0, start) + 1
            line_end = src.find("\n", end)
            line = src[line_start:len(src) if line_end < 0 else line_end].strip()
            if start in fallbacks:
                stats["fallbacks"] += 1
                continue
            if rel in TECH_FILES or TECH_LINE.search(line):
                stats["tecnicos"] += 1
                continue
            entries.append(
                {
                    "file": rel,
                    "line": line_no,
                    "text": lit,
                    "source": line[:160],
                }
            )
    stats["pendentes"] = len(entries)
    return entries, stats


def load_baseline() -> set[tuple[str, str]]:
    if not BASELINE.exists():
        return set()
    raw = json.loads(BASELINE.read_text(encoding="utf-8"))
    return {(e["file"], e["text"]) for e in raw.get("entries", [])}


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="")
    ap.add_argument("--update-baseline", action="store_true")
    args = ap.parse_args()

    entries, stats = scan()
    if args.update_baseline:
        payload = {
            "meta": {
                "description": "Dívida de localização: literais de jogo ainda no código (migrar para strings_pt/en).",
                "count": len(entries),
            },
            "entries": [
                {"file": e["file"], "text": e["text"]} for e in entries
            ],
        }
        BASELINE.write_text(
            json.dumps(payload, ensure_ascii=False, indent=1) + "\n",
            encoding="utf-8",
        )

    baseline = load_baseline()
    new_items = [e for e in entries if (e["file"], e["text"]) not in baseline]
    forbidden = [
        e for e in entries if V1_FORBIDDEN.search(e["text"]) or V1_FORBIDDEN.search(e["file"])
    ]

    lines = [
        "# Auditoria de strings literais em `lib/`",
        "",
        "Atualizado em 2026-12-21 · Responsável: opencode",
        "",
        f"- Arquivos Dart: **{stats['arquivos']}**",
        f"- Literais com aparência de português: **{stats['literais_pt']}**",
        f"- Fallbacks localizados com chave em `strings_*.json`: **{stats['fallbacks']}**",
        f"- Strings técnicas (erro/log/carga): **{stats['tecnicos']}**",
        f"- Textos de jogo ainda no código (baseline documentada): **{stats['pendentes']}**",
        f"- Novos textos fixos fora da baseline: **{len(new_items)}**",
        f"- Termos v1 proibidos: **{len(forbidden)}**",
        "",
    ]
    if new_items:
        lines += ["## Novos textos fixos (FALHA)", ""]
        for e in new_items:
            lines.append(f"- `{e['file']}:{e['line']}` — `{e['text'][:80]}`")
        lines.append("")
    if forbidden:
        lines += ["## Termos v1 proibidos (FALHA)", ""]
        for e in forbidden:
            lines.append(f"- `{e['file']}:{e['line']}` — `{e['text'][:80]}`")
        lines.append("")
    if entries:
        lines += ["## Baseline (pendente de migração para dados)", ""]
        for e in entries:
            lines.append(f"- `{e['file']}:{e['line']}` — `{e['text'][:90]}`")
        lines.append("")
    ok = not new_items and not forbidden
    lines.append(f"Resultado: **{'OK' if ok else 'FALHA'}**")
    report = "\n".join(lines) + "\n"

    out = Path(args.out) if args.out else DEFAULT_OUT
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(report, encoding="utf-8")
    print(
        f"audit_hardcoded_strings: {stats['literais_pt']} literais PT, "
        f"{stats['fallbacks']} fallbacks localizados, {stats['tecnicos']} técnicos, "
        f"{stats['pendentes']} na baseline, {len(new_items)} novos, "
        f"{len(forbidden)} termos v1 => {'OK' if ok else 'FALHA'}"
    )
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
