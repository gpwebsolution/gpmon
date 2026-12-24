#!/usr/bin/env python3
"""Gera scripts de interação Gen 1 a partir do pret/pokered.

O foco são as rotinas de texto que têm **efeitos colaterais** (dar item,
ligar/desligar evento, remover item). Rotinas só de fala continuam usando as
`lines` do mapa. O tradutor é conservador: qualquer instrução não reconhecida
faz a rotina ser descartada (nada é gerado), para nunca produzir um script
com efeito errado.

Uso:
    python3 tools/build_scripts_from_pokered.py --pokered /tmp/pokered \\
        --ptbr /tmp/pokeazul-ptbr
    python3 tools/build_scripts_from_pokered.py --pokered /tmp/pokered \\
        --ptbr /tmp/pokeazul-ptbr --check
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

from build_data_from_pokered import (
    build_text_index,
    decode_ptbr_text,
    parse_item_constants,
    parse_text_label_map,
    read,
    resolve_text,
    strip_comment,
)

OUT_DIR = Path("assets/scripts/gen1")
OUT_BINDINGS = Path("assets/data/gen1/script_bindings.json")
META = {"source": "pret/pokered", "formatVersion": 1}
EXIT = "<exit>"


class Unsupported(Exception):
    pass


def slug(text: str) -> str:
    return re.sub(r"[^a-z0-9]+", "_", text.lower()).strip("_")


# --------------------------------------------------------------------------
# Blocos do arquivo (globais e locais `.label`)
# --------------------------------------------------------------------------
class Block:
    def __init__(self, label: str, scoped: str, body: list[str]):
        self.label = label
        self.scoped = scoped
        self.body = body
        self.kind = "code"
        self.text_targets: list[str] = []
        self.text_inline: list[list[str]] = []
        self.alias: str | None = None
        self.ops: list[tuple] | None = None
        self.next: str | None = None
        self._classify()

    def _first_code(self) -> str:
        for raw in self.body:
            code = strip_comment(raw).strip()
            if code:
                return code
        return ""

    def _classify(self) -> None:
        first = self._first_code()
        if not first:
            self.kind = "alias"
            return
        if first.startswith(("db ", "dw ", "INCLUDE", "def_")):
            self.kind = "data"
            return
        if first.startswith("text_asm"):
            self.kind = "code"
            return
        if first.startswith(("text_far", "text ", "text\t")):
            self.kind = "text"
            self._parse_text()
            return
        if first.startswith(
            ("text_end", "done", "line", "cont", "para", "page", "next")
        ):
            self.kind = "text"
            self._parse_text()
            return
        self.kind = "code"

    def _parse_text(self) -> None:
        page: list[str] = []
        for raw in self.body:
            code = strip_comment(raw).strip()
            if not code:
                continue
            m = re.match(r"text_far\s+(\w+)", code)
            if m:
                self.text_targets.append(m.group(1))
                continue
            m = re.match(r"^(text|next|line|para|page|cont)\b(.*)$", code)
            if m:
                kind, rest = m.group(1), m.group(2)
                if kind in ("para", "page"):
                    if page:
                        self.text_inline.append(page)
                        page = []
                strings = re.findall(r'"([^"]*)"', rest)
                if strings:
                    page.append("".join(strings).rstrip("@"))
                continue
            if code.startswith(("done", "text_end", "dex")):
                if page:
                    self.text_inline.append(page)
                    page = []
                break
        if page:
            self.text_inline.append(page)


_CONTROL_RE = re.compile(
    r"^(?:jr|jp)\s+(?:(?:z|nz|c|nc)\s*,\s*)?\S+"
    r"|^ret(?:\s+\w+)?$"
)


def split_body(lines: list[str]) -> list[list[str]]:
    """Quebra um bloco em blocos básicos, um por desvio/retorno."""
    segments: list[list[str]] = []
    current: list[str] = []
    for raw in lines:
        current.append(raw)
        code = strip_comment(raw).strip()
        if code and _CONTROL_RE.match(code):
            segments.append(current)
            current = []
    if any(strip_comment(line).strip() for line in current):
        segments.append(current)
    return segments or [lines]


def read_blocks(path: Path) -> tuple[list[Block], dict[str, Block]]:
    raw_blocks: list[tuple[str, list[str]]] = []
    cur: str | None = None
    body: list[str] = []
    for raw in read(path).splitlines():
        m = re.match(r"^([A-Za-z_.]\w*):", raw)
        if m is None:
            # RGBDS aceita rótulos locais sem dois-pontos (`.bag_full`).
            m = re.match(r"^(\.[A-Za-z_]\w*)\s*(?:;.*)?$", raw)
        if m:
            if cur is not None:
                raw_blocks.append((cur, body))
            cur = m.group(1)
            body = []
        elif cur is not None:
            body.append(raw)
    if cur is not None:
        raw_blocks.append((cur, body))

    blocks: list[Block] = []
    by_id: dict[str, Block] = {}
    raw_entries: list[list[Block]] = []
    scope: str | None = None
    for label, lines in raw_blocks:
        if label.startswith("."):
            if scope is None:
                continue
            scoped = f"{scope}{label}"
        else:
            scope = label
            scoped = label
        probe = Block(label, scoped, lines)
        # Um rótulo global pode conter vários desvios (`jr`/`jp`) sem rótulo
        # intermediário. Quebrar em blocos básicos é o que permite ao CFG ver
        # todos os caminhos; sem isso só o último desvio contaria.
        segments = (
            split_body(lines) if probe.kind in ("code", "alias") else [lines]
        )
        entry: list[Block] = []
        for index, segment in enumerate(segments):
            segment_id = scoped if index == 0 else f"{scoped}#{index}"
            entry.append(Block(label, segment_id, segment))
        raw_entries.append(entry)
        for block in entry:
            blocks.append(block)
            by_id[block.scoped] = block

    for i, entry in enumerate(raw_entries):
        for j, block in enumerate(entry):
            if j + 1 < len(entry):
                block.next = entry[j + 1].scoped
            elif i + 1 < len(raw_entries):
                block.next = raw_entries[i + 1][0].scoped

    for i, block in enumerate(blocks):
        if block.kind == "alias":
            j = i + 1
            while j < len(blocks) and blocks[j].kind == "alias":
                j += 1
            if j < len(blocks):
                block.alias = blocks[j].scoped
    return blocks, by_id


# --------------------------------------------------------------------------
# Tradutor de instruções
# --------------------------------------------------------------------------
_COSMETIC_CALLS = {
    "EnableAutoTextBoxDrawing",
    "UpdateSprites",
    "Delay3",
    "DelayFrames",
    "PlayDefaultMusic",
    "WaitForSoundToFinish",
    "PlaySound",
    "PlaySoundWaitForCurrent",
}

# Escritas que só afetam a apresentação do script (caixas de texto, menu,
# objetos que somem). Como o runtime não modela esses detalhes, podem ser
# descartadas sem mudar o efeito de jogo (item/flag/warp).
_COSMETIC_WRITES = {
    "wDoNotWaitForButtonPressAfterDisplayingText",
    "wToggleableObjectIndex",
    "wTextBoxID",
    "wCurrentMenuItem",
    "wLastMenuItem",
    "wMenuWatchedKeys",
    "wMaxMenuItem",
    "wTopMenuItemY",
    "wTopMenuItemX",
    "wSpriteIndex",
    "wSpritePlayerStateData1FacingDirection",
    "wUpdateSpritesEnabled",
    "wStatusFlags5",
    "wNewTileBlockID",
    "wCurMapScript",
}

_COSMETIC_PREDEFS = {"ShowObject", "HideObject", "DisplayDexRating"}


def parse_ops(block: Block) -> list[tuple]:
    if block.ops is not None:
        return block.ops
    ops: list[tuple] = []
    pending_item: str | None = None
    pending_count = 1
    pending_check_item: str | None = None
    pending_text_id: str | None = None
    pending_remove_item: str | None = None
    pending_a: str | None = None
    pending_hl: str | None = None
    pending_status: str | None = None
    pending_menu = False
    cond: tuple | None = None

    for raw in block.body:
        code = strip_comment(raw).strip()
        if not code:
            continue
        if code in ("text_asm", "end"):
            if code == "end":
                ops.append(("end",))
            continue
        if code.startswith(("text_end", "done", "ret")):
            ops.append(("end",))
            continue
        if re.match(r"(jp|call)\s+TextScriptEnd", code):
            ops.append(("end",))
            continue
        if code.startswith("sound_"):
            continue

        m = re.match(r"(?:jr|jp)\s+(z|nz|c|nc)\s*,\s*(\S+)", code)
        if m:
            cc, target = m.group(1), m.group(2)
            if cc in ("c", "nc"):
                if cond is not None:
                    # `CheckEvent ..., 1` devolve o resultado no carry:
                    # `jr c` = flag ligada, `jr nc` = desligada.
                    ops.append(("branch", cond, target, cc == "nc"))
                    cond = None
                    continue
                # `GiveItem` devolve carry quando o item entra na mochila. O
                # runtime não tem limite de mochila, então o item sempre entra:
                # a falha (`nc`) nunca acontece e o sucesso (`c`) sempre salta.
                found = False
                for previous in reversed(ops):
                    if previous[0] == "setText":
                        continue
                    found = previous[0] == "giveItem"
                    break
                if not found:
                    raise Unsupported(f"branch {cc}")
                if cc == "c":
                    ops.append(("goto", target))
                continue
            if cond is None:
                raise Unsupported("branch sem condição")
            is_z = cc == "z"
            if cond[0] == "choiceYes":
                # `choiceYes` é verdadeiro quando o menu devolve 0 (SIM), mas
                # `jr nz` salta justamente no NÃO: inverte o sentido do desvio.
                is_z = not is_z
            ops.append(("branch", cond, target, is_z))
            cond = None
            continue
        m = re.match(r"(?:jr|jp)\s+(\S+)", code)
        if m:
            ops.append(("goto", m.group(1)))
            continue

        m = re.match(r"CheckAndSetEvent\s+(\w+)", code)
        if m:
            cond = ("checkAndSet", m.group(1))
            continue
        m = re.match(r"CheckEvent(?:ReuseA)?\s+(\w+)", code)
        if m:
            cond = ("flag", m.group(1))
            continue
        m = re.match(r"SetEvent\s+(\w+)", code)
        if m:
            ops.append(("setFlag", m.group(1)))
            continue
        m = re.match(r"ResetEvent(?:ReuseHL)?\s+(\w+)", code)
        if m:
            ops.append(("clearFlag", m.group(1)))
            continue
        m = re.match(r"ResetEvents\s+(.+)", code)
        if m:
            for event in re.findall(r"EVENT_\w+", m.group(1)):
                ops.append(("clearFlag", event))
            continue
        m = re.match(r"lb\s+bc\s*,\s*(\w+)\s*,\s*(\d+)", code)
        if m:
            pending_item = m.group(1)
            pending_count = int(m.group(2))
            continue
        m = re.match(r"ld\s+b\s*,\s*(\w+)", code)
        if m:
            pending_check_item = m.group(1)
            continue
        if re.match(r"call\s+IsItemInBag", code):
            if pending_check_item is None:
                raise Unsupported("IsItemInBag")
            cond = ("item", pending_check_item)
            continue
        if re.match(r"call\s+GiveItem", code):
            if pending_item is None:
                raise Unsupported("GiveItem")
            ops.append(("giveItem", pending_item, pending_count))
            pending_item = None
            continue
        m = re.match(r"ld\s+a\s*,\s*(TEXT_\w+)", code)
        if m:
            pending_text_id = m.group(1)
            continue
        m = re.match(r"ld\s+a\s*,\s*\[(wStatusFlags\d+)\]", code)
        if m:
            pending_status = m.group(1)
            continue
        if re.match(r"ld\s+a\s*,\s*\[wCurrentMenuItem\]", code):
            pending_menu = True
            continue
        if pending_menu and (
            code == "and a" or re.match(r"cp\s+\$?0$", code)
        ):
            cond = ("choiceYes",)
            pending_menu = False
            continue
        m = re.match(r"bit\s+(BIT_\w+)\s*,\s*a", code)
        if m:
            if pending_status is None:
                raise Unsupported("bit sem status")
            cond = (
                "flag",
                f"status:{pending_status.lower()}:{m.group(1).lower()}",
            )
            pending_status = None
            continue
        m = re.match(r"ld\s+a\s*,\s*(\w+)", code)
        if m:
            pending_a = m.group(1)
            continue
        if re.match(r"ld\s+a\s*,\s*\$[0-9A-Fa-f]+$", code) or code == "xor a":
            pending_a = None
            continue
        m = re.match(r"ldh\s+\[hItemToRemoveID\]\s*,\s*a", code)
        if m:
            if pending_a is None:
                raise Unsupported("RemoveItem")
            pending_remove_item = pending_a
            pending_a = None
            continue
        if re.match(r"farcall\s+RemoveItemByID", code):
            if pending_remove_item is None:
                raise Unsupported("RemoveItemByID")
            ops.append(("takeItem", pending_remove_item))
            pending_remove_item = None
            continue
        m = re.match(r"ld\s+hl\s*,\s*(\S+)", code)
        if m:
            operand = m.group(1)
            if re.match(r"^[wh][A-Z]", operand):
                # Endereço de RAM (usado por `set/res BIT_x, [hl]`).
                pending_hl = operand
            else:
                ops.append(("setText", operand))
            continue
        if re.match(r"call\s+PrintText", code):
            ops.append(("printText",))
            continue
        if re.match(r"ldh\s+\[hTextID\]\s*,\s*a", code):
            if pending_text_id is None:
                raise Unsupported("hTextID")
            continue
        if re.match(r"call\s+DisplayTextID", code):
            if pending_text_id is None:
                raise Unsupported("DisplayTextID")
            ops.append(("textId", pending_text_id))
            pending_text_id = None
            continue
        if re.match(r"call\s+YesNoChoice", code):
            ops.append(("choice",))
            continue

        # Escritas cosméticas (apresentação/visibilidade de NPC).
        m = re.match(r"ld\s+\[(\w+)(?:\s*[+-]\s*\d+)?\]\s*,\s*a", code)
        if m and (
            m.group(1) in _COSMETIC_WRITES
            or m.group(1).endswith("CurScript")
        ):
            continue
        m = re.match(r"ld\s+hl\s*,\s*(\w+)$", code)
        if m and m.group(1) in _COSMETIC_WRITES:
            continue
        if re.match(r"(?:set|res)\s+BIT_\w+\s*,\s*\[hl\]", code):
            m = re.match(r"(set|res)\s+(BIT_\w+)\s*,\s*\[hl\]", code)
            if pending_hl is not None:
                name = (
                    f"status:{pending_hl.lower()}:{m.group(2).lower()}"
                )
                ops.append(
                    ("setFlag" if m.group(1) == "set" else "clearFlag", name)
                )
                pending_hl = None
            # Sem `ld hl, wStatusFlagsX` anterior é só apresentação.
            continue
        if re.match(r"(?:predef|farcall|call)\s+\w+", code):
            target = re.match(r"(?:predef|farcall|call)\s+(\w+)", code).group(1)
            if target in _COSMETIC_PREDEFS or target in _COSMETIC_CALLS:
                continue
            raise Unsupported(f"call {target}")

        m = re.match(r"call\s+(\w+)", code)
        if m and m.group(1) in _COSMETIC_CALLS:
            continue
        if m:
            raise Unsupported(f"call {m.group(1)}")
        raise Unsupported(code)

    block.ops = ops
    return ops


# --------------------------------------------------------------------------
# Resolução de texto
# --------------------------------------------------------------------------
class TextResolver:
    def __init__(self, pokered: Path, ptbr: Path | None, labels: dict[str, str]):
        self.labels = labels
        self.en = build_text_index(pokered)
        self.pt = build_text_index(ptbr) if ptbr is not None else None

    def pages(self, label: str) -> list[str] | None:
        if self.pt is not None:
            pages = resolve_text(self.pt[0], self.pt[1], label)
            if pages:
                return [
                    "\n".join(
                        decode_ptbr_text(line)
                        .replace("<PKMN>", "Pokémon")
                        .replace("<PK><MN>", "Pokémon")
                        for line in page
                    )
                    for page in pages
                ]
        pages = resolve_text(self.en[0], self.en[1], label)
        if pages:
            return ["\n".join(page) for page in pages]
        return None

    def pages_for_id(self, text_id: str) -> list[str] | None:
        label = self.labels.get(text_id)
        if label is None:
            return None
        return self.pages(label)


# --------------------------------------------------------------------------
# Compilação do fluxo
# --------------------------------------------------------------------------
def resolve_target(target: str, scope: str, by_id: dict[str, Block]) -> str:
    if target.startswith("."):
        return f"{scope}{target}"
    return target


def block_ops(block_id: str, by_id: dict[str, Block]) -> list[tuple]:
    block = by_id[block_id]
    if block.kind == "alias" and block.alias:
        return block_ops(block.alias, by_id)
    if block.kind != "code":
        raise Unsupported(f"bloco {block_id} não é código")
    return parse_ops(block)


def successors(
    block_id: str, by_id: dict[str, Block], scope: str
) -> list[str]:
    ops = block_ops(block_id, by_id)
    if not ops:
        nxt = by_id[block_id].next
        return [nxt] if nxt else [EXIT]
    last = ops[-1]
    if last[0] == "end":
        return [EXIT]
    if last[0] == "goto":
        return [resolve_target(last[1], scope, by_id)]
    if last[0] == "branch":
        nxt = by_id[block_id].next
        target = resolve_target(last[2], scope, by_id)
        fallthrough = nxt or EXIT
        if len(last) > 3 and last[3]:
            target, fallthrough = fallthrough, target
        return [target, fallthrough]
    nxt = by_id[block_id].next
    return [nxt] if nxt else [EXIT]


def reachable(start: str, by_id: dict[str, Block], scope: str) -> list[str]:
    seen: list[str] = []
    stack = [start]
    while stack:
        node = stack.pop()
        if node == EXIT or node in seen:
            continue
        if node not in by_id:
            raise Unsupported(f"alvo {node}")
        seen.append(node)
        stack.extend(successors(node, by_id, scope))
    return seen


def has_cycle(nodes: list[str], by_id: dict[str, Block], scope: str) -> bool:
    state: dict[str, int] = {}

    def visit(node: str) -> bool:
        if node == EXIT:
            return False
        if state.get(node) == 1:
            return True
        if state.get(node) == 2:
            return False
        state[node] = 1
        for nxt in successors(node, by_id, scope):
            if visit(nxt):
                return True
        state[node] = 2
        return False

    return any(visit(node) for node in nodes)


class Compiler:
    def __init__(
        self,
        by_id: dict[str, Block],
        scope: str,
        nodes: list[str],
        resolver: TextResolver,
        runtime_item,
    ):
        self.by_id = by_id
        self.scope = scope
        self.resolver = resolver
        self.runtime_item = runtime_item
        self.depth = 0
        self.pending: str | None = None
        self.emitted = 0

    def flag(self, event: str) -> str:
        e = event.lower()
        if e.startswith("event_beat_"):
            return f"beat:{e}"
        return e

    def pages(self, label: str) -> list[str] | None:
        if label.startswith("."):
            block = self.by_id.get(f"{self.scope}{label}")
            if block is None or block.kind != "text":
                return None
            pages: list[str] = []
            for target in block.text_targets:
                found = self.resolver.pages(target)
                if found:
                    pages.extend(found)
            for page in block.text_inline:
                pages.append("\n".join(page))
            return pages or None
        return self.resolver.pages(label)

    def compile(self, start: str, stop: str) -> list[dict]:
        self.depth += 1
        if self.depth > 64:
            raise Unsupported("profundidade")
        try:
            out: list[dict] = []
            node = start
            while node != stop and node != EXIT:
                block = self.by_id.get(node)
                if block is None:
                    raise Unsupported(f"nó {node}")
                if block.kind == "alias" and block.alias:
                    node = block.alias
                    continue
                ops = block_ops(node, self.by_id)
                for op in ops:
                    if op[0] == "setText":
                        self.pending = op[1]
                    elif op[0] == "printText":
                        if self.pending is None:
                            raise Unsupported("PrintText")
                        pages = self.pages(self.pending)
                        if not pages:
                            raise Unsupported(f"texto {self.pending}")
                        out.append({"cmd": "text", "text": pages})
                        self.pending = None
                    elif op[0] == "text":
                        pages = self.pages(op[1])
                        if not pages:
                            raise Unsupported(f"texto {op[1]}")
                        out.append({"cmd": "text", "text": pages})
                    elif op[0] == "textId":
                        pages = self.resolver.pages_for_id(op[1])
                        if not pages:
                            raise Unsupported(f"texto {op[1]}")
                        out.append({"cmd": "text", "text": pages})
                    elif op[0] == "setFlag":
                        out.append(
                            {"cmd": "setFlag", "flag": self.flag(op[1])}
                        )
                    elif op[0] == "clearFlag":
                        out.append(
                            {"cmd": "clearFlag", "flag": self.flag(op[1])}
                        )
                    elif op[0] == "giveItem":
                        out.append(
                            {
                                "cmd": "giveItem",
                                "item": self.runtime_item(op[1]),
                                "count": op[2],
                            }
                        )
                    elif op[0] == "takeItem":
                        out.append(
                            {
                                "cmd": "takeItem",
                                "item": self.runtime_item(op[1]),
                                "count": 1,
                            }
                        )
                    elif op[0] == "choice":
                        # O comando `choice` nasce no desvio do menu abaixo.
                        continue
                self.emitted += len(out)
                if self.emitted > 2000:
                    raise Unsupported("script grande")
                last = ops[-1] if ops else None
                if last is None:
                    nxt = block.next
                    node = nxt or stop
                    continue
                if last[0] == "end":
                    if self.pending is not None:
                        raise Unsupported("texto pendente")
                    return out
                if last[0] == "goto":
                    target = resolve_target(last[1], self.scope, self.by_id)
                    if target == stop or target == EXIT:
                        if self.pending is not None:
                            raise Unsupported("texto pendente")
                        return out
                    # `goto` só é aceito dentro de um fluxo acíclico (o
                    # chamador já descartou ciclos); seguimos o alvo, o que
                    # preserva o desvio sobre o bloco "else".
                    node = target
                    continue
                if last[0] != "branch":
                    nxt = block.next
                    node = nxt or stop
                    continue

                cond = last[1]
                target = resolve_target(last[2], self.scope, self.by_id)
                fallthrough = block.next or EXIT
                if len(last) > 3 and last[3]:
                    target, fallthrough = fallthrough, target
                pending = self.pending
                if cond[0] == "choiceYes":
                    self.pending = pending
                    yes_cmds = self.compile(target, EXIT)
                    self.pending = pending
                    no_cmds = self.compile(fallthrough, EXIT)
                    self.pending = pending
                    out.append(
                        {
                            "cmd": "choice",
                            "options": [
                                {"label": "SIM", "commands": yes_cmds},
                                {"label": "NÃO", "commands": no_cmds},
                            ],
                        }
                    )
                    return out
                if cond[0] in ("flag", "checkAndSet"):
                    cmd = "ifFlag"
                    args = {"flag": self.flag(cond[1])}
                else:
                    cmd = "ifItem"
                    args = {"item": self.runtime_item(cond[1]), "count": 1}

                # A condição do branch é "Z"; depois de CheckEvent, nz = set.
                # `jr nz` cai no comando, `jr z` inverte os ramos.
                # A condição chega aqui já normalizada em `cond` e o branch
                # só ocorre com nz (ver parse_ops), então `target` é o ramo
                # verdadeiro e `fallthrough` o falso.
                #
                # Os dois ramos são compilados até o fim para preservar o texto
                # pendente que atravessa o ponto de junção (`ld hl, .X; jr
                # .done` seguido de `call PrintText`). Como o fluxo é acíclico,
                # a duplicação termina; o limite acima evita explosão.
                pending = self.pending
                self.pending = pending
                then_cmds = self.compile(target, EXIT)
                self.pending = pending
                else_cmds = self.compile(fallthrough, EXIT)
                self.pending = pending
                if cond[0] == "checkAndSet":
                    # `CheckAndSetEvent` liga a flag quando ela ainda não
                    # estava ligada (ramo falso) e depois segue o fluxo.
                    else_cmds = [
                        {"cmd": "setFlag", "flag": self.flag(cond[1])},
                        *else_cmds,
                    ]
                out.append(
                    {
                        "cmd": cmd,
                        **args,
                        "then": then_cmds,
                        "else": else_cmds,
                    }
                )
                return out
            if self.pending is not None:
                raise Unsupported("texto pendente")
            return out
        finally:
            self.depth -= 1


def has_effect(commands: list[dict]) -> bool:
    for c in commands:
        if c["cmd"] not in ("text", "ifFlag", "ifItem"):
            return True
        if has_effect(c.get("then", [])) or has_effect(c.get("else", [])):
            return True
    return False


def hooked_text_ids(pokered: Path) -> set[str]:
    """Textos alcançáveis por objeto ou signo dos mapas do pokered.

    Rotinas de texto que não estão ligadas a nenhum objeto (por exemplo os
    interruptores da Mansão Pokémon, acionados por tile) não têm como ser
    executadas pelo runtime e não devem virar script.
    """
    hooked: set[str] = set()
    for path in sorted((pokered / "data/maps/objects").glob("*.asm")):
        for raw in read(path).splitlines():
            code = strip_comment(raw).strip()
            if code.startswith(("bg_event", "object_event")):
                hooked.update(re.findall(r"\bTEXT_\w+", code))
    return hooked


CAMPAIGN_BINDINGS = {
    "TEXT_BIKESHOP_CLERK": "gen1_bikeshopclerk",
    "TEXT_CELADONMANSION_ROOF_HOUSE_EEVEE_POKEBALL":
        "gen1_celadonmansion_roof_house_eevee_pokeballtext",
    "TEXT_CERULEANCITY_ROCKET": "gen1_ceruleancityrockettext",
    "TEXT_GAMECORNER_POSTER": "gen1_gamecornerposter",
    "TEXT_GAMECORNER_ROCKET": "gen1_gamecornerrockettext",
    "TEXT_REDSHOUSE1F_MOM": "gen1_redshouse1fmomtext",
    "TEXT_OAKSLAB_RIVAL": "gen1_oakslabrival",
    "TEXT_PALLETTOWN_OAK": "gen1_pallettownoak",
    "TEXT_OAKSLAB_OAK1": "gen1_oakslaboak1",
    "TEXT_OAKSLAB_CHARMANDER_POKE_BALL": "gen1_oakslabcharmanderpokeball",
    "TEXT_OAKSLAB_SQUIRTLE_POKE_BALL": "gen1_oakslabsquirtlepokeball",
    "TEXT_OAKSLAB_BULBASAUR_POKE_BALL": "gen1_oakslabbulbasaurpokeball",
    "TEXT_SSANNE2F_RIVAL": "gen1_ssanne2frival",
    "TEXT_CERULEANCITY_RIVAL": "gen1_ceruleancityrival",
    "TEXT_BILLSHOUSE_BILL_POKEMON": "gen1_billshousebillpokemontext",
    "TEXT_ROUTE22_RIVAL1": "gen1_route22rival1",
    "TEXT_ROUTE22_RIVAL2": "gen1_route22rival2",
    "TEXT_ROUTE24_COOLTRAINER_M1": "gen1_route24cooltrainerm1text",
    "TEXT_POKEMONTOWER2F_RIVAL": "gen1_pokemontower2frival",
    "TEXT_POKEMONTOWER7F_MR_FUJI": "gen1_pokemontower7fmrfujitext",
    "TEXT_SILPHCO4F_SILPH_WORKER_M": "gen1_silphco4fsilphworkermtext",
    "TEXT_SILPHCO5F_SILPH_WORKER_M": "gen1_silphco5fsilphworkermtext",
    "TEXT_SILPHCO6F_SILPH_WORKER_M1": "gen1_silphco6fsilphworkerm1text",
    "TEXT_SILPHCO6F_SILPH_WORKER_M2": "gen1_silphco6fsilphworkerm2text",
    "TEXT_SILPHCO6F_SILPH_WORKER_F1": "gen1_silphco6fsilphworkerf1text",
    "TEXT_SILPHCO6F_SILPH_WORKER_F2": "gen1_silphco6fsilphworkerf2text",
    "TEXT_SILPHCO6F_SILPH_WORKER_M3": "gen1_silphco6fsilphworkerm3text",
    "TEXT_MTMOONB2F_SUPER_NERD": "gen1_mtmoonb2fsupernerdtext",
    "TEXT_ROCKETHIDEOUTB4F_GIOVANNI": "gen1_rockethideoutb4fgiovannitext",
    "TEXT_ROCKETHIDEOUTB4F_ROCKET3": "gen1_rockethideoutb4frocket3text",
    "TEXT_SILPHCO3F_SILPH_WORKER_M": "gen1_silphco3fsilphworkermtext",
    "TEXT_SILPHCO7F_RIVAL": "gen1_silphco7frival",
    "TEXT_SILPHCO7F_SILPH_WORKER_M2": "gen1_silphco7fsilphworkerm2text",
    "TEXT_SILPHCO7F_SILPH_WORKER_M3": "gen1_silphco7fsilphworkerm3text",
    "TEXT_SILPHCO7F_SILPH_WORKER_M4": "gen1_silphco7fsilphworkerm4text",
    "TEXT_SILPHCO8F_SILPH_WORKER_M": "gen1_silphco8fsilphworkermtext",
    "TEXT_SILPHCO9F_NURSE": "gen1_silphco9fnursetext",
    "TEXT_SILPHCO10F_SILPH_WORKER_F": "gen1_silphco10fsilphworkerftext",
    "TEXT_SILPHCO11F_GIOVANNI": "gen1_silphco11fgiovannitext",
    "TEXT_CHAMPIONSROOM_RIVAL": "gen1_championsroomrival",
    "TEXT_CINNABARLABFOSSILROOM_SCIENTIST1":
        "gen1_cinnabarlabfossilroomscientist1text",
    "TEXT_FIGHTINGDOJO_HITMONCHAN_POKE_BALL":
        "gen1_fightingdojo_hitmonchan_pokeballtext",
    "TEXT_FIGHTINGDOJO_HITMONLEE_POKE_BALL":
        "gen1_fightingdojo_hitmonlee_pokeballtext",
    "TEXT_FIGHTINGDOJO_KARATE_MASTER":
        "gen1_fightingdojokaratemastertext",
    "TEXT_MTMOONB2F_DOME_FOSSIL": "gen1_mtmoonb2f_dome_fossil",
    "TEXT_MTMOONPOKECENTER_MAGIKARP_SALESMAN":
        "gen1_mtmoonpokecenter_magikarpsalesmantext",
    "TEXT_MTMOONB2F_HELIX_FOSSIL": "gen1_mtmoonb2f_helix_fossil",
    "TEXT_POKEMONFANCLUB_CHAIRMAN": "gen1_pokemonfanclubchairmantext",
    "TEXT_ROCKETHIDEOUTELEVATOR": "gen1_rockethideoutelevator",
    "TEXT_SILPHCO7F_SILPH_WORKER_M1": "gen1_silphco7fsilphworker_m1text",
    "TEXT_SILPHCOELEVATOR_ELEVATOR": "gen1_silphcoelevator",
    "TEXT_VIRIDIANMART_CLERK": "gen1_viridianmartclerk",
}



def _rival_script(
    script_id: str,
    trainer_id: str,
    intro: list[str],
    after: list[str],
    *,
    after_on_win: bool = True,
    win_commands: list[dict] | None = None,
) -> dict:
    commands: list[dict] = [
        {
            "cmd": "ifFlag",
            "flag": f"beat:{trainer_id}",
            "then": [{"cmd": "text", "text": after}],
            "else": [
                {"cmd": "text", "text": intro},
                {"cmd": "battle", "trainer": trainer_id},
                *(win_commands or []),
                *([{"cmd": "text", "text": after}] if after_on_win else []),
            ],
        }
    ]
    return {"id": script_id, "commands": commands}


ROCKET_GIOVANNI_FLAGS = (
    "event_beat_rocket_hideout_giovanni",
    "beat:trainer_rocket_hideout_b4f_25_3",
)
SILPH_GIOVANNI_FLAGS = (
    "event_beat_silph_co_giovanni",
    "beat:trainer_silph_co_11f_6_9",
)
SUPER_NERD_FLAGS = (
    "event_beat_mt_moon_exit_super_nerd",
    "beat:trainer_mt_moon_b2f_12_8",
)
FOSSIL_FLAGS = (
    "event_got_fossil",
    "event_got_dome_fossil",
    "event_got_helix_fossil",
)


def _any_flag_command(
    flags: tuple[str, ...], then: list[dict], otherwise: list[dict]
) -> dict:
    branch = otherwise
    for flag in reversed(flags):
        branch = [
            {
                "cmd": "ifFlag",
                "flag": flag,
                "then": then,
                "else": branch,
            }
        ]
    return branch[0]


def _silph_worker_script(
    script_id: str,
    before: list[str],
    after: list[str],
) -> dict:
    return {
        "id": script_id,
        "commands": [
            _any_flag_command(
                SILPH_GIOVANNI_FLAGS,
                [{"cmd": "text", "text": after}],
                [{"cmd": "text", "text": before}],
            )
        ],
    }


def _oak_start_scripts() -> dict[str, dict]:
    """Cena de Oak em Pallet Town e escolha do inicial nas Poké Bolas."""
    base_flags = [
        "followed_oak_into_lab",
        "oak_appeared_in_pallet",
        "got_starter",
        "event_oak_asked_to_choose_mon",
        "oak_lab_intro_done",
    ]
    rival_intro = [
        "<RIVAL>: Espere,\n"
        "<PLAYER>!\n"
        "Vamos ver quem\n"
        "é melhor!",
    ]
    rival_after = [
        "<RIVAL>: O quê?\n"
        "Inacreditável!\n"
        "Escolhi o POKéMON\n"
        "errado!",
        "<RIVAL>: Tudo bem!\n"
        "Vou treinar meu\n"
        "POKéMON e ficar\n"
        "mais forte!",
        "<RIVAL>: Até mais,\n"
        "<PLAYER>! Vovô,\n"
        "tchau!",
    ]

    def select(species: str, name: str) -> list[dict]:
        cmds: list[dict] = [
            {"cmd": "setFlag", "flag": "starter"},
            {"cmd": "setFlag", "flag": f"starter:{species}"},
            {"cmd": "giveCreature", "species": species, "level": 5},
        ]
        cmds += [{"cmd": "setFlag", "flag": f} for f in base_flags]
        cmds += [
            {
                "cmd": "text",
                "text": [
                    "Este POKéMON é\n"
                    "muito energético!",
                ],
            },
            {"cmd": "playJingle", "asset": "jingle_key"},
            {
                "cmd": "text",
                "text": [f"<PLAYER> recebeu\n{name}!"],
            },
            {"cmd": "text", "text": rival_intro},
            {"cmd": "battle", "trainer": "trainer_oaks_lab_4_3"},
            {"cmd": "heal"},
            {
                "cmd": "setFlag",
                "flag": "event_battled_rival_in_oaks_lab",
            },
            {"cmd": "text", "text": rival_after},
        ]
        return cmds

    def ball(species: str, name: str, question: str) -> dict:
        return {
            "cmd": "ifFlag",
            "flag": "starter",
            "then": [
                {"cmd": "face", "npc": "TEXT_OAKSLAB_OAK1", "dir": "down"},
                {
                    "cmd": "text",
                    "text": ["Esse é o último\nPOKéMON do PROF.\nCARVALHO!"],
                },
            ],
            "else": [
                {
                    "cmd": "ifFlag",
                    "flag": "event_oak_asked_to_choose_mon",
                    "then": [
                        {
                            "cmd": "face",
                            "npc": "TEXT_OAKSLAB_OAK1",
                            "dir": "down",
                        },
                        {
                            "cmd": "face",
                            "npc": "TEXT_OAKSLAB_RIVAL",
                            "dir": "right",
                        },
                        {"cmd": "starterDex", "species": species},
                        {"cmd": "wait", "frames": 10},
                        {
                            "cmd": "yesNo",
                            "labels": ["SIM", "NÃO"],
                            "text": [question],
                            "then": select(species, name),
                            "else": [],
                        },
                    ],
                    "else": [
                        {
                            "cmd": "text",
                            "text": [
                                "Essas são Poké\n"
                                "BOLAs. Elas\n"
                                "contém Pokémon!",
                            ],
                        },
                    ],
                }
            ],
        }

    return {
        "gen1_pallettownoak": {
            "id": "gen1_pallettownoak",
            "commands": [
                {
                    "cmd": "ifFlag",
                    "flag": "followed_oak_into_lab",
                    "then": [
                        {
                            "cmd": "text",
                            "text": [
                                "OAK: Venha comigo!\nSeus POKéMON\nesperam por você!",
                            ],
                        },
                    ],
                    "else": [
                        {
                            "cmd": "text",
                            "text": [
                                "OAK: Ei! Espere!\nNão saia assim!",
                                "OAK: É perigoso!\nPOKéMON selvagens\nvivem na grama alta!",
                                "OAK: Venha ao meu\nlaboratório!",
                            ],
                        },
                        {"cmd": "setFlag", "flag": "oak_appeared_in_pallet"},
                        {"cmd": "setFlag", "flag": "followed_oak_into_lab"},
                        {
                            "cmd": "warp",
                            "map": "oaks_lab",
                            "x": 5,
                            "y": 10,
                            "dir": "up",
                        },
                    ],
                }
            ],
        },
        "gen1_oakslabentry": {
            "id": "gen1_oakslabentry",
            "commands": [
                {
                    "cmd": "ifFlag",
                    "flag": "oak_lab_intro_done",
                    "then": [
                        {
                            "cmd": "text",
                            "text": [
                                "OAK: Escolha um dos\ntrês POKéMON da\nmesa!",
                            ],
                        },
                    ],
                    "else": [
                        {"cmd": "setFlag", "flag": "oak_lab_intro_done"},
                        {
                            "cmd": "setFlag",
                            "flag": "event_oak_asked_to_choose_mon",
                        },
                        {
                            "cmd": "text",
                            "text": [
                                "OAK: <PLAYER>!\nQue bom que veio!",
                                "RIVAL: Vovô, eu\ntambém quero um\nPOKéMON!",
                                "OAK: Calma, <RIVAL>!\nPrimeiro o <PLAYER>\nescolhe o dele.",
                                "OAK: <PLAYER>,\nescolha uma das\nPOKé BOLAS da mesa!",
                            ],
                        },
                    ],
                }
            ],
        },
        "gen1_oakslaboak1": {
            "id": "gen1_oakslaboak1",
            "commands": [
                {
                    "cmd": "ifFlag",
                    "flag": "event_beat_route22_rival_1st_battle",
                    "then": [
                        {
                            "cmd": "ifItem",
                            "item": "poke_ball",
                            "count": 1,
                            "then": [
                                {
                                    "cmd": "text",
                                    "text": [
                                        "OAK: Venha me ver\nde vez em quando.",
                                        "Quero saber como\nestá indo sua\nPOKéDEX.",
                                    ],
                                },
                            ],
                            "else": [
                                {
                                    "cmd": "ifFlag",
                                    "flag": "event_got_pokeballs_from_oak",
                                    "then": [
                                        {
                                            "cmd": "text",
                                            "text": [
                                                "OAK: Venha me ver\nde vez em quando.",
                                                "Quero saber como\nestá indo sua\nPOKéDEX.",
                                            ],
                                        },
                                    ],
                                    "else": [
                                        {
                                            "cmd": "giveItem",
                                            "item": "poke_ball",
                                            "count": 5,
                                        },
                                        {
                                            "cmd": "setFlag",
                                            "flag": "event_got_pokeballs_from_oak",
                                        },
                                        {
                                            "cmd": "playJingle",
                                            "asset": "jingle_key",
                                        },
                                        {
                                            "cmd": "text",
                                            "text": [
                                                "OAK: Ver POKéMON\nnão dá dados\ndetalhados sobre\nele.",
                                                "Você precisa\ncapturá-los! Use\nestas para pegar\nPOKéMON selvagens.",
                                                "<PLAYER> recebeu\n5 POKé BOLAS!",
                                                "Quando um POKéMON\nselvagem aparece,\né jogo justo.",
                                                "Basta jogar uma\nPOKé BOLA nele e\ntentar capturá-lo!",
                                                "Mas isso nem\nsempre funciona.",
                                                "Um POKéMON\nsaudável pode\nescapar. Você\nprecisa ter sorte!",
                                            ],
                                        },
                                    ],
                                },
                            ],
                        },
                    ],
                    "else": [
                        {
                            "cmd": "ifFlag",
                            "flag": "event_got_pokedex",
                            "then": [
                                {
                                    "cmd": "text",
                                    "text": [
                                        "<PLAYER>, POKéMON\ndo mundo inteiro\nesperam por você!",
                                    ],
                                },
                            ],
                            "else": [
                                {
                                    "cmd": "ifFlag",
                                    "flag": "starter",
                                    "then": [
                                        {
                                            "cmd": "ifItem",
                                            "item": "oaks_parcel",
                                            "count": 1,
                                            "then": [
                                                {
                                                    "cmd": "text",
                                                    "text": [
                                                        "OAK: Ah, <PLAYER>!",
                                                        "Como está meu\nantigo POKéMON?",
                                                        "Bem, parece que\nele gosta muito\nde você.",
                                                        "Você deve ser um\nbom treinador de\nPOKéMON!",
                                                        "O quê? Você tem\nalgo para mim?",
                                                        "<PLAYER> entregou\no PACOTE DO\nCARVALHO!",
                                                    ],
                                                },
                                                {
                                                    "cmd": "playJingle",
                                                    "asset": "jingle_key",
                                                },
                                                {
                                                    "cmd": "text",
                                                    "text": [
                                                        "Ah! Esta é a\nPOKé BOLA que\neu encomendei!\nObrigado!",
                                                    ],
                                                },
                                                {
                                                    "cmd": "takeItem",
                                                    "item": "oaks_parcel",
                                                    "count": 1,
                                                },
                                                {
                                                    "cmd": "setFlag",
                                                    "flag": "event_oak_rival_cutscene",
                                                },
                                                {
                                                    "cmd": "face",
                                                    "npc": "TEXT_OAKSLAB_RIVAL",
                                                    "dir": "up",
                                                },
                                                {
                                                    "cmd": "face",
                                                    "npc": "TEXT_OAKSLAB_OAK2",
                                                    "dir": "down",
                                                },
                                                {
                                                    "cmd": "text",
                                                    "text": [
                                                        "<RIVAL>: Vovô!",
                                                        "<RIVAL>: Por que\nvocê me chamou?",
                                                        "OAK: Ah, claro!\nTenho um pedido\npara vocês dois.",
                                                        "Na mesa está minha\ninvenção: a\nPOKéDEX!",
                                                        "Ela registra\nsozinha dados de\nPOKéMON que você\nviu ou capturou!",
                                                        "É uma enciclopédia\nde alta tecnologia!",
                                                        "OAK: <PLAYER> e\n<RIVAL>! Levem\nestes com vocês!",
                                                    ],
                                                },
                                                {
                                                    "cmd": "giveItem",
                                                    "item": "pokedex",
                                                    "count": 1,
                                                },
                                                {
                                                    "cmd": "setFlag",
                                                    "flag": "event_got_pokedex",
                                                },
                                                {
                                                    "cmd": "text",
                                                    "text": [
                                                        "<PLAYER> recebeu a\nPOKéDEX do PROF.\nCARVALHO!",
                                                        "Para fazer um guia\ncompleto de todos\nos POKéMON do\nmundo...",
                                                        "Esse era o meu\nsonho!",
                                                        "Mas estou velho\ndemais! Não posso\nfazer isso sozinho!",
                                                        "Então quero que\nvocês dois\nrealizem meu sonho\npara mim!",
                                                        "Vão em frente,\nvocês dois!",
                                                        "Este é um grande\nfeito na história\ndos POKéMON!",
                                                        "<RIVAL>: Tudo bem,\nVovô! Deixe tudo\ncomigo!",
                                                        "<PLAYER>, odeio\ndizer isso, mas\nnão preciso de\nvocê!",
                                                        "Ah, já sei! Vou\npedir um MAPA DA\nCIDADE para a\nminha irmã!",
                                                        "Vou dizer para ela\nnão emprestar um\npara você,\n<PLAYER>! Hahaha!",
                                                    ],
                                                },
                                                {
                                                    "cmd": "setFlag",
                                                    "flag": "event_oak_got_parcel",
                                                },
                                                {
                                                    "cmd": "setFlag",
                                                    "flag": "event_1st_route22_rival_battle",
                                                },
                                                {
                                                    "cmd": "clearFlag",
                                                    "flag": "event_2nd_route22_rival_battle",
                                                },
                                                {
                                                    "cmd": "setFlag",
                                                    "flag": "event_route22_rival_wants_battle",
                                                },
                                                {
                                                    "cmd": "clearFlag",
                                                    "flag": "event_oak_rival_cutscene",
                                                },
                                            ],
                                            "else": [
                                                {
                                                    "cmd": "ifFlag",
                                                    "flag": "event_battled_rival_in_oaks_lab",
                                                    "then": [
                                                        {
                                                            "cmd": "text",
                                                            "text": [
                                                                "OAK: <PLAYER>,\ncrie seu jovem\nPOKéMON fazendo-o\nlutar!",
                                                            ],
                                                        },
                                                    ],
                                                    "else": [
                                                        {
                                                            "cmd": "text",
                                                            "text": [
                                                                "OAK: Cuide bem do\nseu POKéMON!",
                                                                "OAK: Seu rival já\nescolheu o dele\npara a batalha!",
                                                            ],
                                                        },
                                                    ],
                                                },
                                            ],
                                        },
                                    ],
                                    "else": [
                                        {
                                            "cmd": "text",
                                            "text": [
                                                "OAK: Agora, <PLAYER>,\nqual POKéMON\nvocê quer?",
                                            ],
                                        },
                                    ],
                                },
                            ],
                        },
                    ],
                }
            ],
        },
        "gen1_oakslabcharmanderpokeball": {
            "id": "gen1_oakslabcharmanderpokeball",
            "commands": [
                ball(
                    "charmander",
                    "CHARMANDER",
                    "Então você quer o\nPOKéMON de fogo,\nCHARMANDER?",
                )
            ],
        },
        "gen1_oakslabsquirtlepokeball": {
            "id": "gen1_oakslabsquirtlepokeball",
            "commands": [
                ball(
                    "squirtle",
                    "SQUIRTLE",
                    "Então você quer o\nPOKéMON de água,\nSQUIRTLE?",
                )
            ],
        },
        "gen1_oakslabbulbasaurpokeball": {
            "id": "gen1_oakslabbulbasaurpokeball",
            "commands": [
                ball(
                    "bulbasaur",
                    "BULBASAUR",
                    "Então você quer o\nPOKéMON de planta,\nBULBASAUR?",
                )
            ],
        },
    }

# --------------------------------------------------------------------------
# Scripts especiais (cries, Dex, facing, random, ginásios e menus)
# --------------------------------------------------------------------------
def read_raw_blocks(path: Path) -> dict[str, list[str]]:
    """Lê o corpo bruto de cada rótulo, sem quebrar em blocos básicos.

    O compilador CFG precisa dos segmentos; os scripts especiais precisam do
    corpo original inteiro para reconhecer padrões como `text_far`, `PrintText`
    e `PlayCry`, inclusive quando há rótulos locais no meio.
    """
    out: dict[str, list[str]] = {}
    cur: str | None = None
    body: list[str] = []
    scope: str | None = None

    def flush() -> None:
        if cur is not None:
            out[cur] = body[:]

    for raw in read(path).splitlines():
        m = re.match(r"^([A-Za-z_.]\w*):", raw)
        if m is None:
            m = re.match(r"^(\.[A-Za-z_]\w*)\s*(?:;.*)?$", raw)
        if m:
            flush()
            label = m.group(1)
            if label.startswith("."):
                cur = f"{scope}{label}" if scope is not None else None
            else:
                scope = label
                cur = label
            body = []
        elif cur is not None:
            body.append(raw)
    flush()
    return out


SPECIAL_CRY_LABELS = {
    "VermilionCityMachopText",
    "CeladonCityPoliwrathText",
    "ViridianNicknameHouseSpearowText",
    "PewterNidoranHouseNidoranText",
    "PokemonFanClubPikachuText",
    "PokemonFanClubSeelText",
    "VermilionPidgeyHousePidgeyText",
    "SSAnne1FRoomsWigglytuffText",
    "SSAnneB1FRoomsMachokeText",
    "CeladonMansion1FMeowthText",
    "CeladonMansion1FClefairyText",
    "CeladonMansion1FNidoranFText",
    "PokemonTower6FMarowakDepartedText",
    "MrFujisHousePsyduckText",
    "MrFujisHouseNidorinoText",
    "LavenderCuboneHouseCuboneText",
    "CopycatsHouse1FChanseyText",
    "SaffronPidgeyHousePidgeyText",
    "Route16FlyHouseFearowText",
}

SPECIAL_DEX_LABELS = {
    "FuchsiaCityChanseySignText": "chansey",
    "FuchsiaCityVoltorbSignText": "voltorb",
    "FuchsiaCityKangaskhanSignText": "kangaskhan",
    "FuchsiaCitySlowpokeSignText": "slowpoke",
    "FuchsiaCityLaprasSignText": "lapras",
    "SSAnne2FRoomsGentleman3Text": "snorlax",
    "FuchsiaCityFossilSignText": None,
}

SPECIAL_FACING = {
    "RedsHouse1FTVText": (
        "RedsHouse1F.asm",
        ".StandByMeMovieText",
        ".WrongSideText",
    ),
    "CopycatsHouse2FPCText": (
        "CopycatsHouse2F.asm",
        ".MySecretsText",
        ".CantSeeText",
    ),
    "Route11Gate2FLeftBinocularsText": (
        "Route11Gate2F.asm",
        None,
        None,
    ),
    "Route11Gate2FRightBinocularsText": (
        "Route11Gate2F.asm",
        ".Text",
        None,
    ),
    "Route12Gate2FLeftBinocularsText": (
        "Route12Gate2F.asm",
        ".Text",
        None,
    ),
    "Route12Gate2FRightBinocularsText": (
        "Route12Gate2F.asm",
        ".Text",
        None,
    ),
    "Route15Gate2FBinocularsText": (
        "Route15Gate2F.asm",
        ".Text",
        None,
    ),
    "Route16Gate2FLeftBinocularsText": (
        "Route16Gate2F.asm",
        ".Text",
        None,
    ),
    "Route16Gate2FRightBinocularsText": (
        "Route16Gate2F.asm",
        ".Text",
        None,
    ),
    "Route18Gate2FLeftBinocularsText": (
        "Route18Gate2F.asm",
        ".Text",
        None,
    ),
    "Route18Gate2FRightBinocularsText": (
        "Route18Gate2F.asm",
        ".Text",
        None,
    ),
}

LEADER_SPECS = {
    "PewterGymBrockText": {
        "text_id": "TEXT_PEWTERGYM_BROCK",
        "file": "PewterGym.asm",
        "trainer": "trainer_pewter_gym_4_1",
        "event": "event_beat_brock",
        "tm_event": "event_got_tm34",
        "pre": ".PreBattleText",
        "received": "PewterGymBrockReceivedBoulderBadgeText",
        "info": None,
        "wait": "PewterGymBrockWaitTakeThisText",
        "tm": "PewterGymReceivedTM34Text",
        "post": ".PostBattleAdviceText",
    },
    "CeruleanGymMistyText": {
        "text_id": "TEXT_CERULEANGYM_MISTY",
        "file": "CeruleanGym.asm",
        "trainer": "trainer_cerulean_gym_4_2",
        "event": "event_beat_misty",
        "tm_event": "event_got_tm11",
        "pre": ".PreBattleText",
        "received": "CeruleanGymMistyReceivedCascadeBadgeText",
        "info": "CeruleanGymMistyCascadeBadgeInfoText",
        "wait": None,
        "tm": "CeruleanGymMistyReceivedTM11Text",
        "post": ".TM11ExplanationText",
    },
    "VermilionGymLTSurgeText": {
        "text_id": "TEXT_VERMILIONGYM_LT_SURGE",
        "file": "VermilionGym.asm",
        "trainer": "trainer_vermilion_gym_5_1",
        "event": "event_beat_lt_surge",
        "tm_event": "event_got_tm24",
        "pre": ".PreBattleText",
        "received": "VermilionGymLTSurgeReceivedThunderBadgeText",
        "info": "VermilionGymLTSurgeThunderBadgeInfoText",
        "wait": None,
        "tm": "VermilionGymLTSurgeReceivedTM24Text",
        "post": ".PostBattleAdviceText",
    },
    "CeladonGymErikaText": {
        "text_id": "TEXT_CELADONGYM_ERIKA",
        "file": "CeladonGym.asm",
        "trainer": "trainer_celadon_gym_4_3",
        "event": "event_beat_erika",
        "tm_event": "event_got_tm21",
        "pre": ".PreBattleText",
        "received": ".ReceivedRainbowBadgeText",
        "info": "CeladonGymRainbowBadgeInfoText",
        "wait": None,
        "tm": "CeladonGymReceivedTM21Text",
        "post": ".PostBattleAdviceText",
    },
    "FuchsiaGymKogaText": {
        "text_id": "TEXT_FUCHSIAGYM_KOGA",
        "file": "FuchsiaGym.asm",
        "trainer": "trainer_fuchsia_gym_4_10",
        "event": "event_beat_koga",
        "tm_event": "event_got_tm06",
        "pre": ".BeforeBattleText",
        "received": ".ReceivedSoulBadgeText",
        "info": "FuchsiaGymKogaSoulBadgeInfoText",
        "wait": None,
        "tm": "FuchsiaGymKogaReceivedTM06Text",
        "post": ".PostBattleAdviceText",
    },
    "SaffronGymSabrinaText": {
        "text_id": "TEXT_SAFFRONGYM_SABRINA",
        "file": "SaffronGym.asm",
        "trainer": "trainer_saffron_gym_9_8",
        "event": "event_beat_sabrina",
        "tm_event": "event_got_tm46",
        "pre": ".Text",
        "received": ".ReceivedMarshBadgeText",
        "info": "SaffronGymSabrinaMarshBadgeInfoText",
        "wait": None,
        "tm": "SaffronGymSabrinaReceivedTM46Text",
        "post": ".PostBattleAdviceText",
    },
    "CinnabarGymBlaineText": {
        "text_id": "TEXT_CINNABARGYM_BLAINE",
        "file": "CinnabarGym.asm",
        "trainer": "trainer_cinnabar_gym_3_3",
        "event": "event_beat_blaine",
        "tm_event": "event_got_tm38",
        "pre": ".PreBattleText",
        "received": ".ReceivedVolcanoBadgeText",
        "info": "CinnabarGymBlaineVolcanoBadgeInfoText",
        "wait": None,
        "tm": "CinnabarGymBlaineReceivedTM38Text",
        "post": ".PostBattleAdviceText",
    },
    "ViridianGymGiovanniText": {
        "text_id": "TEXT_VIRIDIANGYM_GIOVANNI",
        "file": "ViridianGym.asm",
        "trainer": "trainer_viridian_gym_2_1",
        "event": "event_beat_viridian_gym_giovanni",
        "tm_event": "event_got_tm27",
        "pre": ".PreBattleText",
        "received": ".ReceivedEarthBadgeText",
        "info": "ViridianGymGiovanniEarthBadgeInfoText",
        "wait": None,
        "tm": "ViridianGymGiovanniReceivedTM27Text",
        "post": ".PostBattleAdviceText",
    },
}

GUIDE_SPECS = {
    "CeruleanGymGymGuideText": {
        "text_id": "TEXT_CERULEANGYM_GYM_GUIDE",
        "file": "CeruleanGym.asm",
        "trainer": "trainer_cerulean_gym_4_2",
        "event": "event_beat_misty",
        "before": ".ChampInMakingText",
        "after": ".BeatMistyText",
    },
    "VermilionGymGymGuideText": {
        "text_id": "TEXT_VERMILIONGYM_GYM_GUIDE",
        "file": "VermilionGym.asm",
        "badge": 2,
        "before": ".ChampInMakingText",
        "after": ".BeatLTSurgeText",
    },
    "FuchsiaGymGymGuideText": {
        "text_id": "TEXT_FUCHSIAGYM_GYM_GUIDE",
        "file": "FuchsiaGym.asm",
        "trainer": "trainer_fuchsia_gym_4_10",
        "event": "event_beat_koga",
        "before": ".ChampInMakingText",
        "after": ".BeatKogaText",
    },
    "SaffronGymGymGuideText": {
        "text_id": "TEXT_SAFFRONGYM_GYM_GUIDE",
        "file": "SaffronGym.asm",
        "trainer": "trainer_saffron_gym_9_8",
        "event": "event_beat_sabrina",
        "before": ".ChampInMakingText",
        "after": ".BeatSabrinaText",
    },
    "CinnabarGymGymGuideText": {
        "text_id": "TEXT_CINNABARGYM_GYM_GUIDE",
        "file": "CinnabarGym.asm",
        "trainer": "trainer_cinnabar_gym_3_3",
        "event": "event_beat_blaine",
        "before": ".ChampInMakingText",
        "after": ".BeatBlaineText",
    },
    "ViridianGymGymGuideText": {
        "text_id": "TEXT_VIRIDIANGYM_GYM_GUIDE",
        "file": "ViridianGym.asm",
        "trainer": "trainer_viridian_gym_2_1",
        "event": "event_beat_viridian_gym_giovanni",
        "before": "ViridianGymGuidePreBattleText",
        "after": "ViridianGymGuidePostBattleText",
    },
}

CINNABAR_TRAINERS = {
    "CinnabarGymSuperNerd1": {
        "text_id": "TEXT_CINNABARGYM_SUPER_NERD1",
        "trainer": "trainer_cinnabar_gym_17_2",
        "event": "event_beat_cinnabar_gym_trainer_0",
        "gate": 0,
    },
    "CinnabarGymSuperNerd2": {
        "text_id": "TEXT_CINNABARGYM_SUPER_NERD2",
        "trainer": "trainer_cinnabar_gym_17_8",
        "event": "event_beat_cinnabar_gym_trainer_1",
        "gate": 1,
    },
    "CinnabarGymSuperNerd3": {
        "text_id": "TEXT_CINNABARGYM_SUPER_NERD3",
        "trainer": "trainer_cinnabar_gym_11_4",
        "event": "event_beat_cinnabar_gym_trainer_2",
        "gate": 2,
    },
    "CinnabarGymSuperNerd4": {
        "text_id": "TEXT_CINNABARGYM_SUPER_NERD4",
        "trainer": "trainer_cinnabar_gym_11_8",
        "event": "event_beat_cinnabar_gym_trainer_3",
        "gate": 3,
    },
    "CinnabarGymSuperNerd5": {
        "text_id": "TEXT_CINNABARGYM_SUPER_NERD5",
        "trainer": "trainer_cinnabar_gym_11_14",
        "event": "event_beat_cinnabar_gym_trainer_4",
        "gate": 4,
    },
    "CinnabarGymSuperNerd6": {
        "text_id": "TEXT_CINNABARGYM_SUPER_NERD6",
        "trainer": "trainer_cinnabar_gym_3_14",
        "event": "event_beat_cinnabar_gym_trainer_5",
        "gate": 5,
    },
    "CinnabarGymSuperNerd7": {
        "text_id": "TEXT_CINNABARGYM_SUPER_NERD7",
        "trainer": "trainer_cinnabar_gym_3_8",
        "event": "event_beat_cinnabar_gym_trainer_6",
        "gate": 6,
    },
}

SPECIES_ALIASES = {
    "RESTLESS_SOUL": "marowak",
    "NIDORAN_F": "nidoranf",
    "NIDORAN_M": "nidoranm",
    "MR_MIME": "mrmime",
}


def _special_pages(
    resolver: TextResolver,
    raw: dict[str, list[str]],
    scope: str,
    ref: str | None,
) -> list[str]:
    if ref is None:
        return []
    if ref.startswith("."):
        lines = raw.get(f"{scope}{ref}")
        if lines is None:
            raise Unsupported(f"texto local {scope}{ref} não encontrado")
        pages: list[str] = []
        for line in lines:
            m = re.search(r"\btext_far\s+(\w+)", strip_comment(line))
            if m:
                found = resolver.pages(m.group(1))
                if found is None:
                    found = resolver.pages(m.group(1).lstrip("_"))
                if found:
                    pages.extend(found)
        if not pages:
            for target in Block(ref, f"{scope}{ref}", lines).text_targets:
                found = resolver.pages(target)
                if found:
                    pages.extend(found)
        if not pages:
            raise Unsupported(f"texto local vazio {scope}{ref}")
        return pages
    pages = resolver.pages(ref)
    if pages is None:
        pages = resolver.pages(ref.lstrip("_"))
    if pages is None:
        pages = resolver.pages("_" + ref)
    if pages is None:
        raise Unsupported(f"texto {ref} não encontrado")
    return pages


def _text(pages: list[str]) -> dict:
    return {"cmd": "text", "text": pages}


def _if_flag(flag: str, then: list[dict], otherwise: list[dict]) -> dict:
    return {"cmd": "ifFlag", "flag": flag, "then": then, "else": otherwise}


def _any_flag(flags: list[str], then: list[dict], otherwise: list[dict]) -> dict:
    branch = otherwise
    for flag in reversed(flags):
        branch = [_if_flag(flag, then, branch)]
    return branch[0]


def _cry_commands(
    label: str,
    raw: dict[str, list[str]],
    resolver: TextResolver,
) -> list[dict]:
    lines = raw.get(label)
    if lines is None:
        raise Unsupported(f"bloco cry {label} não encontrado")
    commands: list[dict] = []
    pending_ref: str | None = None
    pending_species: str | None = None
    scope = label

    def flush_text() -> None:
        nonlocal pending_ref
        if pending_ref is None:
            return
        if pending_ref.startswith((".", "_")) or re.search(r"Text$", pending_ref):
            commands.append(_text(_special_pages(resolver, raw, scope, pending_ref)))
        pending_ref = None

    for line in lines:
        code = strip_comment(line).strip()
        if not code:
            continue
        m = re.match(r"text_far\s+(\w+)", code)
        if m:
            commands.append(_text(_special_pages(resolver, raw, scope, m.group(1))))
            continue
        if re.match(r"call\s+PrintText\b", code):
            flush_text()
            continue
        if code == "ret":
            flush_text()
            continue
        if re.match(r"jp\s+CeladonMansion1_PlayCryScript", code) or re.match(
            r"call\s+PlayCry\b", code
        ):
            if pending_species is not None:
                species = SPECIES_ALIASES.get(
                    pending_species, pending_species.lower()
                )
                commands.append({"cmd": "cry", "species": species})
            pending_species = None
            continue
        m = re.match(r"ld\s+hl\s*,\s*(\S+)", code)
        if m:
            ref = m.group(1)
            if not re.match(r"^[wh][A-Z]", ref):
                pending_ref = ref
            continue
        m = re.match(r"ld\s+a\s*,\s*([A-Z][A-Z0-9_]*)$", code)
        if m:
            pending_species = m.group(1)
            continue
    flush_text()
    if not any(c.get("cmd") == "cry" for c in commands):
        raise Unsupported(f"cry sem PlayCry em {label}")
    return commands


def _dex_commands(
    label: str,
    raw: dict[str, list[str]],
    resolver: TextResolver,
    expected: str | None,
) -> list[dict]:
    if expected is not None:
        lines = raw.get(label)
        if lines is None:
            raise Unsupported(f"bloco dex {label} não encontrado")
        pages: list[str] = []
        pending_ref: str | None = None
        for line in lines:
            code = strip_comment(line).strip()
            m = re.match(r"ld\s+hl\s*,\s*(\S+)", code)
            if m and not re.match(r"^[wh][A-Z]", m.group(1)):
                pending_ref = m.group(1)
            if re.match(r"call\s+PrintText", code) and pending_ref:
                pages.extend(_special_pages(resolver, raw, label, pending_ref))
                pending_ref = None
            m = re.match(r"text_far\s+(\w+)", code)
            if m:
                pages.extend(_special_pages(resolver, raw, label, m.group(1)))
        if not pages:
            raise Unsupported(f"texto dex vazio {label}")
        return [_text(pages), {"cmd": "dex", "species": expected}]

    if label != "FuchsiaCityFossilSignText":
        raise Unsupported(f"dex especial desconhecido {label}")
    scope = label
    omanyte = _text(
        _special_pages(resolver, raw, scope, ".OmanyteText")
    )
    kabuto = _text(_special_pages(resolver, raw, scope, ".KabutoText"))
    undetermined = _text(
        _special_pages(resolver, raw, scope, ".UndeterminedText")
    )
    return [
        _if_flag(
            "event_got_dome_fossil",
            [omanyte, {"cmd": "dex", "species": "omanyte"}],
            [
                _if_flag(
                    "event_got_helix_fossil",
                    [kabuto, {"cmd": "dex", "species": "kabuto"}],
                    [undetermined],
                )
            ],
        )
    ]


def _leader_commands(
    label: str,
    spec: dict,
    raw: dict[str, list[str]],
    resolver: TextResolver,
) -> list[dict]:
    def pages(ref: str | None) -> list[dict]:
        if ref is None:
            return []
        return [_text(_special_pages(resolver, raw, label, ref))]

    pre = pages(spec["pre"])
    received = pages(spec["received"])
    info = pages(spec["info"])
    wait = pages(spec["wait"])
    tm = pages(spec["tm"])
    post = pages(spec["post"])
    event = spec["event"]
    tm_event = spec["tm_event"]

    award_missing_tm = [
        *info,
        *wait,
        *tm,
        {"cmd": "setFlag", "flag": tm_event},
    ]
    first_win = [
        *received,
        *award_missing_tm,
        {"cmd": "setFlag", "flag": event},
    ]
    return [
        _if_flag(
            f"beat:{spec['trainer']}",
            [
                _if_flag(
                    tm_event,
                    post,
                    award_missing_tm,
                )
            ],
            [
                *pre,
                {"cmd": "battle", "trainer": spec["trainer"]},
                *first_win,
            ],
        )
    ]


def _guide_commands(
    label: str,
    spec: dict,
    raw: dict[str, list[str]],
    resolver: TextResolver,
) -> list[dict]:
    before = [_text(_special_pages(resolver, raw, label, spec["before"]))]
    after = [_text(_special_pages(resolver, raw, label, spec["after"]))]
    if "badge" in spec:
        return [
            {
                "cmd": "ifBadgeBit",
                "bit": spec["badge"],
                "then": after,
                "else": before,
            }
        ]
    flags = [f"beat:{spec['trainer']}", spec["event"]]
    return [_any_flag(flags, after, before)]


def _cinnabar_trainer_commands(
    label: str,
    spec: dict,
    raw: dict[str, list[str]],
    resolver: TextResolver,
) -> list[dict]:
    battle = _text(_special_pages(resolver, raw, label, ".BattleText"))
    after = _text(_special_pages(resolver, raw, label, ".AfterBattleText"))
    gate_flag = f"EVENT_CINNABAR_GYM_GATE{spec['gate']}_UNLOCKED"
    won = [
        {"cmd": "setFlag", "flag": spec["event"]},
        {"cmd": "setFlag", "flag": gate_flag},
        after,
    ]
    return [
        _if_flag(
            f"beat:{spec['trainer']}",
            won,
            [
                battle,
                {"cmd": "battle", "trainer": spec["trainer"]},
                *won,
            ],
        )
    ]


def special_scripts(
    pokered: Path,
    labels: dict[str, str],
    resolver: TextResolver,
    runtime_item,
) -> dict[str, dict]:
    """Gera os scripts das rotinas que não passam pelo compilador CFG."""
    files = {
        path.name: path for path in sorted((pokered / "scripts").glob("*.asm"))
    }
    raw_cache: dict[str, dict[str, list[str]]] = {}

    def raw_for(file_name: str) -> dict[str, list[str]]:
        if file_name not in raw_cache:
            raw_cache[file_name] = read_raw_blocks(files[file_name])
        return raw_cache[file_name]

    def owner(label: str) -> str:
        for file_name in files:
            if label in raw_for(file_name):
                return file_name
        raise Unsupported(f"rótulo {label} não encontrado nos scripts")

    def add(
        results: dict[str, dict],
        label: str,
        text_ids: list[str],
        commands: list[dict],
    ) -> None:
        script_id = f"gen1_{slug(label)}"
        if script_id in results:
            results[script_id]["text_ids"].extend(text_ids)
        else:
            results[script_id] = {
                "id": script_id,
                "text_ids": list(text_ids),
                "commands": commands,
            }

    results: dict[str, dict] = {}

    for label in sorted(SPECIAL_CRY_LABELS):
        file_name = owner(label)
        commands = _cry_commands(label, raw_for(file_name), resolver)
        add(results, label, [next(k for k, v in labels.items() if v == label)], commands)

    for label, expected in SPECIAL_DEX_LABELS.items():
        file_name = owner(label)
        commands = _dex_commands(label, raw_for(file_name), resolver, expected)
        add(results, label, [next(k for k, v in labels.items() if v == label)], commands)

    for label, (file_name, right_ref, wrong_ref) in SPECIAL_FACING.items():
        raw = raw_for(file_name)
        if label == "Route11Gate2FLeftBinocularsText":
            right = _text(_special_pages(resolver, raw, label, ".SnorlaxText"))
            no_snorlax = _text(
                _special_pages(resolver, raw, label, ".NoSnorlaxText")
            )
            commands = [
                {
                    "cmd": "ifFacing",
                    "dir": "up",
                    "then": [
                        _if_flag(
                            "event_beat_route12_snorlax",
                            [no_snorlax],
                            [right],
                        )
                    ],
                    "else": [],
                }
            ]
        elif wrong_ref is not None:
            commands = [
                {
                    "cmd": "ifFacing",
                    "dir": "up",
                    "then": [_text(_special_pages(resolver, raw, label, right_ref))],
                    "else": [
                        _text(_special_pages(resolver, raw, label, wrong_ref))
                    ],
                }
            ]
        else:
            commands = [
                {
                    "cmd": "ifFacing",
                    "dir": "up",
                    "then": [_text(_special_pages(resolver, raw, label, right_ref))],
                    "else": [],
                }
            ]
        text_id = next(k for k, v in labels.items() if v == label)
        add(results, label, [text_id], commands)

    # Random: Cerulean (F1 e Slowbro) e cozinheiro do S.S. Anne.
    city_raw = raw_for("CeruleanCity.asm")
    f1 = "CeruleanCityCooltrainerF1Text"
    add(
        results,
        f1,
        [next(k for k, v in labels.items() if v == f1)],
        [
            {
                "cmd": "ifRandom",
                "op": "ge",
                "value": 180,
                "then": [
                    _text(
                        _special_pages(
                            resolver, city_raw, f1, ".SlowbroUseSonicboomText"
                        )
                    )
                ],
                "else": [
                    {
                        "cmd": "ifRandom",
                        "op": "ge",
                        "value": 100,
                        "then": [
                            _text(
                                _special_pages(
                                    resolver, city_raw, f1, ".SlowbroPunchText"
                                )
                            )
                        ],
                        "else": [
                            _text(
                                _special_pages(
                                    resolver, city_raw, f1, ".SlowbroWithdrawText"
                                )
                            )
                        ],
                    }
                ],
            }
        ],
    )
    slow = "CeruleanCitySlowbroText"
    add(
        results,
        slow,
        [next(k for k, v in labels.items() if v == slow)],
        [
            {
                "cmd": "ifRandom",
                "op": "ge",
                "value": 180,
                "then": [
                    _text(
                        _special_pages(
                            resolver, city_raw, slow, ".TookASnoozeText"
                        )
                    )
                ],
                "else": [
                    {
                        "cmd": "ifRandom",
                        "op": "ge",
                        "value": 120,
                        "then": [
                            _text(
                                _special_pages(
                                    resolver, city_raw, slow, ".IsLoafingAroundText"
                                )
                            )
                        ],
                        "else": [
                            {
                                "cmd": "ifRandom",
                                "op": "ge",
                                "value": 60,
                                "then": [
                                    _text(
                                        _special_pages(
                                            resolver,
                                            city_raw,
                                            slow,
                                            ".TurnedAwayText",
                                        )
                                    )
                                ],
                                "else": [
                                    _text(
                                        _special_pages(
                                            resolver,
                                            city_raw,
                                            slow,
                                            ".IgnoredOrdersText",
                                        )
                                    )
                                ],
                            }
                        ],
                    }
                ],
            }
        ],
    )
    cook = "SSAnneKitchenCook7Text"
    cook_raw = raw_for("SSAnneKitchen.asm")
    add(
        results,
        cook,
        [next(k for k, v in labels.items() if v == cook)],
        [
            _text(_special_pages(resolver, cook_raw, cook, ".MainCourseIsText")),
            {
                "cmd": "ifRandom",
                "op": "bit",
                "value": 7,
                "then": [
                    _text(
                        _special_pages(
                            resolver, cook_raw, cook, ".SalmonDuSaladText"
                        )
                    )
                ],
                "else": [
                    {
                        "cmd": "ifRandom",
                        "op": "bit",
                        "value": 4,
                        "then": [
                            _text(
                                _special_pages(
                                    resolver, cook_raw, cook, ".EelsAuBarbecueText"
                                )
                            )
                        ],
                        "else": [
                            _text(
                                _special_pages(
                                    resolver, cook_raw, cook, ".PrimeBeefSteakText"
                                )
                            )
                        ],
                    }
                ],
            },
        ],
    )

    # Bike Shop Youngster.
    bike = "BikeShopYoungsterText"
    bike_raw = raw_for("BikeShop.asm")
    add(
        results,
        bike,
        [next(k for k, v in labels.items() if v == bike)],
        [
            _if_flag(
                "event_got_bicycle",
                [_text(_special_pages(resolver, bike_raw, bike, ".CoolBikeText"))],
                [
                    _text(
                        _special_pages(
                            resolver, bike_raw, bike, ".TheseBikesAreExpensiveText"
                        )
                    )
                ],
            )
        ],
    )

    # Fishing Guru (Cerulean trashed house): posse da TM28 (DIG).
    guru = "CeruleanTrashedHouseFishingGuruText"
    guru_raw = raw_for("CeruleanTrashedHouse.asm")
    dig_tm = runtime_item("TM_DIG")
    add(
        results,
        guru,
        [next(k for k, v in labels.items() if v == guru)],
        [
            {
                "cmd": "ifItem",
                "item": dig_tm,
                "count": 1,
                "then": [
                    _text(
                        _special_pages(
                            resolver, guru_raw, guru, ".WhatsLostIsLostText"
                        )
                    )
                ],
                "else": [
                    _text(
                        _special_pages(
                            resolver, guru_raw, guru, ".TheyStoleATMText"
                        )
                    )
                ],
            }
        ],
    )

    # Jigglypuff do Centro Pokémon de Pewter.
    jiggly = "PewterPokecenterJigglypuffText"
    jiggly_raw = raw_for("PewterPokecenter.asm")
    add(
        results,
        jiggly,
        [next(k for k, v in labels.items() if v == jiggly)],
        [
            _text(_special_pages(resolver, jiggly_raw, jiggly, ".Text")),
            {"cmd": "playJingle", "asset": "jingle_jigglypuff"},
        ],
    )

    # Casa dos Distintos de Cerulean: menu das oito insígnias.
    badge = "CeruleanBadgeHouseMiddleAgedManText"
    badge_raw = raw_for("CeruleanBadgeHouse.asm")
    badge_labels = [
        "Rocha",
        "Onda",
        "Brasa",
        "Folha",
        "Faísca",
        "Vento",
        "Gelo",
        "Liga",
    ]
    badge_texts = [
        "CeruleanBadgeHouseBoulderBadgeText",
        "CeruleanBadgeHouseCascadeBadgeText",
        "CeruleanBadgeHouseThunderBadgeText",
        "CeruleanBadgeHouseRainbowBadgeText",
        "CeruleanBadgeHouseSoulBadgeText",
        "CeruleanBadgeHouseMarshBadgeText",
        "CeruleanBadgeHouseVolcanoBadgeText",
        "CeruleanBadgeHouseEarthBadgeText",
    ]
    descriptions = [
        _special_pages(resolver, badge_raw, badge, ref) for ref in badge_texts
    ]
    add(
        results,
        badge,
        [next(k for k, v in labels.items() if v == badge)],
        [
            {
                "cmd": "badgeMenu",
                "intro": _special_pages(resolver, badge_raw, badge, ".Text"),
                "prompt": _special_pages(
                    resolver, badge_raw, badge, ".WhichBadgeText"
                ),
                "labels": badge_labels,
                "descriptions": descriptions,
                "farewell": _special_pages(
                    resolver, badge_raw, badge, ".VisitAnyTimeText"
                ),
            }
        ],
    )

    # Designer de jogo (Celadon Mansion 3F): 150 registrados → diploma.
    designer = "CeladonMansion3FGameDesignerText"
    designer_raw = raw_for("CeladonMansion3F.asm")
    add(
        results,
        designer,
        [next(k for k, v in labels.items() if v == designer)],
        [
            {
                "cmd": "ifDexOwned",
                "count": 150,
                "then": [
                    _text(
                        _special_pages(
                            resolver, designer_raw, designer, ".CompletedDexText"
                        )
                    ),
                    {"cmd": "diploma"},
                ],
                "else": [
                    _text(
                        _special_pages(resolver, designer_raw, designer, ".Text")
                    )
                ],
            }
        ],
    )

    # Vitrine do Warden: texto escolhido pelo hTextID.
    wardens = "WardensHouseDisplayText"
    wardens_raw = raw_for("WardensHouse.asm")
    photos = _text(
        _special_pages(resolver, wardens_raw, wardens, ".PhotosAndFossilsText")
    )
    merch = _text(
        _special_pages(resolver, wardens_raw, wardens, ".MerchandiseText")
    )
    wardens_ids = [k for k, v in labels.items() if v == wardens]
    add(
        results,
        wardens,
        wardens_ids,
        [
            {
                "cmd": "ifTextId",
                "textId": "TEXT_WARDENSHOUSE_DISPLAY_LEFT",
                "then": [photos],
                "else": [merch],
            }
        ],
    )

    # Oak parabeniza o campeão.
    oak = "ChampionsRoomOakCongratulatesPlayerText"
    oak_raw = raw_for("ChampionsRoom.asm")
    oak_pages = [
        page.replace("com o \n!", "com seu POKéMON!")
        for page in _special_pages(resolver, oak_raw, oak, ".Text")
    ]
    add(
        results,
        oak,
        [next(k for k, v in labels.items() if v == oak)],
        [_text(oak_pages)],
    )

    for label, spec in LEADER_SPECS.items():
        commands = _leader_commands(label, spec, raw_for(spec["file"]), resolver)
        add(results, label, [spec["text_id"]], commands)

    for label, spec in GUIDE_SPECS.items():
        commands = _guide_commands(label, spec, raw_for(spec["file"]), resolver)
        add(results, label, [spec["text_id"]], commands)

    cinnabar_raw = raw_for("CinnabarGym.asm")
    for label, spec in CINNABAR_TRAINERS.items():
        commands = _cinnabar_trainer_commands(
            label, spec, cinnabar_raw, resolver
        )
        add(results, label, [spec["text_id"]], commands)

    return results


def campaign_scripts() -> dict[str, dict]:
    """Eventos de progressão que o tradutor conservador não cobre.

    São rotinas com escolha dinâmica/loja ou texto próprio já localizado. O
    foco inicial é o Pacote do Carvalho: o balcão de Viridian entrega o item
    uma vez e só abre a loja depois que o professor registra a Pokédex.
    """
    return {
        **_oak_start_scripts(),
        "gen1_viridianmartclerk": {
            "id": "gen1_viridianmartclerk",
            "commands": [
                {
                    "cmd": "ifItem",
                    "item": "oaks_parcel",
                    "count": 1,
                    "then": [
                        {
                            "cmd": "text",
                            "text": [
                                "ATENDENTE: O pacote do\n"
                                "PROF. CARVALHO?\n"
                                "Entregue-o logo!",
                            ],
                        }
                    ],
                    "else": [
                        {
                            "cmd": "ifFlag",
                            "flag": "event_got_pokedex",
                            "then": [
                                {
                                    "cmd": "shop",
                                    "id": "viridian_mart_clerk",
                                }
                            ],
                            "else": [
                                {
                                    "cmd": "ifFlag",
                                    "flag": "event_got_oaks_parcel",
                                    "then": [
                                        {
                                            "cmd": "text",
                                            "text": [
                                                "ATENDENTE: O PROF.\n"
                                                "CARVALHO está\n"
                                                "esperando por você!",
                                            ],
                                        }
                                    ],
                                    "else": [
                                        {
                                            "cmd": "text",
                                            "text": [
                                                "ATENDENTE: Oi! Você é o\n"
                                                "ajudante do PROF.\n"
                                                "CARVALHO?",
                                                "Ele pediu para eu\n"
                                                "entregar este pacote\n"
                                                "a você.",
                                            ],
                                        },
                                        {
                                            "cmd": "giveItem",
                                            "item": "oaks_parcel",
                                            "count": 1,
                                        },
                                        {
                                            "cmd": "setFlag",
                                            "flag": "event_got_oaks_parcel",
                                        },
                                        {
                                            "cmd": "text",
                                            "text": [
                                                "<PLAYER> recebeu o\n"
                                                "PACOTE DO CARVALHO!",
                                            ],
                                        },
                                    ],
                                }
                            ],
                        }
                    ],
                }
            ],
        },
        "gen1_bikeshopclerk": {
            "id": "gen1_bikeshopclerk",
            "commands": [
                {
                    "cmd": "ifItem",
                    "item": "bicycle",
                    "count": 1,
                    "then": [
                        {
                            "cmd": "text",
                            "text": [
                                "É uma BICICLETA\nmuito boa! Você\n"
                                "pode ir aonde\nquiser!",
                            ],
                        }
                    ],
                    "else": [
                        {
                            "cmd": "ifItem",
                            "item": "bike_voucher",
                            "count": 1,
                            "then": [
                                {
                                    "cmd": "takeItem",
                                    "item": "bike_voucher",
                                    "count": 1,
                                },
                                {
                                    "cmd": "giveItem",
                                    "item": "bicycle",
                                    "count": 1,
                                },
                                {
                                    "cmd": "setFlag",
                                    "flag": "event_got_bicycle",
                                },
                                {
                                    "cmd": "text",
                                    "text": [
                                        "Ah, um VALE-\nBICICLETA!\n"
                                        "Perfeito! Troque por\numa BICICLETA!",
                                        "<PLAYER> trocou o\n"
                                        "VALE-BICICLETA pela\nBICICLETA!",
                                    ],
                                },
                            ],
                            "else": [
                                {
                                    "cmd": "text",
                                    "text": [
                                        "Bem-vindo à LOJA DE\nBICICLETAS!",
                                        "Temos uma BICICLETA\nmaravilhosa por\n"
                                        "apenas 1.000.000!",
                                        "Ah, é mesmo...\n"
                                        "Você não tem um\nVALE-BICICLETA?",
                                    ],
                                }
                            ],
                        }
                    ],
                }
            ],
        },
        "gen1_pokemonfanclubchairmantext": {
            "id": "gen1_pokemonfanclubchairmantext",
            "commands": [
                {
                    "cmd": "ifFlag",
                    "flag": "event_got_bike_voucher",
                    "then": [
                        {
                            "cmd": "text",
                            "text": [
                                "O VALE-BICICLETA\n"
                                "pode ser trocado\n"
                                "na LOJA DE\nBICICLETAS de\n"
                                "CERULEAN!",
                            ],
                        }
                    ],
                    "else": [
                        {
                            "cmd": "text",
                            "text": [
                                "Olá! Eu sou o\n"
                                "presidente do\nFã Clube Pokémon!",
                                "Já capturei mais\nde 100 Pokémon!",
                                "Fico bem animado\n"
                                "quando o assunto\né Pokémon!",
                                "Então... Você veio\n"
                                "nos visitar e ouvir\num pouco sobre\n"
                                "meus Pokémon?",
                            ],
                        },
                        {
                            "cmd": "giveItem",
                            "item": "bike_voucher",
                            "count": 1,
                        },
                        {
                            "cmd": "setFlag",
                            "flag": "event_got_bike_voucher",
                        },
                        {
                            "cmd": "text",
                            "text": [
                                "Que tal um\n"
                                "VALE-BICICLETA?\n"
                                "Experimente na\nLOJA DE BICICLETAS!",
                                "<PLAYER> recebeu o\nVALE-BICICLETA!",
                            ],
                        },
                    ],
                }
            ],
        },
        "gen1_celadonmansion_roof_house_eevee_pokeballtext": {
            "id": "gen1_celadonmansion_roof_house_eevee_pokeballtext",
            "commands": [
                {
                    "cmd": "ifFlag",
                    "flag": "event_got_eevee",
                    "then": [
                        {
                            "cmd": "text",
                            "text": [
                                "Essa Poké Bola está\nvazia!",
                            ],
                        }
                    ],
                    "else": [
                        {
                            "cmd": "text",
                            "text": [
                                "Essa Poké Bola parece\nter algo dentro...",
                                "Uau! É um EEVEE!",
                            ],
                        },
                        {
                            "cmd": "giveCreature",
                            "species": "eevee",
                            "level": 25,
                        },
                        {
                            "cmd": "setFlag",
                            "flag": "event_got_eevee",
                        },
                        {
                            "cmd": "text",
                            "text": [
                                "EEVEE entrou para\na sua equipe!",
                            ],
                        },
                    ],
                }
            ],
        },
        "gen1_mtmoonb2fsupernerdtext": {
            "id": "gen1_mtmoonb2fsupernerdtext",
            "commands": [
                _any_flag_command(
                    SUPER_NERD_FLAGS,
                    [
                        _any_flag_command(
                            FOSSIL_FLAGS,
                            [
                                {
                                    "cmd": "text",
                                    "text": [
                                        "Bem longe, na\n"
                                        "ILHA CINNABAR,\n"
                                        "há um LABORATÓRIO\n"
                                        "POKéMON.",
                                        "Eles pesquisam\n"
                                        "como regenerar\n"
                                        "fósseis.",
                                    ],
                                }
                            ],
                            [
                                {
                                    "cmd": "text",
                                    "text": [
                                        "Vamos cada um\n"
                                        "pegar um!\n"
                                        "Nada de ganância!",
                                    ],
                                }
                            ],
                        )
                    ],
                    [
                        {
                            "cmd": "text",
                            "text": [
                                "Ei, pare!\n"
                                "Eu encontrei estes\n"
                                "fósseis! Os dois\n"
                                "são meus!",
                            ],
                        },
                        {
                            "cmd": "battle",
                            "trainer": "trainer_mt_moon_b2f_12_8",
                        },
                        {
                            "cmd": "setFlag",
                            "flag": "event_beat_mt_moon_exit_super_nerd",
                        },
                        {
                            "cmd": "text",
                            "text": [
                                "OK!\n"
                                "Vou dividir!",
                            ],
                        },
                    ],
                )
            ],
        },
        "gen1_mtmoonb2f_dome_fossil": {
            "id": "gen1_mtmoonb2f_dome_fossil",
            "commands": [
                _any_flag_command(
                    FOSSIL_FLAGS,
                    [
                        {
                            "cmd": "text",
                            "text": [
                                "Você já escolheu\num fóssil!",
                            ],
                        }
                    ],
                    [
                        _any_flag_command(
                            SUPER_NERD_FLAGS,
                            [
                                {
                                    "cmd": "text",
                                    "text": [
                                        "Você quer o\nFÓSSIL CUPULAR?",
                                    ],
                                },
                                {
                                    "cmd": "choice",
                                    "options": [
                                        {
                                            "label": "SIM",
                                            "commands": [
                                                {
                                                    "cmd": "giveItem",
                                                    "item": "dome_fossil",
                                                    "count": 1,
                                                },
                                                {
                                                    "cmd": "setFlag",
                                                    "flag": "event_got_dome_fossil",
                                                },
                                                {
                                                    "cmd": "setFlag",
                                                    "flag": "event_got_fossil",
                                                },
                                                {
                                                    "cmd": "text",
                                                    "text": [
                                                        "<PLAYER> recebeu o\n"
                                                        "FÓSSIL CUPULAR!",
                                                        "Tudo bem. Então\n"
                                                        "este é meu!",
                                                    ],
                                                },
                                            ],
                                        },
                                        {
                                            "label": "NÃO",
                                            "commands": [
                                                {
                                                    "cmd": "text",
                                                    "text": [
                                                        "Tudo bem, ele\n"
                                                        "vai ficar aqui!",
                                                    ],
                                                }
                                            ],
                                        },
                                    ],
                                },
                            ],
                            [
                                {
                                    "cmd": "text",
                                    "text": [
                                        "Você precisa derrotar\n"
                                        "o SUPER NERD\n"
                                        "primeiro!",
                                    ],
                                }
                            ],
                        )
                    ],
                )
            ],
        },
        "gen1_mtmoonb2f_helix_fossil": {
            "id": "gen1_mtmoonb2f_helix_fossil",
            "commands": [
                _any_flag_command(
                    FOSSIL_FLAGS,
                    [
                        {
                            "cmd": "text",
                            "text": [
                                "Você já escolheu\num fóssil!",
                            ],
                        }
                    ],
                    [
                        _any_flag_command(
                            SUPER_NERD_FLAGS,
                            [
                                {
                                    "cmd": "text",
                                    "text": [
                                        "Você quer o\nFÓSSIL ESPIRAL?",
                                    ],
                                },
                                {
                                    "cmd": "choice",
                                    "options": [
                                        {
                                            "label": "SIM",
                                            "commands": [
                                                {
                                                    "cmd": "giveItem",
                                                    "item": "helix_fossil",
                                                    "count": 1,
                                                },
                                                {
                                                    "cmd": "setFlag",
                                                    "flag": "event_got_helix_fossil",
                                                },
                                                {
                                                    "cmd": "setFlag",
                                                    "flag": "event_got_fossil",
                                                },
                                                {
                                                    "cmd": "text",
                                                    "text": [
                                                        "<PLAYER> recebeu o\n"
                                                        "FÓSSIL ESPIRAL!",
                                                        "Tudo bem. Então\n"
                                                        "este é meu!",
                                                    ],
                                                },
                                            ],
                                        },
                                        {
                                            "label": "NÃO",
                                            "commands": [
                                                {
                                                    "cmd": "text",
                                                    "text": [
                                                        "Tudo bem, ele\n"
                                                        "vai ficar aqui!",
                                                    ],
                                                }
                                            ],
                                        },
                                    ],
                                },
                            ],
                            [
                                {
                                    "cmd": "text",
                                    "text": [
                                        "Você precisa derrotar\n"
                                        "o SUPER NERD\n"
                                        "primeiro!",
                                    ],
                                }
                            ],
                        )
                    ],
                )
            ],
        },
        "gen1_cinnabarlabfossilroomscientist1text": {
            "id": "gen1_cinnabarlabfossilroomscientist1text",
            "commands": [
                {
                    "cmd": "ifFlag",
                    "flag": "event_gave_helix_fossil",
                    "then": [
                        {
                            "cmd": "giveCreature",
                            "species": "omanyte",
                            "level": 30,
                        },
                        {
                            "cmd": "clearFlag",
                            "flag": "event_gave_helix_fossil",
                        },
                        {
                            "cmd": "setFlag",
                            "flag": "event_got_omanyte",
                        },
                        {
                            "cmd": "text",
                            "text": [
                                "O FÓSSIL ESPIRAL\nvoltou à vida!",
                                "OMANYTE nasceu!\nCuide bem dele!",
                            ],
                        },
                    ],
                    "else": [
                        {
                            "cmd": "ifFlag",
                            "flag": "event_gave_dome_fossil",
                            "then": [
                                {
                                    "cmd": "giveCreature",
                                    "species": "kabuto",
                                    "level": 30,
                                },
                                {
                                    "cmd": "clearFlag",
                                    "flag": "event_gave_dome_fossil",
                                },
                                {
                                    "cmd": "setFlag",
                                    "flag": "event_got_kabuto",
                                },
                                {
                                    "cmd": "text",
                                    "text": [
                                        "O FÓSSIL CUPULAR\nvoltou à vida!",
                                        "KABUTO nasceu!\nCuide bem dele!",
                                    ],
                                },
                            ],
                            "else": [
                                {
                                    "cmd": "ifFlag",
                                    "flag": "event_gave_amber",
                                    "then": [
                                        {
                                            "cmd": "giveCreature",
                                            "species": "aerodactyl",
                                            "level": 30,
                                        },
                                        {
                                            "cmd": "clearFlag",
                                            "flag": "event_gave_amber",
                                        },
                                        {
                                            "cmd": "setFlag",
                                            "flag": "event_got_aerodactyl",
                                        },
                                        {
                                            "cmd": "text",
                                            "text": [
                                                "O ÂMBAR ANTIGO\n"
                                                "voltou à vida!",
                                                "AERODACTYL nasceu!\n"
                                                "Cuide bem dele!",
                                            ],
                                        },
                                    ],
                                    "else": [
                                        {
                                            "cmd": "ifItem",
                                            "item": "helix_fossil",
                                            "count": 1,
                                            "then": [
                                                {
                                                    "cmd": "takeItem",
                                                    "item": "helix_fossil",
                                                    "count": 1,
                                                },
                                                {
                                                    "cmd": "setFlag",
                                                    "flag": "event_gave_helix_fossil",
                                                },
                                                {
                                                    "cmd": "text",
                                                    "text": [
                                                        "FÓSSIL ESPIRAL!\n"
                                                        "Vou estudá-lo!",
                                                        "Volte daqui a\n"
                                                        "pouco para ver\n"
                                                        "o resultado!",
                                                    ],
                                                },
                                            ],
                                            "else": [
                                                {
                                                    "cmd": "ifItem",
                                                    "item": "dome_fossil",
                                                    "count": 1,
                                                    "then": [
                                                        {
                                                            "cmd": "takeItem",
                                                            "item": "dome_fossil",
                                                            "count": 1,
                                                        },
                                                        {
                                                            "cmd": "setFlag",
                                                            "flag": "event_gave_dome_fossil",
                                                        },
                                                        {
                                                            "cmd": "text",
                                                            "text": [
                                                                "FÓSSIL CUPULAR!\n"
                                                                "Vou estudá-lo!",
                                                                "Volte daqui a\n"
                                                                "pouco para ver\n"
                                                                "o resultado!",
                                                            ],
                                                        },
                                                    ],
                                                    "else": [
                                                        {
                                                            "cmd": "ifItem",
                                                            "item": "old_amber",
                                                            "count": 1,
                                                            "then": [
                                                                {
                                                                    "cmd": "takeItem",
                                                                    "item": "old_amber",
                                                                    "count": 1,
                                                                },
                                                                {
                                                                    "cmd": "setFlag",
                                                                    "flag": "event_gave_amber",
                                                                },
                                                                {
                                                                    "cmd": "text",
                                                                    "text": [
                                                                        "ÂMBAR ANTIGO!\n"
                                                                        "Vou estudá-lo!",
                                                                        "Volte daqui a\n"
                                                                        "pouco para ver\n"
                                                                        "o resultado!",
                                                                    ],
                                                                },
                                                            ],
                                                            "else": [
                                                                {
                                                                    "cmd": "text",
                                                                    "text": [
                                                                        "Olá! Eu sou um\n"
                                                                        "doutor muito\n"
                                                                        "importante!",
                                                                        "Aqui eu estudo\n"
                                                                        "os raros fósseis\n"
                                                                        "de Pokémon!",
                                                                        "Ei! Você tem\n"
                                                                        "algum fóssil\n"
                                                                        "para mim?",
                                                                    ],
                                                                }
                                                            ],
                                                        }
                                                    ],
                                                }
                                            ],
                                        }
                                    ],
                                }
                            ],
                        }
                    ],
                }
            ],
        },
        "gen1_fightingdojo_hitmonchan_pokeballtext": {
            "id": "gen1_fightingdojo_hitmonchan_pokeballtext",
            "commands": [
                {
                    "cmd": "ifFlag",
                    "flag": "event_got_hitmon",
                    "then": [
                        {
                            "cmd": "text",
                            "text": [
                                "Melhor não ser\nganancioso..."
                            ]
                        }
                    ],
                    "else": [
                        {
                            "cmd": "ifFlag",
                            "flag": "beat:trainer_fighting_dojo_5_3",
                            "then": [
                                {
                                    "cmd": "text",
                                    "text": [
                                        "Você quer o punho\nde pistão HITMONCHAN?"
                                    ]
                                },
                                {
                                    "cmd": "choice",
                                    "options": [
                                        {
                                            "label": "SIM",
                                            "commands": [
                                                {
                                                    "cmd": "giveCreature",
                                                    "species": "hitmonchan",
                                                    "level": 30
                                                },
                                                {
                                                    "cmd": "setFlag",
                                                    "flag": "event_got_hitmon"
                                                },
                                                {
                                                    "cmd": "setFlag",
                                                    "flag": "event_got_hitmonchan"
                                                },
                                                {
                                                    "cmd": "setFlag",
                                                    "flag": "event_defeated_fighting_dojo"
                                                },
                                                {
                                                    "cmd": "text",
                                                    "text": [
                                                        "<PLAYER> recebeu\nHITMONCHAN!"
                                                    ]
                                                }
                                            ]
                                        },
                                        {
                                            "label": "NÃO",
                                            "commands": [
                                                {
                                                    "cmd": "text",
                                                    "text": [
                                                        "Tudo bem,\nescolha quando\nquiser!"
                                                    ]
                                                }
                                            ]
                                        }
                                    ]
                                }
                            ],
                            "else": [
                                {
                                    "cmd": "text",
                                    "text": [
                                        "Você precisa derrotar\no MESTRE DE KARATÊ\nprimeiro!"
                                    ]
                                }
                            ]
                        }
                    ]
                }
            ]
        },
        "gen1_fightingdojo_hitmonlee_pokeballtext": {
            "id": "gen1_fightingdojo_hitmonlee_pokeballtext",
            "commands": [
                {
                    "cmd": "ifFlag",
                    "flag": "event_got_hitmon",
                    "then": [
                        {
                            "cmd": "text",
                            "text": [
                                "Melhor não ser\nganancioso..."
                            ]
                        }
                    ],
                    "else": [
                        {
                            "cmd": "ifFlag",
                            "flag": "beat:trainer_fighting_dojo_5_3",
                            "then": [
                                {
                                    "cmd": "text",
                                    "text": [
                                        "Você quer o grande\nchutador HITMONLEE?"
                                    ]
                                },
                                {
                                    "cmd": "choice",
                                    "options": [
                                        {
                                            "label": "SIM",
                                            "commands": [
                                                {
                                                    "cmd": "giveCreature",
                                                    "species": "hitmonlee",
                                                    "level": 30
                                                },
                                                {
                                                    "cmd": "setFlag",
                                                    "flag": "event_got_hitmon"
                                                },
                                                {
                                                    "cmd": "setFlag",
                                                    "flag": "event_got_hitmonlee"
                                                },
                                                {
                                                    "cmd": "setFlag",
                                                    "flag": "event_defeated_fighting_dojo"
                                                },
                                                {
                                                    "cmd": "text",
                                                    "text": [
                                                        "<PLAYER> recebeu\nHITMONLEE!"
                                                    ]
                                                }
                                            ]
                                        },
                                        {
                                            "label": "NÃO",
                                            "commands": [
                                                {
                                                    "cmd": "text",
                                                    "text": [
                                                        "Tudo bem,\nescolha quando\nquiser!"
                                                    ]
                                                }
                                            ]
                                        }
                                    ]
                                }
                            ],
                            "else": [
                                {
                                    "cmd": "text",
                                    "text": [
                                        "Você precisa derrotar\no MESTRE DE KARATÊ\nprimeiro!"
                                    ]
                                }
                            ]
                        }
                    ]
                }
            ]
        },
        "gen1_fightingdojokaratemastertext": {
            "id": "gen1_fightingdojokaratemastertext",
            "commands": [
                {
                    "cmd": "ifFlag",
                    "flag": "event_defeated_fighting_dojo",
                    "then": [
                        {
                            "cmd": "text",
                            "text": [
                                "Ho!",
                                "Fique e treine\nKARATÊ conosco!"
                            ]
                        }
                    ],
                    "else": [
                        {
                            "cmd": "ifFlag",
                            "flag": "event_beat_karate_master",
                            "then": [
                                {
                                    "cmd": "text",
                                    "text": [
                                        "De fato, eu perdi!",
                                        "Mas, eu te imploro,\nnão leve o nosso\nemblema como\nseu troféu!",
                                        "Em troca, vou te\ndar um POKéMON\nde luta valioso!",
                                        "Escolha o que\nvocê mais gostar!"
                                    ]
                                }
                            ],
                            "else": [
                                {
                                    "cmd": "ifFlag",
                                    "flag": "beat:trainer_fighting_dojo_5_3",
                                    "then": [
                                        {
                                            "cmd": "text",
                                            "text": [
                                                "De fato, eu perdi!",
                                                "Mas, eu te imploro,\nnão leve o nosso\nemblema como\nseu troféu!",
                                                "Em troca, vou te\ndar um POKéMON\nde luta valioso!",
                                                "Escolha o que\nvocê mais gostar!"
                                            ]
                                        }
                                    ],
                                    "else": [
                                        {
                                            "cmd": "text",
                                            "text": [
                                                "Argh!",
                                                "Eu sou o MESTRE\nDE KARATÊ! Eu sou\no LÍDER daqui!",
                                                "Quer nos desafiar?\nNÃO espere\npiedade!",
                                                "Fwaaa!"
                                            ]
                                        },
                                        {
                                            "cmd": "battle",
                                            "trainer": "trainer_fighting_dojo_5_3"
                                        },
                                        {
                                            "cmd": "text",
                                            "text": [
                                                "Hwa!\nArgh! Derrotado!"
                                            ]
                                        },
                                        {
                                            "cmd": "setFlag",
                                            "flag": "event_beat_karate_master"
                                        },
                                        {
                                            "cmd": "setFlag",
                                            "flag": "beat:trainer_fighting_dojo_5_3"
                                        },
                                        {
                                            "cmd": "setFlag",
                                            "flag": "event_beat_fighting_dojo_trainer_0"
                                        },
                                        {
                                            "cmd": "setFlag",
                                            "flag": "beat:event_beat_fighting_dojo_trainer_0"
                                        },
                                        {
                                            "cmd": "setFlag",
                                            "flag": "event_beat_fighting_dojo_trainer_1"
                                        },
                                        {
                                            "cmd": "setFlag",
                                            "flag": "beat:event_beat_fighting_dojo_trainer_1"
                                        },
                                        {
                                            "cmd": "setFlag",
                                            "flag": "event_beat_fighting_dojo_trainer_2"
                                        },
                                        {
                                            "cmd": "setFlag",
                                            "flag": "beat:event_beat_fighting_dojo_trainer_2"
                                        },
                                        {
                                            "cmd": "setFlag",
                                            "flag": "event_beat_fighting_dojo_trainer_3"
                                        },
                                        {
                                            "cmd": "setFlag",
                                            "flag": "beat:event_beat_fighting_dojo_trainer_3"
                                        },
                                        {
                                            "cmd": "text",
                                            "text": [
                                                "De fato, eu perdi!",
                                                "Mas, eu te imploro,\nnão leve o nosso\nemblema como\nseu troféu!",
                                                "Em troca, vou te\ndar um POKéMON\nde luta valioso!",
                                                "Escolha o que\nvocê mais gostar!"
                                            ]
                                        }
                                    ]
                                }
                            ]
                        }
                    ]
                }
            ]
        },
        "gen1_silphco7fsilphworker_m1text": {
            "id": "gen1_silphco7fsilphworker_m1text",
            "commands": [
                {
                    "cmd": "ifFlag",
                    "flag": "event_got_lapras",
                    "then": [
                        _any_flag_command(
                            SILPH_GIOVANNI_FLAGS,
                            [
                                {
                                    "cmd": "text",
                                    "text": [
                                        "Salvos, finalmente!\n"
                                        "Obrigado!",
                                    ],
                                }
                            ],
                            [
                                {
                                    "cmd": "text",
                                    "text": [
                                        "O CHEFE da EQUIPE\n"
                                        "ROCKET foi para a\n"
                                        "sala de reuniões!\n"
                                        "Nosso PRESIDENTE\n"
                                        "está bem?",
                                    ],
                                }
                            ],
                        )
                    ],
                    "else": [
                        {
                            "cmd": "text",
                            "text": [
                                "Ah! Oi! Você não é\nda EQUIPE ROCKET!",
                                "Você veio para\nme salvar?",
                                "Puxa, obrigado!",
                                "Quero que você\nfique com este\nPokémon por me\nsalvar!"
                            ]
                        },
                        {
                            "cmd": "giveCreature",
                            "species": "lapras",
                            "level": 25
                        },
                        {
                            "cmd": "setFlag",
                            "flag": "event_got_lapras"
                        },
                        {
                            "cmd": "text",
                            "text": [
                                "<PLAYER> recebeu\nLAPRAS!"
                            ]
                        }
                    ]
                }
            ]
        },
        "gen1_silphco11fgiovannitext": {
            "id": "gen1_silphco11fgiovannitext",
            "commands": [
                _any_flag_command(
                    SILPH_GIOVANNI_FLAGS,
                    [],
                    [
                        {
                            "cmd": "text",
                            "text": [
                                "Ah, <PLAYER>!\n"
                                "Então nos encontramos\n"
                                "de novo!",
                                "O PRESIDENTE e eu\n"
                                "estamos discutindo\n"
                                "um negócio muito\n"
                                "importante.",
                                "Não se meta em\n"
                                "assuntos de\n"
                                "adultos...",
                                "Ou conhecerá um\n"
                                "mundo de dor!",
                            ],
                        },
                        {
                            "cmd": "battle",
                            "trainer": "trainer_silph_co_11f_6_9",
                        },
                        {
                            "cmd": "setFlag",
                            "flag": "event_beat_silph_co_giovanni",
                        },
                        {
                            "cmd": "text",
                            "text": [
                                "Arrgh!!\n"
                                "Perdi de novo!?",
                            ],
                        },
                        {
                            "cmd": "text",
                            "text": [
                                "Maldito!\n"
                                "Você arruinou\n"
                                "nossos planos para\n"
                                "a SILFO!",
                                "Mas a EQUIPE\n"
                                "ROCKET nunca\n"
                                "irá cair!",
                                "<PLAYER>! Nunca\n"
                                "esqueça que todos\n"
                                "os POKéMON existem\n"
                                "para a EQUIPE\n"
                                "ROCKET!",
                                "Devo ir, mas vou\n"
                                "voltar!",
                            ],
                        },
                    ],
                )
            ],
        },
        "gen1_silphco3fsilphworkermtext": _silph_worker_script(
            "gen1_silphco3fsilphworkermtext",
            [
                "Eu trabalho para\n"
                "a SILFO. O que eu\n"
                "posso fazer?",
            ],
            ["<PLAYER>! Você e\nseus POKéMON nos\nsalvaram!"],
        ),
        "gen1_silphco7fsilphworkerm2text": _silph_worker_script(
            "gen1_silphco7fsilphworkerm2text",
            [
                "A EQUIPE ROCKET\n"
                "está atrás da\n"
                "BOLA MESTRA que\n"
                "pode capturar\n"
                "qualquer Pokémon!",
            ],
            [
                "Cancelamos o\n"
                "projeto da BOLA\n"
                "MESTRA por causa\n"
                "da EQUIPE ROCKET.",
            ],
        ),
        "gen1_silphco7fsilphworkerm3text": _silph_worker_script(
            "gen1_silphco7fsilphworkerm3text",
            [
                "Seria ruim se a\n"
                "EQUIPE ROCKET\n"
                "dominasse a SILFO\n"
                "ou nossos Pokémon!",
            ],
            ["Uau! Você expulsou\na EQUIPE ROCKET\nsozinho?"],
        ),
        "gen1_silphco7fsilphworkerm4text": _silph_worker_script(
            "gen1_silphco7fsilphworkerm4text",
            [
                "Ei, você! É muito\n"
                "perigoso aqui!\n"
                "Você veio para me\n"
                "salvar? Não vai\n"
                "conseguir!",
            ],
            ["Seguro, finalmente!\nAh, obrigado!"],
        ),
        "gen1_silphco8fsilphworkermtext": _silph_worker_script(
            "gen1_silphco8fsilphworkermtext",
            ["Imagino se a SILFO\nestá acabada..."],
            ["Obrigado por nos\nsalvar!"],
        ),
        "gen1_silphco10fsilphworkerftext": _silph_worker_script(
            "gen1_silphco10fsilphworkerftext",
            ["Buááááá!\nEstou assustada!"],
            [
                "Por favor, não\n"
                "espalhe que eu\n"
                "estava chorando!",
            ],
        ),
        "gen1_mtmoonpokecenter_magikarpsalesmantext": {
            "id": "gen1_mtmoonpokecenter_magikarpsalesmantext",
            "commands": [
                {
                    "cmd": "ifFlag",
                    "flag": "event_bought_magikarp",
                    "then": [
                        {
                            "cmd": "text",
                            "text": [
                                "Como vai o seu\nMAGIKARP?",
                                "Ele é bem\nfraquinho, né?"
                            ]
                        }
                    ],
                    "else": [
                        {
                            "cmd": "text",
                            "text": [
                                "HOMEM: Olá, você!\nEu tenho uma\noferta especial\nsó para você!",
                                "Vou deixar você\nficar com esse\nincrível MAGIKARP\npor míseros ¥500!\nO que me diz?"
                            ]
                        },
                        {
                            "cmd": "choice",
                            "options": [
                                {
                                    "label": "SIM",
                                    "commands": [
                                        {
                                            "cmd": "ifMoney",
                                            "amount": 500,
                                            "then": [
                                                {
                                                    "cmd": "takeMoney",
                                                    "amount": 500
                                                },
                                                {
                                                    "cmd": "giveCreature",
                                                    "species": "magikarp",
                                                    "level": 5
                                                },
                                                {
                                                    "cmd": "setFlag",
                                                    "flag": "event_bought_magikarp"
                                                },
                                                {
                                                    "cmd": "text",
                                                    "text": [
                                                        "<PLAYER> comprou\nMAGIKARP por ¥500!"
                                                    ]
                                                }
                                            ],
                                            "else": [
                                                {
                                                    "cmd": "text",
                                                    "text": [
                                                        "Você não tem\ndinheiro suficiente!"
                                                    ]
                                                }
                                            ]
                                        }
                                    ]
                                },
                                {
                                    "label": "NÃO",
                                    "commands": [
                                        {
                                            "cmd": "text",
                                            "text": [
                                                "Tudo bem,\nfica para a\npróxima!"
                                            ]
                                        }
                                    ]
                                }
                            ]
                        }
                    ]
                }
            ]
        },
        "gen1_rockethideoutelevator": {
            "id": "gen1_rockethideoutelevator",
            "commands": [
                {
                    "cmd": "ifItem",
                    "item": "lift_key",
                    "count": 1,
                    "then": [
                        {
                            "cmd": "text",
                            "text": [
                                "Para qual andar?",
                            ],
                        },
                        {
                            "cmd": "choice",
                            "options": [
                                {
                                    "label": "B1F",
                                    "commands": [
                                        {
                                            "cmd": "warp",
                                            "map": "rocket_hideout_b1f",
                                            "x": 25,
                                            "y": 19,
                                            "dir": "down",
                                        }
                                    ],
                                },
                                {
                                    "label": "B2F",
                                    "commands": [
                                        {
                                            "cmd": "warp",
                                            "map": "rocket_hideout_b2f",
                                            "x": 25,
                                            "y": 19,
                                            "dir": "down",
                                        }
                                    ],
                                },
                                {
                                    "label": "B4F",
                                    "commands": [
                                        {
                                            "cmd": "warp",
                                            "map": "rocket_hideout_b4f",
                                            "x": 25,
                                            "y": 15,
                                            "dir": "down",
                                        }
                                    ],
                                },
                            ],
                        },
                    ],
                    "else": [
                        {
                            "cmd": "text",
                            "text": [
                                "Parece precisar de\num tipo de chave.",
                            ],
                        }
                    ],
                }
            ],
        },
        "gen1_silphcoelevator": {
            "id": "gen1_silphcoelevator",
            "commands": [
                {
                    "cmd": "text",
                    "text": [
                        "Para qual andar?",
                    ],
                },
                {
                    "cmd": "choice",
                    "options": [
                        {
                            "label": "1F",
                            "commands": [
                                {
                                    "cmd": "warp",
                                    "map": "silph_co_1f",
                                    "x": 20,
                                    "y": 0,
                                    "dir": "down",
                                }
                            ],
                        },
                        {
                            "label": "2F",
                            "commands": [
                                {
                                    "cmd": "warp",
                                    "map": "silph_co_2f",
                                    "x": 20,
                                    "y": 0,
                                    "dir": "down",
                                }
                            ],
                        },
                        {
                            "label": "3F",
                            "commands": [
                                {
                                    "cmd": "warp",
                                    "map": "silph_co_3f",
                                    "x": 20,
                                    "y": 0,
                                    "dir": "down",
                                }
                            ],
                        },
                        {
                            "label": "4F",
                            "commands": [
                                {
                                    "cmd": "warp",
                                    "map": "silph_co_4f",
                                    "x": 20,
                                    "y": 0,
                                    "dir": "down",
                                }
                            ],
                        },
                        {
                            "label": "5F",
                            "commands": [
                                {
                                    "cmd": "warp",
                                    "map": "silph_co_5f",
                                    "x": 20,
                                    "y": 0,
                                    "dir": "down",
                                }
                            ],
                        },
                        {
                            "label": "6F",
                            "commands": [
                                {
                                    "cmd": "warp",
                                    "map": "silph_co_6f",
                                    "x": 18,
                                    "y": 0,
                                    "dir": "down",
                                }
                            ],
                        },
                        {
                            "label": "7F",
                            "commands": [
                                {
                                    "cmd": "warp",
                                    "map": "silph_co_7f",
                                    "x": 18,
                                    "y": 0,
                                    "dir": "down",
                                }
                            ],
                        },
                        {
                            "label": "8F",
                            "commands": [
                                {
                                    "cmd": "warp",
                                    "map": "silph_co_8f",
                                    "x": 18,
                                    "y": 0,
                                    "dir": "down",
                                }
                            ],
                        },
                        {
                            "label": "9F",
                            "commands": [
                                {
                                    "cmd": "warp",
                                    "map": "silph_co_9f",
                                    "x": 18,
                                    "y": 0,
                                    "dir": "down",
                                }
                            ],
                        },
                        {
                            "label": "10F",
                            "commands": [
                                {
                                    "cmd": "warp",
                                    "map": "silph_co_10f",
                                    "x": 12,
                                    "y": 0,
                                    "dir": "down",
                                }
                            ],
                        },
                        {
                            "label": "11F",
                            "commands": [
                                {
                                    "cmd": "warp",
                                    "map": "silph_co_11f",
                                    "x": 13,
                                    "y": 0,
                                    "dir": "down",
                                }
                            ],
                        },
                    ],
                },
            ],
        },
        "gen1_rockethideoutb4fgiovannitext": {
            "id": "gen1_rockethideoutb4fgiovannitext",
            "commands": [
                _any_flag_command(
                    ROCKET_GIOVANNI_FLAGS,
                    [
                        {
                            "cmd": "text",
                            "text": [
                                "Vejo que você cria\n"
                                "seus POKéMON com\n"
                                "o máximo cuidado.",
                                "Uma criança como\n"
                                "você nunca iria\n"
                                "entender o que eu\n"
                                "pretendo alcançar.",
                                "Vou sair do seu\n"
                                "caminho desta vez!",
                                "Espero que nos\n"
                                "encontremos de\n"
                                "novo...",
                            ],
                        }
                    ],
                    [
                        {
                            "cmd": "text",
                            "text": [
                                "Ah! Devo dizer\n"
                                "que fiquei\n"
                                "impressionado por\n"
                                "você chegar até\n"
                                "aqui!",
                            ],
                        },
                        {
                            "cmd": "battle",
                            "trainer": "trainer_rocket_hideout_b4f_25_3",
                        },
                        {
                            "cmd": "setFlag",
                            "flag": "event_beat_rocket_hideout_giovanni",
                        },
                        {
                            "cmd": "text",
                            "text": [
                                "O QUÊ!\n"
                                "Isso não pode ser!",
                            ],
                        },
                        {
                            "cmd": "text",
                            "text": [
                                "Vejo que você cria\n"
                                "seus POKéMON com\n"
                                "o máximo cuidado.",
                                "Uma criança como\n"
                                "você nunca iria\n"
                                "entender o que eu\n"
                                "pretendo alcançar.",
                                "Vou sair do seu\n"
                                "caminho desta vez!",
                                "Espero que nos\n"
                                "encontremos de\n"
                                "novo...",
                            ],
                        },
                    ],
                )
            ],
        },
        "gen1_rockethideoutb4frocket3text": {
            "id": "gen1_rockethideoutb4frocket3text",
            "commands": [
                _any_flag_command(
                    ("beat:event_beat_rocket_hideout_4_trainer_2",),
                    [
                        {
                            "cmd": "setFlag",
                            "flag": "event_rocket_dropped_lift_key",
                        },
                        {
                            "cmd": "text",
                            "text": [
                                "Ah não! Eu deixei\n"
                                "a CHAVE cair!",
                            ],
                        },
                    ],
                    [
                        {
                            "cmd": "text",
                            "text": [
                                "O elevador não\n"
                                "funciona? Hmm...\n"
                                "Com quem será que\n"
                                "está a CHAVE?",
                            ],
                        },
                        {
                            "cmd": "battle",
                            "trainer": "event_beat_rocket_hideout_4_trainer_2",
                        },
                        {
                            "cmd": "setFlag",
                            "flag": "event_rocket_dropped_lift_key",
                        },
                    ],
                )
            ],
        },
        "gen1_redshouse1fmomtext": {
            "id": "gen1_redshouse1fmomtext",
            "commands": [
                {
                    "cmd": "ifFlag",
                    "flag": "starter",
                    "then": [
                        {
                            "cmd": "text",
                            "text": [
                                "MÃE: <PLAYER>!\nVocê deveria\ndescansar um\npouco.",
                            ],
                        },
                        {"cmd": "heal"},
                        {
                            "cmd": "text",
                            "text": [
                                "MÃE: Oh, que bom!\nVocê e seus\nPokémon estão\nótimos! Cuide-se\nbem!",
                            ],
                        },
                    ],
                    "else": [
                        {
                            "cmd": "text",
                            "text": [
                                "MÃE: Certo.\nTodo garoto sai\nde casa um dia.\nFoi o que disse\nna TV.",
                                "O PROF. CARVALHO,\nque mora ao lado,\nestá procurando\npor você.",
                            ],
                        }
                    ],
                }
            ],
        },
        "gen1_billshousebillpokemontext": {
            "id": "gen1_billshousebillpokemontext",
            "commands": [
                {
                    "cmd": "text",
                    "text": [
                        "BILL: Oi! Eu sou um\n"
                        "POKéMON...\n"
                        "...Não, não sou!\n"
                        "Pode me chamar\n"
                        "de BILL!\n"
                        "Sou um fã\n"
                        "fanático de\n"
                        "POKéMON! Ei!\n"
                        "Por que essa cara\n"
                        "desconfiada?",
                        "Não estou\n"
                        "brincando com\n"
                        "você, eu errei um\n"
                        "experimento e fiquei\n"
                        "misturado com um\n"
                        "POKéMON!",
                        "Então, que tal?\n"
                        "Me ajude aqui!",
                    ],
                },
                {
                    "cmd": "choice",
                    "options": [
                        {
                            "label": "SIM",
                            "commands": [
                                {
                                    "cmd": "text",
                                    "text": [
                                        "Quando eu estiver no\n"
                                        "TELEPORTER, vá ao\n"
                                        "meu PC e execute o\n"
                                        "SISTEMA DE SEPARAÇÃO\n"
                                        "DE CÉLULAS!",
                                    ],
                                },
                                {
                                    "cmd": "setFlag",
                                    "flag": "event_bill_said_use_cell_separator",
                                },
                            ],
                        },
                        {
                            "label": "NÃO",
                            "commands": [
                                {
                                    "cmd": "text",
                                    "text": [
                                        "Não!? Qual é, você\n"
                                        "tem que ajudar\n"
                                        "alguém em apuros!",
                                        "O que me diz,\n"
                                        "chefe? Por favor?\n"
                                        "Tá bom? Beleza!",
                                    ],
                                },
                                {
                                    "cmd": "text",
                                    "text": [
                                        "Quando eu estiver no\n"
                                        "TELEPORTER, vá ao\n"
                                        "meu PC e execute o\n"
                                        "SISTEMA DE SEPARAÇÃO\n"
                                        "DE CÉLULAS!",
                                    ],
                                },
                                {
                                    "cmd": "setFlag",
                                    "flag": "event_bill_said_use_cell_separator",
                                },
                            ],
                        },
                    ],
                },
            ],
        },
        "gen1_ceruleancityrockettext": {
            "id": "gen1_ceruleancityrockettext",
            "commands": [
                {
                    "cmd": "ifFlag",
                    "flag": "event_got_tm28",
                    "then": [
                        {
                            "cmd": "text",
                            "text": [
                                "O ROCKET já foi\nembora. O quintal\nestá livre!",
                            ],
                        }
                    ],
                    "else": [
                        {
                            "cmd": "ifFlag",
                            "flag": "beat:trainer_cerulean_city_30_8",
                            "then": [
                                {
                                    "cmd": "text",
                                    "text": [
                                        "OK! Vou devolver\na TM que roubei!",
                                    ],
                                },
                                {
                                    "cmd": "giveItem",
                                    "item": "tm28",
                                    "count": 1,
                                },
                                {
                                    "cmd": "setFlag",
                                    "flag": "event_got_tm28",
                                },
                                {
                                    "cmd": "text",
                                    "text": [
                                        "<PLAYER> recuperou\nTM28!",
                                        "Melhor eu dar o\nfora! Tchau!",
                                    ],
                                },
                            ],
                            "else": [
                                {
                                    "cmd": "text",
                                    "text": [
                                        "Ei! Saia daqui!\nEste quintal não\né seu! Hein? Eu?",
                                        "Sou apenas um\ninocente!\nVocê não\nacredita em mim?",
                                    ],
                                },
                                {
                                    "cmd": "battle",
                                    "trainer": "trainer_cerulean_city_30_8",
                                },
                                {
                                    "cmd": "text",
                                    "text": [
                                        "Pare! Desisto!\nVou sair\nquietinho!",
                                        "OK! Vou devolver\na TM que roubei!",
                                    ],
                                },
                                {
                                    "cmd": "giveItem",
                                    "item": "tm28",
                                    "count": 1,
                                },
                                {
                                    "cmd": "setFlag",
                                    "flag": "event_got_tm28",
                                },
                                {
                                    "cmd": "text",
                                    "text": [
                                        "<PLAYER> recuperou\nTM28!",
                                        "Melhor eu dar o\nfora! Tchau!",
                                    ],
                                },
                            ],
                        }
                    ],
                }
            ],
        },
        "gen1_gamecornerrockettext": {
            "id": "gen1_gamecornerrockettext",
            "commands": [
                {
                    "cmd": "ifFlag",
                    "flag": "beat:trainer_game_corner_9_5",
                    "then": [
                        {
                            "cmd": "text",
                            "text": [
                                "Nossa! Nosso\nesconderijo pode\nser descoberto!\nMelhor avisar o\nCHEFE!",
                            ],
                        }
                    ],
                    "else": [
                        {
                            "cmd": "text",
                            "text": [
                                "Estou vigiando\neste pôster!\nVá embora, ou\nentão...",
                            ],
                        },
                        {
                            "cmd": "battle",
                            "trainer": "trainer_game_corner_9_5",
                        },
                        {
                            "cmd": "text",
                            "text": [
                                "Droga!",
                                "Nossa! Nosso\nesconderijo pode\nser descoberto!\nMelhor avisar o\nCHEFE!",
                            ],
                        },
                    ],
                }
            ],
        },
        "gen1_oakslabrival": {
            "id": "gen1_oakslabrival",
            "commands": [
                {
                    "cmd": "ifFlag",
                    "flag": "beat:trainer_oaks_lab_4_3",
                    "then": [
                        {
                            "cmd": "text",
                            "text": [
                                "<RIVAL>: Meu POKéMON\n"
                                "parece bem mais\n"
                                "forte.",
                            ],
                        }
                    ],
                    "else": [
                        {
                            "cmd": "ifFlag",
                            "flag": "starter",
                            "then": [
                                {
                                    "cmd": "text",
                                    "text": [
                                        "<RIVAL>: Espere,\n"
                                        "<PLAYER>!\n"
                                        "Vamos ver quem\n"
                                        "é melhor!",
                                    ],
                                },
                                {
                                    "cmd": "battle",
                                    "trainer": "trainer_oaks_lab_4_3",
                                },
                                {"cmd": "heal"},
                                {
                                    "cmd": "setFlag",
                                    "flag": "event_battled_rival_in_oaks_lab",
                                },
                                {
                                    "cmd": "text",
                                    "text": [
                                        "<RIVAL>: O quê?\n"
                                        "Inacreditável!\n"
                                        "Escolhi o POKéMON\n"
                                        "errado!",
                                        "<RIVAL>: Tudo bem!\n"
                                        "Vou treinar meu\n"
                                        "POKéMON e ficar\n"
                                        "mais forte!",
                                        "<RIVAL>: Até mais,\n"
                                        "<PLAYER>! Vovô,\n"
                                        "tchau!",
                                    ],
                                },
                            ],
                            "else": [
                                {
                                    "cmd": "text",
                                    "text": [
                                        "<RIVAL>: E aí,\n"
                                        "<PLAYER>! O vovô\n"
                                        "não está aqui!",
                                    ],
                                }
                            ],
                        }
                    ],
                }
            ],
        },
        "gen1_ssanne2frival": _rival_script(
            "gen1_ssanne2frival",
            "trainer_ss_anne_2f_36_4",
            [
                "<RIVAL>: Bonjour!\n<PLAYER>!",
                "Imagine só te\nencontrar aqui!",
                "<PLAYER>, você\nfoi mesmo\nconvidado?",
                "Como está indo\nsua POKéDEX?",
                "Eu já capturei\n40 tipos,\nparceiro!",
                "Tipos diferentes\nestão por toda\nparte!",
                "Rasteje pelas\náreas de grama\nalta!",
            ],
            [
                "<RIVAL>: Ouvi dizer\nque havia um\nmestre de CORTE\nneste navio.",
                "Mas ele era só\num velhinho com\nenjoo!",
                "Mesmo assim,\nCORTE é muito\nútil!",
                "Você deveria ir\nver ele! Até mais!",
            ],
        ),
        "gen1_ceruleancityrival": _rival_script(
            "gen1_ceruleancityrival",
            "trainer_cerulean_city_20_2",
            [
                "<RIVAL>: E aí!\n<PLAYER>!",
                "Você está tendo\nmuito trabalho\naí atrás?",
                "Eu estou ótimo!\nCapturei vários\n"
                "Pokémon que são\nfortes e astutos!",
                "Vamos lá, me\nmostre quais você\npegou, <PLAYER>!",
            ],
            [
                "<RIVAL>: Ei,\nsabe de uma coisa?",
                "Fui visitar o BILL\ne ele me mostrou\n"
                "os POKéMON raros\ndele!",
                "Isso adicionou\nmuitas páginas à\nminha POKéDEX!",
                "Afinal, o BILL é\nfamoso como um\nMANÍACO dos\nPOKéMON!",
                "Ele inventou o\nSISTEMA DE\nARMAZENAMENTO\ndo PC!",
                "Já que você usa\no sistema dele,\nvá agradecer!",
                "Bom, melhor eu\nir andando!\nAté mais!",
            ],
            win_commands=[
                {"cmd": "setFlag", "flag": "event_beat_cerulean_rival"},
            ],
        ),
        "gen1_route22rival1": _rival_script(
            "gen1_route22rival1",
            "trainer_route_22_25_5_rival1",
            [
                "<RIVAL>: Ei!\n<PLAYER>!",
                "Você está indo pa-\nra a LIGA Pokémon?",
                "Esqueça! Você\nprovavelmente não\ntem nenhuma\nINSÍGNIA ainda!",
                "O guarda não vai\nte deixar passar.",
                "Falando nisso, seu\nPOKéMON já ficou\nmais forte?",
            ],
            [
                "Ouvi dizer que a\nLIGA POKéMON tem\n"
                "muitos treinadores\nfortes!",
                "Preciso descobrir\ncomo passar por\neles!",
                "Você deveria parar\nde enrolar e ir\nlogo!",
            ],
            win_commands=[
                {
                    "cmd": "setFlag",
                    "flag": "event_beat_route22_rival_1st_battle",
                },
            ],
        ),
        "gen1_route22rival2": _rival_script(
            "gen1_route22rival2",
            "trainer_route_22_25_5_rival2",
            [
                "<RIVAL>: O quê?\n<PLAYER>! Que\nsurpresa te ver\naqui!",
                "Então você está\nindo para a LIGA\nPOKéMON?",
                "Já conseguiu\ntodas as\nINSÍGNIAS? Que\nlegal!",
                "Então vou te\nensinar uma lição,\n<PLAYER>, como\n"
                "aquecimento para\na LIGA POKéMON!",
                "Vamos lá!",
            ],
            [
                "Isso me soltou!\nEstou pronto para\na LIGA POKéMON!",
                "<PLAYER>, você\nprecisa treinar\nmais!",
                "Mas quer saber?\nEstou indo embora.\nAté mais!",
            ],
            win_commands=[
                {
                    "cmd": "setFlag",
                    "flag": "event_beat_route22_rival_2nd_battle",
                },
            ],
        ),
        "gen1_pokemontower2frival": _rival_script(
            "gen1_pokemontower2frival",
            "trainer_pokemon_tower_2f_14_5",
            [
                "<RIVAL>: Ei,\n<PLAYER>! O que\nte traz aqui?\n"
                "Seus Pokémon não\nparecem mortos!",
                "Mas eu posso fazer\neles desmaiarem!\nVamos nessa, cara!",
            ],
            [
                "Como está indo\nsua POKéDEX,\nparceiro?",
                "Acabei de capturar\num CUBONE!",
                "Ainda não achei o\nMAROWAK adulto!",
                "Duvido que ainda\nhaja algum! Bom,\nmelhor eu ir indo!\n"
                "Tenho muito que\nfazer, parceiro!",
                "Até mais!",
            ],
            win_commands=[
                {"cmd": "setFlag", "flag": "event_beat_pokemon_tower_rival"},
            ],
        ),
        "gen1_silphco7frival": _rival_script(
            "gen1_silphco7frival",
            "trainer_silph_co_7f_3_7",
            [
                "<RIVAL>: Por que\ndemorou, <PLAYER>?",
                "<RIVAL>: Hahaha!\nPensei que você\napareceria se eu\nesperasse aqui!",
                "Acho que a EQUIPE\nROCKET te atrasou!\n"
                "Não que eu me\nimporte!",
                "Te vi em SAFFRON,\nentão resolvi ver\nse você ficou\nmais forte!",
            ],
            [
                "Bom, <PLAYER>!",
                "Estou indo para\ncima e adiante!",
                "Olhando minha\nPOKéDEX, começo a\n"
                "ver o que é forte\ne como evoluem!",
                "Vou para a LIGA\nPOKéMON derrubar\na ELITE DOS QUATRO!",
                "Vou me tornar o\ntreinador mais\npoderoso do mundo!",
                "<PLAYER>, boa sorte\npara você! Não se\npreocupe! Até mais!",
            ],
            win_commands=[
                {"cmd": "setFlag", "flag": "event_beat_silph_co_rival"},
            ],
        ),
        "gen1_championsroomrival": _rival_script(
            "gen1_championsroomrival",
            "trainer_champions_room_4_2",
            [
                "<RIVAL>: Ei!",
                "Eu estava ansioso\npara ver você,\n<PLAYER>!",
                "Meu rival deve ser\nforte para me\nmanter afiado!",
                "Enquanto eu traba-\nlhava completando\na Pokédex,\n"
                "eu vasculhei por\ntoda parte atrás\ndos Pokémon mais\npoderosos!",
                "E além disso, eu\nreuni uma equipe\n"
                "que pode derrotar\nqualquer tipo de\nPokémon!",
                "E agora!",
                "Eu sou o campeão\nda LIGA Pokémon!",
                "<PLAYER>!\nSabe o que isso\nsignifica?",
                "Eu vou te dizer!",
                "Eu sou o treinador\nmais poderoso do\nmundo inteiro!",
            ],
            [
                "<RIVAL>: Por quê?\nPor que eu perdi?",
                "Eu nunca cometi\nnenhum erro ao\ncriar meus\nPOKéMON...",
                "Droga! Você é o\nnovo campeão da\nLIGA POKéMON!",
                "Embora eu não\ngoste de admitir.",
            ],
            after_on_win=False,
            win_commands=[
                {"cmd": "setFlag", "flag": "event_beat_champion_rival"},
            ],
        ),
        "gen1_route24cooltrainerm1text": {
            "id": "gen1_route24cooltrainerm1text",
            "commands": [
                {
                    "cmd": "ifFlag",
                    "flag": "event_got_nugget",
                    "then": [
                        {
                            "cmd": "text",
                            "text": [
                                "Com a sua\n"
                                "habilidade, você\n"
                                "poderia se tornar\n"
                                "um grande líder\n"
                                "da EQUIPE ROCKET!",
                            ],
                        }
                    ],
                    "else": [
                        {
                            "cmd": "text",
                            "text": [
                                "Parabéns!\n"
                                "Você venceu nossos\n"
                                "5 treinadores do\n"
                                "concurso!",
                                "Você acaba de\n"
                                "ganhar um prêmio\n"
                                "fabuloso!",
                            ],
                        },
                        {
                            "cmd": "giveItem",
                            "item": "nugget",
                            "count": 1,
                        },
                        {
                            "cmd": "setFlag",
                            "flag": "event_got_nugget",
                        },
                        {
                            "cmd": "text",
                            "text": [
                                "<PLAYER> recebeu\n"
                                "uma PEPITA!",
                                "Ah, por falar\n"
                                "nisso, você\n"
                                "gostaria de\n"
                                "entrar para a\n"
                                "EQUIPE ROCKET?",
                                "Somos um grupo\n"
                                "dedicado ao mal,\n"
                                "usando POKéMON!",
                                "Quer entrar?",
                                "Tem certeza?",
                                "Vamos, junte-se\n"
                                "a nós!",
                                "Estou dizendo\n"
                                "para você\n"
                                "entrar!",
                                "Tá bom, então\n"
                                "preciso te\n"
                                "convencer na\n"
                                "marra!",
                            ],
                        },
                        {
                            "cmd": "battle",
                            "trainer": "trainer_route_24_11_15",
                        },
                        {
                            "cmd": "text",
                            "text": [
                                "Com a sua\n"
                                "habilidade, você\n"
                                "poderia se tornar\n"
                                "um grande líder\n"
                                "da EQUIPE ROCKET!",
                            ],
                        },
                    ],
                }
            ],
        },
        "gen1_silphco4fsilphworkermtext": _silph_worker_script(
            "gen1_silphco4fsilphworkermtext",
            ["Sshiuu! Não vê que\nestou escondido?"],
            ["Hã? A EQUIPE\nROCKET foi embora?"],
        ),
        "gen1_silphco5fsilphworkermtext": _silph_worker_script(
            "gen1_silphco5fsilphworkermtext",
            [
                "A EQUIPE ROCKET\n"
                "está alvoroçada\n"
                "por causa de um\n"
                "intruso. É você,\n"
                "não é?",
            ],
            [
                "A EQUIPE ROCKET\n"
                "foi embora! Você é\n"
                "nosso herói!\n"
                "Obrigado!",
            ],
        ),
        "gen1_silphco6fsilphworkerm1text": _silph_worker_script(
            "gen1_silphco6fsilphworkerm1text",
            [
                "Os ROCKETs vieram\n"
                "e tomaram conta\n"
                "do prédio todo!",
            ],
            ["Bom, melhor\nvoltar ao\ntrabalho!"],
        ),
        "gen1_silphco6fsilphworkerm2text": _silph_worker_script(
            "gen1_silphco6fsilphworkerm2text",
            [
                "Oh querida, queri-\n"
                "da. Me ajude por\n"
                "favor!",
            ],
            ["Ficamos noivos!\nHeheh!"],
        ),
        "gen1_silphco6fsilphworkerf1text": _silph_worker_script(
            "gen1_silphco6fsilphworkerf1text",
            ["Olha pra ele! Mas\nque covarde!"],
            [
                "Sinto tanta pena\n"
                "dele que vou ter\n"
                "que me casar\n"
                "com ele!",
            ],
        ),
        "gen1_silphco6fsilphworkerf2text": _silph_worker_script(
            "gen1_silphco6fsilphworkerf2text",
            [
                "A EQUIPE ROCKET\n"
                "está tentando do-\n"
                "minar o mundo\n"
                "usando Pokémon!",
            ],
            ["A EQUIPE ROCKET\nfugiu por sua\ncausa!"],
        ),
        "gen1_silphco6fsilphworkerm3text": _silph_worker_script(
            "gen1_silphco6fsilphworkerm3text",
            [
                "Eles devem ter\n"
                "visado a SILFO\n"
                "devido aos nossos\n"
                "produtos Pokémon.",
            ],
            [
                "Venha trabalhar\n"
                "na SILFO quando\n"
                "for mais velho!",
            ],
        ),
        "gen1_silphco9fnursetext": {
            "id": "gen1_silphco9fnursetext",
            "commands": [
                {
                    "cmd": "ifFlag",
                    "flag": "beat:trainer_silph_co_11f_6_9",
                    "then": [
                        {
                            "cmd": "text",
                            "text": ["Muito obrigada\nmesmo!"],
                        }
                    ],
                    "else": [
                        {
                            "cmd": "text",
                            "text": [
                                "Você parece estar\n"
                                "cansado! Deveria\n"
                                "tirar um cochilo\n"
                                "rápido!",
                            ],
                        },
                        {"cmd": "heal"},
                        {
                            "cmd": "text",
                            "text": ["Não desista!"],
                        },
                    ],
                }
            ],
        },
        "gen1_gamecornerposter": {
            "id": "gen1_gamecornerposter",
            "commands": [
                {
                    "cmd": "ifFlag",
                    "flag": "event_found_rocket_hideout",
                    "then": [
                        {
                            "cmd": "text",
                            "text": [
                                "Há uma passagem\nsecreta atrás do\npôster!",
                            ],
                        }
                    ],
                    "else": [
                        {
                            "cmd": "text",
                            "text": [
                                "Ei!\nUm botão atrás do\npôster!?",
                                "Vamos apertar!",
                            ],
                        },
                        {"cmd": "playSfx", "asset": "sfx_switch"},
                        {
                            "cmd": "setFlag",
                            "flag": "event_found_rocket_hideout",
                        },
                    ],
                }
            ],
        },
        "gen1_pokemontower7fmrfujitext": {
            "id": "gen1_pokemontower7fmrfujitext",
            "commands": [
                {
                    "cmd": "text",
                    "text": [
                        "SR.FUJI: Hã? Você\nveio me salvar?",
                        "Obrigado. Mas, eu\nvim aqui por \nvontade própria.",
                        "Vim para tentar\nacalmar a alma da\nmãe dos CUBONEs.",
                        "Acho que o espíri-\nto da MAROWAK já\npartiu para o\nalém-vida.",
                        "Devo te agradecer\npor sua bondosa\npreocupação!",
                        "Venha comigo até\nminha casa, fica\nbem no centro do\nVILAREJO LAVANDA\nna CASA Pokémon.",
                    ],
                },
                {
                    "cmd": "setFlag",
                    "flag": "event_rescued_mr_fuji",
                },
                {
                    "cmd": "setFlag",
                    "flag": "event_rescued_mr_fuji_2",
                },
                {
                    "cmd": "warp",
                    "map": "mr_fujis_house",
                    "x": 3,
                    "y": 7,
                    "dir": "up",
                },
            ],
        },
    }


def item_names_pt() -> dict[str, str]:
    path = Path("assets/data/gen1/items_pt.json")
    raw = json.loads(path.read_text(encoding="utf-8")).get("items", {})
    if not isinstance(raw, dict):
        return {}
    return {
        key: str(value.get("name", key))
        for key, value in raw.items()
        if isinstance(value, dict)
    }


def localized_item_name(item: str, names: dict[str, str]) -> str:
    if re.fullmatch(r"tm\d{2}", item):
        return "MT" + item[2:]
    if re.fullmatch(r"hm\d{2}", item):
        return "MO" + item[2:]
    return names.get(item.upper(), item.upper())


def _fill_receipt_page(page: str, name: str) -> str:
    if "<PLAYER>" not in page or not re.search(r"\b(?:recebeu|ganhou)\b", page):
        return page
    if re.search(r"\n(?:a |o |uma |um )\n!\Z", page):
        return re.sub(r"\n!\Z", f"{name}!", page)
    if re.search(r"\n\n!\Z", page):
        return page[:-3].rstrip() + f"\na {name}!"
    return page


def fill_item_receipts(commands: list[dict], names: dict[str, str]) -> None:
    last_item: str | None = None
    for command in commands:
        kind = command.get("cmd")
        if kind == "giveItem":
            item = command.get("item")
            last_item = item if isinstance(item, str) else None
        elif kind == "text" and last_item:
            pages = command.get("text")
            if isinstance(pages, list):
                name = localized_item_name(last_item, names)
                command["text"] = [
                    _fill_receipt_page(page, name)
                    if isinstance(page, str)
                    else page
                    for page in pages
                ]
        for key in ("then", "else"):
            branch = command.get(key)
            if isinstance(branch, list):
                fill_item_receipts(branch, names)
        if kind == "choice":
            for option in command.get("options", []):
                branch = option.get("commands")
                if isinstance(branch, list):
                    fill_item_receipts(branch, names)


def build(
    pokered: Path, ptbr: Path | None
) -> tuple[dict[str, bytes], dict[str, dict]]:
    labels = parse_text_label_map(pokered)
    resolver = TextResolver(pokered, ptbr, labels)
    hooked = hooked_text_ids(pokered)
    item_names = item_names_pt()
    _, hms, tms, _ = parse_item_constants(pokered)
    tm_by_move = {
        move: f"tm{n:02d}" for n, (move, _) in enumerate(tms, start=1)
    }
    hm_by_move = {
        move: f"hm{n:02d}" for n, (move, _) in enumerate(hms, start=1)
    }

    def runtime_item(key: str) -> str:
        if key.startswith("TM_"):
            return tm_by_move.get(key[3:], key.lower())
        if key.startswith("HM_"):
            return hm_by_move.get(key[3:], key.lower())
        return key.lower()

    scripts: dict[str, dict] = {}
    bindings: dict[str, str] = {}
    for path in sorted((pokered / "scripts").glob("*.asm")):
        _, by_id = read_blocks(path)
        for text_id, label in sorted(labels.items()):
            if text_id not in hooked or label not in by_id:
                continue
            block = by_id[label]
            if block.kind not in ("code", "alias"):
                continue
            scope = label
            try:
                nodes = reachable(label, by_id, scope)
                if has_cycle(nodes, by_id, scope):
                    continue
                ops = [op for node in nodes for op in block_ops(node, by_id)]
                if not any(op[0] in ("setFlag", "clearFlag", "giveItem", "takeItem")
                           for op in ops):
                    continue
                commands = Compiler(
                    by_id, scope, nodes, resolver, runtime_item
                ).compile(label, EXIT)
                fill_item_receipts(commands, item_names)
            except Unsupported:
                continue
            if not commands or not has_effect(commands):
                continue
            script_id = f"gen1_{slug(label)}"
            scripts[script_id] = {
                "id": script_id,
                "commands": commands,
            }
            bindings[text_id] = script_id

    special = special_scripts(pokered, labels, resolver, runtime_item)
    for script_id, entry in special.items():
        scripts[script_id] = {
            "id": entry["id"],
            "commands": entry["commands"],
        }
        for text_id in entry["text_ids"]:
            bindings[text_id] = script_id

    scripts.update(campaign_scripts())
    bindings.update(CAMPAIGN_BINDINGS)

    rendered: dict[str, bytes] = {}
    index = sorted(scripts)
    rendered["index.json"] = (
        json.dumps(index, ensure_ascii=False, indent=1) + "\n"
    ).encode("utf-8")
    for script_id in index:
        rendered[f"{script_id}.json"] = (
            json.dumps(scripts[script_id], ensure_ascii=False, indent=1) + "\n"
        ).encode("utf-8")

    bindings_doc = {
        "meta": {**META, "count": len(bindings)},
        "bindings": dict(sorted(bindings.items())),
    }
    extra = {
        str(OUT_BINDINGS): (
            json.dumps(bindings_doc, ensure_ascii=False, indent=1) + "\n"
        ).encode("utf-8"),
    }
    return rendered, extra


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--pokered", type=Path, required=True)
    parser.add_argument("--ptbr", type=Path)
    parser.add_argument("--out", type=Path, default=OUT_DIR)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()

    if not (args.pokered / "scripts").is_dir():
        print(f"pokered inválido: {args.pokered}", file=sys.stderr)
        return 2
    if args.ptbr is not None and not (args.ptbr / "text").is_dir():
        print(f"tradução pt-BR inválida: {args.ptbr}", file=sys.stderr)
        return 2

    rendered, extra = build(args.pokered, args.ptbr)

    if args.check:
        failures = []
        for name, data in rendered.items():
            path = args.out / name
            if not path.exists():
                failures.append(f"faltando: {path}")
            elif path.read_bytes() != data:
                failures.append(f"desatualizado: {path}")
        for name, data in extra.items():
            path = Path(name)
            if not path.exists():
                failures.append(f"faltando: {path}")
            elif path.read_bytes() != data:
                failures.append(f"desatualizado: {path}")
        if failures:
            for failure in failures:
                print(failure, file=sys.stderr)
            print("Paridade dos scripts: FALHOU", file=sys.stderr)
            return 1
        print(f"Paridade dos scripts: OK ({len(rendered)} arquivos)")
        return 0

    args.out.mkdir(parents=True, exist_ok=True)
    for name, data in rendered.items():
        (args.out / name).write_bytes(data)
    for name, data in extra.items():
        path = Path(name)
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
    print(f"escritos: {len(rendered)} arquivos em {args.out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
