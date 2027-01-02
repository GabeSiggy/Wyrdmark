#!/usr/bin/env python3
"""Makes the sounds of the Widow Under the Loom (specs/glassmere/widow.md) from plain waves and noise. Nothing to licence.
  python3 tools/audio/widow_sounds.py assets/sounds      (needs numpy and scipy)
"""
import sys
import numpy as np
from hart_sounds import SR, crackle, filt, hoof, room, save

rng = np.random.default_rng(53)


def noise(seconds, low, high):
    return filt(rng.normal(size=int(seconds * SR)), "bandpass", [low, high])


def string(seconds, hz, fade, bright=6):
    t = np.arange(int(seconds * SR)) / SR
    return sum(np.sin(2 * np.pi * hz * k * (1 + 0.0004 * k * k) * t) / k * np.exp(-t * k ** 0.6 / fade) for k in range(1, bright))


def taut():
    """A thread drawn tight: the note climbs and trembles."""
    n = int(1.3 * SR)
    t = np.arange(n) / n
    p = 2 * np.pi * np.cumsum(150 + 190 * t ** 1.6 + 7 * np.sin(2 * np.pi * 11 * t)) / SR
    return (np.sin(p) + 0.5 * np.sin(2.01 * p) + 0.25 * np.sin(3.03 * p)) * np.minimum(t / 0.05, 1) * (1 - t) ** 0.5 + 0.1 * noise(1.3, 1500, 5000) * t


def snap():
    x = string(0.8, 320, 0.12, 8)
    n = int(0.05 * SR)
    x[:n] += 2.5 * filt(rng.normal(size=n), "bandpass", [1200, 9000]) * np.linspace(1, 0, n) ** 2
    return x


def skitter():
    """Eight hard feet on stone."""
    x = np.zeros(int(1.3 * SR))
    at = 0.0
    while at < 1.2:
        i, m = int(at * SR), int(0.03 * SR)
        x[i:i + m] += filt(rng.normal(size=m), "bandpass", [700, 4200]) * np.exp(-np.arange(m) / (m * 0.16)) * rng.uniform(0.5, 1.2)
        at += rng.uniform(0.018, 0.045)
    return x


def hiss():
    n = int(1.1 * SR)
    t = np.arange(n) / n
    throat = np.sin(2 * np.pi * np.cumsum(95 - 30 * t + 20 * np.sin(2 * np.pi * 27 * t)) / SR)
    return noise(1.1, 2200, 8000) * (0.6 + 0.4 * throat) * np.sin(np.pi * t ** 0.5) + 0.3 * throat * (1 - t)


def bite():
    x = crackle(0.35, 12, 5000)
    x[:int(0.34 * SR)] += hoof()[:len(x)][:int(0.34 * SR)] * 0.8
    return x + 0.6 * noise(0.35, 1800, 7000) * np.exp(-np.arange(len(x)) / (0.04 * SR))


def land():
    x = 0.5 * skitter()[:int(0.8 * SR)]
    h = hoof() * 2.2
    x[:len(h)] += h
    return x


if __name__ == "__main__":
    out = sys.argv[1]
    save(out, "widow_taut", room(taut(), 0.8, 0.25), 0.6)
    save(out, "widow_snap", room(snap(), 0.8, 0.25), 0.75)
    save(out, "widow_skitter", room(skitter(), 0.7, 0.25), 0.6)
    save(out, "widow_hiss", room(hiss(), 0.9, 0.3), 0.7)
    save(out, "widow_bite", bite(), 0.7)
    save(out, "widow_land", room(land(), 0.8, 0.25), 0.85)
