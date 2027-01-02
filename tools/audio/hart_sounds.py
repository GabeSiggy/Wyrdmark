#!/usr/bin/env python3
"""Makes the Briar Hart's sounds (specs/glassmere/briar-hart.md) from plain waves and noise. Nothing to licence.
  python3 tools/audio/hart_sounds.py assets/sounds      (needs numpy and scipy)
"""
import sys
import numpy as np
from scipy.signal import butter, sosfilt
from scipy.io import wavfile

SR = 44100
rng = np.random.default_rng(11)


def filt(x, kind, hz, order=2):
    return sosfilt(butter(order, hz, kind, fs=SR, output="sos"), x)


def bell(seconds, low, high, rough):
    """A red stag's bellow: a rough, sliding low tone through the shape of a throat."""
    n = int(seconds * SR)
    t = np.arange(n) / n
    f = low + (high - low) * np.sin(np.pi * np.minimum(t * 1.15, 1.0)) ** 0.7
    f = f * (1 + 0.035 * np.sin(2 * np.pi * 23 * t * seconds)) + filt(rng.normal(size=n), "lowpass", 30) * rough * 60
    p = np.cumsum(f) / SR
    raw = 2 * (p % 1) - 1 + 0.6 * (2 * ((p * 0.5) % 1) - 1) + rng.normal(size=n) * rough
    out = sum(g * filt(raw, "bandpass", [c * 0.82, c * 1.2]) for c, g in [(260, 1.0), (620, 0.9), (1150, 0.45), (2300, 0.16)])
    out += 0.5 * filt(raw, "lowpass", 170)
    return out * np.minimum(t / 0.08, 1) * np.minimum((1 - t) / 0.3, 1) ** 1.3


def hoof():
    n = int(0.34 * SR)
    t = np.arange(n) / SR
    thud = np.sin(2 * np.pi * np.cumsum(46 + 70 * np.exp(-t / 0.02)) / SR) * np.exp(-t / 0.07)
    return thud + 0.35 * filt(rng.normal(size=n), "bandpass", [300, 1900]) * np.exp(-t / 0.045)


def crackle(seconds, many, bright):
    """Dry thorns growing or breaking: many small snaps over a rustle."""
    n = int(seconds * SR)
    x = np.zeros(n)
    for _ in range(many):
        i = int(rng.beta(1.3, 2.2) * (n - 3000))
        m = int(rng.uniform(300, 2600))
        x[i:i + m] += filt(rng.normal(size=m), "bandpass", [rng.uniform(300, 900), bright]) * np.exp(-np.arange(m) / (m * 0.16)) * rng.uniform(0.3, 1.5)
    t = np.arange(n) / n
    return x + 0.12 * filt(rng.normal(size=n), "highpass", 2200) * np.sin(np.pi * t) ** 0.6


def room(x, seconds=1.1, wet=0.3):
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
    save(out, "hart_roar", room(np.concatenate([bell(2.3, 62, 128, 0.22), bell(0.7, 58, 92, 0.3) * 0.7]), 1.8, 0.45))
    save(out, "hart_bark", room(bell(0.75, 80, 165, 0.25), 1.0, 0.3))
    save(out, "hart_hoof", hoof(), 0.8)
    save(out, "hart_briar_grow", crackle(0.9, 60, 4200), 0.6)
    save(out, "hart_briar_break", crackle(0.7, 110, 6500) + np.pad(hoof(), (0, int(0.7 * SR) - int(0.34 * SR))) * 1.5, 0.85)
