"""Plays the title theme into a file (specs/title-screen T9): harp, low strings, a voice without words
and small bells, over wind on a lake. Dark and slow, in D minor with a flat second that never feels
quite safe, and tuned a little sour, like an old music box. Made from nothing but maths: no samples.

    pip install numpy scipy soundfile
    python3 tools/audio/title_theme.py

Writes assets/sounds/music/title_theme.ogg (a loop of 96 s without a seam) and three short sounds.
"""
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal

OUT = Path(__file__).resolve().parent.parent.parent / "assets/sounds/music"
SR = 44100
BEAT = 1.0                 # 60 beats a minute, four to a bar, 24 bars
LOOP = int(96 * SR)
rng = np.random.default_rng(9)
NOTE = {n: i for i, n in enumerate(["C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B"])}


def hz(name):
    return 440.0 * 2 ** ((NOTE[name[:-1]] - 9 + 12 * (int(name[-1]) - 4)) / 12)


def noise(n):
    return rng.normal(size=n)


def band(x, lo, hi, order=2):
    return signal.sosfilt(signal.butter(order, [lo, hi], "band", fs=SR, output="sos"), x)


def low(x, hi, order=2):
    return signal.sosfilt(signal.butter(order, hi, fs=SR, output="sos"), x)


def env(n, up, down):
    t = np.arange(n) / SR
    total = n / SR
    return np.clip(t / up, 0, 1) ** 1.5 * np.clip((total - t) / down, 0, 1) ** 1.5


def harp(f, seconds=5.0, bright=0.5):
    """A plucked string (Karplus-Strong), with the soft body of a small harp."""
    f *= 2 ** (rng.normal() * 4 / 1200)
    n, period = int(seconds * SR), SR / f
    whole = int(period - 0.5); frac = period - 0.5 - whole
    burst = low(noise(whole + 2), 900 + 5200 * bright)
    # Plucked nearer the end of the string, which hollows the tone.
    burst = burst - 0.7 * np.roll(burst, int(whole * 0.21))
    x = np.zeros(n); x[:whole + 2] = burst
    damp = 0.5 ** (1 / (f * (1.1 + 300 / f)))
    a = np.zeros(whole + 3); a[0] = 1
    a[whole] -= damp * 0.5 * (1 - frac); a[whole + 1] -= damp * 0.5; a[whole + 2] -= damp * 0.5 * frac
    y = signal.lfilter([1], a, x)
    y = y + 0.5 * band(y, 180, 420)
    y *= np.minimum(1, (n - np.arange(n)) / (0.4 * SR))
    return y / np.abs(y).max()


def strings(f, seconds):
    """Five bowed strings that don't quite agree."""
    n = int(seconds * SR); t = np.arange(n) / SR; out = np.zeros(n)
    for k in range(5):
        vib = 1 + 0.0025 * np.sin(2 * np.pi * (4.6 + 0.3 * k) * t + k * 2) * np.clip(t / 1.5, 0, 1)
        phase = np.cumsum(f * 2 ** (rng.normal() * 7 / 1200) * vib) / SR
        out += 2 * (phase % 1) - 1
    out = low(out, min(f * 5, 2400)) + 0.05 * band(noise(n), f * 2, min(f * 9, 9000))
    return out * env(n, 1.6, 2.2) / 5


def voice(f, seconds, vowel=0):
    """One person singing "ah" or "oo" far away."""
    n = int(seconds * SR); t = np.arange(n) / SR
    vib = 1 + 0.008 * np.sin(2 * np.pi * 5.1 * t) * np.clip((t - 0.5) / 1.2, 0, 1)
    slide = 2 ** (-0.9 * np.exp(-t * 9) / 12)
    phase = np.cumsum(f * vib * slide) / SR
    src = sum(np.sin(2 * np.pi * phase * k) / k ** 1.35 for k in range(1, 26) if f * k < 9000)
    src = src + 0.05 * band(noise(n), 800, 6000)
    forms = [[(700, 110, 1.0), (1150, 120, 0.5), (2800, 200, 0.16)], [(340, 80, 1.0), (760, 100, 0.35), (2500, 220, 0.07)]][vowel]
    out = sum(g * signal.sosfilt(signal.butter(1, [c - w, c + w], "band", fs=SR, output="sos"), src) for c, w, g in forms)
    return out * env(n, 0.5, 0.9) / np.abs(out).max()


def bell(f, seconds=7.0):
    t = np.arange(int(seconds * SR)) / SR
    return sum(g * np.sin(2 * np.pi * f * r * t + r) * np.exp(-t * d) for r, g, d in [(0.5, 0.35, 0.5), (1, 1, 0.8), (1.19, 0.5, 1.1), (1.5, 0.25, 1.4), (2.0, 0.6, 1.7), (2.74, 0.3, 2.6), (3.76, 0.18, 4)]) / 2.6


class Mix:
    """Two channels that wrap round, so the tail of the last note rings into the first bar."""
    def __init__(self, n):
        self.dry, self.wet = np.zeros((n, 2)), np.zeros((n, 2))

    def add(self, sound, at, gain, pan=0.0, room=0.5):
        n = len(self.dry)
        where = (int(at * SR) + np.arange(len(sound))) % n
        both = np.stack([sound * np.cos((pan + 1) * np.pi / 4), sound * np.sin((pan + 1) * np.pi / 4)], 1) * gain
        np.add.at(self.dry, where, both * (1 - room * 0.5))
        np.add.at(self.wet, where, both * room)

    def finish(self, peak=0.8, room_seconds=5.5):
        """A stone hall under a hill: noise that dies away, convolved round the loop."""
        n = len(self.dry); m = min(int(room_seconds * SR), n); t = np.arange(m) / SR
        out = self.dry.copy()
        for c in range(2):
            ir = low(noise(m), 4200) * np.exp(-t * 6.9 / room_seconds) * np.clip(t / 0.03, 0, 1)
            ir = signal.sosfilt(signal.butter(1, 140, "high", fs=SR, output="sos"), ir)
            ir /= np.sqrt((ir ** 2).sum())
            pad = np.zeros(n); pad[:m] = ir
            out[:, c] += np.fft.irfft(np.fft.rfft(self.wet[:, c]) * np.fft.rfft(pad), n) * 0.85
        return out / np.abs(out).max() * peak


def theme():
    mix = Mix(LOOP)
    bars = ["Dm", "Dm", "Bb", "Bb", "Gm", "Gm", "Eb", "Dm", "Dm", "F", "Bb", "Gm", "Eb", "Eb", "A", "A",
            "Dm", "C", "Bb", "F", "Gm", "Eb", "Dm", "Dm"]
    roll = {"Dm": ["D3", "A3", "D4", "F4", "A4", "F4", "D4", "A3"], "Bb": ["Bb2", "F3", "Bb3", "D4", "F4", "D4", "Bb3", "F3"],
            "Gm": ["G2", "D3", "G3", "Bb3", "D4", "Bb3", "G3", "D3"], "Eb": ["Eb3", "Bb3", "Eb4", "G4", "Bb4", "G4", "Eb4", "Bb3"],
            "F": ["F2", "C3", "F3", "A3", "C4", "A3", "F3", "C3"], "A": ["A2", "E3", "A3", "D4", "E4", "Db4", "A3", "E3"],
            "C": ["C3", "G3", "C4", "E4", "G4", "E4", "C4", "G3"]}
    bass = {"Dm": ("D2", "A2"), "Bb": ("Bb1", "F2"), "Gm": ("G1", "D2"), "Eb": ("Eb2", "Bb2"), "F": ("F1", "C2"), "A": ("A1", "E2"), "C": ("C2", "G2")}
    for b, chord in enumerate(bars):
        at = b * 4 * BEAT
        full = b >= 8
        for i, n in enumerate(roll[chord]):
            if not full and i in (3, 5, 6) and b % 2:
                continue
            mix.add(harp(hz(n), 4.5, 0.35 + 0.3 * (i == 0)), at + i * 0.5 * BEAT + rng.normal() * 0.012 + 0.02, (0.17 if i else 0.24) * (0.8 + 0.2 * full), -0.35 + i * 0.09, 0.6)
        if b == 0 or bars[b - 1] != chord or b in (8, 16):
            run = 1
            while b + run < len(bars) and bars[b + run] == chord and b + run not in (8, 16):
                run += 1
            for i, n in enumerate(bass[chord]):
                mix.add(strings(hz(n), run * 4 * BEAT + 1.8), at - 0.5, [0.34, 0.2][i] * (0.75 if b < 8 else 1), [-0.15, 0.3][i], 0.55)
            if full:
                for i, n in enumerate(roll[chord][2:5]):
                    mix.add(strings(hz(n), run * 4 * BEAT + 1.8), at - 0.5, 0.085 if b < 16 else 0.12, -0.5 + i * 0.5, 0.75)
    # The tune: a lament that climbs, slips onto the flat second and comes home. (bar, beat, note, beats)
    tune = [(8, 0, "A4", 3), (8, 3, "G4", 1), (9, 0, "A4", 2), (9, 2, "C5", 2), (10, 0, "D5", 3), (10, 3, "C5", 1), (11, 0, "Bb4", 2), (11, 2, "G4", 2),
            (12, 0, "Bb4", 3), (12, 3, "A4", 1), (13, 0, "G4", 4), (14, 0, "E4", 2), (14, 2, "G4", 2), (15, 0, "A4", 4),
            (16, 0, "D5", 3), (16, 3, "E5", 1), (17, 0, "E5", 2), (17, 2, "C5", 2), (18, 0, "D5", 2), (18, 2, "F5", 2), (19, 0, "C5", 4),
            (20, 0, "Bb4", 2), (20, 2, "D5", 2), (21, 0, "Eb5", 3), (21, 3, "Db5", 1), (22, 0, "D5", 6)]
    for bar, beat, n, beats in tune:
        at = (bar * 4 + beat) * BEAT
        mix.add(voice(hz(n), beats * BEAT + 0.55, 0 if bar >= 16 else 1), at - 0.06, 0.2 if bar >= 16 else 0.15, 0.1, 0.95)
        if bar >= 16:
            mix.add(voice(hz(n) / 2, beats * BEAT + 0.6, 1), at, 0.09, -0.4, 0.95)
    for bar, n in [(0, "D5"), (3, "A5"), (6, "Eb5"), (8, "D4"), (12, "Bb4"), (16, "D4"), (19, "A5"), (22, "Eb5")]:
        mix.add(bell(hz(n) * 2 ** (-14 / 1200)), bar * 4 * BEAT + (0 if n.endswith("4") else 2), 0.12 if n.endswith("4") else 0.05, 0.5, 0.9)
    # A drum made of hide, felt more than heard, in the last third.
    for bar in range(8, 24):
        for beat, g in [(0, 1), (2.5, 0.45)]:
            t = np.arange(int(1.4 * SR)) / SR
            mix.add(np.sin(2 * np.pi * (46 * t + 9 * (1 - np.exp(-t * 22)) / 2)) * np.exp(-t * 4.5), (bar * 4 + beat) * BEAT, 0.3 * g * (0.6 if bar < 16 else 1), 0, 0.4)
    # Wind over water. Built from waves that fit the loop a whole number of times, so it has no seam.
    spectrum = np.fft.rfft(noise(LOOP)); f = np.fft.rfftfreq(LOOP, 1 / SR)
    for side, centre in [(-0.7, 330), (0.7, 420)]:
        air = np.fft.irfft(spectrum * np.exp(-((np.log(np.maximum(f, 1)) - np.log(centre)) / 0.7) ** 2) * np.exp(1j * centre * f / 90), LOOP)
        t = np.arange(LOOP) / LOOP
        gust = 0.55 + 0.3 * np.sin(2 * np.pi * (5 * t + side)) + 0.15 * np.sin(2 * np.pi * (13 * t - side))
        mix.add(air / np.abs(air).max() * gust, 0, 0.10, side, 0.2)
    return mix.finish()


def stinger(kind):
    """Short sounds for the screens: the flight begins, a hero steps forward, the door opens."""
    mix = Mix(int({"flight": 7, "choose": 3, "enter": 6}[kind] * SR))
    if kind == "flight":
        n = int(5 * SR); t = np.arange(n) / SR
        rush = band(noise(n), 200, 1400) * np.exp(-((t - 2.6) / 1.1) ** 2)
        mix.add(rush / np.abs(rush).max(), 0, 0.5, 0, 0.6)
        mix.add(bell(hz("D3"), 6), 0.02, 0.9, 0, 0.7)
        for i, n_ in enumerate(["D4", "F4", "A4", "D5", "F5", "A5", "D6"]):
            mix.add(harp(hz(n_), 3, 0.6), 0.5 + i * 0.5, 0.35, -0.6 + i * 0.2, 0.8)
    elif kind == "choose":
        mix.add(bell(hz("D5"), 2.6), 0, 0.5, 0.1, 0.7)
        for i, n_ in enumerate(["D3", "A3", "D4"]):
            mix.add(harp(hz(n_), 2.4, 0.5), i * 0.05, 0.6, 0, 0.6)
    else:
        for i, n_ in enumerate(["D2", "A2", "D3", "F4", "A4", "D5"]):
            mix.add(strings(hz(n_), 4.6), 0, 0.4 if i < 3 else 0.2, -0.5 + i * 0.2, 0.7)
        mix.add(voice(hz("D5"), 3.6), 0.3, 0.4, 0, 0.95); mix.add(bell(hz("D3"), 5), 1.1, 0.9, 0, 0.7)
    return mix.finish(0.75, 2.4)


OUT.mkdir(parents=True, exist_ok=True)
whole = theme()
# The very first and last samples must meet: this is the seam a loop would click on.
step = np.abs(np.diff(whole, axis=0)).max(); seam = np.abs(whole[0] - whole[-1]).max()
print("loop seam %.4f against a normal step of up to %.4f" % (seam, step), "loudness", 20 * np.log10(np.sqrt((whole ** 2).mean())))
for name, sound in [("title_theme", whole), *[("title_" + k, stinger(k)) for k in ("flight", "choose", "enter")]]:
    with sf.SoundFile(str(OUT / (name + ".ogg")), "w", SR, 2, format="OGG", subtype="VORBIS") as file:
        for i in range(0, len(sound), SR):       # one go crashes libsndfile on long files
            file.write(sound[i:i + SR])
    print(name, (OUT / (name + ".ogg")).stat().st_size // 1024, "KB")
