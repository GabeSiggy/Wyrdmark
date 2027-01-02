#!/usr/bin/env python3
"""Makes the sounds of Queen Aerona (specs/glassmere/queen.md) from plain waves and noise. Nothing to licence.
  python3 tools/audio/queen_sounds.py assets/sounds      (needs numpy and scipy)
"""
import sys
import numpy as np
from hart_sounds import SR, crackle, filt, room, save

rng = np.random.default_rng(61)


def noise(seconds, low, high):
    return filt(rng.normal(size=int(seconds * SR)), "bandpass", [low, high])


def along(seconds):
    n = int(seconds * SR)
    return np.arange(n) / SR, np.arange(n) / n


def voice(seconds, notes, breath=0.25):
    """A far choir without words: a few close notes that drift."""
    t, k = along(seconds)
    x = np.zeros(len(t))
    for hz in notes:
        for part, loud in ((1, 1.0), (2, 0.4), (3, 0.22), (4, 0.08)):
            drift = 1 + 0.004 * np.sin(2 * np.pi * rng.uniform(0.15, 0.4) * t + rng.uniform(0, 6))
            x += loud * np.sin(2 * np.pi * np.cumsum(hz * part * drift) / SR + rng.uniform(0, 6))
    return x / len(notes) + breath * noise(seconds, 900, 4000)


def bell(seconds, hz):
    t, _ = along(seconds)
    return sum(a * np.sin(2 * np.pi * hz * r * t) * np.exp(-t / d) for r, a, d in ((0.5, 0.5, 1.6), (1, 1, 1.1), (1.19, 0.6, 0.8), (2.0, 0.5, 0.5), (2.74, 0.35, 0.3)))


def thud(seconds, hz, long):
    t, _ = along(seconds)
    return np.sin(2 * np.pi * np.cumsum(hz * (1 + 1.6 * np.exp(-t / 0.03))) / SR) * np.exp(-t / long)


def rise():
    t, k = along(3.2)
    return voice(3.2, (73, 110, 146, 155)) * np.sin(np.pi * k) ** 0.7 + 0.5 * noise(3.2, 40, 260) * np.sin(np.pi * k)


def step():
    return thud(0.9, 42, 0.22) * 1.4 + 0.3 * noise(0.9, 60, 700) * np.exp(-along(0.9)[0] / 0.07)


def robe():
    _, k = along(1.4)
    return noise(1.4, 250, 2600) * np.sin(np.pi * k ** 0.7) ** 2 + 0.3 * crackle(1.4, 40, 2500)[:len(k)]


def hush():
    """The world draws in its breath."""
    t, k = along(3.0)
    return voice(3.0, (220, 233, 330), 0.6) * k ** 1.5 + noise(3.0, 300, 6000) * 0.5 * k ** 3


def hang():
    t, _ = along(1.1)
    return bell(1.1, 740) * 0.6 * np.minimum(t / 0.01, 1) + 0.15 * noise(1.1, 3000, 9000) * np.exp(-t / 0.1)


def breaks():
    x = crackle(0.9, 60, 7000)[:int(0.9 * SR)]
    return x + 0.5 * bell(0.9, 1480)[:len(x)]


def goes_on():
    t, k = along(1.6)
    return thud(1.6, 55, 0.35) + 0.5 * voice(1.6, (146, 220), 0.9) * (1 - k) ** 2


def palm():
    t, _ = along(1.3)
    return thud(1.3, 36, 0.3) * 1.6 + 0.6 * noise(1.3, 50, 1500) * np.exp(-t / 0.09) + 0.3 * crackle(1.3, 30, 1800)[:len(t)]


def leaves():
    _, k = along(3.5)
    return noise(3.5, 1500, 8000) * (0.5 + 0.5 * np.sin(2 * np.pi * 3.1 * k * 3.5) ** 2) * np.sin(np.pi * k) ** 0.6


def back():
    """A bell, backwards."""
    return bell(2.4, 196)[::-1] + 0.4 * voice(2.4, (196, 207)) * along(2.4)[1]


def turn():
    _, k = along(4.0)
    return voice(4.0, (55, 82, 110, 117), 0.3) * np.sin(np.pi * k) ** 0.6 + 0.8 * noise(4.0, 30, 160) * k


def ends():
    t, k = along(6.0)
    return voice(6.0, (146, 220, 293, 370), 0.15) * np.sin(np.pi * k ** 0.6) ** 1.2 + 0.4 * bell(6.0, 293)


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "assets/sounds"
    for name, x in (("rise", rise()), ("step", step()), ("robe", robe()), ("hush", hush()), ("hang", hang()), ("break", breaks()), ("goes_on", goes_on()), ("palm", palm()), ("leaves", leaves()), ("back", back()), ("turn", turn()), ("ends", ends())):
        save(out, "queen_" + name, room(x))
