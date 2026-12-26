"""Paint the picture that hair cards use: thousands of fine hairs in eight upright strips.

A hair card is a flat ribbon with a picture of many hairs on it. Strips 0 to 2 are thick locks, 3 and 4 are
thinner ones, 5 and 6 are loose wisps, and 7 is one single hair. Roots are at the top, tips at the bottom.
Red is the tone of each hair, green is how deep it lies in the lock, blue moves its shine, alpha is the shape.

Run: python3 tools/make_hair.py   (needs numpy and Pillow, takes a few seconds)
"""
import os

import numpy as np
from PIL import Image

W, H, STRIPS = 256, 2048, 8
#        hairs, thickness, clumps, how much they gather at the tip, how far they wander, shortest hair
KINDS = [(190, 2.6, 5, .80, 12, .50), (170, 2.6, 4, .85, 14, .45), (200, 2.5, 6, .75, 12, .55), (80, 2.4, 3, .80, 16, .40), (70, 2.4, 4, .70, 18, .40),
         (18, 2.2, 2, .60, 20, .40), (11, 2.2, 2, .45, 24, .40), (1, 150, 1, 0, 0, 1.0)]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "real", "hair_cards.png")


def strip(rng, hairs, thick, clumps, gather, wander, shortest):
    v = np.linspace(0, 1, H)
    x = np.arange(W)[None, :]
    rgb, alpha = np.zeros((H, W, 3)), np.zeros((H, W))
    homes = (np.arange(clumps) + .5 + rng.uniform(-.25, .25, clumps)) / clumps
    lengths = rng.uniform(.84, 1.0, clumps)
    paths = [wander * .6 * np.sin(v * rng.uniform(3, 6) + rng.uniform(0, 6)) * v for _ in range(clumps)]
    # Hairs lie in small bundles that share a tone and a depth, so that the lock still reads as hair from afar.
    bundles = max(1, hairs // 8)
    tones, depths = rng.normal(.60, .17, bundles), rng.permutation(bundles) / max(1, bundles - 1)
    leans = rng.random(bundles)
    order = sorted(rng.uniform(.05, .95, hairs), key=lambda x: depths[int(x * bundles)] + rng.uniform(-.2, .2))
    for i in range(hairs):  # the deepest hairs first
        depth = i / max(1, hairs - 1)
        root = order[i] if hairs > 1 else .5
        tone = np.clip(tones[int(root * bundles)] + rng.normal(0, .08), .2, 1.0) if hairs > 1 else .6
        c = int(np.argmin(np.abs(homes - root)))
        t = gather * v ** 1.5
        at = (root * (1 - t) + (homes[c] + (root - homes[c]) * .12) * t) * W + paths[c]
        at = at + wander * .25 * np.sin(v * rng.uniform(5, 11) + rng.uniform(0, 6)) * v
        at = W / 2 + (at - W / 2) * .86
        end = lengths[c] * rng.uniform(shortest, 1.0) ** .6
        start = rng.uniform(0, 1) ** 1.2 * (.22 if hairs > 100 else .38) if hairs > 1 else 0
        wide = thick * rng.uniform(.75, 1.25) * np.clip((end - v) / .30, 0, 1) ** .6 * np.clip((v - start) / .02, 0, 1)
        off = x - at[:, None]
        cover = np.clip(wide[:, None] * .5 - np.abs(off) + .5, 0, 1) * np.minimum(1, wide)[:, None]
        round_ = 1 - .35 * np.clip(np.abs(off) / np.maximum(wide[:, None] * .5, .5), 0, 1)
        ink = np.stack([np.full((H, W), tone) * round_, np.full((H, W), .15 + .85 * depth), np.full((H, W), leans[int(root * bundles)] * .65 + rng.random() * .35)], 2)
        rgb = rgb * (1 - cover[..., None]) + ink * cover[..., None]
        alpha = alpha + (1 - alpha) * cover
    # Bleed the hairs' colour into the empty part, so that no dark rim shows from afar.
    mean = (rgb * alpha[..., None]).sum(1, keepdims=True) / np.maximum(alpha.sum(1), 1e-3)[:, None, None]
    keep = np.where(alpha.sum(1)[:, None, None] > .5, mean, rgb[alpha > .5].mean(0) if (alpha > .5).any() else .5)
    return np.concatenate([rgb + keep * (1 - alpha[..., None]), alpha[..., None]], 2)


if __name__ == "__main__":
    rng = np.random.default_rng(11)
    sheet = np.concatenate([strip(rng, *k) for k in KINDS], 1)
    Image.fromarray((np.clip(sheet, 0, 1) * 255).astype(np.uint8), "RGBA").save(OUT)
    print("all parts", os.path.getsize(OUT) // 1024, "KB")
