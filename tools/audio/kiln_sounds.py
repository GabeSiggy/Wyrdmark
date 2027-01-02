#!/usr/bin/env python3
"""Makes the sounds of the Hollow Kiln (specs/glassmere/kiln.md) from plain waves and noise. Nothing to licence.
  python3 tools/audio/kiln_sounds.py assets/sounds      (needs numpy and scipy)
"""
import sys
import numpy as np
from hart_sounds import SR, crackle, filt, room, save

rng = np.random.default_rng(43)


def noise(seconds, low, high):
    return filt(rng.normal(size=int(seconds * SR)), "bandpass", [low, high])


def stomp():
    """A tree trunk put down hard."""
    n = int(0.8 * SR)
    t = np.arange(n) / SR
    thud = np.sin(2 * np.pi * np.cumsum(30 + 60 * np.exp(-t / 0.03)) / SR) * np.exp(-t / 0.16)
    return 1.6 * thud + 0.5 * noise(0.8, 120, 900) * np.exp(-t / 0.1) + 0.25 * crackle(0.8, 25, 3000)


def blast():
    """Fire thrown out: a soft start, a roar, a long tail."""
    n = int(1.5 * SR)
    t = np.arange(n) / SR
    shape = np.minimum(t / 0.06, 1) * np.exp(-t / 0.45)
    flutter = 1 + 0.5 * filt(rng.normal(size=n), "lowpass", 14) * 12
    return (1.5 * noise(1.5, 50, 420) + 0.6 * noise(1.5, 400, 2600)) * shape * flutter + 0.2 * crackle(1.5, 60, 5000)


def inhale():
    """Air drawn into a chimney. It rises and then stops short."""
    n = int(2.2 * SR)
    t = np.arange(n) / n
    x = noise(2.2, 150, 700) * (1 - t) + 1.2 * noise(2.2, 500, 2200) * t
    p = 2 * np.pi * np.cumsum(70 + 90 * t ** 2) / SR
    return (x + 0.25 * np.sin(p) + 0.12 * np.sin(2.01 * p)) * t ** 1.3 * np.minimum((1 - t) / 0.05, 1)


def bark():
    """A thick slab of bark splits off."""
    x = crackle(1.1, 90, 4200)
    for at, g in ((0.02, 2.2), (0.11, 1.4), (0.3, 1.0)):
        i, m = int(at * SR), int(0.09 * SR)
        x[i:i + m] += g * filt(rng.normal(size=m), "bandpass", [200, 3000]) * np.exp(-np.arange(m) / (m * 0.14))
    return x


def burning():
    n = int(1.9 * SR)
    t = np.arange(n) / n
    return (crackle(1.9, 110, 6000) + 0.5 * noise(1.9, 80, 500)) * np.minimum(t / 0.2, 1) * np.minimum((1 - t) / 0.3, 1)


if __name__ == "__main__":
    out = sys.argv[1]
    save(out, "kiln_stomp", room(stomp(), 0.8, 0.2), 0.9)
    save(out, "kiln_blast", room(blast(), 1.1, 0.25), 0.85)
    save(out, "kiln_inhale", room(inhale(), 0.6, 0.15), 0.7)
    save(out, "kiln_bark", room(bark(), 0.8, 0.25), 0.8)
    save(out, "kiln_crackle", burning(), 0.45)
