"""The Stormcaller's body: the floating spirit of a wizard whose own lightning is eating him, from
the hands and feet inward. "Volt" is what he has already turned into.

heroes.py uses this. It changes the shared figure to this body, then adds the head, hair, beards
and face paint that fit it, the hands and feet of lightning, and the class outfit: a crooked hat,
torn robes and lapped leather shoulders.

What each design is meant to feel like, and what to keep: art/design-notes/classes.md
"""
import math

import figure
import flesh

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


# A lean old man: narrow, with a smaller head.
EYE = (.036, .128, 1.7965)  # before place()
PROPORTIONS_OF_ITS_OWN = {"sit": (-.034, 0, -.034), "eye": (EYE[0] * .98, EYE[1] + HEAD_AT.y, 1.80 + (EYE[2] - 1.80) * 1.05 + HEAD_AT.z), "chest": (1.02, .94, 1.0)}


TALL = 2.0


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
    flesh.wear(s, lambda w, p: sum(v for k, v in w.items() if k[:-2] in ("shin", "foot")) > .3, "Volt",
        lambda p: shade(WHITE, 1 - .65 * min(1, max(0, (p[2] - .15) / .42))), open_hands="l")
    for n, f, sx in SIDES:
        sn, ft = "shin_" + n, "foot_" + n
        leg = lambda k, f=f: V(f((.155 - .025 * k, .010 * k, .08 + .62 * k)))  # noqa: E731
        both = lambda p, sn=sn, th="thigh_" + n: blend(p.z, [(.50, sn), (.62, th)])  # noqa: E731
        for i in range(2):
            crawl(s, leg, lambda k: .040 + .058 * min(1, k * 1.5), both, turns=.9 if i % 2 else -1.1, phase=i / 2, n=10)


def hands(s, *a, climb=True, **kw):
    """Hands of lightning, whatever he wears. The right one holds the staff and the left one is open."""
    flesh.wear(s, lambda w, p: sum(v for k, v in w.items() if k[:-2] in ("fore", "hand", "claw", "thumb")) > .3, "Volt", WHITE, open_hands="l")
    for n, f, sx in SIDES if climb else ():
        for i in range(2):  # it climbs over the sleeve toward the shoulder
            crawl(s, lambda k, f=f, e=(.25, .70)[i]: V(f(along(1.96 - (1.96 - e) * k))), lambda k: .046 + .072 * min(1, k * 1.9), figure.arm_w(n), turns=1.3 if i % 2 else -1.0, phase=i / 2, n=12)


# ------------------------------------------------------------------ head, in human measures: place() moves it
FACE = [(1.636, .012, .014, .092), (1.660, .034, .038, .070), (1.700, .060, .070, .048), (1.75, .078, .094, .040), (1.80, .090, .111, .032), (1.85, .094, .116, .022), (1.89, .084, .104, .010), (1.92, .055, .070, -.004), (1.936, .018, .024, -.012)]


_face = {}


def on_face(x, z, off=0.0):
    """A point on the front of the real face, `off` metres above the skin."""
    if not _face:
        # The human's head, taken back to the measures that the hair, the hat and the marks are drawn in.
        head, at, turn_ = figure._reshape["head"]
        back = turn_.inverted()
        points, pull = flesh.fitted("l")
        def undo(p):
            q = head + back @ (V(p) - at) - HEAD_AT
            return V((q.x / .98, q.y, 1.80 + (q.z - 1.80) / 1.05))
        near = [w.get("head", 0) > .5 for w in pull]
        faces = [list(dict.fromkeys(f)) for f in figure.human.faces.tolist() if all(near[v] and not figure.human.eyes[v] for v in f)]
        _face["tree"] = flesh.BVHTree.FromPolygons([undo(p) for p in points], faces)
        _face["undo"] = undo
    hit = _face["tree"].ray_cast(V((x, 1.0, z)), V((0, -1, 0)))
    if hit[0] is None:
        hit = _face["tree"].find_nearest(V((x, .10, z)))
    return hit[0] + hit[1] * off


def head(s):
    from mathutils import noise
    on_face(0, 1.8)

    def skin(p):
        p = _face["undo"](p)
        x, z = abs(p.x), p.z
        g = lambda x0, z0, wx, wz: math.exp(-((x - x0) / wx) ** 2 - ((z - z0) / wz) ** 2)  # noqa: E731
        tone = 1.0 + .07 * noise.noise(V((p.x * 22, z * 22, p.y * 22)))
        red = dark = 0.0
        if p.y > .06:
            red = min(1, .8 * g(0, 1.745, .020, .014) + .55 * g(.055, 1.765, .022, .014))
            dark = min(1, .8 * g(.036, 1.794, .021, .012) + .35 * g(.056, 1.730, .017, .020))
        c = mix((tone, tone * .97, tone * .94), (1.02, .70, .62), red * .5)
        return mix(c, (.20, .14, .16), dark * .7)

    def lines(q):
        """Furrows on the forehead and at the corners of the eyes."""
        p = _face["undo"](q)
        x, z = abs(p.x), p.z
        ease = lambda a, b, t: min(1, max(0, (t - a) / (b - a)))  # noqa: E731
        if p.y < .03:
            return q
        deep = .0016 * math.sin((z + x * x * 1.6) * 2 * math.pi / .0135) * ease(1.832, 1.842, z) * (1 - ease(1.880, 1.895, z)) * (1 - ease(.045, .068, x))
        deep += .0013 * math.sin(math.atan2(z - 1.797, x - .050) * 9) * math.exp(-((x - .070) / .010) ** 2 - ((z - 1.797) / .014) ** 2)
        return q + V((p.x * 4, 1, 0)).normalized() * deep
    flesh.wear(s, lambda w, p: w.get("head", 0) + w.get("neck", 0) > .25, "Skin", skin, open_hands="l", shape=lines)
    # Eyes full of light behind heavy lids.
    flesh.wear(s, lambda w, p: True, "GlowStorm", WHITE, open_hands="l", eyes=True, puff=.0012)
    for sx in (-1, 1):
        # Wild eyebrows, hair by hair.
        for k in range(130):
            u = s.rng.random()
            x, z = .010 + .050 * u, 1.8165 + .011 * math.sin(math.pi * min(1, u * 1.25) * .62) + s.rng.uniform(-.0040, .0045)
            p = on_face(sx * x, z)
            out = V((sx * (.35 + .9 * u), .75 - .35 * u, .55 - .45 * u)).normalized()
            long = s.rng.uniform(.012, .024) * (1.25 - .3 * u)
            s.strand([p - out * .001, p + out * long * .55, p + out * long + V((sx * .006 * u, 0, -.007 * u - .002))], .0014, "head", shade(WHITE, s.rng.uniform(.55, 1.1)), "Hair", V((sx * u * .5, 1, .3)))
    # Cracks of light that spread over the face from below.
    for pts in (((.070, 1.700), (.060, 1.728), (.074, 1.746), (.060, 1.768), (.070, 1.786), (.060, 1.812)), ((.074, 1.746), (.088, 1.758), (.084, 1.778)), ((-.066, 1.700), (-.076, 1.724), (-.062, 1.742), (-.072, 1.762)), ((.030, 1.850), (.040, 1.872), (.028, 1.888))):
        s.tube([on_face(x, z, .002) for x, z in pts], [.0042] * (len(pts) - 1) + [.001], "head", mat="GlowStorm", seg=3)


def neck(s):
    W = lambda p: blend(p.z, [(1.57, "chest"), (1.63, "neck"), (1.71, "head")])  # noqa: E731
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
                p = on_face(a * .068, 1.690 + .070 * a * a - .014 * row, -.004 + .008 * row)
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
    for i in range(5):  # under the lip
        p = on_face((i - 2) * .007, 1.7045 - .001 * abs(i - 2), -.002)
        s.spike(p, p + V(((i - 2) * .004, .012, -.055)), .011, W, shade(WHITE, s.rng.uniform(.9, 1.1)), mat="Hair", seg=5, flat=.6, bend=(0, .010, 0))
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


# The robe is cut on the finished body: height, half width, half depth, forward offset. It hangs from the
# shoulders and only bends in a little at the sash, so he reads as an old man in heavy cloth, not as a figure
# in tight armor.
CUT = [(.30, .285, .245, .000), (.55, .262, .222, .002), (.80, .232, .192, .006), (1.00, .208, .170, .010), (1.14, .190, .154, .014), (1.22, .176, .142, .018), (1.31, .184, .150, .018),
    (1.45, .194, .154, .012), (1.57, .196, .144, .006), (1.65, .184, .122, .002), (1.71, .128, .098, .004), (1.77, .090, .082, .014)]
WAIST_AT = 1.215
ROBE = paint(.47, .48, .54, "cloth")  # washed-out grey, so the coat and the sash stand out from it
ARM = (V((.201, .004, 1.632)), V((.327, -.039, 1.378)), V((.414, .044, 1.137)))


def ease(a, b, t):
    t = min(1, max(0, (t - a) / (b - a)))
    return t * t * (3 - 2 * t)


def girth_at(z):
    z = min(CUT[-1][0], max(CUT[0][0], z))
    k = next(i for i in range(len(CUT) - 1) if z <= CUT[i + 1][0])
    a, b, c, d = CUT[max(0, k - 1)], CUT[k], CUT[k + 1], CUT[min(len(CUT) - 1, k + 2)]
    t, h = (z - b[0]) / (c[0] - b[0]), c[0] - b[0]
    out = []
    for i in (1, 2, 3):  # a smooth line through the measures
        m0, m1 = (c[i] - a[i]) / (c[0] - a[0]) * h, (d[i] - b[i]) / (d[0] - b[0]) * h
        out.append((2 * t ** 3 - 3 * t * t + 1) * b[i] + (t ** 3 - 2 * t * t + t) * m0 + (3 * t * t - 2 * t ** 3) * c[i] + (t ** 3 - t * t) * m1)
    return out


def drape(a, z, seed=0.0):
    """How far the cloth stands off: deep, uneven folds that open toward the hem, gathers above the sash, and
    slack that hangs from the shoulders."""
    t = math.radians(a)
    wander = t + .16 * math.sin(2 * t + seed) + .10 * math.sin(5 * t + seed * 2.3) + .05 * math.sin(z * 5 + seed)
    pipe = lambda n, p: (.5 + .5 * math.cos(wander * n + p)) ** 1.6 - .42  # noqa: E731
    low, near = ease(WAIST_AT, .35, z), math.exp(-((z - WAIST_AT) / .10) ** 2)
    below = (.012 + .058 * low) * pipe(9, seed) + .016 * low * pipe(17, seed * 1.7)
    above = .012 * near * pipe(19, seed * 1.7) + .022 * ease(1.24, 1.36, z) * (1 - ease(1.56, 1.68, z)) * ((.5 + .5 * math.sin(t * 5 + (z - 1.3) * 9 * math.copysign(1, math.sin(t)) + seed)) ** 2 - .35)
    k = ease(WAIST_AT - .02, WAIST_AT + .04, z)
    return below * (1 - k) + above * k


def on_robe(a, z, off=0.0, folded=1.0, seed=0.0):
    """A point on the robe: `a` degrees around (0 is the front, 90 his right), `off` metres above it."""
    rx, ry, y = girth_at(z)
    t = math.radians(a)
    c, q, p = math.sin(t), math.cos(t), 2 / 2.2
    off += folded * drape(a, z, seed)
    return V((math.copysign(abs(c) ** p, c) * (rx + off), y + math.copysign(abs(q) ** p, q) * (ry + off), z))


def robe_bones(p):
    """The trunk above the sash. Below it the cloth swings with the legs and the robe bones."""
    if p.z > 1.13:
        w = blend(p.z, [(1.10, "hips"), (1.24, "spine"), (1.32, "spine"), (1.45, "chest"), (9, "chest")])
        k = .45 * ease(.13, .21, abs(p.x)) * ease(1.50, 1.62, p.z)
        return {**{b: v * (1 - k) for b, v in w.items()}, "upper_r" if p.x > 0 else "upper_l": k} if k else w
    k, f = min(1, (1.13 - p.z) / .30), min(1, abs(p.x) / .17) * .80
    n, low = "r" if p.x > 0 else "l", ease(.76, .44, p.z) * .8
    return {"hips": 1 - k, "thigh_" + n: k * f * (1 - low), "shin_" + n: k * f * low, "robe_f" if p.y > .01 else "robe_b": k * (1 - f)}


def torn(a, seed, deep):
    """How much of the hem is gone at an angle: long burnt rags, never the same twice."""
    t = math.radians(a)
    return deep * (.45 * (.5 + .5 * math.sin(3 * t + seed)) + .35 * abs(math.sin(5.5 * t + seed * 2)) + .20 * abs(math.sin(13 * t + seed * 3)))


def arm_at(t):
    a, b = (ARM[0], ARM[1]) if t <= 1 else (ARM[1], ARM[2])
    return a + (b - a) * (t if t <= 1 else t - 1)


def wide_sleeve(u, v, off=0.0):
    """A sleeve that hangs: close at the shoulder, wide and heavy at the hand. For the right arm."""
    t = -.10 + 1.90 * v
    d = (ARM[1] - ARM[0]).lerp(ARM[2] - ARM[1], ease(.75, 1.25, t)).normalized()
    front = (Y - d * d.y).normalized()
    out = d.cross(front)
    if out.x < 0:
        out = -out
    a = 2 * math.pi * u
    r = .070 + .004 * ease(.4, .9, t) + .072 * ease(1.0, 1.8, t)
    r += .016 * ease(.7, 1.7, t) * math.cos(a * 6 + 1.5 * math.sin(a * 2)) + .006 * math.sin(t * 16 + 3 * math.cos(a)) * (1 - ease(1.2, 1.6, t))
    low = max(0, -(math.cos(a) * out.z + math.sin(a) * front.z))  # the under side sags
    drop = ease(.9, 1.8, t) * low * .110
    end = d * (ease(1.5, 1.8, t) * (.035 * math.sin(a * 5 + 1) + .02 * math.sin(a * 11)))
    return arm_at(t) + out * (math.cos(a) * (r + off)) + front * (math.sin(a) * (r + off) * 1.08) - Z * drop + end


def sleeve_bones(n):
    d = (ARM[2] - ARM[0]).normalized()

    def w(p):
        q = V((abs(p.x), p.y, p.z))
        k, top = ease(-.07, .07, (q - ARM[1]).dot(d)), .4 * (1 - ease(.0, .09, (q - ARM[0]).dot(d)))
        return {"chest": top, "upper_" + n: (1 - k) * (1 - top), "fore_" + n: k * (1 - top)}
    return w


def class_outfit():
    """Heavy torn storm robes: a long robe tied with a sash, an open coat over it that falls from the shoulders
    to the shins, wide sleeves, scaled leather on the shoulders, a fur collar and charms. The hems are burnt away."""
    s = part("outfit_stormcaller")
    trousers(s)
    boots(s)
    hands(s, climb=False)
    with s.final():
        robes(s)
        sash(s)
        sleeves(s)
        fur_collar(s)
    shoulders(s)


def robes(s):
    def under(u, v):
        a = 360 * u + 180
        low = .36 + torn(a, 1.0, .20)
        return on_robe(a, 1.76 + (low - 1.76) * v, 0, seed=.6)
    s.sheet(under, 42, 16, .008, robe_bones, color=lambda u, v: shade(ROBE, 1.0 - .55 * ease(.75, 1.0, v)))

    def edge(z):
        """Where the open coat ends, in degrees from the front."""
        return 13 + 13 * ease(1.72, 1.45, z) + 5 * ease(1.45, 1.2, z) + 13 * ease(1.2, .4, z)

    def coat(u, v, more=0.0):
        a0 = 360 * u
        low = .27 + .08 * math.cos(math.radians(a0)) + torn(a0, 2.2, .22)
        z = 1.735 + (low - 1.735) * v
        e = edge(z)
        a = e + (360 - 2 * e) * u
        free = .024 + .018 * ease(1.2, .5, z)
        curl = .012 * math.exp(-(min(u, 1 - u) / .03) ** 2)  # the edges turn outward a little
        return on_robe(a, z, free + curl + more, seed=.6)
    s.sheet(coat, 46, 18, .010, robe_bones, mat="Main", color=lambda u, v: shade(WHITE, 1.05 - .40 * ease(.80, 1.0, v)), under=shade(WHITE, .45))
    for flip in (False, True):  # a border with silver runes down both open edges
        q = (lambda u, v, more: coat(1 - u, v, more)) if flip else coat
        border = lambda u, v, q=q: q(.001 + .040 * u, .10 + .84 * v, .007)  # noqa: E731
        s.sheet(border, 2, 18, .005, robe_bones, mat="Trim", color=shade(WHITE, 1.1))
        for u in (0, 1):
            s.tube([border(u, k / 40) + (border(u, k / 40) - V((0, 0, border(u, k / 40).z))).normalized() * .004 for k in range(41)], .0030, robe_bones, mat="Metal", color=SILVER, seg=4)
        for k in range(9):
            v = .22 + .083 * k
            c = border(.5, v)
            o = (border(1, v) - border(0, v)).cross(border(.5, v + .02) - border(.5, v - .02)).normalized()
            o = o if o.dot(V((c.x, c.y, 0))) > 0 else -o
            rune(s, c + o * .008, (border(1, v) - border(0, v)).normalized(), (border(.5, v - .02) - border(.5, v + .02)).normalized(), .013, robe_bones, "Metal", RUNES[(k + flip) % 4], r=.0018)


def sash(s):
    # Cloth wound three times around the waist, and a narrow leather belt on it. The coat hides the rest.
    for k, (z, r) in enumerate(((1.180, .020), (1.212, .024), (1.243, .019))):
        ring = [on_robe(-56 + 2.8 * i, z + .006 * math.sin(math.pi * i / 20 * (1 + k) + k), .006, .35, .6) for i in range(41)]
        s.tube(ring, r, robe_bones, color=shade(WHITE, (.8, 1.0, .85)[k]), mat="Trim", seg=8, caps=False)
    ring = lambda z, off: [on_robe(-42 + 84 * i / 12, z, off, .2, .6) for i in range(13)]  # noqa: E731
    s.sheet(lambda u, v: on_robe(-42 + 84 * u, 1.232 - .042 * v, .030, .2, .6), 8, 2, .008, "spine", color=DARK_LEATHER)
    for z in (1.232, 1.190):
        s.tube(ring(z, .035), .0032, "spine", color=SILVER, mat="Metal", seg=4, caps=False)
    y = on_robe(0, 1.211, .034, .2, .6).y
    s.ball((0, y, 1.211), .040, "spine", SILVER, mat="Metal", seg=12, rows=6, squash=(1, .40, 1))
    s.tube([V((.0035 * k * math.cos(k * .8), y + .017 - .0009 * k, 1.211 + .0035 * k * math.sin(k * .8))) for k in range(10)], .0036, "spine", color=shade(SILVER, .6), mat="Metal", seg=4)
    s.ball((0, y + .014, 1.211), .012, "spine", WHITE, mat="GlowStorm", seg=7, rows=5)

    # The long end of the sash, with the bolt that ties him to the storm. It lies on the folds of the robe.
    def panel(u, v):
        z = 1.180 - .60 * v - .07 * (1 - abs(u - .5) * 2) * v ** 3
        x = (u - .5) * (.110 + .040 * v)
        rx, ry, fwd = girth_at(z)
        return V((x + .010 * math.sin(v * 5) * v, fwd + ry + .030 + .026 * ease(0, .5, v) + .006 * math.sin(u * 9 + v * 4) * v - 1.6 * x * x, z))
    s.sheet(panel, 5, 12, .008, robe_bones, mat="Trim", color=shade(WHITE, .95))
    for sg in (0, 1):
        s.tube([panel(sg, v / 12) + Y * .005 for v in range(13)], .0045, robe_bones, mat="Metal", color=SILVER, seg=4)
    s.tube([panel(u, v) + Y * .008 for u, v in ((.5, .16), (.68, .30), (.38, .38), (.64, .55), (.42, .61), (.55, .84))], [.0015, .0060, .0060, .0060, .0060, .0015], robe_bones, mat="GlowStorm", seg=4)
    for k in range(5):
        for sg in (.15, .85):
            rune(s, panel(sg, .10 + .17 * k) + Y * .011, X, Z, .013, robe_bones, "Metal", RUNES[(k + int(sg * 2)) % 4], r=.0018)
    for i in range(3):  # bones on cords
        a = 24 + 5 * i
        p, q = on_robe(a, 1.185, .030, .3, .6), on_robe(a, 1.10 - .02 * (i % 2), .030, 1, .6)
        s.tube([p, q], .0028, robe_bones, color=ROPE, seg=3)
        s.spike(q, q - Z * (.085 + .012 * i) + Y * .006, .009, robe_bones, shade(BONE, .8 + .1 * i), seg=4, flat=.9)


def sleeves(s):
    for n, f, sx in SIDES:
        w = sleeve_bones(n)
        s.sheet(lambda u, v, f=f: f(wide_sleeve(u, v)), 15, 11, .008, w, mat="Main", color=lambda u, v: shade(WHITE, 1.0 - .35 * ease(.8, 1.0, v)), under=shade(WHITE, .4))
        for v in (.90, .925):
            s.tube([f(wide_sleeve(k / 40, v, .004)) for k in range(41)], .0030, w, mat="Metal", color=SILVER, seg=4, caps=False)
        strips(s, [(f(wide_sleeve(k / 11, 1.0)), .11) for k in range(11)], "fore_" + n, w=.018)
        for i in range(2):  # his lightning climbs over the sleeve toward the shoulder
            turns, start = (1.1, -.9)[i], i / 2 + .1
            pts = []
            for k in range(19):
                v = 1.0 - (.42, .62)[i] * k / 18
                pts.append(f(wide_sleeve((start + turns * k / 18 + (.022 if k % 2 else -.022)) % 1, v, .017 + s.rng.uniform(0, .008))))
            s.tube(pts, [.0020] + [.0042] * 17 + [.001], w, mat="GlowStorm", seg=3)


def fur_collar(s):
    for row, (z, off, ln, cnt) in enumerate(((1.640, .034, .120, 46), (1.685, .036, .100, 42), (1.725, .030, .080, 36))):
        for i in range(cnt):
            a = 360 * (i + .5 * (row % 2)) / cnt
            p = on_robe(a, z, off, 0)
            o = V((p.x, p.y, 0)).normalized()
            s.spike(p - o * .02 + Z * .02, p + o * (.034 - .004 * row) + Z * (-ln * s.rng.uniform(.75, 1.2)), .029, "chest", mix(FUR, FUR_LIGHT, s.rng.random() * .6 + .2 * row), seg=4, flat=.6, bend=o * .022 + Z * .02)


def shoulders(s):
    """Lapped leather with silver edges, and horns."""
    for n, f, sx in SIDES:
        for i in range(3):
            c = SH + V((.012 + .036 * i, 0, .092 - .042 * i))
            lap = lambda u, v, c=c, f=f, i=i: f(c + V((-.03 + .125 * v - .045 * abs(2 * u - 1) ** 2, (u - .5) * (.290 - .022 * i), .042 * math.cos((u - .5) * math.pi) - .080 * v ** 1.5 + .020 * v ** 4)))  # noqa: E731
            s.sheet(lap, 8, 3, .012, "pauldron_" + n, color=shade(paint(.22, .27, .38, "leather"), 1.15 - .10 * i))
            s.tube([lap(k / 8, 1) for k in range(9)], .0075, "pauldron_" + n, color=SILVER, mat="Metal", seg=4)
        s.ball(f(SH + V((.045, .085, .100))), .019, "pauldron_" + n, WHITE, mat="GlowStorm", seg=6, rows=4, squash=(1, .7, 1))
        s.spike(f(SH + V((.075, .0, .080))), f(SH + V((.170, -.02, .225))), .027, "pauldron_" + n, BONE, seg=5, flat=.9, bend=f(V((.030, 0, -.010))))
        s.spike(f(SH + V((.055, -.080, .085))), f(SH + V((.130, -.13, .190))), .021, "pauldron_" + n, shade(BONE, .9), seg=5, flat=.9, bend=f(V((.024, 0, -.008))))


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
            n = 17
            pts = [c + (u * math.cos(t0 + 4.6 * i / n) + w * math.sin(t0 + 4.6 * i / n)) * size * rng.uniform(.72, 1.18) for i in range(n + 1)]
            s.tube(pts, [.001] + [.0026] * (n - 1) + [.001], bones_, mat=mat, seg=3)
        for k in range(rings + 1 + frame % 2):  # and branches that reach out
            d = V((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-.4, 1.2))).normalized()
            pts = arc(s, rng, c + d * size * .4, c + d * size * rng.uniform(1.9, 2.7), size * .20, .0030, bones_, mat, 9)
            for p in (pts[3], pts[6]):
                arc(s, rng, p, p + (d + V((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))).normalized() * size * .9, size * .16, .0017, bones_, mat, 6)


def held_lightning():
    """Lightning that jumps in the empty hand and around the feet, whatever weapon he carries."""
    s = part("body_legs")
    c = left(PALM) + left(D2) * .055 + V((.0, .055, .045))
    s.ball(c, .016, "hand_l", WHITE, mat="FocusStorm", seg=7, rows=5)
    lightning(s, c, .100, "hand_l", 11)
    for n, f, sx in SIDES:
        lightning(s, V(f((.155, .06, .05))), .062, "foot_" + n, 21 + sx, 1)


def place():
    """Move everything made in human head measures onto this head, which is longer and further forward."""
    for name, s in parts.items():
        if name in ("body_head", "head_stormcaller", "head_circlet", "head_jarl_helm", "head_unwritten_crown") or name.split("_")[0] in ("mark", "hair", "hang", "beard"):
            s.each(lambda p: HEAD_AT + V((p.x * .98, p.y, 1.80 + (p.z - 1.80) * 1.05)))


def build(h):
    s = part("body_head")
    head(s)
    hair(h)
    beards()
    class_head()
    place()
    neck(s)
    class_outfit()
    held_lightning()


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


def clips(m, seq, twist):
    """Motions only this class has."""
    # The bolt leaves the bare hand while the staff swings back.
    m.clip("staff_hurl", .58, seq("staff", [(0, {}), (.10, {**twist(34, 8), "reach_l": (-.50, -.16, 1.62), "point_l": (-.35, -.55, .75), "reach_r": (.36, .32, 1.26), "point": (.10, .30, .95)}),
        (.22, {**twist(-30, -12, .05, .06), "reach_l": (-.12, .62, 1.44), "point_l": (.05, .99, .10), "reach_r": (.50, -.02, 1.22), "point": (.50, -.35, .79)}), (.52, {**twist(-27, -10, .04, .05), "reach_l": (-.10, .60, 1.42), "point_l": (.05, .98, .18), "reach_r": (.50, -.02, 1.22), "point": (.46, -.32, .82)}), (1, {})]), step=1)
    m.clip("staff_overload", 1.6, lambda t: {}, step=4)
