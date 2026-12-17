#!/usr/bin/env python3
"""Auditoria de assets do GPMON.

Falha (exit 1) quando encontra:
  * referência quebrada (caminho `assets/...` citado no código e ausente);
  * asset de UI declarado que não é referenciado em lugar nenhum;
  * PNG de pixel art com cor fora da paleta (quando o diretório exige 4 tons);
  * PNG de pixel art com alpha parcial (pixel art usa alpha binário 0/255).

Uso:
    python3 tools/check_assets.py
    python3 tools/check_assets.py --list   # mostra o inventário declarado

Dependência: Pillow (já usada pelos geradores em tools/).
"""
from __future__ import annotations

import argparse
import hashlib
import re
import sys
from pathlib import Path

import warnings

warnings.filterwarnings("ignore", category=DeprecationWarning)

ROOT = Path(__file__).resolve().parent.parent
PUBSPEC = ROOT / "pubspec.yaml"
LIB = ROOT / "lib"

IMAGE_EXT = {".png", ".webp", ".jpg", ".jpeg"}
ASSET_EXT = IMAGE_EXT | {".ogg", ".mp3", ".wav", ".json", ".ttf", ".otf"}

# Diretórios cujo conteúdo é carregado dinamicamente (por id/nome em runtime).
# Não faz sentido exigir referência literal para eles.
DYNAMIC_IMAGE_DIRS = {
    "characters",
    "creatures",
    "items",
    "badges",
    "chars",
    "fx",
    "pokemon",
    "trainers",
    "overworld",
    "tilesets",
    "blocksets",
    "ui",
}

# Diretórios de pixel art que DEVEM ter alpha binário.
PIXEL_ART_DIRS = {
    "creatures",
    "items",
    "badges",
    "chars",
    "fx",
    "pokemon",
    "trainers",
    "overworld",
    "tilesets",
    "ui",
}

# Diretórios que DEVEM usar estritamente 4 tons (paleta do Game Boy).
STRICT_4COLOR_DIRS = {"pokemon"}

# Arte legada gerada por script que ainda tem alpha parcial e será refeita na
# Fase 3. Por enquanto gera AVISO em vez de erro (dívida rastreada em PENDENCIAS).
PENDING_REART_DIRS = {"items", "fx"}

# Repetição intencional (documentada em docs/STATUS.md):
#  * ícones Gen 1 compartilham as 10 formas do Red (gfx/icons);
#  * retratos 013/021 e 027/028 apontam para o mesmo bitmap no Red;
#  * criaturas v1 são arte legada ainda necessária ao fallback Data.load().
DUPLICATE_ALLOWED_PREFIXES = (
    "assets/images/pokemon/icons/",
    "assets/images/creatures/",
    "assets/images/trainers/",
)
MEDIA_EXT = IMAGE_EXT | {".ogg", ".mp3", ".wav"}

REF_RE = re.compile(r"assets/[A-Za-z0-9_./\-]+\.(?:png|webp|jpg|jpeg|ogg|mp3|wav|json|ttf|otf)")


def load_declared_assets() -> list[Path]:
    """Lê a lista `flutter.assets` do pubspec e expande diretórios."""
    declared: list[Path] = []
    in_assets = False
    for raw in PUBSPEC.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if line.startswith("assets:"):
            in_assets = True
            continue
        if in_assets:
            if not line.startswith("- "):
                # ainda pode haver continuação (fonts), encerra a lista de assets
                if line and not line.startswith("#"):
                    in_assets = False
                continue
            entry = line[2:].strip().strip("'\"")
            if not entry.startswith("assets/"):
                continue
            p = ROOT / entry
            if p.is_dir():
                # Flutter: diretório lista apenas os arquivos diretos (não recursivo).
                declared.extend(sorted(f for f in p.iterdir() if f.is_file()))
            elif p.is_file():
                declared.append(p)
            else:
                # diretório vazio/de futuro: conta como ausência, mas não quebra
                pass
    for raw in PUBSPEC.read_text(encoding="utf-8").splitlines():
        m = re.match(r'\s*-\s*asset:\s*(\S+)', raw)
        if not m:
            continue
        p = ROOT / m.group(1).strip().strip("'\"")
        if p.is_file():
            declared.append(p)
    return sorted(set(declared))


def collect_refs() -> set[str]:
    refs: set[str] = set()
    for path in list(LIB.rglob("*.dart")) + list((ROOT / "assets" / "data").glob("*.json")):
        try:
            text = path.read_text(encoding="utf-8", errors="ignore")
        except OSError:
            continue
        for m in REF_RE.finditer(text):
            refs.add(m.group(0))
    return refs


def check_broken_refs(refs: set[str]) -> list[str]:
    errors = []
    for ref in sorted(refs):
        if "$" in ref or "{" in ref:
            continue
        if not (ROOT / ref).is_file():
            errors.append(f"referência quebrada: {ref}")
    return errors


def check_unreferenced(declared: list[Path], refs: set[str]) -> list[str]:
    lib_blob = "\n".join(
        p.read_text(encoding="utf-8", errors="ignore") for p in LIB.rglob("*.dart")
    )
    errors = []
    refs_norm = refs | {r.replace("assets/", "", 1) for r in refs}
    for f in declared:
        rel = f.relative_to(ROOT).as_posix()
        if f.suffix.lower() not in IMAGE_EXT:
            continue
        parts = f.relative_to(ROOT / "assets" / "images").parts
        if len(parts) > 1 and parts[0] in DYNAMIC_IMAGE_DIRS:
            continue
        if (
            rel in refs
            or rel.replace("assets/", "", 1) in refs_norm
            or f.name in refs_norm
            or f.name in lib_blob
        ):
            continue
        errors.append(f"asset de UI não referenciado: {rel}")
    return errors


def check_undeclared(declared: list[Path]) -> list[str]:
    """Todo arquivo em assets/ precisa estar coberto pelo pubspec."""
    declared_set = {p.resolve() for p in declared}
    errors: list[str] = []
    for f in sorted((ROOT / "assets").rglob("*")):
        if not f.is_file() or f.name.startswith(".") or f.suffix.lower() in {".md", ".txt"}:
            continue
        if f.resolve() not in declared_set:
            errors.append(f"arquivo fora do pubspec: {f.relative_to(ROOT).as_posix()}")
    return errors


def check_duplicates(declared: list[Path]) -> tuple[list[str], list[str]]:
    """Agrupa mídias por hash MD5 e aponta cópias não intencionais."""
    groups: dict[str, list[Path]] = {}
    for f in declared:
        if f.suffix.lower() not in MEDIA_EXT:
            continue
        digest = hashlib.md5(f.read_bytes()).hexdigest()
        groups.setdefault(digest, []).append(f)
    errors: list[str] = []
    warnings: list[str] = []
    for files in groups.values():
        if len(files) < 2:
            continue
        rels = [f.relative_to(ROOT).as_posix() for f in sorted(files)]
        if all(any(r.startswith(prefix) for prefix in DUPLICATE_ALLOWED_PREFIXES)
               for r in rels):
            warnings.append("duplicado intencional: " + ", ".join(rels))
        else:
            errors.append("conteúdo duplicado: " + ", ".join(rels))
    return errors, warnings


def check_pixel_art(declared: list[Path]) -> tuple[list[str], list[str]]:
    try:
        from PIL import Image
    except ImportError:
        print("AVISO: Pillow ausente; pulando checagem de cores/alpha.", file=sys.stderr)
        return [], []

    errors: list[str] = []
    warnings: list[str] = []
    images_root = ROOT / "assets" / "images"
    for f in declared:
        if f.suffix.lower() != ".png":
            continue
        try:
            rel_parts = f.relative_to(images_root).parts
        except ValueError:
            continue
        if not rel_parts:
            continue
        d = rel_parts[0]
        if d not in PIXEL_ART_DIRS:
            continue
        rel = f.relative_to(ROOT).as_posix()
        try:
            im = Image.open(f).convert("RGBA")
        except Exception as exc:  # noqa: BLE001 - queremos reportar o arquivo
            errors.append(f"PNG ilegível: {rel} ({exc})")
            continue
        pixels = list(im.getdata())
        partial = any(0 < px[3] < 255 for px in pixels)
        if partial:
            if d in PENDING_REART_DIRS:
                warnings.append(f"alpha parcial (arte legada, refazer na Fase 3): {rel}")
            else:
                errors.append(f"alpha parcial em pixel art: {rel}")
        if d in STRICT_4COLOR_DIRS:
            colors = {px[:3] for px in pixels if px[3] > 0}
            if len(colors) > 4:
                errors.append(f"mais de 4 tons ({len(colors)}): {rel}")
    return errors, warnings


def main() -> int:
    parser = argparse.ArgumentParser(description="Audita assets do GPMON")
    parser.add_argument("--list", action="store_true", help="lista assets declarados")
    args = parser.parse_args()

    declared = load_declared_assets()
    if args.list:
        for f in declared:
            print(f.relative_to(ROOT).as_posix())
        print(f"\n{len(declared)} arquivos declarados no pubspec.")

    refs = collect_refs()
    errors: list[str] = []
    errors += check_broken_refs(refs)
    errors += check_unreferenced(declared, refs)
    errors += check_undeclared(declared)
    dup_errors, dup_warnings = check_duplicates(declared)
    errors += dup_errors
    pixel_errors, warnings = check_pixel_art(declared)
    errors += pixel_errors
    warnings = dup_warnings + warnings

    print(f"Assets declarados: {len(declared)} | referências analisadas: {len(refs)}")
    if warnings:
        print(f"\n{len(warnings)} aviso(s) (dívida de arte legada):")
        for w in warnings:
            print(f"  ~ {w}")
    if errors:
        print(f"\n{len(errors)} problema(s):")
        for e in errors:
            print(f"  - {e}")
        return 1
    print("OK: nenhum problema de asset encontrado.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
