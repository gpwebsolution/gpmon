#!/usr/bin/env python3
"""Preenche apenas textos vazios de placas usando o índice estendido do Red.

O JSON dos mapas é gerado por `tools/build_maps_from_pokered.py`; este script
existe porque a tradução PT-BR completa não está disponível localmente, mas os
campos já traduzidos não podem ser perdidos. Ele altera somente `text` vazio de
objetos `sign`, mantendo todo o restante do JSON intacto.

Uso:
    python3 tools/fill_empty_text.py --pokered /tmp/pokered [--check]
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

from build_data_from_pokered import (
    build_text_index,
    parse_text_label_map,
    resolve_text,
)

ROOT = Path(__file__).resolve().parent.parent
MAPS = ROOT / "assets/maps/gen1"

# Textos compartilhados do Red traduzidos no mesmo estilo das placas PT-BR.
SIGN_TRANSLATIONS = {
    "MartSignText": "Tudo para suas\ncompras!\nLOJA POKéMON",
    "PokeCenterSignText": "Cure seus POKéMON!\nCENTRO POKéMON",
}

# Placas sem texto no Red que são atendidas por handlers de runtime.
RUNTIME_SIGNS = {
    "TEXT_CELADONMARTELEVATOR",
    "TEXT_GAMECORNERPRIZEROOM_PRIZE_VENDOR_1",
    "TEXT_GAMECORNERPRIZEROOM_PRIZE_VENDOR_2",
    "TEXT_GAMECORNERPRIZEROOM_PRIZE_VENDOR_3",
    "TEXT_SILPHCOELEVATOR_ELEVATOR",
}


def _props(obj: dict) -> dict:
    out = {}
    for prop in obj.get("properties", []):
        if isinstance(prop, dict) and "name" in prop:
            out[str(prop["name"])] = prop
    return out


def _render(pages: list[list[str]], label: str) -> str:
    if label in SIGN_TRANSLATIONS:
        return SIGN_TRANSLATIONS[label]
    return "\n".join("\n".join(page) for page in pages)


def run(pokered: Path, check: bool) -> int:
    if not (pokered / "data/text/text_1.asm").exists():
        print(f"pokered inválido: {pokered}", file=sys.stderr)
        return 2
    labels = parse_text_label_map(pokered)
    texts, far = build_text_index(pokered)
    filled: list[tuple[str, str]] = []
    pending: list[tuple[str, str]] = []

    for path in sorted(MAPS.glob("*.json")):
        data = json.loads(path.read_text(encoding="utf-8"))
        if not isinstance(data, dict) or data.get("type") != "map":
            continue
        map_id = str(data.get("id") or path.stem)
        changed = False
        for layer in data.get("layers", []):
            if layer.get("type") != "objectgroup":
                continue
            for obj in layer.get("objects", []):
                if obj.get("type") != "sign":
                    continue
                props = _props(obj)
                text_prop = props.get("text")
                text_id_prop = props.get("textId")
                if text_prop is None or text_id_prop is None:
                    continue
                if str(text_prop.get("value") or "").strip():
                    continue
                text_id = str(text_id_prop.get("value") or "")
                if not text_id:
                    continue
                label = labels.get(text_id)
                pages = resolve_text(texts, far, label) if label else None
                if pages:
                    if check:
                        pending.append((map_id, text_id))
                        continue
                    text_prop["value"] = _render(pages, label or "")
                    changed = True
                    filled.append((map_id, text_id))
                elif text_id not in RUNTIME_SIGNS:
                    pending.append((map_id, text_id))
        if changed:
            path.write_text(
                json.dumps(data, ensure_ascii=False, indent=1) + "\n",
                encoding="utf-8",
            )

    if check:
        if pending:
            for map_id, text_id in pending:
                print(f"texto vazio sem handler: {map_id}: {text_id}")
            return 1
        print("Textos de placas: OK")
        return 0
    print(f"placas preenchidas: {len(filled)}")
    for map_id, text_id in filled:
        print(f"  {map_id}: {text_id}")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pokered", type=Path, default=Path("/tmp/pokered"))
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    return run(args.pokered, args.check)


if __name__ == "__main__":
    raise SystemExit(main())
