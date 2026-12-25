"""Builds Hrafnkel the Unwritten: the drowned jarl, crowned, with his name scratched off his own sword.

    python tools/blender/hrafnkel.py [output.glb]

"Main" is his mail, coloured by the game (and tinted when he is Soaked). "Crown" and "Blade" glow;
the game turns them up for Tidal Crown and Unwritten Blade.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import figure  # noqa: E402
from figure import *  # noqa: E402,F403
from mathutils import Matrix  # noqa: E402

from kit import Mover, export, keys, material, mix, paint, shade, skeleton  # noqa: E402

SKIN = paint(.60, .72, .76, "hide")
BEARD = paint(.86, .90, .94, "hairy")
CLOAK, CLOAK_IN = paint(.12, .24, .40, "cloth"), paint(.07, .11, .18, "cloth")
FUR = paint(.34, .33, .36, "hairy")
IRON = paint(.46, .50, .55, "iron")
TARNISH = paint(.30, .44, .42, "iron")
OAK = paint(.34, .25, .18, "wood")
KELP = paint(.18, .34, .26, "hairy")

figure.empty_scene()
figure.fit(shoulder=(.265, .0, 1.51), elbow=(.375, -.07, 1.22), wrist=(.415, .05, .955), grip=.098, spread=.022,
    torso=[(.90, .165, .135, 0), (1.0, .185, .150, .0), (1.10, .188, .152, .005), (1.22, .200, .160, .008), (1.36, .235, .175, .004), (1.47, .262, .165, -.004), (1.55, .220, .135, -.010), (1.60, .105, .095, .0), (1.64, .078, .078, .01)])
from figure import EL, PALM, SH, WR  # noqa: E402

b = figure.body_bones()
for n in list(b):
    if n.startswith(("braid_", "hair_")):
        del b[n]
b["beard"] = ("head", (0, .135, 1.70), (0, .185, 1.50))
b["beard_2"] = ("beard", (0, .185, 1.50), (0, .215, 1.24))
for i, (y, z) in enumerate(((-.19, 1.50), (-.25, 1.20), (-.29, .90), (-.33, .60), (-.38, .28))):
    if i < 4:
        nxt = ((-.25, 1.20), (-.29, .90), (-.33, .60), (-.38, .28))[i]
        b[f"cape_{i + 1}"] = (f"cape_{i}" if i else "chest", (0, y, z), (0, *nxt))
hand_bones(b, "l")
arm = skeleton("Hrafnkel", b)
MATS = {
    "Main": material("Main", rough=.55, metal=.3), "Detail": material("Detail"), "Metal": material("Metal", rough=.45, metal=.4),
    "Crown": material("Crown", (.95, .8, .35), rough=.35, metal=.4), "Blade": material("Blade", (.7, .88, 1), rough=.25),
    "Eyes": material("Eyes", (.55, .85, 1), glow=(.55, .85, 1), paint=False),
}

s = part("body")
# Mail over a padded coat, rows of rings shown as fine steps.
rows = []
for i in range(17):
    z = 1.00 + .036 * i
    rows += [(z, .010, shade(WHITE, .74)), (z + .026, .016, shade(WHITE, 1.0))]
wrap(s, [(.93, .0), *rows, (1.612, .004), (1.64, .0)], mat="Main", seg=22)
trousers(s, color=(.20, .20, .24), slim=1.12)
boots(s, .40, color=(.24, .19, .16), cuff=FUR, wide=1.15, buckles=None)
for n, f, sx in SIDES:  # iron greaves with a gold rim
    for z0, z1, r in ((.15, .37, .092),):
        s.sheet(lambda u, v, f=f: f(V((figure.SPREAD + .150 - .05 * (.15 + .22 * v - .11) + math.sin((u - .5) * 2.6) * (r + .010 * v), -.018 + math.cos((u - .5) * 2.6) * (r + .022 + .012 * v), z0 + (z1 - z0) * v + .035 * v * (1 - abs(u - .5) * 2)))), 8, 4, .012, "shin_" + n, color=IRON, mat="Metal")
    s.ball(f(V((figure.SPREAD + .138, .105, .455))), .052, {"shin_" + n: .5, "thigh_" + n: .5}, IRON, mat="Metal", seg=9, rows=6, squash=(1, .6, 1.1))
skirt(s, 1.02, .47, .085, off=.018, pleats=11, split=.035, seg=32, hem=(.86, .72, .36), hem_mat="Metal")
skirt(s, 1.03, .80, .050, off=.030, pleats=5, tears=.05, split=.11, seg=24, mat="Detail", color=shade(LEATHER, .8))
# Belt with a great gold buckle, tongue, pouch and keys to a barrow no one opens.
belt(s, 1.045, color=DARK_LEATHER, buckle=None, h=.036, off=.034)
s.loft([{"at": on_body(0, 1.045, .040) + Y * y, "rx": r, "ry": r, "side": X, "front": Z, "bones": "hips"} for y, r in ((-.01, .062), (.012, .064), (.022, .050), (.020, .036), (.030, .020))], seg=12, color=WHITE, mat="Crown")
s.box(on_body(0, .90, .058), (.052, .014, .24), color=DARK_LEATHER, bones={"hips": .5, "robe_f": .5}, bevel=.3)
s.spike(on_body(0, .79, .062), on_body(0, .73, .066), .030, {"hips": .4, "robe_f": .6}, WHITE, mat="Crown", flat=.4)
for a in range(-150, 181, 30):
    if abs(a) > 20:
        p = on_body(a, 1.045, .038)
        s.ball(p, .013, "hips", (.80, .66, .34), mat="Metal", seg=6, rows=4)
p = on_body(-52, .985, .070)
s.tube([p + V((.030 * math.cos(t), .010, .030 * math.sin(t))) for t in [2 * math.pi * i / 10 for i in range(11)]], .005, "hips", color=TARNISH, mat="Metal", seg=4, caps=False)
for i in range(3):
    q = p + V((.014 * (i - 1), .012, -.030))
    s.tube([q, q - Z * (.075 + .015 * i)], .005, "hips", color=TARNISH, mat="Metal", seg=4)
    s.box(q - Z * (.075 + .015 * i) + X * .010, (.020, .006, .016), color=TARNISH, bones="hips", mat="Metal")
# A breast collar of gold plaques, each with a rune hammered flat.
for i, a in enumerate((-46, -28, -10, 10, 28, 46)):
    c = on_body(a, 1.440 + .030 * abs(a / 46) ** 2, .032)
    d = V((c.x * .8, c.y + .05, 0)).normalized()
    side = Z.cross(d)
    s.box(c, (.062, .014, .082), axes=Matrix((side, d, Z)).transposed(), color=(.82, .68, .36), bones="chest", mat="Metal", bevel=.35)
    s.tube([c + d * .010 + side * .018 - Z * .024, c + d * .010 - side * .016 + Z * .022], .004, "chest", color=(.30, .24, .16), seg=4)
    s.tube([c + d * .010 - side * .016 - Z * .020, c + d * .010 + side * .018 + Z * .026], .004, "chest", color=(.30, .24, .16), seg=4)
s.tube([on_body(a, 1.485 + .030 * abs(a / 60) ** 2, .024) for a in range(-60, 61, 12)], .008, "chest", color=(.82, .68, .36), mat="Metal", seg=6)
# Sleeves of mail, gold arm rings, bracers.
sleeve(s, [(-.10, .100), (.05, .112), (.25, .100), (.5, .088), (.80, .080), (.98, .084), (1.10, .088), (1.12, .074)], mat="Main", color=WHITE)
sleeve(s, [(1.0, .058), (1.3, .060), (1.7, .050), (1.98, .042)], color=(.22, .20, .24))
sleeve(s, [(1.30, .060), (1.32, .072), (1.40, .072), (1.84, .058), (1.88, .062), (1.93, .062), (1.95, .050)], mat="Metal", color=IRON)
for t, r in ((.62, .098), (.69, .096), (1.36, .078), (1.88, .068)):
    sleeve(s, [(t - .035, r - .012), (t - .028, r), (t + .028, r), (t + .035, r - .012)], mat="Metal", color=(.84, .70, .36))
hands(s, "Detail", SKIN, size=1.18, only="r")
open_hand(s, "l", SKIN, shade(SKIN, .92), thick=1.6, long=.72)
# Shoulder plates: three iron lames with gold rims, seaweed caught under them.
for n, f, sx in SIDES:
    pb = "pauldron_" + n
    for i in range(3):
        k0 = 1 - .10 * i

        def lame(u, v, i=i, f=f, k0=k0):
            a, e = (u - .5) * 3.0, -.38 * (i == 0) + .02 + (.88 + .38 * (i == 0)) * v
            r = .148 * k0 + .006 * (2 - i)
            return f(SH + V((-.050 + .036 * i + math.sin(e) * math.cos(a) * r * 1.15, math.sin(a) * (.30 + .70 * abs(math.sin(e))) * r * 1.10, -.026 - .036 * i + math.cos(e) * r * .95)))
        s.sheet(lame, 10, 4, .011, pb, color=shade(IRON, 1.05 - .08 * i), mat="Metal")
        s.tube([lame(u / 10, 1) for u in range(11)], .008, pb, color=(.82, .68, .36), mat="Metal", seg=5)
    rune(s, f(SH + V((.030, .02, .100))), f(V((.85, 0, -.5))), Y, .030, pb, "Eyes", figure.RUNES[3], r=.0045)
    for i in range(6):
        q = SH + V((.100 - .012 * abs(i - 2.5), .125 - .05 * i, -.025))
        s.spike(f(q), f(q + V((.028, 0, -.17 * s.rng.uniform(.6, 1.2)))), .015, {pb: .5, "upper_" + n: .5}, shade(KELP, s.rng.uniform(.8, 1.5)), seg=4, flat=.4)

# Head: gaunt and pale, eyes lit from inside.
s = part("face")
HB = "head"
s.loft([{"at": (0, y, z), "rx": r, "ry": r * 1.05, "side": X, "front": Y, "bones": w} for z, y, r, w in ((1.60, .0, .078, "chest"), (1.65, .015, .064, "neck"), (1.72, .030, .060, HB))], seg=12, color=shade(SKIN, .7))
s.loft([{"at": (0, y, z), "rx": a, "ry": c, "side": X, "front": Y, "bones": HB} for z, y, a, c in
    ((1.690, .062, .042, .052), (1.715, .055, .062, .076), (1.755, .046, .073, .090), (1.80, .040, .078, .096), (1.85, .034, .083, .102), (1.90, .028, .082, .100), (1.94, .022, .060, .072))], seg=18, color=SKIN, power=2.2)
s.loft([{"at": (0, y, z), "rx": a, "ry": c, "side": X, "front": Y, "bones": HB} for z, y, a, c in ((1.775, .134, .017, .012), (1.782, .143, .019, .017), (1.81, .136, .012, .013), (1.845, .128, .009, .009))], seg=7, color=shade(SKIN, 1.08))
for sx in (-1, 1):
    s.ball((sx * .034, .122, 1.838), .021, HB, shade(SKIN, .38), seg=9, rows=5, squash=(1.1, .5, .75))
    s.ball((sx * .034, .131, 1.837), .0115, HB, WHITE, mat="Eyes", seg=8, rows=5, squash=(1.25, .7, .8))
    s.tube([(sx * .010, .143, 1.853), (sx * .036, .140, 1.867), (sx * .064, .118, 1.862)], [.008, .010, .005], HB, color=BEARD, seg=5)
    s.tube([(sx * .030, .132, 1.795), (sx * .052, .115, 1.803), (sx * .070, .08, 1.812)], [.006, .011, .006], HB, color=shade(SKIN, 1.05), seg=5)
    s.ball((sx * .083, .03, 1.82), .021, HB, SKIN, seg=6, rows=4, squash=(.5, 1, 1.3))
# Beard down to his belt, three braids with gold rings; moustache and hair.
BW = lambda p: blend(-p.z, [(-1.74, HB), (-1.66, "beard"), (-1.52, "beard"), (-1.42, "beard_2"), (9, "beard_2")])  # noqa: E731
for row, (n, ln, r) in enumerate(((13, .40, .021), (11, .50, .024), (7, .34, .019))):
    for i in range(n):
        a = math.radians(-84 + 168 * i / (n - 1))
        q = V((math.sin(a) * .066, .050 + math.cos(a) * .076 - .012 * (row == 2), 1.760 + .040 * abs(math.sin(a)) ** 3 - .014 * row))
        k = ln * (.34 + .66 * math.cos(a) ** 1.5) * s.rng.uniform(.85, 1.1)
        s.spike(q, q + V((math.sin(a) * -.010, .070 * math.cos(a) + .02, -k)), r, BW, shade(BEARD, s.rng.uniform(.74, 1.04)), seg=5, flat=.6, bend=(math.sin(a) * .022, .055 * math.cos(a), 0))
for sx in (-1, 1):
    s.tube([(sx * .004, .150, 1.768), (sx * .030, .148, 1.758), (sx * .052, .135, 1.725), (sx * .060, .140, 1.67), (sx * .056, .160, 1.60)], [.012, .015, .013, .009, .001], BW, color=shade(BEARD, 1.05), seg=6)
for x, z1, n in ((0, 1.22, 9), (-.050, 1.36, 6), (.050, 1.36, 6)):
    for i in range(n):
        t = i / n
        q = V((x * (1 - .2 * t), .178 + .050 * t, 1.62 + (z1 - 1.62) * t))
        s.ball(q, .026 * (1 - .35 * t), BW, shade(BEARD, .84 + .16 * (i % 2)), seg=7, rows=4, squash=(1, .85, 1.25))
    e = V((x * .8, .228, z1))
    s.loft([{"at": e + Z * t, "rx": q_, "ry": q_, "side": X, "front": Y, "bones": "beard_2"} for t, q_ in ((-.016, .014), (-.012, .020), (.012, .021), (.016, .015))], seg=9, color=(.84, .70, .36), mat="Metal")
    s.spike(e - Z * .014, e - Z * .080, .014, "beard_2", BEARD, seg=5)
for i in range(13):
    a = math.radians(96 + 168 * i / 12)
    d = V((math.sin(a), math.cos(a), 0))
    q = V((d.x * .078, .028 + d.y * .088, 1.86))
    s.spike(q, q + V((d.x * .045, d.y * .050 - .01, -.30 * s.rng.uniform(.85, 1.12))), .026, lambda p: blend(-p.z, [(-1.76, HB), (-1.58, "chest"), (9, "chest")]), shade(BEARD, s.rng.uniform(.68, .98)), seg=5, flat=.5, bend=d * .012)
# Helm: a tall cone of iron plates with a boar's crest, inside the crown.
s.loft([{"at": (0, .030, z), "rx": r, "ry": r * 1.16, "side": X, "front": Y, "bones": HB} for z, r in ((1.862, .090), (1.866, .099), (1.90, .099), (1.955, .090), (2.01, .066), (2.055, .036), (2.085, .014), (2.10, .002))], seg=20, color=IRON, mat="Metal", caps=(False, True))
for a in range(0, 360, 45):
    d = V((math.sin(math.radians(a)), math.cos(math.radians(a)) * 1.16, 0))
    s.tube([V((0, .030, z)) + d * (r + .003) for z, r in ((1.88, .099), (1.955, .090), (2.01, .066), (2.055, .036), (2.095, .008))], .006, HB, color=TARNISH, mat="Metal", seg=4)
s.box((0, .152, 1.840), (.020, .012, .080), color=IRON, bones=HB, mat="Metal", taper=.8)
for sx in (-1, 1):  # cheek plates
    s.sheet(lambda u, v, sx=sx: V((sx * (.092 - .010 * v), .030 + .062 * (u - .15) + .02 * v, 1.875 - .115 * v * (1 - .35 * u))), 3, 3, .008, HB, color=IRON, mat="Metal")


def band(u, v):
    a = 2 * math.pi * u
    return V((math.sin(a) * (.106 + .004 * v), .030 + math.cos(a) * (.106 + .004 * v) * 1.16, 1.868 + .036 * v))


s.sheet(band, 28, 1, .010, HB, mat="Crown", color=WHITE)
for i in range(9):
    a = 2 * math.pi * i / 9
    d = V((math.sin(a), math.cos(a) * 1.16, 0))
    tall = .125 if i == 0 else .070 + .022 * (i % 2)
    q = V((0, .030, 1.900)) + d * .110
    s.loft([{"at": q + d * (.010 * t / .1) + Z * t, "rx": w, "ry": .007, "side": Z.cross(d.normalized()), "front": d.normalized(), "bones": HB} for t, w in ((0, .024), (tall * .45, .013), (tall * .62, .020), (tall, .002))], seg=6, color=WHITE, mat="Crown")
    s.ball(V((0, .030, 1.886)) + d * .118, .0095, HB, WHITE, mat="Eyes" if i % 3 == 0 else "Crown", seg=7, rows=4)

# Cloak with a fur mantle, and the shield slung over it.
s = part("cloak")
CW = lambda p: blend(-p.z, [(-1.54, "chest"), (-1.46, "cape_1"), (-1.24, "cape_1"), (-1.10, "cape_2"), (-.94, "cape_2"), (-.80, "cape_3"), (-.64, "cape_3"), (-.46, "cape_4"), (9, "cape_4")])  # noqa: E731


def cloak(u, v):
    x = (u - .5) * 2
    z = 1.59 - 1.44 * v
    half = .270 + .21 * min(1, v * 1.2) ** .8
    fold = .028 * math.sin(u * math.pi * 9) * min(1, v * 2)
    torn = .15 * abs(math.sin(u * 11 + 1)) ** 2 * max(0, v - .8) * 5
    y = -.155 - .05 * min(1, v * 5) - .16 * v + (.13 - .03 * v) * abs(x) ** 2.4 + fold
    return V((x * half, y, z + torn))


s.sheet(cloak, 20, 11, .012, CW, color=lambda u, v: mix(CLOAK, (.16, .36, .42), .9 * max(0, v - .55) * 2) if 0.06 < u < .94 else shade(CLOAK, 1.35), under=CLOAK_IN)
for row, (n, z, off, ln) in enumerate(((26, 1.555, .050, .125), (24, 1.585, .030, .11), (20, 1.612, .012, .09))):
    for i in range(n):
        a = -152 + 304 * i / (n - 1)
        if abs(a) < 26 + 5 * row:
            continue
        d = V((math.sin(math.radians(a)), math.cos(math.radians(a)), 0))
        q = on_body(a, z - .035 * abs(d.x) ** 2, off + .045 * max(0, -d.y))
        n_ = "r" if d.x > 0 else "l"
        s.spike(q, q + d * .045 + V((0, 0, -ln * s.rng.uniform(.8, 1.25))), .030, {"chest": 1 - .35 * abs(d.x), "pauldron_" + n_: .35 * abs(d.x)}, shade(FUR, s.rng.uniform(.7, 1.45)), seg=5, flat=.6, bend=d * .022)
for sx in (-1, 1):
    q = on_body(sx * 38, 1.545, .066)
    d = V((q.x * .6, q.y + .02, 0)).normalized()
    s.loft([{"at": q + d * t, "rx": r, "ry": r, "side": Z.cross(d), "front": Z, "bones": "chest"} for t, r in ((-.02, .030), (.0, .034), (.010, .026), (.008, .016), (.018, .008))], seg=11, color=(.86, .72, .38), mat="Metal")
s.tube([on_body(a, 1.535 - .030 * math.cos(math.radians(a * 2.2)), .070) for a in (-38, -20, 0, 20, 38)], .009, "chest", color=(.86, .72, .38), mat="Metal", seg=6)
SC, SO = V((.0, -.335, 1.30)), V((0, -1, .12)).normalized()
SU = X.cross(SO).normalized()
for i in range(7):  # planks
    x0 = -.27 + .54 * i / 7
    x1 = x0 + .54 / 7 - .004
    s.sheet(lambda u, v, x0=x0, x1=x1: SC + X * (x0 + (x1 - x0) * u) + SU * ((v - .5) * 2 * math.sqrt(max(.0004, .275 ** 2 - (x0 + (x1 - x0) * u) ** 2))) + SO * (.03 - .28 * (x0 + (x1 - x0) * u) ** 2), 2, 6, .020, "chest", color=shade(mix(OAK, CLOAK, .55 if i % 2 else 0), .9 + .1 * ((i * 3) % 3)))
s.tube([SC + X * (.278 * math.cos(t)) + SU * (.278 * math.sin(t)) for t in [2 * math.pi * i / 26 for i in range(27)]], .017, "chest", color=IRON, mat="Metal", seg=6, caps=False)
s.ball(SC + SO * .035, .078, "chest", IRON, mat="Metal", seg=13, rows=8, squash=(1, .75, 1))
s.tube([SC + SO * .035 + X * (.086 * math.cos(t)) + SU * (.086 * math.sin(t)) for t in [2 * math.pi * i / 16 for i in range(17)]], .010, "chest", color=(.84, .70, .36), mat="Metal", seg=5, caps=False)
for i in range(5):  # his name, scratched out
    a = math.radians(90 - 72 * i)
    q = SC + X * (.180 * math.cos(a)) + SU * (.180 * math.sin(a)) + SO * .042
    rune(s, q, X, SU, .038, "chest", "Eyes", figure.RUNES[i % 4], r=.0050)
    s.tube([q + X * .045 + SU * .030 + SO * .004, q - X * .045 - SU * .026 + SO * .004], .007, "chest", color=(.10, .08, .08), seg=4)
barnacles(s, SC + X * -.20 - SU * .13 + SO * .03, SO, .020, "chest", 5)
barnacles(s, SC + X * .235 + SU * .06 + SO * .03, SO, .016, "chest", 4)

# The Unwritten Blade: broad, pale, with empty rune beds down the middle.
s = part("sword")
G = PALM
W = "weapon"
s.loft([{"at": G + Y * y, "rx": r, "ry": r, "side": X, "front": Z, "bones": W} for y, r in ((-.15, .017), (-.08, .020), (0, .018), (.08, .020), (.11, .018))], seg=8, color=DARK_LEATHER)
for y in (-.12, -.06, 0, .06):
    s.loft([{"at": G + Y * (y + t), "rx": r, "ry": r, "side": X, "front": Z, "bones": W} for t, r in ((-.007, .018), (0, .024), (.007, .018))], seg=8, color=(.84, .70, .36), mat="Metal")
s.ball(G - Y * .180, .036, W, WHITE, mat="Crown", seg=10, rows=7, squash=(.75, 1, 1.1))
s.ball(G - Y * .214, .014, W, WHITE, mat="Eyes", seg=7, rows=5)
for sg in (-1, 1):
    s.tube([G + V((0, .118, 0)), G + V((0, .128, sg * .08)), G + V((0, .155, sg * .150)), G + V((0, .200, sg * .185))], [.026, .022, .017, .006], W, color=WHITE, mat="Crown", seg=7, flat=.8)
edge = [(.13, .052), (.18, .060), (.55, .056), (1.00, .052), (1.22, .046), (1.38, .002)]
for sx in (-1, 1):
    ids = [[s.point(G + V((sx * t, y, w * k)), W) for k, t in ((-1, 0), (-.42, .013), (-.36, .008), (.36, .008), (.42, .013), (1, 0))] for y, w in edge]
    for p0, p1 in zip(ids, ids[1:]):
        for i in range(5):
            s.face([p0[i], p1[i], p1[i + 1], p0[i + 1]][::sx], (1, 1, 1) if i in (0, 4) else ((.42, .52, .62) if i == 2 else (.72, .82, .90)), "Blade")
    for i in range(6):
        c = G + V((sx * .0095, .28 + .14 * i, 0))
        rune(s, c, Z * sx, Y, .026, W, "Eyes", [((-.7, -1), (.7, -1)), ((-.7, 1), (.7, 1)), ((-.7, -1), (-.7, 1)), ((.7, -1), (.7, 1))], r=.0030)

figure.build_parts(arm, MATS)

# ------------------------------------------------------------------ movement
m = Mover(arm, palm=.098)
REST = {"move": (0, 0, -.045), "hips": (0, 0, -8), "spine": (-1, 0, 2), "chest": (2, 0, 4), "neck": (-2, 0, 0), "head": (-2, 0, 2),
    "reach_r": (.46, .20, 1.02), "point": (.30, .78, -.34), "reach_l": (-.44, .10, 1.00), "point_l": (.10, .35, -.95), "claw_l": (-14, 0, 0), "foot_l": (.08, 0, 0, -.01), "foot_r": (-.10, 0, 0, .02), "cape_1": (-3, 0, 0)}


def idle(t):
    a, c = math.sin(TAU * t), math.sin(TAU * t - .9)
    return plus(REST, {"move": (.006 * a, 0, -.005 * c), "spine": (.8 * c, 0, 0), "chest": (1.5 * c, 0, .8 * a), "head": (-1 * c, 0, -3 * a), "reach_r": (0, .004 * a, .008 * c), "point": (0, 0, .03 * c), "reach_l": (0, 0, .008 * c),
        "beard": (2 * c, 1.5 * a, 0), "cape_2": (-2 * c, 0, 0), "cape_3": (-3 * c, 1.5 * a, 0), "cape_4": (-3 * a, 2 * c, 0)})


def seq(points):
    return keys([(t, put(REST, p)) for t, p in points])


m.clip("idle", 4.0, idle, step=6)
m.clip("walk", 1.05, walk(put(REST, {"hips": (0, 0, 0), "chest": (0, 0, 0), "head": (0, 0, 0), "spine": (0, 0, 0)}), step=.74, lift=.10, bob=.018, roll=4, arms=.07))
WIND = {**twist(-46, 6, .05, -.05, head=30), "foot_l": (.24, 0, 0, -.02), "foot_r": (-.24, 0, 0, .05), "reach_r": (.36, -.10, 1.86), "point": (.30, -.86, .30), "reach_l": (-.22, .54, 1.52), "point_l": (0, 1, .2), "cape_1": (-8, 0, 0)}
m.clip("blade_windup", 1.6, lambda t: plus(seq([(0, {}), (.18, {**twist(-14, -8, .05), "reach_r": (.56, .06, 1.20), "point": (.7, .3, .5)}), (.55, WIND), (.85, WIND), (1, {**WIND, "reach_r": (.36, -.14, 1.88)})])(t), {"chest": (0, 0, .8 * math.sin(t * 80)) if t > .5 else (0, 0, 0)}))
CUT = {**twist(52, -20, .12, .10, head=-26), "foot_l": (.30, 0, 0, -.02), "foot_r": (-.30, .05, -26, .05), "reach_r": (-.18, .50, 1.24), "point": (-.92, .34, -.12), "reach_l": (-.58, -.14, 1.20), "point_l": (-.3, -.8, 0), "cape_1": (-16, 0, 0), "cape_2": (-10, 0, 0)}
m.clip("blade_sweep", 1.0, seq([(0, WIND), (.09, {**twist(6, -14, .10, .06, head=-4), "foot_l": (.30, 0, 0, -.02), "foot_r": (-.28, .03, -14, .05), "reach_r": (.34, .54, 1.42), "point": (.25, .95, .02), "reach_l": (-.50, .20, 1.30), "point_l": (-.2, .6, 0), "cape_1": (-14, 0, 0)}), (.18, CUT), (.24, {**CUT, "chest": (-9, 0, 24)}), (.55, CUT), (1, {})]), step=1)
SKY = {**twist(16, 14, -.02, 0, head=-6), "head": (16, 0, -6), "reach_l": (-.28, .10, 2.08), "claw_l": (22, 0, 0), "point_l": (0, .12, 1), "reach_r": (.52, .02, 1.06), "point": (.55, .4, -.5), "cape_1": (-10, 0, 0), "cape_2": (-8, 0, 0)}
m.clip("storm", 1.7, seq([(0, {}), (.08, {**twist(-8, -14, .07), "reach_l": (-.34, .34, 1.10)}), (.19, SKY), (.45, plus(SKY, {"reach_l": (0, 0, .01), "chest": (1, 0, 1)})), (.55, SKY), (.66, {**twist(-10, -14, .06, .04, head=6), "reach_l": (-.20, .60, 1.34), "point_l": (0, 1, -.2), "reach_r": (.52, .02, 1.06), "point": (.55, .4, -.5)}), (1, {})]))
AIM = {**twist(30, -6, .03, .05, head=-28), "foot_l": (.10, 0, 0, -.02), "foot_r": (-.12, 0, 0, .03), "reach_r": (.36, .60, 1.52), "point": (.46, .89, .02), "reach_l": (-.44, .02, 1.06), "point_l": (0, .8, -.4), "cape_1": (-6, 0, 0)}
m.clip("judgment", 2.3, seq([(0, {}), (.07, {**twist(-16, 4, .02), "reach_r": (.50, .02, 1.34), "point": (.3, .3, .9)}), (.15, AIM), (.45, plus(AIM, {"reach_r": (0, 0, .012)})), (.76, AIM), (1, {})]))
UP = {**twist(0, 12, -.03, 0), "head": (18, 0, 0), "reach_l": (-.48, .10, 1.96), "claw_l": (14, 0, 0), "point_l": (-.2, .1, 1), "reach_r": (.46, .06, 1.98), "point": (.22, .10, 1), "cape_1": (-14, 0, 0), "cape_2": (-12, 0, 0), "cape_3": (-8, 0, 0)}
m.clip("tide", 2.5, lambda t: plus(seq([(0, {}), (.12, {**twist(0, -26, .16), "reach_l": (-.36, .44, .98), "point_l": (0, 1, -.3), "reach_r": (.38, .44, 1.00), "point": (.3, .9, -.1)}), (.30, UP), (.86, plus(UP, {"reach_l": (0, 0, .02), "reach_r": (0, 0, .02), "chest": (4, 0, 0)})), (1, UP)])(t), {"cape_2": (3 * math.sin(t * 24), 0, 0), "cape_3": (4 * math.sin(t * 24 - 1), 0, 0), "cape_4": (5 * math.sin(t * 24 - 2), 0, 0)} if t > .3 else {}))
m.clip("tide_end", .8, seq([(0, UP), (.25, {**twist(0, -16, .08, .04), "reach_l": (-.44, .46, 1.10), "point_l": (0, 1, -.3), "reach_r": (.46, .44, 1.10), "point": (.3, .9, -.1)}), (1, {})]), step=1)
m.clip("swing", .85, seq([(0, {}), (.22, {**twist(-26, 4, .03), "reach_r": (.52, .0, 1.60), "point": (.40, -.50, .75)}), (.36, {**twist(24, -14, .08, .08), "foot_l": (.22, 0, 0, -.01), "foot_r": (-.22, .03, -16, .03), "reach_r": (.10, .56, 1.26), "point": (-.55, .8, -.25), "reach_l": (-.52, -.06, 1.12)}), (.52, {**twist(28, -14, .08, .08), "foot_l": (.22, 0, 0, -.01), "foot_r": (-.22, .03, -16, .03), "reach_r": (.02, .50, 1.16), "point": (-.75, .6, -.3), "reach_l": (-.52, -.06, 1.12)}), (1, {})]), step=1)
KNEEL = {"move": (0, 0, -.42), "hips": (-4, 0, 0), "spine": (-8, 0, 0), "chest": (-10, 0, 0), "neck": (-10, 0, 0), "head": (-16, 0, 0), "foot_l": (.24, 0, 0, -.02), "foot_r": (-.34, .04, -58, .02), "reach_r": (.12, .52, 1.52), "point": (-.02, .14, -1), "reach_l": (-.02, .50, 1.40), "point_l": (.9, .3, 0),
    "robe_f": (30, 0, 0), "cape_1": (-6, 0, 0), "cape_2": (-14, 0, 0), "cape_3": (-26, 0, 0), "cape_4": (-28, 0, 0)}
m.clip("death", 2.6, seq([(0, {}), (.12, {**twist(-14, 22, .04, -.10), "head": (18, 0, 0), "reach_r": (.62, .10, 1.44), "point": (.6, .4, .6), "reach_l": (-.60, .06, 1.50), "point_l": (-.6, .3, .5)}), (.42, KNEEL), (.52, plus(KNEEL, {"head": (24, 0, 0), "chest": (6, 0, 0)})), (.78, plus(KNEEL, {"head": (28, 0, 0), "chest": (8, 0, 0)})), (1, plus(KNEEL, {"head": (-14, 6, 0), "chest": (-6, 0, 0), "move": (0, 0, -.01)}))]), step=1)

out = sys.argv[-1] if sys.argv[-1].endswith(".glb") else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models", "hrafnkel.glb")
export(os.path.abspath(out))
print("wrote", os.path.abspath(out), os.path.getsize(out) // 1024, "KB")
