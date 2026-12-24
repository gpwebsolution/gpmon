"""Sintese das quatro vozes do APU do Game Boy para os gritos do Pokemon Red.

O objetivo e reproduzir fielmente os parametros dos scripts de audio de
``pokered`` (``audio/sfx/cry*_1.asm``) sem usar arquivos de audio de terceiros.

Referencias:
- ``audio/engine_1.asm`` (interpretador de SFX e envelope de volume);
- ``macros/scripts/audio.asm`` (codificacao das notas);
- Pan Docs (frequencia do pulso e ruido do DMG).
"""

from __future__ import annotations

import array
import math
import re
import shutil
import subprocess
import wave
from dataclasses import dataclass, field
from pathlib import Path

SAMPLE_RATE = 16000
FRAME_RATE = 60.0

# Relogio do LFSR de ruido do DMG (524288 / r / 2^(s+1)).
_NOISE_CLOCK = 524288.0


def asm_int(token: str) -> int:
    """Converte um literal da sintaxe RGBDS (``$1f``, ``10``, ``-3``)."""

    token = token.strip().rstrip(",")
    if token.startswith("$"):
        return int(token[1:], 16)
    return int(token, 0)


def cry_tempo(modifier: int) -> int:
    """Reproduz ``wSfxTempo = $0100 + modifier`` (com carry de 8 bits)."""

    value = (modifier + 0x80) & 0xFFFF
    low = value & 0xFF
    carry = 1 if value > 0xFF else 0
    return (carry << 8) | low


def _rotate_left(byte: int) -> int:
    return ((byte << 1) | (byte >> 7)) & 0xFF


@dataclass
class Note:
    start: int
    frames: int
    volume: int
    frequency: int
    noise: bool


@dataclass
class DutyChange:
    frame: int
    fixed: int | None = None
    pattern: int | None = None


@dataclass
class Channel:
    name: str
    notes: list[Note] = field(default_factory=list)
    duties: list[DutyChange] = field(default_factory=list)

    @property
    def total_frames(self) -> int:
        if not self.notes:
            return 0
        last = max(self.notes, key=lambda n: n.start + n.frames)
        return last.start + last.frames

    def duty_schedule(self) -> list[int]:
        """Resolve o duty cycle de cada frame, incluindo rotacao de padrao."""

        total = self.total_frames
        if total == 0:
            return []
        changes: dict[int, DutyChange] = {}
        for change in self.duties:
            changes[change.frame] = change
        starts = {note.start for note in self.notes}

        fixed = 0
        pattern: int | None = None
        result: list[int] = []
        for frame in range(total):
            change = changes.get(frame)
            if change is not None:
                if change.pattern is not None:
                    pattern = change.pattern
                    fixed = (pattern >> 6) & 0x03
                else:
                    pattern = None
                    fixed = change.fixed or 0
            result.append(fixed & 0x03)
            # O engine nao rotaciona o duty no frame em que uma nota comeca.
            if pattern is not None and frame + 1 not in starts:
                pattern = _rotate_left(pattern)
                fixed = (pattern >> 6) & 0x03
        return result


_LABEL_RE = re.compile(r"^([A-Za-z_][A-Za-z0-9_]*):\s*$")
_COMMAND_RE = re.compile(r"^\s*([a-z_]+)\s*(.*?)\s*$")


def _split_args(raw: str) -> list[str]:
    return [part.strip() for part in raw.split(",") if part.strip()]


def _parse_blocks(text: str) -> dict[str, list[tuple[str, list[str]]]]:
    blocks: dict[str, list[tuple[str, list[str]]]] = {}
    current: list[tuple[str, list[str]]] | None = None
    for line in text.splitlines():
        line = line.split(";", 1)[0].rstrip()
        if not line.strip():
            continue
        label = _LABEL_RE.match(line)
        if label:
            name = label.group(1)
            current = []
            blocks[name] = current
            continue
        command = _COMMAND_RE.match(line)
        if command and current is not None:
            current.append((command.group(1), _split_args(command.group(2))))
    return blocks


def _build_channel(label: str, commands: list[tuple[str, list[str]]],
                   pitch: int, tempo: int) -> Channel:
    channel = Channel(name=label)
    frame = 0
    fraction = 0
    loop_counters: dict[str, int] = {}
    labels = {label: 0}
    ip = 0
    while ip < len(commands):
        op, args = commands[ip]
        if op in ("square_note", "noise_note"):
            length = asm_int(args[0])
            volume = asm_int(args[1])
            fade = asm_int(args[2])
            frequency = asm_int(args[3])
            is_noise = op == "noise_note"
            # Duracao em frames de 60 Hz; a fracao acumula entre notas como
            # em ``wChannelNoteDelayCountersFractionalPart``.
            note_tempo = 0x0100 if is_noise else tempo
            total = fraction + (length + 1) * note_tempo
            frames = max(1, total >> 8)
            fraction = total & 0xFF
            if is_noise:
                frequency = (frequency + pitch) & 0xFF
            else:
                frequency = (frequency + pitch) & 0x07FF
            fade_byte = (0x08 | (-fade)) if fade < 0 else fade
            volume_byte = ((volume & 0x0F) << 4) | (fade_byte & 0x0F)
            channel.notes.append(
                Note(frame, frames, volume_byte, frequency, is_noise)
            )
            frame += frames
            ip += 1
        elif op == "duty_cycle":
            channel.duties.append(DutyChange(frame, fixed=asm_int(args[0])))
            ip += 1
        elif op == "duty_cycle_pattern":
            values = [asm_int(value) for value in args[:4]]
            while len(values) < 4:
                values.append(0)
            packed = (
                ((values[0] & 3) << 6)
                | ((values[1] & 3) << 4)
                | ((values[2] & 3) << 2)
                | (values[3] & 3)
            )
            channel.duties.append(DutyChange(frame, pattern=packed))
            ip += 1
        elif op == "sound_loop":
            count = asm_int(args[0])
            target = args[1]
            current = loop_counters.get(target, 1)
            if current != count and target in labels:
                loop_counters[target] = current + 1
                ip = labels[target]
            else:
                loop_counters.pop(target, None)
                ip += 1
        elif op == "sound_ret":
            break
        else:
            ip += 1
    return channel


def parse_cry(text: str, pitch: int = 0, tempo: int = 0) -> list[Channel]:
    """Interpreta um arquivo de SFX de grito e devolve os canais ativos.

    ``tempo`` e o modificador de tempo (terceiro byte de ``mon_cry``), nao o
    valor final de ``wSfxTempo``.
    """

    blocks = _parse_blocks(text)
    tempo_value = cry_tempo(tempo)
    channels: list[Channel] = []
    for label, commands in blocks.items():
        upper = label.upper()
        if "_CH5" in upper or "_CH6" in upper or "_CH8" in upper:
            channels.append(_build_channel(label, commands, pitch, tempo_value))
    return channels


def _envelope_gain(volume_byte: int, seconds: float) -> float:
    initial = (volume_byte >> 4) & 0x0F
    direction = (volume_byte >> 3) & 0x01
    period = volume_byte & 0x07
    if period == 0:
        return initial / 15.0
    steps = int(seconds / (period / 64.0))
    if direction:
        level = min(15, initial + steps)
    else:
        level = max(0, initial - steps)
    return level / 15.0


def _duty_fraction(duty: int) -> float:
    return (0.125, 0.25, 0.5, 0.75)[duty & 0x03]


class _Noise:
    """Gerador de ruido LFSR com clock controlado pelos parametros do DMG."""

    def __init__(self) -> None:
        self.reset()

    def reset(self) -> None:
        self._lfsr = 0x7FFF
        self._phase = 0.0

    def sample(self, poly: int) -> float:
        shift = (poly >> 4) & 0x0F
        divisor_code = poly & 0x07
        divisor = 0.5 if divisor_code == 0 else float(divisor_code)
        width7 = bool((poly >> 3) & 0x01)
        clock = _NOISE_CLOCK / (divisor * (2 ** (shift + 1)))
        self._phase += clock / SAMPLE_RATE
        while self._phase >= 1.0:
            self._phase -= 1.0
            feedback = (self._lfsr ^ (self._lfsr >> 1)) & 1
            self._lfsr = (self._lfsr >> 1) | (feedback << 14)
            if width7:
                self._lfsr = (self._lfsr & ~(1 << 6)) | (feedback << 6)
        # A saida do canal 4 e o inverso do bit 0 do LFSR.
        return -1.0 if (self._lfsr & 1) else 1.0


def render_channels(channels: list[Channel]) -> list[float]:
    """Mistura os canais em uma lista de amostras normalizadas."""

    if not channels:
        return []
    total_frames = max(channel.total_frames for channel in channels)
    if total_frames <= 0:
        return []
    duration = total_frames / FRAME_RATE
    count = int(math.ceil(duration * SAMPLE_RATE))
    schedules = {id(channel): channel.duty_schedule() for channel in channels}
    phases = {id(channel): 0.0 for channel in channels}
    noise = {id(channel): _Noise() for channel in channels}
    note_index = {id(channel): 0 for channel in channels}
    last_start = {id(channel): None for channel in channels}
    samples = [0.0] * count

    for index in range(count):
        t = index / SAMPLE_RATE
        frame = min(total_frames - 1, int(t * FRAME_RATE))
        mix = 0.0
        for channel in channels:
            key = id(channel)
            notes = channel.notes
            note_cursor = note_index[key]
            while (note_cursor < len(notes)
                   and notes[note_cursor].start + notes[note_cursor].frames
                   <= frame):
                note_cursor += 1
            note_index[key] = note_cursor
            if note_cursor >= len(notes):
                continue
            note = notes[note_cursor]
            if frame < note.start:
                continue
            if last_start[key] != note.start:
                # Cada nota rearma o canal (trigger): fase e LFSR reiniciam.
                last_start[key] = note.start
                phases[key] = 0.0
                noise[key].reset()
            note_time = t - note.start / FRAME_RATE
            envelope = _envelope_gain(note.volume, note_time)
            if note.noise:
                value = noise[key].sample(note.frequency)
            else:
                frequency = 131072.0 / (2048.0 - min(note.frequency, 0x07FF))
                phase = (phases[key] + frequency / SAMPLE_RATE) % 1.0
                phases[key] = phase
                duty = _duty_fraction(schedules[key][frame])
                value = 1.0 if phase < duty else -1.0
                value -= 2.0 * duty - 1.0
            mix += value * envelope
        samples[index] = mix

    peak = max((abs(value) for value in samples), default=0.0)
    if peak > 0:
        # Deixa headroom para o overshoot do Vorbis em ondas quadradas.
        samples = [value / peak * 0.6 for value in samples]
    _fade(samples)
    return samples


def _fade(samples: list[float], fade_ms: float = 8.0) -> None:
    if not samples:
        return
    fade = min(len(samples), int(SAMPLE_RATE * fade_ms / 1000.0))
    for index in range(fade):
        gain = index / fade
        samples[index] *= gain
        samples[-1 - index] *= gain


def write_wav(path: Path, samples: list[float]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(SAMPLE_RATE)
        frames = bytearray()
        for sample in samples:
            value = max(-32768, min(32767, int(round(sample * 32767.0))))
            frames += int(value).to_bytes(2, "little", signed=True)
        handle.writeframes(frames)


def decoded_peak(path: Path) -> float:
    """Pico absoluto do OGG depois de decodificado (em escala flutuante)."""

    result = subprocess.run(
        [
            "ffmpeg", "-hide_banner", "-loglevel", "error",
            "-i", str(path), "-f", "f32le", "-acodec", "pcm_f32le", "-",
        ],
        capture_output=True,
        check=True,
    )
    samples = array.array("f")
    samples.frombytes(result.stdout)
    if not samples:
        return 0.0
    return max(max(samples), -min(samples))


def encode_ogg(
    wav: Path,
    ogg: Path,
    *,
    sample_rate: int | None = None,
    quality: str | int = "0",
    max_peak: float = 0.9,
    attempts: int = 4,
) -> int:
    """Codifica WAV em OGG/Vorbis sem deixar o overshoot do codec clipar.

    O Vorbis pode reconstruir ondas quadradas muito acima do pico do PCM,
    estourando 0 dBFS mesmo com headroom na entrada. Reencodamos com ganho
    reduzido ate o pico decodificado ficar dentro de ``max_peak``.
    """

    if not shutil.which("ffmpeg"):
        raise RuntimeError("ffmpeg e obrigatorio para gerar OGG/Vorbis")
    ogg.parent.mkdir(parents=True, exist_ok=True)
    gain = 1.0
    for _ in range(attempts):
        args = [
            "ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
            "-i", str(wav),
        ]
        if gain < 1.0:
            args += ["-af", f"volume={gain:.8f}"]
        if sample_rate is not None:
            args += ["-ar", str(sample_rate)]
        args += [
            "-ac", "1", "-c:a", "libvorbis", "-q:a", str(quality), str(ogg),
        ]
        subprocess.run(args, check=True)
        peak = decoded_peak(ogg)
        if peak <= max_peak:
            return ogg.stat().st_size
        gain *= (max_peak / peak) * 0.98
    raise RuntimeError(
        f"{ogg.name}: pico {peak:.3f} ainda acima de {max_peak:.2f} "
        f"apos {attempts} tentativas"
    )


def render_cry(text: str, pitch: int, tempo: int) -> list[float]:
    channels = parse_cry(text, pitch, tempo)
    return render_channels(channels)
