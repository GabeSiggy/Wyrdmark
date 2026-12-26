"""The Barrow Knight: a grave-cursed lancer. A death knight's runes, skulls and cold eyes under a
dragon helm, with winged shoulders, scale mail, claws and a runed glaive.

heroes.py uses this. The body is the shared human one; only the class's own gear is here.

What each design is meant to feel like, and what to keep: art/design-notes/classes.md
"""
import math

import flesh
from figure import *  # noqa: F403
from kit import mix, paint, shade

# Blackened plates with worn bright edges.
DARK, MID, LIGHT, EDGE = (shade(WHITE, k) for k in (.34, .52, .70, 1.0))
OLD_BONE = paint(.80, .77, .68, "bone")
MANE = paint(.17, .18, .22, "hairy")
MANE_LIGHT = paint(.40, .43, .50, "hairy")
GRIM = (.42, .46, .50)
CAPE = (.66, .86, .82)  # old green-grey cloth, so that it parts from the black steel


TALL = 2.02


def materials():
    return {}


def bones(b):
    return b


def skull(s, c, out, up, r, bones_):
    """A small horned skull with cold light deep in its eyes."""
    c, out, up = V(c), V(out).normalized(), V(up).normalized()
    up = (up - out * up.dot(out)).normalized()
    side = up.cross(out).normalized()

    def bump(d, x, y, z, w):
        q = V((x, y, z)).normalized()
        return math.exp(-((d - q).length / w) ** 2)
    nu, nv = 26, 20
    rows = []
    for j in range(nv + 1):
        b = -math.pi / 2 + math.pi * j / nv
        row = []
        for i in range(nu):
            a = 2 * math.pi * i / nu
            d = V((math.cos(b) * math.sin(a), math.cos(b) * math.cos(a), math.sin(b)))  # side, out, up
            m = V((abs(d.x), d.y, d.z))
            k = 1.0 + .16 * max(0, -d.y) + .10 * max(0, d.z)
            k -= .20 * max(0, -d.z) * (1 - max(0, d.y))                    # narrow under the brain
            k += .62 * bump(m, 0, .72, -.70, .42)                          # the long jaw
            k -= .10 * bump(m, .62, .35, -.50, .30)                        # hollow cheeks
            k += .15 * bump(m, .62, .72, -.18, .20)                        # cheekbones
            k += .13 * bump(m, .34, .90, .36, .24)                         # brows
            k -= .46 * bump(m, .36, .92, .05, .185)                        # eyes
            k -= .24 * bump(m, .05, .92, -.32, .10)                        # nose
            tooth = max(0, 1 - abs(d.z + .72) / .10) * max(0, d.y - .25)
            k -= .16 * tooth * (abs(math.sin(a * 13)) < .38)
            p = c + (side * (d.x * .80) + out * (d.y * .92) + up * d.z) * (r * k)
            row.append(s.point(p, bones_))
        rows.append(row)
    for j in range(nv):
        for i in range(nu):
            q = (i + 1) % nu
            b, a = -math.pi / 2 + math.pi * (j + .5) / nv, 2 * math.pi * (i + .5) / nu
            m = V((abs(math.cos(b) * math.sin(a)), math.cos(b) * math.cos(a), math.sin(b)))
            dark = max(bump(m, .36, .92, .05, .17), bump(m, .05, .92, -.32, .09))
            s.face([rows[j][i], rows[j][q], rows[j + 1][q], rows[j + 1][i]], shade(OLD_BONE, 1.0 - .92 * min(1, dark * 1.3)), "Detail")
    for sg in (-1, 1):
        s.ball(c + out * r * .56 + side * sg * r * .26 + up * r * .06, r * .085, bones_, WHITE, mat="GlowGrave", seg=5, rows=3)
        s.tube([c + side * sg * r * .66 + up * r * .5, c + side * sg * r * 1.25 + up * r * .72, c + side * sg * r * 1.62 + up * r * 1.15, c + side * sg * r * 1.60 + up * r * 1.85], [r * .25, r * .20, r * .13, r * .01], bones_, color=shade(OLD_BONE, .62), seg=6)


def blade_fin(s, a, b, c, w, bones_, color=MID, thick=.016):
    """A curved plate that ends in a point, with a bright edge: wings, crests and spurs."""
    a, b, c, w = V(a), V(b), V(c), V(w)

    def at(u, v):
        p = a.lerp(b, v).lerp(b.lerp(c, v), v)
        return p + w * ((u - .5) * (1 - v) ** .8)
    s.sheet(at, 3, 6, thick, bones_, mat="Plate", color=lambda u, v: EDGE if u > .6 else color)


def helm(s):
    # The dark inside, so that the eyes burn out of a shadow.
    s.loft([{"at": (0, y, z), "rx": a, "ry": b, "side": X, "front": Y, "bones": "head"} for z, a, b, y in ((1.66, .070, .074, .035), (1.74, .096, .112, .034), (1.84, .102, .118, .026), (1.90, .080, .095, .018))], seg=12, color=(.02, .02, .03))
    # The skull of the helm, drawn out to the back like a dragon's.
    rows = ((.128, 1.858, .070, .040), (.085, 1.862, .106, .080), (.02, 1.858, .124, .112), (-.06, 1.848, .122, .116), (-.13, 1.836, .096, .092), (-.195, 1.834, .056, .056), (-.250, 1.846, .010, .012))
    s.loft([{"at": (0, y, z), "rx": a, "ry": b, "side": X, "front": Z, "bones": "head"} for y, z, a, b in rows], seg=14, mat="Plate", power=2.2)

    # The snout: a visor that comes to a beak over the face.
    def snout(u, v):
        x = 2 * u - 1
        k = 1 - abs(x)
        return V((x * (.134 - .040 * v), .040 + (.120 + .060 * v) * k ** .60 + .060 * v ** 1.5 * k ** 2, 1.905 - .080 * v + .020 * k * (1 - v) - .038 * v ** 2 * k + .026 * v * abs(x)))
    s.sheet(snout, 14, 5, .014, "head", mat="Plate", color=lambda u, v: EDGE if v > .8 else (MID if abs(u - .5) > .10 else LIGHT))
    s.tube([V((0, y, z)) for y, z in ((.292, 1.792), (.262, 1.838), (.215, 1.890), (.150, 1.935), (.060, 1.975), (-.060, 1.975), (-.170, 1.920))], [.004, .013, .016, .017, .017, .015, .005], "head", mat="Plate", color=EDGE, seg=5)
    for sx in (-1, 1):
        # Eyes, and the cold fire that trails from them.
        s.tube([(sx * .020, .166, 1.774), (sx * .044, .162, 1.784), (sx * .070, .144, 1.798), (sx * .094, .110, 1.814)], [.003, .0150, .0140, .002], "head", mat="GlowGrave", seg=6)
        s.tube([(sx * .100, .098, 1.806), (sx * .140, .040, 1.826), (sx * .158, -.030, 1.822), (sx * .172, -.105, 1.856)], [.001, .0085, .0060, .001], "head", mat="GlowGrave", seg=4)
        # Cheek plates that close like jaws, with teeth.
        s.sheet(lambda u, v, sx=sx: V((sx * (.126 - .012 * v - .112 * u ** 2.2), .020 + .165 * u ** .85 + .030 * u * v, 1.795 - .150 * v + .035 * (1 - v) * (u - .6) - .030 * u * v)), 8, 4, .013, "head", mat="Plate", color=lambda u, v: DARK if v < .3 else MID)
        for k in range(4):
            u = .45 + .16 * k
            p = V((sx * (.126 - .112 * u ** 2.2), .024 + .165 * u ** .85, 1.782 + .035 * (u - .6)))
            s.spike(p - Z * .008, p + Z * .020 + Y * .004, .0085, "head", OLD_BONE, seg=4, flat=.8)
        # Long horns laid back along the skull, ringed near the root, and a lower pair.
        h = [V((sx * .098, .020, 1.905)), V((sx * .150, -.035, 1.965)), V((sx * .176, -.130, 1.985)), V((sx * .166, -.240, 1.975)), V((sx * .136, -.345, 1.985)), V((sx * .104, -.435, 2.030))]
        s.tube(h, [.034, .031, .027, .021, .013, .002], "head", color=shade(OLD_BONE, .42), seg=7)
        for k in (.25, .55, .85, 1.2, 1.6):
            i = int(k)
            p, d = h[i].lerp(h[i + 1], k - i), (h[i + 1] - h[i]).normalized()
            r = .038 - .006 * k
            up = d.cross(X).normalized()
            s.loft([{"at": p + d * e, "rx": q, "ry": q, "side": up.cross(d), "front": up, "bones": "head"} for e, q in ((-.008, r * .8), (0, r), (.008, r * .8))], seg=7, color=shade(OLD_BONE, .60))
        s.tube([(sx * .116, .010, 1.780), (sx * .165, -.050, 1.775), (sx * .185, -.130, 1.800), (sx * .178, -.195, 1.850)], [.022, .019, .012, .002], "head", color=shade(OLD_BONE, .42), seg=6)
        blade_fin(s, (sx * .118, .015, 1.850), (sx * .185, -.080, 1.880), (sx * .180, -.215, 1.955), (0, .045, .075), "head")
    for i in range(5):  # the crest
        y, z = .075 - .062 * i, 1.965 - .010 * i ** 1.4
        blade_fin(s, (0, y, z - .02), (0, y - .060, z + .050 - .004 * i), (0, y - .175, z + .052 - .008 * i), (0, .070, .012), "head", DARK)


def gorget(s):
    W = lambda p: blend(p.z, [(1.57, "chest"), (1.66, "neck")])  # noqa: E731
    wrap(s, [(1.545, .046), (1.60, .056), (1.655, .064), (1.660, .054)], W, mat="Plate", color=MID, caps=(False, False))
    # A mantle of dark wolf fur: a hide underneath and a great many locks on it.
    wrap(s, [(1.50, .050), (1.56, .066), (1.615, .058)], "chest", color=shade(MANE, .6), caps=(False, False))
    for i in range(1300):
        a = s.rng.uniform(26, 334)
        low = s.rng.random()
        clump = math.sin(a * .37) * .5 + math.sin(a * .91 + low * 5) * .5
        p = on_body(a, 1.625 - .115 * low, .054 + .020 * math.sin(math.pi * low))
        o = V((p.x, p.y, 0)).normalized()
        t = V((-o.y, o.x, 0)) * (clump * .022 + s.rng.gauss(0, .010))
        long = s.rng.uniform(.060, .115) * (1 + .25 * clump)
        tip = p + o * (.040 + .016 * s.rng.random()) - Z * long + t
        s.spike(p, tip, s.rng.uniform(.0032, .0062), "chest", mix(shade(MANE, .7), MANE_LIGHT, s.rng.random() ** 1.6 * (.4 + .6 * (1 - low))), seg=3, flat=.6, bend=o * .022 + Z * .014)


def chest(s):
    wrap(s, [(.94, .010), (1.12, .012), (1.34, .012), (1.52, .014), (1.60, .012)], mat="Main")
    # Dragon scales from the hips to the ribs.
    for row in range(6):
        z = 1.225 - .038 * row
        n = 13
        for i in range(n):
            a = 360 * (i + .5 * (row % 2)) / n
            p = on_body(a, z, .018 + .003 * row)
            o = V((p.x, p.y, 0)).normalized()
            s.leaf(p + Z * .018, p - Z * .046 + o * .012, .034, o, torso_w, shade(LIGHT, .55 + .12 * ((i * 7 + row) % 3)), mat="Plate", curl=.004)

    def breast(sign):
        def at(u, v):
            x = abs(u - .5) * 2
            a = (u - .5) * 178 + (0 if sign > 0 else 180)
            z = 1.205 + .325 * v - .085 * max(0, 1 - x * 1.5) * (1 - v) ** 2 * (1 if sign > 0 else .3)
            neck = (.080 if sign > 0 else .03) * max(0, 1 - x * 2.1) * v ** 6
            hole = .10 * max(0, x - .62) / .38 * v ** 3
            keel = (.046 if sign > 0 else .012) * max(0, 1 - x * 3.2) * math.sin(math.pi * min(1, v * 1.05 + .08))
            swell = (.030 if sign > 0 else .012) * math.sin(math.pi * min(1, v * 1.05)) * (1 - x ** 3)
            return on_body(a, z - neck - hole, .028 + keel + swell)
        return at
    for sg in (1, -1):
        s.sheet(breast(sg), 14, 6, .013, torso_w, mat="Plate", color=lambda u, v: EDGE if v > .93 or v < .06 else (MID if abs(u - .5) > .16 else LIGHT))
    b = breast(1)
    for sx in (-1, 1):  # plates like ribs, closing on the keel
        for i in range(4):
            v0 = .16 + .155 * i
            s.tube([b(.5 + sx * u, v0 + k) + b(.5 + sx * u, v0 + k).normalized() * 0 + V((0, .010, 0)) for u, k in ((.045, -.05), (.12, .02), (.20, .055), (.29, .06))], [.007, .0125, .0110, .003], torso_w, mat="Plate", color=EDGE, seg=5, flat=.8)
    p = b(.5, .66) + V((0, .010, 0))
    rune(s, p, X, V((0, -.12, 1)).normalized(), .070, "chest", "GlowGrave", RUNES[2], r=.0066)
    for sx in (-1, 1):
        s.tube([b(.5 + sx * u, v) + V((0, .012, 0)) for u, v in ((.05, .60), (.10, .70), (.16, .72), (.22, .82))], [.002, .0055, .0055, .001], "chest", mat="GlowGrave", seg=4)


def hips(s):
    belt(s, 1.005, DARK_LEATHER, None, h=.030, off=.046)
    skull(s, (0, .200, 1.010), Y, Z, .044, "hips")
    fw = lambda p: blend(-p.z, [(-.98, "hips"), (-.86, "robe_f"), (9, "robe_f")])  # noqa: E731
    s.sheet(lambda u, v: V(((u - .5) * (.20 + .06 * v) * (1 - .5 * v ** 5), .196 + .070 * v + .010 * math.sin(u * 9), .975 - .60 * v - .09 * (1 - abs(u - .5) * 2) * v ** 4 + .035 * math.sin(u * 19) * v ** 8)), 7, 7, .010, fw, mat="Main")
    for sx in (-1, 1):
        s.tube([V((sx * (.100 + .028 * v) * (1 - .5 * v ** 5), .200 + .070 * v, .975 - .60 * v)) for v in (k / 6 for k in range(7))], .0055, fw, mat="Metal", color=GRIM, seg=4)
    rune(s, (0, .243, .76), X, V((0, -.12, 1)).normalized(), .066, "robe_f", "GlowGrave", RUNES[1], r=.0058)
    for n, f, sx in SIDES:
        th = "thigh_" + n
        for i in range(3):  # hip plates like folded wing blades
            a = math.radians(38 + 42 * i)
            d = V((math.sin(a), math.cos(a), 0))
            p = V((d.x * .205, d.y * .185, .985))
            t = Z.cross(d)
            blade_fin(s, f(p), f(p + d * .085 - Z * .15), f(p + d * .055 - Z * (.36 - .03 * i)), f(t * .150), {"hips": .5, th: .5}, LIGHT if i % 2 else MID)


def greave(v):
    """How wide a shin plate is on the way down: snug below the knee, full at the calf, slim at the ankle."""
    return .082 + .016 * math.sin(math.pi * min(1, v * 1.7)) - .026 * v ** 1.5


def limbs(s):
    sleeve(s, [(-.12, .070), (.1, .078), (.5, .072), (.9, .060), (1.1, .060), (1.5, .060), (1.9, .044)], color=GREY)
    trousers(s, mat="Main", color=shade(GREY, .8), slim=.84)
    for n, f, sx in SIDES:
        th, sn, ft = "thigh_" + n, "shin_" + n, "foot_" + n
        s.sheet(lambda u, v: f(V((.120 + .012 * v, .028, 0)) + V((math.sin(math.radians(-100 + 200 * u)) * (.106 - .014 * v), math.cos(math.radians(-100 + 200 * u)) * (.120 - .014 * v), .80 - .20 * v - .03 * (1 - abs(2 * u - 1)) * v))), 9, 3, .010, th, mat="Plate", color=lambda u, v: MID if v < .8 else EDGE)
        k0 = f(V((.135, .052, .535)))
        s.ball(k0 + V((0, .036, 0)), .070, {th: .5, sn: .5}, LIGHT, mat="Plate", seg=10, rows=6, squash=(1.0, .85, 1.0))
        blade_fin(s, k0 + V((0, .085, -.03)), k0 + V((0, .150, .06)), k0 + V((0, .145, .185)), (.095, 0, 0), {th: .4, sn: .6}, LIGHT)
        s.sheet(lambda u, v: f(V((.140 + .015 * v, .012 - .030 * v, 0)) + V((math.sin(math.radians(-165 + 330 * u)) * greave(v), math.cos(math.radians(-165 + 330 * u)) * (greave(v) * 1.12) + .030 * max(0, 1 - abs(u - .5) * 6), .475 - .335 * v))), 10, 3, .010, sn, mat="Plate", color=lambda u, v: EDGE if abs(u - .5) < .05 else MID)
        for i in range(2):  # spurs on the calf
            p = f(V((.150, -.085, .40 - .11 * i)))
            blade_fin(s, p, p + V((sx * .02, -.075, .03)), p + V((sx * .03, -.120, .125 - .02 * i)), (0, .01, .075), sn, DARK)
        s.loft([{"at": f(V((.155, y, z))), "rx": a, "ry": b, "side": X, "front": Z, "bones": ft} for y, z, a, b in
            ((-.108, .066, .046, .048), (-.085, .072, .064, .070), (-.02, .082, .069, .080), (.05, .072, .070, .066), (.12, .054, .066, .048), (.17, .044, .048, .034))], seg=10, color=MID, mat="Plate", power=2.6)
        for y, z in ((.03, .150), (.075, .130), (.12, .107)):
            s.loft([{"at": f(V((.155, y + d, z - .055 + e))), "rx": .077, "ry": .058 + e, "side": X, "front": V((0, .35, .94)), "bones": ft} for d, e in ((-.016, .004), (.016, 0))], seg=9, color=LIGHT, mat="Plate")
        for k in (-1, 0, 1):  # claws on the toes
            s.tube([f(V((.155 + .034 * k, .150, .050))), f(V((.155 + .042 * k, .215, .052))), f(V((.155 + .046 * k, .262, .008)))], [.022, .017, .002], ft, mat="Plate", color=EDGE, seg=5)
        # Arms.
        s.loft([{"at": f(along(t)), "rx": r, "ry": r * 1.06, "up": Y, "bones": "upper_" + n} for t, r in ((.40, .078), (.42, .087), (.80, .076), (.82, .068))], seg=10, mat="Plate", color=MID)
        s.ball(f(EL + V((.012, -.022, 0))), .064, {"upper_" + n: .5, "fore_" + n: .5}, LIGHT, mat="Plate", seg=9, rows=6)
        s.loft([{"at": f(along(t)), "rx": r, "ry": r * 1.05, "up": Y, "bones": "fore_" + n, "color": c} for t, r, c in ((1.20, .078, MID), (1.23, .090, EDGE), (1.30, .080, MID), (1.72, .062, MID), (1.90, .076, EDGE), (1.98, .082, LIGHT), (1.985, .055, LIGHT))], seg=11, mat="Plate")
        o = f(V((.8, -.45, .25))).normalized()
        for i in range(3):  # fins along the forearm
            p = f(along(1.30 + .20 * i)) + o * .062
            blade_fin(s, p, p + o * .070 + Z * .050, p + o * (.085 - .015 * i) + Z * .165, f(D2) * .090, "fore_" + n, DARK if i % 2 else MID)
    hands(s, "Leather", (.16, .13, .12), puff=.002)
    flesh.finger_plates(s, (MID, EDGE))


def shoulders(s):
    for n, f, sx in SIDES:
        b = "pauldron_" + n
        for i, (r, h) in enumerate(((.142, .045), (.130, -.028), (.116, -.090))):
            ax = V((.60 + .14 * i, 0, .80 - .16 * i)).normalized()
            c = SH + V((.028 + .022 * i, 0, h))
            side = Y.cross(ax).normalized()
            s.loft([{"at": f(c + ax * d), "rx": q * r, "ry": q * r * 1.08, "side": f(side), "front": Y, "bones": b, "color": k} for d, q, k in
                ((-.050, 1.05, EDGE), (-.036, 1.05, EDGE), (-.024, .98, MID), (.018, .88, LIGHT), (.052, .62, LIGHT), (.070, .28, LIGHT))], seg=13, mat="Plate", caps=(False, True))
        # Wing blades, longest at the back.
        for i in range(4):
            k = i / 3
            p = SH + V((.060 + .020 * k, .080 - .175 * k, .105 - .010 * k))
            blade_fin(s, f(p), f(p + V((.130 + .03 * k, -.030 - .05 * k, .075))), f(p + V((.170 + .050 * k, -.075 - .150 * k, .235 + .085 * k))), f(V((-.030, .100, 0))), b, LIGHT if i % 2 else DARK, .018)
        skull(s, f(SH + V((.075, .125, .035))), f(V((.45, 1, -.10))), Z, .052, b)


def wings(s):
    """A cape cut like a folded pair of dragon wings, with bones in it."""
    def w(p):
        return blend(-p.z, [(-1.50, "chest"), (-1.40, "cape_1"), (-1.20, "cape_1"), (-1.06, "cape_2"), (-.92, "cape_2"), (-.76, "cape_3"), (-.62, "cape_3"), (-.45, "cape_4"), (9, "cape_4")])
    for sx in (-1, 1):
        def at(u, v, sx=sx):
            # u runs from the spine outwards. Between the bones the hem is cut away in arcs.
            hem = .36 + .20 * u ** 2 + .17 * abs(math.sin(math.pi * u * 3)) ** .8 - .08 * math.sin(math.pi * u)
            z = 1.545 + (hem - 1.545) * v
            x = .012 + u * (.195 + .19 * min(1, v * 1.2) ** .8)
            y = -.155 - .035 * min(1, v * 4) - .15 * v + .085 * u ** 2.2 + .020 * math.cos(u * math.pi * 6) * min(1, v * 2)
            return V((sx * x, y, z))
        s.sheet(at, 12, 6, .010, w, mat="Trim", color=lambda u, v: shade(CAPE, 1.0 - .40 * v), under=shade(CAPE, .5))
        for k in range(4):
            pts = [at(k / 3 if k else .015, v / 7) + V((0, -.010, 0)) for v in range(8)]
            s.tube(pts + [pts[-1] + (pts[-1] - pts[-2]) * .35], [.013, .013, .012, .011, .010, .009, .008, .006, .001], w, mat="Metal", color=shade(GRIM, .75), seg=5)


def build(h):
    helm(part("head_barrow_knight"))
    s = part("outfit_barrow_knight")
    gorget(s)
    chest(s)
    hips(s)
    limbs(s)
    shoulders(s)
    wings(s)


def pose(name, p, t):
    """A dragoon's leap: the heavy blow starts with a jump and comes down with the weapon."""
    if name == "sword_slam" and t < .34:
        up = .42 * math.sin(math.pi * t / .34) ** .8
        p = dict(p)
        x, y, z = p.get("move", (0, 0, 0))
        p["move"] = (x, y, z + up)
        for n, back in (("foot_l", -.05), ("foot_r", -.14)):
            f = tuple(p.get(n, (0, 0, 0))) + (0,) * 4
            p[n] = (f[0] + back * up / .42, f[1] + up * 1.15, f[2] - 40 * up / .42, f[3])
    return p
