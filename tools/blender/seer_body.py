"""The Ogham Seer's body: a stag-folk druid. Broad, bent forward, with antlers, a mane and hooves.

heroes.py uses this. It changes the shared figure to this body, then adds the head, the legs, the
hair, beards and face paint that fit it, and the class outfit. "Skin" is its fur.

What each design is meant to feel like, and what to keep: art/design-notes/classes.md
"""
import math

import figure
import flesh

figure.fit(shoulder=(.285, .015, 1.50), elbow=(.425, -.03, 1.215), wrist=(.505, .06, .965), grip=.095,
    torso=[(.92, .182, .148, -.005), (1.02, .196, .160, 0), (1.12, .204, .172, .010), (1.22, .226, .186, .014), (1.34, .262, .202, .010),
        (1.45, .272, .196, -.004), (1.53, .236, .176, -.012), (1.585, .165, .150, .006), (1.62, .125, .130, .030)],
    hip=(.130, 0, .95), knee=(.172, .105, .635), ankle=(.180, -.105, .335))
from figure import *  # noqa: E402,F403
from mathutils import Matrix, noise  # noqa: E402

from kit import material, mix, of, paint, shade  # noqa: E402

FUR_DARK = .55
MOSS = paint(.30, .42, .16, "hairy")
MOSS_LIGHT = paint(.50, .60, .24, "hairy")
ANTLER = paint(.66, .54, .38, "bone")
HOOF = paint(.17, .14, .12, "bone")
SLAB = paint(.56, .62, .62, "stone")
BERRY = (.72, .10, .08)

# The head as a path from the back of the skull to the nose: forward, height, half width, half height.
SKULL = [(-.035, 1.775, .040, .045), (.010, 1.790, .080, .082), (.075, 1.795, .098, .098), (.145, 1.775, .094, .092), (.205, 1.738, .074, .074),
    (.275, 1.695, .056, .058), (.345, 1.652, .051, .052), (.390, 1.625, .049, .046), (.415, 1.610, .034, .030)]


# Broad and heavy on purpose, so only the head, the waist and the legs change.
figure.hugs = ("upper_", "fore_")  # a stag's legs are its own
PROPORTIONS_OF_ITS_OWN = {"eye": None, "own_legs": True, "sit": (-.062, 0, -.055), "chest": (1.02, .94, 1.0), "spine": (.86, .84, 1.0), "head": (.88, .88), "beard": (.88, .88), "thigh_": (1.24, .84), "shin_": (1.20, .92), "foot_": (1.0, .92)}


TALL = 2.08


def materials():
    return {"Skin": material("Fur"), "Mane": material("Mane"), "GlowLeaf": material("GlowLeaf", (.55, 1, .4), glow=(.45, .95, .3), paint=False)}


def bones(b):
    b["neck"] = ("chest", (0, .015, 1.56), (0, .045, 1.70))
    b["head"] = ("neck", (0, .045, 1.70), (0, .08, 1.95))
    b["beard"] = ("head", (0, .20, 1.62), (0, .17, 1.38))
    b["lock_1"] = ("head", (0, -.06, 1.76), (0, -.18, 1.60))
    b["lock_2"] = ("lock_1", (0, -.18, 1.60), (0, -.26, 1.40))
    for n, f in (("r", V), ("l", left)):
        b["braid_" + n] = ("head", f((.095, .08, 1.70)), f((.15, .13, 1.42)))
        b["foot_" + n] = ("shin_" + n, f(ANKLE), f((.178, .030, .02)))
    return b


def trousers(s, *a, **kw):
    """Its own shaggy legs show instead."""


def boots(s, top=.36, color=LEATHER, cuff=LEATHER, buckles=None, **kw):
    """No boots on hooves: a wrap around each shin in the outfit's colours."""
    for n, f, sx in SIDES:
        a, d = f(ANKLE), (f(KNEE) - f(ANKLE)).normalized()
        for k, c in ((.05, cuff), (.10, color), (.15, cuff)):
            s.loft([{"at": a + d * (k + h), "rx": r, "ry": r * 1.1, "side": X, "front": Y, "bones": "shin_" + n} for h, r in ((-.026, .050), (-.020, .062), (.020, .067), (.026, .054))], seg=10, color=of(c, "leather"))


def on_face(t, a, off=0.0):
    """A point on the head: `t` 0 to 1 from the back to the nose, `a` degrees around from the top."""
    k = t * (len(SKULL) - 1)
    i = min(len(SKULL) - 2, int(k))
    y, z, rx, rz = (p + (q - p) * (k - i) for p, q in zip(SKULL[i], SKULL[i + 1]))
    d = V((0, SKULL[i + 1][0] - SKULL[i][0], SKULL[i + 1][1] - SKULL[i][1])).normalized()
    up = V((0, -d.z, d.y))
    c, q = math.sin(math.radians(a)), math.cos(math.radians(a))
    return V((0, y, z)) + X * (c * (rx + off)) + up * (q * (rz + off))


def head(s):
    W = shade(WHITE, 1.0)
    rows = []
    for i, (y, z, rx, rz) in enumerate(SKULL):
        a, b = SKULL[max(0, i - 1)], SKULL[min(len(SKULL) - 1, i + 1)]
        d = V((0, b[0] - a[0], b[1] - a[1])).normalized()
        rows.append({"at": (0, y, z), "rx": rx, "ry": rz, "side": X, "front": V((0, -d.z, d.y)), "bones": "head", "color": shade(WHITE, (.72, .80, .88, .92, .94, .88, .72, .46, .34)[i])})
    s.loft(rows, seg=14, mat="Skin", power=2.15)
    # The jaw, a paler chin, and the nose.
    s.loft([{"at": (0, y, z), "rx": a, "ry": b, "side": X, "front": V((0, .5, .87)), "bones": "head"} for y, z, a, b in
        ((.09, 1.700, .060, .045), (.17, 1.672, .056, .042), (.26, 1.632, .042, .032), (.345, 1.592, .036, .026), (.385, 1.578, .022, .016))], seg=10, mat="Skin", color=shade(WHITE, 1.25))
    s.ball((0, .408, 1.634), .036, "head", (.07, .06, .06), seg=9, rows=6, squash=(1.15, .75, .85))
    for sx in (-1, 1):
        s.ball((sx * .024, .428, 1.630), .010, "head", (.02, .02, .02), seg=5, rows=3)
        # Eyes that brighten with the staff, under a heavy brow.
        e = on_face(.47, sx * 58, -.006)
        s.ball(e, .023, "head", (.06, .05, .04), seg=9, rows=6, squash=(.8, 1.15, 1))
        s.ball(e + V((sx * .009, .008, .002)), .0155, "head", WHITE, mat="FocusLeaf", seg=8, rows=5, squash=(.6, 1.1, 1))
        s.tube([on_face(.36, sx * 48, .008), on_face(.44, sx * 44, .016), on_face(.53, sx * 47, .010), on_face(.60, sx * 56, .002)], [.010, .016, .014, .005], "head", mat="Skin", color=shade(WHITE, .7), seg=6)
        s.tube([on_face(.55, sx * 74, -.002), on_face(.70, sx * 70, .002), on_face(.86, sx * 74, .002)], [.010, .012, .006], "head", mat="Skin", color=shade(WHITE, .8), seg=5)
        # Long ears, out and a little down.
        base = V((sx * .082, .015, 1.830))
        tip = V((sx * .290, -.045, 1.835))
        s.sheet(lambda u, v, base=base, tip=tip, sx=sx: base.lerp(tip, v) + V((0, .030 * math.sin(math.pi * u) - .015, 0)) + Z * ((u - .5) * 2 * (.012 + .052 * math.sin(math.pi * min(1, v * .92 + .10)) ** .8)) * (1 - v ** 4) + V((0, -.03, .025)) * math.sin(math.pi * v),
            5, 7, .009, "head", mat="Skin", color=shade(WHITE, .85), under=shade(WHITE, 1.3))
        for k in range(4):
            s.spike(base + V((sx * .02 * k, .02, -.01)), base + V((sx * (.05 + .035 * k), .045, -.035 - .01 * k)), .016, "head", shade(WHITE, 1.3), mat="Skin", seg=4)
        # Antlers: one beam each, with tines and moss.
        b0 = V((sx * .052, .035, 1.870))
        beam = [b0, b0 + V((sx * .05, -.045, .085)), b0 + V((sx * .145, -.085, .165)), b0 + V((sx * .235, -.075, .270)), b0 + V((sx * .270, -.015, .385)), b0 + V((sx * .245, .055, .480))]
        s.tube(beam, [.027, .023, .021, .018, .013, .003], "head", color=ANTLER, seg=7)
        s.ball(b0, .038, "head", shade(ANTLER, .7), seg=8, rows=4, squash=(1, 1, .6))
        for k, e1, e2 in ((0, (.015, .07, .03), (.03, .125, .10)), (1, (.03, .06, .05), (.045, .10, .14)), (2, (-.02, .03, .08), (-.045, .06, .185)), (3, (-.015, .02, .08), (-.05, .02, .165)), (3, (.07, .03, .04), (.115, .06, .13)), (4, (.05, .0, .05), (.075, .02, .115))):
            p = beam[k] + V((0, 0, .012 if k == 0 else 0))
            s.tube([p, p + V((sx * e1[0], e1[1], e1[2])), p + V((sx * e2[0], e2[1], e2[2]))], [.017 - .0015 * k, .012, .002], "head", color=shade(ANTLER, 1.2), seg=5)
        for k in range(7):
            p = beam[1].lerp(beam[4], k / 6) if k % 2 else beam[2].lerp(beam[3], k / 6)
            s.spike(p, p + V((sx * .01, -.01, -.05 - .03 * (k % 3))), .015, "head", mix(MOSS, MOSS_LIGHT, k / 6), seg=4)
        c = beam[3]  # a hanging charm
        s.tube([c, c - Z * .085], .004, "head", color=ROPE, seg=4)
        s.ball(c - Z * .100, .019, "head", SLAB, seg=7, rows=5, squash=(1, .6, 1.2))
    # A thick neck, with a ruff where it meets the chest.
    NW = lambda p: blend(p.z, [(1.52, "chest"), (1.62, "neck"), (1.72, "head")])  # noqa: E731
    s.loft([{"at": (0, y, z), "rx": a, "ry": b, "side": X, "front": V((0, .9, -.35)), "bones": NW} for z, y, a, b in ((1.50, -.02, .160, .150), (1.57, .005, .128, .130), (1.65, .030, .100, .112), (1.74, .045, .082, .088))], seg=12, mat="Skin", color=shade(WHITE, .92))
    for row, (z, y, r, ln) in enumerate(((1.70, .035, .092, .09), (1.66, .025, .104, .10), (1.62, .015, .117, .11), (1.58, .002, .132, .12))):
        for i in range(15):
            a = 2 * math.pi * (i + .5 * (row % 2)) / 15
            d = V((math.sin(a), math.cos(a), 0))
            p = V((0, y, z)) + V((d.x * r, d.y * r * 1.05, 0))
            s.spike(p - d * .02 + Z * .02, p + d * .045 - Z * ln * s.rng.uniform(.7, 1.3), .025, NW, shade(WHITE, s.rng.uniform(.62, .92) + (.12 if d.y > .5 else 0)), mat="Mane", seg=4, flat=.55, bend=d * .015)


def legs(s):
    for n, f, sx in SIDES:
        th, sn, ft = "thigh_" + n, "shin_" + n, "foot_" + n
        w = lambda p, th=th, sn=sn, ft=ft: blend(-p.z, [(-1.02, "hips"), (-.86, th), (-.70, th), (-.58, sn), (-.40, sn), (-.29, ft), (9, ft)])  # noqa: E731
        s.loft([{"at": f((x, y, z)), "rx": a, "ry": b, "side": X, "front": Y, "bones": w, "color": shade(WHITE, c)} for z, x, y, a, b, c in (
            (1.00, .085, -.01, .092, .100, 1), (.90, .124, -.004, .100, .102, 1), (.78, .148, .024, .094, .094, 1), (.66, .168, .082, .086, .090, .95), (.56, .175, .045, .070, .082, .9), (.45, .180, -.040, .054, .066, .8),
            (.36, .180, -.100, .046, .062, .7), (.29, .180, -.088, .040, .044, .6), (.20, .179, -.052, .036, .040, .5), (.12, .178, -.018, .043, .050, .45), (.085, .178, .0, .046, .056, .4))], seg=11, mat="Skin")
        # Shaggy hair on the thigh, the hock and above the hoof.
        for z, x, y, r, ln, cnt in ((.60, .173, .065, .080, .12, 9), (.17, .178, -.030, .040, .115, 9)):
            for i in range(cnt):
                a = 2 * math.pi * i / cnt + z * 9
                d = V((math.sin(a), math.cos(a), 0))
                p = f((x, y, z)) + d * r * .86
                s.spike(p, p + d * .032 + V((0, -.02, -ln * s.rng.uniform(.8, 1.2))), .034 if z > .3 else .020, w, shade(WHITE, s.rng.uniform(.72, 1.05) * (1 if z > .3 else .8)), mat="Mane", seg=4, flat=.55, bend=d * .012)
        for k in (-1, 1):  # a split hoof
            s.loft([{"at": f((.178 + k * .022, y, z)), "rx": a, "ry": b, "side": X, "front": Y, "bones": ft} for z, y, a, b in ((.105, .004, .018, .040), (.080, .012, .022, .052), (.030, .028, .025, .068), (.0, .036, .026, .074))], seg=8, color=HOOF, power=2.4)
        s.spike(f((.180, -.105, .37)), f((.180, -.165, .31)), .028, sn, shade(WHITE, .7), mat="Skin", seg=5)
    for i in range(7):  # a short tail
        a = (i - 3) * .16
        s.spike((.02 * (i - 3), -.150, 1.0), (.10 * math.sin(a), -.265, .90 - .02 * abs(i - 3)), .034, "robe_b", shade(WHITE, .9 + .5 * (i % 2)), mat="Skin", seg=4, bend=(0, -.02, .02))


MANE = lambda p: blend(-p.z + .5 * min(0, p.y), [(-1.80, "head"), (-1.66, "neck"), (-1.50, "chest"), (9, "chest")])  # noqa: E731


def ridge(s, n, up, back, r, last=1.0):
    """Hair along the top of the skull and down the back of the neck."""
    path = [V((0, .10, 1.885)), V((0, .04, 1.880)), V((0, -.02, 1.845)), V((0, -.065, 1.775)), V((0, -.105, 1.690)), V((0, -.150, 1.600)), V((0, -.185, 1.520))]
    for i in range(n):
        k = last * i / (n - 1) * (len(path) - 1)
        j = min(len(path) - 2, int(k))
        p = path[j].lerp(path[j + 1], k - j)
        d = (path[j + 1] - path[j]).normalized()
        out = V((0, d.z, -d.y)) * -1
        for x in (-.030, -.010, .010, .030):
            s.spike(p + X * x, p + X * x * 2.0 + out * up * (1 - .3 * abs(x) / .034) * s.rng.uniform(.8, 1.2) + d * back * s.rng.uniform(.8, 1.2), r * .62, MANE, shade(WHITE, s.rng.uniform(.62, 1.0)), mat="Hair", seg=4, flat=.8, bend=out * .015)


def hair(h):
    s = part("hair_1")
    ridge(s, 9, .050, .060, .026, .75)
    s = part("hair_2")
    ridge(s, 12, .060, .110, .032)
    s = part("hang_2")
    W = lambda p: blend(-p.z, [(-1.74, "head"), (-1.66, "lock_1"), (-1.56, "lock_1"), (-1.44, "lock_2"), (9, "lock_2")])  # noqa: E731
    for i in range(15):
        a = math.radians(105 + 150 * i / 14)
        d = V((math.sin(a), math.cos(a), 0))
        p = V((d.x * .085, .02 + d.y * .085, 1.79))
        s.spike(p, p + V((d.x * .10, -.17 + .05 * abs(d.x), -.40 * s.rng.uniform(.8, 1.1))), .040, W, shade(WHITE, s.rng.uniform(.78, 1.05)), mat="Hair", seg=5, flat=.5, bend=d * .05)
    s = part("hair_3")
    ridge(s, 9, .040, .070, .026)
    s = part("hang_3")
    for n, f, sx in SIDES:
        h["braid"](s, [f(p) for p in ((.092, .060, 1.735), (.118, .105, 1.68), (.140, .150, 1.61), (.150, .185, 1.53), (.152, .200, 1.45))], .024, "braid_" + n)
    s = part("hair_4")
    ridge(s, 7, .035, .055, .024, .7)
    s.loft([{"at": V((0, -.02, 1.875)) + V((0, -.55, .83)) * t, "rx": r, "ry": r, "side": X, "front": V((0, .83, .55)), "bones": "head"} for t, r in ((-.01, .028), (0, .036), (.022, .036), (.030, .028))], seg=9, color=GOLD, mat="Metal")
    for i in range(7):
        s.spike((.006 * (i - 3), -.035, 1.90), (.030 * (i - 3), -.17 - .012 * (i % 3), 1.93 - .018 * abs(i - 3)), .026, "head", shade(WHITE, .85 + .06 * (i % 4)), mat="Hair", seg=5, bend=(0, -.01, .06))
    s = part("hair_5")
    ridge(s, 13, .120, .035, .036)


def beards(h):
    def ruff(s, n, length, r, y0=.12, y1=.34):
        W = lambda p: blend(p.z, [(1.53, "beard"), (1.64, "head"), (9, "head")])  # noqa: E731
        for i in range(n):
            k = i / (n - 1)
            for x in (-1, 0, 1):
                y = y0 + (y1 - y0) * k
                p = V((x * (.040 - .012 * k), y, 1.670 - .092 * k))
                s.spike(p, p + V((x * .02, -.03, -length * (1.15 - .4 * k) * s.rng.uniform(.8, 1.15) * (1 if x == 0 else .75))), r, W, shade(WHITE, s.rng.uniform(.8, 1.08)), mat="Hair", seg=5, flat=.6, bend=(0, .012, 0))
    ruff(part("beard_1"), 6, .070, .022, .18)
    ruff(part("beard_2"), 8, .230, .030)
    s = part("beard_3")
    ruff(s, 7, .100, .026)
    h["braid"](s, [(0, .270, 1.60), (0, .262, 1.53), (0, .250, 1.46), (0, .240, 1.39)], .027, "beard")


def marks():
    s = part("mark_1")
    for sx in (-1, 1):
        for i in range(3):
            s.tube([on_face(.60 + .07 * i, sx * a, .003) for a in (35, 58, 85)], [.004, .008, .003], "head", mat="Woad", seg=4)
    s = part("mark_2")
    s.tube([on_face(.40, a, .004) for a in range(-40, 41, 10)], .011, "head", mat="Woad", seg=4)
    s.tube([on_face(.46, a, .004) for a in range(-28, 29, 8)], .006, "head", mat="Woad", seg=4)
    s = part("mark_3")
    for sx in (-1, 1):
        s.tube([on_face(.29 + (.004 + .0042 * k) * math.cos(k * .75), sx * (92 + (2 + 2.4 * k) * math.sin(k * .75)), .003) for k in range(13)], .0055, "head", mat="Woad", seg=4)
    s = part("mark_4")
    for a, b in ((( .33, 0), (.60, 0)), ((.42, 0), (.36, 24)), ((.42, 0), (.36, -24)), ((.51, 0), (.45, 22)), ((.51, 0), (.45, -22))):
        s.tube([on_face(*a, .003), on_face((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, .004), on_face(*b, .003)], .0065, "head", mat="Woad", seg=4)


def class_head():
    """A wreath of leaves and rowan berries around the antlers."""
    s = part("head_ogham_seer")
    ring = [V((math.sin(a) * .112, .055 + math.cos(a) * .118, 1.862 - .035 * math.cos(a))) for a in (2 * math.pi * k / 20 for k in range(21))]
    s.tube(ring, .014, "head", color=paint(.30, .22, .14, "wood"), seg=6, caps=False)
    s.tube([p + V((0, 0, .016 * math.sin(k * 1.9))) + (p - V((0, .055, p.z))) * .10 for k, p in enumerate(ring)], .008, "head", color=mix(WOOD, BONE, .2), seg=5, caps=False)
    for i in range(30):
        p = ring[i % 20].lerp(ring[(i + 1) % 20], .5 * (i // 20))
        d = (p - V((0, .055, p.z))).normalized()
        t = V((-d.y, d.x, 0)) * s.rng.uniform(-.05, .05)
        s.leaf(p, p + d * .055 + t + V((0, 0, s.rng.uniform(-.045, .05))), .026, (d + Z).normalized(), "head", mix(LEAF, LEAF_LIGHT, s.rng.random()), curl=.012)
    for i in range(5):
        a = math.radians(-70 + 35 * i)
        p = V((math.sin(a) * .128, .055 + math.cos(a) * .134, 1.850 - .035 * math.cos(a)))
        for e in ((0, 0, 0), (.016, 0, -.012), (-.012, .004, -.015)):
            s.ball(p + V(e), .0125, "head", BERRY, seg=6, rows=4)


def class_outfit():
    """Moss and leaves over bark, a kilt that leaves the legs free, and a rune stone on the back."""
    s = part("outfit_ogham_seer")
    # Its own bare back, chest and arms.
    arms = ("hips", "spine", "chest", "neck", "upper", "fore", "hand")
    flesh.wear(s, lambda w, p: sum(v for k, v in w.items() if k.split("_")[0] in arms) > .6, "Skin", shade(WHITE, .95))
    for t, cnt in ((.98, 6), (1.35, 6)):  # tufts at the elbows
        for n, f, sx in SIDES:
            c, d = along(t), (D1 if t < 1 else D2)
            for i in range(cnt):
                a = math.radians(100 + 160 * i / (cnt - 1))
                o = (Y * math.cos(a) + d.cross(Y).normalized() * math.sin(a))
                p = c + o * .045
                s.spike(f(p), f(p + o * .022 + d * .075), .020, "upper_" + n if t < .9 else "fore_" + n, shade(WHITE, s.rng.uniform(.72, 1.05)), mat="Mane", seg=4)
    # A robe in the dye colour, open on the right, over the left shoulder.
    def robe(u, v, more=0.0):
        a, z = -150 + 250 * u, 1.02 + .52 * v - .24 * max(0, u - .55) * v
        tuck = min(1, max(0, (z - 1.03) / .07))  # the end is pulled in under the belt
        return on_body(a, z, .018 + (.022 + more + folds(a, z, .016)) * tuck)
    s.sheet(robe, 60, 12, .010, torso_w, mat="Main")
    s.tube([robe(k / 40, 1.0, .006) for k in range(41)], .0065, torso_w, mat="Detail", color=LEAF_LIGHT, seg=5)  # its sewn edge
    s.tube([robe(1.0, k / 12, .006) for k in range(13)], .0065, torso_w, mat="Detail", color=LEAF_LIGHT, seg=5)
    for k in range(13):  # leather lacing down the front
        z = 1.09 + .026 * k
        s.tube([on_body(-7, z, .060), on_body(0, z + .013, .066), on_body(7, z + .026, .060)], .0032, torso_w, mat="Leather", color=paint(.42, .28, .16, "leather"), seg=4)
        s.tube([on_body(7, z, .060), on_body(0, z + .013, .064), on_body(-7, z + .026, .060)], .0032, torso_w, mat="Leather", color=paint(.42, .28, .16, "leather"), seg=4)
    strap = lambda u, v, more=0.0: on_body(-52 + 118 * u, 1.10 + .34 * u + .046 * (v - .5), .060 + more)  # noqa: E731
    s.sheet(strap, 14, 2, .008, torso_w, mat="Leather", color=paint(.36, .23, .13, "leather"))
    for v in (.12, .88):  # stitches
        for k in range(34):
            s.tube([strap(k / 34, v, .0095), strap((k + .55) / 34, v, .0095)], .0016, torso_w, color=ROPE, seg=3)
    for k in (.22, .42, .62):  # little bottles and bundles of herbs on the strap
        p = strap(k, .5, .022)
        s.ball(p - Z * .012, .017, "chest", paint(.30, .42, .30, "bone"), seg=9, rows=6, squash=(1, .8, 1.35))
        s.tube([p + Z * .010, p + Z * .022], .0065, "chest", color=ROPE, seg=6)
    skirt(s, 1.06, .60, .130, off=.040, tears=.10, split=.05, pleats=8, hem=LEAF_LIGHT, hem_mat="Detail")
    skirt(s, 1.07, .80, .110, mat="Trim", off=.058, tears=.13, color=shade(WHITE, 1.25), split=.12, pleats=7)
    for i, (x, z1) in enumerate(((-.075, .52), (0, .42), (.075, .55))):  # long leaves in front
        s.leaf((x, .212, 1.03), (x * 1.5, .315, z1), .062, Y, lambda p: blend(-p.z, [(-1.04, "hips"), (-.9, "robe_f"), (9, "robe_f")]), mix(LEAF, LEAF_LIGHT, .3 * i), curl=.02)
    belt(s, 1.045, paint(.30, .22, .14, "wood"), None, h=.042, off=.062)
    wrap(s, [(1.030, .068), (1.036, .080), (1.052, .080), (1.058, .068)], "hips", color=ROPE)
    s.ball((0, .248, 1.045), .046, "hips", SLAB, seg=9, rows=6, squash=(1.1, .5, 1.1))
    rune(s, (0, .274, 1.045), X, Z, .026, "hips", "GlowLeaf", RUNES[2], r=.0055)
    # Moss and leaves on the shoulders, thickest at the back.
    for row, (z, off, ln, cnt) in enumerate(((1.42, .040, .19, 20), (1.49, .048, .17, 20), (1.555, .048, .13, 17))):
        for i in range(cnt):
            a = 360 * (i + .5 * (row % 2)) / cnt
            p = on_body(a, z, off)
            o = V((p.x, p.y, 0)).normalized()
            if row == 0 and o.y > .3:
                continue
            q = p + o * .070 - Z * ln * s.rng.uniform(.8, 1.2)
            if i % 2:
                for _ in range(9):  # a thick cloak of small leaves
                    a2 = a + s.rng.uniform(-14, 14)
                    p2 = on_body(a2, z + s.rng.uniform(-.085, .035), off + s.rng.uniform(.012, .045))
                    o2 = V((p2.x, p2.y, 0)).normalized()
                    way = (o2 * .55 - Z + V((-o2.y, o2.x, 0)) * s.rng.uniform(-.55, .55)).normalized()
                    s.leaf(p2, p2 + way * s.rng.uniform(.060, .105), s.rng.uniform(.017, .027), (o2 + Z * .5).normalized(), "chest", mix(LEAF, LEAF_LIGHT, s.rng.random() * .8 + .06 * row), curl=.008)
            else:
                s.spike(p - o * .02 + Z * .03, q, .050, "chest", mix(MOSS, MOSS_LIGHT, s.rng.random()), seg=5, bend=o * .03)
    for n, f, sx in SIDES:  # bark plates on the shoulders with toadstools
        for i in range(3):
            c = SH + V((.045 + .035 * i, .0, .105 - .050 * i))
            s.sheet(lambda u, v, c=c, f=f, i=i: f(c + V((.10 * v - .05 * (1 - math.sin(math.pi * u)), (u - .5) * (.27 - .03 * i), .03 * math.sin(math.pi * u) - .085 * v ** 1.6 + .012 * math.sin(u * 21 + i)))), 7, 3, .020, "pauldron_" + n, color=mix(WOOD, paint(.30, .34, .22, "wood"), .25 * i))
        for (x, y, z), r in (((.060, .085, .150), .030), ((.095, .045, .135), .022), ((.045, .125, .125), .018)):
            p = f(SH + V((x, y, z)))
            s.tube([p - Z * .05, p], .008, "pauldron_" + n, color=BONE, seg=5)
            s.loft([{"at": p + Z * h * r, "rx": k * r, "ry": k * r, "side": X, "front": Y, "bones": "pauldron_" + n} for h, k in ((-.1, .4), (-.05, 1), (.35, .85), (.65, .35))], seg=8, color=(.66, .30, .14))
    # The standing stone, with a hole you can see the sky through. It leans, so that its head clears the mane
    # and shows from the front, the side and the back.
    lean = Matrix.Rotation(math.radians(-24), 3, "Y")
    up = (lean @ V((0, -.10, 1))).normalized()
    side = (lean @ X).normalized()
    back = side.cross(up) if side.cross(up).y < 0 else up.cross(side)
    at = V((-.070, -.300, 1.45))
    hole = at + up * .250
    around, across = 72, 14

    def stone(i, k, face):
        t = TAU * i / around
        x, y = math.sin(t), math.cos(t)
        # From the hole to the outline of a tall stone: a round head, then a long foot.
        r = 1 / ((abs(x) / .135) ** 4 + (abs(y) / (.135 if y > 0 else .565)) ** 4) ** .25
        r *= 1 + .014 * math.sin(t * 5 + 1) + .010 * math.sin(t * 13)
        v = k / across
        belly = .046 * max(0, 1 - (2 * v - 1) ** 10) ** .5 + .0025 * math.sin(t * 9 + v * 7)
        return hole + (side * x + up * y) * (.056 + (r - .056) * v) + back * face * belly
    for face in (1, -1):
        grid = [[s.point(stone(i, k, face), "chest") for i in range(around)] for k in range(across + 1)]
        for k in range(across):
            for i in range(around):
                q = [grid[k][i], grid[k][(i + 1) % around], grid[k + 1][(i + 1) % around], grid[k + 1][i]]
                spot = stone(i, k, face)
                lichen = noise.noise(spot * 16) > .30
                s.face(q[::-1] if face * side.cross(up).dot(back) < 0 else q, mix(SLAB, MOSS_LIGHT, .45) if lichen else shade(SLAB, 1.10 + .25 * noise.noise(spot * 9)), "Detail")
    # Ogham down its face: cut dark, with only the strokes lit.
    s.tube([at + up * h + back * .047 for h in (-.26, .15)], .0050, "chest", color=shade(SLAB, .25), seg=5)
    for h, w, sg in ((-.22, .05, 1), (-.185, .05, 1), (-.11, .06, -1), (-.075, .06, -1), (-.04, .06, -1), (.03, .065, 0), (.10, .05, 1)):
        a, b = (-w, w) if sg == 0 else (0, sg * w)
        s.tube([at + up * h + back * .047 + side * a, at + up * h + back * .047 + side * b], .0058, "chest", mat="GlowLeaf", seg=4)
    for z in (1.27, 1.52):  # ropes that hold it
        s.tube([on_body(a, z, .062) if abs(a - 180) > 28 else at + up * (z - 1.42) + side * math.sin(math.radians(a)) * .30 + back * (.060 if abs(math.sin(math.radians(a))) < .4 else -.02) for a in range(70, 291, 20)], .013, "chest", color=ROPE, seg=6)
    for i in range(9):
        p = hole + up * (.125 - .010 * abs(i - 4)) + side * (.022 * (i - 4))
        s.spike(p + Z * .03, p + back * .05 - Z * s.rng.uniform(.07, .16), .030, "chest", mix(MOSS, MOSS_LIGHT, s.rng.random()), seg=4, bend=back * .02)
    for i in range(4):  # wraps on the forearms
        t = 1.50 + .10 * i
        sleeve(s, [(t - .035, .062 - .004 * i), (t - .030, .073 - .004 * i), (t + .030, .071 - .004 * i), (t + .035, .060 - .004 * i)], mat="Detail", color=shade(LINEN, 1 - .1 * (i % 2)), seg=10)


def refit():
    """Move the shared hats from a human head onto this one."""
    q = Matrix.Rotation(math.radians(-12), 3, "X")
    for name in ("head_circlet", "head_jarl_helm", "head_unwritten_crown"):
        s = parts[name]
        s.each(lambda p: V((0, .070, 1.790)) + q @ V((p.x * .98, (p.y - .026) * .90, p.z - 1.815)))


# How long the coat is, hairs per square metre, and which way they lie (None: down the limb).
COAT = {"head": (.013, 34000, (0, -.85, -.25)), "neck": (.034, 11000, (0, .1, -1)), "chest": (.030, 0, None), "upper_": (.024, 13000, None), "fore_": (.019, 15000, None),
    "hand_": (.008, 14000, None), "thigh_": (.014, 12000, None), "shin_": (.017, 15000, None), "foot_": (.016, 13000, (0, 0, -1))}


def build(h):
    head(part("body_head"))
    legs(part("body_legs"))
    hair(h)
    beards(h)
    marks()
    refit()
    class_head()
    class_outfit()
    for name in ("body_head", "body_legs", "outfit_ogham_seer"):
        parts[name].coats.append({"mat": "Skin", "zones": COAT} | ({"bald": lambda p: p.z > .84} if name == "body_legs" else {}))


def pose(name, p, t):
    """The shared movement, bent forward and with hooves that don't roll like a foot."""
    p = dict(p)
    if name != "death":
        p["spine"] = tuple(a + b for a, b in zip(p.get("spine", (0, 0, 0)), (-5, 0, 0)))
        p["neck"] = tuple(a + b for a, b in zip(p.get("neck", (0, 0, 0)), (3, 0, 0)))
    for n in ("foot_l", "foot_r"):
        if n in p:
            f = tuple(p[n]) + (0,) * (4 - len(p[n]))
            p[n] = (f[0], f[1], f[2] * .55, f[3])
    return p


def clips(m, seq, twist):
    """Motions only this class has."""
    # A two-handed sweep of the staff that slings the stones off its crown.
    m.clip("staff_sling", .66, seq("staff", [(0, {}), (.10, {**twist(-34, 8), "reach_r": (.42, -.04, 1.46), "point": (.55, -.45, .70), "reach_l": (.02, .20, 1.20)}), (.22, {**twist(22, -14, .06, .10), "reach_r": (.12, .50, 1.26), "point": (-.10, .95, .28), "reach_l": (-.24, .28, 1.06)}),
        (.36, {**twist(36, -12, .05, .08), "reach_r": (-.08, .42, 1.16), "point": (-.80, .50, .30), "reach_l": (-.36, .10, 1.04)}), (.58, {**twist(33, -8, .04, .06), "reach_r": (-.08, .38, 1.16), "point": (-.82, .36, .40), "reach_l": (-.36, .10, 1.04)}), (1, {})]), step=1)
