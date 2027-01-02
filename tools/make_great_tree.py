"""Grows the Great Hawthorn that stands behind the title and character screens (specs/title-screen T3).

A bare, crooked hawthorn about a hundred metres high: stems twisted round a hollow, limbs that
zigzag like a real thorn bush, long thorns and red ribbons. Everything is made here, no scans.

    python3 tools/make_great_tree.py

Writes assets/models/stage/great_hawthorn.glb with two meshes, "Wood" and "Ribbons", and
assets/models/stage/great_hawthorn.json with the places where vow lights hang.
"""
import json
import struct
from pathlib import Path

import numpy as np

OUT = Path(__file__).resolve().parent.parent / "assets/models/stage"
rng = np.random.default_rng(1317)
UP = np.array([0.0, 1.0, 0.0])

pos, nor, col, idx = [], [], [], []          # wood. colour: r = height share, g = how thin, b = shade
rpos, rnor, rcol, ridx = [], [], [], []      # ribbons. colour: r = share along the ribbon, g = own phase
lights = []


def unit(v):
    return v / max(np.linalg.norm(v), 1e-9)


def spline(points, steps):
    """A smooth line (Catmull-Rom) through points."""
    p = np.vstack([2 * points[0] - points[1], points, 2 * points[-1] - points[-2]])
    out = []
    for i in range(1, len(p) - 2):
        for t in np.linspace(0, 1, steps, endpoint=False):
            a, b, c, d = p[i - 1], p[i], p[i + 1], p[i + 2]
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    out.append(points[-1])
    return np.array(out)


def tube(line, radii, sides, knots=0.0):
    """Skin round a line. `knots` makes it ridged and lumpy, as old thorn wood is."""
    base = sum(len(p) for p in pos)
    n = len(line)
    tangent = np.gradient(line, axis=0)
    side = unit(np.cross(tangent[0], UP + 0.01))
    ring_p, ring_n, ring_c = [], [], []
    phase = rng.random() * 6.28
    for i in range(n):
        t = unit(tangent[i])
        side = unit(side - t * side.dot(t))
        other = np.cross(t, side)
        a = np.linspace(0, 2 * np.pi, sides, endpoint=False)
        ridge = 1 + knots * (0.5 * np.sin(a * 3 + phase + i * 0.22) + 0.3 * np.sin(a * 5 - i * 0.31) + 0.25 * np.sin(i * 0.9 + phase))
        out = np.outer(np.cos(a), side) + np.outer(np.sin(a), other)
        ring_p.append(line[i] + out * (radii[i] * ridge)[:, None])
        ring_n.append(out)
        ring_c.append(np.stack([np.full(sides, np.clip(line[i][1] / 110, 0, 1)), np.full(sides, np.clip(1 - radii[i] / 3, 0, 1)), np.clip(0.5 + (ridge - 1) * 2, 0, 1), np.ones(sides)], 1))
    pos.append(np.vstack(ring_p)); nor.append(np.vstack(ring_n)); col.append(np.vstack(ring_c))
    i, k = np.meshgrid(np.arange(n - 1), np.arange(sides), indexing="ij")
    j = (k + 1) % sides
    a, b, c, d = base + i * sides + k, base + i * sides + j, base + (i + 1) * sides + k, base + (i + 1) * sides + j
    idx.append(np.stack([a, c, b, b, c, d], -1).reshape(-1))


def thorn(at, way, length, r):
    tube(np.array([at, at + way * length * 0.5, at + way * length]), np.array([r, r * 0.55, 0.01]), 3)


def ribbon(at, length, width):
    base = sum(len(p) for p in rpos)
    n = 14
    lean = unit(np.array([rng.normal(), 0, rng.normal() * 0.5]))
    face = unit(np.array([rng.normal() * 0.4, 0, 1]))
    across = np.cross(UP, face)
    phase = rng.random()
    for i in range(n):
        t = i / (n - 1)
        c = at - UP * length * t + lean * length * 0.10 * np.sin(t * 5 + phase * 6) * t
        w = width * (0.35 + 0.65 * min(1, t * 5)) * (1 if t < 0.93 else 0.6)
        twist = across * np.cos(t * 2.4 + phase * 6) + face * np.sin(t * 2.4 + phase * 6)
        rpos.append(np.array([c - twist * w, c + twist * w])); rnor.append(np.array([face, face]))
        rcol.append(np.array([[t, phase, 0, 1], [t, phase, 1, 1]]))
        if i:
            b = base + i * 2
            ridx.append(np.array([b - 2, b - 1, b, b - 1, b + 1, b]))


def limb(start, way, length, r, level):
    """One crooked limb and everything that grows from it."""
    joints = [5, 5, 4, 4, 3, 2][level]
    pts = [start]
    at, d = start.copy(), unit(way)
    for i in range(joints):
        # Thorn wood zigzags: every joint turns away from the last one.
        d = unit(d + rng.normal(size=3) * [0.34, 0.38, 0.44, 0.5, 0.5, 0.45][level] + UP * [0.10, 0.05, 0.02, 0.02, 0.0, -0.03][level])
        at = at + d * length / joints * rng.uniform(0.8, 1.2)
        pts.append(at.copy())
    line = spline(np.array(pts), [5, 4, 3, 2, 2, 1][level])
    t = np.linspace(0, 1, len(line))
    tip = [0.45, 0.4, 0.35, 0.35, 0.3, 0.2][level]
    radii = r * (1 - (1 - tip) * t ** 0.9)
    tube(line, radii, [14, 10, 7, 5, 4, 3][level], [0.22, 0.16, 0.1, 0.0, 0.0, 0.0][level])
    if level in (2, 3, 4) and rng.random() < 0.8:
        for _ in range([0, 0, 4, 2, 1][level]):
            k = rng.integers(1, len(line))
            thorn(line[k], unit(rng.normal(size=3)), rng.uniform(1.2, 2.6), max(radii[k] * 0.4, 0.07))
    if level in (1, 2, 3):
        for _ in range(rng.poisson([0, 0.55, 0.16, 0.02][level])):
            k = rng.integers(len(line) // 2, len(line))
            if line[k][1] > 30:
                ribbon(line[k], rng.uniform(12, 34) if level < 3 else rng.uniform(5, 12), rng.uniform(0.35, 0.8))
    if level in (2, 3, 4) and rng.random() < [0, 0, 0.7, 0.36, 0.09][level]:
        k = rng.integers(0, len(line))
        lights.append([round(float(x), 2) for x in line[k] - UP * rng.uniform(1.0, 4.5)])
    if level == 5:
        return
    count = [5, 4, 3, 3, 3][level]
    for i in range(count):
        f = 0.35 + 0.65 * (i + rng.uniform(0.2, 0.9)) / count
        k = min(int(f * (len(line) - 1)), len(line) - 1)
        ahead = unit(line[min(k + 1, len(line) - 1)] - line[max(k - 1, 0)])
        out = unit(np.cross(ahead, rng.normal(size=3)))
        spread = rng.uniform(0.6, 1.15)
        limb(line[k], ahead + out * spread, length * rng.uniform(0.5, 0.68), max(radii[k] * rng.uniform(0.5, 0.68), 0.075), level + 1)


# The trunk: stems twisted round a hollow, open in front (+z) where the door of light is.
STEMS = 9
for i in range(STEMS):
    a = np.pi / 2 + 0.42 + (2 * np.pi - 0.84) * i / (STEMS - 1)
    turn = 0.9 + rng.uniform(-0.15, 0.15)
    pts = []
    for y, rad, tw in [(-4, 17.5, -0.10), (-0.5, 12.0, -0.05), (3.5, 8.6, 0.0), (9, 6.9, 0.05), (15, 5.9, 0.3), (23, 4.0, 0.72), (31, 3.6, 1.15), (37, 5.2, 1.4)]:
        b = a + tw * turn
        pts.append(np.array([np.cos(b) * rad, y, np.sin(b) * rad]) + rng.normal(size=3) * 0.35)
    line = spline(np.array(pts), 6)
    t = np.linspace(0, 1, len(line))
    radii = np.interp(t, [0, 0.14, 0.3, 0.6, 1], [1.1, 2.0, 2.5, 1.9, 1.5]) * rng.uniform(0.9, 1.1)
    tube(line, radii, 20, 0.2)
    # One limb for every stem, spread evenly round; the two at the sides reach furthest.
    c = np.pi * 2 * i / STEMS + 0.12
    sideways = abs(np.cos(c))
    limb(line[-1], np.array([np.cos(c), 0, np.sin(c)]) * (0.55 + 0.85 * sideways) + UP * rng.uniform(0.35, 0.95), 34 + 20 * sideways * rng.uniform(0.6, 1.1), radii[-1], 0)
for i in range(3):
    limb(np.array([rng.normal(), 33, rng.normal()]), np.array([(i - 1) * 0.55, 1, rng.normal() * 0.2]), 42, 1.9, 0)
# Roots that grip the hill.
for i in range(15):
    a = np.pi / 2 + 0.5 + (2 * np.pi - 1.0) * i / 14 + rng.normal() * 0.08
    reach = rng.uniform(22, 38)
    pts = [np.array([np.cos(a) * 8, 5.5, np.sin(a) * 8])]
    for f in (0.3, 0.5, 0.75, 1.0):
        a += rng.normal() * 0.14
        pts.append(np.array([np.cos(a) * reach * f, 2.6 - 9.0 * f ** 1.15 + rng.uniform(0, 1.2), np.sin(a) * reach * f]))
    line = spline(np.array(pts), 5)
    tube(line, np.linspace(1.9, 0.35, len(line)), 10, 0.25)


def write_glb(path, meshes):
    blob, views, accessors, out_meshes, nodes = b"", [], [], [], []

    def add(data, kind, comp, target, bounds=False):
        nonlocal blob
        blob += b"\0" * (-len(blob) % 4)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": data.nbytes, "target": target})
        acc = {"bufferView": len(views) - 1, "componentType": comp, "count": len(data), "type": kind}
        if comp == 5121:
            acc["normalized"] = True
        if bounds:
            acc["min"], acc["max"] = data.min(0).tolist(), data.max(0).tolist()
        accessors.append(acc)
        blob += data.tobytes()
        return len(accessors) - 1

    for name, p, n, c, i in meshes:
        p, n, c, i = np.vstack(p).astype("<f4"), np.vstack(n).astype("<f4"), np.vstack(c), np.concatenate(i).astype("<u4")
        out_meshes.append({"name": name, "primitives": [{"attributes": {
            "POSITION": add(p, "VEC3", 5126, 34962, True), "NORMAL": add(n, "VEC3", 5126, 34962),
            "COLOR_0": add((c * 255).round().astype("u1"), "VEC4", 5121, 34962)}, "indices": add(i, "SCALAR", 5125, 34963)}]})
        nodes.append({"name": name, "mesh": len(out_meshes) - 1})
        print(name, len(i) // 3, "triangles")
    blob += b"\0" * (-len(blob) % 4)
    doc = json.dumps({"asset": {"version": "2.0", "generator": "tools/make_great_tree.py"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}],
                      "nodes": nodes, "meshes": out_meshes, "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
    doc += b" " * (-len(doc) % 4)
    path.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(doc) + len(blob)) + struct.pack("<II", len(doc), 0x4E4F534A) + doc + struct.pack("<II", len(blob), 0x004E4942) + blob)


OUT.mkdir(parents=True, exist_ok=True)
write_glb(OUT / "great_hawthorn.glb", [("Wood", pos, nor, col, idx), ("Ribbons", rpos, rnor, rcol, ridx)])
(OUT / "great_hawthorn.json").write_text(json.dumps({"about": "Where vow lights hang in the Great Hawthorn, in metres from its foot. Made by tools/make_great_tree.py.", "lights": lights}))
everything = np.vstack(pos)
print("size", everything.min(0).round(1), everything.max(0).round(1), len(lights), "lights", (OUT / "great_hawthorn.glb").stat().st_size // 1024, "KB")
if "--look" in __import__("sys").argv:
    from PIL import Image, ImageDraw
    im = Image.new("RGB", (1100, 900), (150, 160, 180)); dr = ImageDraw.Draw(im)
    tri = np.concatenate(idx).reshape(-1, 3); s = 6.2
    xy = np.stack([550 + everything[:, 0] * s, 860 - everything[:, 1] * s], 1)
    for t in xy[tri]:
        dr.polygon([tuple(q) for q in t], fill=(12, 12, 18))
    rp = np.vstack(rpos); rt = np.concatenate(ridx).reshape(-1, 3)
    for t in np.stack([550 + rp[:, 0] * s, 860 - rp[:, 1] * s], 1)[rt]:
        dr.polygon([tuple(q) for q in t], fill=(150, 25, 30))
    for l in lights:
        x, y = 550 + l[0] * s, 860 - l[1] * s; dr.ellipse([x - 1.5, y - 1.5, x + 1.5, y + 1.5], fill=(255, 200, 90))
    im.save("/tmp/tree.png")
