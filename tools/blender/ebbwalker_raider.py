"""Builds the Ebbwalker Raider: a drowned sea raider with a bearded axe and a painted shield.

    python tools/blender/ebbwalker_raider.py [output.glb]

Shapes, colours and movement are all numbers in this file. Change one and run it again.
Needs kit.py (next to this file), which also explains the directions.
"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Mover, Sculptor, export, keys, material, mix, shade, skeleton  # noqa: E402

V = Vector
SKIN = (0.50, 0.66, 0.63)
CLOTH = (0.92, 0.95, 0.92)      # multiplied by body_color in the game, so Soaked can tint it
TRIM = (1.0, 0.86, 0.55)
TROUSERS = (0.23, 0.27, 0.33)
LEATHER = (0.42, 0.25, 0.14)
DARK_LEATHER = (0.25, 0.16, 0.11)
IRON = (0.45, 0.50, 0.55)
BRASS = (0.86, 0.62, 0.25)
WOOD = (0.50, 0.33, 0.19)
FUR = (0.34, 0.30, 0.31)
KELP = (0.22, 0.42, 0.20)
KELP_LIGHT = (0.45, 0.62, 0.22)
BONE = (0.92, 0.87, 0.72)
SHIELD_A = (0.13, 0.47, 0.52)
SHIELD_B = (0.90, 0.80, 0.56)

bpy.ops.wm.read_factory_settings(use_empty=True)
s = Sculptor(11)

# ------------------------------------------------------------------ skeleton
SH = V((0.265, 0.0, 1.50))
EL = V((0.415, -0.03, 1.245))
WR = V((0.505, 0.045, 1.015))
HAND = WR + (WR - EL).normalized() * 0.085
HIP, KNEE, ANKLE = V((0.13, 0, 0.95)), V((0.165, 0.035, 0.53)), V((0.19, -0.03, 0.11))


def left(p):
    return V((-p.x, p.y, p.z))


bones = {
    "root": (None, (0, 0, 0), (0, 0.2, 0)),
    "hips": ("root", (0, 0, 0.97), (0, 0, 1.08)),
    "spine": ("hips", (0, 0, 1.08), (0, 0, 1.26)),
    "chest": ("spine", (0, 0, 1.26), (0, 0, 1.56)),
    "neck": ("chest", (0, 0.01, 1.56), (0, 0.03, 1.66)),
    "head": ("neck", (0, 0.03, 1.66), (0, 0.03, 1.95)),
    "beard": ("head", (0, 0.13, 1.66), (0, 0.16, 1.40)),
    "skirt_f": ("hips", (0, 0.14, 1.02), (0, 0.2, 0.70)),
    "skirt_b": ("hips", (0, -0.14, 1.02), (0, -0.2, 0.70)),
}
for n, f in (("r", lambda p: p), ("l", left)):
    bones["upper_" + n] = ("chest", f(SH), f(EL))
    # Shoulder armour turns with a share of the arm, so plates stay stiff and don't stretch.
    bones["pauldron_" + n] = ("chest", f(SH), f(SH) + V((0, 0, 0.12)))
    bones["fore_" + n] = ("upper_" + n, f(EL), f(WR))
    bones["hand_" + n] = ("fore_" + n, f(WR), f(WR + (WR - EL).normalized() * 0.16))
    bones["thigh_" + n] = ("hips", f(HIP), f(KNEE))
    bones["shin_" + n] = ("thigh_" + n, f(KNEE), f(ANKLE))
    bones["foot_" + n] = ("shin_" + n, f(ANKLE), f(ANKLE + V((0.02, 0.2, -0.06))))
bones["axe"] = ("hand_r", HAND, HAND + V((0, 0.4, 0)))
bones["shield"] = ("fore_l", left(WR), left(WR) + V((-0.15, 0, 0)))
arm = skeleton("Raider", bones)


def blend(z, stops):
    """Bone weights by height: stops are (z, bone) from low to high."""
    for (z0, a), (z1, b) in zip(stops, stops[1:]):
        if z <= z1:
            k = min(1.0, max(0.0, (z - z0) / (z1 - z0)))
            return {a: 1 - k, b: k} if a != b else {a: 1.0}
    return {stops[-1][1]: 1.0}


def torso_w(p):
    return blend(p.z, [(1.0, "hips"), (1.14, "spine"), (1.22, "spine"), (1.36, "chest"), (9, "chest")])


X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))


def column(rows, bones_, **kw):
    """A body shape from (height, half width, half depth, forward offset) rows."""
    s.loft([{"at": (0, r[3] if len(r) > 3 else 0, r[0]), "rx": r[1], "ry": r[2], "side": X, "front": Y, "bones": bones_} for r in rows], **kw)


# ------------------------------------------------------------------ body
column([(0.92, .19, .145), (1.02, .195, .15), (1.12, .195, .15, .005), (1.22, .225, .165, .01), (1.34, .262, .185, .015),
    (1.45, .272, .182, .012), (1.53, .235, .155, .0), (1.585, .14, .115, .0), (1.62, .10, .095, .01)],
    torso_w, seg=16, color=CLOTH, mat="Body", power=2.5)
column([(1.56, .098, .095, .01), (1.62, .085, .085, .02), (1.70, .085, .088, .03)], lambda p: blend(p.z, [(1.57, "chest"), (1.63, "neck"), (1.70, "head")]), seg=10, color=SKIN)


# Tunic skirt with a torn hem.
def hem(t):
    return -0.045 * abs(math.sin(t * 3.5 + 0.6)) - 0.03 * math.sin(t * 9 + 1.0)


def skirt_w(p):
    k = min(1.0, max(0.0, (1.0 - p.z) / 0.26))
    side = "r" if p.x > 0 else "l"
    f = min(1.0, abs(p.x) / 0.2)
    front = "skirt_f" if p.y > 0 else "skirt_b"
    return {"hips": 1 - k, "thigh_" + side: k * f * 0.6, front: k * (1 - f * 0.6)}


def pleat(t):
    return 1.0 + 0.035 * math.sin(t * 9)


# Down the outside, round the hem and back up the inside, so it is a real sheet of cloth.
outside = [(1.05, .20, .155, CLOTH, 0), (.95, .235, .185, CLOTH, 0), (.84, .268, .22, CLOTH, 0), (.785, .285, .235, TRIM, 1), (.73, .297, .247, TRIM, 1)]
inside = [(z, a - .012, b - .012, shade(CLOTH, .45), k) for z, a, b, _, k in outside[::-1]]
s.loft([{"at": (0, 0, z), "rx": a, "ry": b, "side": X, "front": Y, "bones": skirt_w, "radius": pleat, "color": c, **({"lift": hem} if k else {})}
    for z, a, b, c, k in outside + inside], seg=24, mat="Body", caps=(False, False))

# Belt, buckle, pouch, chest strap.
column([(1.0, .212, .165), (1.012, .222, .175), (1.075, .22, .173), (1.088, .21, .163)], "hips", seg=16, color=LEATHER, power=2.5)
s.box((0, .183, 1.044), (.115, .03, .10), color=BRASS, bones="hips", bevel=.5)
s.box((0, .196, 1.044), (.05, .02, .045), color=DARK_LEATHER, bones="hips")
s.box((.19, .10, .975), (.11, .075, .12), axes=Matrix.Rotation(math.radians(-55), 3, "Z"), color=LEATHER, bones="hips", taper=.85)
s.box((.215, .125, 1.0), (.10, .03, .055), axes=Matrix.Rotation(math.radians(-55), 3, "Z"), color=DARK_LEATHER, bones="hips")
for i in range(12):
    t = i / 11
    a = V((mix((-.2,), (.2,), t)[0], .172 + .036 * math.sin(math.pi * t), 1.47 - .36 * t))
    if i % 4 == 1:
        s.ball(a + V((0, .012, 0)), .013, torso_w(a), BRASS, seg=5, rows=2)
strap = [V((mix((-.215,), (.205,), t / 8)[0], .165 + .042 * math.sin(math.pi * t / 8), 1.49 - .40 * t / 8)) for t in range(9)]
s.loft([{"at": p, "rx": .034, "ry": .012, "side": V((.69, 0, .72)), "front": Y, "bones": torso_w(p)} for p in strap], seg=8, color=DARK_LEATHER, power=4)

# Legs: loose trousers, wrapped shins, boots.
for n, f, sx in (("r", lambda p: p, 1), ("l", left, -1)):
    th, sn, ft = "thigh_" + n, "shin_" + n, "foot_" + n

    def leg_w(p, th=th, sn=sn):
        return blend(p.z, [(.44, sn), (.60, th), (.86, th), (1.02, "hips")])
    rows = [(1.0, .095, .10, .11), (.88, .12, .102, .115), (.74, .145, .106, .115), (.62, .16, .108, .112), (.54, .165, .098, .105), (.46, .17, .104, .108), (.41, .175, .085, .09)]
    s.loft([{"at": (sx * x, .0 + .03 * math.sin((1 - z) * 3), z), "rx": a, "ry": b, "side": X, "front": Y, "bones": leg_w} for z, x, a, b in rows],
        seg=12, color=TROUSERS, wobble=.03)
    # Shin wraps: overlapping bands, each a little wider than the one below.
    for i in range(5):
        z = .175 + i * .050
        c = V((sx * (.186 - i * .002), -.018 + i * .006, z))
        s.loft([{"at": c + V((0, 0, d)), "rx": r + i * .0045, "ry": (r + i * .0045) * 1.08, "side": V((1, 0, .10 * (-1) ** i)).normalized(), "front": Y, "bones": sn}
            for d, r in ((-.004, .062), (.004, .069), (.044, .072), (.058, .064))], seg=9, color=shade((.62, .55, .42), 1.0 - .08 * (i % 2)))
    # Boot: sole, foot and cuff.
    s.loft([{"at": f(V((.19, y, z))), "rx": a, "ry": b, "side": X, "front": Z, "bones": ft} for y, z, a, b in
        [(-.105, .068, .045, .045), (-.085, .072, .062, .066), (-.02, .08, .068, .078), (.06, .07, .072, .066), (.13, .055, .073, .05), (.185, .047, .055, .038), (.205, .045, .03, .025)]],
        seg=11, color=DARK_LEATHER, power=2.6)
    s.loft([{"at": f(V((.19, y, .014))), "rx": a, "ry": .016, "side": X, "front": Z, "bones": ft} for y, a in [(-.115, .045), (-.09, .068), (0, .074), (.12, .08), (.19, .06), (.215, .03)]], seg=8, color=shade(DARK_LEATHER, .6), power=4)
    s.loft([{"at": f(V((.19, -.028, z))), "rx": a, "ry": a * 1.1, "side": X, "front": Y, "bones": {ft: 1 - k, sn: k}} for z, a, k in [(.09, .07, .1), (.15, .068, .6), (.195, .078, 1), (.205, .072, 1)]], seg=11, color=LEATHER)
    s.loft([{"at": f(V((.19, y, z))), "rx": .078, "ry": .012, "side": X, "front": V((0, .5, .87)), "bones": ft} for y, z in [(.03, .135), (.055, .12)]], seg=8, color=BRASS)

# Arms: short sleeve, bare arm, leather bracer with iron bands, fist.
for n, f, sx in (("r", lambda p: p, 1), ("l", left, -1)):
    up, fo, ha = "upper_" + n, "fore_" + n, "hand_" + n
    d1, d2 = (EL - SH).normalized(), (WR - EL).normalized()

    def arm_w(p, up=up, fo=fo):
        k = min(1.0, max(0.0, ((V((abs(p.x), p.y, p.z)) - EL).dot((d1 + d2).normalized()) + .05) / .10))
        return {up: 1 - k, fo: k}

    def at(t):
        return SH + (EL - SH) * t if t <= 1 else EL + (WR - EL) * (t - 1)
    s.loft([{"at": f(at(t)), "rx": a, "ry": b, "up": Y, "bones": {"chest": .5, up: .5} if t < 0 else arm_w} for t, a, b in
        [(-.15, .07, .085), (.05, .098, .108), (.35, .098, .102), (.65, .082, .088), (.9, .068, .072), (1.05, .07, .072), (1.25, .078, .08), (1.55, .066, .066), (1.95, .046, .044)]],
        seg=12, color=SKIN)
    s.loft([{"at": f(at(t)), "rx": a, "ry": a * 1.05, "up": Y, "bones": {"chest": .5, up: .5} if t < .05 else up, "color": c} for t, a, c in
        [(-.12, .095, CLOTH), (.1, .116, CLOTH), (.4, .118, TRIM), (.5, .121, TRIM), (.51, .105, CLOTH)]], seg=12, color=CLOTH, mat="Body")
    s.loft([{"at": f(at(t)), "rx": a, "ry": a, "up": Y, "bones": fo} for t, a in [(1.38, .070), (1.40, .081), (1.62, .074), (1.9, .062), (1.93, .052)]], seg=12, color=LEATHER)
    for t, a in ((1.45, .082), (1.66, .075), (1.86, .066)):
        s.loft([{"at": f(at(t + d)), "rx": a + e, "ry": a + e, "up": Y, "bones": fo} for d, e in ((-.045, -.004), (-.035, .004), (.035, .003), (.045, -.005))], seg=12, color=IRON)
    # Fist closed around a forward-pointing grip.
    grip = f(HAND)
    out = f(V((1, 0, 0)))
    s.loft([{"at": f(WR + d2 * t), "rx": a, "ry": b, "up": Y, "bones": ha} for t, a, b in [(-.015, .044, .044), (.02, .046, .054), (.06, .034, .062), (.09, .024, .056)]], seg=10, color=SKIN, power=2.6)
    for i in range(4):
        y = .044 - i * .03
        arc = [20 - 230 * k / 6 for k in range(7)]
        pts = [grip + out * (.044 * math.cos(math.radians(a))) + Z * (.044 * math.sin(math.radians(a))) + Y * (y * (1 - .1 * k)) for k, a in enumerate(arc)]
        s.loft([{"at": p, "rx": .0175 - .0008 * k, "ry": .0175 - .0008 * k, "up": Y, "bones": ha} for k, p in enumerate(pts)], seg=6, color=shade(SKIN, 1.04))
    s.loft([{"at": grip + out * a + Y * b + Z * c, "rx": r, "ry": r, "up": Z, "bones": ha} for a, b, c, r in [(-.03, .035, .05, .02), (-.045, .065, .02, .021), (-.03, .078, -.02, .018), (.0, .075, -.043, .013)]], seg=6, color=shade(SKIN, 1.04))

# Right shoulder: two stiff iron plates with rivets and a brass edge. Left shoulder: rope and barnacles.
for i, (r, z, c) in enumerate(((.150, .03, IRON), (.142, -.045, shade(IRON, .85)))):
    c0 = SH + V((.035 + .02 * i, 0, z))
    ax = V((.55, 0, .83)) if i == 0 else V((.8, 0, .6))
    q = Z.rotation_difference(ax)
    s.loft([{"at": c0 + q @ V((0, 0, h)), "rx": k * r, "ry": k * r * 1.08, "side": q @ X, "front": q @ Y, "bones": "pauldron_r", "color": cc}
        for h, k, cc in ((-.045, 1.02, BRASS), (-.03, 1.03, BRASS), (-.018, .985, c), (.02, .88, c), (.055, .62, c), (.075, .3, c))], seg=14, color=c, caps=(False, True))
    for a in range(5):
        t = math.radians(-70 + 35 * a)
        s.ball(c0 + q @ V((math.cos(t) * r * .97, math.sin(t) * r * 1.05, -.002)), .012, "pauldron_r", BRASS, seg=5, rows=2)

# Fur mantle: rows of tufts over the shoulders.
for row, (z, a, b, ln, cnt) in enumerate(((1.505, .262, .178, .135, 26), (1.555, .215, .152, .125, 22), (1.60, .15, .125, .11, 17))):
    for i in range(cnt):
        t = 2 * math.pi * (i + .5 * (row % 2)) / cnt + s.rng.uniform(-.06, .06)
        o = V((math.cos(t), math.sin(t), 0))
        p = V((o.x * a, o.y * b, z + .015 * abs(o.x)))
        l = ln * s.rng.uniform(.8, 1.2)
        tip = p + o * (l * .55) + V((s.rng.uniform(-.02, .02), 0, -l * .8))
        s.spike(p - o * .03 + V((0, 0, .03)), tip, .036, "chest", mix(FUR, (.62, .58, .55), (s.rng.random() * .35 + .18 * row)), seg=4, flat=.6, bend=o * .022)

# ------------------------------------------------------------------ head
H = V((0, .03, 1.775))
column([(1.665, .055, .06, .055), (1.70, .083, .095, .05), (1.75, .096, .112, .04), (1.80, .102, .117, .035), (1.86, .098, .112, .03), (1.90, .08, .09, .03)], "head", seg=14, color=SKIN)
s.loft([{"at": (0, y, z), "rx": a, "ry": b, "side": X, "front": Y, "bones": "head"} for z, y, a, b in [(1.735, .158, .026, .022), (1.75, .168, .024, .026), (1.785, .155, .015, .018), (1.81, .145, .012, .012)]], seg=6, color=shade(SKIN, .92))
for sx in (-1, 1):
    s.ball((sx * .055, .118, 1.745), .034, "head", shade(SKIN, .95), seg=7, rows=4)
    s.ball((sx * .042, .138, 1.800), .019, "head", (.6, 1, 1), mat="Eyes", seg=8, rows=5)
# Spectacle helm: bowl, brow band, ridge, eye guards, nose guard, neck mail.
column([(1.822, .128, .143, .033), (1.835, .131, .146, .033), (1.87, .128, .143, .032), (1.92, .113, .127, .03), (1.965, .082, .092, .028), (1.99, .045, .05, .027), (2.0, .012, .012, .027)], "head", seg=16, color=IRON, caps=(False, True))
column([(1.815, .131, .146, .033), (1.82, .138, .153, .033), (1.85, .138, .153, .033), (1.856, .130, .145, .033)], "head", seg=16, color=BRASS, caps=(False, False))
for a in range(8):
    t = 2 * math.pi * (a + .5) / 8
    s.ball((math.cos(t) * .138, .033 + math.sin(t) * .153, 1.835), .010, "head", shade(BRASS, 1.1), seg=5, rows=2)
s.loft([{"at": (0, .03 + .150 * math.cos(math.radians(a)), 1.85 + .158 * math.sin(math.radians(a))), "rx": .017, "ry": .014, "up": X, "bones": "head"} for a in range(0, 181, 18)], seg=6, color=BRASS)
for sx in (-1, 1):
    ring = [V((sx * (.047 + .040 * math.cos(math.radians(a))), .156 - .018 * abs(math.cos(math.radians(a - 0))) * (1 if math.cos(math.radians(a)) > 0 else 0) , 1.80 + .034 * math.sin(math.radians(a)))) for a in range(180, 541, 30)]
    s.loft([{"at": p, "rx": .0125, "ry": .0125, "up": Y, "bones": "head"} for p in ring], seg=6, color=IRON, caps=(False, False))
s.loft([{"at": (0, y, z), "rx": a, "ry": .010, "side": X, "front": Y, "bones": "head"} for z, y, a in [(1.835, .182, .020), (1.79, .186, .016), (1.75, .200, .021), (1.728, .202, .010)]], seg=8, color=IRON, power=3)
for i in range(11):
    t = math.radians(195 + 150 * i / 10)
    o = V((math.cos(t), math.sin(t), 0))
    for r in range(3):
        s.box(V((0, .03, 0)) + V((o.x * (.128 + .008 * r), o.y * (.142 + .008 * r), 1.795 - .042 * r)), (.036, .012, .048), axes=Matrix((V((-o.y, o.x, 0)), o, Z)).transposed(), color=shade(IRON, .72 + .12 * ((i + r) % 2)), bones="head", bevel=0)

# Kelp beard: strands from the jaw, two braids with bone beads, a moustache.
for i in range(19):
    a = math.radians(-78 + 156 * (i % 10) / 9 + (8 if i > 9 else 0))
    o = V((math.sin(a), math.cos(a), 0))
    base = V((o.x * .088, .035 + o.y * .108, 1.735 - .025 * o.y - (.02 if i > 9 else 0)))
    ln = (.17 + .15 * max(0, o.y)) * s.rng.uniform(.85, 1.15)
    tip = base + V((o.x * .035 - o.x * .05 * o.y, .02 + o.y * .05, -ln))
    s.spike(base, tip, .026, lambda p: blend(p.z, [(1.60, "beard"), (1.72, "head"), (9, "head")]), mix(KELP, KELP_LIGHT, s.rng.random() * .7), seg=5, flat=.55, bend=V((0, .03 * o.y + .01, 0)))
for sx in (-1, 1):
    b0 = V((sx * .045, .165, 1.66))
    for k in range(5):
        s.ball(b0 + V((sx * .006 * k, .004 * k, -.036 * k)), .0235 - .0015 * k, "beard", mix(KELP_LIGHT, KELP, .4 * (k % 2)), seg=6, rows=4, squash=(1, 1, 1.15))
    s.loft([{"at": b0 + V((sx * .03, .02, -.18 - d)), "rx": r, "ry": r, "side": X, "front": Y, "bones": "beard"} for d, r in ((0, .017), (.006, .022), (.022, .022), (.028, .017))], seg=8, color=BONE)
    s.spike(b0 + V((sx * .03, .02, -.205)), b0 + V((sx * .035, .025, -.265)), .02, "beard", KELP_LIGHT, seg=5)
    s.spike((sx * .008, .165, 1.732), (sx * .095, .145, 1.655), .024, "head", KELP_LIGHT, seg=5, bend=(sx * .012, .022, .012))
for i in range(9):
    a = math.radians(205 + 130 * i / 8)
    o = V((math.cos(a), math.sin(a), 0))
    b0 = V((o.x * .105, .03 + o.y * .118, 1.70))
    s.spike(b0, b0 + o * .07 + V((0, -.01, -.24 * s.rng.uniform(.8, 1.2))), .03, {"head": .5, "neck": .5}, mix(KELP, KELP_LIGHT, s.rng.random() * .4), seg=5)

# ------------------------------------------------------------------ axe (grip points forward, edge down)
A = HAND
s.loft([{"at": A + V((0, y, z)), "rx": .0165, "ry": .021, "side": X, "front": Z, "bones": "axe"} for y, z in [(-.24, .02), (-.225, .015), (-.1, 0), (.1, 0), (.35, .006), (.56, .018), (.66, .022)]], seg=8, color=WOOD)
for y in (-.235, -.075, .075):
    s.loft([{"at": A + V((0, y + d, .0 if y > -.2 else .017)), "rx": r, "ry": r * 1.2, "side": X, "front": Z, "bones": "axe"} for d, r in ((-.014, .018), (-.008, .0225), (.008, .0225), (.014, .018))], seg=8, color=BRASS if y < -.2 else DARK_LEATHER)
E_ = A + V((0, .57, .018))


def blade(rows, mat, col):
    s.plate([(E_ + V((0, t, d)), E_ + V((0, b, d)), k, X) for d, t, b, k in rows], "axe", col, mat)


blade([(.052, .030, -.030, .018), (.026, .040, -.040, .034), (-.026, .042, -.042, .034), (-.05, .036, -.040, .022)], "Detail", shade(IRON, .85))
blade([(-.045, .034, -.040, .017), (-.09, .040, -.062, .013), (-.14, .070, -.125, .011), (-.185, .102, -.185, .009)], "Weapon", (.62, .68, .73))
blade([(-.185, .102, -.185, .009), (-.222, .126, -.215, .0012)], "Weapon", (1.0, 1.0, 1.0))
for sx in (-1, 1):  # a carved rune on each cheek
    for a, b in (((.015, -.07), (-.035, -.165)), ((-.01, -.115), (.045, -.15)), ((-.035, -.165), (-.085, -.135))):
        p, q = (E_ + V((sx * .0125, *v)) for v in (a, b))
        s.loft([{"at": x, "rx": .005, "ry": .006, "up": X, "bones": "axe"} for x in (p, q)], seg=4, color=(.12, .16, .2))

# ------------------------------------------------------------------ shield (faces left and forward)
C = left(WR) + V((-.085, .03, .06))
q = Z.rotation_difference(V((-1, .12, .05)).normalized())
R = .385


def disc(r, t, h):
    return C + q @ V((r * math.cos(t), r * math.sin(t), h))


SEG = 36
radii = [(.075, .030), (.13, .029), (.19, .026), (.25, .021), (.31, .013), (.362, .004)]


def swirl(r):
    """The painted arms bend as they go out, so the shape itself follows the paint."""
    return 3.4 * r


grid = [[s.point(disc(r, 2 * math.pi * i / SEG + swirl(r), h), "shield") for i in range(SEG)] for r, h in radii]
back = [[s.point(disc(r, 2 * math.pi * i / SEG + swirl(r), h - .02), "shield") for i in range(SEG)] for r, h in radii]
for k in range(len(radii) - 1):
    for i in range(SEG):
        j = (i + 1) % SEG
        c = shade(SHIELD_A if (i // 6) % 2 else SHIELD_B, .9 + .1 * ((i * 5 + k) % 3) / 2)
        if s.rng.random() < .05:
            c = shade(WOOD, 1.25)
        s.face([grid[k][i], grid[k + 1][i], grid[k + 1][j], grid[k][j]], c, "Detail")
        s.face([back[k][j], back[k + 1][j], back[k + 1][i], back[k][i]], shade(WOOD, .8 + .12 * (i // 4 % 3)), "Detail")
s.loft([{"at": disc(R - .012, 2 * math.pi * i / 32, 0), "rx": .018, "ry": .020, "side": (disc(1, 2 * math.pi * i / 32, 0) - disc(0, 0, 0)).normalized(), "front": q @ Z, "bones": "shield"} for i in range(33)], seg=6, color=IRON, caps=(False, False))
for i in range(8):
    s.ball(disc(R - .012, 2 * math.pi * (i + .5) / 8, .018), .014, "shield", BRASS, seg=5, rows=2)
s.loft([{"at": disc(0, 0, h), "rx": r, "ry": r, "side": q @ X, "front": q @ Y, "bones": "shield", "color": c} for h, r, c in ((.012, .118, IRON), (.036, .118, IRON), (.040, .085, BRASS), (.062, .078, BRASS), (.088, .056, IRON), (.102, .02, IRON))], seg=14, color=IRON)


# Barnacles grow on whatever stays under water.
def barnacle(p, n, r, bone):
    n = V(n).normalized()
    qq = Z.rotation_difference(n)
    s.loft([{"at": V(p) + n * h * r, "rx": k * r, "ry": k * r, "side": qq @ X, "front": qq @ Y, "bones": bone, "color": c} for h, k, c in ((-.2, 1.1, BONE), (.7, .72, BONE), (.95, .5, BONE), (.55, .3, (.25, .3, .3)))], seg=7, color=BONE)


for a, r, k in ((3.9, .30, .024), (4.05, .325, .017), (3.75, .335, .015), (4.15, .28, .013), (.9, .33, .016)):
    barnacle(disc(r, a, .012), q @ Z, k, "shield")
for p, n, k in (((-.075, .10, 1.925), (-.6, .6, .6), .017), ((-.095, .075, 1.90), (-.9, .4, .5), .013), ((-.055, .115, 1.945), (-.4, .6, .8), .011)):
    barnacle(p, n, k, "head")
for p, n, k in (((-.345, .055, 1.505), (-.7, .6, .5), .028), ((-.375, .03, 1.47), (-1, .3, .3), .021), ((-.33, .085, 1.46), (-.6, .8, .1), .018)):
    barnacle(p, n, k, "upper_l")

mesh = s.build("RaiderMesh", arm, {
    "Body": material("Body", (.35, .5, .45)),
    "Detail": material("Detail"),
    "Weapon": material("Weapon", rough=.35),
    "Eyes": material("Eyes", (.1, .7, .65), glow=(.08, .8, .7), paint=False),
})
print("triangles", sum(len(p.vertices) - 2 for p in mesh.data.polygons), "vertices", len(mesh.data.vertices))

# ------------------------------------------------------------------ movement
m = Mover(arm)
GUARD = {"move": (0, 0, -.05), "hips": (4, 0, 18), "spine": (-6, 0, -4), "chest": (-8, 0, -4), "neck": (4, 0, -4), "head": (6, 0, -6),
    "upper_r": (14, 6, 4), "fore_r": (46, 0, 0), "axe": (14, 0, 0), "upper_l": (34, -6, -12), "fore_l": (48, 0, -52),
    "foot_l": (.17, 0, 0, -.02), "foot_r": (-.17, 0, 0, .03), "beard": (0, 0, 0)}


def plus(a, b):
    out = dict(a)
    for n, v in b.items():
        w = a.get(n, (0,) * len(v))
        w = tuple(w) + (0,) * (len(v) - len(w))
        out[n] = tuple(x + y for x, y in zip(w, tuple(v) + (0,) * (len(w) - len(v))))
    return out


def armour(p):
    """In-between bones: the shoulder plates take a third of the arm's swing."""
    for n in "lr":
        u = p.get("upper_" + n, (0, 0, 0))
        p["pauldron_" + n] = tuple(x * .35 for x in u)
    return p


def idle(t):
    a = math.sin(2 * math.pi * t)
    b = math.sin(2 * math.pi * t - .9)
    return armour(plus(GUARD, {"move": (.012 * a, 0, -.012 - .012 * b), "spine": (1.5 * b, 0, 0), "chest": (2.5 * b, 0, 1.5 * a), "head": (-2 * b, 0, -4 * a),
        "upper_r": (3 * b, 0, 0), "fore_r": (4 * a, 0, 0), "axe": (5 * b, 0, 0), "upper_l": (-2 * b, 0, 0), "fore_l": (2 * a, 0, 0), "beard": (5 * math.sin(2 * math.pi * t - 1.6), 0, 0),
        "skirt_f": (2 * b, 0, 0), "skirt_b": (-2 * b, 0, 0)}))


STRIDE = 0.62      # metres a foot travels on the ground in half a cycle
def run(t):
    p = {"hips": (-9, 0, 9 * math.sin(2 * math.pi * t)), "move": (0, .02, -.055 + .04 * abs(math.sin(2 * math.pi * t + .5))),
        "spine": (-5, 0, -6 * math.sin(2 * math.pi * t)), "chest": (-5, 0, -9 * math.sin(2 * math.pi * t)), "neck": (6, 0, 3 * math.sin(2 * math.pi * t)), "head": (9, 0, 3 * math.sin(2 * math.pi * t)),
        "beard": (12 + 9 * math.sin(4 * math.pi * t + 1), 0, 0)}
    for n, o in (("r", 0), ("l", .5)):
        u = (t + o) % 1
        if u < .5:
            k = u / .5
            y, z, r = STRIDE * (.5 - k), .0 + .05 * max(0, k - .7) / .3, -38 * max(0, k - .6) / .4 + 12 * max(0, .15 - k) / .15
        else:
            k = (u - .5) / .5
            e = k * k * (3 - 2 * k)
            y, z, r = STRIDE * (e - .5), .05 * (1 - k) + .27 * math.sin(math.pi * min(1, k * 1.05)) * (1 - .3 * k), -62 * (1 - k) ** 1.5 + 12 * k
        p["foot_" + n] = (y - .03, z, r, -.05 if n == "r" else .05)
    sw = math.sin(2 * math.pi * t + math.pi / 2)
    p["upper_r"] = (-30 * sw + 8, 8, 0)
    p["fore_r"] = (62 - 14 * sw, 0, 0)
    p["axe"] = (18 + 10 * sw, 0, 0)
    p["upper_l"] = (24 * sw + 26, -10, -8)
    p["fore_l"] = (62 + 8 * sw, 0, -40)
    p["skirt_f"] = (16 + 6 * math.cos(4 * math.pi * t), 0, 0)
    p["skirt_b"] = (-20 - 6 * math.cos(4 * math.pi * t), 0, 0)
    return armour(p)


UP = plus(GUARD, {"move": (0, -.05, .02), "hips": (3, 0, -26), "spine": (8, 0, -10), "chest": (12, 0, -16), "neck": (-4, 0, 20), "head": (-8, 0, 30),
    "upper_r": (142, -26, -4), "fore_r": (-14, 0, 0), "hand_r": (-34, 0, 0), "axe": (-52, 0, 0), "upper_l": (-14, 34, 20), "fore_l": (-30, 0, 34), "foot_l": (.05, 0, 0), "beard": (-10, 0, 0)})
DOWN = plus(GUARD, {"move": (0, .12, -.13), "hips": (-8, 0, 14), "spine": (-14, 0, 12), "chest": (-20, 0, 20), "neck": (10, 0, -10), "head": (14, 0, -22),
    "upper_r": (34, 16, 26), "fore_r": (-32, 0, 14), "axe": (-24, 0, 0), "upper_l": (-46, 0, -14), "fore_l": (-14, 0, 10), "foot_l": (.17, 0, 0), "beard": (22, 0, 0), "skirt_f": (12, 0, 0), "skirt_b": (-14, 0, 0)})
HALF = plus(GUARD, {"move": (0, -.02, 0), "hips": (0, 0, -14), "chest": (6, 0, -14), "head": (-4, 0, 18), "upper_r": (92, -14, -6), "fore_r": (44, 0, 0), "hand_r": (-25, 0, 0), "axe": (-30, 0, 0), "upper_l": (4, 0, 4)})
CUT = plus(GUARD, {"move": (0, .07, -.05), "hips": (-4, 0, 10), "spine": (-6, 0, 10), "chest": (-10, 0, 18), "head": (6, 0, -18), "upper_r": (40, 14, 34), "fore_r": (-26, 0, 8), "axe": (-12, 0, 0), "upper_l": (-26, 0, -6), "foot_l": (.08, 0, 0), "beard": (14, 0, 0)})
DEAD = {"move": (0, -.42, -.80), "hips": (84, 0, 14), "spine": (4, 0, 0), "chest": (6, 0, 6), "neck": (4, 0, 10), "head": (8, 0, 18), "upper_r": (24, -44, 0), "fore_r": (16, 0, 0), "upper_l": (8, 40, 0), "fore_l": (18, 0, -10),
    "thigh_l": (14, 8, 0), "shin_l": (-22, 0, 0), "thigh_r": (4, -8, 0), "shin_r": (-6, 0, 0), "foot_l_": (0, 0, 0)}
REEL = plus(GUARD, {"move": (0, -.10, -.06), "hips": (16, 0, -10), "spine": (12, 0, 0), "chest": (14, 0, -8), "head": (16, 0, 0), "upper_r": (30, -30, 0), "upper_l": (10, 30, 0), "beard": (-20, 0, 0)})


def posed(points):
    f = keys(points)
    return lambda t: armour(f(t))


def fall(t):
    """Knocked back, then flat on his back. The legs hand over from planted feet to falling."""
    if t < .3:
        return posed([(0, GUARD), (.3, REEL)])(t)
    a = {k: v for k, v in REEL.items() if not k.startswith("foot")}
    a.update({"thigh_l": (22, 0, 0), "shin_l": (-34, 0, 0), "thigh_r": (-4, 0, 0), "shin_r": (-26, 0, 0)})
    k = (t - .3) / .7
    k = k * k if k < .85 else .7225 + (k - .85) / .15 * .2775
    return armour({n: tuple(x + (y - x) * k for x, y in zip(a.get(n, (0, 0, 0)), DEAD.get(n, (0, 0, 0)))) for n in {*a, *DEAD}})


m.clip("idle", 2.8, idle, step=4)
m.clip("run", 0.62, run, step=1)
m.clip("windup", 1.0, posed([(0, GUARD), (.55, UP), (1, plus(UP, {"upper_r": (8, 0, 0), "chest": (4, 0, -4), "move": (0, -.02, .01)}))]))
m.clip("release", 0.7, posed([(0, UP), (.16, DOWN), (.5, plus(DOWN, {"chest": (-3, 0, 2)})), (1, GUARD)]), step=1)
m.clip("swing", 0.55, posed([(0, GUARD), (.25, HALF), (.45, CUT), (.62, CUT), (1, GUARD)]), step=1)
m.clip("death", 0.75, fall, step=1)

out = sys.argv[-1] if sys.argv[-1].endswith(".glb") else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models", "ebbwalker_raider.glb")
export(os.path.abspath(out))
print("wrote", os.path.abspath(out), os.path.getsize(out) // 1024, "KB")
