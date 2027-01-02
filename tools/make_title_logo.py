"""Draws the WYRDMARK title for the title screen (specs/title-screen T2).

The word is set in the game's own letters (make_court_letters.py), cut deep like old gold leaf, with
hawthorn growing out of it. The picture holds shapes, not colours: the game's shader lights them, so
moonlight can run over the metal and the vow mark can burn.

    python3 tools/make_title_logo.py          (after make_court_letters.py; needs scipy, pillow)

Writes assets/ui/title/wyrdmark.png: red and green = which way the surface leans, blue = height,
alpha = where there is metal. And wyrdmark_parts.png: red = thorn and branch, green = the vow mark
that burns, blue = soft glow around everything.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

from make_court_letters import LETTERS, write

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/ui/title"
W, H = 2048, 820
S = 2                       # drawn twice as large, then shrunk
rng = np.random.default_rng(77)

word = Image.new("L", (W * S, H * S)); dw = ImageDraw.Draw(word)
K = 0.338                   # letter units to pixels
x = 0.0
spots = []
pairs = {"WY": -24, "YR": -46, "RD": -4, "DM": -4, "MA": -6, "AR": -18, "RK": -4}
text = "WYRDMARK"
shapes = {ch: write(LETTERS[ch][0], 138, 1.32, 0.2) for ch in set(text)}
for i, ch in enumerate(text):
    spots.append(x)
    x += (LETTERS[ch][1] * 1.32 + 30 + pairs.get(text[i:i + 2], 0)) * K
scale_left = (W - x) / 2
BASE = 540
for ch, at in zip(text, spots):
    for poly in getattr(shapes[ch], "geoms", [shapes[ch]]):
        for ring, ink in [(poly.exterior, 255), *[(r, 0) for r in poly.interiors]]:
            dw.polygon([((scale_left + at + px * K) * S, (BASE - py * K) * S) for px, py in ring.coords], fill=ink)

branch = Image.new("L", (W * S, H * S)); db = ImageDraw.Draw(branch)


def disc(d, p, r):
    d.ellipse([(p[0] - r) * S, (p[1] - r) * S, (p[0] + r) * S, (p[1] + r) * S], fill=255)


def vine(points, r0, r1, thorns=True, depth=0):
    """A crooked hawthorn twig along points, with thorns and side twigs."""
    points = np.array(points, float)
    # Zigzag: push every joint to alternate sides.
    line = [points[0]]
    for a, b in zip(points[:-1], points[1:]):
        n = np.array([-(b - a)[1], (b - a)[0]]); n /= max(np.linalg.norm(n), 1e-6)
        line += [a + (b - a) * 0.33 + n * rng.uniform(5, 13) * rng.choice([-1, 1]), a + (b - a) * 0.7 + n * rng.uniform(4, 10) * rng.choice([-1, 1]), b]
    line = np.array(line)
    total = len(line) * 40
    for k in range(total):
        t = k / (total - 1) * (len(line) - 1); i = min(int(t), len(line) - 2); f = t - i
        p = line[i] * (1 - f) + line[i + 1] * f
        disc(db, p, (r0 + (r1 - r0) * k / total) * (1 + 0.12 * np.sin(k * 0.21)))
    if not thorns:
        return
    for i in range(1, len(line) - 1):
        d = line[i + 1] - line[i]; d /= max(np.linalg.norm(d), 1e-6)
        for side in rng.permutation([-1, 1])[:rng.integers(1, 3)]:
            n = np.array([-d[1], d[0]]) * side
            w = (r0 + (r1 - r0) * i / len(line)); way = n * 0.9 + d * 0.35; L = rng.uniform(16, 34)
            tip, a, b = line[i] + way * L, line[i] + d * w * 0.9, line[i] - d * w * 0.9
            db.polygon([tuple(q * S) for q in (a, tip, b)], fill=255)
            if depth < 1 and rng.random() < 0.34:
                end = line[i] + (n * 0.8 + d * rng.uniform(-0.2, 0.9)) * rng.uniform(40, 80)
                vine([line[i], end], w * 0.62, 1.6, True, depth + 1)


L0, R0 = scale_left, scale_left + x
# One long branch runs under the word, breaks at the middle for the vow mark, and climbs both ends.
mid = W / 2
for side in (-1, 1):
    far = L0 if side < 0 else R0
    vine([(mid + side * 92, 690), (mid + side * 250, 668), (mid + side * 470, 684), (mid + side * 690, 656), (far - side * 20, 640), (far + side * 62, 560), (far + side * 66, 440)], 8.5, 2.6)
    vine([(far - side * 90, 655), (far + side * 20, 700), (far + side * 90, 690)], 4.5, 1.6)

# The vow mark in the middle: the Fire vow's antler crown, inside a ring that does not close.
mark = Image.new("L", (W * S, H * S)); dm = ImageDraw.Draw(mark)
size = 128
for line in json.loads((ROOT / "data/vow_marks.json").read_text())["marks"][0]["lines"]:
    pts = [(mid + px * size, 752 - py * size) for px, py in line]
    for a, b in zip(pts[:-1], pts[1:]):
        for t in np.linspace(0, 1, 60):
            disc(dm, (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t), 4.6)
for t in np.linspace(np.radians(118), np.radians(422), 900):
    disc(dm, (mid + np.cos(t) * 84, 690 - np.sin(t) * 84), 3.0 + 1.6 * np.sin((t - np.radians(118)) / np.radians(304) * np.pi))

to = lambda im: np.asarray(im, float) / 255
word, branch, mark = to(word), to(branch), to(mark)


def relief(m, deep):
    """Rises steeply from the edge to a ridge, like a chisel cut turned inside out."""
    d = nd.distance_transform_edt(m > 0.5) / S
    return np.minimum(d / deep, 1.0) ** 0.75


noise = sum(nd.gaussian_filter(rng.normal(size=word.shape), s * S) * s * S * w for s, w in [(1.2, 0.5), (4, 1.0), (14, 1.6)])
hw = relief(word, 24)
hw = np.where(word > 0.5, hw + 0.010 * noise * (hw > 0.1), 0)
hb = relief(branch, 7) * 0.55
height = np.maximum(hw, np.where(branch > 0.5, hb + 0.01 * noise, 0)) + relief(mark, 5) * 0.4
height = nd.gaussian_filter(height, 0.9 * S)
gy, gx = np.gradient(height * 26 * S)
n = np.stack([-gx, gy, np.ones_like(gx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
metal = np.maximum(word, branch)
shrink = lambda a: np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype("u1")).resize((W, H), Image.LANCZOS))
glow = nd.gaussian_filter(np.maximum(metal, mark)[::4, ::4], 22)
glow = np.asarray(Image.fromarray((np.clip(glow * 1.5, 0, 1) * 255).astype("u1")).resize((W, H), Image.BICUBIC))
OUT.mkdir(parents=True, exist_ok=True)
Image.fromarray(np.stack([shrink(n[..., 0] * 0.5 + 0.5), shrink(n[..., 1] * 0.5 + 0.5), shrink(height), shrink(np.maximum(metal, mark))], -1), "RGBA").save(OUT / "wyrdmark.png", optimize=True)
only_branch = np.where(word > 0.5, 0, branch)
Image.fromarray(np.stack([shrink(only_branch), shrink(mark), glow], -1), "RGB").save(OUT / "wyrdmark_parts.png", optimize=True)
if "--look" in sys.argv:
    l = np.array([-0.45, 0.65, 0.6]); l /= np.linalg.norm(l)
    lit = np.clip((n * l).sum(-1), 0, 1); spec = np.clip((n * (l + [0, 0, 1]) / np.linalg.norm(l + [0, 0, 1])).sum(-1), 0, 1) ** 28
    c = (np.array([0.62, 0.42, 0.17]) * (0.12 + lit[..., None]) + spec[..., None] * np.array([1, 0.85, 0.55])) * metal[..., None]
    c = np.where((only_branch > 0.5)[..., None], c * [0.5, 0.45, 0.5], c) + mark[..., None] * [1, 0.55, 0.2] + [0.03, 0.04, 0.08]
    Image.fromarray((np.clip(c, 0, 1) * 255).astype("u1")).resize((1365, 546)).save("/tmp/logo.png")
