#!/usr/bin/env python3
"""Makes the sounds of the Last Orchardist (specs/glassmere/orchardist.md) from plain waves and noise. Nothing to licence.
  python3 tools/audio/orchard_sounds.py assets/sounds      (needs numpy and scipy)
"""
import sys
import numpy as np
from hart_sounds import SR, filt, hoof, room, save

rng = np.random.default_rng(37)


def ring(seconds, parts, fade):
    t = np.arange(int(seconds * SR)) / SR
    return sum(np.sin(2 * np.pi * f * t + i) * g * np.exp(-t / (fade * d)) for i, (f, g, d) in enumerate(parts))


def bell():
    """An old tower clock: hum, prime, tierce, quint and the clang on top."""
    b = 146.0
    x = ring(3.0, [(b * 0.5, 0.7, 1.6), (b, 1.0, 1.2), (b * 1.19, 0.8, 0.9), (b * 1.5, 0.4, 0.7), (b * 2.0, 0.9, 0.7), (b * 2.67, 0.4, 0.4), (b * 4.1, 0.3, 0.2), (b * 5.4, 0.2, 0.12)], 0.9)
    n = int(0.05 * SR)
    x[:n] += filt(rng.normal(size=n), "bandpass", [800, 5000]) * np.linspace(1, 0, n) * 1.5
    return x


def blade(seconds, low, high):
    """Steel drawn through the air, with a thin note that stays."""
    n = int(seconds * SR)
    t = np.arange(n) / SR
    hiss = filt(rng.normal(size=n), "bandpass", [low, high]) * np.exp(-((t - 0.09) / 0.07) ** 2)
    return 2.0 * hiss + 0.3 * ring(seconds, [(2093, 1, 1), (3140, 0.6, 0.8), (4410, 0.3, 0.5)], seconds * 0.3)


def snip():
    n = int(0.4 * SR)
    x = 0.5 * blade(0.4, 2500, 9000)
    for at, g in ((0.1, 1.0), (0.125, 0.6)):
        i, m = int(at * SR), int(0.06 * SR)
        x[i:i + m] += g * (filt(rng.normal(size=m), "bandpass", [1800, 8000]) + ring(0.06, [(3300, 1.5, 1), (5170, 1, 1)], 0.02)[:m]) * np.exp(-np.arange(m) / (m * 0.2))
    return x[:n]


def land():
    x = np.pad(hoof() * 1.2, (0, int(0.7 * SR) - int(0.34 * SR)))
    return x + 1.1 * blade(0.7, 900, 7000)[:len(x)]


def apples():
    """Hundreds of apples on soft ground."""
    x = np.zeros(int(1.5 * SR))
    for _ in range(90):
        i = int(rng.beta(1.6, 3.0) * 1.15 * SR)
        m = int(0.12 * SR)
        t = np.arange(m) / SR
        x[i:i + m] += np.sin(2 * np.pi * rng.uniform(70, 170) * t) * np.exp(-t / 0.025) * rng.uniform(0.3, 1.0)
    return x + 0.05 * filt(rng.normal(size=len(x)), "bandpass", [300, 1600]) * np.exp(-np.arange(len(x)) / (0.6 * SR))


def stop():
    """A clock that is held: ticks that slow down, and a bell played backwards."""
    x = 0.8 * bell()[:int(1.3 * SR)][::-1]
    at, gap = 0.0, 0.11
    while at < 1.2:
        i, m = int(at * SR), int(0.03 * SR)
        x[i:i + m] += 1.6 * filt(rng.normal(size=m), "bandpass", [1500, 5000]) * np.exp(-np.arange(m) / (m * 0.15))
        gap *= 1.35
        at += gap
    return x


if __name__ == "__main__":
    out = sys.argv[1]
    save(out, "orchard_bell", room(bell(), 1.4, 0.3), 0.85)
    save(out, "orchard_cut", room(blade(0.9, 1800, 9000), 0.9, 0.25), 0.6)
    save(out, "orchard_snip", snip(), 0.6)
    save(out, "orchard_land", room(land(), 0.8, 0.25), 0.8)
    save(out, "orchard_apples", room(apples(), 0.7, 0.2), 0.8)
    save(out, "orchard_stop", room(stop(), 1.2, 0.3), 0.75)
