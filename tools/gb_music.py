"""Sintese das musicas do Pokemon Red a partir dos scripts do pokered.

Le ``audio/music/*.asm`` e reproduz as quatro vozes do APU do DMG:

- canais 1 e 2: pulso (duty cycle fixo ou rotativo);
- canal 3: onda (32 amostras de 4 bits);
- canal 4: ruido LFSR, inclusive os instrumentos de bateria.

O objetivo e fidelidade aos parametros do Red, sem samples de terceiros.
Tempo, notas, loops, chamadas, vibrato e envelope seguem
``audio/engine_1.asm``; a tabela de frequencias vem de ``audio/notes.asm``.
"""

from __future__ import annotations

import math
import re
from dataclasses import dataclass, field
from pathlib import Path

import gb_sound

FRAME_RATE = gb_sound.FRAME_RATE
SAMPLE_RATE = gb_sound.SAMPLE_RATE

# Audio1_Pitches (audio/notes.asm): base de oitava 1.
PITCHES = (
    0xF82C, 0xF89D, 0xF907, 0xF96B, 0xF9CA, 0xFA23,
    0xFA77, 0xFAC7, 0xFB12, 0xFB58, 0xFB9B, 0xFBDA,
)

NOTE_NAMES = {
    "C_": 0, "C#": 1, "D_": 2, "D#": 3, "E_": 4, "F_": 5,
    "F#": 6, "G_": 7, "G#": 8, "A_": 9, "A#": 10, "B_": 11,
}

# audio/wave_samples.asm; a onda 5 usa a variante do audio engine 1.
WAVES = {
    0: (0, 2, 4, 6, 8, 10, 12, 14, 15, 15, 15, 14, 14, 13, 13, 12,
        12, 11, 10, 9, 8, 7, 6, 5, 4, 4, 3, 3, 2, 2, 1, 1),
    1: (0, 2, 4, 6, 8, 10, 12, 14, 14, 15, 15, 15, 15, 14, 14, 14,
        13, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 2, 1, 1),
    2: (1, 3, 6, 9, 11, 13, 14, 14, 14, 14, 15, 15, 15, 15, 14, 13,
        13, 14, 15, 15, 15, 15, 14, 14, 14, 14, 13, 11, 9, 6, 3, 1),
    3: (0, 2, 4, 6, 8, 10, 12, 13, 14, 15, 15, 14, 13, 14, 15, 15,
        14, 14, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1, 0),
    4: (0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 12, 13, 14, 14, 15, 7,
        7, 15, 14, 14, 13, 12, 10, 8, 7, 6, 5, 4, 3, 2, 1, 0),
    5: (2, 1, 14, 2, 3, 3, 2, 8, 14, 1, 2, 2, 15, 15, 14, 10,
        1, 0, 1, 4, 13, 12, 1, 0, 14, 3, 4, 1, 5, 1, 7, 3),
}


def note_index(token: str) -> int:
    try:
        return NOTE_NAMES[token.strip()]
    except KeyError as exc:
        raise ValueError(f"nota desconhecida: {token}") from exc


def frequency_register(pitch: int, octave: int) -> int:
    """Reproduz ``Audio1_CalculateFrequency`` (shift aritmetico incluso)."""

    base = PITCHES[pitch]
    if base >= 0x8000:
        base -= 0x10000
    value = (base >> max(0, octave - 1)) & 0xFFFF
    return (value + 0x0800) & 0x07FF


@dataclass
class Vibrato:
    delay: int
    depth: int
    rate: int


@dataclass
class PitchSweep:
    time: int
    shift: int
    up: bool


@dataclass
class MusicNote:
    start: int
    frames: int
    kind: str
    frequency: int
    volume_byte: int = 0
    wave_volume: int = 3
    wave_instrument: int = 0
    vibrato: Vibrato | None = None
    perfect_pitch: bool = False
    sweep: PitchSweep | None = None


@dataclass
class MusicChannel:
    name: str
    kind: str
    notes: list[MusicNote] = field(default_factory=list)
    duties: list[gb_sound.DutyChange] = field(default_factory=list)
    loop_start: int | None = None
    loop_end: int | None = None

    @property
    def total_frames(self) -> int:
        if not self.notes:
            return 0
        last = max(self.notes, key=lambda n: n.start + n.frames)
        return last.start + last.frames


_LABEL_RE = re.compile(r"^([A-Za-z_.][A-Za-z0-9_.]*):+\s*$")
_COMMAND_RE = re.compile(r"^\s*([a-z_][a-z0-9_]*)\s*(.*?)\s*$")
_CHANNEL_RE = re.compile(r"^(Music_.+_Ch[1-4])$")


def _split_args(raw: str) -> list[str]:
    return [part.strip() for part in raw.split(",") if part.strip()]


@dataclass
class _Commands:
    ops: list[tuple[str, list[str]]] = field(default_factory=list)
    prefixes: list[str] = field(default_factory=list)
    labels: dict[str, int] = field(default_factory=dict)


def _parse_file(text: str) -> _Commands:
    """Achata todos os blocos do arquivo preservando rotulos locais."""

    commands = _Commands()
    global_label = ""
    for line in text.splitlines():
        line = line.split(";", 1)[0].rstrip()
        if not line.strip():
            continue
        label = _LABEL_RE.match(line)
        if label:
            name = label.group(1)
            if name.startswith("."):
                name = global_label + name
            else:
                global_label = name
            commands.labels[name] = len(commands.ops)
            continue
        command = _COMMAND_RE.match(line)
        if not command or not global_label:
            continue
        commands.ops.append((command.group(1), _split_args(command.group(2))))
        commands.prefixes.append(global_label)
    return commands


def _resolve(commands: _Commands, target: str, prefix: str) -> int | None:
    if target in commands.labels:
        return commands.labels[target]
    if target.startswith(".") and prefix + target in commands.labels:
        return commands.labels[prefix + target]
    return None


def _note_frames(fraction: int, speed: int, length: int, tempo: int) -> tuple[int, int]:
    total = fraction + speed * length * tempo
    return max(1, total >> 8), total & 0xFF


def _volume_byte(volume: int, fade: int) -> int:
    fade_byte = (0x08 | (-fade)) if fade < 0 else fade
    return ((volume & 0x0F) << 4) | (fade_byte & 0x0F)


class _NoiseInstruments:
    def __init__(self, pokered: Path) -> None:
        self.root = Path(pokered) / "audio" / "sfx"
        self.cache: dict[int, list[gb_sound.Note]] = {}

    def notes(self, instrument: int) -> list[gb_sound.Note]:
        if instrument in self.cache:
            return self.cache[instrument]
        path = self.root / f"noise_instrument{instrument:02d}_1.asm"
        if not path.exists():
            self.cache[instrument] = []
            return []
        channels = gb_sound.parse_cry(path.read_text(encoding="utf-8"), 0, 0)
        notes = channels[0].notes if channels else []
        self.cache[instrument] = notes
        return notes


def _build_channel(
    commands: _Commands,
    start: str,
    kind: str,
    instruments: _NoiseInstruments,
    frame_limit: int | None = None,
) -> MusicChannel:
    channel = MusicChannel(name=start, kind=kind)
    pc = commands.labels.get(start)
    if pc is None:
        return channel
    tempo = 0x0100
    speed = 12
    volume = 12
    fade = 3
    octave = 4
    duty_fixed = 2
    duty_pattern: int | None = None
    wave_instrument = 0
    wave_volume = 3
    vibrato: Vibrato | None = None
    perfect_pitch = False
    sweep: PitchSweep | None = None
    frame = 0
    fraction = 0
    loop_counter = 1
    calls: list[int] = []
    label_frame: dict[str, int] = {start: 0}
    labels_at: dict[int, list[str]] = {}
    for name, offset in commands.labels.items():
        labels_at.setdefault(offset, []).append(name)
    last_loop_frame = -1
    stalled = 0

    while 0 <= pc < len(commands.ops):
        for name in labels_at.get(pc, ()):
            label_frame.setdefault(name, frame)
        if frame_limit is not None and frame >= frame_limit:
            break
        op, args = commands.ops[pc]
        prefix = commands.prefixes[pc]

        if op == "tempo" and args:
            tempo = gb_sound.asm_int(args[0]) & 0xFFFF
            fraction = 0
            pc += 1
        elif op in ("note_type", "drum_speed"):
            if args:
                speed = gb_sound.asm_int(args[0]) & 0x0F
            if len(args) >= 2:
                volume = gb_sound.asm_int(args[1]) & 0x0F
                if kind == "wave":
                    wave_volume = volume & 0x03
                else:
                    fade = gb_sound.asm_int(args[2]) if len(args) >= 3 else 0
            if kind == "wave" and len(args) >= 3:
                wave_instrument = gb_sound.asm_int(args[2]) & 0x0F
            pc += 1
        elif op == "volume":
            pc += 1
        elif op == "duty_cycle" and args:
            duty_fixed = gb_sound.asm_int(args[0]) & 0x03
            duty_pattern = None
            channel.duties.append(
                gb_sound.DutyChange(frame, fixed=duty_fixed)
            )
            pc += 1
        elif op == "duty_cycle_pattern" and args:
            values = [gb_sound.asm_int(value) & 0x03 for value in args[:4]]
            while len(values) < 4:
                values.append(0)
            duty_pattern = (
                ((values[0] & 3) << 6)
                | ((values[1] & 3) << 4)
                | ((values[2] & 3) << 2)
                | (values[3] & 3)
            )
            duty_fixed = (duty_pattern >> 6) & 0x03
            channel.duties.append(
                gb_sound.DutyChange(frame, pattern=duty_pattern)
            )
            pc += 1
        elif op == "octave" and args:
            octave = gb_sound.asm_int(args[0]) & 0x0F
            pc += 1
        elif op == "toggle_perfect_pitch":
            perfect_pitch = not perfect_pitch
            pc += 1
        elif op == "vibrato" and len(args) >= 3:
            vibrato = Vibrato(
                gb_sound.asm_int(args[0]) & 0xFF,
                gb_sound.asm_int(args[1]) & 0x0F,
                gb_sound.asm_int(args[2]) & 0x0F,
            )
            pc += 1
        elif op == "pitch_slide":
            pc += 1
        elif op == "pitch_sweep" and len(args) >= 2:
            period = gb_sound.asm_int(args[0]) & 0x07
            raw_shift = gb_sound.asm_int(args[1])
            up = raw_shift >= 0
            shift = abs(raw_shift) & 0x07
            sweep = (
                PitchSweep(period, shift, up)
                if period and 0 < shift < 8 else None
            )
            pc += 1
        elif op in ("square_note", "noise_note") and len(args) >= 4:
            length = gb_sound.asm_int(args[0]) & 0x0F
            raw_volume = gb_sound.asm_int(args[1]) & 0x0F
            raw_fade = gb_sound.asm_int(args[2])
            raw_frequency = gb_sound.asm_int(args[3])
            is_noise = op == "noise_note"
            note_tempo = 0x0100 if is_noise else tempo
            frames, fraction = _note_frames(
                fraction, 1, length + 1, note_tempo
            )
            channel.notes.append(
                MusicNote(
                    start=frame,
                    frames=frames,
                    kind="noise" if is_noise else kind,
                    frequency=raw_frequency & (0xFF if is_noise else 0x07FF),
                    volume_byte=_volume_byte(raw_volume, raw_fade),
                    wave_volume=wave_volume,
                    wave_instrument=wave_instrument,
                    vibrato=vibrato,
                    perfect_pitch=perfect_pitch,
                    sweep=sweep if not is_noise else None,
                )
            )
            frame += frames
            pc += 1
        elif op == "note" and len(args) >= 2:
            length = gb_sound.asm_int(args[1]) & 0x0F or 16
            frames, fraction = _note_frames(fraction, speed, length, tempo)
            pitch = note_index(args[0])
            freq = frequency_register(pitch, octave)
            note = MusicNote(
                start=frame,
                frames=frames,
                kind=kind,
                frequency=freq,
                volume_byte=_volume_byte(volume, fade),
                wave_volume=wave_volume,
                wave_instrument=wave_instrument,
                vibrato=vibrato,
                perfect_pitch=perfect_pitch,
                sweep=sweep if kind == "pulse" else None,
            )
            channel.notes.append(note)
            frame += frames
            pc += 1
        elif op == "rest" and args:
            length = gb_sound.asm_int(args[0]) & 0x0F or 16
            frames, fraction = _note_frames(fraction, speed, length, tempo)
            frame += frames
            pc += 1
        elif op == "drum_note" and len(args) >= 2:
            instrument = gb_sound.asm_int(args[0])
            length = gb_sound.asm_int(args[1]) & 0x0F or 16
            frames, fraction = _note_frames(fraction, speed, length, tempo)
            for instrument_note in instruments.notes(instrument):
                start_frame = frame + instrument_note.start
                remaining = frame + frames - start_frame
                if remaining <= 0:
                    break
                channel.notes.append(
                    MusicNote(
                        start=start_frame,
                        frames=min(instrument_note.frames, remaining),
                        kind="noise",
                        frequency=instrument_note.frequency,
                        volume_byte=instrument_note.volume,
                    )
                )
            frame += frames
            pc += 1
        elif op == "sound_call" and args:
            target = _resolve(commands, args[0], prefix)
            if target is None:
                pc += 1
            else:
                calls.append(pc + 1)
                pc = target
                label_frame.setdefault(args[0], frame)
        elif op == "sound_ret":
            if calls:
                pc = calls.pop()
            else:
                break
        elif op == "sound_loop" and len(args) >= 2:
            count = gb_sound.asm_int(args[0])
            target_name = args[1]
            target = _resolve(commands, target_name, prefix)
            if target is None:
                pc += 1
                continue
            target_full = (
                target_name if target_name in commands.labels
                else prefix + target_name
            )
            if count == 0:
                if frame_limit is not None:
                    if frame >= frame_limit:
                        break
                    if frame == last_loop_frame:
                        stalled += 1
                        if stalled > 64:
                            break
                    else:
                        stalled = 0
                    last_loop_frame = frame
                else:
                    channel.loop_start = label_frame.get(target_full, 0)
                    channel.loop_end = frame
                    break
                pc = target
                label_frame.setdefault(target_full, frame)
            elif loop_counter != count:
                loop_counter += 1
                pc = target
                label_frame.setdefault(target_full, frame)
            else:
                loop_counter = 1
                pc += 1
        else:
            pc += 1

    if frame_limit is not None:
        for note in channel.notes:
            if note.start < frame_limit < note.start + note.frames:
                note.frames = frame_limit - note.start
    return channel


def parse_song(text: str, pokered: Path) -> list[MusicChannel]:
    commands = _parse_file(text)
    instruments = _NoiseInstruments(pokered)
    starts = [
        label for label in commands.labels
        if _CHANNEL_RE.match(label)
    ]
    if not starts:
        return []
    # Um arquivo pode ter uma entrada alternativa para o mesmo canal. Fica com
    # a primeira ocorrencia de cada numero de canal.
    primary: dict[str, str] = {}
    for label in starts:
        channel = label[-3:]
        primary.setdefault(channel, label)
    kinds = {"Ch1": "pulse", "Ch2": "pulse", "Ch3": "wave", "Ch4": "noise"}
    first = [
        _build_channel(commands, label, kinds[channel], instruments)
        for channel, label in primary.items()
    ]
    loops = [ch for ch in first if ch.loop_end is not None]
    if not loops:
        return first
    loop_end = max(ch.loop_end for ch in loops if ch.loop_end is not None)
    second = [
        _build_channel(commands, label, kinds[channel], instruments, loop_end)
        for channel, label in primary.items()
    ]
    first_by_name = {channel.name: channel for channel in first}
    for channel in second:
        original = first_by_name.get(channel.name)
        channel.loop_start = original.loop_start if original else 0
        channel.loop_end = loop_end
    return second


def song_loop_start(channels: list[MusicChannel]) -> int:
    starts = [ch.loop_start for ch in channels if ch.loop_start is not None]
    return max(starts) if starts else 0


def render_song(text: str, pokered: Path) -> tuple[list[float], int, bool]:
    channels = parse_song(text, pokered)
    if not channels:
        return [], 0, False
    total = max(channel.total_frames for channel in channels)
    if total <= 0:
        return [], 0, False
    samples = render_channels(channels, total)
    looping = any(ch.loop_end is not None for ch in channels)
    return samples, song_loop_start(channels), looping


def render_file(path: Path, pokered: Path) -> tuple[list[float], int, bool]:
    return render_song(Path(path).read_text(encoding="utf-8"), pokered)


def _duty_schedule(channel: MusicChannel, total: int) -> list[int]:
    changes = {change.frame: change for change in channel.duties}
    starts = {note.start for note in channel.notes}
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
        if pattern is not None and frame + 1 not in starts:
            pattern = gb_sound._rotate_left(pattern)
            fixed = (pattern >> 6) & 0x03
    return result


def _sweep_register(note: MusicNote, note_time: float, register: int) -> int:
    sweep = note.sweep
    if sweep is None or sweep.time <= 0 or sweep.shift <= 0:
        return register
    updates = int(note_time * 128.0 / sweep.time)
    value = register & 0x07FF
    for _ in range(min(updates, 64)):
        delta = value >> sweep.shift
        if delta == 0:
            break
        value += delta if sweep.up else -delta
        if value <= 0:
            return 0
        if value > 0x07FF:
            return 0x07FF
    return value


def _vibrato_register(note: MusicNote, frame: int, register: int) -> int:
    vib = note.vibrato
    if vib is None or vib.rate == 0:
        return register
    elapsed = frame - note.start
    if elapsed < vib.delay:
        return register
    updates = (elapsed - vib.delay) // vib.rate
    above = (vib.depth + 1) // 2
    below = vib.depth // 2
    offset = above if updates % 2 == 0 else -below
    low = max(0, min(0xFF, (register & 0xFF) + offset))
    return (register & 0x700) | low


def render_channels(channels: list[MusicChannel], total_frames: int) -> list[float]:
    duration = total_frames / FRAME_RATE
    count = int(math.ceil(duration * SAMPLE_RATE))
    schedules = {
        index: _duty_schedule(channel, total_frames)
        for index, channel in enumerate(channels)
    }
    phases = [0.0] * len(channels)
    noises = [gb_sound._Noise() for _ in channels]
    cursors = [0] * len(channels)
    last_start: list[int | None] = [None] * len(channels)
    samples = [0.0] * count

    for index in range(count):
        t = index / SAMPLE_RATE
        frame = min(total_frames - 1, int(t * FRAME_RATE))
        mix = 0.0
        for channel_index, channel in enumerate(channels):
            notes = channel.notes
            cursor = cursors[channel_index]
            while (cursor < len(notes)
                   and notes[cursor].start + notes[cursor].frames <= frame):
                cursor += 1
            cursors[channel_index] = cursor
            if cursor >= len(notes):
                continue
            note = notes[cursor]
            if frame < note.start:
                continue
            if last_start[channel_index] != note.start:
                last_start[channel_index] = note.start
                phases[channel_index] = 0.0
                noises[channel_index].reset()
            note_time = t - note.start / FRAME_RATE
            register = note.frequency
            if note.perfect_pitch:
                register = min(0x07FF, register + 1)
            register = _vibrato_register(note, frame, register)
            register = _sweep_register(note, note_time, register)
            if note.kind == "pulse":
                frequency = 131072.0 / (2048.0 - min(register, 0x07FF))
                phase = (phases[channel_index] + frequency / SAMPLE_RATE) % 1.0
                phases[channel_index] = phase
                duty = gb_sound._duty_fraction(schedules[channel_index][frame])
                value = 1.0 if phase < duty else -1.0
                value -= 2.0 * duty - 1.0
                mix += value * gb_sound._envelope_gain(note.volume_byte, note_time)
            elif note.kind == "wave":
                if note.wave_volume <= 0:
                    continue
                frequency = 131072.0 / (2048.0 - min(register, 0x07FF))
                phase = (phases[channel_index]
                         + frequency * 32.0 / SAMPLE_RATE) % 32.0
                phases[channel_index] = phase
                wave = WAVES.get(note.wave_instrument, WAVES[0])
                value = wave[int(phase)] / 7.5 - 1.0
                mix += value * (note.wave_volume / 3.0)
            else:
                value = noises[channel_index].sample(note.frequency)
                mix += value * gb_sound._envelope_gain(note.volume_byte, note_time)
        samples[index] = mix

    peak = max((abs(value) for value in samples), default=0.0)
    if peak > 0:
        samples = [value / peak * 0.6 for value in samples]
    gb_sound._fade(samples, 4.0)
    return samples
