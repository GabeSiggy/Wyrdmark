"""Draws the stand-in pictures for spell hits and zone signs (specs/combat-look, CT3).

    python tools/make_hit_textures.py

Everything is white and grey on see-through: the game adds the colour. Painted pictures
with the same names may replace any of them; then don't run this script over them.
Needs numpy and Pillow.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent / "assets" / "fx"
KINDS = ["lightning", "water", "grave", "healing", "nature", "stone", "weapon"]
BIG = 1024  # drawn at twice the size, then shrunk, for smooth edges


def save(mask: Image.Image, path: Path, size: int) -> None:
    alpha = mask.resize((size, size), Image.LANCZOS)
    a = np.asarray(alpha, np.float32) / 255
    # Nothing may touch the border, or the square shows.
    y, x = np.mgrid[-1:1:size * 1j, -1:1:size * 1j].astype(np.float32)
    a = a * np.clip((1.0 - np.maximum(abs(x), abs(y))) * 12, 0, 1)
    out = np.empty((size, size, 4), np.uint8)
    out[..., :3] = 255
    out[..., 3] = (a * 255).astype(np.uint8)
    path.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(out).save(path)


def glow(im: Image.Image, soft: float, strength: float) -> Image.Image:
    small = im.resize((256, 256), Image.BILINEAR).filter(ImageFilter.GaussianBlur(soft / 4))
    wide = np.asarray(small.resize(im.size, Image.BICUBIC), np.float32) * strength
    return Image.fromarray(np.clip(np.asarray(im, np.float32) + wide, 0, 255).astype(np.uint8))


def blank():
    im = Image.new("L", (BIG, BIG), 0)
    return im, ImageDraw.Draw(im)


def core(im: Image.Image, r: float, power: float = 2.2) -> Image.Image:
    y, x = np.mgrid[-1:1:BIG * 1j, -1:1:BIG * 1j].astype(np.float32)
    ball = np.clip(1 - np.hypot(x, y) / r, 0, 1) ** power * 255
    return Image.fromarray(np.clip(np.asarray(im, np.float32) + ball, 0, 255).astype(np.uint8))


def at(a: float, r: float):
    return (BIG / 2 + math.cos(a) * r * BIG / 2, BIG / 2 + math.sin(a) * r * BIG / 2)


def taper(d, pts, w0, w1, v=255):
    """A line that gets thinner."""
    n = len(pts) - 1
    if n < 1:
        return
    left, right = [], []
    for i, p in enumerate(pts):
        a, b = pts[max(i - 1, 0)], pts[min(i + 1, n)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        L = math.hypot(dx, dy) or 1
        w = (w0 + (w1 - w0) * i / n) / 2
        left.append((p[0] - dy / L * w, p[1] + dx / L * w))
        right.append((p[0] + dy / L * w, p[1] - dx / L * w))
    d.polygon(left + right[::-1], fill=v)


def spike(d, a, r0, r1, w, v=255):
    taper(d, [at(a, r0), at(a, r1)], w, 1, v)


def fork(d, rng, a, r0, r1, w, v=255, depth=0, start=None):
    """A jagged branch that walks outward and splits."""
    p = start or at(a, r0)
    pts, gone, length = [p], 0.0, r1 - r0
    while gone < length:
        step = rng.uniform(0.05, 0.12)
        gone += step
        h = a + rng.uniform(-0.75, 0.75)
        p = (p[0] + math.cos(h) * step * BIG / 2, p[1] + math.sin(h) * step * BIG / 2)
        pts.append(p)
        if depth < 2 and rng.random() < 0.38:
            fork(d, rng, a + rng.choice([-1, 1]) * rng.uniform(0.4, 0.8), 0, rng.uniform(0.12, 0.3), w * 0.5, int(v * 0.8), depth + 1, p)
    taper(d, pts, w, 1.5, v)


def fade_out(im, start=.35, end=1.0):
    """Tips melt away instead of ending like cut paper."""
    y, x = np.mgrid[-1:1:BIG * 1j, -1:1:BIG * 1j].astype(np.float32)
    k = np.clip((end - np.hypot(x, y)) / (end - start), 0, 1)
    return Image.fromarray((np.asarray(im, np.float32) * k).astype(np.uint8))


def noise(seed, cells):
    rng = np.random.default_rng(seed)
    out = np.zeros((BIG, BIG), np.float32)
    for k, c in enumerate(cells):
        g = Image.fromarray((rng.random((c, c)) * 255).astype(np.uint8)).resize((BIG, BIG), Image.BICUBIC)
        out += np.asarray(g, np.float32) / 255 / (k + 1)
    return out / sum(1 / (k + 1) for k in range(len(cells)))


def ragged(im, seed, amount=0.8, cells=(9, 23, 61)):
    n = noise(seed, cells)
    n = np.clip((n - n.min()) / (n.max() - n.min()) * 1.5 - 0.25, 0, 1)
    return Image.fromarray((np.asarray(im, np.float32) * (1 - amount + amount * n)).astype(np.uint8))


def leaf(d, c, a, L, w, v=255, vein=True):
    ca, sa = math.cos(a), math.sin(a)
    side = [(t, math.sin(math.pi * t ** 0.8) * w) for t in np.linspace(0, 1, 24)]
    pts = [(t * L - L / 2, s) for t, s in side] + [(t * L - L / 2, -s) for t, s in side[::-1]]
    d.polygon([(c[0] + x * ca - y * sa, c[1] + x * sa + y * ca) for x, y in pts], fill=v)
    if vein:
        d.line([(c[0] - ca * L * .5, c[1] - sa * L * .5), (c[0] + ca * L * .36, c[1] + sa * L * .36)], fill=int(v * .35), width=max(2, int(w * .16)))


def flash(kind):
    rng = np.random.default_rng(100 + KINDS.index(kind))
    im, d = blank()
    if kind == "lightning":
        for i in range(9):
            fork(d, rng, i * math.tau / 9 + rng.uniform(-.25, .25), 0.02, rng.uniform(.45, .95), 26)
        im = core(glow(fade_out(im, .55), 30, 1.3), .42, 1.2)
    elif kind == "water":
        for i in range(22):
            a = i * math.tau / 22 + rng.uniform(-.1, .1)
            r = rng.uniform(.55, .85)
            taper(d, [at(a, .3), at(a + .03, r * .7), at(a, r)], 44, 8)
            x, y = at(a, r + .06)
            q = rng.uniform(6, 17)
            d.ellipse([x - q, y - q, x + q, y + q], fill=255)
        im = core(glow(fade_out(ragged(im, 4, .55), .4), 22, .9), .5, .8)
    elif kind == "grave":
        for i in range(13):
            a = i * math.tau / 13
            r = rng.uniform(.5, .95)
            taper(d, [at(a + t * .9, .12 + (r - .12) * t) for t in np.linspace(0, 1, 14)], 52, 2)
        im = core(glow(fade_out(ragged(im, 7, .7), .5), 34, 1.1), .42, 1.0)
    elif kind == "healing":
        for ring, n, L, w in [(.46, 6, 380, 92), (.28, 6, 240, 66)]:
            for i in range(n):
                a = (i + (ring < .3) * .5) * math.tau / n
                leaf(d, at(a, ring), a, L, w, 215 if ring > .3 else 255, False)
        im = core(glow(fade_out(ragged(im, 9, .8, (5, 13, 90)), .1, .92), 40, .8), .4, .9)
    elif kind == "nature":
        for i in range(15):
            a = i * math.tau / 15 + rng.uniform(-.15, .15)
            r = rng.uniform(.5, .95)
            taper(d, [at(a + .5 * t * t * (1 if i % 2 else -1), .05 + (r - .05) * t) for t in np.linspace(0, 1, 10)], 34, 2)
        for i in range(8):
            a = i * math.tau / 8 + .2
            leaf(d, at(a, .5), a + .6, 210, 44, 240)
        im = core(glow(fade_out(ragged(im, 12, .4), .4), 24, .9), .36, 1.0)
    elif kind == "stone":
        for i in range(17):
            a = i * math.tau / 17 + rng.uniform(-.13, .13)
            r = rng.uniform(.4, .9)
            w = rng.uniform(.05, .13)
            d.polygon([at(a - w, r * .55), at(a, r), at(a + w * .8, r * .6), at(a, .08)], fill=int(rng.uniform(150, 255)))
        im = core(glow(fade_out(ragged(im, 3, .5), .5), 30, .9), .4, 1.0)
    else:
        spike(d, -.55, 0, .97, 58)
        spike(d, -.55 + math.pi, 0, .97, 58)
        for a, r in [(.95, .42), (.95 + math.pi, .42), (.2, .3), (.2 + math.pi, .3)]:
            spike(d, a, 0, r, 34)
        im = core(glow(im, 16, 1.0), .2)
    return im


def trace(kind):
    rng = np.random.default_rng(200 + KINDS.index(kind))
    im, d = blank()
    if kind == "lightning":
        for i in range(6):
            fork(d, rng, i * math.tau / 6 + rng.uniform(-.3, .3), .03, rng.uniform(.6, .96), 11, 230)
        return glow(im, 12, .7)
    if kind == "water":
        for r, w, v in [(.82, 16, 150), (.6, 26, 210), (.36, 14, 160)]:
            q = r * BIG / 2
            d.ellipse([BIG / 2 - q, BIG / 2 - q, BIG / 2 + q, BIG / 2 + q], outline=v, width=w)
        return glow(ragged(im, 14, .95, (6, 14, 40)), 10, .5)
    if kind == "grave":
        for i in range(7):
            a = i * math.tau / 7
            taper(d, [at(a + t * 1.7, .14 + .75 * t) for t in np.linspace(0, 1, 22)], 80, 3, 210)
        return glow(ragged(im, 17, 1., (7, 19, 47)), 34, .7)
    if kind == "healing":
        for i in range(6):
            a = i * math.tau / 6
            leaf(d, at(a, .5), a, 420, 100, 200, False)
        inner = im.filter(ImageFilter.MinFilter(15)).filter(ImageFilter.MinFilter(9))
        line = np.clip(np.asarray(im, np.int16) - np.asarray(inner, np.int16), 0, 255).astype(np.uint8)
        return glow(Image.fromarray(line), 14, .9)
    if kind == "nature":
        for i in range(5):
            a = i * math.tau / 5
            pts = [at(a + math.sin(t * 5) * .28, .08 + .84 * t) for t in np.linspace(0, 1, 26)]
            taper(d, pts, 22, 3, 220)
            for k in range(4, 24, 4):
                b = a + rng.choice([-1, 1]) * 1.1
                p = pts[k]
                taper(d, [p, (p[0] + math.cos(b) * 58, p[1] + math.sin(b) * 58)], 16, 1, 220)
        return glow(im, 8, .5)
    if kind == "stone":
        for i in range(8):
            fork(d, rng, i * math.tau / 8 + rng.uniform(-.2, .2), .05, rng.uniform(.5, .95), 24, 235)
        return fade_out(ragged(im, 23, .4), .4)
    spike(d, -.55, 0, .95, 26, 235)
    spike(d, -.55 + math.pi, 0, .95, 26, 235)
    return glow(im, 10, .8)


def piece(kind):
    im, d = blank()
    c = (BIG / 2, BIG / 2)
    if kind in ("nature", "healing"):
        leaf(d, c, -math.pi / 2, 860, 190 if kind == "nature" else 290, 255, kind == "nature")
    elif kind == "water":
        d.ellipse([330, 430, 694, 794], fill=255)
        d.polygon([(512, 110), (344, 560), (680, 560)], fill=255)
        im = ragged(im, 2, .15)
    elif kind == "lightning":
        d.polygon([(590, 90), (330, 560), (500, 560), (420, 930), (710, 420), (530, 420)], fill=255)
        im = glow(im, 20, .5)
    elif kind == "grave":
        d.polygon([(500, 130), (690, 380), (600, 860), (420, 690), (330, 330)], fill=255)
        im = ragged(im, 5, .7)
    elif kind == "stone":
        d.polygon([(300, 330), (560, 190), (790, 420), (700, 760), (400, 810), (240, 560)], fill=255)
        d.polygon([(300, 330), (560, 190), (520, 480)], fill=190)
        d.polygon([(520, 480), (700, 760), (400, 810)], fill=140)
    else:
        taper(d, [(512, 80), (512, 940)], 90, 4)
        im = glow(im, 14, .7)
    return im


def sign(kind):
    """Points up. The game turns it to point into the zone."""
    im, d = blank()
    if kind == "lightning":
        d.polygon([(610, 70), (300, 590), (490, 590), (400, 960), (740, 410), (540, 410)], fill=255)
    elif kind == "water":
        d.ellipse([290, 440, 734, 884], fill=255)
        d.polygon([(512, 90), (308, 580), (716, 580)], fill=255)
        d.ellipse([400, 560, 624, 784], fill=0)
    elif kind == "grave":
        d.rounded_rectangle([452, 250, 572, 780], 40, fill=255)
        for x, y in [(440, 240), (584, 240), (440, 790), (584, 790)]:
            d.ellipse([x - 88, y - 88, x + 88, y + 88], fill=255)
    elif kind == "healing":
        for i in range(5):
            a = -math.pi / 2 + i * math.tau / 5
            leaf(d, at(a, .46), a, 430, 135, 255, False)
        d.ellipse([437, 437, 587, 587], fill=0)
    elif kind == "nature":
        leaf(d, (512, 512), -math.pi / 2, 880, 230, 255, False)
        d.line([(512, 900), (512, 260)], fill=0, width=34)
        for y in (460, 620):
            d.line([(512, y + 80), (650, y - 30)], fill=0, width=24)
            d.line([(512, y + 80), (374, y - 30)], fill=0, width=24)
    elif kind == "stone":
        d.polygon([(400, 110), (640, 150), (740, 880), (290, 900)], fill=255)
        for y in (380, 520, 660):
            d.line([(430, y), (620, y - 34)], fill=0, width=36)
    else:
        d.polygon([(512, 60), (610, 260), (580, 700), (444, 700), (414, 260)], fill=255)
        d.rectangle([330, 720, 694, 780], fill=255)
        d.rectangle([472, 780, 552, 940], fill=255)
    return im


for k in KINDS:
    save(flash(k), ROOT / "hits" / f"{k}_flash.png", 512)
    save(trace(k), ROOT / "hits" / f"{k}_trace.png", 512)
    save(piece(k), ROOT / "hits" / f"{k}_piece.png", 256)
    save(sign(k), ROOT / "ground" / f"sign_{k}.png", 128)
print("drew", len(KINDS) * 4, "pictures in", ROOT)
