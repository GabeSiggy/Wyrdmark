"""Builds the player's classes: Barrow Knight, Ogham Seer and Stormcaller, with every wardrobe look.

    python tools/blender/heroes.py [output.glb]

One skeleton wears many parts. Each part is its own mesh, and the game shows the ones that fit the
player's look (scripts/models/class_model.gd). Part names: body_*, outfit_*, head_*, hair_*, hang_*,
beard_*, mark_*, weapon_*.

White surfaces are coloured by the game through their material: "Skin", "Hair", "Main" and "Trim"
(the two dyes) and "Woad" (face paint). "Detail" and "Metal" keep the colours painted here.
"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Mover, Sculptor, export, keys, material, mix, shade, skeleton  # noqa: E402

V = Vector
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))
WHITE = (1.0, 1.0, 1.0)
GREY = (0.62, 0.62, 0.62)
LEATHER = (0.44, 0.27, 0.15)
DARK_LEATHER = (0.26, 0.17, 0.12)
IRON = (0.50, 0.54, 0.58)
BRASS = (0.80, 0.64, 0.36)
GOLD = (0.96, 0.76, 0.38)
WOOD = (0.50, 0.33, 0.19)
DRIFTWOOD = (0.66, 0.56, 0.44)
BONE = (0.92, 0.87, 0.72)
ROPE = (0.78, 0.66, 0.42)
LEAF = (0.34, 0.47, 0.22)
LEAF_LIGHT = (0.52, 0.58, 0.32)
LINEN = (0.80, 0.74, 0.60)
TROUSERS = (0.30, 0.27, 0.25)
STONE = (0.60, 0.60, 0.56)

bpy.ops.wm.read_factory_settings(use_empty=True)

# ------------------------------------------------------------------ skeleton
SH, EL, WR = V((0.232, 0.0, 1.50)), V((0.362, -0.03, 1.245)), V((0.440, 0.045, 1.02))
D1, D2 = (EL - SH).normalized(), (WR - EL).normalized()
PALM = WR + D2 * 0.085
HIP, KNEE, ANKLE = V((0.105, 0, 0.95)), V((0.135, 0.035, 0.53)), V((0.155, -0.03, 0.11))


def left(p):
    return V((-p[0], p[1], p[2]))


bones = {
    "root": (None, (0, 0, 0), (0, 0.2, 0)),
    "hips": ("root", (0, 0, 0.97), (0, 0, 1.08)),
    "spine": ("hips", (0, 0, 1.08), (0, 0, 1.26)),
    "chest": ("spine", (0, 0, 1.26), (0, 0, 1.56)),
    "neck": ("chest", (0, 0.01, 1.56), (0, 0.03, 1.66)),
    "head": ("neck", (0, 0.03, 1.66), (0, 0.03, 1.95)),
    "beard": ("head", (0, 0.12, 1.67), (0, 0.15, 1.42)),
    "hair_1": ("head", (0, -0.08, 1.72), (0, -0.12, 1.56)),
    "hair_2": ("hair_1", (0, -0.12, 1.56), (0, -0.14, 1.36)),
    "robe_f": ("hips", (0, 0.12, 1.00), (0, 0.20, 0.30)),
    "robe_b": ("hips", (0, -0.12, 1.00), (0, -0.22, 0.30)),
    "cape_1": ("chest", (0, -0.17, 1.48), (0, -0.21, 1.20)),
    "cape_2": ("cape_1", (0, -0.21, 1.20), (0, -0.25, 0.92)),
    "cape_3": ("cape_2", (0, -0.25, 0.92), (0, -0.29, 0.62)),
    "cape_4": ("cape_3", (0, -0.29, 0.62), (0, -0.33, 0.32)),
}
for n, f in (("r", V), ("l", left)):
    bones["braid_" + n] = ("head", f((0.105, 0.05, 1.72)), f((0.13, 0.10, 1.46)))
    bones["upper_" + n] = ("chest", f(SH), f(EL))
    bones["pauldron_" + n] = ("chest", f(SH), f(SH + V((0, 0, 0.12))))
    bones["fore_" + n] = ("upper_" + n, f(EL), f(WR))
    bones["hand_" + n] = ("fore_" + n, f(WR), f(WR + D2 * 0.16))
    bones["thigh_" + n] = ("hips", f(HIP), f(KNEE))
    bones["shin_" + n] = ("thigh_" + n, f(KNEE), f(ANKLE))
    bones["foot_" + n] = ("shin_" + n, f(ANKLE), f(ANKLE + V((0.02, 0.2, -0.06))))
bones["weapon"] = ("hand_r", PALM, PALM + V((0, 0.4, 0)))
arm = skeleton("Hero", bones)

MATS = {
    "Skin": material("Skin", rough=0.7), "Hair": material("Hair", rough=0.8),
    "Main": material("Main"), "Trim": material("Trim", rough=0.7), "Plate": material("Plate", rough=0.42, metal=0.35),
    "Woad": material("Woad"), "Detail": material("Detail"), "Metal": material("Metal", rough=0.38, metal=0.4),
    "Weapon": material("Weapon", rough=0.3, metal=0.3),
    "GlowGrave": material("GlowGrave", (.25, .9, .55), glow=(.2, .9, .5), paint=False),
    "GlowStorm": material("GlowStorm", (.25, .75, 1), glow=(.2, .7, 1), paint=False),
    "GlowRune": material("GlowRune", (.65, .3, 1), glow=(.6, .25, 1), paint=False),
    "FocusLeaf": material("FocusLeaf", (.55, 1, .4), glow=(.45, .95, .3), paint=False),
    "FocusStorm": material("FocusStorm", (.45, .85, 1), glow=(.3, .75, 1), paint=False),
    "FocusRune": material("FocusRune", (.7, .4, 1), glow=(.65, .3, 1), paint=False),
}
parts = {}


def part(name, seed=1):
    parts[name] = Sculptor(seed + len(parts))
    return parts[name]


def blend(z, stops):
    for (z0, a), (z1, b) in zip(stops, stops[1:]):
        if z <= z1:
            k = min(1.0, max(0.0, (z - z0) / (z1 - z0)))
            return {a: 1 - k, b: k} if a != b else {a: 1.0}
    return {stops[-1][1]: 1.0}


def torso_w(p):
    return blend(p.z, [(1.0, "hips"), (1.14, "spine"), (1.22, "spine"), (1.36, "chest"), (9, "chest")])


# ------------------------------------------------------------------ the body everything is fitted to
TORSO = [(.92, .162, .128, 0), (1.02, .166, .130, 0), (1.12, .158, .124, .004), (1.22, .178, .138, .006), (1.34, .212, .156, .010),
    (1.45, .226, .154, .006), (1.53, .200, .132, 0), (1.585, .125, .102, 0), (1.62, .088, .082, .008)]


def girth(z):
    """Half width, half depth and forward offset of the body at a height."""
    for a, b in zip(TORSO, TORSO[1:]):
        if z <= b[0]:
            k = min(1, max(0, (z - a[0]) / (b[0] - a[0])))
            return [x + (y - x) * k for x, y in zip(a[1:], b[1:])]
    return list(TORSO[-1][1:])


def on_body(a, z, off):
    """A point on the torso: `a` degrees around (0 is the front, 90 the right), `off` metres above it."""
    rx, ry, y = girth(z)
    t = math.radians(a)
    c, s_ = math.sin(t), math.cos(t)
    p = 2 / 2.4
    return V((math.copysign(abs(c) ** p, c) * (rx + off), y + math.copysign(abs(s_) ** p, s_) * (ry + off), z))


def wrap(s, rows, bones_=torso_w, seg=16, power=2.4, **kw):
    """A layer around the torso from (height, metres above the body, colour or None) rows."""
    out = []
    for r in rows:
        rx, ry, y = girth(r[0])
        d = {"at": (0, y, r[0]), "rx": rx + r[1], "ry": ry + r[1], "side": X, "front": Y, "bones": bones_}
        if len(r) > 2 and r[2]:
            d["color"] = r[2]
        out.append(d)
    s.loft(out, seg=seg, power=power, **kw)


def along(t):
    return SH + (EL - SH) * t if t <= 1 else EL + (WR - EL) * (t - 1)


def arm_w(n):
    def w(p):
        k = min(1.0, max(0.0, ((V((abs(p.x), p.y, p.z)) - EL).dot((D1 + D2).normalized()) + .05) / .10))
        return {"upper_" + n: 1 - k, "fore_" + n: k}
    return w


SIDES = (("r", V, 1), ("l", left, -1))


def sleeve(s, rows, mat="Main", color=WHITE, seg=12, power=2.0, only=None):
    """A layer around both arms from (place, radius, colour or None) rows. 0 shoulder, 1 elbow, 2 wrist."""
    for n, f, sx in SIDES:
        if only and n != only:
            continue
        w = arm_w(n)
        s.loft([{"at": f(along(r[0])), "rx": r[1], "ry": r[1] * 1.06, "up": Y, "bones": {"chest": .5, "upper_" + n: .5} if r[0] < 0.02 else w,
            **({"color": r[2]} if len(r) > 2 and r[2] else {})} for r in rows], seg=seg, mat=mat, color=color, power=power)


def hands(s, mat="Skin", color=WHITE, cuff=None):
    for n, f, sx in SIDES:
        ha = "hand_" + n
        grip, out = f(PALM), f(X)
        s.loft([{"at": f(WR + D2 * t), "rx": a, "ry": b, "up": Y, "bones": ha} for t, a, b in [(-.02, .036, .036), (.02, .040, .046), (.06, .030, .054), (.09, .022, .048)]], seg=10, color=color, mat=mat, power=2.6)
        for i in range(4):
            y = .039 - i * .026
            arc = [20 - 230 * k / 5 for k in range(6)]
            pts = [grip + out * (.039 * math.cos(math.radians(a))) + Z * (.039 * math.sin(math.radians(a))) + Y * (y * (1 - .1 * k)) for k, a in enumerate(arc)]
            s.tube(pts, .0152, ha, color=color, mat=mat, seg=5)
        s.loft([{"at": grip + out * a + Y * b + Z * c, "rx": r, "ry": r, "up": Z, "bones": ha} for a, b, c, r in [(-.026, .03, .045, .017), (-.04, .056, .018, .018), (-.026, .068, -.018, .016), (.0, .066, -.038, .011)]], seg=5, color=color, mat=mat)
        if cuff:
            s.loft([{"at": f(WR + D2 * t), "rx": r, "ry": r, "up": Y, "bones": {"fore_" + n: .6, ha: .4}} for t, r in [(-.075, .056), (-.065, .063), (-.005, .050), (.01, .040)]], seg=11, color=cuff, mat=mat)


def leg_w(n):
    return lambda p: blend(p.z, [(.44, "shin_" + n), (.60, "thigh_" + n), (.86, "thigh_" + n), (1.02, "hips")])


def trousers(s, color=TROUSERS, mat="Detail", slim=1.0):
    for n, f, sx in SIDES:
        rows = [(1.0, .078, .086, .102), (.88, .100, .094, .108), (.74, .118, .092, .102), (.62, .128, .084, .092), (.54, .134, .076, .084), (.46, .139, .080, .086), (.40, .143, .074, .080), (.30, .148, .062, .068), (.2, .152, .05, .055)]
        s.loft([{"at": (sx * x, .03 * math.sin((1 - z) * 3), z), "rx": a * slim, "ry": b * slim, "side": X, "front": Y, "bones": leg_w(n)} for z, x, a, b in rows],
            seg=12, color=color, mat=mat, wobble=.02)


def boots(s, top=.36, color=DARK_LEATHER, cuff=LEATHER, mat="Detail", wide=1.0, buckles=BRASS):
    for n, f, sx in SIDES:
        ft, sn = "foot_" + n, "shin_" + n
        s.loft([{"at": f((.155, y, z)), "rx": a * wide, "ry": b, "side": X, "front": Z, "bones": ft} for y, z, a, b in
            [(-.10, .066, .040, .043), (-.08, .07, .056, .062), (-.02, .078, .060, .072), (.06, .068, .064, .061), (.13, .053, .065, .046), (.18, .045, .049, .035), (.20, .042, .026, .022)]], seg=11, color=color, mat=mat, power=2.6)
        s.loft([{"at": f((.155, y, .013)), "rx": a * wide, "ry": .015, "side": X, "front": Z, "bones": ft} for y, a in [(-.11, .042), (-.085, .061), (0, .067), (.12, .071), (.18, .053), (.205, .028)]], seg=8, color=shade(color, .6), mat=mat, power=4)
        rows = [(.085, .062, .1), (.14, .060, .6), (.22, .066, 1), (.32, .077, 1), (top - .02, .086, 1), (top, .088, 1)]
        s.loft([{"at": f((.155 - (z - .11) * .05, -.026 + (z - .11) * .10, z)), "rx": a * wide, "ry": a * 1.1 * wide, "side": X, "front": Y, "bones": {ft: 1 - k, sn: k}} for z, a, k in rows], seg=12, color=color, mat=mat)
        s.loft([{"at": f((.155 - (z - .11) * .05, -.026 + (z - .11) * .10, z)), "rx": a * wide, "ry": a * 1.1 * wide, "side": X, "front": Y, "bones": sn} for z, a in [(top - .05, .086), (top - .045, .095), (top + .012, .101), (top + .016, .090)]], seg=12, color=cuff, mat=mat)
        if buckles:
            s.loft([{"at": f((.155, y, z)), "rx": .068 * wide, "ry": .011, "side": X, "front": V((0, .5, .87)), "bones": ft} for y, z in [(.03, .128), (.052, .114)]], seg=8, color=buckles, mat="Metal")


def skirt(s, z0, z1, flare, mat="Main", color=WHITE, hem=None, hem_mat=None, tears=0.0, pleats=9, off=.012, split=0.0, seg=28, drop=0.0):
    """Cloth hanging from the belt. It swings with both legs and the robe bones."""
    def w(p):
        k = min(1.0, max(0.0, (1.0 - p.z) / 0.26))
        f = min(1.0, abs(p.x) / 0.15)
        n = "r" if p.x > 0 else "l"
        front = "robe_f" if p.y > 0 else "robe_b"
        low = min(1.0, max(0.0, (.66 - p.z) / .3)) * .9
        out = {"hips": 1 - k, "thigh_" + n: k * f * .86 * (1 - low), "shin_" + n: k * f * .86 * low, front: k * (1 - f * .86)}
        return out
    g = girth(z0)

    def at(u, v):
        # u = 0 and 1 meet at the front, where the split is.
        a = 2 * math.pi * (split * (.35 + .65 * v) + (1 - 2 * split * (.35 + .65 * v)) * u) + math.pi / 2
        z = z0 + (z1 - z0) * v
        r = flare * v ** 1.25
        wave = 1 + (.012 + .035 * v) * math.sin(a * pleats)
        torn = -tears * (.5 + .5 * math.sin(a * 5 + 1)) * max(0, v - .75) * 4 - drop * v * max(0, -math.sin(a))
        return V((math.cos(a) * (g[0] + off + r) * wave, g[2] + math.sin(a) * (g[1] + off + r) * wave, z + torn))
    rows = 6 if z0 - z1 > .5 else 4
    if hem:
        s.sheet(lambda u, v: at(u, v * .9), seg, rows, .010, w, color=color, mat=mat)
        s.sheet(lambda u, v: at(u, .9 + v * .1) * 1.0 + V((0, 0, 0)), seg, 1, .018, w, color=hem, mat=hem_mat or mat)
    else:
        s.sheet(at, seg, rows, .010, w, color=color, mat=mat)


def cape(s, z1, width, mat="Trim", color=WHITE, tears=0.0, hem=None, hem_mat=None, collar=True, seg=12):
    """A cloak on the back. The cape bones make it stream and settle."""
    def w(p):
        return blend(-p.z, [(-1.50, "chest"), (-1.40, "cape_1"), (-1.20, "cape_1"), (-1.06, "cape_2"), (-.92, "cape_2"), (-.76, "cape_3"), (-.62, "cape_3"), (-.45, "cape_4"), (9, "cape_4")])

    def at(u, v):
        x = (u - .5) * 2
        z = 1.545 + (z1 - 1.545) * v
        half = .205 + (width - .205) * min(1, v * 1.15) ** .8
        fold = .022 * math.sin(u * math.pi * 7) * min(1, v * 2)
        torn = tears * (.5 + .5 * math.sin(u * 23 + 2)) * max(0, v - .8) * 5
        y = -.150 - .035 * min(1, v * 4) - .15 * v + (.10 - .03 * v) * abs(x) ** 2.2 + fold
        return V((x * half, y, z + torn + .012 * (1 - abs(x)) * (1 - v)))
    body = .93 if hem else 1.0
    s.sheet(lambda u, v: at(u, v * body), seg, 9, .012, w, color=color, mat=mat)
    if hem:
        s.sheet(lambda u, v: at(u, body + v * (1 - body)), seg, 1, .020, w, color=hem, mat=hem_mat or mat)


def belt(s, z=1.045, color=LEATHER, buckle=BRASS, h=.034, off=.020, mat="Detail"):
    wrap(s, [(z - h - .008, off - .008), (z - h, off), (z + h, off), (z + h + .008, off - .008)], "hips", color=color, mat=mat)
    if buckle:
        y = on_body(0, z, off).y
        s.box((0, y + .004, z), (.095, .024, .085), color=buckle, bones="hips", mat="Metal", bevel=.5)
        s.box((0, y + .014, z), (.042, .018, .038), color=DARK_LEATHER, bones="hips")


def rune(s, at, right, up, size, bones_, mat, strokes=None, r=.0075):
    """A carved rune: strokes are pairs of points in the rune's own square."""
    for a, b in strokes or RUNES[0]:
        p, q = (V(at) + V(right) * (k[0] * size) + V(up) * (k[1] * size) for k in (a, b))
        s.tube([p, q], r, bones_, mat=mat, seg=4)


RUNES = [
    [((0, -1), (0, 1)), ((0, .9), (.6, .35)), ((0, .3), (.6, -.25))],
    [((-.4, -1), (-.4, 1)), ((.4, -1), (.4, 1)), ((-.4, 1), (.4, .1)), ((.4, 1), (-.4, .1))],
    [((0, -1), (0, 1)), ((-.55, .45), (0, 1)), ((.55, .45), (0, 1))],
    [((-.35, 1), (.3, .3)), ((.3, .3), (-.3, -.2)), ((-.3, -.2), (.35, -1))],
]

# ------------------------------------------------------------------ head and face
s = part("body_head")
HEAD = [(1.665, .050, .056, .052), (1.695, .072, .086, .048), (1.735, .084, .104, .040), (1.78, .091, .112, .034), (1.83, .096, .118, .028), (1.875, .092, .112, .022), (1.91, .070, .085, .02), (1.928, .032, .04, .02)]
s.loft([{"at": (0, y, z), "rx": a, "ry": b, "side": X, "front": Y, "bones": "head"} for z, a, b, y in HEAD], seg=16, mat="Skin", power=2.2)
s.loft([{"at": (0, y, z), "rx": a, "ry": b, "side": X, "front": Y, "bones": lambda p: blend(p.z, [(1.57, "chest"), (1.63, "neck"), (1.70, "head")])} for z, a, b, y in [(1.54, .075, .072, 0), (1.60, .060, .062, .008), (1.70, .060, .064, .022)]], seg=10, mat="Skin", color=shade(WHITE, .9))
s.loft([{"at": (0, y, z), "rx": a, "ry": b, "side": X, "front": Y, "bones": "head"} for z, y, a, b in [(1.752, .146, .015, .010), (1.758, .150, .021, .018), (1.785, .145, .013, .016), (1.815, .138, .009, .010)]], seg=7, mat="Skin")
s.loft([{"at": (x, .146 - 3.2 * x * x, 1.722), "rx": r, "ry": r, "up": Z, "bones": "head"} for x, r in ((-.026, .002), (-.012, .0055), (0, .005), (.012, .0055), (.026, .002))], seg=5, mat="Skin", color=(.80, .62, .60))
for sx in (-1, 1):
    s.loft([{"at": (sx * x, y, z), "rx": a, "ry": b, "side": Y, "front": Z, "bones": "head"} for x, y, z, a, b in [(.088, .025, 1.785, .020, .030), (.102, .018, 1.79, .022, .034), (.106, .014, 1.792, .012, .024)]], seg=8, mat="Skin", color=shade(WHITE, .95))
    e = V((sx * .038, .1275, 1.802))
    s.ball(e, .0185, "head", (.96, .96, .94), seg=9, rows=6, squash=(1.05, .8, .85))
    s.ball(e + V((sx * -.001, .0115, 0)), .0095, "head", (.10, .13, .16), seg=8, rows=5, squash=(1, .6, 1.15))
    s.ball(e + V((sx * .003, .0165, .0045)), .0028, "head", WHITE, seg=5, rows=3)
    s.tube([e + V((sx * a, b, c)) for a, b, c in ((-.019, .008, .008), (-.005, .016, .0155), (.012, .012, .0135), (.021, .001, .005))], .0055, "head", mat="Skin", color=shade(WHITE, .86), seg=5)
    s.tube([e + V((sx * a, b, c)) for a, b, c in ((-.022, .016, .026), (0, .020, .035), (.024, .006, .029))], [.005, .0075, .003], "head", mat="Hair", color=shade(WHITE, .8), seg=5)

# Face paint.
s = part("mark_1")
for sx in (-1, 1):
    for i in range(2):
        s.tube([(sx * (.034 + i * .020), .1405 - .010 * i - k, 1.778 - z) for k, z in ((0, 0), (.002, .02), (.010, .044))], .0062, "head", mat="Woad", seg=4)
s = part("mark_2")
s.sheet(lambda u, v: V((math.sin((u - .5) * 2.5) * .0985, .029 + math.cos((u - .5) * 2.5) * .1205, 1.838 + .02 * v)), 10, 1, .003, "head", mat="Woad")
s = part("mark_3")
for sx in (-1, 1):
    pts = [V((sx * (.058 + (.006 + .0016 * k) * math.cos(k * .75)), 0, 1.752 + (.006 + .0016 * k) * math.sin(k * .75))) for k in range(13)]
    s.tube([V((p.x, .1395 - max(0, abs(p.x) - .045) * .85, p.z)) for p in pts], .0042, "head", mat="Woad", seg=4)
s = part("mark_4")
rune(s, (0, .1465, 1.862), X, V((0, -.28, .96)), .026, "head", "Woad", RUNES[2], r=.0045)

# ------------------------------------------------------------------ hair and beards


def scalp(s, z0=1.80, puff=.012, back=1.74):
    """Close hair over the skull with a hairline at the front."""
    def at(u, v):
        a = 2 * math.pi * u
        c, k = math.sin(a), math.cos(a)
        low = z0 + (.062 if k > 0 else 0) * max(0, k) ** .6 - (z0 - back) * max(0, -k)
        z = low + (1.945 - low) * v
        r = [h for h in HEAD]
        for h0, h1 in zip(r, r[1:]):
            if z <= h1[0]:
                t = (z - h0[0]) / (h1[0] - h0[0])
                break
        else:
            t = 1
        rx, ry, y = (h0[i] + (h1[i] - h0[i]) * min(1, t) for i in (1, 2, 3))
        if v > .98:
            rx, ry = .008, .008
        return V((c * (rx + puff), y + k * (ry + puff), z + puff * v))
    s.sheet(at, 18, 6, .010, "head", mat="Hair")


def tufts(s, spots, r, bones_="head"):
    for a, b, bend in spots:
        s.spike(a, b, r * s.rng.uniform(.85, 1.15), bones_, shade(WHITE, s.rng.uniform(.8, 1.05)), mat="Hair", seg=5, flat=.55, bend=bend)


def crown_hair(s, length, n=22, lift=.03):
    out = []
    for i in range(n):
        a = 2.399 * i
        k = math.sqrt((i + .5) / n)
        d = V((math.sin(a), math.cos(a), 0))
        p = V((d.x * .092 * k, .02 + d.y * .112 * k, 1.952 - .085 * k * k))
        out.append((p, p + V((d.x * length * .45, d.y * length * .5 - length * .35, lift * (1 - k) - length * .9 * k * k)), (d.x * .012, d.y * .012, .014)))
    tufts(s, out, .030)


s = part("hair_1")
scalp(s)
crown_hair(s, .055, 24)
s = part("hair_2")
scalp(s, back=1.70)
crown_hair(s, .075, 20)
s = part("hang_2")
HAIR_W = lambda p: blend(-p.z, [(-1.74, "head"), (-1.62, "hair_1"), (-1.52, "hair_1"), (-1.38, "hair_2"), (9, "hair_2")])  # noqa: E731
for i in range(13):
    a = math.radians(100 + 160 * i / 12)
    d = V((math.sin(a), math.cos(a), 0))
    p = V((d.x * .098, .02 + d.y * .116, 1.80 if abs(d.x) < .9 else 1.77))
    s.spike(p, p + V((d.x * .03, -.045 - .02 * abs(d.x), -.40 * s.rng.uniform(.85, 1.1))), .034, HAIR_W, shade(WHITE, s.rng.uniform(.8, 1.05)), mat="Hair", seg=5, flat=.5, bend=d * .018)


def braid(s, pts, r, bones_, ring=True):
    for k in range(len(pts) - 1):
        a, b = V(pts[k]), V(pts[k + 1])
        for m in range(2):
            c = a.lerp(b, m / 2)
            s.ball(c, r * (1 - .25 * (k + m / 2) / len(pts)), bones_, shade(WHITE, .88 + .14 * (m % 2)), mat="Hair", seg=6, rows=4, squash=(1, .85, 1.25))
    e, d = V(pts[-1]), (V(pts[-1]) - V(pts[-2])).normalized()
    if ring:
        s.loft([{"at": e + d * t, "rx": q, "ry": q, "side": X, "front": Y, "bones": bones_} for t, q in ((-.004, r * .8), (0, r * 1.05), (.022, r * 1.05), (.026, r * .8))], seg=8, color=GOLD, mat="Metal")
    s.spike(e + d * .024, e + d * .085, r * .8, bones_, WHITE, mat="Hair", seg=5)


s = part("hair_3")
scalp(s)
crown_hair(s, .05, 18, .01)
s = part("hang_3")
for n, f, sx in SIDES:
    braid(s, [f(p) for p in ((.100, .055, 1.755), (.116, .075, 1.70), (.128, .095, 1.63), (.134, .115, 1.555), (.134, .132, 1.485))], .021, "braid_" + n)
s = part("hair_4")
scalp(s)
s.ball((0, -.03, 1.975), .040, "head", WHITE, mat="Hair", seg=9, rows=6)
s.loft([{"at": (0, -.022, z), "rx": r, "ry": r, "side": X, "front": Y, "bones": "head"} for z, r in ((1.940, .028), (1.944, .034), (1.956, .034), (1.960, .028))], seg=9, color=GOLD, mat="Metal")
tufts(s, [(V((.010 * i, -.035, 2.00)), V((.030 * i, -.12 - .01 * abs(i), 1.96 - .02 * abs(i))), (0, -.02, .035)) for i in (-2, -1, 0, 1, 2)], .022)
s = part("hair_5")
scalp(s, puff=.004)
for i in range(11):
    a = math.radians(38 + 168 * i / 10)
    d = V((0, math.cos(a), math.sin(a)))
    p = V((0, .02 + d.y * .108, 1.835 + d.z * .10))
    h = .105 * math.sin(math.radians(35 + 125 * i / 10)) + .02
    s.spike(p, p + d * h + V((0, -.045, .012)), .034, "head", shade(WHITE, .85 + .2 * (i % 2)), mat="Hair", seg=6, flat=.45, bend=(0, -.008, .01))


def jaw(s, n, length, spread=1.0, bone="beard", r=.026, low=0.0):
    W = lambda p: blend(p.z, [(1.60, bone), (1.71, "head"), (9, "head")])  # noqa: E731
    for i in range(n):
        a = math.radians(-82 + 164 * i / (n - 1))
        d = V((math.sin(a), math.cos(a), 0))
        p = V((d.x * .080, .040 + d.y * .098, 1.725 - .022 * d.y + .022 * abs(d.x) - low))
        k = length * (.45 + .55 * max(0, d.y)) * s.rng.uniform(.9, 1.1)
        s.spike(p, p + V((-d.x * .03 * d.y, .012 + .03 * d.y, -k)), r, W, shade(WHITE, s.rng.uniform(.8, 1.06)), mat="Hair", seg=5, flat=.6, bend=(d.x * .008, .016 * d.y, 0))


def moustache(s, drop=.05):
    for sx in (-1, 1):
        s.spike((sx * .004, .152, 1.736), (sx * .056, .136, 1.736 - drop), .013, "head", WHITE, mat="Hair", seg=5, flat=.7, bend=(sx * .006, .010, .008))


s = part("beard_1")
jaw(s, 15, .045, r=.022)
moustache(s, .022)
s = part("beard_2")
jaw(s, 15, .13)
jaw(s, 9, .19, r=.030, low=.016)
moustache(s)
s = part("beard_3")
jaw(s, 15, .10)
moustache(s)
braid(s, [(0, .148, 1.68), (0, .160, 1.62), (0, .166, 1.555), (0, .168, 1.49)], .026, "beard")
for sx in (-1, 1):
    braid(s, [(sx * .044, .135, 1.68), (sx * .052, .145, 1.625), (sx * .055, .150, 1.57)], .016, "beard")

# ------------------------------------------------------------------ helms and hoods


def hood(s, mat, color, edge, edge_mat, tip=.05, wide=1.0):
    """Cloth over the head, open at the face, with a cowl on the shoulders."""
    prof = [(.150, .142, 1.792, .030), (.120, .150, 1.796, .036), (.04, .152, 1.800, .036), (-.05, .150, 1.794, .026), (-.115, .122, 1.785, .012), (-.158, .075, 1.775, 0), (-.175 - tip * .5, .018, 1.775 - tip, 0)]

    def at(u, v):
        t = v * (len(prof) - 1)
        i = min(len(prof) - 2, int(t))
        y, r, zc, up = (a + (b - a) * (t - i) for a, b in zip(prof[i], prof[i + 1]))
        b = math.radians(-138 + 276 * u)
        pinch = 1 - .20 * max(0, -math.cos(b)) ** 1.5
        return V((math.sin(b) * r * .92 * wide * pinch, y - .030 * max(0, -math.cos(b)), zc + math.cos(b) * (r + up * max(0, math.cos(b)) ** 3)))
    s.sheet(at, 16, 10, .012, "head", color=color, mat=mat)
    s.tube([at(k / 16, 0) for k in range(17)], .0105, "head", color=edge, mat=edge_mat, seg=6)
    cow = lambda p: blend(p.z, [(1.56, "chest"), (1.66, "neck"), (9, "neck")])  # noqa: E731
    s.loft([{"at": (0, y, z), "rx": a, "ry": b, "side": X, "front": Y, "bones": cow} for z, a, b, y in
        [(1.470, .262, .185, .0), (1.500, .250, .178, .0), (1.555, .185, .150, -.002), (1.605, .125, .122, .0), (1.655, .108, .112, .008), (1.675, .098, .104, .012)]], seg=18, color=color, mat=mat, caps=(False, False), wobble=.012)
    s.loft([{"at": (0, 0, z), "rx": a, "ry": b, "side": X, "front": Y, "bones": "chest"} for z, a, b in [(1.462, .258, .181), (1.460, .270, .193), (1.482, .264, .190), (1.488, .250, .178)]], seg=18, color=edge, mat=edge_mat, caps=(False, False))


def helm_bowl(s, z0, top, mat, color, r=.0, point=.0):
    rows = [(z0, .120 + r, .142 + r), (z0 + .012, .123 + r, .145 + r), (1.86, .121 + r, .143 + r), (1.91, .105 + r, .125 + r), (1.95, .075 + r, .09 + r), (top - .012, .035, .042), (top, .010, .012)]
    if point:
        rows = rows[:-2] + [(top, .038, .046), (top + point * .6, .018, .02), (top + point, .006, .006)]
    s.loft([{"at": (0, .026, z), "rx": a, "ry": b, "side": X, "front": Y, "bones": "head"} for z, a, b in rows], seg=16, color=color, mat=mat, caps=(False, True))


s = part("head_barrow_knight")
helm_bowl(s, 1.70, 1.985, "Plate", WHITE, r=.004)
# Face plate: a stern mask with a glowing slit.
s.sheet(lambda u, v: V((math.sin((u - .5) * 2.7) * (.130 - .018 * (1 - v)), .030 + math.cos((u - .5) * 2.7) * (.158 + .030 * (1 - abs(u - .5) * 2) ** 2 * (1 - abs(v - .45))), 1.668 + .118 * v - .045 * (1 - abs(u - .5) * 2) * (1 - v))), 14, 4, .012, "head", mat="Plate", color=lambda u, v: shade(WHITE, .92))
s.sheet(lambda u, v: V((math.sin((u - .5) * 2.5) * .134, .028 + math.cos((u - .5) * 2.5) * (.160 + .014 * (1 - abs(u - .5) * 2)), 1.822 + .038 * v + .010 * abs(u - .5) * 2)), 14, 1, .020, "head", mat="Plate", color=shade(WHITE, 1.1))
s.sheet(lambda u, v: V((math.sin((u - .5) * 1.75) * .126, .026 + math.cos((u - .5) * 1.75) * .150, 1.788 + .028 * v)), 8, 1, .004, "head", mat="GlowGrave")
s.tube([(0, .030 + .156 * math.cos(math.radians(a)), 1.842 + .152 * math.sin(math.radians(a))) for a in range(12, 172, 16)], .015, "head", mat="Plate", color=shade(WHITE, 1.15))
for i in range(9):  # crest of iron thorns
    a = math.radians(38 + 118 * i / 8)
    d = V((0, math.cos(a), math.sin(a)))
    p = V((0, .030, 1.842)) + d * .155
    s.spike(p, p + d * (.070 + .035 * math.sin(math.pi * i / 8)) + V((0, -.03, 0)), .020, "head", shade(WHITE, .85), mat="Plate", seg=4, flat=.35)
for sx in (-1, 1):
    for k in range(3):
        s.box((sx * (.055 + .018 * k), .176 - .014 * k, 1.722), (.006, .012, .034), color=(.05, .05, .05), bones="head", bevel=0)
    s.ball((sx * .128, .03, 1.80), .020, "head", BRASS, mat="Metal", seg=8, rows=4)
wrap(s, [(1.56, .040), (1.60, .046), (1.66, .040), (1.675, .034)], lambda p: blend(p.z, [(1.57, "chest"), (1.66, "neck")]), mat="Plate", color=shade(WHITE, .8), caps=(False, False))

s = part("head_ogham_seer")
hood(s, "Main", shade(WHITE, .85), LEAF_LIGHT, "Detail")
for i in range(26):  # a wreath of leaves
    a = math.radians(-128 + 256 * i / 25)
    y = .100 - .055 * (i % 3)
    r = .160
    p = V((math.sin(a) * r * .95, y, 1.800 + math.cos(a) * r + .034 * max(0, math.cos(a)) ** 3))
    if p.z < 1.80:
        continue
    d = V((math.sin(a), 0, math.cos(a)))
    s.leaf(p, p + d * .030 + V((s.rng.uniform(-.02, .02), -.085 + .02 * (i % 3), 0)), .026, d, "head", mix(LEAF, LEAF_LIGHT, s.rng.random()), curl=.012)
for sx in (-1, 1):  # young antlers
    base = V((sx * .085, .055, 1.945))
    main = [base, base + V((sx * .035, -.010, .070)), base + V((sx * .085, -.045, .135)), base + V((sx * .105, -.035, .215)), base + V((sx * .095, .0, .285))]
    s.tube(main, [.017, .0145, .012, .009, .003], "head", color=mix(WOOD, BONE, .55), seg=6)
    for k, e in ((1, (.012, .065, .045)), (2, (.065, -.045, .055)), (3, (.045, -.055, .055))):
        s.tube([main[k], main[k] + V((sx * e[0] * .6, e[1] * .6, e[2] * .4)), main[k] + V((sx * e[0], e[1], e[2]))], [.0105, .008, .0025], "head", color=mix(WOOD, BONE, .7), seg=5)
    s.ball(base, .024, "head", LEAF, seg=7, rows=4)

s = part("head_stormcaller")
hood(s, "Trim", shade(WHITE, 1.15), (.72, .80, .90), "Metal", tip=.085, wide=1.03)
rune(s, (0, .158, 1.968), X, V((0, -.55, .83)), .024, "head", "GlowStorm", RUNES[3], r=.0055)
for sx in (-1, 1):
    s.ball((sx * .066, .158, 1.655), .020, "chest", (.75, .82, .92), mat="Metal", seg=8, rows=4)
s.tube([(-.066, .164, 1.650), (-.03, .180, 1.628), (.03, .180, 1.628), (.066, .164, 1.650)], .006, "chest", color=(.75, .82, .92), mat="Metal", seg=5)

s = part("head_circlet")
s.loft([{"at": (0, .026, z), "rx": a, "ry": a * 1.21, "side": X, "front": V((0, .985, -.17 * -1)), "bones": "head"} for z, a in [(1.842, .104), (1.844, .112), (1.858, .112), (1.860, .104)]], seg=18, color=(.80, .80, .78), mat="Metal", caps=(False, False))
s.spike((0, .165, 1.862), (0, .158, 1.915), .017, "head", (.8, .8, .78), mat="Metal", seg=4, flat=.5)
s.ball((0, .172, 1.868), .013, "head", WHITE, mat="GlowStorm", seg=6, rows=4, squash=(1, .7, 1.4))
for sx in (-1, 1):
    s.ball((sx * .058, .145, 1.862), .007, "head", WHITE, mat="GlowStorm", seg=5, rows=3)

s = part("head_jarl_helm")
helm_bowl(s, 1.815, 1.965, "Metal", (.40, .48, .50), point=.11)
s.loft([{"at": (0, .026, z), "rx": a, "ry": a * 1.17, "side": X, "front": Y, "bones": "head"} for z, a in [(1.812, .122), (1.816, .132), (1.848, .132), (1.854, .122)]], seg=16, color=BRASS, mat="Metal", caps=(False, False))
s.loft([{"at": (0, y, z), "rx": a, "ry": .009, "side": X, "front": Y, "bones": "head"} for z, y, a in [(1.835, .180, .020), (1.79, .180, .014), (1.752, .186, .019), (1.735, .186, .009)]], seg=8, color=BRASS, mat="Metal", power=3)
for i in range(8):
    a = 2 * math.pi * (i + .5) / 8
    s.tube([(math.cos(a) * .124 * k, .026 + math.sin(a) * .146 * k, z) for k, z in ((1.02, 1.855), (.90, 1.91), (.62, 1.955), (.30, 1.985))], .006, "head", color=BRASS, mat="Metal", seg=4)
for i in range(15):  # kelp and mail curtain at the back
    a = math.radians(98 + 164 * i / 14)
    d = V((math.sin(a), math.cos(a), 0))
    p = V((d.x * .122, .026 + d.y * .142, 1.825))
    s.spike(p, p + V((d.x * .035, d.y * .03, -.21 * s.rng.uniform(.8, 1.15))), .026, {"head": .6, "neck": .4}, mix((.18, .34, .20), (.42, .56, .24), s.rng.random()), seg=5, flat=.45)
for p, r in (((-.080, .125, 1.885), .015), ((-.098, .100, 1.872), .011), ((-.062, .135, 1.905), .010), ((.10, -.06, 1.90), .014)):
    n = (V(p) - V((0, .026, 1.84))).normalized()
    s.loft([{"at": V(p) + n * h * r, "rx": k * r, "ry": k * r, "up": X, "bones": "head", "color": c} for h, k, c in ((-.3, 1.1, BONE), (.8, .7, BONE), (.8, .5, (.25, .3, .3)))], seg=6, color=BONE)

s = part("head_unwritten_crown")
s.loft([{"at": (0, .024, z), "rx": a, "ry": a * 1.18, "side": X, "front": Y, "bones": "head"} for z, a in [(1.850, .106), (1.853, .118), (1.890, .121), (1.894, .108)]], seg=20, color=GOLD, mat="Metal", caps=(False, False))
for i in range(9):
    a = 2 * math.pi * i / 9 + math.pi / 2
    d = V((math.cos(a), math.sin(a) * 1.18, 0))
    p = V((0, .024, 1.888)) + d * .115
    h = .115 if i == 0 else (.055 if i % 2 else .080)
    s.spike(p, p + d * .022 + V((0, 0, h)), .019, "head", GOLD, mat="Metal", seg=4, flat=.5)
    if i:
        s.ball(p + d * .010 + V((0, 0, -.016)), .008, "head", (.15, .45, .65), seg=6, rows=4)
s.ball((0, .172, 1.880), .017, "head", WHITE, mat="GlowStorm", seg=7, rows=5, squash=(.9, .7, 1.3))

# ------------------------------------------------------------------ outfits
# Barrow Knight: grave-iron plate over dark cloth.
s = part("outfit_barrow_knight")
wrap(s, [(.94, .010), (1.12, .012), (1.34, .012), (1.52, .014), (1.60, .012)], mat="Main", color=GREY)
sleeve(s, [(-.12, .070), (.1, .078), (.5, .072), (.9, .060), (1.1, .060), (1.5, .060), (1.9, .044)], color=GREY)
trousers(s, mat="Main", color=shade(GREY, .8))


def breast(sign):
    def at(u, v):
        a = (u - .5) * 176 + (0 if sign > 0 else 180)
        z = 1.115 + (.405 - .06 * abs(math.cos(math.pi * u)) ** 3 * 0) * v
        neck = .075 * max(0, 1 - abs(u - .5) * 4.2) * v ** 6 if sign > 0 else .03 * max(0, 1 - abs(u - .5) * 4) * v ** 6
        arm_hole = .10 * max(0, abs(u - .5) * 2 - .62) / .38 * v ** 3
        ridge = .020 * max(0, 1 - abs(u - .5) * 9) * math.sin(math.pi * min(1, v * 1.15)) * (1 if sign > 0 else .4)
        swell = .024 * math.sin(math.pi * min(1, v * 1.05)) * (1 if sign > 0 else .4)
        return on_body(a, z - neck - arm_hole, .026 + ridge + swell)
    return at


for sg in (1, -1):
    s.sheet(breast(sg), 18, 8, .012, torso_w, mat="Plate", color=lambda u, v: shade(WHITE, 1.05 - .12 * (abs(u - .5) > .36)))
    s.tube([breast(sg)(k / 18, 1) for k in range(19)], .010, torso_w, mat="Metal", color=BRASS, seg=5)
for k, st in enumerate((RUNES[1], RUNES[0], RUNES[2])):
    x = (k - 1) * .078
    p = breast(1)(.5 + x * 1.35, .60)
    rune(s, p + V((0, .009, 0)), V((1, -x * 2.2, 0)).normalized(), Z, .034, "chest", "GlowGrave", st, r=.0062)
for i in range(4):  # belly lames
    z = 1.105 - i * .034
    wrap(s, [(z - .030, .036 + i * .008), (z - .026, .043 + i * .008), (z + .012, .034 + i * .008), (z + .016, .026 + i * .008)], {"hips": .3 + .2 * i, "spine": .7 - .2 * i}, seg=18, mat="Plate", color=shade(WHITE, .95 + .05 * (i % 2)), caps=(False, False))
belt(s, .965, DARK_LEATHER, None, h=.022, off=.066)
s.ball((0, .218, .972), .036, "hips", BONE, seg=9, rows=6, squash=(1, .7, 1.1))
for sx in (-1, 1):
    s.ball((sx * .013, .241, .978), .010, "hips", (.06, .06, .06), seg=6, rows=4)
s.box((0, .236, .946), (.028, .016, .016), color=shade(BONE, .9), bones="hips", bevel=0)
# Tabard front and back, hip plates.
for sg, bone, z1 in ((1, "robe_f", .36), (-1, "robe_b", .34)):
    s.sheet(lambda u, v, sg=sg, z1=z1: V(((u - .5) * (.20 + .05 * v), sg * (.196 + .055 * v + .010 * math.sin(u * 9)), .955 + (z1 - .955) * v - .05 * (1 - abs(u - .5) * 2) * v ** 4 + .03 * math.sin(u * 17) * v ** 8)), 6, 7, .010, lambda p, b=bone: blend(-p.z, [(-.98, "hips"), (-.86, b), (9, b)]), mat="Main", color=shade(WHITE, .55))
    s.sheet(lambda u, v, sg=sg, z1=z1: V(((u - .5) * (.20 + .05 * v) * .30, sg * (.206 + .055 * v), .945 + (z1 + .06 - .945) * v)), 2, 6, .006, lambda p, b=bone: blend(-p.z, [(-.98, "hips"), (-.86, b), (9, b)]), mat="Trim")
for n, f, sx in SIDES:
    th, sn = "thigh_" + n, "shin_" + n
    for i in range(3):
        z = .945 - i * .075
        s.sheet(lambda u, v, z=z, i=i: f(V((.152 * math.sin(math.radians(18 + 130 * u)) + .068 + .014 * i, .165 * math.cos(math.radians(18 + 130 * u)), z - .105 * v)) + V((.020 * v, 0, 0))), 9, 2, .010, {"hips": .55 - .2 * i, th: .45 + .2 * i}, mat="Plate", color=shade(WHITE, 1.05 - .06 * i))
    # Thigh, knee and shin plates.
    s.sheet(lambda u, v: f(V((.120 + .012 * v, .028, 0)) + V((math.sin(math.radians(-100 + 200 * u)) * (.104 - .012 * v), math.cos(math.radians(-100 + 200 * u)) * (.118 - .012 * v), .80 - .20 * v))), 9, 3, .010, th, mat="Plate")
    k0 = f(V((.135, .052, .535)))
    s.ball(k0 + V((0, .040, 0)), .072, {th: .5, sn: .5}, WHITE, mat="Plate", seg=11, rows=7, squash=(1.05, .85, 1.0))
    s.spike(k0 + V((0, .085, .0)), k0 + V((0, .150, .030)), .028, {th: .5, sn: .5}, shade(WHITE, 1.1), mat="Plate", seg=4, flat=.8)
    s.sheet(lambda u, v: f(V((.140 + .015 * v, .012 - .030 * v, 0)) + V((math.sin(math.radians(-165 + 330 * u)) * (.092 - .024 * v), math.cos(math.radians(-165 + 330 * u)) * (.104 - .026 * v) + .014 * max(0, 1 - abs(u - .5) * 8), .475 - .335 * v))), 14, 4, .010, sn, mat="Plate")
    s.loft([{"at": f(V((.155, y, z))), "rx": a, "ry": b, "side": X, "front": Z, "bones": "foot_" + n} for y, z, a, b in
        [(-.108, .066, .046, .048), (-.085, .072, .064, .070), (-.02, .082, .069, .080), (.05, .072, .072, .068), (.12, .054, .072, .051), (.18, .044, .052, .038), (.225, .036, .020, .018)]], seg=10, color=shade(WHITE, .9), mat="Plate", power=2.6)
    for y, z in ((.03, .150), (.075, .130), (.12, .107)):
        s.loft([{"at": f(V((.155, y + d, z - .055 + e))), "rx": .077, "ry": .058 + e, "side": X, "front": V((0, .35, .94)), "bones": "foot_" + n} for d, e in ((-.016, .004), (.016, 0))], seg=10, color=shade(WHITE, 1.05), mat="Plate")
    # Shoulder plates: a big bell and two lames.
    for i, (r, h, k) in enumerate(((.150, .050, 1.0), (.140, -.020, .9), (.126, -.085, .85))):
        ax = V((.60 + .14 * i, 0, .80 - .16 * i)).normalized()
        c = SH + V((.030 + .022 * i, 0, h))
        side = Y.cross(ax).normalized()
        s.loft([{"at": f(c + ax * d), "rx": q * r, "ry": q * r * 1.06, "side": f(side), "front": Y, "bones": "pauldron_" + n, "color": cc, } for d, q, cc in
            ((-.050, 1.03, shade(WHITE, 1.15)), (-.038, 1.05, shade(WHITE, 1.15)), (-.024, .99, shade(WHITE, k)), (.018, .88, shade(WHITE, k)), (.052, .62, shade(WHITE, k)), (.070, .28, shade(WHITE, k)))], seg=14, mat="Plate", caps=(False, True))
        for a in (-60, -20, 20, 60):
            t = math.radians(a)
            s.ball(f(c + ax * -.030 + side * (math.cos(t) * r * 1.03) + Y * (math.sin(t) * r * 1.09)), .0105, "pauldron_" + n, BRASS, mat="Metal", seg=5, rows=2)
    for i in range(3):
        b0 = SH + V((.055 + .030 * i, .055 - .055 * i, .118 - .018 * i))
        s.spike(f(b0), f(b0 + V((.035 + .02 * i, 0, .095 - .02 * i))), .020, "pauldron_" + n, shade(WHITE, .9), mat="Plate", seg=5, flat=.9)
    # Arm plates.
    s.loft([{"at": f(along(t)), "rx": r, "ry": r * 1.06, "up": Y, "bones": "upper_" + n} for t, r in ((.40, .078), (.42, .087), (.80, .076), (.82, .068))], seg=12, mat="Plate")
    s.ball(f(EL + V((.012, -.022, 0))), .066, {"upper_" + n: .5, "fore_" + n: .5}, WHITE, mat="Plate", seg=10, rows=6)
    s.spike(f(EL + V((.03, -.06, .0))), f(EL + V((.07, -.135, .035))), .026, {"upper_" + n: .5, "fore_" + n: .5}, shade(WHITE, 1.1), mat="Plate", seg=4)
    s.loft([{"at": f(along(t)), "rx": r, "ry": r * 1.05, "up": Y, "bones": "fore_" + n, "color": c} for t, r, c in ((1.20, .078, WHITE), (1.23, .088, shade(WHITE, 1.1)), (1.30, .080, WHITE), (1.72, .062, WHITE), (1.90, .074, shade(WHITE, 1.1)), (1.98, .080, WHITE), (1.985, .055, WHITE))], seg=12, mat="Plate")
hands(s, "Plate", shade(WHITE, .88))
cape(s, .42, .33, mat="Main", tears=.09, color=shade(WHITE, .55))

# Ogham Seer: layered green robe, a mantle of leaves, sling stones at the belt.
s = part("outfit_ogham_seer")
wrap(s, [(.94, .016), (1.12, .020), (1.34, .020), (1.50, .022), (1.585, .016)], mat="Main")
trousers(s, slim=.80)
boots(s, .33, color=(.34, .24, .15), cuff=LEAF, buckles=None)
skirt(s, 1.05, .17, .150, hem=LEAF_LIGHT, hem_mat="Detail", off=.026, tears=.05, split=.030)
skirt(s, 1.06, .62, .105, mat="Trim", off=.040, tears=.16, color=shade(WHITE, 1.25), split=.10, pleats=7, drop=-.06)
sleeve(s, [(1.05, .054), (1.5, .054), (1.98, .038)], mat="Skin")
for i in range(5):
    t = 1.38 + i * .115
    sleeve(s, [(t - .04, .060 - .004 * i), (t - .035, .065 - .004 * i), (t + .06, .062 - .004 * i), (t + .065, .056 - .004 * i)], mat="Detail", color=shade(LINEN, 1 - .1 * (i % 2)), seg=10)
sleeve(s, [(-.10, .080), (.15, .092), (.6, .094), (1.0, .104), (1.35, .126), (1.42, .130), (1.41, .116), (1.05, .092)], mat="Main")
sleeve(s, [(1.33, .128), (1.34, .136), (1.42, .140), (1.43, .130)], mat="Detail", color=LEAF_LIGHT)
hands(s)
for row, (z, off, ln, cnt) in enumerate(((1.44, .034, .145, 24), (1.505, .036, .125, 21), (1.555, .034, .105, 17))):
    for i in range(cnt):
        a = 360 * (i + .5 * (row % 2)) / cnt
        p = on_body(a, z, off)
        o = V((p.x, p.y, 0)).normalized()
        q = p + o * .055 + V((0, 0, -ln * s.rng.uniform(.85, 1.15)))
        s.leaf(p + V((0, 0, .02)), q, .040, o, "chest", mix(LEAF, LEAF_LIGHT, s.rng.random() * .8 + .06 * row), curl=.016)
wrap(s, [(1.020, .036), (1.026, .048), (1.046, .048), (1.052, .036)], "hips", color=ROPE)
wrap(s, [(1.050, .034), (1.056, .046), (1.074, .046), (1.080, .034)], "hips", color=shade(ROPE, .85))
for x, ln in ((.035, .26), (.060, .20)):
    s.tube([(x, .188, 1.03), (x * 1.2, .205, .95), (x * 1.4, .225, 1.03 - ln)], .010, "robe_f", color=ROPE, seg=5)
    s.ball((x * 1.4, .225, 1.02 - ln), .017, "robe_f", STONE, seg=7, rows=4)
bag = V((-.215, .070, .945))
s.ball(bag, .080, {"hips": .7, "thigh_l": .3}, LEATHER, seg=10, rows=7, squash=(.75, 1, 1.0))
s.loft([{"at": bag + V((0, 0, z)), "rx": a * .8, "ry": a, "side": X, "front": Y, "bones": {"hips": .7, "thigh_l": .3}} for z, a in ((.060, .040), (.070, .034), (.095, .050))], seg=9, color=shade(LEATHER, .8), caps=(True, False))
for i, (x, y) in enumerate(((0, .012), (-.018, -.014), (.016, -.012))):
    s.ball(bag + V((x, y, .092)), .022, {"hips": .7, "thigh_l": .3}, shade(STONE, .9 + .1 * i), seg=7, rows=5)
for i in range(4):  # ogham tally sticks
    p = V((.185 + .012 * i, .085 - .036 * i, .985))
    s.box(p + V((.018, 0, -.07)), (.013, .024, .165), color=mix(WOOD, BONE, .35 + .1 * i), bones={"hips": .6, "thigh_r": .4}, bevel=.3)
    for k in range(4):
        s.box(p + V((.026, 0, -.02 - .028 * k)), (.004, .020 if k % 2 else .012, .005), color=(.16, .10, .06), bones={"hips": .6, "thigh_r": .4}, bevel=0)

# Stormcaller: a split long coat, a wave of cloth over one shoulder, silver and storm-glass.
s = part("outfit_stormcaller")
SILVER = (.76, .83, .92)
wrap(s, [(.94, .014), (1.12, .016), (1.34, .018), (1.50, .020), (1.585, .014)], mat="Main")
trousers(s, color=(.17, .20, .28), slim=.82)
boots(s, .43, color=(.16, .17, .22), cuff=SILVER, buckles=SILVER)
skirt(s, 1.05, .23, .175, hem=SILVER, hem_mat="Metal", off=.022, split=.085, pleats=6, drop=.10)
sleeve(s, [(-.10, .078), (.15, .086), (.6, .080), (1.0, .070), (1.3, .074), (1.40, .078)], mat="Main")
sleeve(s, [(1.24, .076), (1.26, .086), (1.86, .072), (1.95, .080), (1.96, .060)], mat="Trim", color=shade(WHITE, 1.3))
for t, r in ((1.27, .090), (1.92, .083)):
    sleeve(s, [(t - .03, r - .008), (t - .025, r), (t + .025, r), (t + .03, r - .008)], mat="Metal", color=SILVER)
hands(s, "Detail", (.20, .22, .30))
s.sheet(lambda u, v: on_body(-20 + 40 * u, 1.10 + .30 * v, .026), 4, 6, .006, torso_w, mat="Trim", color=shade(WHITE, 1.3))
bolt = [(-3, 1.345), (8, 1.310), (-6, 1.285), (8, 1.215), (-5, 1.185), (3, 1.115)]
s.tube([on_body(a, z, .036) for a, z in bolt], [.004, .0095, .0095, .0095, .0095, .003], torso_w, mat="GlowStorm", seg=5)
for sg in (-1, 1):
    s.tube([on_body(sg * a, z, .032) for a, z in ((20, 1.10), (20, 1.25), (22, 1.40))], .0085, torso_w, color=SILVER, mat="Metal", seg=5)
belt(s, 1.045, (.15, .16, .22), SILVER, h=.040, off=.030)
s.ball((0, .176, 1.045), .017, "hips", WHITE, mat="GlowStorm", seg=7, rows=5, squash=(1, .7, 1.2))
s.sheet(lambda u, v: V(((u - .5) * 1.0, 0, 0)) * (.10 + .03 * v) + V((.075, .186 + .055 * v, 1.02 - .48 * v - .05 * (u - .5))), 4, 6, .009, lambda p: blend(-p.z, [(-1.04, "hips"), (-.9, "robe_f"), (9, "robe_f")]), mat="Trim", color=shade(WHITE, 1.5))
# Wave-crest mantle: lapped sheets that curl up over the right shoulder.
for i in range(4):
    def crest(u, v, i=i):
        a = -65 + 235 * u
        p = on_body(a, 1.545 - .010 * i, .048 + .006 * i)
        o = V((math.sin(math.radians(a)), math.cos(math.radians(a)) * .8, 0))
        k = max(0, math.sin(math.radians(a)))
        return p + o * (.055 + .125 * k) * v + V((0, 0, (-.13 - .05 * i + .035 * k) * v + .085 * k * (v ** 4) * (1 - .25 * i)))
    s.sheet(crest, 14, 4, .010, lambda p: {"chest": .75, "pauldron_r": .25} if p.x > .1 else {"chest": 1.0}, mat="Main" if i % 2 else "Trim", color=shade(WHITE, 1.25 if i % 2 == 0 else 1.0))
    s.tube([crest(k / 14, 1) for k in range(15)], .0065, lambda p: {"chest": .75, "pauldron_r": .25} if p.x > .1 else {"chest": 1.0}, color=SILVER, mat="Metal", seg=4)
for i, (x, y, z, h) in enumerate(((.285, .0, 1.575, .16), (.255, .070, 1.570, .12), (.262, -.070, 1.568, .13))):
    s.loft([{"at": V((x, y, z)) + V((.35, y * 1.5, 1)).normalized() * d, "rx": r, "ry": r, "up": Y, "bones": "pauldron_r"} for d, r in ((-.03, .010), (.02, .022), (h * .6, .017), (h, .002))], seg=5, mat="GlowStorm")
cape(s, .50, .27, mat="Trim", color=shade(WHITE, 1.2), hem=SILVER, hem_mat="Metal")

# Traveller's Garb.
s = part("outfit_traveller")
wrap(s, [(.94, .012), (1.12, .014), (1.34, .016), (1.50, .018), (1.585, .012)], mat="Main")
trousers(s)
boots(s, .37)
skirt(s, 1.05, .70, .085, hem=LINEN, hem_mat="Detail", off=.018, split=.03)
sleeve(s, [(-.10, .076), (.15, .086), (.8, .072), (1.0, .070), (1.3, .070), (1.5, .062)], mat="Main")
sleeve(s, [(1.3, .062), (1.32, .070), (1.86, .056), (1.88, .046)], mat="Detail", color=LEATHER)
hands(s)
belt(s)
strap = [on_body(a, z, .026) for a, z in ((-62, 1.50), (-40, 1.42), (-14, 1.32), (12, 1.22), (38, 1.13), (70, 1.05))]
s.tube(strap, .020, torso_w, color=DARK_LEATHER, seg=6, flat=.4)
s.box((.225, .02, .955), (.075, .17, .15), color=LEATHER, bones={"hips": .7, "thigh_r": .3}, taper=.9)
s.box((.245, .02, .995), (.060, .175, .075), color=shade(LEATHER, .75), bones={"hips": .7, "thigh_r": .3})
s.ball((.278, .02, .965), .011, {"hips": .7, "thigh_r": .3}, BRASS, mat="Metal", seg=6, rows=3)
wrap(s, [(1.505, .040), (1.545, .046), (1.60, .036), (1.64, .034)], "chest", mat="Trim", caps=(False, False))
s.ball((-.06, .165, 1.545), .024, "chest", BRASS, mat="Metal", seg=9, rows=4)
cape(s, .55, .30, mat="Trim")

# Wreckwalker Gear: driftwood, rope and barnacles.
s = part("outfit_wreckwalker")
wrap(s, [(.94, .012), (1.12, .014), (1.34, .016), (1.50, .018), (1.585, .012)], mat="Main")
trousers(s, color=(.24, .27, .30))
boots(s, .47, color=(.22, .18, .16), cuff=shade(LEATHER, .8), wide=1.08)
skirt(s, 1.05, .74, .080, off=.018, tears=.13)
wrap(s, [(1.000, .024), (1.010, .034), (1.115, .030), (1.125, .020)], {"hips": .7, "spine": .3}, mat="Trim", color=shade(WHITE, 1.2))
s.sheet(lambda u, v: V((-.10 + (u - .5) * (.10 + .04 * v), .172 + .05 * v, 1.02 - .40 * v + .04 * u * v)), 3, 5, .009, lambda p: blend(-p.z, [(-1.04, "hips"), (-.9, "robe_f"), (9, "robe_f")]), mat="Trim", color=shade(WHITE, 1.2))
sleeve(s, [(-.10, .074), (.15, .084), (.55, .080), (.62, .086), (.64, .074)], mat="Main")
sleeve(s, [(.6, .064), (1.0, .056), (1.3, .062), (1.95, .040)], mat="Skin")
for i in range(6):
    t = 1.42 + i * .085
    sleeve(s, [(t - .035, .060 - .003 * i), (t - .02, .069 - .003 * i), (t + .02, .069 - .003 * i), (t + .035, .060 - .003 * i)], mat="Detail", color=shade(ROPE, 1 - .12 * (i % 2)), seg=9)
hands(s)
for turn_, off in ((0, .030), (1, .034), (2, .030)):
    pts = [on_body(-90 + 360 * k / 24, 1.29 + .17 * math.sin(2 * math.pi * k / 24 - .4) + .030 * turn_, off) for k in range(25)]
    s.tube(pts, .0145, torso_w, color=shade(ROPE, .85 + .1 * turn_), seg=6, caps=False)
for n, f, sx in SIDES:
    for i in range(4):
        c = SH + V((.075 + .012 * i, .10 - .066 * i, .085 - .020 * abs(i - 1.5)))
        tilt = Matrix.Rotation(math.radians((24 + 4 * i) * sx), 3, "Y") @ Matrix.Rotation(math.radians(4 * (i - 1.5) * sx), 3, "Z")
        s.box(f(c), (.27 - .02 * (i % 2), .060, .030), axes=tilt, color=shade(DRIFTWOOD, .85 + .08 * ((i * 3) % 4)), bones="pauldron_" + n, bevel=.35)
        s.ball(f(c + V((.085, 0, -.022))), .010, "pauldron_" + n, (.35, .30, .28), mat="Metal", seg=5, rows=3)
    s.tube([f(SH + V((.03, .13, .10))), f(SH + V((.04, .0, .125))), f(SH + V((.03, -.13, .10)))], .014, "pauldron_" + n, color=ROPE, seg=6)
    for p, r in (((.13, .07, .065), .024), ((.16, .035, .045), .017), ((.12, .10, .055), .014)):
        q = f(SH + V(p))
        s.loft([{"at": q + V((.35 * sx * h * r, 0, h * r)), "rx": k * r, "ry": k * r, "side": X, "front": Y, "bones": "pauldron_" + n, "color": c} for h, k, c in ((-.5, 1.1, BONE), (.8, .7, BONE), (.75, .5, (.25, .3, .3)))], seg=7, color=BONE)
s.ball((.20, .085, .97), .042, {"hips": .7, "thigh_r": .3}, (.35, .62, .58), seg=9, rows=6)

# Rune-Gnawed Mantle: a robe under tattered strips and half-eaten runes.
s = part("outfit_rune_mantle")
wrap(s, [(.94, .014), (1.12, .018), (1.34, .020), (1.50, .022), (1.585, .016)], mat="Main")
trousers(s, slim=.80)
boots(s, .32, color=(.22, .17, .22), cuff=(.32, .24, .34), buckles=None)
skirt(s, 1.05, .19, .150, off=.024, tears=.20, pleats=8)
sleeve(s, [(1.05, .054), (1.5, .054), (1.98, .038)], mat="Skin")
sleeve(s, [(-.10, .080), (.15, .090), (.7, .090), (1.2, .106), (1.62, .132), (1.60, .118), (1.2, .092)], mat="Main")
hands(s)
belt(s, 1.045, (.24, .16, .26), None)
rune(s, (0, .180, 1.045), X, Z, .030, "hips", "GlowRune", RUNES[1], r=.0055)
for row, (z, off, ln, cnt) in enumerate(((1.50, .032, .40, 17), (1.56, .032, .24, 15))):
    for i in range(cnt):
        a = 360 * (i + .5 * row) / cnt
        o = V((math.sin(math.radians(a)), math.cos(math.radians(a)), 0))
        k = ln * s.rng.uniform(.6, 1.15)
        half = 360 / cnt * .56

        def strip(u, v, a=a, k=k, z=z, off=off, half=half, o=o):
            w = half * (1 - .55 * v ** 2)
            zz = z - k * v - .03 * v * abs(u - .5)
            return on_body(a + (u - .5) * 2 * w, max(zz, .95), off + .035 * v) + o * .03 * v
        s.sheet(strip, 2, 4, .008, torso_w, mat="Trim", color=shade(WHITE, s.rng.uniform(.85, 1.3)))
for i, (a, z) in enumerate(((-24, 1.40), (4, 1.33), (27, 1.42), (-14, 1.22), (17, 1.20))):
    p = on_body(a, z, .082)
    rune(s, p, V((math.cos(math.radians(a)), -math.sin(math.radians(a)), 0)), Z, .030, "chest" if z > 1.3 else "spine", "GlowRune", RUNES[i % 4][:2 + i % 2], r=.006)
wrap(s, [(1.55, .044), (1.60, .052), (1.655, .058), (1.66, .046)], {"chest": .7, "neck": .3}, mat="Trim", caps=(False, False))
for n, f, sx in SIDES:
    for i in range(5):
        b0 = f(SH + V((.02 + .02 * (i % 2), .10 - .05 * i, .075)))
        s.spike(b0, b0 + V((sx * .10, .02 - .012 * i, .055 + .02 * (i % 2))), .019, "pauldron_" + n, BONE, seg=5, flat=.8, bend=(0, 0, .02))
cape(s, .30, .30, mat="Trim", tears=.17, color=shade(WHITE, .95))

# Barrow King's Hauberk: mail to the knee, gold, a fur-collared cloak.
s = part("outfit_king_hauberk")


def mail(u, v):
    return shade(IRON, .82 + .22 * ((int(u * 28) + int(v * 40)) % 2))


wrap(s, [(1.585, .016), (1.50, .022)], mat="Metal", color=IRON)
s.sheet(lambda u, v: on_body(360 * u, .96 + .56 * v, .020), 28, 11, .008, torso_w, mat="Metal", color=mail)
g0 = girth(1.02)
skirt(s, 1.05, .56, .110, mat="Metal", color=mail, off=.020, split=.02, pleats=5, hem=GOLD, hem_mat="Metal")
trousers(s, color=(.20, .22, .28))
boots(s, .42, color=(.20, .16, .15), cuff=FUR if (FUR := (.46, .40, .36)) else LEATHER, buckles=GOLD)
sleeve(s, [(-.10, .078), (.15, .088), (.5, .084), (.86, .088), (.88, .074)], mat="Metal", color=shade(IRON, .95))
sleeve(s, [(.82, .086), (.83, .094), (.90, .094), (.91, .084)], mat="Metal", color=GOLD)
sleeve(s, [(.8, .064), (1.0, .062), (1.3, .062), (1.5, .058)], mat="Main")
sleeve(s, [(1.3, .062), (1.32, .072), (1.86, .058), (1.90, .066), (1.91, .046)], mat="Detail", color=DARK_LEATHER)
for t, r in ((1.36, .076), (1.60, .070), (1.86, .067)):
    sleeve(s, [(t - .025, r - .008), (t - .02, r), (t + .02, r), (t + .025, r - .008)], mat="Metal", color=GOLD)
hands(s)
s.sheet(lambda u, v: V(((u - .5) * (.19 + .05 * v), .176 + .080 * v + .008 * math.sin(u * 9), 1.02 - .52 * v - .04 * (1 - abs(u - .5) * 2) * v ** 3)), 6, 6, .010, lambda p: blend(-p.z, [(-1.04, "hips"), (-.9, "robe_f"), (9, "robe_f")]), mat="Main")
s.sheet(lambda u, v: on_body(-26 + 52 * u, 1.09 + .40 * v, .030), 6, 6, .008, torso_w, mat="Main")
rune(s, on_body(0, 1.31, .042), X, Z, .085, "chest", "Metal", [((0, -1), (0, 1)), ((-.7, .4), (0, 1)), ((.7, .4), (0, 1)), ((-.7, -.4), (0, .2)), ((.7, -.4), (0, .2))], r=.010)
belt(s, 1.045, DARK_LEATHER, GOLD, h=.042, off=.034)
for row, (z, off, ln, cnt) in enumerate(((1.50, .046, .120, 24), (1.555, .044, .110, 20), (1.605, .040, .085, 15))):
    for i in range(cnt):
        a = 360 * (i + .5 * (row % 2)) / cnt
        p = on_body(a, z, off)
        o = V((p.x, p.y, 0)).normalized()
        s.spike(p - o * .03 + V((0, 0, .02)), p + o * .050 + V((0, 0, -ln * s.rng.uniform(.8, 1.2))), .034, "chest", mix((.42, .37, .34), (.80, .76, .70), s.rng.random() * .5 + .16 * row), seg=4, flat=.6, bend=o * .022)
for sx in (-1, 1):
    s.ball((sx * .105, .190, 1.50), .030, "chest", GOLD, mat="Metal", seg=10, rows=4)
s.tube([(-.105, .200, 1.49), (-.04, .222, 1.455), (.04, .222, 1.455), (.105, .200, 1.49)], .009, "chest", color=GOLD, mat="Metal", seg=5)
cape(s, .16, .37, mat="Trim", hem=GOLD, hem_mat="Metal")

# ------------------------------------------------------------------ weapons (the grip points forward, +Y)
G = PALM


def pole(s, y0, y1, r, color, mat="Detail", bend=.010, seg=8):
    n = 9
    s.loft([{"at": G + V((bend * math.sin(k * 1.7), y0 + (y1 - y0) * k / n, bend * math.cos(k * 1.3))), "rx": r * (1.05 - .15 * k / n), "ry": r * (1.05 - .15 * k / n), "side": X, "front": Z, "bones": "weapon"} for k in range(n + 1)], seg=seg, color=color, mat=mat)


def ring(s, y, r, h, color, mat="Metal", c=None, seg=9):
    c = c or G
    s.loft([{"at": c + V((0, y + d, 0)), "rx": q, "ry": q, "side": X, "front": Z, "bones": "weapon"} for d, q in ((-h - .004, r * .85), (-h, r), (h, r), (h + .004, r * .85))], seg=seg, color=color, mat=mat)


def sword(s, rows, mat, color, edge):
    """Blade rows: (distance along, half width up, half width down, half thickness)."""
    for sx in (-1, 1):
        for a, b in zip(rows, rows[1:]):
            q = []
            for y, up, dn, t in (a, b):
                q.append([s.point(G + V((0, y, up)), "weapon"), s.point(G + V((sx * t, y, up * .62)), "weapon"), s.point(G + V((sx * t * .55, y, (up - dn) * .5)), "weapon"), s.point(G + V((sx * t, y, -dn * .62)), "weapon"), s.point(G + V((0, y, -dn)), "weapon")])
            for i in range(4):
                s.face([q[0][i], q[1][i], q[1][i + 1], q[0][i + 1]][::sx], edge if i in (0, 3) else color, mat)


s = part("weapon_barrow_knight")
sword(s, [(.17, .045, .045, .015), (.22, .060, .060, .016), (.45, .054, .054, .015), (.95, .050, .050, .013), (1.22, .048, .048, .011), (1.40, .003, .003, .002)], "Weapon", (.52, .60, .58), (.88, .96, .92))
for k in range(5):
    for sx in (-1, 1):
        rune(s, G + V((sx * .0125, .36 + k * .13, 0)), Z, Y, .026, "weapon", "GlowGrave", RUNES[k % 4], r=.0042)
s.loft([{"at": G + V((0, y, z)), "rx": a, "ry": b, "side": X, "front": Y, "bones": "weapon"} for z, y, a, b in [(-.175, .185, .010, .010), (-.150, .165, .020, .022), (-.05, .145, .022, .024), (0, .142, .030, .032), (.05, .145, .022, .024), (.150, .165, .020, .022), (.175, .185, .010, .010)]], seg=8, color=(.36, .40, .40), mat="Metal")
s.loft([{"at": G + V((0, y, 0)), "rx": .0155, "ry": .0185, "side": X, "front": Z, "bones": "weapon"} for y in (-.25, -.1, .05, .14)], seg=8, color=DARK_LEATHER)
for y in (-.21, -.13, -.05, .05, .11):
    ring(s, y, .021, .006, LEATHER, "Detail")
s.ball(G + V((0, -.275, 0)), .036, "weapon", (.36, .40, .40), mat="Metal", seg=9, rows=6)
s.ball(G + V((0, -.275, 0)), .024, "weapon", WHITE, mat="GlowGrave", seg=7, rows=5, squash=(1.65, .8, .8))

s = part("weapon_wreck_cleaver")
sword(s, [(.12, .030, .040, .015), (.18, .070, .100, .017), (.55, .075, .150, .017), (.95, .080, .185, .015), (1.10, .078, .165, .014), (1.20, .020, .085, .010)], "Weapon", (.46, .50, .52), (.80, .84, .86))
for y, z in ((.32, .02), (.52, .03), (.98, .02)):
    for sx in (-1, 1):
        s.ball(G + V((sx * .014, y, z)), .017, "weapon", (.30, .28, .27), mat="Metal", seg=6, rows=3)
s.loft([{"at": G + V((0, y, 0)), "rx": r, "ry": r * 1.15, "side": X, "front": Z, "bones": "weapon"} for y, r in ((-.27, .024), (-.24, .021), (0, .020), (.10, .024), (.14, .030))], seg=8, color=DRIFTWOOD)
for y in (-.18, -.14, -.02, .02, .06, .115):
    ring(s, y, .027, .012, shade(ROPE, .9), "Detail")
for y, z, r in ((.70, -.115, .018), (.74, -.095, .013), (.80, -.13, .015)):
    s.loft([{"at": G + V((.014 + h * r, y, z)), "rx": k * r, "ry": k * r, "side": Y, "front": Z, "bones": "weapon", "color": c} for h, k, c in ((-.3, 1.1, BONE), (.8, .7, BONE), (.75, .5, (.25, .3, .3)))], seg=6, color=BONE)

s = part("weapon_tide_greatsword")
sword(s, [(.17, .035, .035, .015), (.24, .075, .055, .016), (.40, .048, .060, .015), (.60, .066, .046, .014), (.80, .044, .060, .013), (1.02, .060, .042, .012), (1.22, .038, .046, .010), (1.42, .004, .004, .002)], "Weapon", (.20, .66, .70), (.72, 1.0, .98))
s.tube([G + V((0, .20 + .10 * k, .012 * math.sin(k * 1.6))) for k in range(12)], [.021] * 10 + [.016, .004], "weapon", mat="GlowStorm", seg=4, flat=.35)
s.tube([G + V((0, y, z)) for y, z in ((.235, -.165), (.185, -.140), (.150, -.07), (.142, 0), (.150, .07), (.185, .140), (.235, .165))], [.006, .017, .021, .028, .021, .017, .006], "weapon", color=GOLD, mat="Metal", seg=8)
s.loft([{"at": G + V((0, y, 0)), "rx": .0155, "ry": .0185, "side": X, "front": Z, "bones": "weapon"} for y in (-.25, .14)], seg=8, color=(.18, .30, .36))
for y in (-.2, -.13, -.05, .05, .11):
    ring(s, y, .021, .006, GOLD)
s.ball(G + V((0, -.28, 0)), .034, "weapon", (.75, .95, .95), mat="Metal", seg=9, rows=6)

s = part("weapon_ogham_seer")
pole(s, -.92, .92, .018, WOOD, bend=.014)
for k in range(9):
    s.box(G + V((0, .24 + k * .055, .016)), (.040 if k % 3 else .026, .008, .012), color=(.95, .90, .62), bones="weapon", bevel=0)
top = G + V((0, .92, 0))
for a in range(3):
    t = 2 * math.pi * a / 3
    d = V((math.cos(t), 0, math.sin(t)))
    s.tube([top + V((0, -.03, 0)), top + d * .060 + V((0, .05, 0)), top + d * .082 + V((0, .13, 0)), top + d * .045 + V((0, .215, 0)), top + d * .012 + V((0, .25, 0))], [.014, .013, .011, .008, .003], "weapon", color=mix(WOOD, BONE, .25), seg=6)
    for k in range(2):
        p = top + d * (.074 - .02 * k) + V((0, .10 + .08 * k, 0))
        s.leaf(p, p + d * .075 + V((0, .045, .02 * (k - .5))), .020, d.cross(Y), "weapon", mix(LEAF, LEAF_LIGHT, k), curl=.006)
s.ball(top + V((0, .115, 0)), .046, "weapon", WHITE, mat="FocusLeaf", seg=9, rows=7, squash=(1, 1.1, 1))
for y in (-.10, .10, .86):
    ring(s, y, .025, .012, LINEN if y < .5 else BRASS, "Detail" if y < .5 else "Metal")
s.tube([G + V((.02, .84, -.01)), G + V((.035, .80, -.06)), G + V((.035, .80, -.13))], .005, "weapon", color=ROPE, seg=4)
s.ball(G + V((.035, .80, -.145)), .019, "weapon", STONE, seg=7, rows=5)

s = part("weapon_stormcaller")
pole(s, -.92, .90, .0165, (.34, .40, .52), "Metal", bend=.003)
top = G + V((0, .90, 0))
for sg in (-1, 1):
    s.tube([top + V((0, -.06, 0)), top + V((0, .02, sg * .070)), top + V((0, .12, sg * .098)), top + V((0, .215, sg * .070)), top + V((0, .29, sg * .085))], [.013, .014, .012, .009, .002], "weapon", color=(.76, .83, .92), mat="Metal", seg=6)
for i, (d, h, r) in enumerate((((0, 0, 0), .20, .032), ((.034, 0, .020), .12, .017), ((-.034, 0, .016), .13, .017), ((0, 0, -.040), .11, .016))):
    c = top + V(d) + V((0, .015, 0))
    s.loft([{"at": c + V((d[0] * k * .6, h * k, d[2] * k * .6)), "rx": r * q, "ry": r * q, "side": X, "front": Z, "bones": "weapon"} for k, q in ((0, .35), (.35, 1), (.75, .75), (1.1, .04))], seg=5, mat="FocusStorm")
for y in (-.88, -.09, .09, .60, .84):
    ring(s, y, .023, .010, (.76, .83, .92))
s.tube([G + V((.017 * math.cos(k * .9), .20 + k * .035, .017 * math.sin(k * .9))) for k in range(12)], .0045, "weapon", mat="GlowStorm", seg=4)

s = part("weapon_witchbone_staff")
pole(s, -.92, .97, .017, shade(BONE, .9), bend=.012)
for y in (-.55, -.25, .30, .55, .78):
    s.ball(G + V((0, y, 0)), .025, "weapon", BONE, seg=8, rows=5, squash=(1, .8, 1))
top = G + V((0, .96, 0))  # a beast skull that looks down at whoever holds it
s.ball(top + V((0, .02, 0)), .066, "weapon", BONE, seg=11, rows=8, squash=(.85, 1.0, .95), axis=(0, 1, 0))
s.loft([{"at": top + V((0, y, z)), "rx": a, "ry": b, "side": X, "front": Y, "bones": "weapon"} for z, y, a, b in ((-.03, .0, .045, .045), (-.085, -.012, .034, .032), (-.135, -.022, .026, .022), (-.150, -.024, .012, .012))], seg=9, color=shade(BONE, .95))
for sx in (-1, 1):
    s.ball(top + V((sx * .030, .022, -.056)), .0165, "weapon", WHITE, mat="FocusRune", seg=7, rows=5)
    s.tube([top + V((sx * .045, .045, .005)), top + V((sx * .100, .085, .02)), top + V((sx * .135, .15, .0)), top + V((sx * .120, .225, -.03))], [.017, .014, .010, .002], "weapon", color=shade(BONE, .8), seg=6)
    s.spike(top + V((sx * .010, .30 - .30, -.145)), top + V((sx * .012, -.055, -.150)), .007, "weapon", BONE, seg=4)
for i in range(3):
    s.tube([G + V((0, .86, -.02)), G + V((.02 * (i - 1), .80, -.05)), G + V((.03 * (i - 1), .74 - .03 * i, -.10))], .004, "weapon", color=(.35, .2, .4), seg=4)
    s.ball(G + V((.03 * (i - 1), .73 - .03 * i, -.105)), .012, "weapon", mix(BONE, (.6, .3, .9), i / 2), seg=6, rows=4)

s = part("weapon_unwritten_staff")
pole(s, -.92, .86, .018, (.17, .19, .24), "Metal", bend=.0)
top = G + V((0, 1.06, 0))
s.tube([top + V((0, .135 * math.sin(2 * math.pi * k / 22), .135 * math.cos(2 * math.pi * k / 22))) for k in range(23)], .0125, "weapon", color=GOLD, mat="Metal", seg=6, caps=False)
s.loft([{"at": top + V((0, y, 0)), "rx": a, "ry": b, "side": X, "front": Z, "bones": "weapon"} for y, a, b in ((-.105, .002, .004), (-.05, .016, .034), (.05, .018, .040), (.19, .001, .003))], seg=6, mat="FocusStorm")
s.tube([G + V((0, .84, 0)), top + V((0, -.135, 0))], [.026, .018], "weapon", color=GOLD, mat="Metal", seg=8)
for k in range(8):
    t = 2 * math.pi * k / 8
    d = V((0, math.sin(t), math.cos(t)))
    s.spike(top + d * .140, top + d * .178, .012, "weapon", GOLD, mat="Metal", seg=4)
for k in range(5):
    rune(s, G + V((.018, .22 + .12 * k, 0)), Z, Y, .024, "weapon", "GlowStorm", RUNES[k % 4], r=.0042)
for y in (-.88, -.10, .10, .82):
    ring(s, y, .026, .011, GOLD)

total = 0
for name, sc in parts.items():
    used = [m for m in MATS if m in set(sc.mats)]
    me = sc.build(name, arm, {m: MATS[m] for m in used}, patchy=.018)
    n = sum(len(p.vertices) - 2 for p in me.data.polygons)
    total += n
    print(f"{name:24s} triangles {n:6d}  materials {len(used)}")
print("all parts", total)

# ------------------------------------------------------------------ movement
m = Mover(arm)


def plus(a, b):
    out = dict(a)
    for n, v in b.items():
        w = tuple(a.get(n, (0,) * len(v)))
        w += (0,) * (len(v) - len(w))
        out[n] = tuple(x + y for x, y in zip(w, tuple(v) + (0,) * (len(w) - len(v))))
    return out


def put(a, b):
    """Like plus, but replaces."""
    return {**a, **b}


def finish(p):
    """Shoulder plates take a third of the arm's swing (kept in the game's cloth-free bones)."""
    return p


# Hands are placed in metres on the resting body, and move with the chest.
STANCE = {
    "sword": {"move": (0, 0, -.045), "hips": (3, 0, 14), "spine": (-4, 0, -4), "chest": (-5, 0, -4), "neck": (3, 0, -2), "head": (4, 0, -4),
        "reach_r": (.27, .25, 1.13), "point": (.36, -.30, .88), "grip": (-.17,), "reach_l": (-.1, .3, 1.0), "foot_l": (.15, 0, 0, -.02), "foot_r": (-.14, 0, 0, .04)},
    "staff": {"move": (0, 0, -.025), "hips": (2, 0, 8), "spine": (-2, 0, -2), "chest": (-3, 0, -4), "neck": (2, 0, 0), "head": (3, 0, -2),
        "reach_r": (.40, .22, 1.20), "point": (.02, .10, 1.0), "reach_l": (-.36, .13, 1.06), "foot_l": (.10, 0, 0, -.01), "foot_r": (-.10, 0, 0, .02)},
}
TAU = 2 * math.pi


def idle(stance):
    g = STANCE[stance]

    def at(t):
        a, b = math.sin(TAU * t), math.sin(TAU * t - .9)
        return plus(g, {"move": (.008 * a, 0, -.007 - .007 * b), "spine": (1.2 * b, 0, 0), "chest": (2 * b, 0, 1.2 * a), "head": (-1.5 * b, 0, -3 * a), "reach_r": (0, .004 * a, .008 * b), "point": (.015 * a, .02 * b, 0),
            "reach_l": (0, .006 * a, .010 * b), "robe_f": (1.5 * b, 0, 0), "robe_b": (-1.5 * b, 0, 0)})
    return at


STEP = .86  # how far a foot travels while it is on the ground, in metres
CONTACT = .30  # the share of the run each foot is down; both feet are in the air in between
# The run suits a speed of STEP / (CONTACT * its length): the game stretches it to fit.


def run(stance, dx, dy):
    g = STANCE[stance]
    fwd = dy > 0
    kick, trail = (.36, 16) if stance == "sword" else (.13, 24)  # a robe hides a high heel

    def at(t):
        s1, c1 = math.sin(TAU * t), math.cos(TAU * t)
        bob = math.cos(2 * TAU * (t - .40))
        p = {"move": (0, .02 * dy, -.085 + .034 * bob), "hips": (-10 * dy, 5 * dx, 10 * c1 * dy), "spine": (-4 * dy, 3 * dx, -6 * c1 * dy), "chest": (-6 * dy, 2 * dx, -9 * c1 * dy),
            "neck": (7 * dy, -3 * dx, 2 * c1), "head": (9 * dy, -5 * dx, 3 * c1), "robe_f": (12 * max(dy, 0) + 8 * abs(s1) - 6 * max(-dy, 0), -5 * dx, 0), "robe_b": (-trail * max(dy, 0) - 8 * abs(s1) + 6 * max(-dy, 0), -5 * dx, 0)}
        for n, o in (("r", 0), ("l", .5)):
            u = (t + o) % 1
            if u < CONTACT:
                k = u / CONTACT
                go, z = .36 - STEP * k, .07 * max(0, k - .55) / .45
                r = (-42 * max(0, k - .5) / .5 + 14 * max(0, .2 - k) / .2) if fwd else (10 * max(0, k - .7) / .3 - 14 * max(0, .2 - k) / .2)
            else:
                k = (u - CONTACT) / (1 - CONTACT)
                e = k * k * (3 - 2 * k)
                go = .36 - STEP + STEP * e
                z = .07 * (1 - k) + (kick if fwd else .16) * math.sin(math.pi * min(1, k * 1.05) ** .8) * (1 - .35 * k)
                r = (-42 * (1 - k) - 34 * math.sin(math.pi * k) * (1 - k) + 14 * k) if fwd else (-18 * math.sin(math.pi * k))
            side = (-.03 if n == "r" else .03) * (1 if dx == 0 else 0)
            p["foot_" + n] = (go * dy - .02 + (.06 if n == "l" else -.06) * abs(dx), max(z, 0), r if dx == 0 else r * .3, .75 * (go + .07) * dx + side)
        sw = -c1 * (1 if dx == 0 else .4)
        if stance == "sword":
            p.update({"reach_r": (.27, .19 + .05 * sw, 1.08 + .015 * bob), "point": (.30 + .05 * sw, -.42, .86), "grip": (-.17,), "reach_l": g["reach_l"]})
        else:
            p.update({"reach_r": (.37, .17 + .11 * sw, 1.10 + .015 * bob), "point": (.03, .55 - .10 * sw, .80), "reach_l": (-.31, .13 - .24 * sw, 1.08 + .07 * max(0, -sw))})
        return p
    return at


def seq(stance, points):
    """Poses are given as changes to the stance."""
    g = STANCE[stance]
    return keys([(t, put(g, {k: v for k, v in p.items()}) if p else g) for t, p in points])


def twist(z, lean=0.0, drop=0.0, fwd=0.0, head=None):
    """Turn the whole trunk: hips lead, chest goes furthest, eyes stay on the target."""
    return {"move": (0, fwd, -.045 - drop), "hips": (lean * .3, 0, z * .35), "spine": (lean * .3, 0, z * .3), "chest": (lean * .4, 0, z * .35), "neck": (-lean * .4, 0, -z * .35), "head": (-lean * .5, 0, -z * .5 if head is None else head)}


for st, tag in (("sword", "sword"), ("staff", "staff")):
    m.clip(tag + "_idle", 3.0, idle(st), step=6)
    L = .60
    m.clip(tag + "_run_f", L, run(st, 0, 1))
    m.clip(tag + "_run_b", L, run(st, 0, -1))
    m.clip(tag + "_run_r", L, run(st, 1, 0))
    m.clip(tag + "_run_l", L, run(st, -1, 0))

S = "sword"
air_legs = {"foot_l": (.12, .20, -25, 0), "foot_r": (-.16, .12, -40, .02), "robe_f": (16, 0, 0), "robe_b": (-20, 0, 0)}
m.clip("sword_air", .8, seq(S, [(0, {**air_legs, "move": (0, 0, .02), "reach_r": (.26, .22, 1.16)}), (.5, {**air_legs, "foot_l": (.10, .16, -20, 0), "move": (0, 0, .02), "reach_r": (.27, .22, 1.20)}), (1, {**air_legs, "move": (0, 0, .02), "reach_r": (.26, .22, 1.16)})]), step=6)
m.clip("staff_air", .8, seq("staff", [(0, {**air_legs, "move": (0, 0, .02), "reach_l": (-.44, .06, 1.32)}), (.5, {**air_legs, "foot_l": (.10, .16, -20, 0), "move": (0, 0, .02), "reach_l": (-.46, .05, 1.38)}), (1, {**air_legs, "move": (0, 0, .02), "reach_l": (-.44, .06, 1.32)})]), step=6)

# Barrow Knight: two-handed cuts. The game's damage lands at once, so the cut comes early.
m.clip("sword_swing_a", .62, seq(S, [(0, {}), (.12, {**twist(-34, 6), "reach_r": (.33, .10, 1.42), "point": (.55, -.55, .62)}), (.30, {**twist(22, -14, .05, .08), "reach_r": (.06, .42, 1.18), "point": (-.35, .92, -.10)}),
    (.42, {**twist(38, -12, .05, .08), "reach_r": (-.14, .34, 1.08), "point": (-.95, .20, -.20)}), (.62, {**twist(34, -8, .03, .06), "reach_r": (-.15, .31, 1.09), "point": (-.96, -.05, -.10)}), (1, {})]), step=1)
m.clip("sword_swing_b", .62, seq(S, [(0, {}), (.12, {**twist(36, 0), "reach_r": (-.10, .26, 1.24), "point": (-.85, -.35, .35)}), (.30, {**twist(-14, -10, .05, .08), "reach_r": (.12, .44, 1.20), "point": (.15, .98, .05)}),
    (.42, {**twist(-34, -4, .03, .06), "reach_r": (.34, .28, 1.30), "point": (.90, .15, .35)}), (.62, {**twist(-30, 0, .02, .04), "reach_r": (.35, .25, 1.31), "point": (.85, -.10, .45)}), (1, {})]), step=1)
m.clip("sword_slam", .80, seq(S, [(0, {}), (.16, {**twist(-6, 20, -.05), "reach_r": (.10, .10, 1.86), "point": (.05, -.75, .60), "grip": (-.17,)}), (.34, {**twist(4, -44, .16, .12), "reach_r": (.06, .44, 1.16), "point": (0, .98, -.02), "foot_l": (.26, 0, 0, -.02)}),
    (.62, {**twist(4, -42, .16, .12), "reach_r": (.06, .43, 1.15), "point": (0, .98, -.04), "foot_l": (.26, 0, 0, -.02)}), (1, {})]), step=1)
m.clip("sword_guard", .75, seq(S, [(0, {}), (.18, {**twist(-10, -6, .08), "reach_r": (.24, .40, 1.44), "point": (-1, .10, -.10), "grip": (.34,)}), (.65, {**twist(-10, -8, .09), "reach_r": (.24, .39, 1.42), "point": (-1, .10, -.10), "grip": (.34,)}), (1, {"grip": (-.17,)})]))
hold = {**twist(0, 8, -.02), "reach_r": (.08, .30, 1.30), "point": (0, .05, 1), "grip": (-.17,), "head": (6, 0, 0)}
m.clip("sword_cast", 1.2, lambda t: plus(put(STANCE[S], hold), {"reach_r": (0, 0, .015 * math.sin(TAU * t)), "chest": (1.5 * math.sin(TAU * t), 0, 0)}), step=4)

S = "staff"
m.clip("staff_thrust", .55, seq(S, [(0, {}), (.14, {**twist(-26, 4), "reach_r": (.38, .02, 1.36), "point": (.10, .45, .88)}), (.32, {**twist(20, -10, .03, .09), "reach_r": (.20, .58, 1.36), "point": (-.02, .97, .28), "reach_l": (-.40, -.06, 1.16)}), (.55, {**twist(18, -9, .03, .08), "reach_r": (.21, .56, 1.35), "point": (-.02, .95, .32), "reach_l": (-.40, -.05, 1.15)}), (1, {})]), step=1)
m.clip("staff_throw", .55, seq(S, [(0, {}), (.14, {**twist(38, 6), "reach_l": (-.42, -.22, 1.60), "reach_r": (.38, .28, 1.22)}), (.32, {**twist(-24, -12, .04, .09), "reach_l": (-.10, .60, 1.40), "reach_r": (.44, .06, 1.16)}), (.50, {**twist(-28, -14, .04, .08), "reach_l": (.04, .50, 1.18), "reach_r": (.44, .05, 1.15)}), (1, {})]), step=1)
m.clip("staff_slam", .75, seq(S, [(0, {}), (.18, {**twist(0, 14, -.05), "reach_r": (.30, .22, 1.74), "point": (.02, .02, 1), "reach_l": (-.40, .10, 1.62)}), (.34, {**twist(0, -18, .10, .02), "reach_r": (.28, .34, 1.02), "point": (0, .08, 1), "reach_l": (-.46, .26, 1.10)}), (.62, {**twist(0, -16, .10, .02), "reach_r": (.28, .34, 1.03), "point": (0, .08, 1), "reach_l": (-.47, .24, 1.12)}), (1, {})]), step=1)
m.clip("staff_guard", .75, seq(S, [(0, {}), (.18, {**twist(0, -8, .05), "reach_r": (.10, .38, 1.34), "point": (-.60, .12, .79), "reach_l": (-.16, .36, 1.42)}), (.65, {**twist(0, -9, .06), "reach_r": (.10, .37, 1.33), "point": (-.60, .12, .79), "reach_l": (-.16, .35, 1.41)}), (1, {})]))
m.clip("staff_cast", 1.2, lambda t: plus(put(STANCE["staff"], {**twist(-10, 9, -.03), "reach_r": (.34, .30, 1.52), "point": (-.06, .22, .97), "reach_l": (-.30, .46, 1.40), "head": (6, 0, 6)}),
    {"reach_r": (0, 0, .018 * math.sin(TAU * t)), "reach_l": (.03 * math.cos(TAU * t), 0, .03 * math.sin(TAU * t)), "chest": (1.5 * math.sin(TAU * t), 0, 0), "point": (.03 * math.sin(TAU * t), .03 * math.cos(TAU * t), 0)}), step=4)


# Both: knocked down, and resting on one knee.
def fall(t):
    g = {"move": (0, 0, -.04), "reach_r": (.34, .26, 1.10), "point": (.1, .8, .5), "reach_l": (-.36, .20, 1.10)}
    legs = [(0, (0, 0, 0), (0, 0, 0)), (.35, (26, 0, 0), (-40, 0, 0)), (.75, (12, 0, 0), (-30, 0, 0)), (1, (8, 0, 0), (-14, 0, 0))]
    body = keys([(0, g), (.35, {"move": (0, -.10, -.25), "hips": (22, 0, -8), "spine": (12, 0, 0), "chest": (14, 0, -6), "head": (14, 0, 0), "reach_r": (.46, .20, 1.30), "point": (.4, .6, .7), "reach_l": (-.50, .18, 1.36)}),
        (.85, {"move": (0, -.34, -.80), "hips": (86, 0, 6), "spine": (3, 0, 0), "chest": (4, 0, 0), "head": (6, 0, 14), "reach_r": (.62, .05, 1.28), "point": (.5, .15, .7), "reach_l": (-.62, .02, 1.36)}),
        (1, {"move": (0, -.36, -.815), "hips": (87, 0, 6), "spine": (3, 0, 0), "chest": (4, 0, 0), "head": (6, 0, 20), "reach_r": (.62, .0, 1.26), "point": (.5, .10, .7), "reach_l": (-.62, -.02, 1.34)})])(t)
    leg = keys([(a, {"thigh": b, "shin": c}) for a, b, c in legs])(t)
    return {**body, "thigh_l": plus(leg, {"thigh": (0, 8, 0)})["thigh"], "shin_l": leg["shin"], "thigh_r": plus(leg, {"thigh": (-6, -8, 0)})["thigh"], "shin_r": leg["shin"]}


m.clip("death", .85, fall, step=1)
kneel = {"move": (0, -.03, -.44), "hips": (-6, 0, 10), "spine": (-6, 0, 0), "chest": (-6, 0, -4), "neck": (-4, 0, 0), "head": (-10, 0, 0), "foot_l": (.24, 0, 0, -.03), "foot_r": (-.30, .03, -62, .01), "robe_f": (30, 0, 0), "robe_b": (-14, 0, 0), "reach_l": (-.12, .34, 1.02)}
for tag, extra in (("sword", {"reach_r": (.12, .40, 1.28), "point": (0, .10, -1), "grip": (.12,)}), ("staff", {"reach_r": (.32, .30, 1.36), "point": (0, .12, 1)})):
    pose = {**kneel, **extra}
    m.clip(tag + "_rest", 3.0, lambda t, pose=pose: plus(pose, {"chest": (2 * math.sin(TAU * t), 0, 0), "move": (0, 0, .005 * math.sin(TAU * t - .8))}), step=6)

out = sys.argv[-1] if sys.argv[-1].endswith(".glb") else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models", "heroes.glb")
export(os.path.abspath(out))
print("wrote", os.path.abspath(out), os.path.getsize(out) // 1024, "KB")
