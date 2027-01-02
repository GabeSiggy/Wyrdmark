#!/usr/bin/env python3
"""Makes the sounds of what hides in Wispmire (specs/wispmire-hollow/layout.md, AM2 and AM3) from plain waves and noise.
  python3 tools/audio/swamp_sounds.py assets/sounds      (needs numpy and scipy)
"""
import sys
import numpy as np
from mare_sounds import SR, filt, room, save

rng = np.random.default_rng(31)


def over(seconds):
    n = int(seconds * SR)
    return n, np.arange(n) / SR


def bubbles():
    n, t = over(0.5)
    out = np.zeros(n)
    for _ in range(9):
        at, f = rng.uniform(0, 0.36), rng.uniform(180, 520)
        d = np.maximum(t - at, 0)
        out += (t > at) * np.sin(2 * np.pi * f * (d + 3.5 * d * d)) * np.exp(-d / 0.03) * np.minimum(d / 0.003, 1)
    return out


def splash():
    """A heavy body comes out of the water: a thump, a wall of water, drops."""
    n, t = over(1.1)
    thump = np.sin(2 * np.pi * np.cumsum(38 + 90 * np.exp(-t / 0.03)) / SR) * np.exp(-t / 0.14)
    wall = filt(rng.normal(size=n), "bandpass", [350, 6500]) * np.minimum(t / 0.012, 1) * np.exp(-t / 0.2)
    drops = filt(rng.normal(size=n) * (rng.random(n) > 0.9985) * 9, "bandpass", [900, 3800]) * np.exp(-t / 0.5)
    return 1.1 * thump + 1.3 * wall + drops


def hiss():
    """An open mouth: a low growl that shakes, under a hiss."""
    n, t = over(0.95)
    beat = 0.55 + 0.45 * np.sign(np.sin(2 * np.pi * np.cumsum(34 - 12 * t) / SR))
    low = filt(rng.normal(size=n) * beat, "bandpass", [70, 420]) * 2.4
    high = filt(rng.normal(size=n), "bandpass", [1800, 6500]) * 0.8
    return (low + high) * np.minimum(t / 0.015, 1) * np.exp(-t / 0.38)


def moan():
    """Breath through a throat full of mud, rising to a shout."""
    n, t = over(1.0)
    f = 120 + 190 * np.minimum(t / 0.16, 1) - 120 * t
    p = np.cumsum(f * (1 + 0.05 * np.sin(2 * np.pi * 23 * t))) / SR
    raw = 2 * (p % 1) - 1 + rng.normal(size=n) * 0.5
    out = sum(g * filt(raw, "bandpass", [c * 0.8, c * 1.25]) for c, g in [(480, 1.0), (1000, 0.9), (2300, 0.35)])
    return out * np.minimum(t / 0.02, 1) * np.exp(-t / 0.4)


def bite():
    n, t = over(0.3)
    snap = filt(rng.normal(size=n), "bandpass", [700, 5200]) * np.exp(-t / 0.012)
    bone = np.sin(2 * np.pi * np.cumsum(90 + 130 * np.exp(-t / 0.015)) / SR) * np.exp(-t / 0.05)
    return snap * 1.6 + bone


if __name__ == "__main__":
    out = sys.argv[1]
    save(out, "ambush_bubbles", bubbles(), 0.6)
    save(out, "ambush_splash", room(splash(), 0.7, 0.25), 0.9)
    save(out, "ambush_hiss", room(hiss(), 0.8, 0.25), 0.9)
    save(out, "ambush_moan", room(moan(), 1.2, 0.4), 0.9)
    save(out, "ambush_bite", bite(), 0.85)
