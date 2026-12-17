#!/usr/bin/env python3
"""Gera a trilha e os efeitos sonoros originais do GPMON (OGG/Vorbis).

Chiptune monofônico por trilhas mixadas: melodia (square), harmonia/baixo
(triangle) e percussão (ruído). Tudo original, sem samples de terceiros.
A síntese é feita em PCM WAV temporário e convertida para OGG/Vorbis com
ffmpeg (BGM/ambiência em 16 kHz). Com os 151 gritos, as trilhas e os SFX
fiéis do Gen 1 (`--pokered`), o pacote fica em ~11,7 MB com o áudio do Red.

Uso: python3 tools/generate_audio.py [--pokered CAMINHO]
Saída: assets/audio/*.ogg
"""
import argparse
import json
import math
import os
import random
import shutil
import struct
import subprocess
import wave

SR = 22050
SFX_SR = 16000
BASE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(BASE, '..', 'assets', 'audio')
MANIFEST = os.path.join(BASE, '..', 'assets', 'data', 'audio_manifest.json')
os.makedirs(OUT, exist_ok=True)

# Duração (s) de cada asset sintetizado, usada no manifesto.
DURATIONS = {}
AUDIO_EXT = '.ogg'

def at_rate(rate, fn):
    """Executa a geração com outra taxa de amostragem (SFX/cries)."""
    global SR
    old = SR
    SR = rate
    try:
        return fn()
    finally:
        SR = old


SEMI = {'C': 0, 'C#': 1, 'D': 2, 'D#': 3, 'E': 4, 'F': 5,
        'F#': 6, 'G': 7, 'G#': 8, 'A': 9, 'A#': 10, 'B': 11}


def midi(name):
    if '#' in name:
        n, octv = name[:-1], int(name[-1])
    else:
        n, octv = name[0], int(name[1:])
    return 12 * (octv + 1) + SEMI[n]


def freq_from(name, transpose=0, octave=0):
    return 440.0 * 2 ** ((midi(name) + transpose + 12 * octave - 69) / 12.0)


def tone(freq, dur, wave='square', duty=0.5, vol=0.2):
    n = int(dur * SR)
    if n <= 0:
        return []
    attack = max(1, int(0.006 * SR))
    release = max(1, int(0.02 * SR))
    data = []
    ph = 0.0
    step = freq / SR
    for i in range(n):
        ph += step
        ph -= int(ph)
        if wave == 'square':
            s = 1.0 if ph < duty else -1.0
        elif wave == 'tri':
            s = 4.0 * abs(ph - 0.5) - 1.0
        elif wave == 'saw':
            s = 2.0 * ph - 1.0
        else:
            s = math.sin(2 * math.pi * ph)
        env = 1.0
        if i < attack:
            env = i / attack
        elif i > n - release:
            env = max(0.0, (n - i) / release)
        data.append(s * vol * env)
    return data


def kick(dur=0.13):
    n = int(dur * SR)
    out = []
    for i in range(n):
        t = i / SR
        f = 42 + 120 * math.exp(-32 * t)
        env = math.exp(-15 * t)
        out.append(math.sin(2 * math.pi * f * t) * env * 0.55)
    return out


def snare(dur=0.12, seed=3):
    n = int(dur * SR)
    rnd = random.Random(seed)
    out = []
    for i in range(n):
        t = i / SR
        env = math.exp(-24 * t)
        out.append(rnd.uniform(-1, 1) * env * 0.22)
    return out


def hat(dur=0.05, seed=5):
    n = int(dur * SR)
    rnd = random.Random(seed)
    out = []
    for i in range(n):
        t = i / SR
        env = math.exp(-70 * t)
        out.append(rnd.uniform(-1, 1) * env * 0.10)
    return out


def pulse(freq, dur, duty=0.5, vol=0.2):
    return tone(freq, dur, 'square', duty, vol)


def sweep(f0, f1, dur, wave='square', duty=0.5, vol=0.2):
    """Tom com varredura linear de frequência (cries, zaps, quedas)."""
    n = int(dur * SR)
    if n <= 0:
        return []
    out = []
    ph = 0.0
    for i in range(n):
        t = i / max(1, n - 1)
        f = f0 + (f1 - f0) * t
        ph += f / SR
        ph -= int(ph)
        if wave == 'square':
            s = 1.0 if ph < duty else -1.0
        elif wave == 'tri':
            s = 4.0 * abs(ph - 0.5) - 1.0
        elif wave == 'saw':
            s = 2.0 * ph - 1.0
        else:
            s = math.sin(2 * math.pi * ph)
        env = math.sin(math.pi * min(1.0, t * 1.05))
        out.append(s * vol * env)
    return out


def noise(dur, vol=0.2, decay=20, seed=7):
    n = int(dur * SR)
    rnd = random.Random(seed)
    out = []
    for i in range(n):
        t = i / SR
        out.append(rnd.uniform(-1, 1) * math.exp(-decay * t) * vol)
    return out


def ensure(buf, n):
    if len(buf) < n:
        buf.extend([0.0] * (n - len(buf)))


def add(buf, data, start_sec):
    if not data:
        return
    start = int(start_sec * SR)
    ensure(buf, start + len(data))
    for i, v in enumerate(data):
        buf[start + i] += v


def parse(pattern):
    out = []
    for tok in pattern.split():
        name, _, beats = tok.partition(':')
        out.append((None if name in ('r', '-') else name, float(beats) if beats else 1.0))
    return out


def play_pattern(buf, pattern, bpm, wave='square', duty=0.5, vol=0.18,
                 start=0.0, transpose=0, octave=0):
    beat = 60.0 / bpm
    pos = start
    for name, beats in pattern:
        dur = beats * beat
        if name is not None:
            add(buf, tone(freq_from(name, transpose, octave), dur, wave, duty, vol), pos)
        pos += dur
    return pos


def drums(buf, bpm, beats, start=0.0, kick_beats=(1, 3), snare_beats=(2, 4)):
    beat = 60.0 / bpm
    for b in range(int(beats)):
        pos = start + b * beat
        if (b % 4) in [k - 1 for k in kick_beats]:
            add(buf, kick(), pos)
        if (b % 4) in [s - 1 for s in snare_beats]:
            add(buf, snare(seed=b + 11), pos)
        add(buf, hat(seed=b + 31), pos)
        add(buf, hat(seed=b + 41), pos + beat / 2)


def normalize(buf, peak=0.9):
    m = max(1e-6, max(abs(x) for x in buf))
    scale = peak / m
    for i in range(len(buf)):
        buf[i] *= scale


def save(name, buf, fade=0.006, bits=16):
    n = len(buf)
    f = int(fade * SR)
    for i in range(min(f, n)):
        g = i / f
        buf[i] *= g
        buf[n - 1 - i] *= g
    path = os.path.join(OUT, name)
    DURATIONS[name[:-4]] = n / SR
    with wave.open(path, 'w') as w:
        w.setnchannels(1)
        w.setsampwidth(2 if bits == 16 else 1)
        w.setframerate(SR)
        frames = bytearray()
        for v in buf:
            v = max(-1.0, min(1.0, v))
            if bits == 16:
                frames += struct.pack('<h', int(v * 32767))
            else:
                frames += struct.pack('<B', int((v * 0.5 + 0.5) * 255))
        w.writeframes(frames)
    print(f'{name}: {n / SR:.1f}s')


def save_bgm_split(base, buf, intro_seconds=0.8):
    """Grava `<base>_intro.wav` + `<base>_loop.wav`.

    O trecho de introdução é a cauda da própria trilha (o turnaround que já
    leva de volta ao início), com fade-in curto para evitar clique. O loop é a
    faixa inteira, então a emenda loop→início continua idêntica à original.
    """
    full = list(buf)[:int(MAX_BGM_SECONDS * SR)]
    n = int(intro_seconds * SR)
    intro = list(full[-n:]) if len(full) > n else list(full)
    fade = max(1, int(0.03 * SR))
    for i in range(min(fade, len(intro))):
        intro[i] *= i / fade
    save(f'{base}_intro.wav', intro, fade=0.0, bits=8)
    save(f'{base}_loop.wav', full, fade=0.006, bits=8)
    legacy = os.path.join(OUT, base + '.wav')
    if os.path.exists(legacy):
        os.remove(legacy)


def encode_ogg():
    """Converte os WAV sintetizados em OGG/Vorbis e remove os temporários."""
    if not shutil.which('ffmpeg'):
        raise SystemExit('ffmpeg é obrigatório para gerar OGG/Vorbis')
    wavs = sorted(f for f in os.listdir(OUT) if f.endswith('.wav'))
    for name in wavs:
        src = os.path.join(OUT, name)
        dst = os.path.join(OUT, name[:-4] + AUDIO_EXT)
        args = ['ffmpeg', '-hide_banner', '-loglevel', 'error', '-y', '-i', src]
        if name.startswith(('bgm_', 'amb_')):
            args += ['-ar', '16000']
        args += ['-c:a', 'libvorbis', '-q:a', '0', dst]
        subprocess.run(args, check=True)
        os.remove(src)
    total = sum(os.path.getsize(os.path.join(OUT, f))
                for f in os.listdir(OUT) if f.endswith(AUDIO_EXT))
    print(f'OGG/Vorbis: {len(wavs)} arquivos, {total / 1000:.0f} kB')


# ------------------------------------------------------------------ músicas
def title():
    bpm = 108
    buf = []
    lead = parse("""
        A4:2 C5:1 E5:1 D5:2 C5:1 B4:1
        A4:2 G4:1 A4:1 C5:2 B4:1 A4:1
        E5:2 D5:1 C5:1 B4:2 A4:1 G4:1
        A4:2 C5:1 E5:1 A5:4
        F5:2 E5:1 D5:1 C5:2 D5:1 E5:1
        D5:2 C5:1 B4:1 A4:4
        C5:2 E5:1 G5:1 F5:2 E5:1 D5:1
        C5:2 B4:1 A4:1 A4:4
    """)
    play_pattern(buf, lead, bpm, 'square', 0.25, 0.16)
    bass = parse("""
        A2:2 A2:2 F2:2 G2:2
        A2:2 A2:2 D3:2 E3:2
        A2:2 A2:2 F2:2 G2:2
        A2:2 E3:2 A2:4
        F2:2 F2:2 C3:2 C3:2
        D3:2 D3:2 E3:2 E3:2
        F2:2 C3:2 G2:2 D3:2
        A2:2 E3:2 A2:4
    """)
    play_pattern(buf, bass, bpm, 'tri', 0.5, 0.22)
    return buf


def world():
    bpm = 148
    buf = []
    lead = parse("""
        C5:1 E5:1 G5:1 E5:1 F5:1 E5:1 D5:2
        C5:1 D5:1 E5:1 G5:1 A5:2 G5:2
        E5:1 G5:1 C6:1 G5:1 A5:1 G5:1 F5:2
        E5:1 D5:1 C5:1 E5:1 G5:4
        C5:1 E5:1 G5:1 E5:1 F5:1 A5:1 G5:2
        F5:1 E5:1 D5:1 F5:1 A5:2 G5:2
        E5:1 D5:1 C5:1 D5:1 E5:1 F5:1 G5:2
        C5:2 E5:2 C5:4
    """)
    play_pattern(buf, lead, bpm, 'square', 0.25, 0.16)
    harm = parse("""
        E4:1 G4:1 C5:1 G4:1 A4:1 G4:1 F4:2
        E4:1 F4:1 G4:1 C5:1 C5:2 B4:2
        C5:1 E5:1 G5:1 E5:1 F5:1 E5:1 D5:2
        C5:1 B4:1 G4:1 C5:1 E5:4
        E4:1 G4:1 C5:1 G4:1 A4:1 C5:1 B4:2
        A4:1 G4:1 F4:1 A4:1 C5:2 B4:2
        G4:1 F4:1 E4:1 F4:1 G4:1 A4:1 B4:2
        G4:2 E4:2 C4:4
    """)
    play_pattern(buf, harm, bpm, 'square', 0.5, 0.07)
    bass = parse("""
        C3:2 G2:2 F2:2 C3:2
        C3:2 G2:2 A2:2 G2:2
        C3:2 G2:2 F2:2 C3:2
        C3:2 G2:2 C3:4
        C3:2 G2:2 F2:2 C3:2
        F2:2 C3:2 G2:2 D3:2
        C3:2 G2:2 F2:2 G2:2
        C3:2 G2:2 C3:4
    """)
    play_pattern(buf, bass, bpm, 'tri', 0.5, 0.22)
    drums(buf, bpm, 32)
    return buf


def route():
    bpm = 136
    buf = []
    lead = parse("""
        D5:1 F5:1 A5:1 F5:1 G5:1 F5:1 E5:2
        D5:1 E5:1 F5:1 A5:1 C6:2 A5:2
        F5:1 A5:1 D6:1 A5:1 C6:1 A5:1 G5:2
        F5:1 E5:1 D5:1 F5:1 A5:4
        D5:1 F5:1 A5:1 F5:1 G5:1 A5:1 C6:2
        A5:1 G5:1 F5:1 A5:1 D6:2 C6:2
        A5:1 G5:1 F5:1 E5:1 D5:1 E5:1 F5:2
        D5:2 A4:2 D5:4
    """)
    play_pattern(buf, lead, bpm, 'square', 0.125, 0.15)
    bass = parse("""
        D2:2 A2:2 G2:2 D3:2
        D2:2 A2:2 F2:2 C3:2
        D2:2 A2:2 G2:2 D3:2
        D2:2 A2:2 D3:4
        D2:2 A2:2 G2:2 D3:2
        F2:2 C3:2 G2:2 D3:2
        D2:2 A2:2 G2:2 A2:2
        D2:2 A2:2 D3:4
    """)
    play_pattern(buf, bass, bpm, 'tri', 0.5, 0.2)
    drums(buf, bpm, 32)
    return buf


def city():
    bpm = 112
    buf = []
    lead = parse("""
        G4:1 A4:1 C5:1 D5:1 E5:2 D5:1 C5:1 A4:1
        G4:1 A4:1 C5:1 E5:1 D5:2 C5:1 A4:1 G4:1
    """)
    play_pattern(buf, lead, bpm, 'square', 0.25, 0.15)
    bass = parse("""
        C3:2 G3:2 A3:2 F3:2
        C3:2 G3:2 F3:2 G3:2
    """)
    play_pattern(buf, bass, bpm, 'tri', 0.5, 0.2)
    drums(buf, bpm, 16, kick_beats=(1, 3), snare_beats=(2, 4))
    return buf


def forest():
    bpm = 126
    buf = []
    lead = parse("""
        D5:1 E5:1 F5:1 A5:1 G5:2 F5:1 E5:1
        D5:1 F5:1 A5:1 C6:1 A5:2 G5:1 F5:1
    """)
    play_pattern(buf, lead, bpm, 'square', 0.125, 0.15)
    harm = parse("""
        D4:1 E4:1 F4:1 A4:1 G4:2 F4:1 E4:1
        D4:1 F4:1 A4:1 C5:1 A4:2 G4:1 F4:1
    """)
    play_pattern(buf, harm, bpm, 'square', 0.5, 0.07)
    bass = parse("""
        D3:2 A3:2 G3:2 D3:2
        D3:2 A3:2 C4:2 A3:2
    """)
    play_pattern(buf, bass, bpm, 'tri', 0.5, 0.2)
    drums(buf, bpm, 16)
    return buf


def cave():
    bpm = 96
    buf = []
    lead = parse("""
        A4:2 C5:1 E5:1 D5:2 C5:1 B4:1
        A4:1 C5:1 E5:1 G5:1 E5:2 C5:1 A4:1
    """)
    play_pattern(buf, lead, bpm, 'square', 0.25, 0.12)
    bass = parse("""
        A2:2 E3:2 F2:2 G2:2
        A2:2 E3:2 D3:2 E2:2
    """)
    play_pattern(buf, bass, bpm, 'tri', 0.5, 0.22)
    return buf


def league():
    bpm = 132
    buf = []
    lead = parse("""
        G4:1 A#4:1 C5:1 D5:1 D#5:2 D5:1 C5:1
        A#4:1 C5:1 D5:1 G5:1 F5:2 D#5:1 D5:1
    """)
    play_pattern(buf, lead, bpm, 'square', 0.25, 0.16)
    harm = parse("""
        G3:1 A#3:1 C4:1 D4:1 D#4:2 D4:1 C4:1
        A#3:1 C4:1 D4:1 G4:1 F4:2 D#4:1 D4:1
    """)
    play_pattern(buf, harm, bpm, 'square', 0.5, 0.07)
    bass = parse("""
        C3:2 G3:2 A#2:2 F3:2
        C3:2 G3:2 A#2:2 G2:2
    """)
    play_pattern(buf, bass, bpm, 'tri', 0.5, 0.22)
    drums(buf, bpm, 16, kick_beats=(1, 3), snare_beats=(2, 4))
    return buf


def legendary():
    bpm = 144
    buf = []
    lead = parse("""
        A4:1 A4:1 C5:1 E5:1 A5:2 G5:1 E5:1
        F5:1 E5:1 D5:1 C5:1 B4:2 C5:1 D5:1
        E5:4
    """)
    play_pattern(buf, lead, bpm, 'square', 0.25, 0.17)
    harm = parse("""
        A3:1 A3:1 E4:1 A4:1 C5:2 B4:1 G4:1
        F4:1 E4:1 D4:1 C4:1 G4:2 G4:1 B4:1
        C5:4
    """)
    play_pattern(buf, harm, bpm, 'square', 0.5, 0.07)
    bass = parse("""
        A2:1 A2:1 A2:1 A2:1 A2:2 E3:1 A2:1
        F2:1 F2:1 C3:1 C3:1 G2:2 G2:1 G2:1
        A2:4
    """)
    play_pattern(buf, bass, bpm, 'tri', 0.5, 0.22)
    drums(buf, bpm, 20, kick_beats=(1, 2, 3), snare_beats=(2, 4))
    return buf


def battle():
    bpm = 164
    buf = []
    lead = parse("""
        A4:1 A4:1 C5:1 A4:1 E5:1 D5:1 C5:1 B4:1
        A4:1 A4:1 C5:1 A4:1 E5:1 G5:1 A5:2
        F4:1 F4:1 A4:1 F4:1 C5:1 B4:1 A4:1 G4:1
        F4:1 F4:1 A4:1 F4:1 D5:1 C5:1 B4:2
        A4:1 A4:1 C5:1 A4:1 E5:1 D5:1 C5:1 B4:1
        A4:1 C5:1 E5:1 A5:1 G5:1 E5:1 D5:2
        F5:1 E5:1 D5:1 C5:1 B4:1 C5:1 D5:1 E5:1
        A4:2 E5:2 A5:4
    """)
    play_pattern(buf, lead, bpm, 'square', 0.25, 0.16)
    harm = parse("""
        A3:1 A3:1 E4:1 A3:1 C5:1 B4:1 A4:1 G4:1
        A3:1 A3:1 E4:1 A3:1 C5:1 E5:1 E5:2
        F3:1 F3:1 C4:1 F3:1 A4:1 G4:1 F4:1 E4:1
        F3:1 F3:1 C4:1 F3:1 A4:1 G4:1 G4:2
        A3:1 A3:1 E4:1 A3:1 C5:1 B4:1 A4:1 G4:1
        A3:1 E4:1 A4:1 C5:1 B4:1 G4:1 F4:2
        F4:1 E4:1 D4:1 C4:1 B3:1 C4:1 D4:1 E4:1
        A3:2 E4:2 A4:4
    """)
    play_pattern(buf, harm, bpm, 'square', 0.5, 0.07)
    bass = parse("""
        A2:1 A2:1 A2:1 A2:1 A2:1 A2:1 A2:1 A2:1
        A2:1 A2:1 A2:1 A2:1 A2:1 A2:1 A2:2
        F2:1 F2:1 F2:1 F2:1 F2:1 F2:1 F2:1 F2:1
        F2:1 F2:1 F2:1 F2:1 F2:1 F2:1 F2:2
        A2:1 A2:1 A2:1 A2:1 A2:1 A2:1 A2:1 A2:1
        A2:1 A2:1 A2:1 A2:1 A2:1 A2:1 A2:2
        F2:1 F2:1 F2:1 F2:1 F2:1 F2:1 F2:1 F2:1
        A2:2 E2:2 A2:4
    """)
    play_pattern(buf, bass, bpm, 'tri', 0.5, 0.22)
    drums(buf, bpm, 32, kick_beats=(1, 2, 3), snare_beats=(2, 4))
    return buf


def center():
    bpm = 92
    buf = []
    lead = parse("""
        F4:2 A4:1 C5:1 A4:2 G4:1 F4:1
        G4:2 A4:1 B4:1 C5:4
        D5:2 C5:1 A4:1 G4:2 F4:1 G4:1
        A4:2 G4:1 F4:1 F4:4
    """)
    play_pattern(buf, lead, bpm, 'square', 0.25, 0.12)
    bass = parse("""
        F2:2 F2:2 C3:2 C3:2
        G2:2 G2:2 C3:2 C3:2
        F2:2 F2:2 C3:2 C3:2
        F2:2 C3:2 F2:4
    """)
    play_pattern(buf, bass, bpm, 'tri', 0.5, 0.16)
    return buf


def victory():
    bpm = 150
    buf = []
    lead = parse("""
        C5:0.5 E5:0.5 G5:0.5 C6:0.5 G5:1 C6:2
        A5:0.5 B5:0.5 C6:0.5 D6:0.5 E6:2 C6:2
    """)
    play_pattern(buf, lead, bpm, 'square', 0.25, 0.2)
    bass = parse("""
        C3:1 E3:1 G3:1 C4:1 G3:2 C4:2
        A2:1 B2:1 C3:1 D3:1 E3:2 C3:2
    """)
    play_pattern(buf, bass, bpm, 'square', 0.5, 0.16)
    return buf


def _battle_theme(bpm, lead, harm, bass, drums_kw=None):
    buf = []
    play_pattern(buf, parse(lead), bpm, 'square', 0.25, 0.16)
    play_pattern(buf, parse(harm), bpm, 'square', 0.5, 0.07)
    play_pattern(buf, parse(bass), bpm, 'tri', 0.5, 0.22)
    kw = drums_kw or {}
    drums(buf, bpm, 32, **kw)
    return buf


def battle_wild():
    return _battle_theme(
        168,
        """
        E5:1 E5:1 G5:1 E5:1 B5:1 A5:1 G5:1 F#5:1
        E5:1 E5:1 G5:1 E5:1 B5:1 D6:1 E6:2
        C5:1 C5:1 E5:1 C5:1 G5:1 F#5:1 E5:1 D5:1
        C5:1 C5:1 E5:1 C5:1 A5:1 G5:1 F#5:2
        E5:1 E5:1 G5:1 E5:1 B5:1 A5:1 G5:1 F#5:1
        E5:1 G5:1 B5:1 E6:1 D6:1 B5:1 A5:2
        C6:1 B5:1 A5:1 G5:1 F#5:1 G5:1 A5:1 B5:1
        E5:2 B5:2 E6:4
        """,
        """
        E4:1 E4:1 B4:1 E4:1 G4:1 F#4:1 E4:1 D4:1
        E4:1 E4:1 B4:1 E4:1 G4:1 B4:1 B4:2
        C4:1 C4:1 G4:1 C4:1 E4:1 D4:1 C4:1 B3:1
        C4:1 C4:1 G4:1 C4:1 E4:1 D4:1 D4:2
        E4:1 E4:1 B4:1 E4:1 G4:1 F#4:1 E4:1 D4:1
        E4:1 B4:1 E5:1 G5:1 F#5:1 D5:1 C5:2
        C5:1 B4:1 A4:1 G4:1 F#4:1 G4:1 A4:1 B4:1
        E4:2 B4:2 E5:4
        """,
        """
        E2:1 E2:1 E2:1 E2:1 E2:1 E2:1 E2:1 E2:1
        E2:1 E2:1 E2:1 E2:1 E2:1 E2:1 E2:2
        C2:1 C2:1 C2:1 C2:1 C2:1 C2:1 C2:1 C2:1
        C2:1 C2:1 C2:1 C2:1 C2:1 C2:1 C2:2
        E2:1 E2:1 E2:1 E2:1 E2:1 E2:1 E2:1 E2:1
        E2:1 E2:1 E2:1 E2:1 E2:1 E2:1 E2:2
        C2:1 C2:1 C2:1 C2:1 C2:1 C2:1 C2:1 C2:1
        E2:2 B1:2 E2:4
        """,
        {'kick_beats': (1, 2, 3), 'snare_beats': (2, 4)},
    )


def battle_trainer():
    return _battle_theme(
        152,
        """
        D5:1 F5:1 A5:1 F5:1 D6:1 C6:1 A5:1 F5:1
        G5:1 A5:1 A#5:1 A5:1 G5:1 F5:1 E5:2
        D5:1 F5:1 A5:1 F5:1 D6:1 E6:1 F6:2
        E6:1 D6:1 C6:1 A5:1 G5:1 F5:1 E5:2
        F5:1 A5:1 C6:1 A5:1 F5:1 G5:1 A5:1 A#5:1
        C6:1 A5:1 F5:1 D5:1 E5:1 F5:1 G5:2
        A5:1 G5:1 F5:1 E5:1 D5:1 E5:1 F5:1 G5:1
        D5:2 A5:2 D6:4
        """,
        """
        D4:1 D4:1 A4:1 D4:1 F4:1 E4:1 D4:1 C4:1
        D4:1 D4:1 A4:1 D4:1 F4:1 A4:1 A4:2
        B3:1 B3:1 F4:1 B3:1 D4:1 C4:1 B3:1 A3:1
        B3:1 B3:1 F4:1 B3:1 D4:1 C4:1 C4:2
        D4:1 D4:1 A4:1 D4:1 F4:1 E4:1 D4:1 C4:1
        D4:1 A4:1 D5:1 F5:1 E5:1 C5:1 A4:2
        A4:1 G4:1 F4:1 E4:1 D4:1 E4:1 F4:1 G4:1
        D4:2 A4:2 D5:4
        """,
        """
        D2:1 D2:1 D2:1 D2:1 D2:1 D2:1 D2:1 D2:1
        D2:1 D2:1 D2:1 D2:1 D2:1 D2:1 D2:2
        B1:1 B1:1 B1:1 B1:1 B1:1 B1:1 B1:1 B1:1
        B1:1 B1:1 B1:1 B1:1 B1:1 B1:1 B1:2
        D2:1 D2:1 D2:1 D2:1 D2:1 D2:1 D2:1 D2:1
        D2:1 D2:1 D2:1 D2:1 D2:1 D2:1 D2:2
        A1:1 A1:1 A1:1 A1:1 A1:1 A1:1 A1:1 A1:1
        D2:2 A1:2 D2:4
        """,
    )


def battle_leader():
    return _battle_theme(
        140,
        """
        C5:2 D#5:1 G5:1 A#5:2 G5:1 D#5:1
        C5:2 G4:1 C5:1 D#5:2 D5:2
        F5:2 D#5:1 C5:1 A#4:2 C5:1 D5:1
        D#5:2 D5:1 C5:1 C5:4
        G5:2 A#5:1 C6:1 D#6:2 C6:1 A#5:1
        G5:2 D#5:1 G5:1 A#5:2 G5:2
        F5:1 D#5:1 D5:1 C5:1 A#4:1 C5:1 D5:1 D#5:1
        C5:2 G4:2 C5:4
        """,
        """
        C4:2 G4:2 A#3:2 G4:2
        C4:2 G4:2 A#3:2 G4:2
        F3:2 C4:2 G3:2 D4:2
        D#4:2 A#3:2 C4:2 G3:2
        C4:2 G4:2 A#3:2 G4:2
        C4:2 G4:2 A#3:2 G4:2
        F3:2 C4:2 G3:2 D4:2
        C4:2 G3:2 C4:4
        """,
        """
        C2:2 C2:2 C2:2 C2:2
        C2:2 C2:2 A#1:2 A#1:2
        F2:2 F2:2 G2:2 G2:2
        D#2:2 D#2:2 C2:2 C2:2
        C2:2 C2:2 C2:2 C2:2
        C2:2 C2:2 A#1:2 A#1:2
        F2:2 F2:2 G2:2 G2:2
        C2:2 G1:2 C2:4
        """,
        {'kick_beats': (1, 3), 'snare_beats': (2, 4)},
    )


def _fanfare(transpose, bpm=150):
    buf = []
    lead = parse("""
        C5:0.5 E5:0.5 G5:0.5 C6:0.5 G5:1 C6:2
        A5:0.5 B5:0.5 C6:0.5 D6:0.5 E6:2 C6:2
        F6:1 E6:1 D6:1 C6:1 G5:2 C6:2
    """)
    play_pattern(buf, lead, bpm, 'square', 0.25, 0.2, transpose=transpose)
    harm = parse("""
        E3:1 G3:1 C4:1 E4:1 G4:2 E4:2
        F3:1 G3:1 A3:1 B3:1 C4:2 A3:2
        F4:1 E4:1 D4:1 C4:1 G3:2 C4:2
    """)
    play_pattern(buf, harm, bpm, 'square', 0.5, 0.1, transpose=transpose)
    return buf


def victory_wild():
    return _fanfare(0, 156)


def victory_trainer():
    return _fanfare(2, 150)


def victory_leader():
    b = _fanfare(4, 144)
    add(b, tone(freq_from('C6', 4), 0.5, 'square', 0.5, 0.18), 3.0)
    return b


def jingle_levelup():
    buf = []
    for i, n in enumerate(['C5', 'E5', 'G5', 'C6', 'G5', 'C6']):
        add(buf, tone(freq_from(n), 0.09, 'square', 0.25, 0.24), i * 0.075)
    add(buf, tone(freq_from('C6'), 0.30, 'square', 0.5, 0.20), 0.45)
    return buf


def jingle_evolution():
    buf = []
    for i, n in enumerate(['G4', 'B4', 'D5', 'G5', 'B5', 'D6', 'G6']):
        add(buf, tone(freq_from(n), 0.11, 'square', 0.25, 0.20), i * 0.11)
    add(buf, tone(freq_from('G6'), 0.6, 'tri', 0.5, 0.22), 0.77)
    add(buf, tone(freq_from('D6'), 0.6, 'square', 0.5, 0.10), 0.77)
    return buf


def jingle_capture():
    buf = []
    for i, n in enumerate(['C5', 'E5', 'G5', 'C6']):
        add(buf, tone(freq_from(n), 0.07, 'square', 0.25, 0.24), i * 0.06)
    for i, n in enumerate(['G5', 'C6', 'E6']):
        add(buf, tone(freq_from(n), 0.08, 'square', 0.25, 0.22), 0.26 + i * 0.07)
    add(buf, tone(freq_from('C6'), 0.22, 'square', 0.5, 0.18), 0.48)
    return buf


def jingle_defeat():
    buf = []
    for i, n in enumerate(['G4', 'F4', 'D#4', 'D4', 'C4']):
        add(buf, tone(freq_from(n), 0.20, 'tri', 0.5, 0.22), i * 0.18)
    add(buf, tone(freq_from('C3'), 0.6, 'tri', 0.5, 0.20), 0.9)
    return buf


def jingle_heal():
    buf = []
    for i, n in enumerate(['F5', 'A5', 'C6', 'A5', 'F5', 'C6', 'F6']):
        add(buf, tone(freq_from(n), 0.10, 'sine', 0.5, 0.22), i * 0.09)
    add(buf, tone(freq_from('F6'), 0.35, 'sine', 0.5, 0.18), 0.63)
    return buf


def jingle_encounter():
    """Fanfarra curta de encontro selvagem (urgente, sobe e resolve)."""
    buf = []
    for i, n in enumerate(['A4', 'C#5', 'E5', 'A5', 'C#6', 'E6']):
        add(buf, tone(freq_from(n), 0.07, 'square', 0.25, 0.24), i * 0.06)
    add(buf, tone(freq_from('A5'), 0.35, 'square', 0.5, 0.18), 0.42)
    add(buf, tone(freq_from('E5'), 0.35, 'tri', 0.5, 0.12), 0.42)
    return buf


def jingle_rare():
    """Fanfarra de criatura rara: arpejo brilhante mais longo e acorde final."""
    buf = []
    notes = ['D5', 'F#5', 'A5', 'D6', 'F#6', 'A6', 'D7']
    for i, n in enumerate(notes):
        add(buf, tone(freq_from(n), 0.09, 'square', 0.25, 0.22), i * 0.085)
    add(buf, tone(freq_from('D6'), 0.50, 'tri', 0.5, 0.20), 0.60)
    add(buf, tone(freq_from('A6'), 0.50, 'square', 0.5, 0.12), 0.60)
    add(buf, tone(freq_from('D7'), 0.45, 'sine', 0.5, 0.10), 0.68)
    return buf


def jingle_badge():
    """Fanfarra de insígnia: arpejo solene com acorde final."""
    buf = []
    for i, n in enumerate(['C5', 'G5', 'C6', 'E6', 'G6']):
        add(buf, tone(freq_from(n), 0.10, 'square', 0.30, 0.24), i * 0.09)
    add(buf, tone(freq_from('C6'), 0.45, 'tri', 0.5, 0.22), 0.45)
    add(buf, tone(freq_from('E6'), 0.45, 'square', 0.5, 0.12), 0.45)
    return buf


def jingle_key():
    """Brilho curto de item-chave."""
    buf = []
    for i, n in enumerate(['E6', 'G6', 'B6', 'E7']):
        add(buf, tone(freq_from(n), 0.07, 'sine', 0.4, 0.20), i * 0.055)
    add(buf, tone(freq_from('B6'), 0.30, 'tri', 0.5, 0.16), 0.22)
    return buf


# ------------------------------------------------------------- ambiências
def ambient_noise(dur, vol, seed, rate=0.5):
    """Ruído suave e modulado para vento/água/murmúrio (loop curto)."""
    n = int(dur * SR)
    rnd = random.Random(seed)
    out = []
    last = 0.0
    for i in range(n):
        t = i / SR
        last = last * 0.985 + rnd.uniform(-1, 1) * 0.015
        env = 0.55 + 0.45 * math.sin(2 * math.pi * rate * t)
        out.append(last * env * vol)
    return out


def ambient_grass():
    buf = ambient_noise(1.5, 0.55, 101, 0.45)
    for start, n in [(0.18, 'E6'), (0.82, 'B6'), (1.22, 'G6')]:
        add(buf, tone(freq_from(n), 0.05, 'sine', 0.5, 0.05), start)
        add(buf, tone(freq_from(n), 0.04, 'sine', 0.5, 0.035), start + 0.08)
    return buf


def ambient_water():
    buf = ambient_noise(1.5, 0.5, 202, 0.35)
    for start, f0, f1 in [(0.15, 520, 780), (0.58, 420, 640), (1.05, 600, 900)]:
        add(buf, sweep(f0, f1, 0.10, 'sine', 0.5, 0.05), start)
    return buf


def ambient_cave():
    buf = []
    add(buf, tone(55, 1.5, 'sine', 0.5, 0.05), 0)
    add(buf, tone(82, 1.5, 'sine', 0.5, 0.03), 0)
    for start, n in [(0.22, 'E6'), (0.74, 'C6'), (1.18, 'G6')]:
        add(buf, tone(freq_from(n), 0.06, 'sine', 0.5, 0.055), start)
        add(buf, tone(freq_from(n), 0.10, 'sine', 0.5, 0.02), start + 0.07)
    return buf


def ambient_gym():
    buf = ambient_noise(1.5, 0.35, 303, 0.25)
    add(buf, tone(110, 1.5, 'tri', 0.5, 0.025), 0)
    for start in (0.35, 1.10):
        add(buf, tone(freq_from('A4'), 0.10, 'tri', 0.5, 0.03), start)
        add(buf, tone(freq_from('E5'), 0.12, 'tri', 0.5, 0.025), start + 0.10)
    return buf


# ------------------------------------------------------------------ efeitos
SKIP_SFX: set[str] = set()


def sfx(name, buf):
    if name[:-4] in SKIP_SFX:
        return
    save(name, buf, fade=0.002)


def make_sfx():
    # selecionar
    b = []
    add(b, tone(880, 0.04, 'square', 0.5, 0.25), 0)
    add(b, tone(1320, 0.06, 'square', 0.5, 0.22), 0.04)
    sfx('sfx_select.wav', b)

    # mover cursor
    b = []
    add(b, tone(660, 0.035, 'square', 0.5, 0.20), 0)
    sfx('sfx_move.wav', b)

    # encontro selvagem
    b = []
    for i, n in enumerate(['C5', 'E5', 'G5', 'C6', 'G5', 'E5', 'C5']):
        add(b, tone(freq_from(n), 0.09, 'square', 0.25, 0.22), i * 0.07)
    sfx('sfx_encounter.wav', b)

    # ataque (whoosh)
    b = []
    rnd = random.Random(21)
    n = int(0.16 * SR)
    for i in range(n):
        t = i / SR
        env = math.exp(-12 * t)
        b.append(rnd.uniform(-1, 1) * env * 0.35)
    add(b, tone(300, 0.12, 'saw', 0.5, 0.12), 0)
    sfx('sfx_attack.wav', b)

    # acerto
    b = []
    add(b, tone(180, 0.12, 'square', 0.5, 0.30), 0)
    rnd = random.Random(33)
    for i in range(int(0.10 * SR)):
        t = i / SR
        b[i] += rnd.uniform(-1, 1) * math.exp(-30 * t) * 0.25
    sfx('sfx_hit.wav', b)

    # crítico
    b = []
    add(b, tone(220, 0.06, 'square', 0.5, 0.30), 0)
    add(b, tone(330, 0.10, 'square', 0.25, 0.28), 0.05)
    add(b, tone(110, 0.16, 'square', 0.5, 0.20), 0.10)
    sfx('sfx_crit.wav', b)

    # desmaio
    b = []
    f = 520
    for i in range(14):
        add(b, tone(f, 0.05, 'square', 0.5, 0.22), i * 0.045)
        f *= 0.90
    sfx('sfx_faint.wav', b)

    # subir de nível
    b = []
    for i, n in enumerate(['C5', 'E5', 'G5', 'C6']):
        add(b, tone(freq_from(n), 0.10, 'square', 0.25, 0.24), i * 0.08)
    sfx('sfx_levelup.wav', b)

    # lançar esfera
    b = []
    rnd = random.Random(44)
    for i in range(int(0.28 * SR)):
        t = i / SR
        env = math.sin(math.pi * min(1, t / 0.28))
        b.append(rnd.uniform(-1, 1) * env * 0.18)
    add(b, tone(600, 0.18, 'tri', 0.5, 0.12), 0.02)
    sfx('sfx_throw.wav', b)

    # balanço/clique da esfera
    b = []
    add(b, tone(1200, 0.03, 'square', 0.5, 0.22), 0)
    add(b, tone(900, 0.04, 'square', 0.5, 0.18), 0.03)
    sfx('sfx_shake.wav', b)

    # captura concluída
    b = []
    for i, n in enumerate(['C5', 'E5', 'G5', 'C6', 'E6', 'G6']):
        add(b, tone(freq_from(n), 0.08, 'square', 0.25, 0.24), i * 0.07)
    add(b, tone(freq_from('C6'), 0.35, 'square', 0.5, 0.22), 0.42)
    sfx('sfx_capture.wav', b)

    # fuga da esfera
    b = []
    add(b, tone(300, 0.10, 'square', 0.5, 0.22), 0)
    add(b, tone(220, 0.12, 'square', 0.5, 0.22), 0.09)
    add(b, tone(160, 0.18, 'square', 0.5, 0.20), 0.19)
    sfx('sfx_fail.wav', b)

    # evolução
    b = []
    f = 400
    for i in range(18):
        add(b, tone(f, 0.06, 'square', 0.25, 0.20), i * 0.045)
        f *= 1.06
    sfx('sfx_evolve.wav', b)

    # cura
    b = []
    for i, n in enumerate(['F5', 'A5', 'C6', 'A5', 'F5', 'C6']):
        add(b, tone(freq_from(n), 0.08, 'sine', 0.5, 0.22), i * 0.07)
    sfx('sfx_heal.wav', b)

    # portal / troca de mapa
    b = []
    f = 700
    for i in range(10):
        add(b, tone(f, 0.03, 'saw', 0.5, 0.14), i * 0.025)
        f *= 0.92
    sfx('sfx_warp.wav', b)

    # alerta "!"
    b = []
    add(b, tone(1046, 0.06, 'square', 0.25, 0.26), 0)
    add(b, tone(1318, 0.10, 'square', 0.25, 0.24), 0.06)
    sfx('sfx_alert.wav', b)

    # compra
    b = []
    add(b, tone(1200, 0.05, 'square', 0.25, 0.24), 0)
    add(b, tone(1600, 0.09, 'square', 0.25, 0.22), 0.05)
    sfx('sfx_buy.wav', b)

    # moeda (compra/venda/prêmio)
    b = []
    add(b, tone(1568, 0.045, 'square', 0.25, 0.24), 0)
    add(b, tone(2093, 0.08, 'square', 0.25, 0.22), 0.045)
    sfx('sfx_coin.wav', b)

    # status
    b = []
    add(b, tone(520, 0.08, 'tri', 0.5, 0.22), 0)
    add(b, tone(390, 0.12, 'tri', 0.5, 0.20), 0.07)
    sfx('sfx_status.wav', b)


def make_battle_sfx():
    # acerto normal / super efetivo / pouco efetivo
    for name, f0, f1, vol, seed in [
        ('sfx_hit_normal.wav', 190, 150, 0.30, 33),
        ('sfx_hit_super.wav', 240, 90, 0.38, 34),
        ('sfx_hit_weak.wav', 150, 130, 0.22, 35),
    ]:
        b = []
        add(b, sweep(f0, f1, 0.13, 'square', 0.5, vol), 0)
        add(b, noise(0.11, vol * 0.7, 28, seed), 0)
        sfx(name, b)

    # esquiva / erro
    b = []
    add(b, sweep(700, 260, 0.20, 'saw', 0.5, 0.16), 0)
    add(b, noise(0.08, 0.08, 18, 41), 0.04)
    sfx('sfx_miss.wav', b)

    # atributo subir/descer
    b = []
    for i, n in enumerate(['C5', 'E5', 'G5', 'C6']):
        add(b, tone(freq_from(n), 0.06, 'square', 0.25, 0.22), i * 0.05)
    sfx('sfx_stat_up.wav', b)
    b = []
    for i, n in enumerate(['C6', 'G5', 'E5', 'C5']):
        add(b, tone(freq_from(n), 0.06, 'square', 0.25, 0.22), i * 0.05)
    sfx('sfx_stat_down.wav', b)

    # variante rara ("brilho"): arpejo cristalino ascendente
    b = []
    for i, n in enumerate(['E6', 'G#6', 'B6', 'E7', 'B6', 'G#6', 'E7']):
        add(b, tone(freq_from(n), 0.05, 'sine', 0.5, 0.18), i * 0.045)
    add(b, tone(freq_from('E7'), 0.28, 'sine', 0.5, 0.20), 0.32)
    sfx('sfx_shiny.wav', b)

    # status
    b = []
    add(b, sweep(300, 520, 0.18, 'tri', 0.5, 0.20), 0)
    add(b, noise(0.10, 0.06, 12, 51), 0.03)
    sfx('sfx_status_poison.wav', b)
    b = []
    add(b, noise(0.22, 0.18, 9, 52), 0)
    add(b, sweep(240, 120, 0.22, 'saw', 0.5, 0.12), 0)
    sfx('sfx_status_burn.wav', b)
    b = []
    for i in range(5):
        add(b, tone(1100 - i * 120, 0.035, 'square', 0.125, 0.18), i * 0.035)
    sfx('sfx_status_paralysis.wav', b)
    b = []
    for i, n in enumerate(['E5', 'D5', 'C5', 'G4']):
        add(b, tone(freq_from(n), 0.14, 'sine', 0.5, 0.16), i * 0.13)
    sfx('sfx_status_sleep.wav', b)
    b = []
    for i, n in enumerate(['E6', 'C6', 'G5', 'E6']):
        add(b, tone(freq_from(n), 0.08, 'tri', 0.5, 0.18), i * 0.07)
    sfx('sfx_status_freeze.wav', b)

    # HP baixo (bipe curto em loop)
    b = []
    add(b, tone(880, 0.06, 'square', 0.5, 0.18), 0)
    add(b, tone(660, 0.06, 'square', 0.5, 0.16), 0.10)
    sfx('sfx_low_hp.wav', b)

    # cura / poção / troca
    b = []
    for i, n in enumerate(['C6', 'E6', 'G6']):
        add(b, tone(freq_from(n), 0.10, 'sine', 0.5, 0.20), i * 0.07)
    sfx('sfx_heal.wav', b)
    b = []
    add(b, noise(0.18, 0.14, 10, 61), 0)
    add(b, tone(520, 0.10, 'tri', 0.5, 0.14), 0.05)
    sfx('sfx_switch.wav', b)

    # esfera: arremesso, abertura, balanço, clique, falha, sucesso
    b = []
    add(b, noise(0.26, 0.14, 8, 71), 0)
    add(b, sweep(500, 900, 0.20, 'tri', 0.5, 0.10), 0.02)
    sfx('sfx_ball_throw.wav', b)
    b = []
    add(b, sweep(300, 1000, 0.18, 'square', 0.25, 0.18), 0)
    add(b, noise(0.10, 0.10, 20, 72), 0.08)
    sfx('sfx_ball_open.wav', b)
    b = []
    add(b, tone(1000, 0.03, 'square', 0.5, 0.20), 0)
    add(b, tone(780, 0.04, 'square', 0.5, 0.16), 0.03)
    sfx('sfx_ball_shake.wav', b)
    b = []
    add(b, tone(1400, 0.03, 'square', 0.25, 0.24), 0)
    add(b, tone(1800, 0.05, 'square', 0.25, 0.18), 0.03)
    sfx('sfx_ball_click.wav', b)
    b = []
    add(b, sweep(700, 160, 0.30, 'saw', 0.5, 0.18), 0)
    add(b, noise(0.20, 0.12, 10, 73), 0.05)
    sfx('sfx_ball_break.wav', b)
    b = []
    for i, n in enumerate(['C5', 'E5', 'G5', 'C6', 'E6', 'G6']):
        add(b, tone(freq_from(n), 0.07, 'square', 0.25, 0.22), i * 0.06)
    sfx('sfx_ball_success.wav', b)

    # cursor / seleção / cancelar / erro
    b = []
    add(b, tone(1040, 0.025, 'square', 0.5, 0.16), 0)
    sfx('sfx_cursor.wav', b)
    b = []
    add(b, sweep(900, 620, 0.06, 'square', 0.5, 0.16), 0)
    add(b, tone(520, 0.05, 'square', 0.5, 0.14), 0.06)
    sfx('sfx_cancel.wav', b)
    b = []
    add(b, tone(180, 0.10, 'square', 0.5, 0.24), 0)
    add(b, tone(150, 0.12, 'square', 0.5, 0.20), 0.09)
    sfx('sfx_menu_error.wav', b)
    # salvar: confirmação ascendente curta + clique
    b = []
    add(b, tone(freq_from('E5'), 0.06, 'square', 0.5, 0.18), 0)
    add(b, tone(freq_from('A5'), 0.08, 'square', 0.5, 0.18), 0.06)
    add(b, tone(freq_from('C6'), 0.10, 'tri', 0.5, 0.14), 0.14)
    sfx('sfx_save.wav', b)

    # sons por categoria de golpe
    for name, wave, f0, f1, dur, vol in [
        ('sfx_move_contact.wav', 'square', 320, 180, 0.14, 0.16),
        ('sfx_move_fire.wav', 'saw', 240, 620, 0.22, 0.16),
        ('sfx_move_water.wav', 'tri', 520, 360, 0.20, 0.16),
        ('sfx_move_grass.wav', 'square', 440, 700, 0.18, 0.14),
        ('sfx_move_poison.wav', 'tri', 300, 520, 0.22, 0.14),
        ('sfx_move_ice.wav', 'sine', 900, 1400, 0.18, 0.16),
        ('sfx_move_status.wav', 'tri', 520, 380, 0.18, 0.14),
        ('sfx_move_quick.wav', 'square', 700, 260, 0.10, 0.14),
        ('sfx_move_multi.wav', 'square', 380, 240, 0.09, 0.14),
    ]:
        b = []
        add(b, sweep(f0, f1, dur, wave, 0.5, vol), 0)
        add(b, noise(dur * 0.5, vol * 0.35, 26, 81), 0)
        sfx(name, b)

    # fontes específicas para os tipos que antes reutilizavam contato/status
    for name, wave, f0, f1, dur, vol, seed in [
        ('sfx_move_electric.wav', 'square', 1400, 260, 0.12, 0.16, 91),
        ('sfx_move_rock.wav', 'saw', 150, 70, 0.20, 0.18, 92),
        ('sfx_move_ground.wav', 'saw', 90, 45, 0.28, 0.20, 93),
        ('sfx_move_flying.wav', 'tri', 900, 300, 0.16, 0.14, 94),
        ('sfx_move_psychic.wav', 'sine', 620, 1200, 0.26, 0.14, 95),
        ('sfx_move_bug.wav', 'square', 220, 520, 0.16, 0.12, 96),
        ('sfx_move_ghost.wav', 'sine', 300, 110, 0.30, 0.13, 97),
        ('sfx_move_dragon.wav', 'saw', 180, 900, 0.30, 0.18, 98),
        ('sfx_move_fighting.wav', 'square', 260, 110, 0.12, 0.18, 99),
    ]:
        b = []
        add(b, sweep(f0, f1, dur, wave, 0.5, vol), 0)
        add(b, noise(dur * 0.6, vol * 0.30, 22, seed), 0)
        sfx(name, b)


# Forma (timbre) do cry por tipo primário: onda, formante e ruído próprios.
TYPE_FORMS = {
    'fire':     {'wave': 'saw',    'harm': 2.0,  'decay': 1.15, 'noise': 0.12},
    'water':    {'wave': 'tri',    'harm': 1.5,  'decay': 0.90, 'noise': 0.06},
    'grass':    {'wave': 'square', 'harm': 1.25, 'decay': 1.00, 'noise': 0.08},
    'electric': {'wave': 'square', 'harm': 2.5,  'decay': 0.75, 'noise': 0.16},
    'rock':     {'wave': 'saw',    'harm': 0.75, 'decay': 1.35, 'noise': 0.18},
    'ground':   {'wave': 'saw',    'harm': 0.60, 'decay': 1.45, 'noise': 0.20},
    'normal':   {'wave': 'tri',    'harm': 1.0,  'decay': 1.00, 'noise': 0.05},
    'flying':   {'wave': 'sine',   'harm': 1.5,  'decay': 0.90, 'noise': 0.10},
    'ice':      {'wave': 'sine',   'harm': 2.2,  'decay': 0.80, 'noise': 0.12},
    'dragon':   {'wave': 'saw',    'harm': 2.0,  'decay': 1.30, 'noise': 0.16},
    'bug':      {'wave': 'square', 'harm': 1.8,  'decay': 0.85, 'noise': 0.10},
    'psychic':  {'wave': 'sine',   'harm': 2.4,  'decay': 0.95, 'noise': 0.05},
    'ghost':    {'wave': 'tri',    'harm': 1.2,  'decay': 1.20, 'noise': 0.14},
    'fighting': {'wave': 'saw',    'harm': 1.1,  'decay': 1.05, 'noise': 0.12},
    'poison':   {'wave': 'square', 'harm': 1.6,  'decay': 1.10, 'noise': 0.15},
}

# Cada estágio evolutivo inclina o pitch e a duração na direção do porte.
STAGE_PITCH = {0: 1.06, 1: 1.00, 2: 0.94}
STAGE_LENGTH = {0: 0.92, 1: 1.00, 2: 1.10}
# Limite de loop das trilhas (mantém o peso total do APK sob controle).
MAX_BGM_SECONDS = 19.0


def cry_form_for(sp):
    types = sp.get('types') or []
    return TYPE_FORMS.get(types[0] if types else 'normal', TYPE_FORMS['normal'])


def evolution_stages(species):
    """Profundidade de cada espécie na própria linha evolutiva (0, 1, 2).

    Evoluções por pedra podem ramificar: um mesmo destino pode ter mais de um
    pai. O estágio é a maior profundidade entre todos os caminhos (mesma regra
    do teste de contrato de áudio).
    """
    parents = {}
    for sp in species:
        for evo in sp.get('evolutions') or []:
            to = evo.get('to')
            if to:
                parents.setdefault(to, []).append(sp['id'])

    def depth_of(sid, seen):
        if sid in seen:
            return 0
        ps = parents.get(sid)
        if not ps:
            return 0
        return 1 + max(depth_of(p, seen | {sid}) for p in ps)

    return {sp['id']: depth_of(sp['id'], set()) for sp in species}


def cry_for(sp, stage=1):
    p = sp.get('cry') or {}
    form = cry_form_for(sp)
    base = float(p.get('base', 220)) * STAGE_PITCH.get(stage, 1.0)
    duty = float(p.get('duty', 0.5))
    sweep_to = float(p.get('sweep', 1.4))
    vib = float(p.get('vibrato', 12))
    dur = float(p.get('dur', 0.55)) * STAGE_LENGTH.get(stage, 1.0)
    wave = p.get('wave', form['wave'])
    b = []
    steps = 7
    for i in range(steps):
        f = base * (sweep_to ** (i / max(1, steps - 1)))
        wobble = 1 + 0.04 * math.sin(i * vib)
        add(b, tone(f * wobble, dur / steps, wave, duty, 0.22),
            i * dur / steps)
        # Camada de formante do tipo; ganha corpo nos estágios finais.
        add(b, tone(f * form['harm'], dur / steps, 'tri', 0.5,
                    0.05 + 0.02 * stage), i * dur / steps)
    add(b, noise(dur * 0.6, form['noise'], 6, int(base) + 5), 0)
    add(b, sweep(base * 0.8, base * sweep_to * 0.8, dur * 0.5, 'tri',
                 0.5, 0.10), 0)
    return b


def make_cries():
    path = os.path.join(BASE, '..', 'assets', 'data', 'species.json')
    with open(path, encoding='utf-8') as f:
        data = json.load(f)
    species = data.get('species', [])
    stages = evolution_stages(species)
    meta = {}
    for sp in species:
        stage = stages.get(sp['id'], 1)
        if sp.get('rarity') == 'legendary':
            stage = 2  # lendário sem linha evolutiva soa como forma final
        form = cry_form_for(sp)
        sfx('cry_%s.wav' % sp['id'], cry_for(sp, stage))
        meta['cry_%s' % sp['id']] = {'stage': stage, 'form': form['wave']}
    return meta


SFX_IDS = [
    # menus / mundo
    'sfx_select', 'sfx_move', 'sfx_cursor', 'sfx_cancel', 'sfx_menu_error',
    'sfx_save',
    'sfx_encounter', 'sfx_attack', 'sfx_hit', 'sfx_crit', 'sfx_faint',
    'sfx_warp', 'sfx_alert', 'sfx_buy', 'sfx_coin', 'sfx_switch',
    # acerto por efetividade / erro / atributo / status
    'sfx_hit_normal', 'sfx_hit_super', 'sfx_hit_weak', 'sfx_miss',
    'sfx_stat_up', 'sfx_stat_down', 'sfx_shiny', 'sfx_status',
    'sfx_status_poison', 'sfx_status_burn', 'sfx_status_paralysis',
    'sfx_status_sleep', 'sfx_status_freeze',
    # HP / cura / esfera / jingles curtos legados
    'sfx_low_hp', 'sfx_heal', 'sfx_levelup', 'sfx_evolve', 'sfx_capture',
    'sfx_throw', 'sfx_shake', 'sfx_fail',
    'sfx_ball_throw', 'sfx_ball_open', 'sfx_ball_shake', 'sfx_ball_click',
    'sfx_ball_break', 'sfx_ball_success',
    # golpes por categoria
    'sfx_move_contact', 'sfx_move_fire', 'sfx_move_water', 'sfx_move_grass',
    'sfx_move_poison', 'sfx_move_ice', 'sfx_move_status', 'sfx_move_quick',
    'sfx_move_multi', 'sfx_move_electric', 'sfx_move_rock', 'sfx_move_ground',
    'sfx_move_flying', 'sfx_move_psychic', 'sfx_move_bug', 'sfx_move_ghost',
    'sfx_move_dragon', 'sfx_move_fighting',
]

BGM_IDS = [
    'bgm_title', 'bgm_world', 'bgm_city', 'bgm_forest', 'bgm_cave',
    'bgm_league', 'bgm_legendary', 'bgm_center',
    'bgm_battle_wild', 'bgm_battle_trainer', 'bgm_battle_leader',
    'bgm_pallettown', 'bgm_cities2', 'bgm_celadon', 'bgm_cinnabar',
    'bgm_cinnabarmansion', 'bgm_dungeon1', 'bgm_gamecorner', 'bgm_gym',
    'bgm_lavender', 'bgm_oakslab', 'bgm_pokemontower', 'bgm_routes2',
    'bgm_routes3', 'bgm_routes4', 'bgm_safarizone', 'bgm_silphco',
    'bgm_ssanne', 'bgm_vermilion',
    'bgm_victory', 'bgm_victory_wild', 'bgm_victory_trainer',
    'bgm_victory_leader',
    'amb_battle_grass', 'amb_battle_water', 'amb_battle_cave', 'amb_battle_gym',
]

# Trilhas longas de exploração/batalha ganham intro + loop separados.
INTRO_BGM_IDS = {
    'bgm_title', 'bgm_world', 'bgm_city', 'bgm_forest', 'bgm_cave',
    'bgm_league', 'bgm_legendary', 'bgm_center',
    'bgm_battle_wild', 'bgm_battle_trainer', 'bgm_battle_leader',
    'bgm_pallettown', 'bgm_cities2', 'bgm_celadon', 'bgm_cinnabar',
    'bgm_cinnabarmansion', 'bgm_dungeon1', 'bgm_gamecorner', 'bgm_gym',
    'bgm_lavender', 'bgm_oakslab', 'bgm_pokemontower', 'bgm_routes2',
    'bgm_routes3', 'bgm_routes4', 'bgm_safarizone', 'bgm_silphco',
    'bgm_ssanne', 'bgm_vermilion',
}

JINGLE_IDS = [
    'jingle_levelup', 'jingle_evolution', 'jingle_capture',
    'jingle_defeat', 'jingle_heal', 'jingle_encounter', 'jingle_rare',
    'jingle_badge', 'jingle_key',
]

PRIORITY = {
    'sfx_hit_normal': 80, 'sfx_hit_super': 82, 'sfx_hit_weak': 78,
    'sfx_crit': 85, 'sfx_faint': 84, 'sfx_alert': 70,
    'sfx_encounter': 75, 'sfx_low_hp': 65, 'sfx_heal': 60,
    'sfx_coin': 45,
    'sfx_ball_throw': 60, 'sfx_ball_open': 62, 'sfx_ball_shake': 60,
    'sfx_ball_click': 66, 'sfx_ball_break': 64, 'sfx_ball_success': 68,
    'sfx_status': 55, 'sfx_status_poison': 55, 'sfx_status_burn': 55,
    'sfx_status_paralysis': 55, 'sfx_status_sleep': 55,
    'sfx_status_freeze': 55,
    'sfx_stat_up': 52, 'sfx_stat_down': 52, 'sfx_shiny': 88, 'sfx_miss': 50,
    'sfx_move_contact': 40, 'sfx_move_fire': 40, 'sfx_move_water': 40,
    'sfx_move_grass': 40, 'sfx_move_poison': 40, 'sfx_move_ice': 40,
    'sfx_move_status': 40, 'sfx_move_quick': 40, 'sfx_move_multi': 40,
    'sfx_move_electric': 40, 'sfx_move_rock': 40, 'sfx_move_ground': 40,
    'sfx_move_flying': 40, 'sfx_move_psychic': 40, 'sfx_move_bug': 40,
    'sfx_move_ghost': 40, 'sfx_move_dragon': 40, 'sfx_move_fighting': 40,
}


def write_manifest(cry_ids, cry_meta=None):
    cry_meta = cry_meta or {}

    def meta(asset, kind, rate):
        return {
            'asset': asset, 'kind': kind, 'format': 'ogg', 'codec': 'vorbis',
            'sampleRate': rate, 'channels': 1,
            'duration': round(DURATIONS.get(asset[:-4], 0.0), 3),
        }

    entries = {}
    for id in BGM_IDS:
        entry = {
            'loop': True, 'volume': 1.0, 'priority': 0, 'channel': 'bgm',
        }
        if id in INTRO_BGM_IDS:
            entry.update(meta(id + '_loop' + AUDIO_EXT, 'bgm', 16000))
            entry['intro'] = id + '_intro' + AUDIO_EXT
            entry['introDuration'] = round(
                DURATIONS.get(id + '_intro', 0.0), 3)
        else:
            entry.update(meta(id + AUDIO_EXT, 'bgm', SFX_SR if id.startswith('amb_') else 16000))
        entries[id] = entry
    for id in JINGLE_IDS:
        entries[id] = {
            **meta(id + AUDIO_EXT, 'jingle', SR),
            'loop': False, 'volume': 1.0, 'priority': 70,
            'channel': 'jingle',
        }
    for id in SFX_IDS:
        entries[id] = {
            **meta(id + AUDIO_EXT, 'sfx', SFX_SR),
            'loop': False, 'volume': 1.0,
            'priority': PRIORITY.get(id, 30), 'channel': 'sfx',
        }
    for id in cry_ids:
        entry = {
            **meta(id + AUDIO_EXT, 'cry', SFX_SR),
            'loop': False, 'volume': 1.0, 'priority': 90,
            'channel': 'cry',
        }
        entry.update(cry_meta.get(id, {}))
        entries[id] = entry
    with open(MANIFEST, 'w', encoding='utf-8') as f:
        json.dump({'version': 2, 'generatedBy': 'tools/generate_audio.py',
                   'entries': entries}, f, ensure_ascii=False, indent=2)
    print('manifesto:', len(entries), 'entradas')


def _preserved_gen1_entries():
    """Mantem os gritos fiéis se o pokered nao estiver disponivel."""
    if not os.path.exists(MANIFEST):
        return {}
    try:
        with open(MANIFEST, encoding='utf-8') as f:
            data = json.load(f)
    except (OSError, json.JSONDecodeError):
        return {}
    return {
        key: value
        for key, value in (data.get('entries') or {}).items()
        if value.get('source') == 'pokered'
    }


def _merge_manifest(entries):
    if not entries:
        return
    with open(MANIFEST, encoding='utf-8') as f:
        data = json.load(f)
    data.setdefault('entries', {}).update(entries)
    with open(MANIFEST, 'w', encoding='utf-8') as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
        f.write('\n')


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        '--pokered', default=os.environ.get('POKERED'),
        help='clone do pokered para regerar os gritos Gen 1',
    )
    args = parser.parse_args(argv)
    pokered = args.pokered
    if pokered and not os.path.isdir(os.path.join(pokered, 'audio', 'sfx')):
        raise SystemExit(f'pokered invalido: {pokered}')

    # Todo o diretório é gerado: limpa restos de execuções antigas, exceto o
    # áudio Gen 1 preservado quando nao ha pokered para regera-lo.
    preserved = _preserved_gen1_entries() if not pokered else {}
    keep = set()
    for entry in preserved.values():
        keep.add(entry.get('asset'))
        if entry.get('intro'):
            keep.add(entry['intro'])
    for stale in os.listdir(OUT):
        if stale.endswith(('.wav', '.ogg')) and stale not in keep:
            os.remove(os.path.join(OUT, stale))
    from render_music import ALL_TARGETS, JINGLE_TARGETS
    from render_sfx import JINGLE_SFX_TARGETS, SFX_TARGETS
    faithful = set(ALL_TARGETS)
    faithful_jingles = set(JINGLE_TARGETS) | set(JINGLE_SFX_TARGETS)
    skip_sfx = set(SFX_TARGETS)
    if not pokered:
        skip_sfx &= set(preserved)
    SKIP_SFX.clear()
    SKIP_SFX.update(skip_sfx)
    for name, fn in [
        ('bgm_title.wav', title),
        ('bgm_world.wav', world),
        ('bgm_city.wav', city),
        ('bgm_forest.wav', forest),
        ('bgm_cave.wav', cave),
        ('bgm_league.wav', league),
        ('bgm_legendary.wav', legendary),
        ('bgm_center.wav', center),
        ('bgm_victory.wav', victory),
        ('bgm_battle_wild.wav', battle_wild),
        ('bgm_battle_trainer.wav', battle_trainer),
        ('bgm_battle_leader.wav', battle_leader),
        ('bgm_victory_wild.wav', victory_wild),
        ('bgm_victory_trainer.wav', victory_trainer),
        ('bgm_victory_leader.wav', victory_leader),
        ('amb_battle_grass.wav', ambient_grass),
        ('amb_battle_water.wav', ambient_water),
        ('amb_battle_cave.wav', ambient_cave),
        ('amb_battle_gym.wav', ambient_gym),
    ]:
        base = name[:-4]
        if base in faithful and (pokered or base in preserved):
            continue
        buf = fn()
        normalize(buf)
        if base in INTRO_BGM_IDS:
            save_bgm_split(base, buf)
        else:
            save(name, buf, bits=8)
    for name, fn in [
        ('jingle_levelup.wav', jingle_levelup),
        ('jingle_evolution.wav', jingle_evolution),
        ('jingle_capture.wav', jingle_capture),
        ('jingle_defeat.wav', jingle_defeat),
        ('jingle_heal.wav', jingle_heal),
        ('jingle_encounter.wav', jingle_encounter),
        ('jingle_rare.wav', jingle_rare),
        ('jingle_badge.wav', jingle_badge),
        ('jingle_key.wav', jingle_key),
    ]:
        base = name[:-4]
        if base in faithful_jingles and (pokered or base in preserved):
            continue
        buf = fn()
        normalize(buf, 0.85)
        save(name, buf, fade=0.01)
    at_rate(SFX_SR, make_sfx)
    at_rate(SFX_SR, make_battle_sfx)
    cry_meta = at_rate(SFX_SR, make_cries)
    species_path = os.path.join(BASE, '..', 'assets', 'data', 'species.json')
    with open(species_path, encoding='utf-8') as f:
        species = json.load(f).get('species', [])
    cry_ids = ['cry_%s' % sp['id'] for sp in species]
    encode_ogg()
    write_manifest(cry_ids, cry_meta)
    if preserved:
        _merge_manifest(preserved)
    if pokered:
        from render_cries import render_gen1_cries
        from render_music import render_targets as render_music_targets
        from render_sfx import render_sfx_targets
        render_gen1_cries(pokered, OUT, MANIFEST)
        render_music_targets(pokered, OUT, MANIFEST)
        render_sfx_targets(pokered, OUT, MANIFEST)
    print('Áudio gerado em', os.path.abspath(OUT))


if __name__ == '__main__':
    main()
