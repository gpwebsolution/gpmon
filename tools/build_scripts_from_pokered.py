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
                    "\n".join(decode_ptbr_text(line) for line in page)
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
    "TEXT_CINNABARLABFOSSILROOM_SCIENTIST1":
        "gen1_cinnabarlabfossilroomscientist1text",
    "TEXT_FIGHTINGDOJO_HITMONCHAN_POKE_BALL":
        "gen1_fightingdojo_hitmonchan_pokeballtext",
    "TEXT_FIGHTINGDOJO_HITMONLEE_POKE_BALL":
        "gen1_fightingdojo_hitmonlee_pokeballtext",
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


def campaign_scripts() -> dict[str, dict]:
    """Eventos de progressão que o tradutor conservador não cobre.

    São rotinas com escolha dinâmica/loja ou texto próprio já localizado. O
    foco inicial é o Pacote do Carvalho: o balcão de Viridian entrega o item
    uma vez e só abre a loja depois que o professor registra a Pokédex.
    """
    return {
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
        "gen1_mtmoonb2f_dome_fossil": {
            "id": "gen1_mtmoonb2f_dome_fossil",
            "commands": [
                {
                    "cmd": "ifFlag",
                    "flag": "event_got_fossil",
                    "then": [
                        {
                            "cmd": "text",
                            "text": [
                                "Você já escolheu\num fóssil!",
                            ],
                        }
                    ],
                    "else": [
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
                                            "flag": "event_got_fossil",
                                        },
                                        {
                                            "cmd": "text",
                                            "text": [
                                                "<PLAYER> recebeu o\nFÓSSIL CUPULAR!",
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
                                                "Tudo bem, ele\nvai ficar aqui!",
                                            ],
                                        }
                                    ],
                                },
                            ],
                        },
                    ],
                }
            ],
        },
        "gen1_mtmoonb2f_helix_fossil": {
            "id": "gen1_mtmoonb2f_helix_fossil",
            "commands": [
                {
                    "cmd": "ifFlag",
                    "flag": "event_got_fossil",
                    "then": [
                        {
                            "cmd": "text",
                            "text": [
                                "Você já escolheu\num fóssil!",
                            ],
                        }
                    ],
                    "else": [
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
                                            "flag": "event_got_fossil",
                                        },
                                        {
                                            "cmd": "text",
                                            "text": [
                                                "<PLAYER> recebeu o\nFÓSSIL ESPIRAL!",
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
                                                "Tudo bem, ele\nvai ficar aqui!",
                                            ],
                                        }
                                    ],
                                },
                            ],
                        },
                    ],
                }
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
                                "Você já escolheu\num Pokémon de luta!"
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
                                "Você já escolheu\num Pokémon de luta!"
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
        "gen1_silphco7fsilphworker_m1text": {
            "id": "gen1_silphco7fsilphworker_m1text",
            "commands": [
                {
                    "cmd": "ifFlag",
                    "flag": "event_got_lapras",
                    "then": [
                        {
                            "cmd": "text",
                            "text": [
                                "Obrigado por me\nsalvar da EQUIPE\nROCKET!",
                                "Cuide bem do\nLAPRAS!"
                            ]
                        }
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
                                    "x": 20,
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
                                    "x": 20,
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
                                    "x": 20,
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
                                    "x": 20,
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
                                    "x": 20,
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
    }


def build(
    pokered: Path, ptbr: Path | None
) -> tuple[dict[str, bytes], dict[str, dict]]:
    labels = parse_text_label_map(pokered)
    resolver = TextResolver(pokered, ptbr, labels)
    hooked = hooked_text_ids(pokered)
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
