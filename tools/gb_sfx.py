"""Sintese dos SFX do Pokemon Red a partir dos scripts do pokered.

Reutiliza o parser/renderizador do APU em ``gb_music`` para tocar os scripts
``audio/sfx/*.asm`` referenciados pelos cabecalhos ``sfxheaders*.asm``.
"""

from __future__ import annotations

import re
from pathlib import Path

import gb_music

_HEADER_RE = re.compile(r"^(SFX_[A-Za-z0-9_]+)::\s*$")
_CHANNEL_RE = re.compile(r"^\s*channel\s+(\d+)\s*,\s*([A-Za-z0-9_.]+)")
_LABEL_RE = re.compile(r"^([A-Za-z][A-Za-z0-9_]*):+\s*$")
_KINDS = {3: "wave", 5: "pulse", 6: "pulse", 7: "wave", 8: "noise"}


class SfxLibrary:
    def __init__(self, pokered: str | Path, frame_limit: int | None = None) -> None:
        self.root = Path(pokered)
        self.frame_limit = (
            frame_limit if frame_limit is not None else gb_music.FRAME_RATE * 8
        )
        self.headers = self._load_headers()
        self.files = self._load_label_files()
        self.instruments = gb_music._NoiseInstruments(self.root)
        self._commands: dict[Path, gb_music._Commands] = {}

    def _load_headers(self) -> dict[str, list[tuple[int, str]]]:
        headers: dict[str, list[tuple[int, str]]] = {}
        for path in sorted((self.root / "audio" / "headers").glob("sfxheaders*.asm")):
            current: str | None = None
            for line in path.read_text(encoding="utf-8").splitlines():
                line = line.split(";", 1)[0].rstrip()
                label = _HEADER_RE.match(line)
                if label:
                    current = label.group(1)
                    headers[current] = []
                    continue
                channel = _CHANNEL_RE.match(line)
                if channel and current is not None:
                    headers[current].append(
                        (int(channel.group(1)), channel.group(2))
                    )
        return headers

    def _load_label_files(self) -> dict[str, Path]:
        result: dict[str, Path] = {}
        for path in sorted((self.root / "audio" / "sfx").glob("*.asm")):
            for line in path.read_text(encoding="utf-8").splitlines():
                line = line.split(";", 1)[0].rstrip()
                label = _LABEL_RE.match(line)
                if label:
                    result.setdefault(label.group(1), path)
        return result

    def _commands_for(self, path: Path) -> gb_music._Commands:
        if path not in self._commands:
            self._commands[path] = gb_music._parse_file(
                path.read_text(encoding="utf-8")
            )
        return self._commands[path]

    def render(self, name: str) -> tuple[list[float], int]:
        if name not in self.headers:
            raise KeyError(f"SFX desconhecido no pokered: {name}")
        channels: list[gb_music.MusicChannel] = []
        for channel_number, label in self.headers[name]:
            kind = _KINDS.get(channel_number)
            if kind is None:
                raise ValueError(f"canal SFX invalido: {channel_number}")
            path = self.files.get(label)
            if path is None:
                raise KeyError(f"script nao encontrado para {label}")
            commands = self._commands_for(path)
            channel = gb_music._build_channel(
                commands,
                label,
                kind,
                self.instruments,
                self.frame_limit,
            )
            if not channel.notes:
                raise ValueError(f"canal sem notas: {label}")
            channels.append(channel)
        total = max(channel.total_frames for channel in channels)
        if total <= 0:
            raise ValueError(f"SFX vazio: {name}")
        return gb_music.render_channels(channels, total), total
