"""Builds Brannoc the Wreck-Warden: a drowned sea giant in a ship's hull, with harpoon and anchor.

    python tools/blender/brannoc.py [output.glb]

"Main" is his coat, coloured by the game (and tinted when he is Soaked). "Hot" is the harpoon head,
which glows while he aims. weapon_harpoon is its own part, so it can leave his hand.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import figure  # noqa: E402
from figure import *  # noqa: E402,F403
from mathutils import Matrix  # noqa: E402

from kit import Mover, export, keys, material, mix, paint, shade, skeleton  # noqa: E402

SKIN = paint(.44, .56, .52, "hide")
PLANK = paint(.46, .33, .22, "wood")
RUST = paint(.52, .34, .24, "iron")
DARK_IRON = paint(.36, .40, .44, "iron")
KELP, KELP_LIGHT = paint(.16, .34, .20, "hairy"), paint(.42, .54, .24, "hairy")
OLD_ROPE = paint(.50, .42, .30, "rope")
SAIL = paint(.80, .74, .60, "cloth")

figure.empty_scene()
figure.fit(shoulder=(.43, .02, 1.66), elbow=(.62, -.05, 1.29), wrist=(.68, .08, .96), grip=.13, spread=.085,
    torso=[(.90, .26, .24, 0), (1.0, .32, .31, .03), (1.12, .36, .37, .06), (1.26, .385, .39, .07), (1.42, .41, .35, .04), (1.58, .42, .31, .01), (1.70, .36, .26, .0), (1.78, .24, .20, .04), (1.84, .16, .15, .08)],
    waist=[(1.02, "hips"), (1.18, "spine"), (1.30, "spine"), (1.48, "chest"), (9, "chest")])
from figure import PALM, SH, EL, WR  # noqa: E402

b = figure.body_bones()
b.update({
    "spine": ("hips", (0, 0, 1.08), (0, 0, 1.36)), "chest": ("spine", (0, 0, 1.36), (0, 0, 1.74)),
    "neck": ("chest", (0, .08, 1.74), (0, .15, 1.83)), "head": ("neck", (0, .15, 1.83), (0, .16, 2.15)),
    "beard": ("head", (0, .32, 1.80), (0, .40, 1.60)), "beard_2": ("beard", (0, .40, 1.60), (0, .44, 1.34)),
    "mast": ("chest", (.10, -.34, 1.45), (.24, -.44, 2.3)),
    "sail_1": ("mast", (-.10, -.46, 2.42), (-.12, -.50, 2.05)), "sail_2": ("sail_1", (-.12, -.50, 2.05), (-.14, -.54, 1.65)),
    "robe_f": ("hips", (0, .30, 1.0), (0, .36, .45)), "robe_b": ("hips", (0, -.28, 1.0), (0, -.36, .45)),
    "anchor": ("hand_l", left(PALM), left(PALM) + V((0, .4, 0))),
})
for n in list(b):
    if n.startswith(("cape_", "braid_", "hair_")):
        del b[n]
arm = skeleton("Brannoc", b)
MATS = {
    "Main": material("Main"), "Detail": material("Detail"), "Metal": material("Metal", rough=.45, metal=.35),
    "Eyes": material("Eyes", (.3, 1, .7), glow=(.3, 1, .7), paint=False), "Hot": material("Hot", rough=.4, metal=.3),
}

s = part("body")
# Coat, legs and boots.
wrap(s, [(.90, .0), (1.0, .0), (1.12, .0), (1.26, .0), (1.42, .0), (1.58, .0), (1.70, .0), (1.80, .0)], mat="Main", seg=20)
trousers(s, color=(.22, .25, .27), slim=1.45)
boots(s, .42, color=(.24, .18, .14), cuff=shade(LEATHER, .75), wide=1.5, buckles=None)
skirt(s, 1.06, .44, .15, off=.015, tears=.24, split=.05, pleats=7)
# Neck and head: heavy brow, drowned skin.
s.loft([{"at": (0, y, z), "rx": a, "ry": c, "side": X, "front": Y, "bones": w} for z, y, a, c, w in
    ((1.72, .05, .20, .17, "chest"), (1.80, .11, .15, .14, "neck"), (1.90, .16, .13, .13, "head"))], seg=12, color=shade(SKIN, .8))
HB = "head"
s.loft([{"at": (0, y, z), "rx": a, "ry": c, "side": X, "front": Y, "bones": HB} for z, y, a, c in
    ((1.80, .24, .075, .08), (1.83, .23, .112, .125), (1.88, .215, .125, .145), (1.94, .20, .128, .150), (2.0, .19, .130, .150), (2.07, .175, .118, .135), (2.12, .17, .07, .08))], seg=16, color=SKIN, power=2.3)
s.loft([{"at": (0, y, z), "rx": a, "ry": c, "side": X, "front": Y, "bones": HB} for z, y, a, c in ((1.905, .365, .034, .020), (1.915, .372, .040, .034), (1.95, .358, .026, .026), (1.99, .345, .018, .016))], seg=8, color=shade(SKIN, 1.1))
s.tube([(x, .352 - 1.4 * x * x, 1.978 + .30 * abs(x)) for x in (-.10, -.05, 0, .05, .10)], [.016, .024, .020, .024, .016], HB, color=shade(SKIN, .8), seg=6)
for sx in (-1, 1):
    s.ball((sx * .052, .330, 1.962), .020, HB, WHITE, mat="Eyes", seg=8, rows=5, squash=(1.1, .7, .8))
    s.ball((sx * .125, .19, 1.94), .034, HB, shade(SKIN, .95), seg=7, rows=5, squash=(.5, 1, 1.3))
# Iron helm with nose guard and whalebone horns.
s.loft([{"at": (0, .185, z), "rx": a, "ry": a * 1.14, "side": X, "front": Y, "bones": HB} for z, a in ((2.005, .143), (2.01, .152), (2.045, .152), (2.05, .144), (2.10, .132), (2.15, .096), (2.18, .045), (2.185, .01))], seg=16, color=DARK_IRON, mat="Metal", caps=(False, True))
s.loft([{"at": (0, .185, z), "rx": a, "ry": a * 1.14, "side": X, "front": Y, "bones": HB} for z, a in ((2.0, .150), (2.004, .163), (2.042, .163), (2.046, .150))], seg=16, color=RUST, mat="Metal", caps=(False, False))
s.box((0, .375, 1.975), (.036, .022, .13), color=RUST, bones=HB, mat="Metal", taper=.7)
s.tube([(0, .185 + .172 * math.cos(math.radians(a)), 2.045 + .140 * math.sin(math.radians(a))) for a in range(5, 180, 17)], .014, HB, color=RUST, mat="Metal", seg=5)
for i in range(10):
    a = 2 * math.pi * i / 10
    s.ball((math.sin(a) * .164, .185 + math.cos(a) * .187, 2.023), .011, HB, BRASS, mat="Metal", seg=5, rows=2)
for sx in (-1, 1):
    pts = [V((sx * .14, .17, 2.06)), V((sx * .25, .16, 2.09)), V((sx * .345, .19, 2.17)), V((sx * .375, .24, 2.29)), V((sx * .345, .29, 2.40))]
    s.tube(pts, [.050, .046, .036, .023, .003], HB, color=BONE, seg=8)
    for k, r in ((0, .056), (1, .050)):
        q = pts[0].lerp(pts[1], .25 + .5 * k)
        s.tube([q - V((sx * .012, 0, .003)), q + V((sx * .012, 0, .003))], r, HB, color=RUST, mat="Metal", seg=9)
# Kelp beard.
BW = lambda p: blend(-p.z, [(-1.86, "head"), (-1.74, "beard"), (-1.60, "beard"), (-1.44, "beard_2"), (9, "beard_2")])  # noqa: E731
for row, (n, ln, r, back) in enumerate(((13, .38, .044, .03), (11, .50, .050, .0), (7, .30, .036, -.02))):
    for i in range(n):
        a = math.radians(-78 + 156 * i / (n - 1))
        p = V((math.sin(a) * .108, .235 - back + math.cos(a) * .118, 1.865 + .02 * abs(math.sin(a)) - .012 * row))
        k = ln * (.5 + .5 * math.cos(a)) * s.rng.uniform(.8, 1.12)
        s.spike(p, p + V((math.sin(a) * .06, .05 * math.cos(a), -k)), r, BW, mix(KELP, KELP_LIGHT, s.rng.random() * .75), seg=5, flat=.5, bend=(math.sin(a) * .03, .05 * math.cos(a), 0))
for x, z in ((-.05, 1.70), (.06, 1.62), (0, 1.52)):  # bladder pods
    s.ball((x, .40, z), .020, BW, (.60, .62, .30), seg=7, rows=5)

# Hull planks strapped over chest and belly.
s = part("hull")
for sg in (1, -1):
    n = 7
    for i in range(n):
        z0 = 1.085 + i * .088
        tone = shade(PLANK, .82 + .13 * ((i * 5) % 4))
        half = 62 - (4 if i in (0, 6) else 0)

        def strake(u, v, z0=z0, i=i, sg=sg, half=half):
            a = (u - .5) * 2 * half + (0 if sg > 0 else 180)
            return on_body(a, z0 + .094 * v, .034 + .020 * (1 - v)) + V((0, 0, .006 * math.sin(u * 9 + i)))
        s.sheet(strake, 12, 1, .030, torso_w, color=tone, under=shade(tone, .5))
        for u in (.08, .92):
            p = strake(u, .5)
            s.ball(p + V((p.x, p.y, 0)).normalized() * .016, .013, torso_w(p), (.30, .30, .31), mat="Metal", seg=5, rows=2)
    for a in (-34, 34):  # iron ribs
        s.sheet(lambda u, v, a=a, sg=sg: on_body(a + (u - .5) * 13 + (0 if sg > 0 else 180), 1.075 + .625 * v, .064), 2, 8, .014, torso_w, color=RUST, mat="Metal")
        for z in (1.13, 1.30, 1.47, 1.64):
            s.ball(on_body(a + (0 if sg > 0 else 180), z, .076), .017, torso_w(V((0, 0, z))), DARK_IRON, mat="Metal", seg=6, rows=3)
# A ship's rune, half worn away, carved in the middle planks.
rune(s, on_body(0, 1.44, .060), X, V((0, -.10, 1)).normalized(), .105, "chest", "Eyes", [((0, -1), (0, 1)), ((-.7, 1), (.7, .2)), ((-.7, .2), (.7, 1)), ((-.45, -.6), (.45, -.6))], r=.010)
# Rope belt, three turns, with floats and a hook.
for k in range(3):
    z = 1.015 + .042 * k
    s.tube([on_body(360 * i / 28, z + .008 * math.sin(i * .9 + k), .050 + .006 * (k == 1)) for i in range(29)], .024, "hips", color=shade(OLD_ROPE, .8 + .1 * k), seg=6, caps=False)
s.ball((.02, .415, 1.06), .062, "hips", shade(OLD_ROPE, 1.05), seg=9, rows=6, squash=(1.2, .7, 1))
for x, ln in ((-.01, .30), (.06, .24)):
    s.tube([(x, .425, 1.03), (x * 1.3, .46, .90), (x * 1.6, .47, 1.03 - ln)], .017, "robe_f", color=OLD_ROPE, seg=5)
for a, r, c in ((-58, .070, (.30, .58, .56)), (-78, .052, (.36, .64, .50)), (66, .062, (.30, .56, .62))):
    p = on_body(a, .93, .085)
    s.ball(p, r, {"hips": .8, "thigh_" + ("r" if a > 0 else "l"): .2}, c, seg=10, rows=7)
    for t in (0, 90):
        d = V((math.cos(math.radians(t)), math.sin(math.radians(t)), 0))
        s.tube([p + d * (math.cos(q) * r * 1.06) + Z * (math.sin(q) * r * 1.06) for q in [2 * math.pi * i / 10 for i in range(11)]], .007, "hips", color=OLD_ROPE, seg=4, caps=False)
for a, z, r in ((-20, 1.17, .034), (28, 1.58, .036), (-46, 1.42, .030), (12, 1.10, .024), (150, 1.5, .034), (205, 1.2, .032)):
    p = on_body(a, z, .070)
    barnacles(s, p, V((p.x, p.y, .1)), r, torso_w(p), 4)

# Shoulders of split hull, with kelp hanging off them.
for n, f, sx in SIDES:
    pb = "pauldron_" + n
    for i in range(5):
        c = SH + V((.085 + .012 * i, .20 - .10 * i, .125 - .018 * abs(i - 2)))
        tilt = Matrix.Rotation(math.radians((26 + 3 * i) * sx), 3, "Y") @ Matrix.Rotation(math.radians(5 * (i - 2) * sx), 3, "Z")
        ln = .42 - .05 * ((i * 2) % 3)
        s.box(f(c), (ln, .096, .044), axes=tilt, color=shade(PLANK, .85 + .1 * ((i * 3) % 4)), bones=pb, bevel=.3)
        s.spike(f(c + V((ln * .42, 0, -.085))), f(c + V((ln * .42 + .10, .01, -.15))), .040, pb, shade(PLANK, .9), seg=4, flat=.5)
        s.ball(f(c + V((.12, 0, -.032))), .016, pb, DARK_IRON, mat="Metal", seg=5, rows=3)
    for y in (-.12, .11):
        s.tube([f(SH + V((x, y, z))) for x, z in ((-.09, .20), (.04, .185), (.16, .125), (.27, .055))], .020, pb, color=RUST, mat="Metal", seg=5, flat=.5)
    barnacles(s, f(SH + V((.16, .10, .135))), f(V((.4, .1, 1))), .042, pb, 5)
    barnacles(s, f(SH + V((.07, -.10, .175))), f(V((.3, 0, 1))), .032, pb, 4)
    for i in range(7):
        p = SH + V((.20 - .012 * abs(i - 3), .21 - .07 * i, .03))
        s.spike(f(p), f(p + V((.05, 0, -.28 * s.rng.uniform(.6, 1.2)))), .030, {pb: .6, "upper_" + n: .4}, mix(KELP, KELP_LIGHT, s.rng.random() * .7), seg=4, flat=.4)
    # Bare arms with rope and iron.
    sleeve(s, [(-.05, .150), (.12, .160), (.35, .140), (.7, .118), (1.0, .104), (1.25, .118), (1.55, .104), (1.98, .078)], mat="Detail", color=SKIN, only=n)
    sleeve(s, [(-.10, .165), (.10, .176), (.34, .158), (.36, .142)], mat="Main", only=n)
    for i in range(4):
        t = 1.42 + i * .13
        sleeve(s, [(t - .055, .108 - .006 * i), (t - .03, .124 - .007 * i), (t + .03, .122 - .007 * i), (t + .055, .104 - .006 * i)], mat="Detail", color=shade(OLD_ROPE, 1 - .12 * (i % 2)), seg=10, only=n)
    sleeve(s, [(.60, .122), (.61, .137), (.72, .133), (.73, .116)], mat="Metal", color=RUST, only=n)
hands(s, "Detail", SKIN, size=1.65)
for n, f, sx in SIDES:  # knee planks
    for i in range(3):
        s.box(f(V((.150 + figure.SPREAD + (i - 1) * .055, .165, .52))), (.050, .030, .20 - .03 * abs(i - 1)), color=shade(PLANK, .9 + .1 * i), bones={"shin_" + n: .6, "thigh_" + n: .4}, bevel=.3)
    s.tube([f(V((.150 + figure.SPREAD + .150 * math.sin(t), -.005 + .180 * math.cos(t), .53))) for t in [2 * math.pi * i / 14 for i in range(15)]], .014, {"shin_" + n: .6, "thigh_" + n: .4}, color=OLD_ROPE, seg=5, caps=False)

# Broken mast and torn sail on his back.
s = part("rigging")
m0, m1 = V((.02, -.40, 1.02)), V((.22, -.47, 2.62))
s.loft([{"at": m0.lerp(m1, t), "rx": r, "ry": r, "up": Y, "bones": "mast"} for t, r in ((0, .060), (.3, .064), (.7, .056), (1, .050))], seg=9, color=PLANK)
for i in range(6):  # splintered top
    a = i * 1.05
    p = m1 + V((math.cos(a) * .028, math.sin(a) * .028, -.02))
    s.spike(p, p + V((.02, 0, .10 + .07 * (i % 3))), .024, "mast", shade(PLANK, 1.35), seg=4)
for t in (.12, .45, .80):
    q = m0.lerp(m1, t)
    for k in range(3):
        s.tube([q + V((math.cos(a) * .068, math.sin(a) * .068, .026 * k)) for a in [2 * math.pi * i / 9 for i in range(10)]], .013, "mast", color=OLD_ROPE, seg=4, caps=False)
y0, y1 = V((-.44, -.50, 2.36)), V((.62, -.46, 2.52))
s.loft([{"at": y0.lerp(y1, t), "rx": r, "ry": r, "up": Y, "bones": "mast"} for t, r in ((0, .022), (.5, .034), (1, .020))], seg=7, color=shade(PLANK, .85))
SW = lambda p: blend(-p.z, [(-2.42, "mast"), (-2.25, "sail_1"), (-2.08, "sail_1"), (-1.90, "sail_2"), (9, "sail_2")])  # noqa: E731


def sail(u, v):
    p = y0.lerp(y1, .03 + .90 * u)
    ln = .62 + .52 * abs(math.sin(u * 7.3 + .6)) ** 1.6 + .20 * math.sin(u * 19)
    return p + V((.03 * math.sin(v * 5), -.045 - .13 * math.sin(math.pi * v * .8) + .03 * math.sin(u * 16) * v, -.03 - ln * v))


s.sheet(sail, 16, 7, .012, SW, color=lambda u, v: shade(mix(SAIL, (.36, .46, .40), .75 * v ** 2), .95 + .08 * (int(u * 8) % 2)), under=paint(.50, .47, .38, "cloth"))
for i in range(9):
    q = y0.lerp(y1, .05 + .11 * i)
    s.tube([q + V((0, math.cos(a) * .036, math.sin(a) * .036)) for a in [2 * math.pi * k / 7 for k in range(8)]], .008, "mast", color=OLD_ROPE, seg=4, caps=False)
s.tube([y1, y1 + V((.02, .02, -.35)), y1 + V((-.04, .05, -.66))], .010, SW, color=OLD_ROPE, seg=4)
s.ball(y1 + V((-.04, .05, -.69)), .045, "sail_1", RUST, mat="Metal", seg=7, rows=5)
s.tube([on_body(a, z, .080) for a, z in ((40, 1.68), (20, 1.52), (-10, 1.36), (-45, 1.22), (-80, 1.12), (-120, 1.08), (-165, 1.08))], .026, torso_w, color=shade(OLD_ROPE, .9), seg=6)

# Harpoon. The grip points forward (+Y) at rest.
s = part("weapon_harpoon")
G = PALM
s.loft([{"at": G + V((.004 * math.sin(i), -.92 + .235 * i, .004 * math.cos(i * 1.7))), "rx": .026, "ry": .026, "side": X, "front": Z, "bones": "weapon"} for i in range(9)], seg=8, color=PLANK)
for y in (-.88, -.16, .16, .62, .90):
    s.loft([{"at": G + V((0, y + d, 0)), "rx": q, "ry": q, "side": X, "front": Z, "bones": "weapon"} for d, q in ((-.026, .026), (-.02, .036), (.02, .036), (.026, .026))], seg=8, color=OLD_ROPE if abs(y) < .5 else RUST, mat="Detail" if abs(y) < .5 else "Metal")
for sx in (-1, 1):  # head: a broad barbed blade
    rows = [(.94, .022, .018), (1.02, .050, .020), (1.16, .085, .020), (1.36, .045, .014), (1.52, .003, .003)]
    for (ya, wa, ta), (yb, wb, tb) in zip(rows, rows[1:]):
        q = [[s.point(G + V((o * sx * t, y, w * k)), "weapon") for k, o in ((1, 0), (0, 1), (-1, 0))] for y, w, t in ((ya, wa, ta), (yb, wb, tb))]
        for i in range(2):
            s.face([q[0][i], q[1][i], q[1][i + 1], q[0][i + 1]][::sx], (.62, .68, .70), "Hot")
for a in range(4):
    d = V((math.cos(a * math.pi / 2), 0, math.sin(a * math.pi / 2)))
    s.spike(G + V((0, 1.04, 0)) + d * .035, G + V((0, .84, 0)) + d * .135, .022, "weapon", (.70, .74, .76), mat="Hot", seg=4)
s.tube([G + V((0, .90, -.03)), G + V((.03, .76, -.16)), G + V((.02, .55, -.20)), G + V((.0, .36, -.14)), G + V((0, .20, -.03))], .010, "weapon", color=OLD_ROPE, seg=5)

# Anchor, hanging from the left hand.
s = part("weapon_anchor")
A = left(PALM)
s.loft([{"at": A + V((0, y, 0)), "rx": r, "ry": r, "side": X, "front": Z, "bones": "anchor"} for y, r in ((-.10, .032), (0, .030), (.3, .036), (.62, .046))], seg=8, color=DARK_IRON, mat="Metal")
s.tube([A + V((0, -.16 + .062 * math.cos(a), .062 * math.sin(a))) for a in [2 * math.pi * i / 12 for i in range(13)]], .018, "anchor", color=RUST, mat="Metal", seg=6, caps=False)
s.tube([A + V((x, .08, 0)) for x in (-.17, 0, .17)], [.022, .030, .022], "anchor", color=shade(PLANK, .9), seg=7)
arc = [A + V((0, .60 - .28 * (abs(t) ** 2), .40 * t)) for t in (-1, -.75, -.5, -.25, 0, .25, .5, .75, 1)]
s.tube(arc, [.024, .038, .050, .058, .064, .058, .050, .038, .024], "anchor", color=DARK_IRON, mat="Metal", seg=8)
for sg in (-1, 1):
    tip = A + V((0, .32, sg * .40))
    s.spike(tip + V((0, .075, -sg * .01)), tip + V((0, -.15, sg * .06)), .070, "anchor", RUST, mat="Metal", seg=4, flat=.5)
    barnacles(s, A + V((.045, .52, sg * .20)), (1, 0, 0), .030, "anchor", 4)
for i in range(4):
    p = A + V((.01 * i - .02, .30 + .05 * i, .02))
    s.spike(p, p + V((.03, .20, .02)), .024, "anchor", mix(KELP, KELP_LIGHT, i / 4), seg=4, flat=.4)

figure.build_parts(arm, MATS)

# ------------------------------------------------------------------ movement
m = Mover(arm, palm=.13)
REST = {"move": (0, 0, -.05), "hips": (-5, 0, 6), "spine": (-7, 0, -2), "chest": (-9, 0, -2), "neck": (8, 0, 0), "head": (12, 0, -2),
    "reach_r": (.70, .36, 1.20), "point": (.02, .10, 1), "reach_l": (-.74, .16, .98), "point_l": (0, .10, -1), "foot_l": (.12, 0, 0, -.02), "foot_r": (-.10, 0, 0, .03)}


def idle(t):
    a, c = math.sin(TAU * t), math.sin(TAU * t - .9)
    return plus(REST, {"move": (.012 * a, 0, -.010 * c), "spine": (1.6 * c, 0, 0), "chest": (2.4 * c, 0, 1.4 * a), "head": (-1.5 * c, 0, -4 * a), "reach_r": (0, .006 * a, .012 * c),
        "reach_l": (0, .02 * a, .012 * c), "point_l": (.03 * a, .05 * c, 0), "beard": (3 * c, 0, 0), "mast": (0, 1.2 * a, 0)})


def seq(points):
    return keys([(t, put(REST, p)) for t, p in points])


def tremble(f, start, amount=1.0):
    """The strain of holding a heavy pose."""
    return lambda t: plus(f(t), {"chest": (0, 0, amount * math.sin(t * 90)), "reach_r": (0, 0, .004 * amount * math.sin(t * 110))}) if t > start else f(t)


m.clip("idle", 3.6, idle, step=6)
m.clip("walk", 1.1, walk(REST, step=.82, lift=.14, bob=.030, roll=9))
AIM = {**twist(-44, 8, .06, -.05, head=22), "foot_l": (.30, 0, 0, -.02), "foot_r": (-.26, 0, 0, .06), "reach_r": (.50, -.16, 2.02), "point": (.60, .80, -.16), "reach_l": (-.44, .62, 1.62), "point_l": (0, .2, -1)}
# (the chest is turned right, so "forward" for the harpoon is to its left)
AIM["point"] = (-.62, .78, -.14)
m.clip("harpoon_windup", 3.0, tremble(seq([(0, {}), (.10, {**twist(-16, 2, .05), "reach_r": (.74, .10, 1.50), "point": (0, .5, .85)}), (.27, AIM), (.90, {**AIM, "reach_r": (.52, -.22, 2.04)}), (1, {**AIM, "reach_r": (.52, -.26, 2.03)})]), .3))
m.clip("harpoon_throw", 1.1, seq([(0, AIM), (.12, {**twist(34, -26, .14, .16, head=-18), "foot_l": (.34, 0, 0, -.02), "foot_r": (-.34, .06, -30, .06), "reach_r": (.36, .88, 1.50), "point": (.45, .85, -.25), "reach_l": (-.72, -.20, 1.20), "point_l": (0, -.5, -1)}),
    (.45, {**twist(38, -28, .15, .16, head=-18), "foot_l": (.34, 0, 0, -.02), "foot_r": (-.34, .06, -30, .06), "reach_r": (.20, .80, 1.24), "point": (.45, .75, -.45), "reach_l": (-.72, -.18, 1.18), "point_l": (0, -.4, -1)}), (1, {})]), step=1)
HIGH = {**twist(10, 24, -.02, -.06), "head": (4, 0, -6), "foot_l": (.22, 0, 0, -.04), "foot_r": (-.24, 0, 0, .05), "reach_l": (-.34, .02, 2.36), "point_l": (.05, -.78, .62), "reach_r": (.60, .20, 2.10), "point": (-.35, .55, .75)}
m.clip("smash_windup", 1.8, tremble(seq([(0, {}), (.25, {**twist(22, -14, .12), "reach_l": (-.70, -.10, .98), "point_l": (0, -.4, -1), "reach_r": (.74, .30, 1.36)}), (.80, HIGH), (1, {**HIGH, "reach_l": (-.34, -.04, 2.37)})]), .8, 1.2))
DOWN = {**twist(6, -56, .26, .20, head=0), "head": (26, 0, 0), "foot_l": (.38, 0, 0, -.05), "foot_r": (-.28, .05, -28, .06), "reach_l": (-.16, .84, 1.30), "point_l": (.05, .86, -.10), "reach_r": (.66, .20, 1.40), "point": (.35, -.45, .85)}
m.clip("smash", 1.3, seq([(0, HIGH), (.10, DOWN), (.17, {**DOWN, "reach_l": (-.16, .84, 1.36)}), (.22, DOWN), (.55, DOWN), (1, {})]), step=1)
m.clip("toss", 1.2, seq([(0, {}), (.18, {**twist(18, -30, .18), "reach_l": (-.62, .40, .96), "reach_r": (.66, .30, 1.10)}), (.38, {**twist(-14, 26, -.02, -.05), "reach_l": (-.46, -.06, 2.24), "point_l": (0, -.6, .7), "reach_r": (.62, .06, 1.90), "point": (.1, -.3, 1)}),
    (.52, {**twist(26, -28, .12, .12), "reach_l": (-.36, .86, 1.76), "point_l": (0, .9, .2), "reach_r": (.72, .10, 1.36)}), (.66, {**twist(30, -30, .13, .12), "reach_l": (-.24, .78, 1.40), "point_l": (0, .7, -.6), "reach_r": (.72, .08, 1.34)}), (1, {})]), step=1)
m.clip("undertow", 1.25, seq([(0, {}), (.20, {**twist(0, -34, .12, .12), "reach_l": (-.46, .90, 1.44), "point_l": (0, .9, -.5), "reach_r": (.52, .90, 1.44), "point": (0, .35, .9)}), (.34, {**twist(0, -36, .13, .12), "reach_l": (-.48, .92, 1.40), "point_l": (0, .9, -.6), "reach_r": (.54, .92, 1.40), "point": (0, .35, .9)}),
    (.62, {**twist(0, 18, .06, -.10), "foot_l": (.24, 0, 0, -.02), "foot_r": (-.28, 0, 0, .05), "reach_l": (-.76, -.12, 1.16), "point_l": (0, -.3, -1), "reach_r": (.76, -.02, 1.24), "point": (.1, -.25, 1)}), (.76, {**twist(0, 16, .06, -.10), "foot_l": (.24, 0, 0, -.02), "foot_r": (-.28, 0, 0, .05), "reach_l": (-.76, -.12, 1.16), "point_l": (0, -.3, -1), "reach_r": (.76, -.02, 1.24), "point": (.1, -.25, 1)}), (1, {})]), step=1)
m.clip("swing", .85, seq([(0, {}), (.18, {**twist(34, 4, .05), "reach_l": (-.82, -.12, 1.40), "point_l": (-.6, -.6, .2)}), (.36, {**twist(-26, -20, .10, .10), "reach_l": (-.10, .86, 1.34), "point_l": (.7, .7, -.1)}), (.56, {**twist(-34, -18, .09, .08), "reach_l": (.06, .72, 1.24), "point_l": (.9, .1, -.3)}), (1, {})]), step=1)
KNEES = {"move": (0, -.02, -.50), "hips": (-6, 0, 8), "spine": (-12, 0, 0), "chest": (-14, 0, 6), "neck": (-10, 0, 0), "head": (-14, 0, 0), "foot_l": (.10, .02, -10, -.02), "foot_r": (-.40, .03, -62, .04), "reach_r": (.62, .52, 1.42), "point": (-.05, .28, 1), "reach_l": (-.72, .22, .96), "point_l": (-.3, .3, -1)}
FLAT = {"move": (0, .30, -.70), "hips": (-84, 0, 10), "spine": (-4, 0, 0), "chest": (-2, 0, 0), "neck": (8, 0, 0), "head": (6, 0, 30), "thigh_l": (6, 6, 0), "shin_l": (-14, 0, 0), "thigh_r": (4, -8, 0), "shin_r": (-20, 0, 0),
    "reach_r": (.80, .12, 1.98), "point": (.8, 0, .5), "reach_l": (-.74, .16, 1.90), "point_l": (-.7, 0, .6)}


def death(t):
    """Staggers, drops to his knees, then falls on his face."""
    if t < .62:
        return keys([(0, REST), (.12, put(REST, {**twist(-20, 26, .02, -.10), "reach_l": (-.88, .10, 1.60), "point_l": (-.4, 0, -1), "reach_r": (.84, .14, 1.60)})), (.38, put(REST, KNEES)), (.62, put(REST, {**KNEES, "chest": (-20, 0, 6)}))])(t)
    k = min(1, (t - .62) / .26)
    k = k * k
    legs = {"thigh_l": (52, 4, 0), "shin_l": (-96, 0, 0), "thigh_r": (8, -4, 0), "shin_r": (-100, 0, 0)}
    a = {**{k_: v for k_, v in KNEES.items() if not k_.startswith("foot")}, "chest": (-20, 0, 6), **legs}
    out = {}
    for n in set(a) | set(FLAT):
        p, q = a.get(n, (0, 0, 0)), FLAT.get(n, (0, 0, 0))
        out[n] = tuple(x + (y - x) * k for x, y in zip(p, q))
    return out


m.clip("death", 2.4, death, step=1)

out = sys.argv[-1] if sys.argv[-1].endswith(".glb") else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models", "brannoc.glb")
export(os.path.abspath(out))
print("wrote", os.path.abspath(out), os.path.getsize(out) // 1024, "KB")
