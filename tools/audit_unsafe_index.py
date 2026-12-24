#!/usr/bin/env python3
"""Audita padrões de indexação/cast/nulação inseguros em `lib/`.

Regras (Fase 0.4):
  * `.first`, `.last`, `.single` e `.reduce(` em coleções possivelmente
    vazias, salvo guarda visível (isEmpty/isNotEmpty/length/ternário/clamp)
    ou exceção aceita e justificada.
  * `Data.<mapa>[...]!` e `!` em `NpcDef`/`DialogRequest` sem checagem
    visível, salvo invariante documentada.
  * `as <tipo>` sobre mapas/JSON: casts anuláveis e arquivos de adaptadores
    de JSON versionado entram como aceitos; os demais precisam de guarda ou
    justificativa.
  * Indexação por cursor (`_cursor`, `_page`, `_slotCursor`, ...) em listas
    de dados (`pages`, `lines`, `choices`, `slots`, `team`, `entries`,
    `targets`, `moves`, `species`, `items`, `saveSlots`) sem guarda/clamp.

Cada achado é classificado como `seguro`, `aceito` (com motivo) ou
`pendente`. Qualquer `pendente` faz o script falhar (exit 1). O relatório
fica em `docs/evidencia/unsafe_index.md`.

Uso:
    python3 tools/audit_unsafe_index.py
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LIB = ROOT / "lib"
OUT = ROOT / "docs" / "evidencia" / "unsafe_index.md"

FIRST_LAST_RE = re.compile(r"\.(first|last|single)\b|\.reduce\(")
DATA_NULL_RE = re.compile(r"Data\.[A-Za-z_]\w*\[[^\]]+\]!")
REQ_NULL_RE = re.compile(
    r"(?:\breq|\bnpc|\bdialog|\brequest|\bwidget\.req)\.\w+!"
    r"|properties\[[^\]]+\]!"
)
CAST_RE = re.compile(r"\bas\s+(int|double|num|bool|String|List|Map)\b(\??)")

GUARD_RE = re.compile(
    r"\.isEmpty"
    r"|\.isNotEmpty"
    r"|\.length\s*(?:==|>|>=|<|<=)"
    r"|\bclamp\("
    r"|!= null"
    r"|== null"
    r"|containsKey"
    r"|\bfor\s*\("
    r"|\bif\s*\([^)]*(?:<|>|<=|>=)[^)]*\)"
    r"|orElse"
    r"|\bis\s+(?:num|String|List|Map|bool)\b"
    r"|\b\w+\s*<\s*[\w.]*length\b"
    r"|\b\w+\s*>=\s*[\w.]*length\b"
)

CURSOR_VARS = {
    "_cursor",
    "_page",
    "_shown",
    "_slotCursor",
    "_summaryIdx",
    "_tmTarget",
    "_ppTarget",
    "_bagStart",
    "_safePage",
    "index",
    "idx",
}
INDEX_BASES = {
    "pages",
    "lines",
    "choices",
    "slots",
    "team",
    "entries",
    "targets",
    "moves",
    "species",
    "items",
    "saveSlots",
    "textPages",
    "box",
    "boxes",
    "movesList",
    "actions",
}
INDEX_RE = re.compile(
    r"([A-Za-z_]\w*(?:\.[A-Za-z_]\w*)*)\[([^\[\]]+)\]"
)

# Exceções aceitas para `.first`/`.last`/`.single`/`.reduce`: (arquivo, trecho).
FIRST_LAST_ACCEPTED = [
    (
        "lib/ui/fx/atlas.dart",
        "_frameRects.first",
        "FxSprite só é criado com frames >= 1; _frameRects nasce com um retângulo",
    ),
    (
        "lib/ui/fx/timeline.dart",
        "_keys.first",
        "FxTrack lança StateError imediatamente acima quando _keys está vazio",
    ),
    (
        "lib/ui/fx/timeline.dart",
        "_keys.last",
        "FxTrack lança StateError imediatamente acima quando _keys está vazio",
    ),
    (
        "lib/game/field_moves.dart",
        "moveIds.first",
        "cada FieldMove tem conjunto constante não vazio de ids",
    ),
    (
        "lib/game/app_state.dart",
        "_screens.last",
        "ScreenStack nasce com uma tela e pop() nunca remove a última",
    ),
    (
        "lib/game/input.dart",
        "_handlers.last",
        "os três usos são precedidos por checagem de _handlers.isEmpty",
    ),
    (
        "lib/game/data/models.dart",
        "types.first",
        "gen1_adapter rejeita espécie sem tipos na carga",
    ),
    (
        "lib/game/data/models.dart",
        "slots.first",
        "pick() retorna null antes quando slots está vazio",
    ),
    (
        "lib/game/world/fishing.dart",
        "rod.slots.first",
        "fishing.json versionado garante slot na vara antiga (testes de dados)",
    ),
    (
        "lib/game/crash_log.dart",
        "text.split('\\n').first",
        "split sempre devolve ao menos um segmento",
    ),
    (
        "lib/game/save_storage.dart",
        "e.uri.pathSegments.last",
        "URI de arquivo sempre tem segmento final",
    ),
    (
        "lib/game/audio/audio_backend.dart",
        "list.first",
        "preload retorna antes quando a lista de assets está vazia",
    ),
    (
        "lib/game/audio/audio_backend.dart",
        "onPlayerComplete.first",
        "Stream onPlayerComplete emite um evento por reprodução; .first aguarda o fim",
    ),
    (
        "lib/ui/battle/battle_effects.dart",
        "wavyAtoms.first",
        "wavy só é true quando wavyAtoms.isNotEmpty (checagem na mesma função)",
    ),
    (
        "lib/game/battle.dart",
        "typesOf(s).first",
        "toda espécie carregada tem ao menos um tipo validado na carga",
    ),
    (
        "lib/game/battle.dart",
        "chosen.first",
        "slots vazio retorna Data.struggle antes de montar chosen",
    ),
    (
        "lib/game/battle.dart",
        "bench.first",
        "bench vazio retorna null antes de chegar ao fallback",
    ),
]

# Exceções aceitas para `!` em Data./NpcDef/DialogRequest.
NULL_ACCEPTED = [
    (
        "lib/game/models.dart",
        "Data.moves[id]!",
        "id de golpe vem de learnsets/TMs do dataset Gen 1 validado na carga",
    ),
    (
        "lib/game/models.dart",
        "Data.species[speciesId]!",
        "Creature.create rejeita espécie desconhecida; dataset validado",
    ),
    (
        "lib/game/battle.dart",
        "Data.moves[pending.moveId]!",
        "aprendizado pendente só recebe golpes de learnset/evolução validados",
    ),
    (
        "lib/game/battle.dart",
        "Data.moves[copied]!",
        "Transform copia ids de golpes existentes na própria batalha",
    ),
    (
        "lib/game/battle.dart",
        "Data.moves[id]!",
        "learnset validado contra moves.json na carga dos dados",
    ),
    (
        "lib/game/controller.dart",
        "Data.species[id]!",
        "Gen1DataLoader confere cada starter contra species.json",
    ),
]

# Arquivos de dados versionados/gerados: casts diretos aceitos.
CAST_FILE_ACCEPTED = {
    "lib/game/data/gen1_adapter.dart": (
        "converte JSON versionado de assets/data/gen1, validado por gen1_data_test"
    ),
    "lib/game/data/gen1_loader.dart": (
        "lê JSON versionado de assets/data e devolve erros de carga explícitos"
    ),
    "lib/game/world/tiled_loader.dart": (
        "lê Tiled JSON gerado por tools/ e validado por gen1_maps_test"
    ),
    "lib/ui/fx/gen1_battle_anim.dart": (
        "lê animações geradas e validadas por gen1_battle_anims_test"
    ),
    "lib/ui/fx/move_anims.dart": (
        "lê move_anims.json gerado e validado por fx_atlas_test"
    ),
    "lib/ui/fx/atlas.dart": (
        "lê atlas JSON gerado e validado por fx_atlas_test"
    ),
    "lib/game/world_game.dart": (
        "lê propriedades de mapa geradas por tools/build_maps_from_pokered.py"
    ),
    "lib/game/world/map_models.dart": (
        "modelos de mapa carregados de Tiled JSON gerado e validado por gen1_maps_test"
    ),
    "lib/ui/fx/red_font.dart": (
        "lê red_font.json gerado e validado por fx_atlas_test/red_font_test"
    ),
}


def context(lines: list[str], idx: int, window: int = 6) -> str:
    return "\n".join(lines[max(0, idx - window) : idx + 1])


def guarded(ctx: str, line: str) -> bool:
    return bool(GUARD_RE.search(ctx) or GUARD_RE.search(line))


def find_accepted(accepted: list[tuple[str, str, str]], rel: str, line: str):
    for path, needle, reason in accepted:
        if path == rel and needle in line:
            return reason
    return None


def audit() -> tuple[list[dict], list[str], int]:
    rows: list[dict] = []
    failures: list[str] = []
    checked = 0
    for path in sorted(LIB.rglob("*.dart")):
        rel = path.relative_to(ROOT).as_posix()
        lines = path.read_text(encoding="utf-8").splitlines()
        for i, line in enumerate(lines):
            if line.lstrip().startswith("//"):
                continue
            ctx = context(lines, i)
            checked += 1

            if FIRST_LAST_RE.search(line):
                checked += 1
                reason = find_accepted(FIRST_LAST_ACCEPTED, rel, line)
                if guarded(ctx, line):
                    status, note = "seguro", "guarda visível no contexto"
                elif reason:
                    status, note = "aceito", reason
                else:
                    status, note = "pendente", "sem guarda nem justificativa"
                    failures.append(f"{rel}:{i + 1}: {line.strip()}")
                rows.append({
                    "file": rel, "line": i + 1, "rule": "first_last",
                    "snippet": line.strip(), "status": status, "note": note,
                })

            if DATA_NULL_RE.search(line) or REQ_NULL_RE.search(line):
                checked += 1
                reason = find_accepted(NULL_ACCEPTED, rel, line)
                if guarded(ctx, line):
                    status, note = "seguro", "checagem visível no contexto"
                elif reason:
                    status, note = "aceito", reason
                else:
                    status, note = "pendente", "sem checagem nem justificativa"
                    failures.append(f"{rel}:{i + 1}: {line.strip()}")
                rows.append({
                    "file": rel, "line": i + 1, "rule": "null_assert",
                    "snippet": line.strip(), "status": status, "note": note,
                })

            for m in CAST_RE.finditer(line):
                checked += 1
                nullable = m.group(2) == "?"
                reason = CAST_FILE_ACCEPTED.get(rel)
                if guarded(ctx, line):
                    status, note = "seguro", "checagem visível no contexto"
                elif nullable:
                    status, note = "aceito", (
                        "cast anulável sobre campo opcional de mapa controlado"
                    )
                elif reason:
                    status, note = "aceito", reason
                else:
                    status, note = "pendente", "cast direto sem validação"
                    failures.append(f"{rel}:{i + 1}: {line.strip()}")
                rows.append({
                    "file": rel, "line": i + 1, "rule": "cast",
                    "snippet": line.strip(), "status": status, "note": note,
                })

            for m in INDEX_RE.finditer(line):
                base = m.group(1)
                idx_expr = m.group(2).strip()
                last = base.split(".")[-1]
                if last not in INDEX_BASES:
                    continue
                if not any(v in idx_expr for v in CURSOR_VARS):
                    continue
                if "clamp(" in idx_expr:
                    continue
                checked += 1
                if guarded(ctx, line):
                    status, note = "seguro", "guarda visível no contexto"
                else:
                    status, note = "pendente", "índice por cursor sem guarda"
                    failures.append(f"{rel}:{i + 1}: {line.strip()}")
                rows.append({
                    "file": rel, "line": i + 1, "rule": "cursor_index",
                    "snippet": line.strip(), "status": status, "note": note,
                })
    return rows, failures, checked


def write_report(rows: list[dict], failures: list[str], checked: int) -> None:
    counts = {"seguro": 0, "aceito": 0, "pendente": 0}
    for r in rows:
        counts[r["status"]] += 1
    by_rule: dict[str, dict[str, int]] = {}
    for r in rows:
        bucket = by_rule.setdefault(
            r["rule"], {"seguro": 0, "aceito": 0, "pendente": 0}
        )
        bucket[r["status"]] += 1
    out = [
        "# Auditoria de indexação e casts inseguros (Fase 0.4)",
        "",
        "Gerado por `python3 tools/audit_unsafe_index.py`.",
        "",
        f"- Linhas verificadas em `lib/`: **{checked}**.",
        f"- Achados: **{len(rows)}** — seguros **{counts['seguro']}**, "
        f"aceitos com motivo **{counts['aceito']}**, "
        f"pendentes **{counts['pendente']}**.",
        "- Regras: `.first/.last/.single/.reduce`, `Data.*[...]!` e `!` em "
        "`NpcDef`/`DialogRequest`, casts `as`, e indexação por cursor em "
        "listas de dados.",
        "",
        "## Por regra",
        "",
        "| Regra | Seguros | Aceitos | Pendentes |",
        "|---|---:|---:|---:|",
    ]
    labels = {
        "first_last": "`.first/.last/.single/.reduce`",
        "null_assert": "`!` em Data./NpcDef/DialogRequest",
        "cast": "casts `as`",
        "cursor_index": "índice por cursor",
    }
    for rule in ("first_last", "null_assert", "cast", "cursor_index"):
        b = by_rule.get(rule, {"seguro": 0, "aceito": 0, "pendente": 0})
        out.append(
            f"| {labels[rule]} | {b['seguro']} | {b['aceito']} | "
            f"{b['pendente']} |"
        )
    pending = [r for r in rows if r["status"] == "pendente"]
    if pending:
        out += ["", "## Pendências", "", "| Arquivo | Linha | Trecho |", "|---|---:|---|"]
        for r in pending:
            snippet = r["snippet"].replace("|", "\\|")
            out.append(f"| `{r['file']}` | {r['line']} | `{snippet}` |")
    accepted = [r for r in rows if r["status"] == "aceito"]
    if accepted:
        out += [
            "",
            "## Exceções aceitas com justificativa",
            "",
            "| Arquivo | Linha | Motivo | Trecho |",
            "|---|---:|---|---|",
        ]
        for r in accepted:
            snippet = r["snippet"].replace("|", "\\|")
            note = r["note"].replace("|", "\\|")
            out.append(
                f"| `{r['file']}` | {r['line']} | {note} | `{snippet}` |"
            )
    out.append("")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text("\n".join(out), encoding="utf-8")


def main() -> int:
    global OUT
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", type=Path, default=OUT)
    args = ap.parse_args()
    OUT = args.out
    rows, failures, checked = audit()
    write_report(rows, failures, checked)
    counts = {"seguro": 0, "aceito": 0, "pendente": 0}
    for r in rows:
        counts[r["status"]] += 1
    print(
        f"audit_unsafe_index: {len(rows)} achado(s) — "
        f"{counts['seguro']} seguro(s), {counts['aceito']} aceito(s), "
        f"{counts['pendente']} pendente(s) [relatório: {OUT.relative_to(ROOT)}]"
    )
    if failures:
        for f in failures[:30]:
            print(f"  PENDENTE: {f}", file=sys.stderr)
        if len(failures) > 30:
            print(f"  ... e mais {len(failures) - 30}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
