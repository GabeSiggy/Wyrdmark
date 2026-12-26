"""Shared pieces for making Wyrdmark characters in Blender from a script.

Run with the Blender that installs like a Python package (no window needed):
    pip install bpy numpy
    python tools/blender/ebbwalker_raider.py

Directions while modelling: +Y is forward, +X is the character's right, +Z is up, metres.
Each Sculptor becomes one mesh on a shared skeleton. Colours are painted on the corners of the faces
(vertex colours). A colour made with paint() also knows what it is made of, such as "wood". The game
lays that surface's grain over it (scripts/models/surfaces.gd). Its UVs are plain metres on the model.
"""
import contextlib
import math
import os
import random

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector, noise
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

V = Vector


class Paint(tuple):
    """A colour that remembers what it is made of."""
    kind = None


def paint(r, g, b, kind):
    c = Paint((r, g, b))
    c.kind = kind
    return c


def of(c, kind):
    """The colour, made of `kind` unless it already knows better."""
    return c if getattr(c, "kind", None) else paint(*c, kind)


def _like(rgb, *old):
    kind = next((c.kind for c in old if isinstance(c, Paint)), None)
    return paint(*rgb, kind) if kind else tuple(rgb)


def shade(c, k):
    return _like((min(1.0, max(0.0, x * k)) for x in c), c)


def mix(a, b, t):
    return _like((x + (y - x) * t for x, y in zip(a, b)), a, b)


# Everything a "Detail" face can be made of, and how strongly its edges and creases show:
# (light on worn edges, dark in creases, blotches).
KINDS = {"Cloth": (.40, .54, .20), "Leather": (.80, .58, .18), "Wood": (.80, .60, .20), "Hide": (.22, .54, .14), "Bone": (.45, .62, .16),
    "Rope": (.30, .60, .16), "Leaf": (.30, .60, .16), "Iron": (1.0, .58, .18), "Verdigris": (.8, .62, .22), "Hairy": (.45, .46, .12), "Stone": (.70, .62, .20)}
# The same for the materials that are named after a body part or a dye.
SOFT = {"Skin": (.18, .46, .05), "Drowned": (.18, .46, .05), "Hair": (.40, .46, .10), "Metal": (1.0, .58, .14), "Plate": (1.7, .66, .12), "Weapon": (.9, .5, .10), "Crown": (.9, .6, .12), "Blade": (.6, .4, .08)}


# How finely shapes are cut. 1 is the first, low-poly look. "fine" doubles the pieces, rounds them off and
# keeps shadow and wear apart from the colour, for the semi-realistic look (models spec V33).
FINE = False
# Added to the U of a hair card, so that the hair shader can tell cards from solid shapes.
CARD = 16.0
# How much of a fine model is kept for the game (models spec V45), and how much of its short fur.
LIGHT = 1
COAT = 1
HAIRY = ("Hair", "Hairy", "Mane", "Fur", "Skin")
CARDS = ("Hair", "Hairy", "Mane")  # long hair is made of cards, short fur of single hairs


class Sculptor:
    """Collects points, faces, colours, materials and bone weights for one mesh."""

    def __init__(self, seed=1):
        self.verts, self.weights = [], []
        self.faces, self.colors, self.mats, self.uvs = [], [], [], []
        # Hair, fur and leaves: thin pieces that are added after the shapes are rounded off.
        self.thin = {"verts": [], "weights": [], "normals": [], "faces": [], "colors": [], "mats": [], "open": [], "uv": {}}
        self.coats = []
        self.dyes = {}  # material: colour of a place, for skin that is painted smoothly after it is rounded off
        self.hang = set()  # points of cloth that hangs from the belt
        self.cut = [set(), set()]  # points drawn in the final measures already: shapes, and thin pieces
        self.fixed = set()  # points that are already where they belong (see flesh.py)
        self.lay = random.Random(seed + 99)
        self.rng = random.Random(seed)

    def point(self, p, bones):
        self.verts.append(V(p))
        bones = bones(V(p)) if callable(bones) else bones
        self.weights.append(bones if isinstance(bones, dict) else {bones: 1.0})
        return len(self.verts) - 1

    @contextlib.contextmanager
    def final(self):
        """Everything added inside `with s.final():` is drawn on the finished body, so it is never moved."""
        a, b = len(self.verts), len(self.thin["verts"])
        yield
        self.cut[0] |= set(range(a, len(self.verts)))
        self.cut[1] |= set(range(b, len(self.thin["verts"])))

    def each(self, change):
        """Move every point: `change` gets a place and gives the new one."""
        self.verts = [p if i in self.fixed else change(p) for i, p in enumerate(self.verts)]
        self.thin["verts"] = [change(p) for p in self.thin["verts"]]

    def _name(self, color, mat):
        kind = getattr(color, "kind", None)
        return kind.capitalize() if kind and mat == "Detail" else mat

    def strand(self, points, wide, bones, color, mat, normal, root=.45):
        """One hair: a flat ribbon through `points` that ends in a tip. It is lit like the surface it grows on."""
        t, normal = self.thin, V(normal).normalized()
        side = (V(points[-1]) - V(points[0])).cross(normal)
        if side.length < 1e-9:
            return
        side.normalize()
        mat, last, at = self._name(color, mat), len(points) - 1, len(t["verts"])
        for k, p in enumerate(points):
            p = V(p)
            weight = bones(p) if callable(bones) else bones
            weight = weight if isinstance(weight, dict) else {weight: 1.0}
            for sg in ((-1, 1) if k < last else (0,)):
                t["verts"].append(p + side * (sg * wide * .5 * (1 - .55 * k / last)))
                t["weights"].append(weight)
                t["normals"].append((normal + side * sg * .45).normalized())
                t["open"].append(root + (1 - root) * min(1, 1.4 * k / last))
                if mat in CARDS:
                    t["uv"][len(t["verts"]) - 1] = (CARD + (7.5 + sg * .25) / 8, .9 - .8 * k / last)
        for k in range(last):
            a = at + 2 * k
            t["faces"].append([a, a + 1, a + 3, a + 2] if k < last - 1 else [a, a + 1, a + 2])
            t["colors"].append(color)
            t["mats"].append(mat)

    def card(self, points, wide, bones, color, mat, normal, strip, root=.4, deep=1.0, away=None):
        """A hair card: a ribbon with a picture of many fine hairs (tools/make_hair.py). `strip` picks the picture:
        0 to 2 are thick, 3 and 4 thinner, 5 and 6 loose wisps. `deep` below 1 is a card inside the lock."""
        t, points, normal = self.thin, [V(p) for p in points], V(normal).normalized()
        mat, last, at = self._name(color, mat), len(points) - 1, len(t["verts"])
        flip = self.rng.choice((-1, 1))
        for k, p in enumerate(points):
            d = (points[min(k + 1, last)] - points[max(k - 1, 0)]).normalized()
            side = d.cross(normal)
            side = side.normalized() if side.length > 1e-6 else d.orthogonal().normalized()
            up = side.cross(d)
            weight = bones(p) if callable(bones) else bones
            weight = weight if isinstance(weight, dict) else {weight: 1.0}
            w = wide * (1 - .60 * (k / last) ** 1.5)
            for sg in (-1, 0, 1):  # bent like a gutter, so that it catches light like a round lock
                t["verts"].append(p + side * (sg * w * .5) + up * (w * .14 * (1 - abs(sg))))
                t["weights"].append(weight)
                t["normals"].append((up * .35 + side * sg * .30 + (away or normal)).normalized())
                t["open"].append((root + (1 - root) * min(1, 1.6 * k / last)) * deep)
                t["uv"][len(t["verts"]) - 1] = (CARD + (strip + .5 + flip * sg * .47) / 8, 1 - k / last)
        for k in range(last):
            for i in range(2):
                a = at + 3 * k + i
                t["faces"].append([a, a + 1, a + 4, a + 3])
                t["colors"].append(color)
                t["mats"].append(mat)

    def tuft(self, base, mid, tip, r, flat, bones, color, mat):
        """A tuft of short stiff fur in the place of one thick spike."""
        base, mid, tip = V(base), V(mid), V(tip)
        d = (tip - base).normalized()
        a = d.cross(V((0, 0, 1)) if abs(d.z) < .9 else V((0, 1, 0))).normalized()
        b = a.cross(d)
        rng = self.rng
        for _ in range(int(12 + min(r, .05) * 900)):
            t, k = rng.uniform(0, 2 * math.pi), rng.random() ** .5
            o = a * (math.cos(t) * k) + b * (math.sin(t) * k * max(flat, .5))
            stray = V((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))) * (r * .16)
            end = base.lerp(tip, rng.uniform(.72, 1.06))
            p = [base + o * r * .85, base.lerp(mid, .62) + o * r * 1.05 + stray * .3, mid.lerp(end, .45) + o * r * .8 + stray * .7, end + o * r * .28 + stray]
            c = shade(color, rng.uniform(.62, 1.18))
            self.strand(p, rng.uniform(.0022, .0042), bones, c, mat, o + b * .35 + V((0, 0, .15)))

    def lock(self, base, mid, tip, r, flat, bones, color, mat):
        """A lock of hair in the place of one thick spike: broad dark cards inside, thinner ones over them, and
        a few loose hairs around it. That is how games build beards and manes."""
        base, mid, tip = V(base), V(mid), V(tip)
        long, rng = (tip - base).length, self.rng
        d = (tip - base) / max(long, 1e-6)
        c = (base + tip) * .5
        out = c - V((0, .015, min(c.z, 1.80)))  # away from the middle of the body or the skull
        out = out - d * out.dot(d)
        out = out.normalized() if out.length > 1e-4 else d.orthogonal().normalized()
        side = d.cross(out)
        steps = 4 if long < .12 else 6
        layers = [(rng.randrange(3), 2.1, -.45, .45, .85), (rng.randrange(3), 1.8, -.15, .62, 1.0)] + [(rng.randrange(3), 1.25, .10, .85, rng.uniform(.88, 1.02)) for _ in range(3)] \
            + [(3 + rng.randrange(2), 1.0, .45, 1.0, rng.uniform(.72, 1.14)) for _ in range(4)] + [(5 + rng.randrange(2), 1.5, .60, 1.0, rng.uniform(1.0, 1.3)) for _ in range(2)]
        for strip, wide, high, deep, reach in layers:
            x = rng.uniform(-.75, .75) * (0 if strip < 3 and high < 0 else 1)
            turn = out + side * (x * 1.1 + rng.uniform(-.25, .25))
            phase = rng.uniform(0, 6.28)
            points = []
            for k in range(steps + 1):
                q = k / steps
                p = base.lerp(mid, q).lerp(mid.lerp(tip, q), q)
                p = base + (p - base) * reach
                # Neighbours bend together, because the bend comes from where they are.
                flow = noise.noise_vector(p * 9) * (long * .13 * q)
                p += flow + (side * x + out * high * min(1, q * 2.2)) * r * (1 - .45 * q) + side * math.sin(q * 6 + phase) * long * .030 * q
                points.append(p - out * (r * .8 * (1 - min(1, q * 3))))
            self.card(points, r * wide, bones, shade(color, rng.uniform(.93, 1.07)), mat, turn, strip, deep=deep, away=out)

    def face(self, ids, color, mat, uv=None, grain=(0, 0, 1)):
        """`uv` is one spot per corner, in metres. Without it the face is laid flat, `grain` running down."""
        self.faces.append(list(ids))
        self.colors.append(color)
        kind = getattr(color, "kind", None)
        self.mats.append(kind.capitalize() if kind and mat == "Detail" else mat)
        self.uvs.append(uv or self._flat(ids, V(grain)))

    def _flat(self, ids, grain):
        p = [self.verts[i] for i in ids]
        n = sum(((a - p[0]).cross(b - p[0]) for a, b in zip(p[1:], p[2:])), V((0, 0, 0)))
        n = n.normalized() if n.length > 1e-12 else V((0, 1, 0))
        down = grain - n * n.dot(grain)
        if down.length < .2:
            down = V((0, 1, 0)) - n * n.y
        down.normalize()
        side = n.cross(down)
        return [(q.dot(side), q.dot(down)) for q in p]

    def _start(self):
        """Every plank, lock and strap starts at its own spot of the surface."""
        return self.lay.random(), self.lay.random()

    def loft(self, rings, seg=10, color=(1, 1, 1), mat="Detail", caps=(True, True), power=2.0, wobble=0.0):
        """A tube through `rings`. Each ring is a dict: at, rx, ry, bones, and optionally
        side/front (its own axes), color, or `radius(angle)` to bend its outline."""
        rows = []
        if FINE and seg >= 5:
            seg = seg + seg % 2 if seg > 8 else seg * 2
        for k, r in enumerate(rings):
            at = V(r["at"])
            side, front = r.get("side"), r.get("front")
            if side is None:
                a = V(rings[max(k - 1, 0)]["at"])
                b = V(rings[min(k + 1, len(rings) - 1)]["at"])
                d = (b - a).normalized()
                ref = V(r.get("up", (0, 1, 0)))
                side = d.cross(ref).normalized()
                front = side.cross(d).normalized()
            side, front = V(side), V(front)
            row = []
            for i in range(seg):
                t = 2 * math.pi * i / seg
                c, s = math.cos(t), math.sin(t)
                x = math.copysign(abs(c) ** (2 / power), c)
                y = math.copysign(abs(s) ** (2 / power), s)
                m = r["radius"](t) if "radius" in r else 1.0
                m *= 1.0 + self.rng.uniform(-wobble, wobble)
                p = at + side * (x * r["rx"] * m) + front * (y * r["ry"] * m)
                p += V((0, 0, r["lift"](t) if "lift" in r else 0.0))
                bones = r["bones"](p) if callable(r["bones"]) else r["bones"]
                row.append(self.point(p, bones))
            rows.append(row)
        # Which way round the faces go depends on the ring's own axes.
        s0 = V(rings[0].get("side") or (0, 0, 0))
        flip = False
        if s0.length > 0:
            up = V(rings[-1]["at"]) - V(rings[0]["at"])
            flip = V(rings[0]["side"]).cross(V(rings[0]["front"])).dot(up) < 0
        else:
            flip = True
        u0, down = self._start()
        around = sum((self.verts[r[i]] - self.verts[r[i - 1]]).length for r in rows for i in range(seg)) / len(rows) / seg
        for k in range(len(rows) - 1):
            c = rings[k].get("color", color)
            step = sum((self.verts[a] - self.verts[b]).length for a, b in zip(rows[k], rows[k + 1])) / seg
            for i in range(seg):
                j = (i + 1) % seg
                q = [rows[k][i], rows[k][j], rows[k + 1][j], rows[k + 1][i]]
                uv = [(u0 + i * around, down), (u0 + (i + 1) * around, down), (u0 + (i + 1) * around, down + step), (u0 + i * around, down + step)]
                self.face(q[::-1] if flip else q, c, mat, uv[::-1] if flip else uv)
            down += step
        for end, on in ((0, caps[0]), (-1, caps[1])):
            if on:
                loop = rows[end] if (end == -1) != flip else rows[end][::-1]
                self.face(loop, rings[end].get("color", color), mat)
        return rows

    def box(self, at, size, axes=None, bones="chest", color=(1, 1, 1), mat="Detail", taper=1.0, bevel=0.25):
        """A box with cut corners. `axes` is a 3x3 matrix whose columns are its x, y and z."""
        m = axes or Matrix.Identity(3)
        grain = V(m.col[max(range(3), key=lambda i: size[i])])
        if bevel == 0:
            x, y, z = (V(m.col[i]) * size[i] * 0.5 for i in range(3))
            ids = [self.point(V(at) + x * a + y * b + z * c, bones) for c in (-1, 1) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            for q in ((3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
                self.face([ids[i] for i in q], color, mat, grain=grain)
            return
        x, y, z = (V(m.col[i]) for i in range(3))
        sx, sy, sz = (s * 0.5 for s in size)
        b = min(sx, sy, sz) * bevel
        rings = []
        for dz, k, inset in ((-sz, 1, b), (-sz + b, 1, 0), (sz - b, taper, 0), (sz, taper, b)):
            rings.append([V(at) + z * dz + x * px + y * py for px, py in self._cut(sx * k - inset, sy * k - inset, b)])
        ids = [[self.point(p, bones) for p in r] for r in rings]
        n = len(ids[0])
        for k in range(3):
            for i in range(n):
                j = (i + 1) % n
                self.face([ids[k][i], ids[k][j], ids[k + 1][j], ids[k + 1][i]], color, mat, grain=grain)
        self.face(ids[0][::-1], color, mat, grain=grain)
        self.face(ids[-1], color, mat, grain=grain)

    @staticmethod
    def _cut(x, y, b):
        return [(x, -y + b), (x, y - b), (x - b, y), (-x + b, y), (-x, y - b), (-x, -y + b), (-x + b, -y), (x - b, -y)]

    def spike(self, base, tip, r, bones, color, mat="Detail", seg=4, flat=0.5, bend=None):
        """A tapered tuft: fur, hair, kelp. `bend` pushes its middle."""
        base, tip = V(base), V(tip)
        mid = (base + tip) * 0.5 + V(bend or (0, 0, 0))
        w = bones if callable(bones) else (lambda p, b=bones: b)
        if FINE and r > (.004 if self._name(color, mat) in CARDS else .008) and self._name(color, mat) in HAIRY:
            if self._name(color, mat) in CARDS:
                return self.lock(base, mid, tip, r, flat, bones, color, mat)
            self.tuft(base, mid, tip, r, flat, bones, color, mat)
            r *= .62  # a thinner heart, so that you never see through it
            color = shade(color, .62)
        self.loft([
            {"at": base, "rx": r * 0.75, "ry": r * flat * 0.75, "bones": w},
            {"at": mid, "rx": r, "ry": r * flat, "bones": w, "color": shade(color, 1.08)},
            {"at": tip, "rx": r * 0.12, "ry": r * 0.1, "bones": w},
        ], seg=seg, color=shade(color, 0.8), mat=mat)

    def ball(self, at, r, bones, color, mat="Detail", seg=8, rows=5, squash=(1, 1, 1), axis=(0, 0, 1)):
        q = V((0, 0, 1)).rotation_difference(V(axis))
        rings = []
        for k in range(rows + 1):
            a = -math.pi / 2 + math.pi * k / rows
            rr = max(math.cos(a), 0.05) * r
            rings.append({"at": V(at) + q @ V((0, 0, math.sin(a) * r * squash[2])), "rx": rr * squash[0], "ry": rr * squash[1],
                "side": q @ V((1, 0, 0)), "front": q @ V((0, 1, 0)), "bones": bones})
        self.loft(rings, seg=seg, color=color, mat=mat)

    def plate(self, lines, bones, color, mat):
        """A blade: `lines` are cross-lines (top point, bottom point, half thickness, side axis)."""
        ids = []
        for top, bottom, t, n in lines:
            n = V(n) * t
            ids.append([self.point(V(top) + n, bones), self.point(V(bottom) + n, bones), self.point(V(bottom) - n, bones), self.point(V(top) - n, bones)])
        for k in range(len(ids) - 1):
            a, b = ids[k], ids[k + 1]
            for i in range(4):
                j = (i + 1) % 4
                self.face([a[i], a[j], b[j], b[i]], color, mat)
        self.face(ids[0][::-1], color, mat)
        self.face(ids[-1], color, mat)

    def sheet(self, at, nu, nv, thick, bones, color=(1, 1, 1), mat="Detail", under=None):
        """A bent plate or a piece of cloth. `at(u, v)` gives the point for u and v from 0 to 1.
        `color` can be a function of (u, v). `under` is the colour of the far side.
        The side that faces away from the middle of the body becomes the outside."""
        def side(u, v):
            e = 0.01
            a = V(at(min(1, u + e), v)) - V(at(max(0, u - e), v))
            b = V(at(u, min(1, v + e))) - V(at(u, max(0, v - e)))
            n = a.cross(b)
            return n.normalized() if n.length > 1e-12 else V((0, 0, 1))
        tint = color if callable(color) else (lambda u, v: color)
        if FINE:
            nu, nv = nu * 2, nv * 2
        spots = [((i + 0.5) / 5, (j + 0.5) / 5) for i in range(5) for j in range(5)]
        middle = V((0, 0, sum(V(at(*q)).z for q in spots) / 25))
        if sum(side(*q).dot(V(at(*q)) - middle) for q in spots) < 0:
            at, tint = (lambda u, v, f=at: f(1 - u, v)), (lambda u, v, f=tint: f(1 - u, v))
        rows = [[], []]
        for j in range(nv + 1):
            for k in (0, 1):
                row = []
                for i in range(nu + 1):
                    p = V(at(i / nu, j / nv))
                    w = bones(p) if callable(bones) else bones
                    row.append(self.point(p + side(i / nu, j / nv) * (thick * (0.5 - k)), w))
                rows[k].append(row)
        wide = sum((self.verts[r[i]] - self.verts[r[i + 1]]).length for r in rows[0] for i in range(nu)) / (nv + 1) / nu
        tall = sum((self.verts[rows[0][j][i]] - self.verts[rows[0][j + 1][i]]).length for j in range(nv) for i in range(nu + 1)) / (nu + 1) / nv
        u0, v0 = self._start()
        # The grain follows the longer side.
        across = wide * nu > tall * nv * 1.6

        def lay(y, x):
            q = (u0 + x * wide, v0 + y * tall)
            return q[::-1] if across else q
        for j in range(nv):
            for i in range(nu):
                c = tint((i + 0.5) / nu, (j + 0.5) / nv)
                a, b = rows
                # Both sides fold along the same line, so they never cut through each other.
                for tri in (((j, i), (j, i + 1), (j + 1, i + 1)), ((j, i), (j + 1, i + 1), (j + 1, i))):
                    self.face([a[y][x] for y, x in tri], c, mat, [lay(*q) for q in tri])
                    self.face([b[y][x] for y, x in reversed(tri)], under or shade(c, 0.6), mat, [lay(*q) for q in reversed(tri)])
        rim = [(0, i) for i in range(nu)] + [(j, nu) for j in range(nv)] + [(nv, i) for i in range(nu, 0, -1)] + [(j, 0) for j in range(nv, 0, -1)]
        for (j0, i0), (j1, i1) in zip(rim, rim[1:] + rim[:1]):
            self.face([rows[1][j0][i0], rows[1][j1][i1], rows[0][j1][i1], rows[0][j0][i0]], tint(i0 / nu, j0 / nv), mat)
        if FINE and mat == "Plate" and nu >= 12 and nv >= 6 and wide * nu > .09:
            self._rim(at, side, rim, nu, nv, thick, bones)

    def _rim(self, at, side, rim, nu, nv, thick, bones):
        """What an armourer adds to a plate: a rolled edge, and rivets just inside it."""
        def spot(i, j, up):
            u, v = min(1, max(0, i / nu)), min(1, max(0, j / nv))
            return V(at(u, v)) + side(u, v) * (thick * .5 + up)
        loop = [spot(i, j, -.001) for j, i in rim]
        rings = []
        for k in range(len(loop) + 1):
            p, q = loop[k % len(loop)], loop[(k + 1) % len(loop)]
            if (q - p).length < .004:
                continue
            j, i = rim[k % len(loop)]
            rings.append({"at": p, "rx": .0050, "ry": .0050, "up": side(i / nu, j / nv), "bones": bones})
        self.loft(rings, seg=4, color=(.92, .90, .86), mat="Plate", caps=(False, False))
        far, need = 0.0, .022
        for (j, i), (j1, i1) in zip(rim, rim[1:] + rim[:1]):
            inside = (min(nu - 1.1, max(1.1, i)), min(nv - .8, max(.8, j)))
            p = spot(*inside, .0005)
            far += (loop[rim.index((j1, i1))] - loop[rim.index((j, i))]).length
            if far >= need:
                need = far + .043
                self.ball(p, .0058, bones, (.80, .78, .74), mat="Plate", seg=4, rows=2, squash=(1, 1, .8), axis=side(inside[0] / nu, inside[1] / nv))

    def leaf(self, base, tip, width, out, bones, color, mat="Detail", curl=0.0):
        """A leaf with a raised middle. `out` is the way its top side faces."""
        base, tip, out = V(base), V(tip), V(out).normalized()
        long = tip - base
        if FINE and mat != "Plate":
            return self._real_leaf(base, long, width, out, bones, color, mat, curl)
        side = long.cross(out).normalized() * width
        top = [base, base + long * 0.4 + side + out * curl, tip, base + long * 0.4 - side + out * curl]
        ridge = base + long * 0.42 + out * (width * 0.45 + curl)
        ids = [self.point(q, bones) for q in top + [ridge, base + long * 0.42 + out * (curl - width * 0.1)]]
        for k in range(4):
            a, b = ids[k], ids[(k + 1) % 4]
            self.face([b, a, ids[4]], shade(color, 1.08 if k in (0, 1) else 0.88), mat)
            self.face([a, b, ids[5]], shade(color, 0.85), mat)

    def _real_leaf(self, base, long, width, out, bones, color, mat, curl):
        """A thin leaf with lobes, folded along its middle and curling at the end."""
        t, rng = self.thin, self.rng
        side = long.cross(out).normalized()
        steps, at = 9, len(t["verts"])
        roll, sag = rng.uniform(-.5, .5), rng.uniform(.1, .45)
        weight = bones if callable(bones) else (lambda p, b=bones: b)
        for k in range(steps + 1):
            v = k / steps
            half = width * math.sin(math.pi * min(1, v * .93 + .06)) ** .75 * (1 + .24 * math.sin(v * 19)) + .001
            mid = base + long * v + out * (curl * math.sin(math.pi * v) + long.length * sag * (v ** 2.4) * -.35)
            for sg in (-1, 0, 1):
                p = mid + side * sg * half + out * (abs(sg) * half * (.34 + roll * v * sg))
                w = weight(p)
                t["verts"].append(p)
                t["weights"].append(w if isinstance(w, dict) else {w: 1.0})
                t["normals"].append((out - side * sg * .35 + long.normalized() * (.35 * v)).normalized())
                t["open"].append(.55 + .45 * v if sg else .5)
        tone = shade(color, rng.uniform(.7, 1.15))
        for k in range(steps):
            for j in (0, 1):
                a = at + 3 * k + j
                t["faces"].append([a, a + 1, a + 4, a + 3])
                t["colors"].append(mix(shade(tone, .8 if j else 1.0), (.36, .26, .12), .5 * (k / steps) ** 3))
                t["mats"].append("Leaf")

    def tube(self, points, r, bones, color=(1, 1, 1), mat="Detail", seg=6, caps=True, flat=1.0):
        """A rope, rim or horn along `points`. `r` is one radius or one per point."""
        rr = r if isinstance(r, (list, tuple)) else [r] * len(points)
        d = V(points[-1]) - V(points[0])
        up = (1, 0, 0) if abs(d.x) < 0.5 * max(d.length, 1e-6) else (0, 0, 1)
        self.loft([{"at": p, "rx": a, "ry": a * flat, "bones": bones, "up": up} for p, a in zip(points, rr)], seg=seg, color=color, mat=mat, caps=(caps, caps))

    # -------------------------------------------------------------- to Blender

    def build(self, name, arm, materials, smooth_angle=38.0, ao=0.55, edge_light=0.35, patchy=0.05, worn=False, grime=1.0):
        if FINE:
            return self._build_fine(name, arm, materials, smooth_angle)
        me = bpy.data.meshes.new(name)
        me.from_pydata(self.verts, [], self.faces)
        # A model that has no material for a kind keeps it in "Detail".
        self.mats = [m if m in materials else "Detail" for m in self.mats]
        slots = [m for m in materials if m in set(self.mats)]
        for m in slots:
            me.materials.append(materials[m])
        for p, m in zip(me.polygons, self.mats):
            p.material_index = slots.index(m)
        lay = me.uv_layers.new(name="UVMap")
        for p, uv in zip(me.polygons, self.uvs):
            for li, q in zip(p.loop_indices, uv):
                lay.data[li].uv = q
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.recalc_face_normals(bm, faces=[f for f in bm.faces])
        bm.to_mesh(me)
        bm.free()
        self._paint(me, ao, edge_light, patchy, worn, grime)
        ob = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(ob)
        for b in arm.data.bones:
            ob.vertex_groups.new(name=b.name)
        for i, w in enumerate(self.weights):
            total = sum(w.values())
            for bone, k in w.items():
                ob.vertex_groups[bone].add([i], k / total, "REPLACE")
        ob.parent = arm
        ob.modifiers.new("Armature", "ARMATURE").object = arm
        me.shade_smooth()
        me.set_sharp_from_angle(angle=math.radians(smooth_angle))
        return ob

    def _build_fine(self, name, arm, materials, smooth_angle):
        """The same shapes, rounded off, with firm but not razor-sharp edges."""
        import bmesh
        me = bpy.data.meshes.new(name)
        me.from_pydata(self.verts, [], self.faces)
        self.mats = [m if m in materials else "Detail" for m in self.mats]
        slots = [m for m in materials if m in set(self.mats)]
        for m in slots:
            me.materials.append(materials[m])
        me.polygons.foreach_set("material_index", [slots.index(m) for m in self.mats])
        lay = me.uv_layers.new(name="UVMap")
        lay.data.foreach_set("uv", [x for uv in self.uvs for q in uv for x in q])
        tint = me.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
        tint.data.foreach_set("color_srgb", [x for f, c in zip(self.faces, self.colors) for _ in f for x in (*c[:3], 1.0)])
        me.color_attributes.active_color = tint
        ob = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(ob)
        for b in arm.data.bones:
            ob.vertex_groups.new(name=b.name)
        for i, w in enumerate(self.weights):
            total = sum(w.values())
            for bone, k in w.items():
                ob.vertex_groups[bone].add([i], k / total, "REPLACE")
        bm = bmesh.new()
        bm.from_mesh(me)
        # The human skin already knows its outside; open pieces of it would be turned inside out.
        bmesh.ops.recalc_face_normals(bm, faces=[f for f in bm.faces if not all(v.index in self.fixed for v in f.verts)])
        crease = bm.edges.layers.float.new("crease_edge")
        for e in bm.edges:
            if len(e.link_faces) != 2:
                e[crease] = 1.0
            else:
                bend = e.calc_face_angle(0.0)
                e[crease] = min(.72, max(0.0, (bend - math.radians(38)) / math.radians(40)))
        bm.to_mesh(me)
        bm.free()
        mod = ob.modifiers.new("Round", "SUBSURF")
        mod.levels = 1
        mod.use_limit_surface = False
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.modifier_apply(modifier="Round")
        me = ob.data
        for mat, dye in self.dyes.items():
            slot, tint, seen = slots.index(mat), me.color_attributes["Color"].data, {}
            for p in me.polygons:
                if p.material_index == slot:
                    for li, v in zip(p.loop_indices, p.vertices):
                        if v not in seen:
                            seen[v] = (*[min(1.0, x) for x in dye(me.vertices[v].co)[:3]], 1.0)
                        tint[li].color_srgb = seen[v]
        self._wrinkle(me)
        self._masks(me)
        me = self._lighten(ob)
        for coat in self.coats:
            self._grow(ob, arm, materials, **coat)
        me.shade_smooth()
        me.set_sharp_from_angle(angle=math.radians(max(smooth_angle, 48.0)))
        if self.thin["verts"]:
            self._add_thin(ob, arm, materials)
        ob.parent = arm
        ob.modifiers.new("Armature", "ARMATURE").object = arm
        return ob

    def _lighten(self, ob):
        """Take away the triangles that nobody can see: flat and gently bent places need few, a bent edge keeps
        its own. FULL=1 leaves everything in."""
        flat = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        if os.environ.get("FULL") or flat < 4000 or LIGHT >= 1:
            return ob.data

        def read(me):
            """For every corner: its point and its two masks (the second is 1 where nothing is worn)."""
            corner, mask = np.empty(len(me.loops), dtype=np.int64), np.empty(len(me.loops) * 2)
            me.loops.foreach_get("vertex_index", corner)
            me.uv_layers["Masks"].data.foreach_get("uv", mask)
            return corner, mask.reshape(-1, 2)
        old = ob.data
        corner, mask = read(old)
        here = np.empty((len(old.vertices), 2))
        here[corner] = mask
        tree = KDTree(len(old.vertices))
        for i, v in enumerate(old.vertices):
            tree.insert(v.co, i)
        tree.balance()
        mod = ob.modifiers.new("Lighter", "DECIMATE")
        mod.ratio = max(LIGHT, 3000 / flat)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.modifier_apply(modifier="Lighter")
        me = ob.data
        # A big flat face now has corners only at the edges of its plank or plate, and would look worn all over.
        # What its middle was like before decides.
        corner, mask = read(me)
        for p in me.polygons:
            at = slice(p.loop_start, p.loop_start + p.loop_total)
            middle = here[tree.find(p.center)[1]]
            off = middle[1] - mask[at, 1].mean()
            if off > .2:  # only where it shows, because every change cuts the face loose from its neighbours
                mask[at, 1] = np.clip(mask[at, 1] + off, 0, 1)
        me.uv_layers["Masks"].data.foreach_set("uv", mask.ravel())
        me.uv_layers.active_index = 0
        return me

    def _wrinkle(self, me):
        """Cloth is never smooth: long soft folds that run down, and small creases between them."""
        cloth = {i for i, m in enumerate(me.materials) if m.name.split(".")[0] in ("Main", "Trim", "Cloth")}
        hit = {v for p in me.polygons if p.material_index in cloth for v in p.vertices}
        # Read everything first: touching a point makes Blender work out all the normals again.
        normal = {i: me.vertices[i].normal.copy() for i in hit}
        for i in hit:
            v = me.vertices[i]
            p = v.co
            long = noise.noise(V((p.x * 13, p.y * 13, p.z * 3.2)))
            fine = 1 - abs(noise.noise(V((p.x * 27, p.y * 27, p.z * 15 + 7))) * 2)
            v.co = p + normal[i] * (long * .0075 + fine * .0035)
        me.update()

    def _grow(self, ob, arm, materials, mat, zones, bald=None, wide=.0020):
        """A coat of short hair on every face made of `mat`. `zones` says for each bone how long the hair
        is, how many hairs there are per square metre and which way they lie (None: along the bone)."""
        me, rng = ob.data, self.rng
        names = {g.index: g.name for g in ob.vertex_groups}
        slot = {i for i, m in enumerate(me.materials) if m == materials[mat]}
        tint = me.color_attributes["Color"].data
        for p in me.polygons:
            if p.material_index not in slot:
                continue
            if bald and bald(p.center):  # no hair where clothes would press on it
                continue
            groups = me.vertices[p.vertices[0]].groups
            weight = {names[g.group]: g.weight for g in groups if g.weight > .02}
            if not weight:
                continue
            bone = max(weight, key=weight.get)
            zone = zones.get(bone, zones.get(bone[:-1]))
            if zone is None:
                continue
            length, density, comb = zone
            b = arm.data.bones[bone]
            comb = V(comb) if comb else (b.tail_local - b.head_local).normalized()
            n = p.normal
            lie = comb - n * n.dot(comb)
            if lie.length < .15:
                lie = n.orthogonal()
            lie.normalize()
            count = p.area * density * (.06 if os.environ.get("PARTS") else 1 if os.environ.get("FULL") else COAT)
            count = int(count) + (rng.random() < count % 1)
            cs = [me.vertices[v].co for v in p.vertices]
            c = tint[p.loop_indices[0]].color_srgb
            for _ in range(count):
                i, u, v = rng.randrange(1, len(cs) - 1), rng.random(), rng.random()
                if u + v > 1:
                    u, v = 1 - u, 1 - v
                at = cs[0] + (cs[i] - cs[0]) * u + (cs[i + 1] - cs[0]) * v
                k = length * rng.uniform(.6, 1.3)
                swirl = noise.noise(at * 9) * .7
                d = (lie + n.cross(lie) * (swirl + rng.gauss(0, .12))).normalized()
                tone = rng.uniform(.62, 1.25) * (1 + .25 * noise.noise(at * 16))
                self.strand([at - n * .002, at + d * k * .5 + n * k * .24, at + d * k + n * k * rng.uniform(.10, .30)], wide * (1 if os.environ.get("FULL") else 1.3) * rng.uniform(.8, 1.4), weight,
                    tuple(min(1, x * tone) for x in c[:3]), mat, n, root=.55)

    def _add_thin(self, ob, arm, materials):
        """Join the hair and leaves on, keeping their own soft light."""
        t, me = self.thin, ob.data
        slots = [m.name for m in me.materials]
        mats = [m if m in materials else "Detail" for m in t["mats"]]
        for m in dict.fromkeys(mats):
            if materials[m].name not in slots:
                me.materials.append(materials[m])
                slots.append(materials[m].name)
        new = bpy.data.meshes.new("thin")
        new.from_pydata(t["verts"], [], t["faces"])
        for m in me.materials:
            new.materials.append(m)
        new.polygons.foreach_set("material_index", [slots.index(materials[m].name) for m in mats])
        corner = np.empty(len(new.loops), dtype=np.int64)
        new.loops.foreach_get("vertex_index", corner)
        flat = new.uv_layers.new(name="UVMap")
        co = np.array([t["uv"].get(i) or (p.x + p.y, p.z) for i, p in enumerate(t["verts"])])
        flat.data.foreach_set("uv", co[corner].ravel())
        tint = new.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
        tint.data.foreach_set("color_srgb", [x for f, c in zip(t["faces"], t["colors"]) for _ in f for x in (*c[:3], 1.0)])
        masks = new.uv_layers.new(name="Masks")
        masks.data.foreach_set("uv", np.stack((np.array(t["open"])[corner], np.ones(len(corner))), 1).ravel())
        other = bpy.data.objects.new("thin", new)
        bpy.context.collection.objects.link(other)
        for g in ob.vertex_groups:
            other.vertex_groups.new(name=g.name)
        for i, w in enumerate(t["weights"]):
            total = sum(w.values())
            for bone, k in w.items():
                other.vertex_groups[bone].add([i], k / total, "REPLACE")
        old = len(me.loops)
        normals = [n.vector.copy() for n in me.corner_normals]
        bpy.ops.object.select_all(action="DESELECT")
        other.select_set(True)
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.join()
        me = ob.data
        assert len(me.loops) == old + len(corner)
        me.normals_split_custom_set(normals + [t["normals"][i] for i in corner])
        me.uv_layers.active_index = 0


    def _masks(self, me):
        """A second set of UVs that holds, for each point, how open it is (1 is fully open) and how much
        its edge sticks out. The game turns those into dirt in the creases and bright, worn edges."""
        n = len(me.vertices)
        co = np.empty(n * 3)
        me.vertices.foreach_get("co", co)
        no = np.empty(n * 3)
        me.vertices.foreach_get("normal", no)
        co, no = co.reshape(-1, 3), no.reshape(-1, 3)
        ends = np.empty(len(me.edges) * 2, dtype=np.int64)
        me.edges.foreach_get("vertices", ends)
        a, b = ends.reshape(-1, 2).T
        d = co[b] - co[a]
        long = np.linalg.norm(d, axis=1) + 1e-9
        bend, count = np.zeros(n), np.zeros(n)
        for i, j, sg in ((a, b, 1), (b, a, -1)):
            np.add.at(bend, i, -(d * sg * no[i]).sum(1) / long)
            np.add.at(count, i, 1)
        out = np.clip(bend / np.maximum(count, 1) * 2.4 - .22, 0, 1)
        tree = BVHTree.FromPolygons([v.co for v in me.vertices], [tuple(p.vertices) for p in me.polygons], epsilon=0.0)
        rng = random.Random(7)
        dirs = []
        while len(dirs) < 40:
            q = V((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))
            if 0.1 < q.length < 1:
                dirs.append(q.normalized())
        cast = tree.ray_cast
        free = np.empty(n)
        for i, v in enumerate(me.vertices):
            m = v.normal
            at = v.co + m * .003
            hits = tot = 0.0
            for q in dirs:
                f = q.dot(m)
                if f > .08:
                    tot += f
                    far = cast(at, q, .28)[3]
                    if far is not None:
                        hits += f * (1.0 - far / .28)
            free[i] = 1.0 - hits / tot if tot else 1.0
        lay = me.uv_layers.new(name="Masks")
        at = np.empty(len(me.loops), dtype=np.int64)
        me.loops.foreach_get("vertex_index", at)
        # glTF turns v upside down, so it is stored that way round here.
        lay.data.foreach_set("uv", np.stack((free[at], 1.0 - out[at] * free[at]), 1).ravel())
        me.uv_layers.active_index = 0

    def _paint(self, me, ao, edge_light, patchy, worn, grime):
        """Paint soft shadow into creases and light onto edges, so shapes read without textures."""
        tree = BVHTree.FromPolygons([v.co for v in me.vertices], [tuple(p.vertices) for p in me.polygons], epsilon=0.0)
        rng = random.Random(7)
        dirs = []
        while len(dirs) < 48:
            d = V((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))
            if 0.1 < d.length < 1:
                dirs.append(d.normalized())
        occ = {}
        for p in me.polygons:
            for v in p.vertices:
                n = p.normal
                at = me.vertices[v].co * 0.9 + p.center * 0.1 + n * 0.004
                hits = tot = 0.0
                for d in dirs:
                    f = d.dot(n)
                    if f <= 0.05:
                        continue
                    tot += f
                    _, _, _, dist = tree.ray_cast(at, d, 0.35)
                    if dist is not None:
                        hits += f * (1.0 - dist / 0.35)
                occ[(p.index, v)] = hits / tot if tot else 0.0
        # An edge that sticks out catches light.
        near = {}
        for p in me.polygons:
            for v in p.vertices:
                near.setdefault(v, []).append(p)
        out = {}
        for v, ps in near.items():
            c = sum((p.center for p in ps), V()) / len(ps)
            n = sum((p.normal for p in ps), V())
            if n.length > 0 and len(ps) > 1:
                size = max(max((p.center - me.vertices[v].co).length for p in ps), 1e-5)
                out[v] = max(0.0, (me.vertices[v].co - c).dot(n.normalized()) / size)
        attr = me.color_attributes.new("Color", "BYTE_COLOR", "CORNER")
        for p in me.polygons:
            c = self.colors[p.index]
            jitter = 1.0 + rng.uniform(-patchy, patchy)
            wear = (KINDS | SOFT).get(self.mats[p.index], KINDS["Cloth"]) if worn else None
            for li, v in zip(p.loop_indices, p.vertices):
                if wear:
                    light, dark, blotch = wear
                    at = me.vertices[v].co
                    o = occ[(p.index, v)]
                    spots = noise.fractal(at * 7.0, 1.0, 2.0, 4) * blotch * 1.6 * grime
                    # Grime gathers in creases and near the ground.
                    k = (1.0 - dark * o ** .8) * (1.0 + light * max(0.0, out.get(v, 0.0) - .12) * (1.0 - o)) * (1.0 + spots) * (1.0 + .06 * jitter - .06)
                    k *= 1.0 - .30 * grime * max(0.0, 1.0 - at.z / .55)
                    col = mix(tuple(shade(c, k)), tuple(shade((.40, .42, .52), k * .4)), o * .22)
                    attr.data[li].color_srgb = (*[min(1.0, x) for x in col], 1.0)
                    continue
                k = (1.0 - ao * occ[(p.index, v)]) * (1.0 + edge_light * out.get(v, 0.0)) * jitter
                cold = occ[(p.index, v)] * 0.25
                col = mix(tuple(shade(c, k)), shade((0.35, 0.45, 0.75), k * 0.3), cold)
                attr.data[li].color_srgb = (*[min(1.0, x) for x in col], 1.0)


# ------------------------------------------------------------------ skeleton and movement

def skeleton(name, bones):
    """bones: name -> (parent or None, head, tail)."""
    arm = bpy.data.objects.new(name, bpy.data.armatures.new(name))
    bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for b, (parent, head, tail) in bones.items():
        e = arm.data.edit_bones.new(b)
        e.head, e.tail = head, tail
        if parent:
            e.parent = arm.data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


def turn(deg):
    """Degrees around the character's own x (swing forward), y (lean) and z (twist), in that order."""
    x, y, z = (math.radians(a) for a in deg)
    return Quaternion((0, 0, 1), z) @ Quaternion((0, 1, 0), y) @ Quaternion((1, 0, 0), x)


class Mover:
    """Turns poses into animations. A pose is {bone: (x, y, z) degrees}, plus "move" (hips, metres)
    and "foot_l"/"foot_r" (forward, up, toe degrees), which bend the legs to reach that spot."""

    def __init__(self, arm, palm=0.085):
        self.arm = arm
        self.palm = palm
        self.rest = {b.name: b.matrix_local.to_quaternion() for b in arm.data.bones}
        for pb in arm.pose.bones:
            pb.rotation_mode = "QUATERNION"

    def clip(self, name, seconds, pose_at, fps=30, step=2):
        scene = bpy.context.scene
        scene.render.fps = fps
        act = bpy.data.actions.new(name)
        ad = self.arm.animation_data_create()
        ad.action = act
        frames = max(1, round(seconds * fps))
        last = {}
        for f in sorted({*range(0, frames, step), frames}):
            pose = pose_at(f / frames)
            hips = V(pose.get("move", (0, 0, 0)))
            turns = {k: turn(v) for k, v in pose.items() if k in self.rest and not k.startswith("foot_")}
            for s in ("l", "r"):
                if "foot_" + s in pose:
                    self._leg(s, pose["foot_" + s], hips, turns)
            self._arms(pose, hips, turns)
            for pb in self.arm.pose.bones:
                r = self.rest[pb.name]
                q = r.inverted() @ turns.get(pb.name, Quaternion()) @ r
                if pb.name in last and last[pb.name].dot(q) < 0:
                    q.negate()
                last[pb.name] = q.copy()
                pb.rotation_quaternion = q
                pb.keyframe_insert("rotation_quaternion", frame=f)
                if pb.name == "hips":
                    pb.location = r.inverted() @ hips
                    pb.keyframe_insert("location", frame=f)
        track = ad.nla_tracks.new()
        track.name = name
        track.strips.new(name, 0, act).name = name
        track.mute = True
        ad.action = None
        for pb in self.arm.pose.bones:
            pb.rotation_quaternion = Quaternion()
            pb.location = (0, 0, 0)

    def _leg(self, s, foot, hips, turns):
        bones = self.arm.data.bones
        thigh, shin, ft = bones["thigh_" + s], bones["shin_" + s], bones["foot_" + s]
        base = turns.get("hips", Quaternion())
        pivot = bones["hips"].head_local
        hip = pivot + hips + base @ (thigh.head_local - pivot)
        goal = V((ft.head_local.x + (foot[3] if len(foot) > 3 else 0), ft.head_local.y + foot[0], ft.head_local.z + foot[1]))
        a, b = thigh.length, shin.length
        to = goal - hip
        dist = min(max(to.length, abs(a - b) + 0.01), a + b - 0.002)
        d = to.normalized()
        ahead = (V((0, 1, 0)) - d * d.y).normalized()
        k = math.acos(max(-1, min(1, (a * a + dist * dist - b * b) / (2 * a * dist))))
        knee = hip + (d * math.cos(k) + ahead * math.sin(k)) * a
        goal = hip + d * dist

        def aim(rest_dir, want):
            return rest_dir.normalized().rotation_difference(want.normalized())
        qt = aim(thigh.tail_local - thigh.head_local, knee - hip)
        qs = aim(shin.tail_local - shin.head_local, goal - knee)
        qf = turn((foot[2], 0, 0))
        turns["thigh_" + s] = base.inverted() @ qt
        turns["shin_" + s] = qt.inverted() @ qs
        turns["foot_" + s] = qs.inverted() @ qf


    def _placed(self, bone, hips, turns):
        """Where a bone's start is, and how far it is turned, in this pose."""
        chain = []
        b = self.arm.data.bones[bone]
        while b:
            chain.append(b)
            b = b.parent
        at, q = V((0, 0, 0)), Quaternion()
        last = None
        for b in reversed(chain):
            at = at + q @ (b.head_local - (last.head_local if last else V((0, 0, 0))))
            if b.name == "hips":
                at = at + hips
            q = q @ turns.get(b.name, Quaternion())
            last = b
        return at, q

    def _arms(self, pose, hips, turns):
        """Optional, instead of turning the arms by hand. All of it moves along with the chest:
        "reach_r"/"reach_l": where the hand goes. "point": which way the weapon points.
        "point_l": the same for a second weapon in the left hand.
        "grip": the left hand holds the weapon this far along it, instead of "reach_l"."""
        if "reach_r" not in pose:
            return
        at, q = self._placed("chest", hips, turns)
        chest = self.arm.data.bones["chest"].head_local

        def spot(p):
            return at + q @ (V(p) - chest)
        self._reach("r", spot(pose["reach_r"]), hips, turns)
        self._point("r", q @ V(pose["point"]).normalized(), hips, turns)
        if "grip" in pose and pose["grip"][0] > -9:
            w, wq = self._placed("weapon", hips, turns)
            axis = wq @ V((0, 1, 0))
            self._reach("l", w + axis * pose["grip"][0], hips, turns)
            self._point("l", axis, hips, turns)
        elif "reach_l" in pose:
            self._reach("l", spot(pose["reach_l"]), hips, turns)
            if "point_l" in pose:
                self._point("l", q @ V(pose["point_l"]).normalized(), hips, turns)

    def _reach(self, s, palm, hips, turns):
        bones = self.arm.data.bones
        up, fo, ha = bones["upper_" + s], bones["fore_" + s], bones["hand_" + s]
        start, _ = self._placed("upper_" + s, hips, turns)
        _, cq = self._placed("chest", hips, turns)
        # The palm sits a little past the wrist.
        a, b = up.length, fo.length + self.palm
        to = palm - start
        dist = min(max(to.length, abs(a - b) + 0.02), a + b - 0.004)
        d = to.normalized()
        pole = cq @ V((0.75 if s == "r" else -0.75, -0.45, -0.75))
        bend = (pole - d * d.dot(pole)).normalized()
        k = math.acos(max(-1, min(1, (a * a + dist * dist - b * b) / (2 * a * dist))))
        elbow = start + (d * math.cos(k) + bend * math.sin(k)) * a
        qu = cq @ (up.tail_local - up.head_local).normalized().rotation_difference(cq.inverted() @ (elbow - start).normalized())
        want = (start + d * dist - elbow).normalized()
        qf = qu @ (fo.tail_local - fo.head_local).normalized().rotation_difference(qu.inverted() @ want)
        turns["upper_" + s] = cq.inverted() @ qu
        turns["fore_" + s] = qu.inverted() @ qf
        turns["hand_" + s] = Quaternion()

    def _point(self, s, want, hips, turns):
        _, q = self._placed("fore_" + s, hips, turns)
        turns["hand_" + s] = V((0, 1, 0)).rotation_difference(q.inverted() @ want)


def ease(t):
    return t * t * (3 - 2 * t)


def keys(points):
    """pose_at for a list of (time 0..1, pose): blends smoothly from one pose to the next."""
    names = {n for _, p in points for n in p}

    def at(t):
        for (t0, a), (t1, b) in zip(points, points[1:]):
            if t <= t1:
                k = ease((t - t0) / (t1 - t0)) if t1 > t0 else 1.0
                break
        out = {}
        for n in names:
            size = len(a.get(n) or b.get(n) or (0, 0, 0))
            pa, pb = a.get(n, (0,) * size), b.get(n, (0,) * size)
            out[n] = tuple(x + (y - x) * k for x, y in zip(pa, pb))
        return out
    return at


def material(name, color=(1, 1, 1), rough=0.85, metal=0.0, glow=None, paint=True):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    n = m.node_tree.nodes["Principled BSDF"]
    n.inputs["Base Color"].default_value = (*color, 1)
    n.inputs["Roughness"].default_value = rough
    n.inputs["Metallic"].default_value = metal
    if paint:
        a = m.node_tree.nodes.new("ShaderNodeVertexColor")
        a.layer_name = "Color"
        m.node_tree.links.new(a.outputs["Color"], n.inputs["Base Color"])
    if glow:
        n.inputs["Emission Color"].default_value = (*glow, 1)
        n.inputs["Emission Strength"].default_value = 3.0
    return m


def export(path):
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_animations=True,
        export_animation_mode="NLA_TRACKS", export_vertex_color="ACTIVE", export_all_vertex_colors=False,
        export_yup=True, export_apply=False, export_skins=True, export_optimize_animation_size=True,
        export_image_format="NONE", export_texcoords=True)
