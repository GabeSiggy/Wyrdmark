"""Shared pieces for the enemies of Wispmire Hollow (wispmire.py): real human bodies that the peat has
tanned, dried and overgrown, and the cloth, straw, roots, rope and moss they wear.

Everything here is drawn straight onto the finished body, in its final measures. One creature is built
per run, because the figure module holds the measures of one body at a time.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np  # noqa: E402

import anatomy  # noqa: E402
import kit  # noqa: E402
kit.FINE = True
import figure  # noqa: E402
import flesh  # noqa: E402
from figure import *  # noqa: E402,F403
from mathutils import noise  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402

from kit import Mover, ease, export, keys, material, mix, of, paint, shade, skeleton  # noqa: E402

# How far the fingers are bent: a loose dead hand, a claw, a fist around a shaft.
LIMP = {"index": (14, 22, 14), "middle": (20, 26, 16), "ring": (26, 30, 18), "pinky": (30, 32, 18), "thumb": (6, 12, 14)}
CLAW = {"index": (-8, 48, 34), "middle": (-4, 52, 36), "ring": (0, 52, 36), "pinky": (4, 50, 34), "thumb": (-10, 26, 30)}
FIST = dict(flesh.GRIP)

ROOT = paint(.20, .14, .10, "wood")
BOG_OAK = paint(.17, .13, .11, "wood")
CORD = paint(.46, .36, .22, "rope")
MOSS, MOSS_LIGHT = paint(.20, .27, .09, "hairy"), paint(.40, .46, .16, "hairy")
RUSH = paint(.46, .39, .22, "hairy")
OLD_GOLD = paint(.86, .62, .24, "iron")
OLD_BRONZE = paint(.44, .34, .20, "iron")
PEAT = paint(.13, .095, .07, "stone")
FOX = paint(.27, .115, .060, "hairy")


class Creature:
    """A body with its skeleton, and one Sculptor `s` that everything is added to."""

    def __init__(self, name, body, tall, hands=(LIMP, LIMP), arms=1.0, legs=0.0, thin=None):
        self.name, self.legs = name, legs
        self.soft = {}  # painted sheets: a colour for every corner of a face
        old_bend = flesh.bones_of_hand
        by_side = {"r": hands[0], "l": hands[1]}
        flesh.bones_of_hand = lambda n, bend: old_bend(n, by_side[n])
        old_joints = figure.human_joints

        def longer(bones, numbers):
            spots, size = old_joints(bones, numbers)
            return spots, {k: v * (arms if k[:5] in ("upper", "fore_") else 1) for k, v in size.items()}
        figure.human_joints = longer
        figure.empty_scene()
        human = anatomy.Body(body, tall)
        rest = figure.reshape(figure.body_bones(), None, human)
        self.points, self.pull = flesh.fitted()
        self.points = np.array(self.points)
        self.faces = [list(dict.fromkeys(f)) for f in human.faces.tolist()]
        self.eyes = human.eyes
        names = sorted({b for w in self.pull for b in w})
        self.w = {b: np.array([w.get(b, 0) for w in self.pull]) for b in names}
        for b in ("upper_r", "upper_l", "fore_r", "fore_l", "hand_r", "hand_l", "chest", "hips", "head", "neck", "spine"):
            self.w.setdefault(b, np.zeros(len(self.points)))
        self.j = {b: (V(h), V(t)) for b, (p, h, t) in rest.items()}
        self.eye = V(self.points[self.eyes & (self.points[:, 0] > 0)].mean(0))
        self.crown = float(self.points[:, 2].max())
        self.arms = sum(self.w[b + n] for b in ("upper_", "fore_", "hand_") for n in "rl")
        if thin:
            self.points = thin(self)
        if legs:
            self.points[:, 2] = self.stretch(self.points[:, 2])
            rest = {b: (p, self.lift(h), self.lift(t)) for b, (p, h, t) in rest.items()}
            self.j = {b: (V(h), V(t)) for b, (p, h, t) in rest.items()}
            self.eye = self.lift(self.eye)
            self.crown += legs
        self.arm = skeleton(name, rest)
        self.tree = BVHTree.FromPolygons(self.points.tolist(), self.faces)
        slim = [f for f in self.faces if self.arms[f[0]] < .5 and self.w["head"][f[0]] < .2]
        self.trunk = BVHTree.FromPolygons(self.points.tolist(), slim)
        low = [f for f in self.faces if self.w["head"][f[0]] < .05 and self.points[f[0], 2] < self.j["neck"][0].z + .05]
        self.shoulders = BVHTree.FromPolygons(self.points.tolist(), low)
        self.s = figure.part("body")

    def stretch(self, z):
        k = np.clip((np.asarray(z, float) - .10) / .78, 0, 1)
        return z + self.legs * k

    def lift(self, p):
        return V((p[0], p[1], float(self.stretch(p[2]))))

    # -------------------------------------------------------------- the skin itself
    def skin(self, color, keep=None, mat="Skin"):
        """The body. `color` may be a function of (point, bones). `keep` leaves out what clothes hide."""
        s, ids = self.s, {}
        take = keep(self) if keep else np.ones(len(self.points), bool)
        take = take & ~self.eyes
        for f in self.faces:
            if not all(take[v] for v in f):
                continue
            for v in f:
                if v not in ids:
                    ids[v] = s.point(self.points[v], self.pull[v])
                    s.fixed.add(ids[v])
            mid = self.points[f].mean(0)
            s.face([ids[v] for v in f], color(mid, self.pull[f[0]]) if callable(color) else color, mat)

    def eyeballs(self, r=.0105, back=.004, color=(1, 1, 1), mat="Eyes"):
        for sx in (1, -1):
            self.s.ball(V((self.eye.x * sx, self.eye.y - back, self.eye.z)), r, "head", color, mat=mat, seg=8, rows=6)

    def snug(self, keep, puff, color, mat="Main", ripple=.004):
        """Cloth that fits closely: the body's own shape, a little thicker."""
        s, ids = self.s, {}
        take = keep(self) & ~self.eyes
        import bpy
        me = bpy.data.meshes.new("snug")
        me.from_pydata(self.points.tolist(), [], self.faces)
        out = np.array([v.normal for v in me.vertices])
        bpy.data.meshes.remove(me)
        for f in self.faces:
            if not all(take[v] for v in f):
                continue
            for v in f:
                if v not in ids:
                    q = V(self.points[v]) + V(out[v]) * (puff + ripple * noise.noise(V(self.points[v]) * 26))
                    ids[v] = s.point(q, self.pull[v])
                    s.fixed.add(ids[v])
            mid = self.points[f].mean(0)
            s.face([ids[v] for v in f], color(mid) if callable(color) else color, mat)

    # -------------------------------------------------------------- finding places on the body
    def near(self, p, off=0.0, trunk=False):
        """The place on the skin nearest to `p`, lifted `off`, and which way it faces."""
        at, n, _, _ = (self.trunk if trunk else self.tree).find_nearest(V(p))
        if n.dot(V(p) - at) < 0:
            n = -n if (V(p) - at).length > .02 else n
        return at + n * off, n

    def bones_at(self, p):
        i = int(((self.points - np.array(p)) ** 2).sum(1).argmin())
        return self.pull[i]

    def ring(self, z, n=48, band=.035, soft=2, collar=False):
        """How far a rope or cloth stands from the middle at height `z`, all the way around."""
        near = (abs(self.points[:, 2] - z) < band) & (self.arms < .25)
        if collar:  # never the chin
            near &= self.w["head"] < .25
        if not near.any():
            near = abs(self.points[:, 2] - z) < band * 3
        p = self.points[near][:, :2]
        mid = np.array((0, (p[:, 1].max() + p[:, 1].min()) / 2))
        t = np.linspace(0, 2 * math.pi, n, endpoint=False)
        d = np.stack((np.sin(t), np.cos(t)), 1)
        r = ((p - mid) @ d.T).max(0)
        for _ in range(soft):
            r = (np.roll(r, 1) + 2 * r + np.roll(r, -1)) / 4
        return mid, r

    def cloth_bones(self, p):
        """Cloth below the belt swings with the legs and the robe bones."""
        belt = self.j["thigh_r"][0].z + .03
        if p.z > belt:
            z = [(self.j["hips"][0].z, "hips"), (self.j["spine"][0].z + .02, "spine"), (self.j["chest"][0].z + .05, "chest")]
            return blend(p.z, z)
        k = min(1.0, (belt - p.z) / .30)
        side = min(1, abs(p.x) / .16)
        leg = "thigh_r" if p.x > 0 else "thigh_l"
        robe = "robe_f" if p.y > 0 else "robe_b"
        return {"hips": 1 - .85 * k, leg: .55 * k * side + .15 * k, robe: .70 * k - .55 * k * side + .001}

    # -------------------------------------------------------------- things to wear
    def drape(self, top, low, off=.014, flare=.0, color=(1, 1, 1), mat="Detail", tears=.12, pleats=11, deep=.016, start=0.0, end=1.0, nu=44, nv=16, bones=None, seed=0, sag=0.0, thick=.004):
        """Old cloth that hangs around the body from `top` down to `low`. It only touches where the body
        is widest. `start`/`end` go around it, from 0 at the front over the right side to 1."""
        zs = np.linspace(top, low, nv * 2 + 3)
        rows, prev = [], None
        for z in zs:
            mid, r = self.ring(z)
            if prev is not None:
                r = np.maximum(r, prev - .010)
            prev = r
            rows.append((mid, r))
        ys = np.array([m[1] for m, _ in rows])
        ys = np.convolve(np.r_[[ys[0]] * 3, ys, [ys[-1]] * 3], np.ones(7) / 7, "valid")

        def at(u, v):
            a = 2 * math.pi * (start + (end - start) * u)
            rag = noise.noise(V((math.sin(a) * 4.1 + seed, math.cos(a) * 4.1, seed))) + .6 * noise.noise(V((math.sin(a) * 13 + seed, math.cos(a) * 13, 3)))
            v2 = v * (1 - tears * (.5 + rag))
            i = min(len(rows) - 1.001, max(0, v2 * (len(rows) - 1)))
            k, f = int(i), i - int(i)
            c = (a / (2 * math.pi) * 48) % 48
            c0, g = int(c) % 48, c - int(c)
            look = lambda r: r[c0] * (1 - g) + r[(c0 + 1) % 48] * g  # noqa: E731
            r = look(rows[k][1]) * (1 - f) + look(rows[k + 1][1]) * f
            y = ys[k] * (1 - f) + ys[k + 1] * f
            wave = math.sin(a * pleats + 2.2 * noise.noise(V((a * 1.7, v * 2, seed)))) * .6 + noise.noise(V((math.sin(a) * 5, math.cos(a) * 5, v * 3 + seed)))
            r += off + flare * v2 ** 1.4 + deep * wave * min(1, .25 + v2 * 1.3)
            z = top + (low - top) * v2 - sag * math.cos(a) * (1 - v)
            return V((math.sin(a) * r, y + math.cos(a) * r, z))
        self.s.sheet(at, nu, nv, thick, bones or self.cloth_bones, mat=mat, color=color if callable(color) else (lambda u, v: shade(color, 1.05 - .45 * v)))

    def painted(self, at, nu, nv, bones, color, mat, out):
        """A thin sheet whose pattern matters more than its shape, such as a wing or a mask. It joins the model
        after lighter(), so its picture stays whole. `out` is the way its front faces."""
        t, first = self.s.thin, len(self.s.thin["verts"])
        out = V(out)
        flip = (V(at(.6, .5)) - V(at(.4, .5))).cross(V(at(.5, .6)) - V(at(.5, .4))).dot(out) < 0
        for j in range(nv + 1):
            for i in range(nu + 1):
                u, v = i / nu, j / nv
                a = V(at(min(1, u + .01), v)) - V(at(max(0, u - .01), v))
                b = V(at(u, min(1, v + .01))) - V(at(u, max(0, v - .01)))
                n = a.cross(b) * (-1 if flip else 1)
                p = V(at(u, v))
                t["uv"][len(t["verts"])] = (p.x + .5, p.z)
                t["verts"].append(p)
                w = bones(p) if callable(bones) else bones
                t["weights"].append(w if isinstance(w, dict) else {w: 1.0})
                t["normals"].append(n.normalized() if n.length > 1e-12 else out.normalized())
                t["open"].append(1.0)
        for j in range(nv):
            for i in range(nu):
                a = first + j * (nu + 1) + i
                f = [a, a + 1, a + nu + 2, a + nu + 1]
                t["faces"].append(f[::-1] if flip else f)
                t["colors"].append(color((i + .5) / nu, (j + .5) / nv))
                spots = [((i + x) / nu, (j + y) / nv) for x, y in ((0, 0), (1, 0), (1, 1), (0, 1))]
                self.soft[len(t["faces"]) - 1] = [color(*q) for q in (spots[::-1] if flip else spots)]
                t["mats"].append(self.s._name(t["colors"][-1], mat))

    def shawl(self, low, color, wide=(.33, .25), tears=.35, top=.045, off=.018, seed=0, mat="Detail", deep=.012):
        """Cloth laid over the shoulders and the upper arms, open to the neck. `low` is how far it hangs."""
        c0 = self.j["chest"][1].z
        neck = self.j["neck"][0].y

        def at(u, v):
            a = TAU * u
            o = V((math.sin(a), math.cos(a), 0))
            v2 = v * (1 - tears * (.5 + noise.noise(V((o.x * 4 + seed, o.y * 4, seed))) + .6 * noise.noise(V((o.x * 13, o.y * 13 + seed, 3)))))
            k = min(1, v2 * 1.5) ** .8
            q = V((o.x * (.075 + (wide[0] - .075) * k), neck + o.y * (.07 + (wide[1] - .07) * k), c0 + top - (top + low) * v2 ** 1.25))
            p = self.shoulders.find_nearest(q)[0]
            wave = math.sin(a * 9 + 2 * noise.noise(V((a, v * 2, seed)))) * .6 + noise.noise(V((o.x * 5, o.y * 5, v * 4 + seed)))
            fall = q if (q - p).length < .10 else p + (q - p).normalized() * .10
            return p.lerp(fall, .55 * v2) + (V((o.x, o.y, .5)).normalized()) * (off + deep * wave * v2)
        self.s.sheet(at, 46, 14, .004, self.bones_at, color=color if callable(color) else (lambda u, v: shade(color, 1.05 - .35 * v)), mat=mat)

    def rope(self, z, r=.012, off=.004, color=CORD, tilt=0.0, turns=1, mat="Detail", drop=0.0):
        """A twisted cord around the trunk or the neck."""
        for k in range(turns):
            mid, ring = self.ring(z - k * r * 1.9, band=.02, collar=z > self.j["chest"][1].z)
            pts = []
            for i in range(49):
                a = 2 * math.pi * i / 48
                q = ring[i % 48] + off + r * .6
                pts.append(V((math.sin(a) * q, mid[1] + math.cos(a) * q, z - k * r * 1.9 + tilt * math.sin(a) - drop * max(0, math.cos(a)))))
            self.cord(pts, r, color, mat)

    def cord(self, pts, r, color=CORD, mat="Detail", bones=None, twist_=3):
        """Strands laid around each other along a path."""
        pts = [V(p) for p in pts]
        long = [0]
        for a, b in zip(pts, pts[1:]):
            long.append(long[-1] + (b - a).length)
        n = max(6, min(150, int(long[-1] / (r * 1.1))))
        way = []
        for i in range(n + 1):
            d = long[-1] * i / n
            k = max(0, min(len(pts) - 2, int(np.searchsorted(long, d)) - 1))
            t = (d - long[k]) / max(1e-6, long[k + 1] - long[k])
            way.append(pts[k].lerp(pts[k + 1], t))
        for q in range(twist_):
            out = []
            for i, p in enumerate(way):
                d = (way[min(n, i + 1)] - way[max(0, i - 1)]).normalized()
                a = d.cross(Z if abs(d.z) < .8 else X).normalized()
                t = 2 * math.pi * q / twist_ + i * .62
                out.append(p + (a * math.cos(t) + d.cross(a) * math.sin(t)) * r * .52)
            self.s.tube(out, r * .60, bones or self.bones_at, shade(color, self.s.rng.uniform(.85, 1.1)), mat=mat, seg=4)

    def root(self, pts, r, color=ROOT, bones=None, off=None, end=.25, gnarl=.35, mat="Detail", trunk=False):
        """A root or branch. With `off` it creeps over the skin."""
        way = []
        for a, b in zip(pts, pts[1:]):
            way += [V(a).lerp(V(b), k / 4) for k in range(4)]
        way.append(V(pts[-1]))
        rng, out, size = self.s.rng, [], []
        for i, p in enumerate(way):
            p = p + V((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))) * r * gnarl
            if off is not None:
                p = self.near(p, off, trunk)[0]
            out.append(p)
            size.append(r * (1 - (1 - end) * i / (len(way) - 1)) * rng.uniform(.82, 1.2))
        self.s.tube(out, size, bones or self.bones_at, shade(color, rng.uniform(.8, 1.2)), mat=mat, seg=6)
        return out

    def tuft(self, at, out, n=26, long=.10, color=MOSS, bones=None, droop=1.0, wide=.004, spread=.03):
        """Moss, rushes or hair that hangs from one place."""
        rng, at, out = self.s.rng, V(at), V(out).normalized()
        b = bones or self.bones_at(at)
        for _ in range(n):
            q = V((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1)))
            p = at + (q - out * q.dot(out)) * spread * .6
            d = (out * .5 + q * .28 - Z * droop).normalized()
            ln = long * rng.uniform(.45, 1.3)
            self.s.strand([p, p + (out * .35 + d * .4 + q * .06) * ln, p + (out * .28 + d * .95 + q * .12) * ln], wide * rng.uniform(.6, 1.4), b, shade(color, rng.uniform(.6, 1.35)), "Detail", out)

    def thatch(self, z, long, n, off=.03, flare=.25, color=RUSH, wide=.006, start=0.0, end=1.0, bones=None):
        """A tier of rushes tied side by side, like a straw rain cape."""
        mid, r = self.ring(z)
        rng = self.s.rng
        for i in range(n):
            u = start + (end - start) * (i + rng.random()) / n
            a, c = 2 * math.pi * u, (u * 48) % 48
            q = r[int(c) % 48] + off + rng.uniform(0, .016)
            o = V((math.sin(a), math.cos(a), 0))
            p = V((0, mid[1], z + rng.uniform(-.012, .012))) + o * q
            ln = long * rng.uniform(.72, 1.14)
            side = V((o.y, -o.x, 0)) * rng.gauss(0, .07)
            tip = p + o * (flare * ln * rng.uniform(.6, 1.25)) + side * ln - Z * ln
            self.s.strand([p, p.lerp(tip, .33) + o * .022, p.lerp(tip, .7) + o * .016, tip], wide * rng.uniform(.6, 1.5), bones or self.cloth_bones, shade(color, rng.uniform(.5, 1.3)), "Detail", o + Z * .25)

    def hair(self, color, n=60, long=.22, r=.022, low=.0, face=.35, lie=.6, bones=None, cap=True):
        """Wet locks of hair cards (kit.Sculptor.lock) from the back and top of the head."""
        rng = self.s.rng
        me = self.points
        # Close wet hair on the skull, so that no bald skin shows between the locks.
        hy, hz = self.eye.y, self.eye.z
        if cap:
            self.snug(lambda c: (c.w["head"] > .6) & ((me[:, 2] > hz + .068 - np.clip(hy - me[:, 1], 0, .09) * 1.15) & (np.abs(me[:, 0]) < .2)), .005, shade(paint(*color[:3], "hide"), .75), "Skin", .004)  # the hair material would shine like glass here
        ok = np.nonzero((self.w["head"] > .8) & ~self.eyes & (me[:, 2] > self.eye.z + .012 + low) | (self.w["head"] > .8) & (me[:, 1] < self.eye.y - .10) & (me[:, 2] > self.eye.z - .04))[0]
        # Hair that lies flat on the skull and runs from the parting outward and down.
        flat_ = [i for i in range(len(me)) if self.w["head"][i] > .6 and me[i, 2] > hz + .072 - np.clip(hy - me[i, 1], 0, .09) * 1.15]
        for i in rng.sample(flat_, min(300, len(flat_)) if cap else 0):
            p, way = V(me[i]), []
            for k in range(5):
                q, n_ = self.near(p, .0075 + .004 * math.sin(k * .8))
                way.append(q)
                go = V((1.0 if q.x > 0 else -1.0, -.55, -.75))
                go = (go - n_ * go.dot(n_)).normalized()
                p = q + go * min(long, .30) * .11 * rng.uniform(.8, 1.2)
            o = (way[0] - V((0, hy - .09, hz))).normalized()
            at = len(self.s.thin["verts"])
            self.s.card(way, .034, bones or "head", shade(color, rng.uniform(.75, 1.12)), "Hairy", o, rng.randrange(3), root=.75, away=o)
            # Lit as one round head, or every card flashes on its own.
            for v in range(at, len(self.s.thin["verts"])):
                self.s.thin["normals"][v] = (self.s.thin["verts"][v] - V((0, hy - .09, hz))).normalized()
        for i in rng.sample(list(ok), min(n, len(ok))):
            p = V(me[i])
            mid = V((0, self.eye.y - .09, self.eye.z + .01))
            o = (p - mid).normalized()
            if o.y > face - .2 and p.z < self.eye.z + .062:
                continue
            ln = long * rng.uniform(.6, 1.25)
            flat = V((o.x, o.y, 0)).normalized() if V((o.x, o.y, 0)).length > .01 else -Y
            if o.y > -.1:  # from the brow it falls to the sides, not over the face
                flat = (X * (1 if p.x > 0 else -1) * 1.7 - Y * .9).normalized() * 1.5
            m = p + o * .012 + flat * (.05 + .10 * (p.z - self.eye.z)) - Z * ln * .25
            tip = m + flat * .015 - Z * ln * lie * 1.2 - Y * .02
            path = [p.lerp(m, k / 6).lerp(m.lerp(tip, k / 6), k / 6) for k in range(7)]
            if any(abs(q.x) < .066 and q.y > hy - .035 and hz - .13 < q.z < hz + .05 for q in path):
                continue  # it would hang over the face
            self.s.lock(p - o * .006, m, tip, r * rng.uniform(.85, 1.3), .55, bones or "head", shade(color, rng.uniform(.75, 1.15)), "Hairy")

    def bark(self, a, b, r0, r1, bones, color, n=9, wide=.8, lift=.0, mat="Detail"):
        """Long plates of bark or horn around a limb from `a` to `b`, overlapping like a cuirass."""
        a, b = V(a), V(b)
        d = (b - a).normalized()
        sd = d.cross(Y if abs(d.y) < .8 else X).normalized()
        fr = d.cross(sd)
        rng = self.s.rng
        for i in range(n):
            t = TAU * i / n + rng.uniform(-.1, .1)
            up, dn = rng.uniform(-.10, .06), rng.uniform(.94, 1.14)
            tw, out = rng.uniform(-.2, .2), rng.uniform(0, .012)

            def at(u, v, t=t, up=up, dn=dn, tw=tw, out=out):
                g = t + (u - .5) * TAU / n * 1.7 * (1 - .75 * abs(2 * v - 1) ** 3 * wide) + tw * v
                q = r0 + (r1 - r0) * v + out + .012 * math.sin(v * math.pi) + lift * v
                return a + (b - a) * (up + (dn - up) * v) + (sd * math.cos(g) + fr * math.sin(g)) * q
            self.s.sheet(at, 5, 9, .009, bones, shade(color, rng.uniform(.65, 1.3)), mat)

    def briar(self, pts, r=.008, off=.012, color=ROOT, thorn=.026, bones=None):
        """A bramble that creeps over the body, with thorns."""
        way = self.root(pts, r, color, bones, off=off, end=.7, gnarl=.5, trunk=True)
        for i, q in enumerate(way[1:-1]):
            _, n = self.near(q)
            d = (n + V((self.s.rng.gauss(0, .5), self.s.rng.gauss(0, .5), self.s.rng.gauss(0, .5)))).normalized()
            self.s.spike(q, q + d * thorn, r * .75, bones or self.bones_at(q), shade(color, 1.5), seg=4, flat=1)

    def pole(self, low, high, r=.018, color=BOG_OAK, gnarl=.10):
        """A shaft that stands in the right hand."""
        w = self.j["weapon"][0]
        a, b = V((w.x + .02, w.y + .01, low)), V((w.x + .02, w.y + .01, high))
        self.root([a, w.lerp(a, .5), w, w.lerp(b, .5), b], r, color, "weapon", end=.9, gnarl=gnarl)
        return a, b

    # -------------------------------------------------------------- finishing
    def finish(self, glow=(.55, 1.0, .75), dirt=None, wrinkle=1.0, extra=None, budget=80000):
        """Join it all into one mesh, dry out the skin and rub peat into it. `budget` is how many triangles
        the solid shapes may keep (hair and moss come on top). HEAVY=1 keeps everything, for close-up pictures."""
        mats = {"Skin": material("Skin", rough=.55), "Detail": material("Detail"), "Weapon": material("Weapon", rough=.4, metal=.5), "Main": material("Main"),
            "Eyes": material("Eyes", glow, glow=glow, paint=False), **(extra or {})}
        s = self.s
        s.mats = [s._name(c_, m) for c_, m in zip(s.colors, s.mats)]
        mats |= {k: material(k) for k in kit.KINDS if k in s.mats or k in s.thin["mats"]}
        many = {m for m in s.mats} | set(s.thin["mats"])
        done = []

        def lighter(ob):
            """Before the hair goes on: carve the skin's wrinkles, then drop every triangle that is hardly seen."""
            done.append(1)
            me = ob.data
            skin = {i for i, m in enumerate(me.materials) if m.name == "Skin"}
            hit = sorted({v for p in me.polygons if p.material_index in skin for v in p.vertices})
            normal = {i: me.vertices[i].normal.copy() for i in hit}
            for i in hit:
                v = me.vertices[i]
                p = v.co
                face = min(1, max(0, (p.z - self.eye.z + .16) / .08))
                a = 1 - abs(noise.noise(V((p.x * 34, p.y * 34, p.z * 17)))) * 2.4
                b = 1 - abs(noise.noise(V((p.x * 80, p.y * 80, p.z * 46 + 9)))) * 2.4
                v.co = p + normal[i] * wrinkle * (a * .0024 * (1 - .45 * face) + b * .0011)
            me.update()
            many = sum(len(p.vertices) - 2 for p in me.polygons)
            if os.environ.get("HEAVY") or many <= budget:
                return
            import bpy
            mod = ob.modifiers.new("Lighter", "DECIMATE")
            mod.ratio = budget / many
            bpy.context.view_layer.objects.active = ob
            bpy.ops.object.modifier_move_to_index(modifier="Lighter", index=0)
            bpy.ops.object.modifier_apply(modifier="Lighter")
            ob.data.shade_smooth()
            ob.data.set_sharp_from_angle(angle=math.radians(52))
        put_on = s._add_thin

        def thin(ob, arm, materials):
            lighter(ob)
            old = len(ob.data.loops)
            put_on(ob, arm, materials)
            # A painted sheet blends from corner to corner, so that its pattern has no steps.
            first = np.cumsum([0] + [len(f) for f in s.thin["faces"]]) + old
            tint = ob.data.color_attributes["Color"].data
            for face, colors in self.soft.items():
                for k, c in enumerate(colors):
                    tint[int(first[face]) + k].color_srgb = (*c[:3], 1.0)
        s._add_thin = thin
        ob = s.build(self.name + "_mesh", self.arm, {k: v for k, v in mats.items() if k in many}, smooth_angle=32.0)
        if not done:
            lighter(ob)
        me = ob.data
        tint = me.color_attributes["Color"].data
        co = np.empty(len(me.vertices) * 3)
        me.vertices.foreach_get("co", co)
        co = co.reshape(-1, 3)
        at = np.empty(len(me.loops), dtype=np.int64)
        me.loops.foreach_get("vertex_index", at)
        rgb = np.empty(len(me.loops) * 4)
        tint.foreach_get("color", rgb)
        rgb = rgb.reshape(-1, 4)
        spots = np.array([noise.fractal(V(p) * 6.0, 1.0, 2.0, 4) for p in co])
        k = np.clip(1 + .42 * spots, .45, 1.6)
        low = np.clip(1 - (co[:, 2] + .12 * spots) / (dirt or .55), 0, 1) ** .8
        peat = np.array((.018, .012, .008))
        rgb[:, :3] = rgb[:, :3] * k[at][:, None] * (1 - .85 * low[at])[:, None] + peat * low[at][:, None] * .85
        tint.foreach_set("color", rgb.ravel())
        me.update()
        print(self.name, "triangles", sum(len(p.vertices) - 2 for p in me.polygons), "points", len(me.vertices))
        return ob

    def save(self):
        folder = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models", "wispmire")
        os.makedirs(folder, exist_ok=True)
        path = os.path.abspath(os.path.join(folder, self.name + ".glb"))
        export(path)
        print("wrote", path, os.path.getsize(path) // 1024, "KB")


# ------------------------------------------------------------------ what peat does to a body
def dried(c, ribs=.010, belly=.035, limbs=.12, face=.010, sockets=.010):
    """Skin shrunk onto the bones: ribs, a hollow belly, thin limbs, sunken eyes and cheeks."""
    p = c.points.copy()
    j = c.j
    lo, hi = j["spine"][0].z, j["neck"][0].z
    trunk = np.clip(c.w["chest"] + c.w["spine"] + c.w["hips"], 0, 1) * (c.arms < .3)
    a = np.arctan2(p[:, 0], p[:, 1])
    z = p[:, 2]
    out = np.stack((np.sin(a), np.cos(a), a * 0), 1)
    ch = np.clip((z - (lo + .10)) / .06, 0, 1) * np.clip((hi - .05 - z) / .08, 0, 1)
    wave = np.sin((z + .055 * np.abs(a)) * 2 * math.pi / .040)
    p -= out * (ribs * ch * (.5 - .5 * wave) * np.clip(np.abs(a) * 1.8 - .1, 0, 1) * np.clip(2.9 - np.abs(a), 0, 1) * trunk)[:, None]
    hollow = np.exp(-((z - (lo + .035)) / .085) ** 2) * np.clip(np.cos(a), 0, 1) ** .6
    p[:, 1] -= belly * hollow * trunk
    for b, e in (("upper_", "fore_"), ("fore_", "hand_"), ("thigh_", "shin_"), ("shin_", "foot_")):
        for n in "rl":
            h, t = np.array(j[b + n][0]), np.array(j[e + n][0])
            d = (t - h) / np.linalg.norm(t - h)
            k = np.clip((p - h) @ d / np.linalg.norm(t - h), 0, 1)
            axis = h + np.outer(k * np.linalg.norm(t - h), d)
            p -= (p - axis) * (limbs * np.sin(k * math.pi) * c.w.get(b + n, 0))[:, None]
    e = np.array(c.eye)
    for sx in (1, -1):
        m = e * (sx, 1, 1)
        d = np.linalg.norm((p - m) * (1, .6, 1.25), axis=1)
        p[:, 1] -= sockets * np.exp(-(d / .017) ** 2) * ~c.eyes
        cheek = m + (.012 * sx, 0, -.052)
        d = np.linalg.norm((p - cheek) * (1, .5, .8), axis=1)
        p[:, 0] -= sx * face * np.exp(-(d / .021) ** 2) * (c.w["head"] > .5)
        temple = m + (.034 * sx, -.03, .022)
        d = np.linalg.norm((p - temple) * (1, .7, .9), axis=1)
        p[:, 0] -= sx * face * .7 * np.exp(-(d / .022) ** 2) * (c.w["head"] > .5)
    return p
