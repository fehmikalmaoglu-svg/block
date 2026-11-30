"""Jöle Blok sesleri: bütün efektleri ve müziği sıfırdan sentezler (özgün, telifsiz).

    python tests/tools/make_audio.py assets/audio

numpy, scipy ve ffmpeg (libvorbis) gerekir. Çıktı: <klasör>/*.ogg
Ses dili: şeker dükkanı. Yumuşak "bloop"lar, marimba ve çan tınıları, sert ya da gürültülü ses yok.
"""
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np
from scipy.signal import lfilter

SR = 44100
RNG = np.random.default_rng(7)


# ------------------------------------------------------------------ temel parçalar

def t_of(dur):
    return np.arange(int(dur * SR)) / SR


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def env(dur, attack=0.004, decay=0.2):
    """Hızlı atak + üstel sönüm."""
    t = t_of(dur)
    a = np.clip(t / attack, 0, 1)
    return a * np.exp(-t / decay)


def sweep(f0, f1, dur, shape=2.0):
    """f0 -> f1 frekans kayması (üstel eğri); faz biriktirilerek."""
    t = t_of(dur)
    k = (t / dur) ** (1 / shape)
    f = f0 * (f1 / f0) ** k
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def marimba(f, dur=0.6, decay=0.35):
    t = t_of(dur)
    s = np.sin(2 * np.pi * f * t) * np.exp(-t / decay)
    s += 0.35 * np.sin(2 * np.pi * f * 4.0 * t) * np.exp(-t / 0.05)
    s += 0.15 * np.sin(2 * np.pi * f * 10.0 * t) * np.exp(-t / 0.015)
    return s * np.clip(t / 0.002, 0, 1)


def bell(f, dur=1.0, decay=0.45, index=2.2):
    """FM çan: parlak ama yumuşak."""
    t = t_of(dur)
    mod = index * np.exp(-t / (decay * 0.5)) * np.sin(2 * np.pi * f * 3.5 * t)
    s = np.sin(2 * np.pi * f * t + mod) * np.exp(-t / decay)
    return s * np.clip(t / 0.003, 0, 1)


def pluck(f, dur=0.4, decay=0.18):
    t = t_of(dur)
    tri = 2 / np.pi * np.arcsin(np.sin(2 * np.pi * f * t))
    s = 0.7 * tri + 0.3 * np.sin(2 * np.pi * f * 2 * t)
    return lowpass(s * np.exp(-t / decay) * np.clip(t / 0.003, 0, 1), 2500)


def lowpass(x, cutoff):
    a = np.exp(-2 * np.pi * cutoff / SR)
    return lfilter([1 - a], [1, -a], x)


def noise(dur):
    return RNG.uniform(-1, 1, int(dur * SR))


def mix(length, *parts):
    """parts: (başlangıç_sn, sinyal, kazanç)"""
    out = np.zeros(int(length * SR))
    for start, sig, gain in parts:
        i = int(start * SR)
        n = min(len(sig), len(out) - i)
        if n > 0:
            out[i:i + n] += sig[:n] * gain
    return out


def finish(x, peak_db=-3.0, fade=0.01):
    n = int(fade * SR)
    if n and len(x) > n:
        x[-n:] *= np.linspace(1, 0, n)
    p = np.max(np.abs(x)) or 1.0
    return x / p * 10 ** (peak_db / 20)


# ------------------------------------------------------------------ efektler

def sfx_pickup():
    s = sweep(380, 920, 0.09) * env(0.09, 0.003, 0.05)
    return finish(mix(0.12, (0, s, 1.0)), -6)


def sfx_place():
    # jöle "plop": aşağı kayan yumuşak ton + minik tık
    s = sweep(330, 120, 0.16, 1.5) * env(0.16, 0.002, 0.07)
    tick = lowpass(noise(0.015), 3000) * env(0.015, 0.001, 0.004)
    wob = np.sin(2 * np.pi * 9 * t_of(0.16))
    return finish(mix(0.2, (0, s * (1 + 0.15 * wob), 1.0), (0, tick, 0.5)), -4)


def sfx_spawn():
    s = sweep(700, 1500, 0.05) * env(0.05, 0.002, 0.025)
    return finish(mix(0.07, (0, s, 1.0)), -10)


def sfx_invalid():
    # "ı-ıh": iki pes, endişeli bloop
    a = sweep(260, 220, 0.12) * env(0.12, 0.004, 0.06)
    b = sweep(220, 165, 0.16) * env(0.16, 0.004, 0.08)
    return finish(mix(0.34, (0, a, 1.0), (0.14, b, 1.0)), -6)


def sfx_clear():
    # parlak marimba arpeji + pırıltı; kombo arttıkça oyunda tizleşir
    notes = [72, 76, 79, 84]
    parts = [(i * 0.045, marimba(midi(n), 0.5, 0.22), 0.8) for i, n in enumerate(notes)]
    parts += [(0.12 + i * 0.03, bell(midi(96 + (i % 3) * 3), 0.3, 0.08, 1.2), 0.15) for i in range(5)]
    return finish(mix(0.7, *parts), -3)


def sfx_praise():
    notes = [67, 72, 76, 79, 84]
    parts = [(i * 0.07, bell(midi(n), 0.9, 0.35), 0.7) for i, n in enumerate(notes)]
    parts += [(0.35, marimba(midi(n), 0.7, 0.4), 0.5) for n in (72, 76, 79)]
    return finish(mix(1.2, *parts), -3)


def sfx_board_clear():
    up = [60, 64, 67, 72, 76, 79, 84, 88]
    parts = [(i * 0.05, marimba(midi(n), 0.5, 0.25), 0.6) for i, n in enumerate(up)]
    parts += [(0.42, bell(midi(n), 1.3, 0.6), 0.45) for n in (72, 76, 79, 84)]
    parts += [(0.42 + i * 0.04, bell(midi(98 + (i * 5) % 9), 0.25, 0.06, 1.0), 0.12) for i in range(14)]
    return finish(mix(1.8, *parts), -2)


def sfx_theme():
    # sihirli geçiş: yükselen süzgeçli hışırtı + çan glissandosu
    d = 1.2
    t = t_of(d)
    hiss = lowpass(noise(d), 1800) * np.sin(np.pi * t / d) ** 2
    parts = [(0, hiss, 0.35)]
    parts += [(i * 0.06, bell(midi(n), 0.6, 0.25), 0.4) for i, n in enumerate([72, 74, 76, 79, 81, 84, 86, 88, 91])]
    parts += [(0.6, bell(midi(n), 1.0, 0.5), 0.35) for n in (79, 84, 88)]
    return finish(mix(1.8, *parts), -3)


def sfx_game_over():
    notes = [(0, 67), (0.28, 64), (0.56, 60), (0.84, 55)]
    parts = [(s, marimba(midi(n), 0.9, 0.45), 0.8) for s, n in notes]
    wob = sweep(196, 150, 0.9, 1.2) * env(0.9, 0.02, 0.35)
    parts.append((0.84, wob, 0.35))
    return finish(mix(2.0, *parts), -4)


def sfx_record():
    seq = [(0, 72), (0.1, 76), (0.2, 79), (0.3, 84), (0.55, 79), (0.65, 84)]
    parts = [(s, bell(midi(n), 0.8, 0.3), 0.6) for s, n in seq]
    parts += [(0.8, bell(midi(n), 1.6, 0.8), 0.4) for n in (72, 76, 79, 84, 88)]
    parts += [(0.8 + i * 0.05, bell(midi(100 + (i * 7) % 8), 0.2, 0.05, 1.0), 0.1) for i in range(16)]
    return finish(mix(2.6, *parts), -2)


def sfx_click():
    s = sweep(600, 1000, 0.04) * env(0.04, 0.001, 0.018)
    return finish(mix(0.06, (0, s, 1.0)), -8)


def sfx_tick():
    # skor sayarken tık: kısa, yumuşak marimba vuruşu (oyunda perdesi yükseltilir)
    return finish(mix(0.09, (0, marimba(midi(84), 0.09, 0.03), 1.0)), -9)


def sfx_score_done():
    # sayı durunca parlak "ding"
    parts = [(0, bell(midi(88), 0.9, 0.35), 0.8), (0.0, marimba(midi(76), 0.6, 0.25), 0.5),
             (0.05, bell(midi(95), 0.5, 0.15, 1.2), 0.25)]
    return finish(mix(1.0, *parts), -4)


# ------------------------------------------------------------------ müzik

def music_loop():
    """96 BPM, 8 ölçülük neşeli döngü (C majör): marimba ezgi, yumuşak akor, bas, hafif shaker."""
    bpm = 96
    beat = 60 / bpm
    bars = 8
    length = bars * 4 * beat
    chords = [  # ölçü başına akor (MIDI)
        (48, [60, 64, 67]), (45, [57, 60, 64]), (41, [57, 60, 65]), (43, [59, 62, 67]),
        (48, [60, 64, 67]), (45, [57, 60, 64]), (41, [57, 60, 65]), (43, [59, 62, 65]),
    ]
    # ezgi: (vuruş, süre, nota)  — 8 ölçü × 4 vuruş
    mel = [
        (0, 1, 76), (1, .5, 79), (1.5, .5, 76), (2, 1, 72), (3, 1, 74),
        (4, 1, 72), (5, .5, 76), (5.5, .5, 72), (6, 2, 69),
        (8, 1, 69), (9, .5, 72), (9.5, .5, 77), (10, 1, 76), (11, 1, 74),
        (12, 1.5, 74), (13.5, .5, 71), (14, 2, 79),
        (16, 1, 76), (17, .5, 79), (17.5, .5, 84), (18, 1, 83), (19, 1, 79),
        (20, 1, 81), (21, .5, 79), (21.5, .5, 76), (22, 2, 72),
        (24, 1, 77), (25, .5, 76), (25.5, .5, 74), (26, 1, 72), (27, 1, 69),
        (28, 1, 71), (29, 1, 74), (30, 2, 72),
    ]
    parts = []
    for b, (bass, chord) in enumerate(chords):
        t0 = b * 4 * beat
        parts.append((t0, marimba(midi(bass), 1.2, 0.5), 0.55))
        parts.append((t0 + 2 * beat, marimba(midi(bass + 7), 1.0, 0.45), 0.4))
        for off in (1, 2.5, 3):
            for n in chord:
                parts.append((t0 + off * beat, pluck(midi(n), 0.5, 0.16), 0.11))
        for e in range(8):
            h = lowpass(noise(0.03), 6000) - lowpass(noise(0.03), 1500)
            parts.append((t0 + e * beat / 2, h * env(0.03, 0.001, 0.008), 0.06 if e % 2 else 0.03))
    for b, d, n in mel:
        parts.append((b * beat, marimba(midi(n), max(0.5, d * beat + 0.3), 0.32), 0.42))
        parts.append((b * beat, bell(midi(n + 12), 0.4, 0.12, 0.8), 0.05))
    out = mix(length + 2.0, *parts)
    # kesintisiz döngü: kuyruğu başa ekle
    n = int(length * SR)
    tail = out[n:]
    out = out[:n]
    out[:len(tail)] += tail
    return finish(out, -7, fade=0)


# ------------------------------------------------------------------ yazma

def write_ogg(path, x, quality):
    pcm = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as f:
        tmp = f.name
    with wave.open(tmp, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", str(quality), path], check=True)
    os.remove(tmp)
    print(f"{os.path.basename(path):18s} {len(x) / SR:5.2f} sn  {os.path.getsize(path) / 1024:6.1f} KB")


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else "assets/audio"
    os.makedirs(out, exist_ok=True)
    sfx = {
        "pickup": sfx_pickup, "place": sfx_place, "spawn": sfx_spawn, "invalid": sfx_invalid,
        "clear": sfx_clear, "praise": sfx_praise, "board_clear": sfx_board_clear, "theme": sfx_theme,
        "game_over": sfx_game_over, "record": sfx_record, "click": sfx_click,
        "tick": sfx_tick, "score_done": sfx_score_done,
    }
    for name, fn in sfx.items():
        write_ogg(os.path.join(out, f"sfx_{name}.ogg"), fn(), 4)
    write_ogg(os.path.join(out, "music_candy.ogg"), music_loop(), 3)


if __name__ == "__main__":
    main()
