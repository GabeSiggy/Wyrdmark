#!/usr/bin/env python3
"""Makes Dorcha's sounds (specs/wispmire-hollow/dorcha.md) from plain waves and noise. Nothing to licence.
  python3 tools/audio/mare_sounds.py assets/sounds      (needs numpy and scipy)
"""
import sys
import numpy as np
from scipy.signal import butter, sosfilt
from scipy.io import wavfile

SR = 44100
rng = np.random.default_rng(23)


def filt(x, kind, hz, order=2):
    return sosfilt(butter(order, hz, kind, fs=SR, output="sos"), x)


def scream(seconds):
    """A whinny: a high tone that falls and shakes, through a rough throat."""
    n = int(seconds * SR)
    t = np.arange(n) / n
    f = 1050 * np.exp(-1.25 * t) * (1 + 0.16 * np.sin(2 * np.pi * (9 + 4 * t) * t * seconds) * np.minimum(t * 4, 1))
    p = np.cumsum(f) / SR
    raw = 2 * (p % 1) - 1 + 0.5 * np.sin(np.pi * p) + rng.normal(size=n) * 0.35
    out = sum(g * filt(raw, "bandpass", [c * 0.8, c * 1.25]) for c, g in [(700, 1.0), (1500, 0.8), (2900, 0.4)])
    return out * np.minimum(t / 0.05, 1) * (1 - t) ** 0.8


def snort():
    n = int(0.55 * SR)
    t = np.arange(n) / SR
    flap = 0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 27 * t))
    return filt(rng.normal(size=n), "bandpass", [180, 1500]) * flap * np.minimum(t / 0.02, 1) * np.exp(-t / 0.16)


def hoof():
    """A hoof in shallow water: a thud, then the splash."""
    n = int(0.45 * SR)
    t = np.arange(n) / SR
    thud = np.sin(2 * np.pi * np.cumsum(44 + 66 * np.exp(-t / 0.02)) / SR) * np.exp(-t / 0.07)
    wet = filt(rng.normal(size=n), "bandpass", [500, 4200]) * np.minimum(t / 0.03, 1) * np.exp(-t / 0.1)
    return thud + 0.5 * wet


def room(x, seconds, wet):
    n = int(seconds * SR)
    tail = filt(rng.normal(size=n), "lowpass", 2600) * np.exp(-np.arange(n) / (SR * seconds * 0.24))
    size = len(x) + n
    wetted = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(tail, size), size)
    return np.pad(x, (0, n)) / np.abs(x).max() + wet * wetted / np.abs(wetted).max()


def save(folder, name, x, loud=0.85):
    x = np.tanh(1.3 * x / np.abs(x).max())
    wavfile.write(f"{folder}/{name}.wav", SR, (x / np.abs(x).max() * loud * 32767).astype(np.int16))


if __name__ == "__main__":
    out = sys.argv[1]
    save(out, "mare_scream", room(scream(1.5), 1.5, 0.4), 0.8)
    save(out, "mare_snort", room(snort(), 0.6, 0.2), 0.8)
    save(out, "mare_hoof", hoof(), 0.8)
