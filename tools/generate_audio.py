#!/usr/bin/env python3
"""Gera a trilha e os efeitos sonoros originais do GPMON (WAV, stdlib apenas).

Chiptune monofônico por trilhas mixadas: melodia (square), harmonia/baixo
(triangle) e percussão (ruído). Tudo original, sem samples de terceiros.

Uso: python3 tools/generate_audio.py
Saída: assets/audio/*.wav
"""
import math
import os
import random
import struct
import wave

SR = 22050
BASE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(BASE, '..', 'assets', 'audio')
os.makedirs(OUT, exist_ok=True)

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


def save(name, buf, fade=0.006):
    n = len(buf)
    f = int(fade * SR)
    for i in range(min(f, n)):
        g = i / f
        buf[i] *= g
        buf[n - 1 - i] *= g
    path = os.path.join(OUT, name)
    with wave.open(path, 'w') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        frames = bytearray()
        for v in buf:
            s = int(max(-1.0, min(1.0, v)) * 32767)
            frames += struct.pack('<h', s)
        w.writeframes(frames)
    print(f'{name}: {n / SR:.1f}s')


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


# ------------------------------------------------------------------ efeitos
def sfx(name, buf):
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

    # status
    b = []
    add(b, tone(520, 0.08, 'tri', 0.5, 0.22), 0)
    add(b, tone(390, 0.12, 'tri', 0.5, 0.20), 0.07)
    sfx('sfx_status.wav', b)


def main():
    for name, fn in [
        ('bgm_title.wav', title),
        ('bgm_world.wav', world),
        ('bgm_route.wav', route),
        ('bgm_battle.wav', battle),
        ('bgm_center.wav', center),
        ('bgm_victory.wav', victory),
    ]:
        buf = fn()
        normalize(buf)
        save(name, buf)
    make_sfx()
    print('Áudio gerado em', os.path.abspath(OUT))


if __name__ == '__main__':
    main()
