"""Writes assets/scenery/grain.png, the one picture all scenery shares (environment-art spec E9).
It is made of random soft blotches and repeats without a seam. The three colour channels are
three different patterns: soft, soft, and fine speckle.
Run:  python3 tools/make_scenery_grain.py   (needs: pip install numpy pillow)"""
from pathlib import Path

import numpy as np
from PIL import Image

SIZE = 256
OUT = Path(__file__).resolve().parent.parent / "assets" / "scenery" / "grain.png"
random = np.random.default_rng(7)


def layer(low, high, falloff):
    """Noise built from waves between two sizes, spread evenly from 0 to 1."""
    f = np.fft.fftfreq(SIZE) * SIZE
    k = np.hypot(*np.meshgrid(f, f))
    k[0, 0] = 1
    strength = np.where((k >= low) & (k <= high), k ** -falloff, 0)
    x = np.fft.ifft2(strength * np.exp(2j * np.pi * random.random((SIZE, SIZE)))).real
    return x.argsort(axis=None).argsort().reshape(SIZE, SIZE) / (SIZE * SIZE - 1)


def soften(x):
    """Pulls most values toward the middle."""
    return 0.5 + (x - 0.5) * 0.6 + 0.2 * (2 * (x - 0.5)) ** 3


a, b = layer(2, 60, 1.7), layer(3, 60, 1.6)
channels = np.stack([soften(a), soften(b), layer(30, 128, 0.2)], -1)
Image.fromarray((np.clip(channels, 0, 1) * 255).astype("uint8")).save(OUT)
