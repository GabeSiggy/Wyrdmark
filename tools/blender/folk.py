"""Enemies and townsfolk of the semi-realistic look, each dressed straight on a real human body.

    python tools/blender/folk.py [who]        (nobody named: all of them, side by side)

Everything here is drawn in final measures, on the outline of the body itself (Outline), so clothes sit
right on any build. The bodies come from anatomy.py.

What each design is meant to feel like, and what to keep: art/design-notes/saltgrave.md
"""
import math
import os
import subprocess
import sys

import numpy as np

# Who: which body, how tall, and which hands are open.
WHO = {"drowned_huscarl": ("drowned_guard", 1.98, ""), "huscarl_shieldbearer": ("drowned_guard", 2.04, ""), "ebbwalker_harpooner": ("drowned_raider", 1.88, "l"),
    "ebbwalker_tidecaller": ("drowned_raider", 1.92, "l"), "barrow_wight": ("barrow_wight", 2.22, "l"), "trader": ("trader", 1.72, "lr")}
NAME = next((a for a in sys.argv[1:] if a in WHO), None)
if NAME is None:
    sys.exit(max(run.wait() for run in [subprocess.Popen([sys.executable, __file__, c]) for c in WHO]))

import anatomy  # noqa: E402
import kit  # noqa: E402
kit.FINE = True
kit.LIGHT, kit.COAT = .30, .55  # V45
import figure  # noqa: E402
import flesh  # noqa: E402
import folk_moves  # noqa: E402
from figure import SIDES, TAU, V, WHITE, X, Y, Z, paint, part, plus, shade  # noqa: E402
from kit import Mover, export, material, mix, skeleton  # noqa: E402

FACES = 72  # directions in which an outline is measured


def ease(a, b, t):
    t = min(1, max(0, (t - a) / (b - a)))
    return t * t * (3 - 2 * t)


class Outline:
    """The outline of a piece of the body as tight cloth would show it, by place along it and angle.
    Angle 0 is the front and 90 the character's right."""

    def __init__(self, points, start, end, rows=40, thick=.03, soft=1):
        self.a, self.b, self.rows = np.array(start), np.array(end), rows
        self.long = np.linalg.norm(self.b - self.a)
        self.axis = (self.b - self.a) / self.long
        ahead = np.array((0, 0, 1.0) if abs(self.axis[1]) > .8 else (0, 1.0, 0))
        front = ahead - self.axis * (self.axis @ ahead)
        self.front = front / np.linalg.norm(front)
        side = np.cross(self.axis, self.front)
        self.side = side if side[0] > 0 else -side
        q = points - self.a
        t, f, s = q @ self.axis / self.long, q @ self.front, q @ self.side
        turn = np.arange(FACES) * 2 * math.pi / FACES
        out = np.full((rows, FACES), np.nan)
        for i in range(rows):
            near = abs(t - i / (rows - 1)) * self.long < thick
            if near.sum() < 6:
                continue
            far = (np.outer(np.cos(turn), f[near]) + np.outer(np.sin(turn), s[near])).max(1)  # how far it reaches each way
            c = np.cos(turn[:, None] - turn[None, :])
            out[i] = np.where(c > .05, far[None, :] / np.maximum(c, .05), 9).min(1)
        self.r = flesh._soft(flesh._fill(out), soft, True)

    def at(self, a, t, off=0.0):
        row, col = min(self.rows - 1.001, max(0, t * (self.rows - 1))), (a / 360 * FACES) % FACES
        i, k = int(row), int(col)
        u, v, n = row - i, col - k, (k + 1) % FACES
        r = (self.r[i, k] * (1 - v) + self.r[i, n] * v) * (1 - u) + (self.r[i + 1, k] * (1 - v) + self.r[i + 1, n] * v) * u + off
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        return V(self.a + self.axis * self.long * t + (self.front * c + self.side * s) * r)


figure.empty_scene()
BODY, TALL, OPEN_HANDS = WHO[NAME]
bones = figure.body_bones()
figure.hand_bones(bones, *OPEN_HANDS)
arm = skeleton("Folk", figure.reshape(bones, {"sit": (0, 0, 0)}, anatomy.Body(BODY, TALL)))
points, pull = flesh.fitted(OPEN_HANDS)
main = [max(w, key=w.get) for w in pull]
J = {k: v[1] for k, v in figure._reshape.items()}


def those(*names):
    return points[[m in names for m in main]]


FLOOR = .02
TOP = J["neck"].z + .03
trunk_ = Outline(those("hips", "spine", "chest", "thigh_r", "thigh_l", "shin_r", "shin_l"), (0, J["spine"].y * .4, .30), (0, J["spine"].y * .4, TOP), 60, .035, 2)
LIMB = {}
for n_ in "rl":
    for limb, nxt, more in (("upper_", "fore_", ()), ("fore_", "hand_", ()), ("thigh_", "shin_", ()), ("shin_", "foot_", ())):
        LIMB[limb + n_] = Outline(those(limb + n_), J[limb + n_], J[nxt + n_], 24, .025)
CROWN = points[:, 2].max()
skull = Outline(those("head"), (0, J["head"].y + .035, J["head"].z), (0, J["head"].y + .035, CROWN), 30, .012)
BELT = J["spine"].z - .01


def trunk(a, z, off=0.0):
    return trunk_.at(a, (z - .30) / (TOP - .30), off)


def trunk_w(p):
    if p.z > J["hips"].z:
        w = figure.blend(p.z, [(J["hips"].z + .03, "hips"), (J["spine"].z + .05, "spine"), (J["chest"].z - .03, "spine"), (J["chest"].z + .10, "chest"), (9, "chest")])
        k = .45 * ease(.12, .20, abs(p.x)) * ease(J["upper_r"].z - .13, J["upper_r"].z, p.z)
        return {**{b: v * (1 - k) for b, v in w.items()}, ("upper_r" if p.x > 0 else "upper_l"): k} if k else w
    k, f, n = min(1, (J["hips"].z - p.z) / .28), min(1, abs(p.x) / .17) * .82, "r" if p.x > 0 else "l"
    low = ease(J["shin_r"].z + .14, J["shin_r"].z - .16, p.z) * .8
    return {"hips": 1 - k, "thigh_" + n: k * f * (1 - low), "shin_" + n: k * f * low, "robe_f" if p.y > 0 else "robe_b": k * (1 - f)}


def limb_w(limb, n):
    up = {"upper_": "chest", "fore_": "upper_" + n, "thigh_": "hips", "shin_": "thigh_" + n}[limb]
    o = LIMB[limb + n]

    def w(p):
        t = (np.array(p) - o.a) @ o.axis
        k = .5 * (1 - ease(-.05, .06, t)) if limb != "upper_" else .6 * (1 - ease(-.04, .07, t))
        down = {"upper_": "fore_", "thigh_": "shin_"}.get(limb)
        e = .5 * ease(o.long - .06, o.long + .05, t) if down else 0
        return {up: k, limb + n: 1 - k - e, **({down + n: e} if e else {})}
    return w


def folds(a, z, z0, deep, n=11, seed=0.0):
    """Folds that open from a belt at z0 toward the hem."""
    t = math.radians(a)
    wander = t + .16 * math.sin(2 * t + seed) + .10 * math.sin(5 * t + seed * 2.3) + .05 * math.sin(z * 6 + seed)
    low = ease(z0, z0 - .65, z)
    return deep * (.15 + .85 * low) * ((.5 + .5 * math.cos(wander * n + seed)) ** 1.6 - .35) + deep * .25 * low * math.cos(wander * 19 + seed)


def torn(a, seed, deep):
    t = math.radians(a)
    return deep * (.45 * (.5 + .5 * math.sin(3 * t + seed)) + .35 * abs(math.sin(5.5 * t + seed * 2)) + .20 * abs(math.sin(13 * t + seed * 3)))


def garment(s, top, low, off, color, mat="Detail", thick=.008, deep=.03, flare=.0, rags=0.0, seed=0.0, cols=40, rows=16, slack=.008, a0=0.0, a1=360.0):
    """Cloth around the trunk from height `top` to `low`. It is drawn in at the belt and opens below it."""
    def at(u, v):
        a = a0 + (a1 - a0) * u + 180
        end = low + (torn(a, seed + 1, rags) if rags else 0)
        z = top + (end - top) * v
        t = math.radians(a)
        o = off + flare * ease(BELT, low, z) ** 1.1
        if z > BELT:
            o += slack * ease(BELT, BELT + .10, z) * (1 + .8 * math.sin(t * 5 + z * 24 * math.copysign(1, math.sin(t)) + seed)) * (1 - ease(TOP - .16, TOP - .04, z))
        return trunk(a, z, o + (folds(a, z, BELT, deep, seed=seed) if z < BELT + .02 else 0))
    s.sheet(at, cols, rows, thick, trunk_w, color=(lambda u, v: shade(color, 1 - .45 * ease(.75, 1, v))) if rags else color, mat=mat)
    return at


def cover(s, limb, t0, t1, off, color, mat="Detail", thick=.006, puff=0.0, creases=.004, cols=10, rows=8, end=0.0, sides="rl"):
    """Cloth, mail or leather around a limb."""
    for n in sides:
        o = LIMB[limb + n]

        def at(u, v, o=o):
            t = t0 + (t1 - t0) * v
            a = 360 * u
            return o.at(a, t, off + puff * math.sin(math.pi * min(1, max(0, v))) + end * v * v + creases * math.sin(v * 17 + 2.5 * math.sin(math.radians(a) * 2 + v * 3)))
        s.sheet(at, cols, rows, thick, limb_w(limb, n), color=color, mat=mat)


def band(s, z, high, off, color, mat="Detail", thick=.007, bones_=None):
    s.sheet(lambda u, v: trunk(360 * u + 180, z + high * (.5 - v), off), 28, 2, thick, bones_ or trunk_w, color=color, mat=mat)


def buckle(s, z, off, color, r=.030):
    y = trunk(0, z, off)
    for a, b in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1)), ((0, 0), (1.2, 0))):
        s.tube([y + V((a[0] * r, 0, a[1] * r * .8)), y + V((b[0] * r, 0, b[1] * r * .8))], .0048, "spine", color=color, seg=6)


def skin(s, color, keep=lambda w, p: True, drowned=0.0):
    """The body's own skin. `drowned` (0 to 1) turns it the blue and purple of someone long under water: blood
    sunk into the hands, feet and lower belly, and dark veins that show through."""
    from mathutils import noise
    eye = V(figure.human.spot["r-eye"]) - V(figure.human.joint["head"]) + J["head"]

    def tint(p):
        p = V(p)
        c = shade(color, 1 + .16 * noise.noise(p * 14) + .10 * noise.noise(p * 45))
        if drowned:
            blotch = ease(-.05, .45, noise.noise(p * 6 + V((3, 1, 7))))
            wrist = min((p - J["hand_r"]).length, (p - J["hand_l"]).length)
            sunk = max(ease(.34, .02, p.z), ease(.24, .10, wrist), .55 * ease(BELT + .02, BELT - .12, p.z))
            c = mix(c, (.40, .27, .47), drowned * min(1, .55 * blotch + .75 * sunk))
            vein = max(1 - abs(noise.noise(p * 8.5 + V((0, 0, 2)))) * 13, .75 - abs(noise.noise(p * 17 + V((5, 0, 0)))) * 14, 0)
            c = mix(c, (.15, .09, .25), drowned * .62 * vein)
            c = mix(c, (.80, .84, .80), drowned * .30 * ease(.25, .6, noise.noise(p * 10 - V((4, 4, 0)))))  # waxy white
        if p.z > J["head"].z - .01 and abs(p.x) < .12:
            q = V((abs(p.x), p.y, p.z)) - eye
            c = mix(c, HOLLOW, .75 * math.exp(-(q.x / .020) ** 2 - (q.z / .013) ** 2) * (q.y > -.03))
            if drowned:
                c = mix(c, (.16, .08, .22), .8 * drowned * math.exp(-(p.x / .026) ** 2 - ((p.z - eye.z + .066) / .008) ** 2) * (q.y > -.02))
        return c
    s.dyes["Drowned" if drowned else "Skin"] = tint
    flesh.wear(s, keep, "Drowned" if drowned else "Skin", tint, open_hands=OPEN_HANDS)
    return eye


def on_face(x, z, off=0.0):
    """The front of the face at x and height z."""
    near = those("head", "neck")
    q = near[(abs(near[:, 0] - x) < .012) & (abs(near[:, 2] - z) < .012)]
    y = q[:, 1].max() if len(q) else J["head"].y + .08
    return V((x, y + off, z))


def real_eyes(s, iris):
    e = {sx: V(figure.human.spot[k]) - V(figure.human.joint["head"]) + J["head"] for sx, k in ((1, "r-eye"), (-1, "l-eye"))}

    def tint(p):
        c = e[1 if p[0] > 0 else -1]
        r = math.hypot(p[0] - c.x, p[2] - c.z)
        return (.02, .02, .02) if r < .0030 else iris if r < .0068 else (.80, .78, .74)
    flesh.wear(s, lambda w, p: True, "Eyes", tint, open_hands=OPEN_HANDS, eyes=True)


def shoes(s, color, top=.62):
    for n in "rl":
        q = those("foot_" + n)
        o = Outline(q, (q[:, 0].mean(), q[:, 1].min(), .045), (q[:, 0].mean(), q[:, 1].max(), .035), 20, .022)

        def shoe(u, v, o=o):
            round_ = min(1, (1 - (1 - min(1, v / .14)) ** 2) ** .5, (1 - (1 - min(1, (1 - v) / .16)) ** 2) ** .5)
            p = o.at(360 * u, -.02 + 1.05 * v, .007 + .0015 * math.sin(v * 40))
            m = V(o.a) + V(o.axis) * o.long * (-.02 + 1.05 * v)
            p = m + (p - m) * max(.03, round_)
            return V((p.x, p.y, max(p.z, .004)))
        s.sheet(shoe, 12, 14, .006, "foot_" + n, color=color)
    cover(s, "shin_", top, 1.0, .010, color, mat="Leather", cols=9, rows=6)
    for n in "rl":
        o = LIMB["shin_" + n]
        for t in (top + .04, (top + 1) / 2 + .02, .97):
            s.tube([o.at(a, t, .017) for a in range(0, 361, 24)], .0045, "shin_" + n, color=shade(color, .6), seg=5, caps=False)


def wound(s, color, t0, t1, turns=7):
    """Strips of cloth wound around the shins."""
    for n in "rl":
        o = LIMB["shin_" + n]
        s.tube([o.at(360 * turns * k / 110, t0 + (t1 - t0) * k / 110, .012 + .003 * math.sin(k)) for k in range(111)], .0135, limb_w("shin_", n), color=color, seg=6, flat=.45)


def held_by(p, bones_):
    w = bones_(V(p)) if callable(bones_) else bones_
    return w if isinstance(w, str) else max(w, key=w.get)


def kelp(s, at, long, bones_, green, wide=.011, out=None):
    """A blade of seaweed: broad, ruffled at the edges, with a thick rib, hanging the way it falls in the stance."""
    at, bone = V(at), held_by(at, bones_)
    down = DOWN[bone].normalized()
    if out is None:
        out = at - V((0, J["spine"].y, at.z)) if bone in TRUNK_BONES else at - V(J.get(bone, at - Y))
    out = V(out) - down * V(out).dot(down)
    out = out.normalized() if out.length > 1e-4 else down.orthogonal().normalized()
    side, w, q = down.cross(out).normalized(), wide * s.rng.uniform(1.5, 2.3), s.rng.uniform(0, 9)
    lean = s.rng.uniform(-.10, .10)

    def blade(u, v):
        x = 2 * u - 1
        half = w * (.35 + .65 * ease(0, .25, v)) * (1 - ease(.70, 1.0, v) * .93)
        ruffle = .30 * w * abs(x) ** 2 * math.sin(v * long * 95 + q + 2 * u)
        return at + down * (long * v) + side * (x * half + lean * long * v * v + .010 * math.sin(v * 7 + q)) + out * (.006 + .012 * math.sin(math.pi * v) + ruffle + .006 * math.sin(v * 11 + q))
    tone = s.rng.uniform(.7, 1.35)
    s.sheet(blade, 4, max(7, int(long * 30)), .0022, bones_, color=lambda u, v: shade(green, tone * (1.25 - .5 * v)), mat="Weed")
    s.tube([blade(.5, v / 6) + out * .002 for v in range(7)], [w * .16 * (1.1 - k / 7) for k in range(7)], bones_, color=shade(green, tone * .7), mat="Weed", seg=5)


TRUNK_BONES = ("hips", "spine", "chest", "robe_f", "robe_b", "head", "thigh_r", "thigh_l")


def barnacles(s, at, out, r, bones_, n=5):
    """A crust of shells: a few big ones, many small ones crowding round them, and dark mussels between."""
    at, out = V(at), V(out).normalized()
    a = out.cross(Z if abs(out.z) < .9 else X).normalized()
    b = out.cross(a)
    many = n * 4
    for i in range(many):
        t, far = 2.4 * i + s.rng.uniform(-.3, .3), i / many
        q = r * (1.15 - .85 * far) * s.rng.uniform(.75, 1.2)
        c = at + (a * math.cos(t) + b * math.sin(t)) * (r * .92 * i ** .5) - out * (.35 * r * far * far * n * .3)
        lean = (out + (a * math.cos(t) + b * math.sin(t)) * .35 * far + a * s.rng.uniform(-.15, .15)).normalized()
        if i % 7 == 5:
            d = (a * math.cos(t * 3) + b * math.sin(t * 3))
            s.ball(c + lean * q * .4, q * 1.0, bones_, (.10, .11, .17), mat="Bone", seg=8, rows=5, squash=(.5, .72, 1.5), axis=(d + lean * .8).normalized())
            continue
        shell = shade(SHELL, s.rng.uniform(.72, 1.12))
        s.loft([{"at": c + lean * (h * q), "rx": k * q, "ry": k * q, "up": a, "bones": bones_, "color": col} for h, k, col in
            ((-.5, 1.15, shade(shell, .7)), (.3, .92, shell), (.95, .58, shade(shell, 1.1)), (.88, .42, (.10, .10, .12)), (.45, .25, (.05, .05, .06)))], seg=6, color=shell, mat="Bone")


SHELL = (.60, .57, .50)
CORALS = [(.62, .22, .17), (.74, .66, .52), (.66, .40, .14), (.44, .20, .36)]


def coral(s, at, out, size, bones_, hue, forks=3):
    """A branching coral that has taken root in `at` and grows along `out`."""
    out = V(out).normalized()

    def grow(p, d, long, r, left):
        side = d.orthogonal().normalized()
        bend = (side * s.rng.uniform(-1, 1) + d.cross(side) * s.rng.uniform(-1, 1)) * .22
        mid, end = p + (d + bend * .5).normalized() * long * .5, p + (d + bend).normalized() * long
        s.tube([p, mid, end], [r, r * .84, r * .72], bones_, color=shade(hue, 1.18 - .16 * left), mat="Bone", seg=6)
        if not left:
            s.ball(end, r * .85, bones_, shade(hue, 1.45), mat="Bone", seg=6, rows=4)
            return
        spin = s.rng.uniform(0, TAU)
        for k in range(2 + (left == forks)):
            t = spin + TAU * k / (2 + (left == forks))
            grow(end, (d + bend * .5 + (side * math.cos(t) + d.cross(side) * math.sin(t)) * .62).normalized(), long * s.rng.uniform(.66, .86), r * .70, left - 1)
    grow(V(at) - out * size * .05, out, size * .34, size * .085, forks)


def sponges(s, at, out, size, bones_, hue, n=6):
    """A clump of open tubes."""
    out = V(out).normalized()
    a = out.orthogonal().normalized()
    for i in range(n):
        t = 2.4 * i
        o = (a * math.cos(t) + out.cross(a) * math.sin(t))
        c, r, h = V(at) + o * size * .22 * i ** .5, size * .13 * s.rng.uniform(.8, 1.2), size * s.rng.uniform(.4, .9)
        d = (out + o * .35).normalized()
        s.loft([{"at": c + d * h * k, "rx": r * w, "ry": r * w, "up": a, "bones": bones_, "color": shade(hue, q)} for k, w, q in ((-.1, .8, .7), (.5, .95, .9), (1, 1.15, 1.2), (.97, .85, .8), (.6, .6, .25))], seg=8, color=hue, mat="Bone")


def hair_from(s, spots, color, w="head"):
    for p, d, r, bend in spots:
        s.spike(p, V(p) + V(d), r * 1.4, w, shade(color, s.rng.uniform(.75, 1.15)), mat="Hair", seg=5, flat=.5, bend=bend)


SHOULDER = J["upper_r"].z
STAND = {
    # Weight on the back leg, shield low, the axe hanging heavy.
    "drowned_huscarl": {"move": (.025, 0, -.040), "hips": (2, 3, -14), "spine": (-7, -3, 4), "chest": (-9, -3, 6), "neck": (-4, 0, 4), "head": (-4, 5, 4), "reach_r": (.42, .13, SHOULDER - .60), "point": (.18, .80, -.55), "reach_l": (-.34, .27, SHOULDER - .38), "point_l": (.35, .80, .30),
        "foot_l": (.17, 0, 0, -.03), "foot_r": (-.13, 0, 0, .06)},
    # Shield planted in front, spear upright, chin down behind the rim.
    "huscarl_shieldbearer": {"move": (0, -.02, -.075), "hips": (-3, 0, -20), "spine": (-6, 0, 5), "chest": (-6, 0, 6), "neck": (2, 0, 5), "head": (2, 0, 4), "reach_r": (.42, .16, SHOULDER - .33), "point": (.10, .16, .98), "reach_l": (-.22, .40, SHOULDER - .42), "point_l": (.75, .62, .10),
        "foot_l": (.24, 0, 0, -.05), "foot_r": (-.20, 0, 0, .08)},
    # Bent over his staff, the free hand calling the water up.
    "ebbwalker_tidecaller": {"move": (.03, 0, -.05), "hips": (-5, 3, 10), "spine": (-10, -2, -2), "chest": (-10, -3, -3), "neck": (4, 0, -2), "head": (10, -5, -3), "reach_r": (.42, .32, SHOULDER - .30), "point": (.34, .20, .92), "reach_l": (-.40, .34, SHOULDER - .30), "point_l": (-.20, .70, .50),
        "foot_l": (.12, 0, 0, -.02), "foot_r": (-.08, 0, 0, .04)},
    # A king who never left: bent low over his next kill, head thrust forward, claw out, the sword dragging.
    "barrow_wight": {"move": (0, .02, -.13), "hips": (-12, 3, -22), "spine": (-17, -2, 5), "chest": (-19, -4, 9), "neck": (12, 0, 7), "head": (30, 9, 6), "reach_r": (.52, .02, SHOULDER - .52), "point": (.42, .38, -.72), "reach_l": (-.36, .52, SHOULDER - .16), "point_l": (.15, .85, .42),
        "claw_l": (-22, 0, 0), "cape_1": (36, 0, 0), "cape_2": (6, 0, 0), "foot_l": (.30, 0, 0, -.06), "foot_r": (-.24, .03, -18, .08)},
    "ebbwalker_harpooner": {"move": (-.02, 0, -.055), "hips": (-4, -4, -26), "spine": (-9, 3, 6), "chest": (-8, 3, 8), "neck": (4, 0, 7), "head": (8, 3, 7), "reach_r": (.36, .22, SHOULDER - .30), "point": (.10, .42, .90), "reach_l": (-.44, .14, SHOULDER - .52), "point_l": (-.15, .80, -.45),
        "foot_l": (.20, 0, 0, -.04), "foot_r": (-.16, 0, 0, .06)},
    "trader": {"move": (.045, 0, -.012), "hips": (0, 5, 8), "spine": (0, -5, -3), "chest": (2, -3, -4), "neck": (0, 3, 0), "head": (-3, 5, -8), "reach_r": (.30, .06, SHOULDER - .47), "point": (-.60, .35, -.55), "reach_l": (-.16, .33, SHOULDER - .36), "point_l": (.45, .85, .15),
        "foot_l": (.07, 0, 0, -.02), "foot_r": (-.02, 0, 0, .015)},
}[NAME]


def downs():
    """For every bone, which way is down on the resting body once the character takes its stance. Seaweed on a
    raised arm is drawn along this, so that it hangs."""
    m, pose = Mover(arm), STAND
    hips, turns = V(pose["move"]), {k: kit.turn(v) for k, v in pose.items() if k in arm.data.bones and not k.startswith("foot_")}
    for n in "lr":
        m._leg(n, pose["foot_" + n], hips, turns)
    m._arms(pose, hips, turns)
    return {b.name: m._placed(b.name, hips, turns)[1].inverted() @ -Z for b in arm.data.bones}


DOWN = downs()


G = figure._reshape["weapon"][1]
RUST = paint(.42, .34, .28, "iron")
DARK_IRON = paint(.40, .42, .44, "iron")
STEEL = paint(.72, .76, .78, "iron")
VERDIGRIS = paint(.36, .62, .52, "verdigris")  # bronze that has lain in the sea
KELP = paint(.13, .20, .08, "leather")
HOLLOW = (.10, .12, .13)


def helm(s):
    """A bell worn as a helmet: a wide lip over the brow, a waist, a shoulder and the loop it once hung from.
    One side is cracked, the way bells break."""
    brow = eye_.z + .030
    mid = V((0, J["head"].y + .030, 0))
    girth = skull.at(90, .55, 0).x + .012
    high = CROWN + .115 - brow
    # How wide and how high the bell is, from its lip to its crown.
    shape = [(1.98, 0), (1.88, .03), (1.46, .12), (1.17, .26), (1.03, .46), (.97, .68), (.86, .86), (.60, .97), (.02, 1.0)]

    def at(a, k, off=0.0):
        k = max(0, min(.9999, k)) * (len(shape) - 1)
        (r0, h0), (r1, h1) = shape[int(k)], shape[int(k) + 1]
        r, h = r0 + (r1 - r0) * (k % 1), h0 + (h1 - h0) * (k % 1)
        b = math.radians(a)
        z = brow + h * high + .034 * (1 - h) * math.cos(b)
        return mid + V((math.sin(b) * (girth * r + off), math.cos(b) * (girth * 1.13 * r + off), z))
    s.sheet(lambda u, v: at(360 * u, v), 48, 20, .010, "head", color=lambda u, v: shade(VERDIGRIS, .82 + .30 * abs(math.sin(u * 17 + v * 5)) * (1 - .4 * v)), mat="Verdigris")
    for k, r in ((.02, .010), (.25, .0045), (.29, .0045), (.62, .0045), (.66, .0045)):  # the rings cast into a bell
        s.tube([at(9 * i, k, .004) for i in range(41)], r, "head", color=BRONZE, seg=6, caps=False)
    s.tube([at(38 + 5 * math.sin(k * 2.6) + 2.2 * k, .05 + .058 * k, .0005) for k in range(10)], [.0065, .0060, .0055, .0050, .0046, .0040, .0034, .0028, .0020, .0008], "head", color=paint(.05, .05, .05, "leather"), seg=5)
    top = mid + Z * (brow + high)
    for turn in (0, 1):  # the loop on top
        d = X if turn else Y
        s.tube([top + d * (.034 * math.cos(math.pi * i / 10)) + Z * (.058 * math.sin(math.pi * i / 10) - .008) for i in range(11)], .0095, "head", color=BRONZE, seg=7)

    def curtain(u, v):  # mail that hangs from the lip over the neck
        a = 70 + 220 * u
        q = skull.at(a, .50, .014)
        z = brow - .005 - .215 * v
        wide = 1 + .46 * v ** 1.5 + .03 * math.sin(a * .35) * v
        return V((q.x * wide, J["head"].y + (q.y - J["head"].y) * wide - .012 * v, z))
    s.sheet(curtain, 22, 8, .005, lambda p: figure.blend(-p.z, [(-(brow - .06), "head"), (-(brow - .20), "chest"), (9, "chest")]), color=shade(MAIL, .9), mat="Mail")


ROPE_ = paint(.62, .52, .34, "rope")
BRONZE = paint(.78, .60, .36, "iron")
MAIL = paint(.42, .44, .44, "iron")


def beard(s, color, n=26, long=.17):
    spots = []
    chin = eye_.z - .098
    for row in range(3):
        for i in range(n - row * 3):
            a = (i / (n - 1 - row * 3) - .5) * 2
            p = on_face(a * .060, chin + .045 * a * a + .014 * row, -.004)
            spots.append((p, (a * .035, .030 - .02 * abs(a), -long * (1 - .5 * a * a) * s.rng.uniform(.75, 1.15)), .012, (0, .012, 0)))
    for sx in (-1, 1):
        for k in range(4):
            spots.append((on_face(sx * (.007 + .009 * k), eye_.z - .058, .002), (sx * (.022 + .006 * k), .004, -.055), .0075, (sx * .006, .008, .006)))
    hair_from(s, spots, color, {"head": .75, "chest": .25})


def on_forearm(s_=None):
    """Where a shield sits: its middle, its outside, its upright once the arm is raised, and its side."""
    o = LIMB["fore_l"]
    c = V(o.a) + V(o.axis) * o.long * .62 + V((-.075, .035, 0))
    n = V((-1, .25, .08)).normalized()
    up = V(o.axis) * -1 + Y * -.9
    up = n.cross((up - n * up.dot(n)).normalized())
    return c, n, up, up.cross(n).normalized()


def spiral(s, at, a, b, r, turns, thick, bones_, color, start=0.0, sign=1):
    """A line that winds from `r` to its middle, in the plane of `a` and `b`."""
    n = int(18 * turns)
    s.tube([at + (a * math.cos(start + sign * TAU * turns * k / n) + b * math.sin(start + sign * TAU * turns * k / n)) * r * (1 - .92 * k / n) for k in range(n + 1)], thick, bones_, color=color, seg=6)


def boss(s, at, n, a, b, r, bones_):
    """A round bronze boss with three spirals that turn into each other."""
    s.loft([{"at": at + n * h, "rx": q * r, "ry": q * r, "side": a, "front": b, "bones": bones_} for h, q in ((0, 1.0), (.014, .97), (.022, .86), (.026, .3), (.028, .02))], seg=28, color=VERDIGRIS)
    for k in range(3):
        t = TAU * k / 3 + math.pi / 2
        q = at + n * .027 + (a * math.cos(t) + b * math.sin(t)) * r * .46
        spiral(s, q, a, b, r * .38, 1.9, r * .055, bones_, BRONZE, t + math.pi)
    s.tube([at + n * .018 + (a * math.cos(i * TAU / 30) + b * math.sin(i * TAU / 30)) * r * .97 for i in range(31)], r * .06, bones_, color=BRONZE, seg=6, caps=False)


def shield(s):
    """A bronze scallop shell as high as his chest: ribs that fan out from the hinge, and a bite out of the rim."""
    c, n, up, a = on_forearm()
    hinge = c - up * .40
    ribs_ = 13

    def at(u, v, off=0.0):
        f = (u - .5) * 2.05  # 59 degrees to either side
        wave = math.cos(f / 2.05 * TAU * ribs_)
        long = .84 * math.cos(f * .80) ** .55 + .016 * wave
        long *= 1 - .20 * math.exp(-((f - .62) / .10) ** 2) - .07 * math.exp(-((f + .35) / .05) ** 2)
        r = long * v
        lift = .105 * math.sin(math.pi * min(1, .10 + .90 * v) ** .75) * math.cos(f * .9) + .017 * wave * min(1, v * 1.6) + .004 * math.sin(v * 34)
        return hinge + a * math.sin(f) * r + up * math.cos(f) * r + n * (lift + off)
    s.sheet(lambda u, v: at(u, .06 + .94 * v), 104, 18, .012, "fore_l", color=lambda u, v: shade(VERDIGRIS, .74 + .34 * (.5 + .5 * math.cos((u - .5) * TAU * ribs_)) + .12 * math.sin(v * 23)), mat="Verdigris")
    s.tube([at(k / 104, .995, -.004) for k in range(105)], .0085, "fore_l", color=BRONZE, seg=6)
    # The two ears at the hinge, and the boss over the hand.
    s.box(hinge + up * .015 + n * .020, (.30, .035, .075), axes=kit.Matrix((a, n, up)).transposed(), color=VERDIGRIS, bones="fore_l", bevel=.35)
    s.tube([hinge + a * x + up * .015 + n * .040 for x in (-.15, .15)], .014, "fore_l", color=BRONZE, seg=8)
    boss(s, c + n * .098, n, a, up, .105, "fore_l")
    for u, v, k in ((.22, .80, 8), (.74, .62, 9), (.55, .93, 6), (.36, .30, 6)):
        barnacles(s, at(u, v, .010), n, .014, "fore_l", k)
    for u in (.18, .30, .82):
        kelp(s, at(u, .97, .012), .26 + .06 * math.sin(u * 40), "fore_l", KELP, .015, n)


def clapper(s):
    """The clapper out of the drowned bell, swung as a mace."""
    s.tube([G + V((.003 * math.sin(k), -.30 + .10 * k, 0)) for k in range(9)], [.0155, .0145, .0145, .015, .0155, .017, .019, .022, .026], "weapon", color=DARK_IRON, seg=9)
    for k in range(9):
        s.tube([G + V((.0175 * math.cos(q), -.07 + .017 * k + .002 * q, .0175 * math.sin(q))) for q in (i * math.pi / 4 for i in range(9))], .0060, "weapon", color=paint(.24, .16, .11, "leather"), seg=5)
    s.tube([G + V((.040 * math.cos(TAU * i / 16), -.335 + .040 * math.sin(TAU * i / 16), 0)) for i in range(17)], .0105, "weapon", color=BRONZE, seg=7, caps=False)
    ball = [(.46, .026), (.52, .036), (.565, .062), (.605, .088), (.650, .100), (.695, .092), (.730, .066), (.750, .040), (.775, .036), (.800, .040), (.822, .028), (.832, .004)]
    s.loft([{"at": G + Y * y, "rx": r, "ry": r, "side": X, "front": Z, "bones": "weapon"} for y, r in ball], seg=20, color=VERDIGRIS)
    for y, r in ((.470, .034), (.600, .089), (.700, .093)):
        s.tube([G + V((r * math.cos(TAU * i / 24), y, r * math.sin(TAU * i / 24))) for i in range(25)], .0065, "weapon", color=BRONZE, seg=6, caps=False)
    for t in (.6, 3.4):
        d = X * math.cos(t) + Z * math.sin(t)
        barnacles(s, G + Y * .64 + d * .097, d, .013, "weapon", 7)


def gate(s):
    """One leaf of the city gate, carried as a wall: half an arch, iron hinges that end in curls, a bronze boss."""
    c, n, up, a = on_forearm()
    HALF, LOW = .33, -.66
    top = lambda x: .34 + .42 * math.sqrt(max(0, 1 - ((x + HALF) / (2 * HALF) * .97) ** 2))  # noqa: E731
    at = lambda x, y, h=0.0: c + a * x + up * y + n * (h + .012)  # noqa: E731
    W = 6
    for i in range(W):
        x0, x1 = -HALF + 2 * HALF * i / W, -HALF + 2 * HALF * (i + 1) / W - .006
        low = LOW + .05 * math.sin(i * 7) + .10 * (i == 4)
        s.sheet(lambda u, v, x0=x0, x1=x1, low=low, i=i: at(x0 + (x1 - x0) * u, low + (top(x0 + (x1 - x0) * u) - low) * v, .004 * math.sin(i * 3)), 5, 14, .030, "fore_l", color=shade(paint(.50, .47, .40, "wood"), (.85, 1.1, .92, 1.15, .88, 1)[i]))
    edge = [at(-HALF, LOW + .02)] + [at(-HALF + 2 * HALF * k / 24, top(-HALF + 2 * HALF * k / 24)) for k in range(25)] + [at(HALF, LOW + .16)]
    s.tube(edge, .017, "fore_l", color=VERDIGRIS, seg=8)
    for y in (.30, -.42):  # strap hinges, from the tall side
        s.sheet(lambda u, v, y=y: at(-HALF + .48 * u, y + (.075 - .035 * u) * (v - .5), .020), 12, 2, .009, "fore_l", color=RUST, mat="Iron")
        for sg in (-1, 1):
            spiral(s, at(-HALF + .505, y + sg * .046, .026), a, up, .046, 1.6, .0085, "fore_l", RUST, -sg * math.pi / 2, sg)
        for k in range(5):
            s.ball(at(-HALF + .04 + .095 * k, y, .028), .012, "fore_l", DARK_IRON, seg=8, rows=5)
    boss(s, at(0, -.05, .018), n, a, up, .135, "fore_l")
    for x, y in ((-.20, .10), (.20, -.26), (.16, .22), (-.12, -.56), (.04, -.60), (-.26, -.22), (.10, -.54)):
        barnacles(s, at(x, y, .020), n, .015, "fore_l", 8)
    for x in (-.28, -.16, .20):
        kelp(s, at(x, top(x) - .01, .030), .26 + .10 * math.sin(x * 30), "fore_l", KELP, .017, n)


def eel_fork(s):
    """A fork for eels, three broad prongs, tall enough to hold a street."""
    s.tube([G + V((.003 * math.sin(k * 1.7), -.95 + .2 * k, 0)) for k in range(10)], .0170, "weapon", color=paint(.46, .37, .26, "wood"), seg=8)
    s.tube([G + Y * .74, G + Y * .80, G + Y * .98], [.030, .026, .022], "weapon", color=VERDIGRIS, seg=10)
    s.tube([G + V((x, .985 + .30 * x * x * 4, 0)) for x in (-.125, -.09, -.045, 0, .045, .09, .125)], .019, "weapon", color=DARK_IRON, seg=8)
    for x, y0, long in ((0, .97, .40), (-.120, 1.0, .33), (.120, 1.0, .33)):
        e = G + V((x, y0, 0))
        out_ = X * (x * .22)
        s.plate([(e + Y * y * long + out_ * y + X * w, e + Y * y * long + out_ * y - X * w, t, Z) for y, w, t in ((0, .016, .011), (.35, .020, .010), (.62, .028, .008), (.70, .040, .007), (.86, .022, .005), (1.0, .001, .001))], "weapon", STEEL, "Weapon")
    for k in range(22):
        s.tube([G + V((.0215 * math.cos(q), .60 + .0062 * (k + q / TAU), .0215 * math.sin(q))) for q in (i * TAU / 8 for i in range(9))], .0042, "weapon", color=ROPE_, seg=4)


def tidecaller(s):
    global eye_
    eye_ = skin(s, (.40, .47, .62), drowned=1.0)
    flesh.wear(s, lambda w, p: True, "EyesGlow", WHITE, open_hands=OPEN_HANDS, eyes=True, puff=.001)
    robe, net = paint(.32, .50, .50, "cloth"), ROPE_
    garment(s, BELT + .02, .12, .014, shade(robe, .62), flare=.10, deep=.042, rags=.24, seed=.9, cols=44, rows=20)
    garment(s, TOP - .01, .24, .034, robe, flare=.13, deep=.050, rags=.30, seed=.9, a0=-136, a1=136, cols=44, rows=20)
    cover(s, "upper_", -.10, 1.05, .016, robe, puff=.014)
    cover(s, "fore_", -.05, .82, .018, robe, puff=.010, end=.045)
    for n in "rl":
        for k in range(9):
            q = LIMB["fore_" + n].at(40 * k, .80, .058)
            s.spike(q, q - Z * s.rng.uniform(.10, .24) + Y * .01, .020, "fore_" + n, shade(robe, .7), seg=4, flat=.3)

    def mesh(i, k):  # a fishing net over the shoulders, with floats and shells in it
        a = 360 * i / 26 + (180 / 26) * (k % 2)
        return trunk(a, TOP - .030 - .058 * k + .014 * math.sin(math.radians(a * 3)) * k * .4, .052 + .008 * math.sin(i * 2.0 + k))
    for k in range(7):
        for i in range(26):
            p = mesh(i, k)
            if min(360 * i / 26, 360 - 360 * i / 26) < 46:
                continue  # the chest stays bare
            for j in ((i, i - 1) if k % 2 == 0 else (i, i + 1)):
                s.tube([p, mesh(j, k + 1)], .0030, trunk_w, color=net, seg=3, caps=False)
            if (i * 7 + k * 5) % 23 == 0:
                s.ball(p, .020, trunk_w, paint(.34, .50, .46, "bone"), seg=8, rows=6, squash=(1, .7, 1))
            elif (i * 5 + k * 3) % 17 == 0:
                barnacles(s, p, V((p.x, p.y, 0)), .011, trunk_w, 4)
    for z, r in ((BELT + .02, .014), (BELT - .004, .014)):
        s.tube([trunk(a, z, .056) for a in range(0, 361, 12)], r, trunk_w, color=net, seg=7, caps=False)
    for a, ln in ((-20, .45), (-14, .36), (18, .40), (48, .5), (300, .5), (150, .5), (205, .45)):
        kelp(s, trunk(a, BELT, .070), ln, trunk_w, KELP, .014)
    for a, z, n in ((-52, TOP - .09, 8), (170, TOP - .14, 9), (30, BELT + .10, 6), (-35, BELT - .28, 7), (40, BELT - .45, 6)):
        barnacles(s, trunk(a, z, .050 + .05 * ease(BELT, .4, z)), V((math.sin(math.radians(a)), math.cos(math.radians(a)), .1)), .013, trunk_w, n)
    # A deep hood, a crown of coral grown through it, and a beard like weed.
    m = lambda z: V((0, J["head"].y + .035, z))  # noqa: E731

    def hood(u, v):
        a = 78 + 204 * u
        k = v * math.pi / 2
        z = J["head"].z - .075 + (CROWN + .034 - J["head"].z + .075) * math.sin(k) ** .9
        q = skull.at(a, min(.72, max(.35, (z - J["head"].z) / (CROWN - J["head"].z))), .032 + .012 * math.sin(a * .12 + v * 5)) - m(0)
        q.z = 0
        edge_ = math.exp(-(min(u, 1 - u) / .10) ** 2)
        fwd = .030 * edge_ + (.050 * math.sin(k) ** 3 if abs(a - 180) > 90 else 0)
        return m(z) + q * max(.04, math.cos(k) ** .55) * (1 + .22 * (1 - v) ** 3) + Y * (fwd * (1 - .55 * v))
    s.sheet(hood, 26, 12, .010, lambda p: {"head": .8, "chest": .2} if p.z < J["head"].z else "head", color=robe)
    rim = [skull.at(a, .70, .046) + Z * .010 for a in range(0, 361, 12)]
    s.tube(rim, .016, "head", color=BRONZE, seg=8, caps=False, flat=.7)
    for i in range(9):
        a = -104 + 26 * i
        p = skull.at(a, .70, .046) + Z * .030
        o = (p - m(p.z)).normalized()
        # One tall branch, two broken ones, and stumps: grown, not cut to size.
        high = {3: .30, 6: .135, 1: .115}.get(i, .055 + .02 * math.sin(i * 3))
        line = [p - Z * .03, p + Z * high * .4 + o * .020, p + Z * high * .75 + o * .030 + X * .012 * math.sin(i * 5), p + Z * high + o * .055]
        s.tube(line, [.014, .011, .008, .004], "head", color=CORAL, mat="Bone", seg=7)
        for k, sg in {3: ((1, 1), (2, -1), (1, -1)), 6: ((1, 1),), 1: ((1, -1),)}.get(i, ()):
            b = o.cross(Z) * sg * (1.6 if i == 3 else 1)
            s.tube([line[k], line[k] + b * .028 + Z * .030, line[k] + b * .036 + Z * .075 + o * .01], [.008, .006, .003], "head", color=shade(CORAL, 1.1), mat="Bone", seg=6)
    beard(s, (.36, .42, .32), 26, .20)
    for a, z, k in ((-18, TOP - .20, 9), (12, BELT + .12, 10)):  # shells bedded in the bare chest
        barnacles(s, trunk(a, z, .001), V((math.sin(math.radians(a)), 1, .1)), .013, trunk_w, k)
    # Driftwood as thick as a wrist that forks around a sea stone.
    wood = paint(.62, .57, .47, "wood")
    s.tube([G + V((.014 * math.sin(k * 1.3), -1.02 + .19 * k, .014 * math.cos(k * 1.9))) for k in range(10)], [.018, .023, .025, .024, .020, .020, .025, .029, .034, .038], "weapon", color=wood, seg=10)
    top = G + Y * .69
    for i in range(5):
        t = TAU * i / 5
        d = X * math.cos(t) + Z * math.sin(t)
        s.tube([top + d * r + Y * h for r, h in ((.014, -.04), (.085, .06), (.135, .18), (.120, .31), (.060 + .016 * i, .42 + .03 * (i % 2)))], [.026, .023, .018, .013, .004], "weapon", color=wood, seg=8)
        s.spike(top + d * .130 + Y * .17, top + d * .215 + Y * .25, .011, "weapon", wood, seg=6, flat=1)
        barnacles(s, top + d * .100 + Y * .07, d, .014, "weapon", 6)
    s.ball(top + Y * .185, .058, "weapon", WHITE, mat="EyesGlow", seg=16, rows=12)
    for k in range(4):
        q = top + V((.06 * math.cos(k * 1.6), -.02 - .03 * k, .06 * math.sin(k * 1.6)))
        kelp(s, q, .30, "weapon", KELP, .013)


def dead_face(s):
    """Skin shrunk onto the skull: pits for eyes, a hole where the nose was, teeth that no lips cover."""
    from mathutils import noise
    e = V(figure.human.spot["r-eye"]) - V(figure.human.joint["head"]) + J["head"]
    nose, mouth = e.z - .036, e.z - .079
    bump = lambda x, z, x0, z0, wx, wz: math.exp(-((x - x0) / wx) ** 2 - ((z - z0) / wz) ** 2)  # noqa: E731

    def sink(q):
        x, front = abs(q.x), q.y > J["head"].y + .02 and q.z > J["head"].z - .03
        if not front:
            return q
        back = .020 * bump(x, q.z, e.x, e.z, .016, .013) + .024 * bump(x, q.z, 0, nose - .004, .014, .020) + .012 * bump(x, q.z, .040, mouth + .004, .016, .026) + .007 * bump(x, q.z, 0, mouth, .030, .012)
        return q + V((-math.copysign(.35, q.x) * .012 * bump(x, q.z, .046, mouth + .006, .016, .026), -back, 0))

    def tint(p):
        p = V(p)
        c = shade((.56, .52, .43), 1 + .25 * noise.noise(p * 16) + .2 * noise.noise(p * 50))
        c = mix(c, (.10, .08, .07), .75 * ease(.15, .5, noise.noise(p * 9 + V((2, 2, 2)))))
        wrist = min((p - J["hand_r"]).length, (p - J["hand_l"]).length)
        c = mix(c, (.07, .06, .06), .85 * max(ease(.20, .10, wrist), ease(.30, .05, p.z)))
        if p.z > J["head"].z - .03 and abs(p.x) < .12 and p.y > J["head"].y:
            x = abs(p.x)
            c = mix(c, (.62, .58, .48), .55 * ease(e.z + .012, e.z + .05, p.z) + .5 * bump(x, p.z, .050, e.z - .030, .016, .010))
            dark = max(1.5 * bump(x, p.z, e.x, e.z, .017, .0145), 1.5 * bump(x, p.z, 0, nose - .004, .009, .014), 1.3 * bump(x, p.z, 0, mouth, .027, .010), .8 * bump(x, p.z, .044, mouth + .006, .014, .024))
            c = mix(c, (.012, .010, .010), min(1, dark))
        return c
    s.dyes["Skin"] = tint
    flesh.wear(s, lambda w, p: p[2] > TOP - .12 or any(k[:4] in ("hand", "claw", "thum", "fore", "foot", "shin") for k in w), "Skin", tint, open_hands=OPEN_HANDS, shape=sink)
    for sx in (-1, 1):  # two sparks at the back of the pits
        q = on_face(sx * e.x, e.z, -.008)
        s.ball(q, .0062, "head", WHITE, mat="EyesGlow", seg=10, rows=7)
    for row, z, n, up in ((0, mouth + .0065, 12, -1), (1, mouth - .0065, 11, 1)):
        for i in range(n):
            x = (i / (n - 1) - .5) * .050
            if (row, i) in ((0, 3), (1, 7), (1, 2)):
                continue
            q = on_face(x, mouth, -.004 - 5.5 * x * x)
            long = .0125 * (1.25 if i in (3, 8) else 1) * s.rng.uniform(.85, 1.1)
            s.tube([V((x, q.y, z - up * .005)), V((x * 1.01, q.y + .0015, z + up * long * .35)), V((x * 1.01, q.y + .001, z + up * long * .62))], [.0021, .0023, .0013], "head", color=shade((.60, .52, .36), s.rng.uniform(.6, 1.05)), mat="Bone", seg=6)
    return e


def feather(s, at, d, long, up, bones_, color):
    """A raven's feather: a narrow vane, split in places, bent along its quill."""
    side = d.cross(up).normalized()
    face, cut = side.cross(d).normalized(), s.rng.uniform(0, 9)

    def vane(u, v):
        x = 2 * u - 1
        half = long * .072 * (ease(0, .18, v) * .8 + .2) * (1 - ease(.62, 1.0, v) ** 1.5 * .96)
        split = .30 * max(0, math.sin(v * 31 + cut + (x > 0) * 2)) ** 6
        return at + d * (long * (v - .035 * abs(x))) + side * (x * half * (1 - split)) + face * (long * (.10 * v - .28 * v * v) - abs(x) * half * .35)
    s.sheet(vane, 4, 12, .0016, bones_, color=lambda u, v: shade(color, 1.25 - .5 * abs(2 * u - 1)), mat="Weed")
    s.tube([vane(.5, k / 6) + face * .0015 for k in range(7)], [.0034 * (1.1 - k / 7) for k in range(7)], bones_, color=shade(color, 1.8), mat="Bone", seg=5)


def ribs(s):
    """The open chest: ribs and breastbone over a hollow, with the cold light that keeps him moving."""
    z0 = TOP - .125
    for i in range(7):
        z = z0 - .040 * i
        for sx in (-1, 1):
            if (i, sx) in ((2, 1), (5, -1)):  # broken short
                span = (46, 78)
            else:
                span = (5 + (i > 4) * 9 * (i - 4), 78)
            pts = [trunk(sx * (span[0] + (span[1] - span[0]) * k / 9), z - .030 * math.cos(math.radians(span[0] + (span[1] - span[0]) * k / 9)) + .016 * k / 9, .012 + .003 * math.sin(k)) for k in range(10)]
            s.tube(pts, [.0075] + [.0085] * 8 + [.006], trunk_w, color=shade(BONE_, .92 + .06 * (i % 3)), mat="Bone", seg=7, flat=.75)
    s.tube([trunk(0, z0 + .012 - .030 * k, .012) for k in range(8)], [.013, .017, .014, .014, .013, .013, .011, .006], trunk_w, color=shade(BONE_, .95), mat="Bone", seg=8, flat=.6)
    for a, z, r_ in ((-9, z0 - .10, .020), (12, z0 - .14, .015), (-4, z0 - .18, .011)):
        s.ball(trunk(a, z, -.012), r_, "chest", WHITE, mat="EyesGlow", seg=10, rows=7, squash=(1, .4, 1))


def wight(s):
    """A dead chieftain in what is left of his grave goods. He is dry: nothing of the sea grows on him."""
    global eye_
    eye_ = dead_face(s)
    shroud, gold = paint(.34, .32, .30, "cloth"), paint(.66, .40, .16, "iron")
    black = paint(.12, .115, .135, "cloth")
    garment(s, TOP - .06, BELT - .06, .001, paint(.03, .03, .035, "cloth"), deep=.0, slack=0, cols=40, rows=8)  # the hollow behind the ribs
    ribs(s)
    garment(s, BELT + .06, .02, .014, shroud, flare=.13, deep=.055, rags=.26, seed=3.1, cols=46, rows=16)
    garment(s, BELT + .05, .10, .034, black, flare=.16, deep=.060, rags=.55, seed=7.7, a0=205, a1=515, cols=46, rows=16)
    garment(s, TOP - .02, J["thigh_r"].z - .10, .024, shade(MAIL, .62), mat="Mail", flare=.035, deep=.014, rags=.30, seed=5.2, a0=218, a1=502, slack=.012)
    cover(s, "upper_", -.10, .86, .018, shade(MAIL, .62), mat="Mail", end=.012)
    for n in "rl":  # sleeves in ribbons
        o = LIMB["fore_" + n]
        cover(s, "fore_", -.25, .30, .010, black, end=.030, sides=n)
        for k in range(12):
            q = o.at(30 * k, .26, .036)
            d = DOWN["fore_" + n]
            s.spike(q, q + d * s.rng.uniform(.22, .52) + V((s.rng.uniform(-.03, .03), s.rng.uniform(-.03, .03), 0)), .022, "fore_" + n, shade(black, s.rng.uniform(.9, 1.8)), seg=4, flat=.22, bend=(q - V(o.a)).normalized() * .02)
        s.tube([LIMB["upper_" + n].at(a, .70, .034) for a in range(0, 361, 20)], .011, "upper_" + n, color=gold, seg=7, caps=False)
    # Long nails on the open hand.
    h, m = figure.human, flesh.bones_of_hand("l", flesh.OPEN)
    for f in flesh.FINGERS:
        a, b = m[f + "_03_l"] @ V(h.joint[f + "_03_l"]), m[f + "_03_l"] @ V(h.tip[f + "_03_l"])
        s.spike(b - (b - a) * .3, b + (b - a).normalized() * .046 - Z * .016, .0068, "thumb_l" if f == "thumb" else "claw_l", (.10, .085, .07), mat="Bone", seg=6, flat=.7, bend=(0, 0, .006))
    band(s, BELT + .010, .062, .046, paint(.12, .09, .07, "leather"))
    for i in range(14):
        a = -104 + 16 * i
        if i in (3, 10):
            continue
        q = trunk(a, BELT + .010, .054)
        s.box(q, (.030, .016, .048), color=gold, bones=trunk_w, bevel=.4)
    for sx, z in ((-1, BELT - .05), (1, BELT - .06)):  # the skulls of those who came for the gold
        q = trunk(sx * 40, z - .03, .085)
        s.ball(q, .050, trunk_w, shade(BONE_, .62), mat="Bone", seg=12, rows=8, squash=(.82, 1, .95))
        s.box(q + V((0, .024, -.045)), (.050, .040, .036), color=shade(BONE_, .55), bones=trunk_w, mat="Bone", bevel=.45)
        for k in (-1, 1):
            s.ball(q + V((k * .019, .043, -.004)), .0125, trunk_w, (.02, .02, .02), mat="Bone", seg=8, rows=5)
        s.tube([q + Z * .045, trunk(sx * 40, BELT + .01, .055)], .004, trunk_w, color=ROPE_, seg=4)
    s.sheet(lambda u, v: trunk(-12 + 24 * u, BELT - .02 - (.70 + .09 * math.sin(u * 14)) * v, .062 + .050 * v + .010 * math.sin(u * 8 + v * 5) * v), 6, 14, .008, trunk_w, color=lambda u, v: shade(paint(.36, .05, .04, "cloth"), 1 - .5 * v))
    for k in range(3):
        s.tube([trunk(a, TOP - .030 + .004 * math.sin(a * .35 + k * 2.1), .020 + .004 * math.cos(a * .35 + k * 2.1)) for a in range(-160, 161, 5)], .0062, "chest", color=gold, seg=6)
    # A cloak like broken wings, and black feathers and bone standing up from the shoulders.
    cloak(s, black, .04, 74, 2.0)
    for sx in (-1, 1):
        o = LIMB["upper_r" if sx > 0 else "upper_l"]
        w = "pauldron_r" if sx > 0 else "pauldron_l"
        for row in range(3):
            for i in range(13 - row):
                a = 90 + (i / (12 - row) - .5) * 190
                q = o.at(a if sx > 0 else 360 - a, -.14 + .13 * row, .030)
                d = (V((sx * 1.0, -.45 + .10 * math.cos(math.radians(a)), .95 - .62 * row)) + (q - V(o.a)).normalized() * .5).normalized()
                feather(s, q, d, s.rng.uniform(.20, .32), (q - V(o.a)).normalized() + Z * .3, w, shade((.13, .13, .17), s.rng.uniform(.6, 1.4)))
        for k, (y, high) in enumerate(((.05, .20), (-.03, .30), (-.11, .22))):
            q = V((J["upper_r"].x * sx + sx * .015, y, SHOULDER + .035))
            s.spike(q, q + V((sx * .13, -.10 + y * .4, high)), .019, w, shade(BONE_, .55 + .08 * k), mat="Bone", seg=7, flat=.8, bend=V((sx * .05, .02, -.01)))
    pale = (.42, .42, .40)
    spots = []
    for ring_, t in enumerate((.95, .80, .66)):  # what is left of the hair
        for i in range(9 + 5 * ring_):
            a = 92 + 176 * i / (8 + 5 * ring_) + s.rng.uniform(-6, 6)
            p = skull.at(a, t, .002)
            o = (p - V((0, J["head"].y + .035, p.z)))
            o = o.normalized() if o.length > .001 else -Y
            spots.append((p, o * .030 + DOWN["head"] * s.rng.uniform(.26, .52), .0085, o * .022))
    for i in range(9):  # and a few strands on the chin
        spots.append((on_face((i / 8 - .5) * .060, eye_.z - .104, -.006), DOWN["head"] * s.rng.uniform(.12, .26) + V((0, .02, 0)), .0055, (0, .012, 0)))
    hair_from(s, spots, pale, {"head": .85, "chest": .15})
    # The crown, hammered down hard: tall iron-black points, most of them broken or bent.
    ring = lambda a, z, off: skull.at(a, .74, off) + Z * z  # noqa: E731
    dark_gold = shade(gold, .72)
    s.sheet(lambda u, v: ring(360 * u + 180, .046 * (v - .5) + .006 * math.sin(u * 40), .016), 28, 2, .008, "head", color=dark_gold)
    for i, high in enumerate((.235, .13, .20, .05, .24, .17, .07, .21, .12, .19, .06)):
        q = ring(360 * i / 11, .016, .018)
        o = (q - V((0, J["head"].y + .035, q.z))).normalized()
        s.spike(q, q + Z * high + o * (.030 + .10 * high) + o.cross(Z) * s.rng.uniform(-.03, .03), .019, "head", dark_gold, seg=6, flat=.42, bend=o * .012)
    # A long two-edged sword, black with age and bitten along the edge.
    s.tube([G + Y * y for y in (-.12, .0, .085)], [.014, .016, .014], "weapon", color=paint(.12, .09, .07, "leather"), seg=8)
    s.box(G + Y * .100, (.032, .030, .220), color=dark_gold, bones="weapon", bevel=.5)
    for z in (-.12, .12):
        s.spike(G + V((0, .10, z * .85)), G + V((0, .165, z * 1.2)), .015, "weapon", dark_gold, seg=6, flat=.8)
    s.ball(G - Y * .150, .030, "weapon", dark_gold, seg=10, rows=6, squash=(.7, 1, 1.1))
    edge, n = [], 26
    for k in range(n + 1):
        y = .11 + 1.13 * k / n
        w = .040 * (1 - .35 * k / n) * (1 if k < n - 2 else (.62 if k == n - 2 else .34 if k == n - 1 else .02))
        edge.append((y, w - (.012 if k % 5 == 3 else 0) * (k < n - 2), w - (.014 if k % 7 == 4 else 0) * (k < n - 2), .0072 * (1 - .5 * k / n)))
    s.plate([(G + V((0, y, a)), G + V((0, y, -b)), t, X) for y, a, b, t in edge], "weapon", shade(DARK_IRON, .75), "Weapon")
    for k, vow in enumerate(("Mastery", "Stamina", "Frost")):  # three broken vows along the blade, still lit
        for sx in (-1, 1):
            figure.rune(s, G + V((sx * .0078, .27 + .15 * k, 0)), Z, Y, .050, "weapon", "EyesGlow", figure.VOWS[vow], r=.0026)


CORAL = paint(.62, .26, .20, "bone")


def cloak(s, color, low, a0=78, seed=0.4):
    def at(u, v):
        a = a0 + 12 * v + (360 - 2 * a0 - 24 * v) * u
        z = TOP - .035 + (low + torn(a, seed, .24) - TOP + .035) * v
        t = math.radians(a)
        o = .040 + .11 * v + .030 * ease(.05, .6, v) * (math.cos((t + .2 * math.sin(3 * t)) * 12) + .5 * math.cos(t * 19 + 1))
        return trunk(a, max(z, .84), o) * 1.0 + V((0, 0, min(0, z - .84)))
    w = lambda p: figure.blend(-p.z, [(-(TOP - .06), "chest"), (-(TOP - .22), "cape_1"), (-(TOP - .42), "cape_1"), (-(TOP - .56), "cape_2"), (-(TOP - .72), "cape_2"), (-(TOP - .88), "cape_3"), (-(TOP - 1.0), "cape_3"), (-(TOP - 1.2), "cape_4"), (9, "cape_4")])  # noqa: E731
    s.sheet(at, 36, 16, .009, w, color=lambda u, v: shade(color, 1.05 - .5 * v), mat="Cloth")


def warden(s):
    """The watch of the drowned city. The Bell-Warden's mail has rusted off his swollen belly; the Gate-Warden's
    still holds, but it is torn open down one side."""
    global eye_
    big = NAME == "huscarl_shieldbearer"
    cloth = paint(.36, .50, .48, "cloth") if not big else paint(.56, .54, .44, "cloth")
    legs = paint(.30, .31, .29, "cloth")
    strap = paint(.40, .25, .15, "leather")
    eye_ = skin(s, (.46, .55, .68), lambda w, p: p[2] > BELT - .10 or any(k[:4] in ("hand", "fore", "uppe") for k in w), drowned=1.0)
    flesh.wear(s, lambda w, p: True, "EyesGlow", WHITE, open_hands=OPEN_HANDS, eyes=True, puff=.001)
    cover(s, "thigh_", .10, 1.05, .012, legs, puff=.012)
    cover(s, "shin_", -.05, .72, .010, legs)
    wound(s, paint(.52, .49, .39, "cloth"), .16, .70)
    shoes(s, paint(.27, .18, .12, "leather"), .70)
    garment(s, BELT + .02, J["shin_r"].z + .02, .016, cloth, flare=.055, deep=.030, rags=.16, seed=.6)
    if big:
        garment(s, TOP, J["thigh_r"].z - .10, .026, MAIL, mat="Mail", flare=.040, deep=.016, rags=.10, seed=1.4, slack=.010, a0=-118, a1=195)
        cover(s, "upper_", -.10, .80, .022, MAIL, mat="Mail", puff=.006, end=.012)
    else:  # a mantle of mail to the ribs, and what is left of the skirt
        garment(s, TOP, BELT + .255, .026, MAIL, mat="Mail", flare=.020, deep=.014, rags=.16, seed=1.4, slack=.010)
        garment(s, BELT + .01, J["thigh_r"].z - .16, .030, MAIL, mat="Mail", flare=.045, deep=.016, rags=.12, seed=3.1, slack=.010)
        cover(s, "upper_", -.10, .46, .022, MAIL, mat="Mail", puff=.006, end=.016)
    cover(s, "fore_", .45, .92, .012, strap, creases=.002, sides="rl" if big else "l")
    for n in "rl" if big else "l":
        for t in (.50, .68, .86):
            s.tube([LIMB["fore_" + n].at(a, t, .020) for a in range(0, 361, 24)], .0065, "fore_" + n, color=BRONZE, seg=5, caps=False)
    if not big:  # a bronze arm ring that the swollen flesh has closed around
        s.tube([LIMB["upper_r"].at(a, .72, .003) for a in range(0, 361, 15)], .011, "upper_r", color=BRONZE, seg=7, caps=False)
    band(s, BELT + .005, .085, .046, strap)
    boss(s, trunk(0, BELT + .005, .054), Y, X, Z, .062, trunk_w)
    # A twisted neck ring, open at the front, with a knob on each end.
    line = [trunk(a, TOP - .045 - .030 * math.cos(math.radians(a)), .040) for a in range(16, 345, 8)]
    s.tube(line, .013, "chest", color=BRONZE, seg=8)
    for q in (line[0], line[-1]):
        s.ball(q, .023, "chest", BRONZE, seg=10, rows=7)
    # A strap over the chest and lapped shoulder plates, half eaten by the sea.
    s.sheet(lambda u, v: trunk(-62 + 120 * u, TOP - .12 - .30 * u + .052 * (.5 - v), .046), 14, 1, .009, trunk_w, color=strap)
    for n, f, sx in SIDES:
        o = LIMB["upper_" + n]
        for i in range(3):
            t0 = -.16 + .17 * i
            s.sheet(lambda u, v, o=o, t0=t0, i=i, sx=sx: o.at(90 * sx * 0 + (90 if sx > 0 else 90) + (u - .5) * (215 - 14 * i) if sx > 0 else 270 + (u - .5) * (215 - 14 * i), t0 + .25 * v, .050 - .004 * i + .016 * v), 10, 3, .007, {"pauldron_" + n: .5, "upper_" + n: .5}, color=shade(VERDIGRIS, 1.0 - .1 * i), mat="Verdigris")
        for k in range(3):
            q = o.at((60, 100, 140)[k] if sx > 0 else (300, 260, 220)[k], .02 + .05 * k, .066)
            barnacles(s, q, q - V(o.a), .012, "pauldron_" + n, 5)
        for k in range(4):
            kelp(s, o.at((40, 80, 120, 150)[k] if sx > 0 else (320, 280, 240, 210)[k], .16, .066), s.rng.uniform(.22, .40), "upper_" + n, KELP)
    if NAME == "drowned_huscarl":
        cloak(s, shade(cloth, .9), .42)
        beard(s, (.46, .50, .45), 26, .125)
    helm(s)
    for a in (120, 150, 205, 235):
        kelp(s, skull.at(a, .50, .060), .20 + .05 * math.sin(a), "head", KELP, .010)
    for a in (70, 300):
        kelp(s, trunk(a, BELT - .01, .060), .30, trunk_w, KELP)
    out = lambda a: V((math.sin(math.radians(a)), math.cos(math.radians(a)), .15))  # noqa: E731
    n = "l" if big else "r"
    o = LIMB["upper_" + n]
    flip = lambda a: 360 - a if big else a  # noqa: E731
    for k, (a, h) in enumerate(((80, -.04), (100, .06), (122, -.02))):  # one reef, on one shoulder
        q = o.at(flip(a), h, .062)
        d = (q - V(o.at(flip(a) + 180, h, .062))).normalized() + Z * .9
        coral(s, q, d, (.21, .16, .24)[k], "pauldron_" + n, CORALS[0 if not big else 1], 4)
    q = o.at(flip(92), .22, .062)
    sponges(s, q, X * (-1 if big else 1) + Z * .9, .09, "pauldron_" + n, CORALS[2])
    for a, z, k in ((28, BELT - .14, 7), (150, BELT + .22, 8), (-20, BELT - .20, 5)):
        barnacles(s, trunk(a, z, .038 + .02 * (z < BELT)), out(a), .013, trunk_w, k)
    for a, z, k in (((-46, BELT + .13, 9), (52, BELT + .17, 11), (-64, BELT + .20, 7)) if not big else ((38, BELT + .15, 10), (46, BELT + .25, 8))):  # bedded in the bare skin
        barnacles(s, trunk(a, z, .001), out(a), .013, trunk_w, k)
    for a in (-125, -60, 60, 100, 140):
        kelp(s, trunk(a, TOP - .075, .050), s.rng.uniform(.20, .34), trunk_w, KELP, .014)
    if big:
        gate(s)
        eel_fork(s)
    else:
        shield(s)
        clapper(s)


def raider(s):
    global eye_
    eye_ = skin(s, (.46, .55, .66), drowned=1.0)
    flesh.wear(s, lambda w, p: True, "EyesGlow", WHITE, open_hands=OPEN_HANDS, eyes=True, puff=.001)
    dark = paint(.20, .22, .20, "cloth")
    cover(s, "thigh_", .10, 1.05, .018, dark, puff=.026, creases=.008)
    cover(s, "shin_", -.05, .60, .020, dark, puff=.018, creases=.007)
    wound(s, paint(.42, .38, .28, "cloth"), .45, .95, 6)
    garment(s, BELT + .03, J["thigh_r"].z - .34, .010, paint(.26, .20, .14, "leather"), flare=.06, deep=.028, rags=.20, seed=2.2, rows=9)
    for z, r in ((BELT + .055, .010), (BELT + .035, .011), (BELT + .012, .011), (BELT - .010, .010)):  # ship's rope for a belt
        s.tube([trunk(a, z + .004 * math.sin(math.radians(a * 2)), .018) for a in range(0, 361, 12)], r, trunk_w, color=paint(.66, .56, .37, "rope"), seg=7, caps=False)
    for k in range(3):  # a coil over one shoulder
        s.tube([trunk(-48 + 9 * k * .3 + (228 if i > 12 else 0) * 0 + 360 * i / 26, (TOP - .10 - .012 * k) - (.36 + .02 * k) * (.5 - .5 * math.cos(2 * math.pi * (i / 26))), .016 + .008 * k) for i in range(27)], .010, trunk_w, color=paint(.66, .56, .37, "rope"), seg=6, caps=False)
    # Shark hide on the harpoon shoulder, laced on, with a row of teeth.
    o = LIMB["upper_r"]
    for i in range(3):
        s.sheet(lambda u, v, i=i: o.at(90 + (u - .5) * (220 - 15 * i), -.16 + .19 * i + .27 * v, .024 - .003 * i + .016 * v), 12, 3, .008, {"pauldron_r": .5, "upper_r": .5}, color=shade(paint(.27, .33, .34, "leather"), 1 - .12 * i))
        for k in range(9):
            q = o.at(90 + (k / 8 - .5) * (205 - 15 * i), .10 + .19 * i, .044 - .003 * i)
            s.spike(q, q + V(o.axis) * .040 + (q - V(o.a)).normalized() * .006, .0065, "upper_r", BONE_, seg=5, flat=.8)
    cover(s, "fore_", .25, .90, .010, paint(.22, .17, .12, "leather"), creases=.002)
    for n in "rl":
        s.tube([LIMB["fore_" + n].at(360 * 6 * k / 90, .30 + .55 * k / 90, .017) for k in range(91)], .0042, "fore_" + n, color=paint(.66, .56, .37, "rope"), seg=5)
    # Wet hair to the shoulders, parted so that the swollen face shows.
    wet = (.15, .18, .16)
    s.sheet(lambda u, v: skull.at(66 + 228 * u, .55 + .36 * v, .010), 18, 4, .006, "head", color=wet, mat="Hair")
    # A cap over the crown, and wet locks that part on it, so that no scalp shows.
    ring_ = [skull.at(a, .84, .006) for a in range(0, 360, 15)]
    top = sum(ring_, V((0, 0, 0))) / len(ring_)
    top.z = max(skull.at(a, .999, 0).z for a in range(0, 360, 15)) + .008
    over = lambda a, v: (lambda q: V((top.x + (q.x - top.x) * v, top.y + (q.y - top.y) * v, q.z + (top.z - q.z) * math.sqrt(max(0, 1 - v * v)))))(skull.at(a, .84, .008))  # noqa: E731
    s.sheet(lambda u, v: over(360 * u, max(.02, v)), 24, 6, .004, "head", color=wet, mat="Hair")
    for row, n in enumerate((9, 15)):
        for i in range(n):
            a = 360 * (i + .5 * row) / n
            p, q = over(a, .06 + .40 * row), skull.at(a, .66 - .10 * row, .014)
            s.spike(p, q, .026, "head", shade(wet, s.rng.uniform(.8, 1.15)), mat="Hair", seg=5, flat=.5, bend=over(a, .75) + (over(a, .75) - top).normalized() * .006 - (p + q) * .5)
    spots = []
    for ring, t in enumerate((.97, .86, .72)):
        for i in range(12 + 8 * ring):
            a = (i + .5 * (ring % 2)) * 360 / (12 + 8 * ring)
            if ring > 0 and math.cos(math.radians(a)) > .60:
                continue
            front = math.cos(math.radians(a)) > .35
            p = skull.at(a, t, .004)
            o_ = (p - V((0, J["head"].y + .035, p.z)))
            o_ = o_.normalized() if o_.length > .001 else Y * -1
            long = .07 if front and ring > 0 else s.rng.uniform(.24, .40)
            spots.append((p, o_ * (.012 if front else .030) + Z * -long + (X * math.copysign(.045, p.x) if front else V((0, 0, 0))), .014, o_ * .022 + Z * .012))
    hair_from(s, spots, wet, {"head": .8, "chest": .2})
    for k in range(5):
        kelp(s, trunk(150 + 14 * k, TOP - .05, .03), .4, trunk_w, KELP)
    for q, d in ((trunk(-70, TOP - .16, 0), V((-1, .3, 0))), (trunk(-85, TOP - .30, 0), V((-1, .2, 0))), (LIMB["upper_l"].at(270, .3, 0), V((-1, 0, 0)))):
        barnacles(s, q, d, .013, "chest" if q.x > -.2 else "upper_l", 6)
    out = lambda a: V((math.sin(math.radians(a)), math.cos(math.radians(a)), .1))  # noqa: E731
    for a, z, n in ((-62, BELT + .16, 9), (-88, BELT + .26, 8), (70, BELT + .10, 7), (155, BELT + .25, 9)):  # shells bedded in the skin
        barnacles(s, trunk(a, z, .001), out(a), .0125, trunk_w, n)
    o = LIMB["upper_l"]
    for a, t, n in ((285, .02, 9), (250, .20, 8), (300, .45, 6)):
        q = o.at(a, t, .002)
        barnacles(s, q, q - o.at(a + 180, t), .0125, "upper_l", n)
    for k, (a, t) in enumerate(((262, -.02), (235, .10), (285, .14))):
        q = o.at(a, t, -.002)
        coral(s, q, (q - o.at(a + 180, t)).normalized() + Z * .8, (.17, .13, .12)[k], "upper_l", CORALS[k])
    q = LIMB["thigh_r"].at(100, .55, .04)
    barnacles(s, q, X, .012, "thigh_r", 7)
    for a in range(-160, 161, 24):
        kelp(s, trunk(a, BELT - .008, .034), s.rng.uniform(.26, .52), trunk_w, KELP, .014)
    # The harpoon: ash, a long iron neck, a head as broad as a hand, and floats to tire what it hits.
    s.tube([G + V((.003 * math.sin(k * 1.7), -.95 + .2 * k, 0)) for k in range(11)], .0165, "weapon", color=paint(.50, .39, .26, "wood"), seg=8)
    s.tube([G + Y * .98, G + Y * 1.05, G + Y * 1.36], [.026, .018, .013], "weapon", color=DARK_IRON, seg=8)
    e = G + Y * 1.30
    s.plate([(e + V((w, y, 0)), e + V((-w, y, 0)), t, Z) for y, w, t in ((0, .014, .012), (.06, .034, .013), (.12, .058, .011), (.22, .034, .008), (.34, .001, .001))], "weapon", STEEL, "Weapon")
    for sx in (-1, 1):
        s.plate([(e + V((sx * x0, y0, 0)), e + V((sx * x1, y1, 0)), t, Z) for x0, y0, x1, y1, t in ((.030, .150, .030, .070, .011), (.082, .100, .074, .025, .009), (.128, .020, .114, -.035, .006), (.150, -.115, .148, -.116, .001))], "weapon", STEEL, "Weapon")
    s.tube([G + V((.022 * math.cos(k * .8), .84 + .0024 * k, .022 * math.sin(k * .8))) for k in range(60)], .0062, "weapon", color=ROPE_, seg=5)
    for k, (h, r, hue) in enumerate(((.86, .052, (.30, .58, .50)), (.74, .044, (.62, .50, .32)), (.65, .050, (.30, .58, .50)))):
        d = V((math.cos(2.2 * k), 0, math.sin(2.2 * k)))
        q = G + Y * h + d * (r + .020)
        s.ball(q, r, "weapon", paint(*hue, "bone"), seg=14, rows=10)
        for m in range(3):  # the net round it
            v_ = Y.cross(d) * math.cos(math.pi * m / 3) + d * math.sin(math.pi * m / 3)
            s.tube([q + (Y * math.cos(TAU * i / 18) + v_ * math.sin(TAU * i / 18)) * (r + .003) for i in range(19)], .0036, "weapon", color=ROPE_, seg=4, caps=False)
        s.tube([q + Y * r, G + Y * (h + r + .03) + d * .02], .0045, "weapon", color=ROPE_, seg=5)


BONE_ = paint(.74, .69, .55, "bone")


def trader(s):
    global eye_
    linen, wool = paint(.66, .60, .48, "cloth"), paint(.20, .34, .35, "cloth")
    eye_ = skin(s, (.92, .70, .58), lambda w, p: p[2] > TOP - .10 or any(k[:4] in ("hand", "claw", "thum", "fore") for k in w))
    real_eyes(s, (.16, .26, .24))
    shoes(s, paint(.24, .16, .11, "leather"), .60)
    garment(s, TOP - .02, .16, .010, linen, flare=.10, deep=.040, seed=.3, cols=44, rows=20)
    cover(s, "upper_", -.10, 1.05, .012, linen, puff=.010)
    cover(s, "fore_", -.05, .80, .016, linen, puff=.014, end=.004)
    for n in "rl":
        s.tube([LIMB["fore_" + n].at(a, .80, .024) for a in range(0, 361, 24)], .006, "fore_" + n, color=paint(.50, .20, .14, "cloth"), seg=5, caps=False)
    # The strapped wool dress of the north, with two bronze brooches and a string of glass and amber.
    chest_top = J["upper_r"].z - .115
    dress = garment(s, chest_top, .27, .022, wool, flare=.105, deep=.044, seed=.3, cols=44, rows=18)
    s.tube([trunk(a, chest_top, .028) for a in range(0, 361, 10)], .0060, trunk_w, color=paint(.72, .52, .26, "cloth"), seg=5, caps=False)
    for v in (.955, .975):
        s.tube([dress(k / 80, v) + (dress(k / 80, v) * 1 - V((0, 0, dress(k / 80, v).z))).normalized() * .006 for k in range(81)], .0045, trunk_w, color=paint(.72, .52, .26, "cloth"), seg=4, caps=False)
    pins = {}
    for sx in (-1, 1):
        s.sheet(lambda u, v, sx=sx: trunk(sx * (30 + 118 * u), chest_top + (TOP - .045 - chest_top) * math.sin(math.pi * u) ** .6, .024 + .004 * u) + X * ((v - .5) * .034), 14, 1, .006, "chest", color=wool)
        q = pins[sx] = trunk(sx * 30, chest_top + .012, .036)
        o = V((q.x, q.y, 0)).normalized()
        s.ball(q, .029, "chest", BRONZE, seg=12, rows=6, squash=(.78, .95, .42), axis=o)
        for k in range(6):
            t = math.pi * k / 3
            s.ball(q + o * .009 + (o.cross(Z) * math.cos(t) * .014 + Z * math.sin(t) * .019), .0040, "chest", shade(BRONZE, 1.2), seg=6, rows=4)
    beads = [(.75, .38, .08), (.12, .30, .45), (.70, .66, .55), (.45, .10, .08)]
    for row, sag in ((0, .050), (1, .090)):
        for k in range(1, 18):
            u = k / 18
            p = pins[-1].lerp(pins[1], u)
            z = p.z - .012 - sag * math.sin(math.pi * u)
            a = math.degrees(math.atan2(p.x, p.y - trunk_.a[1]))
            s.ball(trunk(a, z, .032), .0066 + .0012 * (k % 3), "chest", beads[(k + row) % 4], mat="Metal", seg=8, rows=5)
    band(s, BELT + .010, .038, .040, paint(.26, .17, .11, "leather"))
    buckle(s, BELT + .010, .048, BRONZE, .022)
    p = trunk(62, BELT - .075, .070)  # a purse, a ring of keys and a small knife
    s.ball(p, .055, trunk_w, paint(.33, .21, .13, "leather"), seg=12, rows=8, squash=(.8, .62, 1.05))
    s.sheet(lambda u, v: p + V((.050 * (2 * u - 1), .040 * math.cos((u - .5) * 2) - .004, .050 - .070 * v - .02 * math.sin(math.pi * u) * v)), 6, 3, .006, trunk_w, color=paint(.27, .17, .11, "leather"))
    s.ball(p + V((.0, .046, -.020)), .008, trunk_w, BRONZE, seg=8, rows=5)
    q = trunk(-38, BELT - .02, .055)
    s.tube([q + V((.020 * math.sin(k * TAU / 12), .003, -.020 - .020 * math.cos(k * TAU / 12))) for k in range(13)], .0024, trunk_w, color=BRONZE, seg=5, caps=False)
    for k in range(4):
        b = q + V((-.012 + .008 * k, .005 + .003 * k, -.038))
        s.tube([b, b + V((.004 * (k - 1.5), .002, -.058 - .008 * (k % 2)))], .0027, trunk_w, color=DARK_IRON, seg=5)
        s.box(b + V((.004 * (k - 1.5) + .006, .002, -.055)), (.012, .004, .012), color=DARK_IRON, bones=trunk_w)
    # A fur-edged shawl pinned at the breast, hair in a crown braid, and one long braid over the shoulder.
    shawl = paint(.44, .18, .13, "cloth")
    s.sheet(lambda u, v: (lambda a: trunk(a, TOP - .035 - (.17 + .10 * abs(math.sin(math.radians(a / 2)))) * v, .024 + .040 * v + .010 * v * math.cos(math.radians(a * 11))))(36 + 288 * u), 32, 7, .010, lambda w: trunk_w(w), color=shawl)
    for i in range(64):
        a = 36 + 288 * i / 63
        p = trunk(a, TOP - .035 - (.17 + .10 * abs(math.sin(math.radians(a / 2)))), .064)
        o = V((p.x, p.y, 0)).normalized()
        s.spike(p + Z * .012, p + o * .016 - Z * .045, .017, trunk_w, shade(paint(.50, .43, .35, "hairy"), s.rng.uniform(.8, 1.15)), seg=4, flat=.6, bend=o * .010)
    red = (.42, .20, .09)
    s.sheet(lambda u, v: skull.at(40 + 280 * u + (24 * math.cos(math.pi * u) * ease(.0, .5, v)) * -1, .40 + .30 * v, .008), 20, 6, .006, "head", color=shade(red, .8), mat="Hair")
    spots = []
    for i in range(70):  # combed back from the brow
        a = -62 + 124 * (i / 69)
        p = skull.at(a, .80 - .20 * abs(a / 62) ** 2, .006)
        e = skull.at(math.copysign(180 - abs(a) * .35, a), .72, .016)
        top = V((p.x * .75 + e.x * .25, (p.y + e.y) / 2, CROWN + .012 - .05 * abs(a / 62) ** 1.5))
        spots.append((p, e - p, .013, top - (p + e) / 2))
    hair_from(s, spots, red)
    for i in range(24):
        a = 60 + 240 * i / 23
        p = skull.at(a, .66, .008)
        e = skull.at(180 + (a - 180) * .55, .34, .014)
        spots = [(p, e - p, .014, (p - V((0, J["head"].y + .035, p.z))) * .10)]
        hair_from(s, spots, red)

    def braid(line, r, bones_):
        for strand in range(3):
            pts = []
            for k in range(len(line) * 5 - 4):
                i, f = min(len(line) - 2, k // 5), (k / 5) - min(len(line) - 2, k // 5)
                m = V(line[i]).lerp(V(line[i + 1]), f)
                d = (V(line[i + 1]) - V(line[i])).normalized()
                a = d.cross(Y if abs(d.y) < .8 else X).normalized()
                t = k * .75 + strand * TAU / 3
                pts.append(m + a * math.cos(t) * r * .62 + d.cross(a) * math.sin(2 * t) * r * .34)
            s.tube(pts, [r * .55] * (len(pts) - 1) + [r * .3], bones_, color=shade(red, (.85, 1.0, 1.15)[strand]), mat="Hair", seg=7)
    braid([skull.at(a, .80 - .03 * math.cos(math.radians(a)), .014) for a in range(-180, 181, 20)], .019, "head")
    braid([skull.at(200, .30, .02), trunk(222, TOP - .03, .045), trunk(262, TOP - .035, .055), trunk(304, TOP - .10, .060), trunk(326, TOP - .22, .070), trunk(332, TOP - .33, .062), trunk(334, TOP - .44, .050)], .021, trunk_w)


eye_ = None
s = part("folk_" + NAME)
with s.final():
    {"drowned_huscarl": warden, "huscarl_shieldbearer": warden, "ebbwalker_harpooner": raider, "ebbwalker_tidecaller": tidecaller, "barrow_wight": wight, "trader": trader}[NAME](s)
figure.build_parts(arm, {n: material(n) for n in ("Skin", "Hair", "Detail", "Metal", "Weapon", "Mail", "Eyes", "Drowned", "Weed")} | {"EyesGlow": material("EyesGlow", (.3, .9, .8), glow=(.3, .9, .8), paint=False)})

def idle(t):
    """Eight seconds: slow breath, weight that moves from one leg to the other, a look around. Nothing keeps time
    with anything else."""
    w = lambda k, p=0.0: math.sin(TAU * k * t + p)  # noqa: E731
    lean = ease(.30, .42, t) - ease(.80, .93, t)
    look = ease(.50, .54, t) - ease(.68, .72, t)
    return plus(STAND, {"move": (-.030 * lean + .004 * w(1), .004 * w(2, 1), -.004 * w(2) - .006 * math.sin(math.pi * lean)), "hips": (0, -4 * lean, 3 * lean), "spine": (1.0 * w(2), 3 * lean, 0), "chest": (1.6 * w(2, -.5), 2 * lean, -3 * look),
        "neck": (0, 0, -7 * look), "head": (-1.2 * w(2, -1.2) + 3 * look, 2 * w(1, 2), 5 * w(1, .7) - 15 * look), "reach_r": (0, .006 * w(1, 1), .008 * w(2, -1.0)), "reach_l": (.004 * w(1), .008 * w(1, 2), .009 * w(2, -1.3)),
        "robe_f": (1.5 * w(1, .5), 0, 0), "robe_b": (-1.5 * w(1), 0, 0), "cape_2": (1.5 * w(1, 1), 0, 0), "cape_3": (2 * w(1, .3), 0, 0)})


mover = Mover(arm)
mover.clip("idle", 8.0, idle, step=3)
if NAME in folk_moves.GAIT:
    folk_moves.moves(NAME, STAND, SHOULDER, J["hips"].z, mover)
out = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models", "folk", NAME + ".glb"))
os.makedirs(os.path.dirname(out), exist_ok=True)
export(out)
print("wrote", out, os.path.getsize(out) // 1024, "KB")
