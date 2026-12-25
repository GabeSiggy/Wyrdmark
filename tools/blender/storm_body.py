"""The Stormcaller's body: the floating spirit of a wizard whose own lightning is eating him, from
the hands and feet inward. "Volt" is what he has already turned into.

heroes.py uses this. It changes the shared figure to this body, then adds the head, hair, beards
and face paint that fit it, the hands and feet of lightning, and the class outfit: a crooked hat,
torn robes and lapped leather shoulders.
"""
import math

import figure

figure.fit(shoulder=(.222, .008, 1.495), elbow=(.350, -.036, 1.230), wrist=(.440, .050, .980),
    torso=[(.92, .150, .120, 0), (1.02, .150, .118, 0), (1.12, .142, .112, .004), (1.22, .160, .124, .004), (1.34, .194, .142, .004),
        (1.45, .208, .144, -.002), (1.53, .184, .126, -.004), (1.585, .112, .094, .004), (1.62, .076, .072, .016)])
from figure import *  # noqa: E402,F403
from mathutils import Matrix  # noqa: E402

from kit import material, mix, of, paint, shade  # noqa: E402

SILVER = (.70, .76, .84)
FUR = paint(.38, .38, .44, "hairy")
FUR_LIGHT = paint(.72, .74, .80, "hairy")
TOTEM = paint(.36, .27, .20, "wood")
FEATHER = paint(.16, .22, .36, "hairy")
FEATHER_LIGHT = paint(.80, .84, .90, "hairy")
HEAD_AT = V((0, .030, .030))  # how much further forward and higher the head sits than a human one


def materials():
    return {"Volt": material("Volt")}


def bones(b):
    for n in ("head", "beard", "lock_1", "lock_2", "braid_r", "braid_l"):
        parent, a, c = b[n]
        b[n] = (parent, V(a) + HEAD_AT, V(c) + HEAD_AT)
    b["neck"] = ("chest", (0, .01, 1.56), (0, .06, 1.69))
    b["beard"] = ("head", (0, .17, 1.69), (0, .20, 1.36))
    figure.hand_bones(b, "l")
    return b


def crawl(s, path, r, bones_, turns=1.0, wild=.010, n=12, w=.0065, phase=0.0):
    """Lightning that climbs around a limb. `path(k)` is its middle and `r(k)` how thick it is there."""
    pts = []
    for i in range(n + 1):
        k = i / n
        c, d = path(k), (path(min(1, k + .02)) - path(max(0, k - .02))).normalized()
        a = d.cross(Y if abs(d.y) < .8 else X).normalized()
        t = 2 * math.pi * (turns * k + phase) + (.38 if i % 2 else -.38)
        pts.append(c + (a * math.cos(t) + d.cross(a) * math.sin(t)) * (r(k) + s.rng.uniform(0, wild)))
    s.tube(pts, [w * .4] + [w] * (n - 1) + [.001], bones_, mat="GlowStorm", seg=3)


def trousers(s, color=(.16, .20, .32), mat="Detail", slim=1.0):
    """Cloth that ends in burnt rags at the knee."""
    color = of(color, "cloth")
    for n, f, sx in SIDES:
        s.loft([{"at": (sx * x, .03 * math.sin((1 - z) * 3), z), "rx": a * slim, "ry": b * slim, "side": X, "front": Y, "bones": leg_w(n)} for z, x, a, b in
            ((1.0, .078, .086, .102), (.88, .100, .094, .108), (.74, .118, .092, .102), (.62, .128, .086, .094), (.545, .134, .084, .092))], seg=10, color=color, mat=mat)
        for i in range(7):
            a = 2 * math.pi * i / 7
            c = V((sx * .134 + math.cos(a) * .070, .029 + math.sin(a) * .078, .56))
            s.spike(c, c + V((math.cos(a) * .014, math.sin(a) * .014, -.15 * s.rng.uniform(.6, 1.3))), .030, "shin_" + n, shade(color, .75), mat=mat, seg=4, flat=.4)


def boots(s, *a, **kw):
    """No boots: from the knees down he is lightning in the shape of legs."""
    for n, f, sx in SIDES:
        sn, ft = "shin_" + n, "foot_" + n
        w = lambda p, sn=sn, ft=ft: blend(p.z, [(.10, ft), (.17, sn), (9, sn)])  # noqa: E731
        s.loft([{"at": f((x, y, z)), "rx": a, "ry": b, "side": X, "front": Y, "bones": w, "color": shade(WHITE, c)} for z, x, y, a, b, c in
            ((.64, .130, .028, .050, .056, .35), (.54, .134, .028, .058, .064, .5), (.42, .141, .018, .058, .068, .62), (.30, .148, .004, .046, .054, .75), (.18, .153, -.016, .034, .040, .9), (.10, .155, -.022, .036, .044, 1))], seg=8, mat="Volt")
        s.loft([{"at": f((.155, y, z)), "rx": a, "ry": b, "side": X, "front": Z, "bones": ft, "color": shade(WHITE, c)} for y, z, a, b, c in
            ((-.075, .060, .026, .032, .9), (-.03, .066, .036, .044, 1), (.05, .052, .040, .032, 1), (.12, .036, .042, .020, 1))], seg=7, mat="Volt")
        for i in range(4):  # toes that fray into sparks
            x = .155 + (i - 1.5) * .024
            s.tube([f((x, .105, .036)), f((x + .006 * (i - 1.5), .165, .040)), f((x + .012 * (i - 1.5), .215 - .012 * i, .012)), f((x + .02 * (i - 1.5), .275 - .02 * i, .020))], [.014, .012, .007, .001], ft, mat="Volt", seg=4)
        leg = lambda k, f=f: V(f((.155 - .025 * k, .010 * k, .08 + .62 * k)))  # noqa: E731
        both = lambda p, sn=sn, th="thigh_" + n: blend(p.z, [(.50, sn), (.62, th)])  # noqa: E731
        for i in range(2):
            crawl(s, leg, lambda k: .040 + .058 * min(1, k * 1.5), both, turns=.9 if i % 2 else -1.1, phase=i / 2, n=10)


def hands(s, *a, **kw):
    """Hands of lightning, whatever he wears. The right one holds the staff and the left one is open."""
    figure.hands(s, "Volt", WHITE, only="r")
    figure.open_hand(s, "l", WHITE, shade(WHITE, .8), thick=1.05, long=1.12, mat="Volt")
    sleeve(s, [(1.10, .046, shade(WHITE, .4)), (1.40, .046, shade(WHITE, .55)), (1.75, .040, shade(WHITE, .8)), (1.99, .036, WHITE)], mat="Volt", seg=8)
    for n, f, sx in SIDES:
        for i in range(2):  # it climbs over the sleeve toward the shoulder
            crawl(s, lambda k, f=f, e=(.25, .70)[i]: V(f(along(1.96 - (1.96 - e) * k))), lambda k: .046 + .072 * min(1, k * 1.9), figure.arm_w(n), turns=1.3 if i % 2 else -1.0, phase=i / 2, n=12)


# ------------------------------------------------------------------ head, in human measures: place() moves it
FACE = [(1.636, .012, .014, .092), (1.660, .034, .038, .070), (1.700, .060, .070, .048), (1.75, .078, .094, .040), (1.80, .090, .111, .032), (1.85, .094, .116, .022), (1.89, .084, .104, .010), (1.92, .055, .070, -.004), (1.936, .018, .024, -.012)]


def on_face(x, z, off=0.0):
    """The front of the face at a side offset and height."""
    for (z0, a0, b0, y0), (z1, a1, b1, y1) in zip(FACE, FACE[1:]):
        if z <= z1:
            k = max(0, (z - z0) / (z1 - z0))
            a, b, y = a0 + (a1 - a0) * k, b0 + (b1 - b0) * k, y0 + (y1 - y0) * k
            break
    c = min(.98, abs(x) / a)
    return V((x, y + (b + off) * (1 - c ** 2.1) ** (1 / 2.1), z))


def head(s):
    s.loft([{"at": (0, y, z), "rx": a, "ry": b, "side": X, "front": Y, "bones": "head", "color": shade(WHITE, 1.05 if z < 1.8 else .95)} for z, a, b, y in FACE], seg=16, mat="Skin", power=2.2)
    # A long hooked nose, and a mouth that turns down.
    s.loft([{"at": (0, y, z), "rx": a, "ry": b, "side": X, "front": V((0, .85, .5)), "bones": "head"} for z, y, a, b in ((1.828, .134, .008, .010), (1.800, .150, .011, .016), (1.772, .170, .014, .020), (1.748, .182, .018, .018), (1.732, .172, .014, .012), (1.730, .150, .008, .008))], seg=8, mat="Skin", color=shade(WHITE, 1.02))
    s.tube([on_face(x, 1.698 - abs(x) * .25, .001) for x in (-.034, -.016, 0, .016, .034)], [.002, .0050, .0055, .0050, .002], "head", mat="Skin", color=shade(WHITE, .40), seg=5)
    s.ball(on_face(0, 1.668, -.012), .026, "head", shade(WHITE, 1.02), mat="Skin", seg=7, rows=5)
    for sx in (-1, 1):
        # Eyes full of light, deep under a heavy brow.
        s.ball(on_face(sx * .040, 1.796, -.007), .021, "head", shade(WHITE, .30), mat="Skin", seg=8, rows=5, squash=(1.25, .5, .8))
        s.tube([on_face(sx * x, z, .003) for x, z in ((.020, 1.792), (.034, 1.797), (.050, 1.800), (.062, 1.802))], [.002, .0085, .0080, .002], "head", mat="FocusStorm", seg=6)
        s.tube([on_face(sx * x, z, e) for x, z, e in ((.006, 1.812, .006), (.028, 1.820, .014), (.054, 1.832, .012), (.082, 1.830, .002))], [.009, .014, .013, .005], "head", mat="Skin", color=shade(WHITE, .80), seg=6)
        for k in range(5):  # wild eyebrows
            p = on_face(sx * (.016 + .015 * k), 1.822 + .004 * k, .016 - .001 * k)
            s.spike(p, p + V((sx * (.012 + .008 * k), .012 - .004 * k, .018 + .006 * k)), .0095, "head", shade(WHITE, .85 + .1 * (k % 2)), mat="Hair", seg=4)
        # Cheekbones, and a scar of lightning down one side.
        s.tube([on_face(sx * x, z, e) for x, z, e in ((.040, 1.764, .0), (.062, 1.768, .005), (.084, 1.782, .0))], [.006, .013, .006], "head", mat="Skin", color=shade(WHITE, 1.05), seg=6)
        # Long pointed ears, mostly hidden by hair.
        s.sheet(lambda u, v, sx=sx: V((sx * (.088 + .050 * v), .010 - .105 * v, 1.785 + .062 * v)) + Z * ((u - .5) * .062 * (1 - v ** 2)) + Y * (.012 * math.sin(math.pi * u)), 4, 4, .008, "head", mat="Skin", color=shade(WHITE, .9), under=shade(WHITE, .7))
    # Cracks of light that spread over the face from below.
    for pts in (((.070, 1.700), (.060, 1.728), (.074, 1.746), (.060, 1.768), (.070, 1.786), (.060, 1.812)), ((.074, 1.746), (.088, 1.758), (.084, 1.778)), ((-.066, 1.700), (-.076, 1.724), (-.062, 1.742), (-.072, 1.762)), ((.030, 1.850), (.040, 1.872), (.028, 1.888))):
        s.tube([on_face(x, z, .002) for x, z in pts], [.0042] * (len(pts) - 1) + [.001], "head", mat="GlowStorm", seg=3)


def neck(s):
    W = lambda p: blend(p.z, [(1.57, "chest"), (1.63, "neck"), (1.71, "head")])  # noqa: E731
    s.loft([{"at": (0, y, z), "rx": a, "ry": a * 1.08, "side": X, "front": Y, "bones": W} for z, a, y in ((1.53, .078, -.004), (1.60, .058, .014), (1.66, .054, .034), (1.74, .058, .052))], seg=11, mat="Skin", color=shade(WHITE, .85))
    for sx in (-1, 1):
        s.tube([V((sx * x, y, z)) for x, y, z in ((.050, .045, 1.56), (.036, .062, 1.60), (.048, .062, 1.635), (.034, .085, 1.67))], [.006, .0055, .005, .001], W, mat="GlowStorm", seg=3)


# ------------------------------------------------------------------ hair that streams like smoke
def streams(s, spots, r, bones_="head"):
    for p, d, bend in spots:
        s.spike(p, V(p) + V(d), r * s.rng.uniform(.85, 1.15), bones_, shade(WHITE, s.rng.uniform(.75, 1.15)), mat="Hair", seg=5, flat=.55, bend=bend)


def swept(n, length, up, rows=3, front=.10):
    """Strands from the hairline over the skull, blown up and back."""
    out = []
    for row in range(rows):
        for i in range(n - row):
            a = (i - (n - 1 - row) / 2) / (n / 2)
            y = front - .075 * row
            z = 1.900 + .028 * (row > 0) - .050 * a * a - .012 * row
            p = V((a * .082, y, z))
            k = length * (1 - .25 * a * a) * (.75 + .25 * row / max(1, rows - 1))
            out.append((p, V((a * .06, -k, up * k * (1 - .5 * a * a))), (a * .012, .012, .030)))
    return out


def scalp(s):
    s.loft([{"at": (0, y - .012, z), "rx": a + .008, "ry": b + .004, "side": X, "front": Y, "bones": "head"} for z, a, b, y in ((1.845, .090, .104, .008), (1.87, .088, .104, .006), (1.90, .076, .094, -.002), (1.925, .054, .068, -.012), (1.942, .018, .022, -.018))], seg=14, mat="Hair", color=shade(WHITE, .75))


def hair(h):
    s = part("hair_1")
    scalp(s)
    streams(s, swept(7, .13, .55), .026)
    s = part("hair_2")
    scalp(s)
    streams(s, swept(7, .24, .30), .032)
    s = part("hang_2")
    W = lambda p: blend(-p.z, [(-1.80, "head"), (-1.68, "lock_1"), (-1.58, "lock_1"), (-1.44, "lock_2"), (9, "lock_2")])  # noqa: E731
    for i in range(11):
        a = math.radians(100 + 160 * i / 10)
        d = V((math.sin(a), math.cos(a), 0))
        k = s.rng.uniform(.8, 1.15)
        s.spike((d.x * .084, .012 + d.y * .100, 1.83), (d.x * .16, -.06 + d.y * .17, 1.83 - .46 * k), .034, W, shade(WHITE, s.rng.uniform(.75, 1.12)), mat="Hair", seg=5, flat=.45, bend=d * .055)
    s = part("hair_3")
    scalp(s)
    streams(s, swept(6, .10, .35, 2), .024)
    s = part("hang_3")
    for n, f, sx in SIDES:
        h["braid"](s, [f(p) for p in ((.090, .060, 1.775), (.108, .080, 1.70), (.118, .100, 1.62), (.120, .118, 1.54), (.114, .130, 1.46))], .020, "braid_" + n)
    s = part("hair_4")
    scalp(s)
    s.loft([{"at": V((0, -.030, 1.940)) + V((0, -.35, .94)) * t, "rx": r, "ry": r, "side": X, "front": V((0, .94, .35)), "bones": "head"} for t, r in ((-.02, .032), (-.012, .040), (.020, .036), (.028, .028))], seg=10, color=SILVER, mat="Metal")
    for i in range(9):
        a = 2.399 * i
        s.spike((.012 * math.sin(a), -.040 + .012 * math.cos(a), 1.955), (.055 * math.sin(a), -.140 - .012 * i, 2.20 - .017 * i), .028, "head", shade(WHITE, .75 + .05 * i), mat="Hair", seg=5, bend=(.02 * math.sin(a), .040, .02))
    s = part("hair_5")
    scalp(s)
    for i in range(10):
        k = i / 9
        p = V((0, .108 - .225 * k, 1.892 + .055 * math.sin(math.pi * min(1, k * 1.25)) - .10 * k ** 3))
        s.spike(p, p + V((0, -.07 - .05 * k, .165 * math.sin(math.pi * (.30 + .55 * k)))), .038, "head", shade(WHITE, .8 + .25 * (i % 2)), mat="Hair", seg=5, flat=.4, bend=(0, .028, .014))


def beards():
    W = lambda p: blend(p.z, [(1.60, "beard"), (1.69, "head"), (9, "head")])  # noqa: E731

    def full(s, n, length, r, rows=2, blow=.0):
        """A beard from ear to ear, longest at the chin. `blow` pushes it aside, like wind."""
        for row in range(rows):
            for i in range(n - row * 2):
                a = (i - (n - 1 - row * 2) / 2) / (n / 2)
                p = on_face(a * .076, 1.690 + .075 * a * a - .014 * row, -.004 + .008 * row)
                k = length * (1 - .55 * a * a) * s.rng.uniform(.85, 1.12)
                s.spike(p, p + V((a * .05 + blow * k, .040 + .030 * row, -k)), r * (1 - .25 * abs(a)), W, shade(WHITE, s.rng.uniform(.92, 1.25)), mat="Hair", seg=5, flat=.55, bend=(-a * .012 - blow * .03, .022, 0))

    def moustache(s, drop, out):
        for sx in (-1, 1):
            for k in range(2):
                p = on_face(sx * (.008 + .008 * k), 1.718 - .006 * k, .010)
                s.spike(p, p + V((sx * out * (1 + .25 * k), .006, -drop * (1 - .2 * k))), .0125, W, shade(WHITE, .95 + .1 * k), mat="Hair", seg=5, flat=.7, bend=(sx * .012, .014, .012))
    s = part("beard_1")
    full(s, 9, .075, .022)
    moustache(s, .040, .045)
    s = part("beard_2")
    full(s, 11, .34, .033, 3, .10)
    moustache(s, .150, .060)
    s = part("beard_3")
    full(s, 9, .13, .026)
    moustache(s, .110, .070)
    for x, n in ((0, 5), (-.036, 4), (.036, 4)):
        for k in range(n):
            s.ball((x * (1 + .3 * k), .168 + .008 * k, 1.60 - .038 * k), .024 - .002 * k, "beard", shade(WHITE, .85 + .18 * (k % 2)), mat="Hair", seg=6, rows=4, squash=(1, .85, 1.2))
        z = 1.60 - .038 * n
        s.loft([{"at": (x * (1 + .3 * n), .168 + .008 * n, z + h), "rx": r, "ry": r, "side": X, "front": Y, "bones": "beard"} for h, r in ((-.004, .013), (0, .018), (.020, .018), (.024, .013))], seg=8, color=SILVER, mat="Metal")
        s.spike((x * (1 + .3 * n), .168 + .008 * n, z), (x * (1 + .3 * n), .172 + .008 * n, z - .05), .014, "beard", WHITE, mat="Hair", seg=5)


def class_head():
    """A crooked, pointed hat with a wide ragged brim, a charm band and two feathers."""
    s = part("head_stormcaller")
    tilt = Matrix.Rotation(math.radians(9), 3, "X") @ Matrix.Rotation(math.radians(-4), 3, "Y")
    base = V((0, .006, 1.872))
    cone = [(0, 0, .0, .112, .134), (.0, -.004, .050, .104, .124), (.004, -.016, .115, .086, .100), (.010, -.036, .175, .072, .082), (.020, -.072, .235, .056, .062), (.034, -.122, .280, .044, .046),
        (.050, -.178, .300, .032, .033), (.062, -.228, .290, .021, .021), (.068, -.262, .262, .004, .004)]
    path = [base + tilt @ V(c[:3]) for c in cone]
    rings = []
    for i, p in enumerate(path):
        d = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        front = (Y - d * d.y).normalized()
        rings.append({"at": p, "rx": cone[i][3] * (1.07 if i in (3, 5) else 1), "ry": cone[i][4] * (1.07 if i in (3, 5) else 1), "side": front.cross(d), "front": front, "bones": "head", "color": shade(WHITE, 1.08 if i in (3, 5) else .92)})
    s.loft(rings, seg=16, mat="Main", wobble=.02)

    def brim(u, v):
        a = 2 * math.pi * u
        c, q = math.sin(a), math.cos(a)
        r = .010 + (.150 + .030 * max(0, q) + .012 * math.sin(a * 3 + 1) + .010 * math.sin(a * 11)) * v
        droop = -.052 * v ** 1.6 * (1 + .5 * math.sin(a * 2 + .6)) + .030 * v ** 2 * abs(c) ** 3
        return base + tilt @ V((c * (.106 + r), q * (.128 + r), .006 + droop))
    s.sheet(brim, 24, 3, .012, "head", mat="Main", color=lambda u, v: shade(WHITE, .95 + .25 * v), under=shade(WHITE, .5))
    s.tube([brim(k / 24, 1) for k in range(25)], .0085, "head", mat="Trim", color=shade(WHITE, 1.4), seg=5, caps=False)
    for z, r, c in ((.012, .008, .75), (.034, .011, 1.0), (.056, .006, .75)):  # the band
        s.tube([base + tilt @ V((math.sin(a) * (.110 - z * .13 + .004), math.cos(a) * (.132 - z * .16 + .004), z)) for a in (2 * math.pi * k / 22 for k in range(23))], r, "head", color=shade(DARK_LEATHER, c * 1.5), seg=5, caps=False)
    at = base + tilt @ V((0, .140, .036))
    s.ball(at, .030, "head", SILVER, mat="Metal", seg=10, rows=5, squash=(1, .45, 1.1))
    s.ball(at + Y * .010, .017, "head", WHITE, mat="GlowStorm", seg=8, rows=5, squash=(1, .6, 1.1))
    for i in range(7):
        a = math.radians(-110 + 28 * i + (20 if i > 3 else 0))
        s.spike(base + tilt @ V((math.sin(a) * .116, math.cos(a) * .138, .046)), base + tilt @ V((math.sin(a) * .124, math.cos(a) * .148, .010)), .0085, "head", BONE, seg=5, flat=.9)
    for i, (dx, dz, c) in enumerate(((.115, .190, FEATHER), (.150, .130, FEATHER_LIGHT))):  # feathers
        p = base + tilt @ V((.112, .004 - .030 * i, .040))
        q = p + V((dx, -.090 - .04 * i, dz))
        s.leaf(p, q, .026, V((.6, .7, -.3)), "head", c, curl=.010)
        s.tube([p, p.lerp(q, .5) + V((.010, .014, 0)), q], [.005, .004, .001], "head", color=BONE, seg=4)


def strips(s, spots, bones_, mat="Main", color=WHITE, w=.024):
    """Torn strips of cloth that hang from an edge."""
    for p, ln in spots:
        p = V(p)
        k = ln * s.rng.uniform(.6, 1.2)
        s.spike(p + Z * .02, p + V((s.rng.uniform(-.02, .02), s.rng.uniform(-.02, .02), -k)), w * s.rng.uniform(.7, 1.2), bones_, shade(color, s.rng.uniform(.7, 1.15)), mat=mat, seg=4, flat=.3)


def class_outfit():
    """Torn storm robes, scaled leather on the shoulders, a fur collar and charms. The hem is burnt away."""
    s = part("outfit_stormcaller")
    wrap(s, [(.94, .014), (1.12, .018), (1.34, .020), (1.48, .022), (1.56, .014)], mat="Main")
    trousers(s)
    boots(s)
    # The robe ends in tatters, so the lightning under it shows.
    skirt(s, 1.05, .62, .130, off=.022, tears=.20, pleats=8, seg=18)
    skirt(s, 1.06, .50, .185, mat="Trim", off=.042, split=.17, tears=.30, pleats=7, color=shade(WHITE, 1.5), seg=18)
    robe_w = lambda p: blend(-p.z, [(-.98, "hips"), (-.84, "robe_f"), (9, "robe_f")])  # noqa: E731
    panel = lambda u, v: V(((u - .5) * (.150 + .05 * v), .160 + .095 * v + .008 * math.sin(u * 9), 1.03 - .50 * v - .06 * (1 - abs(u - .5) * 2) * v ** 3))  # noqa: E731
    s.sheet(panel, 4, 6, .010, robe_w, mat="Trim", color=shade(WHITE, 1.1))
    for sg in (0, 1):
        s.tube([panel(sg, v / 6) + V((0, .006, 0)) for v in range(7)], .0065, robe_w, mat="Metal", color=SILVER, seg=4)
    s.tube([panel(u, v) + V((0, .010, 0)) for u, v in ((.5, .20), (.68, .34), (.38, .42), (.66, .60), (.44, .66), (.54, .86))], [.002, .0085, .0085, .0085, .0085, .002], robe_w, mat="GlowStorm", seg=4)
    # Points of light, like deep inside a storm cloud.
    for i in range(9):
        s.ball(on_body(s.rng.uniform(-75, 75), s.rng.uniform(1.14, 1.46), .028), s.rng.uniform(.006, .011), torso_w, WHITE, mat="GlowStorm", seg=4, rows=3)
    for sg, c in ((1, DARK_LEATHER), (-1, LEATHER)):
        s.tube([on_body(sg * a, z, .032) for a, z in ((-58, 1.49), (-38, 1.42), (-12, 1.32), (14, 1.22), (40, 1.12))], .019, torso_w, color=c, seg=5, flat=.4)
    # A wide belt with a silver boss, a pouch and bones.
    belt_w = {"hips": .8, "spine": .2}
    wrap(s, [(1.000, .038), (1.010, .050), (1.105, .044), (1.115, .032)], belt_w, color=DARK_LEATHER)
    for z in (1.010, 1.105):
        wrap(s, [(z - .007, .046), (z, .055), (z + .007, .046)], belt_w, color=SILVER, mat="Metal", caps=(False, False))
    s.ball((0, .176, 1.056), .052, "hips", SILVER, mat="Metal", seg=12, rows=6, squash=(1, .40, 1))
    s.tube([V((.0045 * k * math.cos(k * .8), .200 - .0012 * k, 1.056 + .0045 * k * math.sin(k * .8))) for k in range(10)], .0048, "hips", color=shade(SILVER, .6), mat="Metal", seg=4)
    s.ball((0, .196, 1.056), .015, "hips", WHITE, mat="GlowStorm", seg=7, rows=5)
    s.ball((-.170, .105, .975), .058, "hips", LEATHER, seg=9, rows=6, squash=(.85, .8, 1.1))
    for i in range(5):
        x = .075 + .022 * i
        s.tube([(x, .172 - .006 * i, 1.0), (x, .188 - .006 * i, .93)], .0035, "robe_f", color=ROPE, seg=3)
        s.spike((x, .188 - .006 * i, .935), (x + .004, .194 - .006 * i, .865 - .012 * (i % 2)), .010, "robe_f", shade(BONE, .8 + .1 * (i % 3)), seg=4, flat=.9)
    # Wide torn sleeves. What comes out of them is no longer an arm.
    sleeve(s, [(-.10, .080), (.15, .092), (.6, .090), (1.0, .098), (1.30, .126), (1.29, .112), (1.0, .086)], mat="Main")
    hands(s)
    for n, f, sx in SIDES:
        c, u_ = along(1.28), D2.cross(Y).normalized()
        strips(s, [(f(c + Y * math.cos(a) * .120 + u_ * math.sin(a) * .114), .20) for a in (2 * math.pi * k / 9 for k in range(9))], "fore_" + n)
        # Shoulders: lapped leather with silver edges, and horns.
        for i in range(3):
            c = SH + V((.012 + .036 * i, 0, .092 - .042 * i))
            lap = lambda u, v, c=c, f=f, i=i: f(c + V((-.03 + .125 * v - .045 * abs(2 * u - 1) ** 2, (u - .5) * (.290 - .022 * i), .042 * math.cos((u - .5) * math.pi) - .080 * v ** 1.5 + .020 * v ** 4)))  # noqa: E731
            s.sheet(lap, 8, 3, .012, "pauldron_" + n, color=shade(paint(.22, .27, .38, "leather"), 1.15 - .10 * i))
            s.tube([lap(k / 8, 1) for k in range(9)], .0075, "pauldron_" + n, color=SILVER, mat="Metal", seg=4)
        s.ball(f(SH + V((.045, .085, .100))), .026, "pauldron_" + n, WHITE, mat="GlowStorm", seg=6, rows=4, squash=(1, .7, 1))
        s.spike(f(SH + V((.075, .0, .080))), f(SH + V((.170, -.02, .225))), .027, "pauldron_" + n, BONE, seg=5, flat=.9, bend=f(V((.030, 0, -.010))))
        s.spike(f(SH + V((.055, -.080, .085))), f(SH + V((.130, -.13, .190))), .021, "pauldron_" + n, shade(BONE, .9), seg=5, flat=.9, bend=f(V((.024, 0, -.008))))
    for row, (z, off, ln, cnt) in enumerate(((1.505, .042, .125, 14), (1.560, .040, .105, 12))):  # the fur collar
        for i in range(cnt):
            a = 360 * (i + .5 * (row % 2)) / cnt
            p = on_body(a, z, off)
            o = V((p.x, p.y, 0)).normalized()
            s.spike(p - o * .02 + Z * .02, p + o * .050 + Z * (-ln * s.rng.uniform(.8, 1.2) * (1 if row == 0 else .35)), .036, "chest", mix(FUR, FUR_LIGHT, s.rng.random() * .6 + .3 * row), seg=4, flat=.6, bend=o * .020 + Z * .02)

def arc(s, rng, a, b, wild, r, bones_, mat, n=6):
    """A jagged bolt from a to b."""
    a, b = V(a), V(b)
    pts = [a.lerp(b, k / n) + (V((0, 0, 0)) if k in (0, n) else V((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))) * wild) for k in range(n + 1)]
    s.tube(pts, [r * .5] + [r] * (n - 1) + [r * .1], bones_, mat=mat, seg=3)
    return pts


def lightning(s, c, size, bones_, seed, rings=2):
    """Three different tangles of lightning around a point. The game shows one at a time, so it flickers."""
    import random
    rng = random.Random(seed)
    for frame in range(3):
        mat = "Arc%d" % (frame + 1)
        for k in range(rings):  # broken rings
            ax = V((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))).normalized()
            u = ax.cross(X if abs(ax.x) < .8 else Y).normalized()
            w = ax.cross(u)
            t0 = rng.uniform(0, 6.28)
            n = 9
            pts = [c + (u * math.cos(t0 + 4.6 * i / n) + w * math.sin(t0 + 4.6 * i / n)) * size * rng.uniform(.75, 1.15) for i in range(n + 1)]
            s.tube(pts, [.002] + [.0055] * (n - 1) + [.001], bones_, mat=mat, seg=3)
        for k in range(rings + frame % 2):  # and branches that reach out
            d = V((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-.4, 1.2))).normalized()
            pts = arc(s, rng, c + d * size * .4, c + d * size * rng.uniform(1.9, 2.7), size * .22, .0058, bones_, mat)
            p = pts[3]
            arc(s, rng, p, p + (d + V((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))).normalized() * size * .9, size * .14, .0038, bones_, mat, 4)


def class_weapon(h):
    """A gnarled shaman's staff with horns that hold storm glass, and lightning in the free hand."""
    s = part("weapon_stormcaller")
    G = PALM
    h["pole"](s, -.92, .88, .0195, shade(TOTEM, .95), bend=.016)
    s.tube([G + V((.021 * math.cos(k * .75), .20 + k * .040, .021 * math.sin(k * .75))) for k in range(17)], .0060, "weapon", color=shade(DARK_LEATHER, 1.4), seg=4)
    top = G + V((0, .88, 0))
    for sg in (-1, 1):
        s.tube([top + V((0, -.06, 0)), top + V((0, .010, sg * .075)), top + V((0, .105, sg * .125)), top + V((0, .220, sg * .110)), top + V((0, .315, sg * .055))], [.020, .021, .018, .012, .002], "weapon", color=BONE, seg=7)
        for y, z in ((.03, .092), (.10, .128)):
            s.ball(top + V((0, y, sg * z)), .0225, "weapon", SILVER, mat="Metal", seg=8, rows=4, squash=(1, .5, 1))
    for i, (d, ln, r) in enumerate((((0, 0, 0), .24, .036), ((.036, 0, .022), .14, .019), ((-.036, 0, .018), .16, .019), ((0, 0, -.044), .13, .018))):
        c = top + V(d) + V((0, .010, 0))
        s.loft([{"at": c + V((d[0] * k * .8, ln * k, d[2] * k * .8)), "rx": r * q, "ry": r * q, "side": X, "front": Z, "bones": "weapon"} for k, q in ((0, .35), (.35, 1), (.75, .75), (1.1, .04))], seg=5, mat="FocusStorm")
    s.box(top + V((0, -.085, 0)), (.066, .085, .070), color=TOTEM, bones="weapon", bevel=.35)  # a face under the horns
    for sg in (-1, 1):
        s.ball(top + V((.034, -.075, sg * .016)), .0085, "weapon", WHITE, mat="GlowStorm", seg=5, rows=3)
        s.ball(top + V((-.034, -.075, sg * .016)), .0085, "weapon", WHITE, mat="GlowStorm", seg=5, rows=3)
    for y in (-.88, -.09, .09, .74):
        h["ring"](s, y, .027, .011, SILVER)
    for i, (x, c) in enumerate(((-.03, FEATHER), (.0, FEATHER_LIGHT), (.03, FEATHER))):
        a = G + V((x, .74, -.028))
        s.tube([a, a + V((x * .6, -.03, -.055))], .0035, "weapon", color=ROPE, seg=4)
        s.leaf(a + V((x * .6, -.03, -.055)), a + V((x * 1.8, -.075 + .01 * i, -.215 + .03 * i)), .021, X if x >= 0 else -X, "weapon", c, curl=.006)
    lightning(s, top + V((0, .13, 0)), .105, "weapon", 5)
    # The left hand.
    c = left(PALM) + left(D2) * .055 + V((.0, .055, .045))
    s.ball(c, .034, "hand_l", WHITE, mat="FocusStorm", seg=9, rows=6)
    lightning(s, c, .100, "hand_l", 11)
    for n, f, sx in SIDES:
        lightning(s, V(f((.155, .06, .05))), .062, "foot_" + n, 21 + sx, 1)


def place():
    """Move everything made in human head measures onto this head, which is longer and further forward."""
    for name, s in parts.items():
        if name in ("body_head", "head_stormcaller", "head_circlet", "head_jarl_helm", "head_unwritten_crown") or name.split("_")[0] in ("mark", "hair", "hang", "beard"):
            s.verts = [HEAD_AT + V((p.x * .98, p.y, 1.80 + (p.z - 1.80) * 1.05)) for p in s.verts]


def build(h):
    s = part("body_head")
    head(s)
    hair(h)
    beards()
    class_head()
    place()
    neck(s)
    class_outfit()
    class_weapon(h)


def pose(name, p, t):
    """He floats: no steps. His legs hang and drift behind a move, toes down, and the left hand holds
    the lightning."""
    a, b = math.sin(TAU * t), math.cos(TAU * t)
    if name == "death":
        return p
    p = {k: v for k, v in p.items() if not k.startswith(("foot_", "thigh_", "shin_"))}
    x, y, z = p.get("move", (0, 0, 0))

    def hang(back, side=0.0, lift=0.0):
        """The feet: `back` is how far they trail, in metres."""
        return {"foot_r": (-.06 - back + .03 * a, .20 + lift + .020 * b, -46 - 40 * back, side + .01), "foot_l": (-.14 - back * 1.15 + .03 * b, .30 + lift - .020 * a, -58 - 40 * back, side - .01)}
    if "_run_" in name:
        dx, dy = {"f": (0, 1), "b": (0, -1), "r": (1, 0), "l": (-1, 0)}[name[-1]]
        lean = 20 if dy > 0 else 9
        p.update({"move": (0, .03 * dy, .20 + .014 * a), "hips": (-lean * dy, 13 * dx, 3 * a), "spine": (-6 * dy, 4 * dx, 0), "chest": (-6 - 4 * dy, 3 * dx, -2 * a), "neck": (2 + 8 * dy, -5 * dx, 0), "head": (13 * dy, -8 * dx, 0),
            "reach_r": (.38, .22, 1.14 + .008 * b), "point": (.03, .45, .86), "reach_l": (-.48, .04 if dy >= 0 else .18, 1.22 + .012 * a), "point_l": (-.55, .25, .70),
            "robe_f": (10 * dy + 3 * a, -10 * dx, 0), "robe_b": (-22 * max(dy, 0) + 14 * max(-dy, 0) + 3 * b, -10 * dx, 0)})
        return {**p, **hang(.40 * dy if dy > 0 else .34 * dy, -.30 * dx, .10 if dy > 0 else 0)}
    p["chest"] = tuple(i + j for i, j in zip(p.get("chest", (0, 0, 0)), (-6, 0, 0)))
    if name.endswith("_rest"):  # sunk low, legs folded under him, just off the ground
        p["move"] = (x, y + .03, z - .08)
        return {**p, "foot_r": (-.30, .10, -80, .02), "foot_l": (-.34, .13, -84, -.02), "robe_f": (34, 0, 0)}
    if name.endswith("_overload"):  # arms thrown wide in the middle of the ball, looking down at the world
        return {"move": (.02 * a, 0, .40 + .035 * b), "hips": (8, 3 * a, 0), "spine": (6, 0, 4 * a), "chest": (8 + 3 * b, 0, 5 * a), "neck": (-6, 0, -2 * a), "head": (-14 - 2 * b, 4 * b, -4 * a), "robe_f": (22 + 8 * a, 0, 0), "robe_b": (-26 - 8 * b, 0, 0),
            "reach_r": (.56, .16 + .03 * a, 1.52 + .04 * b), "point": (.45, .10, .88), "reach_l": (-.56, .16 - .03 * a, 1.52 + .04 * a), "point_l": (-.80, .20, .55), **hang(.10, 0, .30)}
    p["move"] = (x, y, z + .20 + .020 * a * name.endswith(("_idle", "_cast")))
    if name.endswith("_idle"):
        p.update({"reach_l": (-.44, .30 + .006 * a, 1.27 + .012 * b), "point_l": (-.30, .55, .75)})
    elif name.endswith("_cast"):
        p.update({"reach_l": (-.38 + .02 * b, .40, 1.62 + .02 * a), "point_l": (-.15, .55, .85)})
    elif "reach_l" in p:
        p.setdefault("point_l", (-.20, .75, .55))
    return {**p, **hang(.16 if name.endswith("_air") else .02, 0, .10 if name.endswith("_air") else 0)}


def clips(m):
    """Motions only this class has."""
    m.clip("staff_overload", 1.6, lambda t: {}, step=4)
