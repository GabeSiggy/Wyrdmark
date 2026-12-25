"""Builds Morrigh the Rune-Eater: a starved witch who floats, with a jaw that opens far too wide.

    python tools/blender/morrigh.py [output.glb]

"Main" is her robe, coloured by the game. "Eyes" and "Maw" glow, and the game turns them up while she
devours. rune_1 to rune_6 are the stolen runes; the game takes them off her and circles them around her.
Her hands point along +Y at rest, so "point" in a pose is where her fingers go.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import figure  # noqa: E402
from figure import *  # noqa: E402,F403

from kit import Mover, export, keys, material, mix, paint, shade, skeleton  # noqa: E402

SKIN = paint(.60, .60, .54, "hide")
SKULL = paint(.80, .76, .64, "bone")
HAIR = paint(.62, .62, .68, "hairy")
GUM = paint(.30, .08, .16, "hide")
STONE = paint(.42, .42, .46, "stone")
FEATHER = paint(.13, .11, .17, "hairy")
OLD_GOLD = paint(.62, .50, .26, "iron")

figure.empty_scene()
figure.fit(shoulder=(.165, .0, 1.50), elbow=(.36, -.10, 1.20), wrist=(.44, .10, .90),
    torso=[(.90, .115, .095, 0), (1.0, .112, .092, 0), (1.10, .098, .082, .0), (1.20, .098, .084, .0), (1.32, .125, .102, -.004), (1.44, .150, .108, -.012), (1.53, .130, .092, -.014), (1.58, .066, .060, .0)])
from figure import EL, SH  # noqa: E402

b = figure.body_bones()
for n in list(b):
    if n.startswith(("cape_", "braid_", "hair_", "robe_", "thigh", "shin", "foot", "beard", "weapon")):
        del b[n]
b["neck"] = ("chest", (0, .0, 1.55), (0, .06, 1.66))
b["head"] = ("neck", (0, .06, 1.66), (0, .06, 1.95))
b["jaw"] = ("head", (0, .055, 1.715), (0, .18, 1.66))
for k, (x, y) in {"f": (0, 1), "b": (0, -1), "r": (1, 0), "l": (-1, 0)}.items():
    d = V((x, y, 0))
    pts = [V((0, 0, z)) + d * r for z, r in ((1.02, .09), (.78, .16), (.52, .22), (.24, .27))]
    for i in range(3):
        b[f"robe_{k}{i + 1}"] = (f"robe_{k}{i}" if i else "hips", pts[i], pts[i + 1])
for k, x in (("r", .11), ("l", -.11), ("b", 0)):
    y = -.10 if k == "b" else -.05
    pts = [V((x * (1 + .25 * i), y - .035 * i, 1.72 - .19 * i)) for i in range(4)]
    for i in range(3):
        b[f"hair_{k}{i + 1}"] = (f"hair_{k}{i}" if i else "head", pts[i], pts[i + 1])
hand_bones(b, "r", "l")
arm = skeleton("Morrigh", b)
MATS = {
    "Main": material("Main"), "Detail": material("Detail"), "Metal": material("Metal", rough=.5, metal=.4),
    "Eyes": material("Eyes", (.85, .4, 1), glow=(.85, .4, 1), paint=False), "Maw": material("Maw", (.85, .4, 1), glow=(.85, .4, 1), paint=False),
}


def robe_w(p):
    """Cloth below the waist follows the nearest two of the four robe chains."""
    a = math.atan2(p.x, p.y)
    k = min(1.0, max(0.0, (1.04 - p.z) / .10))
    out = {"hips": 1 - k}
    low = blend(-p.z, [(-1.0, 1), (-.80, 1), (-.72, 2), (-.56, 2), (-.46, 3), (9, 3)])
    for name, at in (("f", 0), ("r", math.pi / 2), ("b", math.pi), ("l", -math.pi / 2)):
        d = abs((a - at + math.pi) % (2 * math.pi) - math.pi)
        near = max(0.0, 1 - d / (math.pi / 2))
        for i, q in low.items():
            if near * q > 0:
                out[f"robe_{name}{i}"] = out.get(f"robe_{name}{i}", 0) + near * q * k
    return out


s = part("body")
# Starved body: ribs and collarbones show above the wrapped robe.
wrap(s, [(.90, -.006), (1.0, .0), (1.10, .0), (1.20, .0), (1.32, .0), (1.44, .0), (1.53, .0), (1.585, .0)], color=SKIN, mat="Detail", seg=16)
s.loft([{"at": (0, y, z), "rx": r, "ry": r * 1.05, "side": X, "front": Y, "bones": w} for z, y, r, w in ((1.55, -.004, .058, "chest"), (1.60, .02, .038, "neck"), (1.66, .05, .036, "neck"), (1.72, .055, .044, "head"))], seg=10, color=shade(SKIN, .85))
for sx in (-1, 1):
    for i in range(4):
        s.tube([on_body(sx * a, 1.475 - i * .043 - .010 * (a / 60), .002) for a in (14, 34, 56, 78)], [.009, .011, .010, .006], "chest", color=shade(SKULL, .92), seg=5)
    s.tube([(sx * .022, .062, 1.550), (sx * .075, .066, 1.556), (sx * .135, .03, 1.565)], [.010, .013, .013], "chest", color=SKULL, seg=6)
    s.tube([(sx * .020, .042 + .004 * i, 1.57 + .035 * i) for i in range(4)], .009, {"neck": .7, "chest": .3}, color=shade(SKIN, .95), seg=4)
s.tube([on_body(0, z, .004) for z in (1.53, 1.45, 1.36)], .011, "chest", color=SKULL, seg=5)
wrap(s, [(1.375, .003), (1.37, .014), (1.30, .016), (1.20, .014), (1.10, .014), (1.00, .018), (.96, .02)], mat="Main", seg=18)
for z0, tilt, c in ((1.28, .022, .62), (1.20, -.018, .75), (1.12, .020, .62)):  # wrapped bandage cloth
    s.sheet(lambda u, v: on_body(360 * u, z0 + tilt * math.sin(2 * math.pi * u + 1) + .036 * (v - .5), .024), 22, 1, .008, torso_w, color=shade(WHITE, c), mat="Main")
s.sheet(lambda u, v: on_body(112 + 136 * u, 1.35 + .20 * v + .02 * math.sin(u * 14) * (1 - v), .018), 8, 4, .010, "chest", color=shade(WHITE, .55), mat="Main")
belt(s, 1.03, color=(.20, .13, .16), buckle=None, h=.022, off=.026)
s.box(on_body(0, 1.03, .034), (.060, .020, .060), color=OLD_GOLD, bones="hips", mat="Metal", bevel=.5)
s.ball(on_body(0, 1.03, .046), .015, "hips", WHITE, mat="Eyes", seg=8, rows=5)
# Bones and small skulls strung from the belt.
for a, ln in ((-44, .13), (-22, .19), (30, .16), (56, .12)):
    p = on_body(a, 1.02, .040)
    s.tube([p, p - Z * ln], .004, "robe_f1", color=shade(ROPE, .6), seg=4)
    if abs(a) < 40:
        s.ball(p - Z * (ln + .022), .026, "robe_f1", SKULL, seg=8, rows=6, squash=(.85, 1, 1))
        for e in (-1, 1):
            s.ball(p - Z * (ln + .020) + V((e * .010, .022, 0)), .007, "robe_f1", (.12, .08, .10), seg=5, rows=3)
    else:
        s.spike(p - Z * ln, p - Z * (ln + .10) + V((.01, 0, 0)), .012, "robe_f1", SKULL, seg=5)

# Shoulders: a ragged mantle of raven feathers.
for row, (n, z, off, ln) in enumerate(((22, 1.500, .030, .17), (20, 1.535, .026, .14), (16, 1.570, .014, .11))):
    for i in range(n):
        a = -165 + 330 * (i + .5 * (row % 2)) / n + 0
        if abs(a) < 24 + 6 * row:
            continue
        d = V((math.sin(math.radians(a)), math.cos(math.radians(a)), 0))
        p = on_body(a, z, off) + V((d.x * .045 * (1 - row * .3), 0, 0))
        side = "r" if d.x > 0 else "l"
        w = {"chest": 1 - .45 * abs(d.x), "pauldron_" + side: .45 * abs(d.x)}
        s.leaf(p, p + d * (.075 + .03 * abs(d.x)) + Z * -ln * s.rng.uniform(.85, 1.15), .026, d + Z * .6, w, shade(FEATHER, s.rng.uniform(.8, 1.7)), curl=.008)
for sx in (-1, 1):  # quills that stand up behind her neck
    for i in range(5):
        a = math.radians(sx * (108 + 15 * i))
        p = V((math.sin(a) * .085, math.cos(a) * .072 - .01, 1.545))
        s.leaf(p, p + V((math.sin(a) * .13, -.05, .23 - .022 * i)), .024, V((-math.sin(a), 1, .2)), "chest", shade(FEATHER, 1.0 + .35 * (i % 2)))

# Arms: too long, all bone and sinew, in torn sleeves.
sleeve(s, [(-.04, .040), (.08, .043), (.3, .034), (.7, .026), (.94, .027), (1.04, .030), (1.25, .029), (1.6, .022), (1.96, .017)], mat="Detail", color=SKIN, seg=9)
for n, f, sx in SIDES:
    ax = {"upper_" + n: 1.0}
    s.ball(f(EL + V((.004, -.012, 0))), .030, arm_w(n), shade(SKULL, .95), seg=7, rows=5)

    def torn_sleeve(u, v, f=f):
        a = 2 * math.pi * u
        t = .02 + v * (.92 + .28 * abs(math.sin(a * 2.5 + 1)) * v)
        c = along(t)
        r = .054 + .052 * v ** 1.4
        return f(c + X * (.8 * r * math.cos(a)) + Y * (r * math.sin(a)) + Z * (.55 * r * math.cos(a) - .05 * v * v))
    s.sheet(torn_sleeve, 14, 5, .008, arm_w(n), mat="Main", color=lambda u, v: shade(WHITE, 1 - .35 * v))
    for t, c in ((1.30, OLD_GOLD), (1.37, shade(OLD_GOLD, .8)), (1.80, OLD_GOLD)):
        sleeve(s, [(t - .022, .024), (t - .018, .035), (t + .018, .035), (t + .022, .024)], mat="Metal", color=c, seg=9, only=n)
    open_hand(s, n, SKIN, shade(SKULL, .95), claws=(.16, .12, .16))

# Robe: a torn skirt, then long loose strips over and under it. Nothing below: she floats.
s = part("robe")


def flare(a, v, off, torn):
    z = 1.03 - v * (.70 + torn)
    r = .118 + off + .20 * min(1, v * 1.1) ** .8 - .05 * v * v
    wave = 1 + (.02 + .07 * v) * math.sin(a * 7)
    return V((math.sin(a) * r * wave, math.cos(a) * r * .88 * wave - .06 * v * v, z))


s.sheet(lambda u, v: flare(2 * math.pi * u, v, 0, -.14 + .26 * abs(math.sin(u * math.pi * 5 + .4)) ** 2), 40, 8, .008, robe_w, mat="Main", color=lambda u, v: shade(WHITE, .92 - .42 * v), under=(.30, .26, .30))
for i in range(15):
    a0 = 2 * math.pi * (i + .3 * s.rng.random()) / 15
    long = s.rng.uniform(.84, 1.22)
    wide = s.rng.uniform(.13, .22)
    c = s.rng.uniform(.55, 1.05)

    def strip(u, v, a0=a0, long=long, wide=wide):
        w = wide * (1 - .55 * v) * (u - .5) * 2
        p = flare(a0 + w + .10 * math.sin(v * 5 + a0 * 3), v * long * .92, .018 + .012 * math.sin(v * 7 + a0), .12)
        return p + V((0, 0, .06 * v * math.sin(u * 5 + a0)))
    s.sheet(strip, 3, 7, .007, robe_w, mat="Main", color=lambda u, v, c=c: shade(WHITE, c * (1 - .4 * v)), under=(.28, .24, .28))
for i in range(6):  # stolen runes stitched on the longest strips
    a = 2 * math.pi * (i + .5) / 6
    p = flare(a, .45 + .1 * (i % 2), .040, 0)
    d = V((math.cos(a), -math.sin(a), 0))
    rune(s, p, d, Z, .034, robe_w, "Eyes", figure.RUNES[i % 4], r=.0045)

# Head: a skull with skin stretched over it, a deep cowl and long grey hair.
s = part("face")
HB = "head"
cx = .07
s.loft([{"at": (0, y, z), "rx": a, "ry": c, "side": X, "front": Y, "bones": HB} for z, y, a, c in
    ((1.735, cx + .030, .050, .066), (1.755, cx + .030, .062, .080), (1.785, cx + .024, .072, .088), (1.815, cx + .014, .074, .094), (1.85, cx + .004, .080, .104), (1.90, cx - .004, .084, .108), (1.94, cx - .010, .070, .090), (1.965, cx - .014, .036, .046))], seg=18, color=SKULL, power=2.2)
for sx in (-1, 1):
    s.ball((sx * .034, cx + .094, 1.822), .025, HB, (.10, .06, .12), seg=9, rows=6, squash=(1, .55, .95))  # sockets
    s.ball((sx * .034, cx + .105, 1.820), .0125, HB, WHITE, mat="Eyes", seg=8, rows=5)
    s.tube([(sx * .008, cx + .114, 1.838), (sx * .036, cx + .114, 1.856), (sx * .066, cx + .088, 1.852)], [.008, .011, .007], HB, color=shade(SKULL, 1.05), seg=5)
    s.tube([(sx * .028, cx + .108, 1.786), (sx * .054, cx + .088, 1.792), (sx * .074, cx + .04, 1.800)], [.007, .012, .008], HB, color=shade(SKULL, 1.05), seg=5)
    s.ball((sx * .008, cx + .112, 1.787), .0085, HB, (.12, .07, .12), seg=5, rows=4, squash=(.7, .6, 1.4))
for i in range(9):  # upper teeth
    a = math.radians(-64 + 16 * i)
    p = V((math.sin(a) * .048, cx + .030 + math.cos(a) * .066, 1.742))
    s.spike(p, p - Z * (.030 if i in (2, 6) else .020), .0075, HB, BONE, seg=4, flat=.7)
# The jaw hangs on its own bone. A glow waits in the throat.
s.ball((0, cx + .010, 1.722), .040, HB, WHITE, mat="Maw", seg=10, rows=6, squash=(1, 1, .6))
JB = "jaw"
jaw = [(math.sin(math.radians(a)) * .058, cx - .002 + math.cos(math.radians(a)) * .092, 1.700 + .034 * (abs(a) / 100) ** 3) for a in range(-100, 101, 20)]
s.tube(jaw, [.010, .012, .013, .014, .016, .019, .016, .014, .013, .012, .010], JB, color=SKULL, seg=6)
s.sheet(lambda u, v: V(((u - .5) * .096 * (1 - .25 * v), cx + .008 + .074 * v, 1.694 - .006 * math.sin(math.pi * u))), 4, 3, .010, JB, color=GUM, under=shade(SKIN, .8))
for i in range(9):
    a = math.radians(-64 + 16 * i)
    p = V((math.sin(a) * .054, cx + math.cos(a) * .084, 1.708))
    s.spike(p, p + Z * (.030 if i in (1, 7) else .019), .0070, JB, BONE, seg=4, flat=.7)
for sx in (-1, 1):  # skin strings from cheek to jaw
    for y in (.030, .055):
        s.tube([(sx * .066, cx + y, 1.775), (sx * .060, cx + y, 1.735), (sx * .055, cx + y - .005, 1.700)], [.006, .004, .006], {HB: .5, JB: .5}, color=shade(SKIN, .8), seg=4)
s.spike((0, cx + .094, 1.692), (0, cx + .100, 1.640), .014, JB, SKULL, seg=5)


def cowl(u, v):
    """A hood open at the front, pulled to a drooping point behind."""
    a = math.radians(-128 + 256 * u) + math.pi   # around the vertical, opening forward
    k = v
    r = .128 - .010 * k + .060 * max(0, 1 - k / .30) ** 1.5   # it spreads where it meets her shoulders
    if k < .62:
        z = 1.575 + .325 * k / .62 + (.030 * math.sin(u * 40) if k == 0 else 0)
        rr = r + .012 * math.sin(math.pi * k)
    else:
        t = (k - .62) / .38
        z = 1.90 + .10 * math.sin(t * math.pi / 2)
        rr = r * math.cos(t * math.pi / 2 * .97)
    fwd = .040 * max(0, abs(u - .5) * 2 - .8) * 5
    return V((math.sin(a) * rr * .94, cx - .028 + math.cos(a) * rr * 1.08 + fwd * (1 if k < .62 else math.cos((k - .62) / .38 * 1.5)), z))


s.sheet(cowl, 22, 11, .012, lambda p: blend(p.z, [(1.60, "chest"), (1.70, HB), (9, HB)]), mat="Main", color=shade(WHITE, .62), under=(.16, .12, .18))
# A crown of thin bones tied over the hood.
s.tube([(math.sin(math.radians(a)) * .128, cx - .022 + math.cos(math.radians(a)) * .134, 1.895 + .012 * math.cos(math.radians(a))) for a in range(-180, 181, 18)], .009, HB, color=OLD_GOLD, mat="Metal", seg=6, caps=False)
for a, ln in ((0, .20), (-24, .16), (24, .16), (-50, .23), (50, .23), (-80, .15), (80, .15), (-112, .11), (112, .11)):
    d = V((math.sin(math.radians(a)), math.cos(math.radians(a)), 0))
    p = V((d.x * .130, cx - .022 + d.y * .136, 1.888))
    s.spike(p - Z * .012, p + d * (.045 + .02 * abs(d.x)) + Z * ln, .014, HB, shade(SKULL, s.rng.uniform(.9, 1.1)), seg=5, flat=.75, bend=d * .028)
rune(s, (0, cx + .124, 1.905), X, Z, .016, HB, "Eyes", figure.RUNES[2], r=.0035)
for k, x, n in (("r", .098, 7), ("l", -.098, 7), ("b", 0, 0)):  # hair out of the hood, down past her waist
    sx = 1 if x > 0 else -1

    def hw(p, k=k):
        return blend(-p.z, [(-1.74, HB), (-1.66, f"hair_{k}1"), (-1.54, f"hair_{k}1"), (-1.47, f"hair_{k}2"), (-1.35, f"hair_{k}2"), (-1.28, f"hair_{k}3"), (9, f"hair_{k}3")])
    for i in range(n):
        p = V((x + sx * .006 * (i % 3), cx + .050 - .026 * i, 1.80 - .010 * (i % 2)))
        ln = .62 * s.rng.uniform(.75, 1.15)
        pts = [p + V((sx * (.022 * t + .012 * math.sin(t * 6 + i)), -.012 * t + .012 * math.sin(t * 5 + i * 2), -ln * t)) for t in (0, .2, .4, .6, .8, 1)]
        s.tube(pts, [.013, .016, .015, .012, .008, .001], hw, color=shade(HAIR, s.rng.uniform(.65, 1.1)), seg=5, flat=.6)

# Stolen runes, each a chip of carved stone.
for i in range(6):
    s = part(f"rune_{i + 1}")
    q = [(-.62, -.9), (.45, -1.0), (.70, -.25), (.52, .85), (-.12, 1.06), (-.72, .55)]
    c = .075 * (1 + .12 * math.sin(i * 2.1))
    turn_ = i * 1.05
    pts = [V((x * math.cos(turn_ * .2) * c, 0, z * c)) for x, z in q]
    front, back_ = ([s.point(p + Y * y, "root") for p in pts] for y in (.016, -.016))
    s.face(front[::-1], STONE, "Detail")
    s.face(back_, STONE, "Detail")
    for j in range(6):
        s.face([front[j], front[(j + 1) % 6], back_[(j + 1) % 6], back_[j]], shade(STONE, .8), "Detail")
    for y in (.018, -.018):
        rune(s, (0, y, 0), X, Z, .046, "root", "Eyes", figure.RUNES[i % 4], r=.0075)

figure.build_parts(arm, MATS)

# ------------------------------------------------------------------ movement
m = Mover(arm, palm=.0)
REST = {"move": (0, 0, 0), "hips": (6, 0, 0), "spine": (-8, 0, 0), "chest": (-10, 0, 0), "neck": (-6, 0, 0), "head": (14, 0, 0), "jaw": (-5, 0, 0),
    "reach_r": (.36, .26, 1.20), "point": (.0, .75, -.65), "reach_l": (-.40, .20, 1.10), "point_l": (.05, .6, -.8), "claw_r": (-16, 0, 0), "claw_l": (-22, 0, 0)}


def floaty(t, more=1.0):
    a, c, d = math.sin(TAU * t), math.sin(TAU * t - 1.1), math.sin(2 * TAU * t)
    out = {"move": (.018 * a * more, 0, .035 * c), "chest": (1.8 * c, 0, 2 * a), "head": (-2 * c, 3 * a, 0), "jaw": (-3 * max(0, d), 0, 0),
        "reach_r": (.012 * a, 0, .022 * c), "reach_l": (-.01 * c, 0, .022 * a), "claw_r": (7 * d, 0, 0), "claw_l": (-7 * a, 0, 0)}
    for i, k in enumerate("frbl"):
        for j in (1, 2, 3):
            out[f"robe_{k}{j}"] = ((3 + 2 * j) * math.sin(TAU * t - j * .8 - i * .5) * more, 2.0 * j * math.sin(TAU * t - j * .7 + i), 0)
    return out


def back(k):
    return {f"robe_{n}{j}": (-k * (1.2 if j == 1 else .8), 0, 0) for n in "frbl" for j in (1, 2, 3)}


def clip(name, seconds, points, step=2, live=1.0):
    pose = keys([(t, put(REST, p)) for t, p in points])
    m.clip(name, seconds, lambda t: plus(pose(t), {k: v for k, v in floaty(t * round(max(1, seconds / 2))).items() if live and k.startswith("robe_")}), step=step)


m.clip("idle", 4.0, lambda t: plus(REST, floaty(t)), step=6)
DRIFT = put(REST, {"hips": (-10, 0, 0), "chest": (-12, 0, 0), "head": (22, 0, 0), "reach_r": (.40, .06, 1.10), "point": (.1, .35, -.9), "reach_l": (-.36, .34, 1.24), "point_l": (0, .85, -.5), **back(9)})
m.clip("drift", 2.0, lambda t: plus(DRIFT, floaty(t)), step=4)
WIDE = {"move": (0, -.05, .10), "hips": (10, 0, 0), "spine": (10, 0, 0), "chest": (14, 0, 0), "neck": (0, 0, 0), "head": (-14, 0, 0), "jaw": (-58, 0, 0), "reach_r": (.66, .16, 1.66), "point": (.55, .50, .60), "reach_l": (-.66, .16, 1.66), "point_l": (-.55, .50, .60), "claw_r": (16, 0, 0), "claw_l": (16, 0, 0), **back(-9)}
wide = keys([(0, put(REST, {})), (.08, put(REST, {"move": (0, .04, -.05), "spine": (-14, 0, 0), "chest": (-20, 0, 0), "head": (2, 0, 0), "reach_r": (.12, .36, 1.42), "point": (-.5, .4, .7), "reach_l": (-.12, .36, 1.42), "point_l": (.5, .4, .7), "claw_r": (-60, 0, 0), "claw_l": (-60, 0, 0)})),
    (.22, put(REST, WIDE)), (.85, put(REST, plus(WIDE, {"move": (0, -.02, .05), "chest": (5, 0, 0), "jaw": (-8, 0, 0)}))), (1, put(REST, plus(WIDE, {"move": (0, -.05, .08), "chest": (9, 0, 0), "head": (6, 0, 0), "jaw": (-14, 0, 0)})))])
m.clip("devour", 3.0, lambda t: plus(wide(t), {**{k: tuple(1.6 * q for q in v) for k, v in floaty(t * 3).items() if k.startswith("robe_")}, "head": (0, 2.2 * math.sin(t * 70) * t, 0), "chest": (0, 0, 1.2 * math.sin(t * 55) * t)}))
HUNCH = {"move": (0, .10, -.08), "spine": (-16, 0, 0), "chest": (-24, 0, 0), "neck": (-8, 0, 0), "head": (14, 0, 0), "jaw": (2, 0, 0), "reach_r": (.16, .42, 1.36), "point": (-.4, .5, .7), "reach_l": (-.16, .42, 1.36), "point_l": (.4, .5, .7), "claw_r": (-70, 0, 0), "claw_l": (-70, 0, 0), **back(10)}
clip("snap", 1.0, [(0, WIDE), (.10, HUNCH), (.24, plus(HUNCH, {"head": (-10, 0, 0)})), (.40, plus(HUNCH, {"head": (6, 0, 0), "jaw": (-8, 0, 0)})), (.52, HUNCH), (1, {})], step=1)
SPIT = {"move": (0, .16, -.02), "hips": (-8, 0, 0), "spine": (-12, 0, 0), "chest": (-16, 0, 0), "head": (22, 0, 0), "jaw": (-52, 0, 0), "reach_r": (.22, .66, 1.52), "point": (.15, .9, .4), "reach_l": (-.22, .66, 1.52), "point_l": (-.15, .9, .4), "claw_r": (14, 0, 0), "claw_l": (14, 0, 0), **back(16)}
clip("spit", .9, [(0, {}), (.16, {"spine": (8, 0, 0), "chest": (12, 0, 0), "head": (4, 0, 0), "reach_r": (.34, .10, 1.44), "point": (0, .3, .9), "reach_l": (-.34, .10, 1.44), "point_l": (0, .3, .9), "claw_r": (-60, 0, 0), "claw_l": (-60, 0, 0)}), (.32, SPIT), (.55, SPIT), (1, {})], step=1)
clip("hex", .8, [(0, {}), (.22, {"spine": (0, 0, -10), "chest": (4, 0, -22), "head": (8, 0, 24), "reach_r": (.42, -.06, 1.72), "point": (.1, -.2, .95), "claw_r": (-65, 0, 0)}), (.40, {"spine": (-6, 0, 8), "chest": (-10, 0, 20), "head": (16, 0, -22), "jaw": (-18, 0, 0), "reach_r": (.16, .70, 1.46), "point": (.05, 1, -.1), "claw_r": (12, 0, 0), **back(8)}), (.55, {"spine": (-6, 0, 8), "chest": (-10, 0, 20), "head": (16, 0, -22), "jaw": (-14, 0, 0), "reach_r": (.14, .68, 1.40), "point": (.05, 1, -.25), "claw_r": (6, 0, 0)}), (1, {})], step=1)
GORGE = {"move": (0, 0, .05), "chest": (12, 0, 0), "neck": (10, 0, 0), "head": (34, 0, 0), "jaw": (-56, 0, 0), "reach_r": (.13, .26, 1.86), "point": (-.35, -.15, -.9), "reach_l": (-.13, .26, 1.80), "point_l": (.35, -.15, -.9), "claw_r": (-40, 0, 0), "claw_l": (-40, 0, 0)}
clip("gorge", 1.4, [(0, {}), (.16, {"reach_r": (.42, .50, 1.40), "point": (.2, .9, .2), "claw_r": (15, 0, 0), "claw_l": (15, 0, 0), "reach_l": (-.42, .50, 1.40), "point_l": (-.2, .9, .2), "jaw": (-20, 0, 0)}), (.34, GORGE), (.44, plus(GORGE, {"jaw": (40, 0, 0), "head": (-10, 0, 0)})), (.56, plus(GORGE, {"reach_l": (0, -.03, -.05)})), (.68, plus(GORGE, {"jaw": (46, 0, 0), "head": (-16, 0, 0)})), (1, {})], step=1)
CRUMPLE = {"move": (0, .05, -.60), "hips": (-26, 0, 14), "spine": (-24, 0, 0), "chest": (-26, 0, 10), "neck": (-14, 0, 0), "head": (-6, 16, 24), "jaw": (-30, 0, 0), "reach_r": (.34, .30, 1.10), "point": (.3, .8, .4), "reach_l": (-.40, .28, 1.12), "point_l": (-.4, .8, .4), "claw_r": (-20, 0, 0), "claw_l": (-20, 0, 0),
    **{f"robe_{k}1": v for k, v in (("f", (72, 0, 0)), ("b", (-44, 0, 0)), ("r", (20, -50, 0)), ("l", (20, 50, 0)))}, **{f"robe_{k}2": (18, 0, 0) for k in "frbl"}}
clip("death", 2.4, [(0, {}), (.10, {**WIDE, "head": (30, 0, 0), "jaw": (-66, 0, 0)}), (.42, plus({**WIDE, "head": (22, 10, 0), "jaw": (-70, 0, 0)}, {"move": (0, -.04, .12), "chest": (6, 0, 0)})), (.74, CRUMPLE), (.80, plus(CRUMPLE, {"move": (0, 0, .02), "chest": (3, 0, 0)})), (1, CRUMPLE)], step=1, live=0)

out = sys.argv[-1] if sys.argv[-1].endswith(".glb") else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models", "morrigh.glb")
export(os.path.abspath(out))
print("wrote", os.path.abspath(out), os.path.getsize(out) // 1024, "KB")
