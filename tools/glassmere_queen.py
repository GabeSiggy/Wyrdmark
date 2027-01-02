"""Makes Queen Aerona for the rough Glassmere: body, torn dress and a head that can turn by itself.

    python tools/glassmere_queen.py       (needs numpy, scipy and scikit-image)
    godot --headless --path . -s tools/glassmere_queen.gd

Everything is made here from simple shapes: no outside art. She is 15 m tall before scaling, faces +Z
and stands on y = 0. A stand-in until her final model exists.
"""
import json
from pathlib import Path

import numpy as np
from scipy import ndimage
from skimage import measure

OUT = Path(__file__).resolve().parents[1] / "tools/out/glassmere_queen"
V = lambda *a: np.array(a, float)
RNG = np.random.default_rng(8)
NOISE = ndimage.gaussian_filter(RNG.standard_normal((64, 64, 64)), 1.7, mode="wrap")
NOISE /= NOISE.std()


def noise(p, scale):
    return ndimage.map_coordinates(NOISE, ((p * scale) % 64).T, order=1, mode="grid-wrap")


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255.0


ROBE, ROBE_DARK, SKIN, SKIN_OLD, CRACK = rgb("43161a"), rgb("1a090b"), rgb("b3aca0"), rgb("746c62"), rgb("1a1411")


def capsule(p, a, b, ra, rb, squash=V(1, 1, 1)):
    q = (p - a) / squash
    ab = (b - a) / squash
    t = np.clip((q @ ab) / max(ab @ ab, 1e-9), 0, 1)
    return (np.linalg.norm(q - t[..., None] * ab, axis=-1) - (ra + (rb - ra) * t)) * squash.min()


def melt(ds, k):
    m = ds[0]
    for d in ds[1:]:
        h = np.clip(.5 + .5 * (d - m) / k, 0, 1)
        m = m * h + d * (1 - h) - k * h * (1 - h)
    return m


def solid(field, lo, hi, step):
    axes = [np.arange(lo[i], hi[i], step) for i in range(3)]
    grid = np.stack(np.meshgrid(*axes, indexing="ij"), -1)
    v, f, _, _ = measure.marching_cubes(field(grid), 0, spacing=(step,) * 3)
    v += lo
    e = step * .5
    n = np.stack([field(v + np.eye(3)[i] * e) - field(v - np.eye(3)[i] * e) for i in range(3)], -1)
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    return v, n, f[:, ::-1]


def save(name, parts):
    """parts: list of (surface name, points, normals, colours, faces)"""
    flat = lambda a: [round(float(x), 4) for x in np.asarray(a).ravel()]
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / f"{name}.json").write_text(json.dumps([{"kind": k, "points": flat(v), "normals": flat(n), "colors": flat(np.clip(c, 0, 1)), "faces": f.ravel().tolist()} for k, v, n, c, f in parts]))
    print(name, sum(len(p[4]) for p in parts), "triangles")


def finger(root, way, curl, long, thick):
    """Three long bones that bend towards `curl`."""
    out, at, d = [], root, way / np.linalg.norm(way)
    for i, part in enumerate((.42, .33, .25)):
        to = at + d * long * part
        out.append((at, to, thick * (1 - i * .24), thick * (1 - (i + 1) * .24)))
        at = to
        d = d + curl * .32
        d /= np.linalg.norm(d)
    return out


# ------------------------------------------------------------ body

SHOULDER_L, ELBOW_L, WRIST_L = V(-1.35, 12.05, 0), V(-3.1, 10.9, 1.7), V(-3.45, 13.1, 3.9)
SHOULDER_R, ELBOW_R, WRIST_R = V(1.35, 12.05, 0), V(2.35, 9.0, -.1), V(2.75, 6.2, 1.1)


def hand(wrist, way, across, curl):
    way, across = way / np.linalg.norm(way), across / np.linalg.norm(across)
    palm = wrist + way * .62
    bones = [(wrist, palm, .15, .21)]
    for i in range(4):
        side = (i - 1.5)
        bones += finger(palm + across * side * .15, way + across * side * .16, curl, [1.35, 1.6, 1.5, 1.2][i], .085)
        bones.append((wrist + way * .1, palm + across * side * .15, .1, .1))
    bones += finger(wrist + way * .2 - across * .2, way * .55 - across * .8, curl, 1.0, .09)
    return bones


def body(p):
    chest = melt([
        capsule(p, V(0, 8.4, 0), V(0, 9.2, 0), .92, .68, V(1, 1, .78)),
        capsule(p, V(0, 9.2, 0), V(0, 11.0, .05), .68, 1.0, V(1, 1, .8)),
        capsule(p, V(-1.0, 12.0, -.05), V(1.0, 12.0, -.05), .42, .42, V(1, 1, .9)),
        capsule(p, V(0, 11.9, -.05), V(0, 13.5, .05), .38, .27),
        # Collar bones, and the two cords in her neck.
        capsule(p, V(-1.1, 12.25, .25), V(-.1, 12.1, .38), .08, .09), capsule(p, V(1.1, 12.25, .25), V(.1, 12.1, .38), .08, .09),
        capsule(p, V(-.1, 12.15, .36), V(-.24, 13.3, .05), .07, .06), capsule(p, V(.1, 12.15, .36), V(.24, 13.3, .05), .07, .06),
    ], .3)
    arms = [
        capsule(p, SHOULDER_L, ELBOW_L, .42, .24), capsule(p, ELBOW_L, WRIST_L, .25, .13),
        capsule(p, SHOULDER_R, ELBOW_R, .42, .24), capsule(p, ELBOW_R, WRIST_R, .25, .13),
    ]
    hands = [capsule(p, *b) for b in hand(WRIST_L, V(-.05, 1, .15), V(1, 0, 0), V(0, -.05, .55)) + hand(WRIST_R, V(.05, -1, .25), V(.25, 0, .95), V(-.45, .0, 0))]
    leg = [
        capsule(p, V(.5, 8.0, .1), V(.9, 5.2, 1.2), .5, .36), capsule(p, V(.9, 5.2, 1.2), V(1.0, .95, 4.3), .34, .17), capsule(p, V(1.0, .45, 4.1), V(1.0, .95, 4.35), .26, .22),
        capsule(p, V(1.0, .75, 4.4), V(1.0, .24, 5.6), .25, .2, V(1.25, 1, 1)),
    ] + [capsule(p, V(1.0 + s * .13, .2, 5.55), V(1.0 + s * .17, .12, 6.15 - abs(s + .8) * .09), .11, .085) for s in (-2, -1, 0, 1, 2)]
    return melt([chest, melt(arms, .1), melt(hands, .06), melt(leg, .16)], .14)


v, n, f = solid(body, V(-4.9, -.1, -1.5), V(4.3, 16.6, 6.6), .08)
sleeve = np.minimum.reduce([capsule(v, SHOULDER_L, ELBOW_L, .6, .45), capsule(v, ELBOW_L, ELBOW_L + (WRIST_L - ELBOW_L) * .3, .45, .35), capsule(v, SHOULDER_R, ELBOW_R, .6, .45), capsule(v, ELBOW_R, ELBOW_R + (WRIST_R - ELBOW_R) * .3, .45, .35)])
in_chest = (np.abs(v[:, 0]) < 1.5) & (v[:, 1] > 8) & (v[:, 1] < 12.35 + .12 * noise(v, 4) - .35 * np.exp(-(v[:, 0] / .5) ** 2) * (v[:, 2] > 0)) & (v[:, 2] < 1.3)
cloth = np.clip(np.where(in_chest, 1, 0) + np.clip(.5 - (sleeve + .12 * noise(v, 5)) * 6, 0, 1), 0, 1)
vein = np.clip(1 - np.abs(noise(v, 3.1)) / .07, 0, 1) * np.clip(noise(v + 9, 1.1), 0, 1)
skin = SKIN + (SKIN_OLD - SKIN) * np.clip(.25 + .3 * noise(v, 2.2), 0, 1)[:, None]
skin = skin + (CRACK - skin) * (vein * .75)[:, None]
# Stained dark towards the fingertips and the toes, as if she had reached into something.
tips = np.maximum(np.clip((v[:, 1] - 14.4) / 1.4, 0, 1) * (v[:, 0] < -2.5), np.maximum(np.clip((5.2 - v[:, 1]) / 1.3, 0, 1) * (v[:, 0] > 2.1), np.clip((.7 - v[:, 1]) / .8, 0, 1)))
skin = skin + (CRACK - skin) * (tips * .85)[:, None]
robe = ROBE + (ROBE_DARK - ROBE) * np.clip(.35 + .25 * noise(v, 3), 0, 1)[:, None]
colors = skin + (robe - skin) * cloth[:, None]
hollow = np.clip(body(v + n * .3) / .3, 0, 1)
colors *= (.45 + .55 * hollow)[:, None]
parts = [("skin", v, n, colors, f)]


# ------------------------------------------------------------ dress

def sheet(points, color, holes, rows, cols):
    """A grid of points to a cloth surface. `holes` says which points are torn away."""
    p = points.reshape(rows, cols, 3)
    du, dv = np.gradient(p, axis=1), np.gradient(p, axis=0)
    n = np.cross(du, dv)
    n /= np.linalg.norm(n, axis=2, keepdims=True) + 1e-9
    i = np.arange(rows * cols).reshape(rows, cols)
    a, b, c, d = i[:-1, :-1], i[:-1, 1:], i[1:, :-1], i[1:, 1:]
    f = np.concatenate([np.stack([a, b, c], -1).reshape(-1, 3), np.stack([b, d, c], -1).reshape(-1, 3)])
    f = f[~holes[f].any(1)][:, ::-1]
    return p.reshape(-1, 3), n.reshape(-1, 3), color, f


def skirt(seed, top, wide, trail, tint, slit, lowest):
    rows, cols = 96, 400
    t, a = np.meshgrid(np.linspace(0, 1, rows), np.linspace(-np.pi, np.pi, cols), indexing="ij")
    t, a = t.ravel(), a.ravel()
    ring = np.stack([np.cos(a) * 3 + seed, np.sin(a) * 3, t * .9], -1)
    bend = a + .35 * t * noise(ring, .8) + seed
    # Tight pleats at the waist open into deep folds: narrow ridges, wide valleys.
    fold = .62 * np.abs(np.cos(bend * 9.5)) ** .7 + .38 * np.abs(np.cos(bend * 4 + 1.3 + seed)) ** .8
    r = .78 + (wide - .78) * (t ** 1.25) + t ** .8 * .95 * (fold - .5) + .12 * noise(ring, 4) * t
    back = np.clip(-np.sin(a), 0, 1) ** 1.5
    r += trail * back * np.clip((t - .55) / .45, 0, 1) ** 1.7
    y = top * (1 - t ** .92) + .12 + .1 * fold
    # Cloth that lies on the ground instead of ending in the air.
    p = np.stack([np.cos(a) * r, y, np.sin(a) * r * .94], -1)
    # It parts over the leg that steps out. Angle pi/2 is the front.
    gap = np.abs(a - 1.34) - (.02 + .36 * np.clip((t - slit) / (1 - slit), 0, 1))
    edge = .05 * noise(ring, 6) + .03 * noise(ring, 15)
    strip = np.abs(np.cos(bend * 9.5))
    torn = t > lowest + .11 * noise(ring, 5) + .07 * noise(ring, 12) + .12 * strip + .1 * back
    small = (noise(ring * V(1, 1, 3), 3.2) > 2.15) & (t > .35)
    c = ROBE * tint + (ROBE_DARK - ROBE * tint) * np.clip(.72 - .75 * fold + .22 * noise(p, 2), 0, 1)[:, None]
    c += (rgb("3b2a1c") - c) * (np.clip((t - .72) / .28 + .2 * noise(p, 3), 0, 1) * .75)[:, None]
    return ("cloth",) + sheet(p, c, ((gap + edge < 0) & (t > slit)) | torn | small, rows, cols)


parts.append(skirt(0.0, 9.35, 4.5, 3.4, 1.0, .6, .93))
parts.append(skirt(2.2, 9.2, 3.9, 1.8, .55, .66, 1.02))
parts.append(skirt(4.1, 9.5, 3.3, .0, 1.25, .9, .55))


def hanging(line, drop, seed, tint=1.0):
    """A torn sleeve that hangs from a line of points."""
    line = np.array(line)
    rows, cols = 50, 90
    s, t = np.linspace(0, 1, cols), np.linspace(0, 1, rows)
    k = s * (len(line) - 1)
    top = np.stack([np.interp(k, np.arange(len(line)), line[:, i]) for i in range(3)], -1)
    T, S = np.meshgrid(t, s, indexing="ij")
    long = drop * (.35 + .65 * np.sin(np.pi * np.clip(S * 1.15, 0, 1)) ** .8)
    p = np.tile(top, (rows, 1, 1))
    p[..., 1] -= T * long
    q = np.stack([S * 5 + seed, T * 1.2, T * 0 + seed], -1).reshape(-1, 3)
    wave = (np.sin(S * 26 + seed + 1.3 * noise(q, 1.5).reshape(rows, cols)) * .24 + noise(q, 3).reshape(rows, cols) * .1) * T ** .6
    p[..., 2] += wave - T * .5
    p[..., 0] += wave * .55
    flat = p.reshape(-1, 3)
    tt = T.ravel()
    torn = (tt > .8 + .13 * noise(q, 6) + .06 * noise(q, 15)) | ((noise(q, 4) > 1.9) & (tt > .3))
    c = ROBE * tint + (ROBE_DARK - ROBE * tint) * np.clip(.35 + 1.6 * wave.ravel() + .2 * noise(flat, 2) + .3 * tt, 0, 1)[:, None]
    return ("cloth",) + sheet(flat, c, torn, rows, cols)


down = V(0, -.12, 0)
parts.append(hanging([SHOULDER_L + V(-.5, -.1, .2), (SHOULDER_L + ELBOW_L) / 2 + down, ELBOW_L + down, ELBOW_L + (WRIST_L - ELBOW_L) * .55], 5.2, 1.0))
parts.append(hanging([SHOULDER_L + V(-.2, 0, -.2), ELBOW_L + V(0, 0, -.25), ELBOW_L + (WRIST_L - ELBOW_L) * .3 + V(0, 0, -.2)], 6.6, 3.0, .6))
parts.append(hanging([SHOULDER_R + V(.3, -.9, -.2), (SHOULDER_R + ELBOW_R) / 2, ELBOW_R, ELBOW_R + (WRIST_R - ELBOW_R) * .5], 4.6, 5.0))
save("body", parts)


# ------------------------------------------------------------ head (0 is where the neck turns, 13.2 m up)

def head(p):
    d = melt([
        capsule(p, V(0, 1.25, -.12), V(0, 1.1, .05), .74, .7, V(.9, 1.06, 1)),
        capsule(p, V(0, .88, .22), V(0, .3, .36), .56, .33, V(1, 1, .9)),
        capsule(p, V(0, .5, .0), V(0, -.05, .02), .36, .27),
        capsule(p, V(-.42, .86, .38), V(-.25, .7, .52), .15, .14), capsule(p, V(.42, .86, .38), V(.25, .7, .52), .15, .14),
        capsule(p, V(0, 1.15, .68), V(0, .76, .72), .05, .055),
    ], .24)
    # Sockets without eyes, smoothed over like something that healed.
    for s in (-1, 1):
        hole = capsule(p, V(s * .2, 1.04, .84), V(s * .42, 1.06, .7), .14, .12)
        h = np.clip(.5 - .5 * (d + hole) / .1, 0, 1)
        d = d * (1 - h) - hole * h + .1 * h * (1 - h)
    return d


v, n, f = solid(head, V(-1.1, -.5, -1.2), V(1.1, 2.3, 1.3), .03)
c = SKIN + (SKIN_OLD - SKIN) * np.clip(.1 + .2 * noise(v, 5), 0, 1)[:, None]
line = np.clip(1 - np.abs(noise(v + 3, 4.2)) / .045, 0, 1) * np.clip(noise(v + 20, 2) + .25, 0, 1)
c += (CRACK - c) * (line * .9)[:, None]
for s in (-1, 1):
    r = np.linalg.norm((v - V(s * .3, 1.03, .7)) * V(1, 1.35, 1), axis=1)
    c += (CRACK - c) * (np.clip((.3 - r) / .22, 0, 1) * .8)[:, None]
c += (CRACK - c) * (np.clip((v[:, 1] - 1.45) / .3 + .2 * noise(v, 5), 0, 1) * .85)[:, None]
c *= (.5 + .5 * np.clip(head(v + n * .12) / .12, 0, 1))[:, None]
save("head", [("skin", v, n, c, f)])
