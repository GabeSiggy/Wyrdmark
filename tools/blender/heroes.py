"""Builds the player's classes: Barrow Knight, Ogham Seer and Stormcaller, with every wardrobe look.

    python tools/blender/heroes.py                 every class
    python tools/blender/heroes.py ogham_seer      one class

Each class has its own body, class gear and file, assets/models/heroes/<class>.glb. The Barrow Knight
is human (knight_body.py). The Ogham Seer is a stag-folk druid (seer_body.py) and the Stormcaller a floating wizard who is
turning into lightning (storm_body.py). The wardrobe below is shared, and each run fits it to one body.

One skeleton wears many parts. Each part is its own mesh, and the game shows the ones that fit the
player's look (scripts/models/class_model.gd). Part names: body_*, outfit_*, head_*, hair_*, hang_*,
beard_*, mark_*, weapon_*.

White surfaces are coloured by the game through their material: "Skin", "Hair", "Main" and "Trim"
(the two dyes) and "Woad" (face paint). "Detail" and "Metal" keep the colours painted here.

What each design is meant to feel like, and what to keep: art/design-notes/classes.md
"""
import math
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

CLASSES = ["barrow_knight", "ogham_seer", "stormcaller"]
WHO = next((a for a in sys.argv[1:] if a in CLASSES), None)
if WHO is None:
    sys.exit(max(run.wait() for run in [subprocess.Popen([sys.executable, __file__, c]) for c in CLASSES]))

import anatomy  # noqa: E402
import kit  # noqa: E402
kit.FINE = True
kit.LIGHT, kit.COAT = .30, .55  # lighter for the game (models spec V45)
import figure  # noqa: E402
# A body module can fit the figure to itself, so it has to come before the figure's measures.
if WHO == "ogham_seer":
    import seer_body as BODY  # noqa: E402
elif WHO == "stormcaller":
    import storm_body as BODY  # noqa: E402
else:
    import knight_body as BODY  # noqa: E402
from figure import *  # noqa: E402,F403
import weapons  # noqa: E402
from mathutils import Matrix  # noqa: E402

from kit import Mover, export, keys, material, mix, paint, shade, skeleton  # noqa: E402

trousers, boots, hands = BODY.trousers, BODY.boots, BODY.hands

figure.empty_scene()
rest = {**BODY.bones(figure.body_bones()), **weapons.bones(WHO)}
arm = skeleton("Hero", figure.reshape(rest, getattr(BODY, "PROPORTIONS_OF_ITS_OWN", None), anatomy.Body(WHO, BODY.TALL)))

MATS = {
    "Skin": material("Skin", rough=0.7), "Hair": material("Hair", rough=0.8),
    "Main": material("Main"), "Trim": material("Trim", rough=0.7), "Plate": material("Plate", rough=0.42, metal=0.35),
    "Woad": material("Woad"), "Detail": material("Detail"), "Metal": material("Metal", rough=0.38, metal=0.4),
    "Weapon": material("Weapon", rough=0.3, metal=0.3),
    "GlowGrave": material("GlowGrave", (.35, 1, .85), glow=(.2, .95, .75), paint=False),
    "FocusGrave": material("FocusGrave", (.35, 1, .85), glow=(.25, .95, .75), paint=False),
    "GlowStorm": material("GlowStorm", (.25, .75, 1), glow=(.2, .7, 1), paint=False),
    "GlowRune": material("GlowRune", (.65, .3, 1), glow=(.6, .25, 1), paint=False),
    "FocusLeaf": material("FocusLeaf", (.55, 1, .4), glow=(.45, .95, .3), paint=False),
    "FocusStorm": material("FocusStorm", (.45, .85, 1), glow=(.3, .75, 1), paint=False),
    "FocusRune": material("FocusRune", (.7, .4, 1), glow=(.65, .3, 1), paint=False),
    # Lightning that flickers: the game shows one of these three at a time.
    **{n: material(n, (.45, .85, 1), glow=(.3, .75, 1), paint=False) for n in ("Arc1", "Arc2", "Arc3")},
}
MATS.update(BODY.materials())
MATS.update(weapons.materials())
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
HAIR_W = lambda p: blend(-p.z, [(-1.74, "head"), (-1.62, "lock_1"), (-1.52, "lock_1"), (-1.38, "lock_2"), (9, "lock_2")])  # noqa: E731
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
            s.ball(c, r * (1 - .25 * (k + m / 2) / len(pts)), bones_, shade(WHITE, .88 + .14 * (m % 2)), mat="Hair", seg=5, rows=3, squash=(1, .85, 1.25))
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
jaw(s, 11, .10)
moustache(s)
braid(s, [(0, .148, 1.68), (0, .160, 1.62), (0, .166, 1.555), (0, .168, 1.49)], .026, "beard")
for sx in (-1, 1):
    braid(s, [(sx * .044, .135, 1.68), (sx * .052, .145, 1.625), (sx * .055, .150, 1.57)], .016, "beard")

# ------------------------------------------------------------------ helms and hoods


def helm_bowl(s, z0, top, mat, color, r=.0, point=.0):
    rows = [(z0, .120 + r, .142 + r), (z0 + .012, .123 + r, .145 + r), (1.86, .121 + r, .143 + r), (1.91, .105 + r, .125 + r), (1.95, .075 + r, .09 + r), (top - .012, .035, .042), (top, .010, .012)]
    if point:
        rows = rows[:-2] + [(top, .038, .046), (top + point * .6, .018, .02), (top + point, .006, .006)]
    s.loft([{"at": (0, .026, z), "rx": a, "ry": b, "side": X, "front": Y, "bones": "head"} for z, a, b in rows], seg=16, color=color, mat=mat, caps=(False, True))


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
    s.spike(p, p + V((d.x * .035, d.y * .03, -.21 * s.rng.uniform(.8, 1.15))), .026, {"head": .6, "neck": .4}, mix(paint(.18, .34, .20, "hairy"), (.42, .56, .24), s.rng.random()), seg=5, flat=.45)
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
    rune(s, p, V((math.cos(math.radians(a)), -math.sin(math.radians(a)), 0)), Z, .030, "chest" if z > 1.3 else "spine", "GlowRune", RUNES[i % 4], r=.006)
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
rune(s, on_body(0, 1.31, .042), X, Z, .085, "chest", "Metal", RUNES[2], r=.010)
belt(s, 1.045, DARK_LEATHER, GOLD, h=.042, off=.034)
for row, (z, off, ln, cnt) in enumerate(((1.50, .046, .120, 24), (1.555, .044, .110, 20), (1.605, .040, .085, 15))):
    for i in range(cnt):
        a = 360 * (i + .5 * (row % 2)) / cnt
        p = on_body(a, z, off)
        o = V((p.x, p.y, 0)).normalized()
        s.spike(p - o * .03 + V((0, 0, .02)), p + o * .050 + V((0, 0, -ln * s.rng.uniform(.8, 1.2))), .034, "chest", mix(paint(.42, .37, .34, "hairy"), (.80, .76, .70), s.rng.random() * .5 + .16 * row), seg=4, flat=.6, bend=o * .022)
for sx in (-1, 1):
    s.ball((sx * .105, .190, 1.50), .030, "chest", GOLD, mat="Metal", seg=10, rows=4)
s.tube([(-.105, .200, 1.49), (-.04, .222, 1.455), (.04, .222, 1.455), (.105, .200, 1.49)], .009, "chest", color=GOLD, mat="Metal", seg=5)
cape(s, .16, .37, mat="Trim", hem=GOLD, hem_mat="Metal")

# ------------------------------------------------------------------ weapons (the grip points forward, +Y)
G = PALM


BODY.build(globals())
weapons.build(WHO)
for name in list(parts):
    # Leave out what this class can never wear.
    if any(name.endswith("_" + c) for c in CLASSES if c != WHO):
        del parts[name]
figure.build_parts(arm, MATS, grime=.3)

# ------------------------------------------------------------------ movement
STANCE_OF = "sword" if WHO == "barrow_knight" else "staff"


class Moves(Mover):
    """Keeps the clips this class uses, and lets its body change how it stands and moves."""

    def clip(self, name, seconds, pose_at, **kw):
        if name != "death" and not name.startswith(STANCE_OF):
            return
        super().clip(name, seconds, lambda t: BODY.pose(name, pose_at(t), t), **kw)


m = Moves(arm)


# Hands are placed in metres on the resting body, and move with the chest.
STANCE = {
    "sword": {"move": (0, 0, -.045), "hips": (3, 0, 14), "spine": (-4, 0, -4), "chest": (-5, 0, -4), "neck": (3, 0, -2), "head": (4, 0, -4),
        "reach_r": (.27, .25, 1.13), "point": (.36, -.30, .88), "grip": (-.17,), "reach_l": (-.1, .3, 1.0), "foot_l": (.17, 0, 0, -.07), "foot_r": (-.15, 0, 0, .08)},
    "staff": {"move": (0, 0, -.025), "hips": (2, 0, 8), "spine": (-2, 0, -2), "chest": (-3, 0, -4), "neck": (2, 0, 0), "head": (3, 0, -2),
        "reach_r": (.40, .22, 1.20), "point": (.02, .10, 1.0), "reach_l": (-.36, .13, 1.06), "foot_l": (.10, 0, 0, -.01), "foot_r": (-.10, 0, 0, .02)},
}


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
m.clip("sword_swing_a", .66, seq(S, [(0, {}), (.07, {**twist(-38, 8), "reach_r": (.34, .06, 1.46), "point": (.55, -.62, .56)}), (.17, {**twist(24, -15, .07, .10), "reach_r": (.06, .44, 1.18), "point": (-.35, .93, -.10)}),
    (.28, {**twist(44, -13, .08, .10), "reach_r": (-.16, .33, 1.05), "point": (-.96, .10, -.26)}), (.58, {**twist(40, -9, .06, .08), "reach_r": (-.17, .29, 1.06), "point": (-.95, -.16, -.20)}), (1, {})]), step=1)
m.clip("sword_swing_b", .66, seq(S, [(0, {}), (.07, {**twist(40, 2), "reach_r": (-.12, .24, 1.26), "point": (-.86, -.40, .30)}), (.17, {**twist(-14, -11, .07, .10), "reach_r": (.12, .46, 1.20), "point": (.15, .98, .05)}),
    (.28, {**twist(-40, -4, .06, .08), "reach_r": (.36, .26, 1.32), "point": (.92, .05, .36)}), (.58, {**twist(-36, 0, .04, .06), "reach_r": (.36, .22, 1.33), "point": (.84, -.22, .48)}), (1, {})]), step=1)
m.clip("sword_swing_c", .72, seq(S, [(0, {}), (.09, {**twist(-30, -26, -.02, .14), "reach_r": (.34, .10, .92), "point": (.42, -.50, -.72)}), (.18, {**twist(6, -8, .08, .06), "reach_r": (.16, .48, 1.22), "point": (.08, .98, .06)}),
    (.29, {**twist(26, 20, .10, -.04), "reach_r": (.04, .26, 1.74), "point": (-.22, .02, .98), "head": (-10, 0, 0)}), (.56, {**twist(24, 16, .08, -.02), "reach_r": (.05, .22, 1.70), "point": (-.26, -.30, .92)}), (1, {})]), step=1)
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

if hasattr(BODY, "clips"):
    BODY.clips(m, seq, twist)

out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models", "heroes", WHO + ".glb")
os.makedirs(os.path.dirname(out), exist_ok=True)
export(os.path.abspath(out))
print("wrote", os.path.abspath(out), os.path.getsize(out) // 1024, "KB")
