#!/usr/bin/env python3
"""Makes the sounds of Nessa of the Gale (specs/glassmere/nessa.md) from plain waves and noise. Nothing to licence.
  python3 tools/audio/nessa_sounds.py assets/sounds      (needs numpy and scipy)
"""
import sys
import numpy as np
from hart_sounds import SR, filt, hoof, room, save

rng = np.random.default_rng(23)


def air(seconds, low, high, peak):
    """Wind: noise whose pitch rises to a peak and sinks again."""
    n = int(seconds * SR)
    t = np.arange(n) / n
    shape = np.where(t < peak, t / peak, (1 - t) / (1 - peak))
    noise = rng.normal(size=n)
    bands = np.geomspace(low, high, 7)
    out = sum(filt(noise, "bandpass", [c * 0.84, c * 1.18]) * np.exp(-((i / 6 - shape) ** 2) / 0.05) for i, c in enumerate(bands))
    return out * shape ** 1.1


def scream():
    """A falcon: short, falling, harsh cries."""
    x = np.zeros(int(1.3 * SR))
    for k, at in enumerate([0.0, 0.3, 0.58]):
        n = int(0.27 * SR)
        t = np.arange(n) / n
        p = np.cumsum((2900 - 190 * k) * (1.0 - 0.3 * t ** 1.5) * (1 + 0.03 * np.sin(2 * np.pi * 62 * t * 0.27))) / SR
        cry = sum(np.sin(2 * np.pi * h * p) / h for h in (1, 2, 3)) + 0.5 * filt(rng.normal(size=n), "bandpass", [2200, 6000])
        i = int(at * SR)
        x[i:i + n] += cry * np.minimum(t / 0.08, 1) * (1 - t) ** 0.8
    return x


def creak():
    """Old iron turning, and the note it rings with."""
    n = int(0.9 * SR)
    t = np.arange(n) / SR
    rub = np.sign(np.sin(2 * np.pi * np.cumsum(38 + 24 * np.sin(t * 9)) / SR)) * np.exp(-((t - 0.3) / 0.26) ** 2)
    ring = sum(np.sin(2 * np.pi * f * t) * g for f, g in [(311, 1.0), (742, 0.6), (1268, 0.4), (2110, 0.2)]) * np.exp(-t / 0.35)
    return sum(filt(rub, "bandpass", [f * 0.96, f * 1.04]) for f in (520, 890, 1650)) * 2.0 + 0.22 * ring


if __name__ == "__main__":
    out = sys.argv[1]
    save(out, "nessa_falcon", room(scream(), 1.2, 0.3), 0.6)
    save(out, "nessa_feather", room(creak(), 1.0, 0.25), 0.7)
    save(out, "nessa_gust", air(1.6, 220, 1500, 0.4), 0.6)
    save(out, "nessa_gale", air(3.4, 130, 2600, 0.45) + 0.5 * air(3.4, 900, 6000, 0.45), 0.85)
    save(out, "nessa_dart", air(0.32, 900, 4200, 0.25), 0.55)
    slam = air(0.9, 180, 1400, 0.12)
    slam[:int(0.34 * SR)] += hoof() * 2.5 * np.abs(slam).max()
    save(out, "nessa_slam", room(slam, 1.0, 0.3), 0.85)
