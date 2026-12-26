"""Every weapon the classes can carry (weapons spec W1 to W4). heroes.py uses this.

A weapon lies along +Y from the palm: +Y is the business end, +Z is its back, -Z its cutting edge.
Moving pieces hang on bones named <motion>_<weapon>, and scripts/models/weapon_fx.gd turns them:
    spin_  circles around the weapon      turn_  circles the other way
    open_  opens while casting            chain_ swings by itself (see ClassModel.SWAY)
Three materials, Slate1 to Slate3, light up one by one as runes are carved into the Rune Slate.
"Veil" is a see-through edge that shows when the weapon strikes, and "Water" is moving water.

What each design is meant to feel like, and what to keep: art/design-notes/weapons.md
"""
import math

from figure import *  # noqa: F403
from kit import material, mix, paint, shade

G = PALM
STEEL, STEEL_EDGE = (.40, .47, .50), (.86, .97, .96)
IRON, RUST = (.42, .46, .50), paint(.50, .30, .19, "iron")
OLD_BONE = paint(.80, .77, .68, "bone")
BARK = paint(.34, .24, .16, "wood")
INK = (.13, .14, .20)
WHOSE = {
    "barrow_knight": ("barrow_knight", "wreck_cleaver", "tide_greatsword"),
    "ogham_seer": ("ogham_seer", "witchbone_staff", "unwritten_staff"),
    "stormcaller": ("stormcaller", "witchbone_staff", "unwritten_staff"),
}
# Moving pieces: weapon -> [(motion, parent or None for the weapon, start and end from the palm)]
MOVING = {
    "wreck_cleaver": [("chain_a", None, (0, -.33, 0), (0, -.40, -.10)), ("chain_b", "chain_a", (0, -.40, -.10), (0, -.41, -.24))],
    "ogham_seer": [("spin", None, (0, 1.06, 0), (0, 1.20, 0)), ("open", None, (0, 1.00, 0), (0, 1.12, 0))],
    "witchbone_staff": [("open", None, (0, .955, -.035), (0, .925, -.16))],
    "unwritten_staff": [("spin", None, (0, 1.08, 0), (0, 1.22, 0)), ("turn", None, (0, 1.08, 0), (0, 1.22, 0))],
    "stormcaller": [("spin", None, (0, 1.05, 0), (0, 1.19, 0))],
}


def bones(who):
    out = {}
    for key in WHOSE[who]:
        for motion, parent, a, b in MOVING.get(key, []):
            out[f"{motion}_{key}"] = (f"{parent}_{key}" if parent else "weapon", G + V(a), G + V(b))
    return out


def materials():
    out = {n: material(n, (1, 1, 1), glow=(1, 1, 1), paint=False) for n in ("Slate1", "Slate2", "Slate3", "Veil", "FocusAmber")}
    out["Water"] = material("Water")
    return out


# ------------------------------------------------------------------ shared pieces
def pole(s, y0, y1, r, color, mat="Detail", bend=.010, seg=8):
    n = 9
    s.loft([{"at": G + V((bend * math.sin(k * 1.7), y0 + (y1 - y0) * k / n, bend * math.cos(k * 1.3))), "rx": r * (1.05 - .15 * k / n), "ry": r * (1.05 - .15 * k / n), "side": X, "front": Z, "bones": "weapon"} for k in range(n + 1)], seg=seg, color=color, mat=mat)


def ring(s, y, r, h, color, mat="Metal", seg=8):
    s.loft([{"at": G + V((0, y + d, 0)), "rx": q, "ry": q, "side": X, "front": Z, "bones": "weapon"} for d, q in ((-h - .004, r * .85), (-h, r), (h, r), (h + .004, r * .85))], seg=seg, color=color, mat=mat)


def blade(s, rows, mat, color, edge, bevel=.62):
    """Blade rows: (distance along, half width up, half width down, half thickness)."""
    for sx in (-1, 1):
        for a, b in zip(rows, rows[1:]):
            q = []
            for y, up, dn, t in (a, b):
                q.append([s.point(G + V((0, y, up)), "weapon"), s.point(G + V((sx * t, y, up * bevel)), "weapon"), s.point(G + V((sx * t * .55, y, (up - dn) * .5)), "weapon"), s.point(G + V((sx * t, y, -dn * bevel)), "weapon"), s.point(G + V((0, y, -dn)), "weapon")])
            for i in range(4):
                s.face([q[0][i], q[1][i], q[1][i + 1], q[0][i + 1]][::sx], edge if i in (0, 3) else color, mat)


def veil(s, rows, grow=.035):
    """A thin see-through copy of a blade, a little bigger than the blade."""
    for sx in (-1, 1):
        for a, b in zip(rows, rows[1:]):
            q = [[s.point(G + V((sx * .004, y, up + grow)), "weapon"), s.point(G + V((sx * (t + .010), y, (up - dn) * .5)), "weapon"), s.point(G + V((sx * .004, y, -dn - grow)), "weapon")] for y, up, dn, t in (a, b)]
            for i in range(2):
                s.face([q[0][i], q[1][i], q[1][i + 1], q[0][i + 1]][::sx], WHITE, "Veil")


def slate(s, k, at, right, up, size, bones_="weapon", which=None, r=.006):
    rune(s, at, right, up, size, bones_, "Slate%d" % (k + 1), RUNES[which if which is not None else k % 4], r=r)


def skull(s, c, out, up, r, bones_="weapon", glow="GlowGrave"):
    c, out, up = V(c), V(out).normalized(), V(up).normalized()
    side = up.cross(out).normalized()
    s.ball(c, r, bones_, OLD_BONE, seg=8, rows=5, axis=up)
    s.loft([{"at": c + out * r * a - up * r * b, "rx": r * w, "ry": r * h, "side": side, "front": up, "bones": bones_} for a, b, w, h in ((.2, .45, .62, .45), (.75, .60, .50, .38), (1.10, .74, .26, .18))], seg=7, color=shade(OLD_BONE, .9))
    for sg in (-1, 1):
        s.ball(c + out * r * .86 + side * sg * r * .42 + up * r * .06, r * .24, bones_, WHITE, mat=glow, seg=5, rows=3)
        s.tube([c + side * sg * r * .75 + up * r * .5, c + side * sg * r * 1.5 + up * r * .9, c + side * sg * r * 1.75 + up * r * 1.7], [r * .26, r * .20, r * .02], bones_, color=shade(OLD_BONE, .75), seg=5)


# ------------------------------------------------------------------ the Barrow Knight's
def grave_glaive(s):
    """Dug out of a king's grave. A second, ghostly blade follows the steel one."""
    pole(s, -.66, .40, .0185, (.16, .15, .17), bend=.0)
    for k in range(8):
        ring(s, -.30 + .074 * k, .0225, .009, DARK_LEATHER if k % 2 else LEATHER, "Detail")
    for y in (-.62, .33, .39):
        ring(s, y, .028, .012, IRON)
    s.loft([{"at": G + V((0, y, 0)), "rx": r, "ry": r, "side": X, "front": Z, "bones": "weapon"} for y, r in ((-.65, .024), (-.68, .026), (-.74, .016), (-.84, .001))], seg=6, color=IRON, mat="Metal")
    rows = [(.40, .030, .034, .015), (.46, .056, .074, .018), (.58, .046, .112, .017), (.80, .052, .104, .016), (1.02, .056, .114, .015), (1.22, .050, .104, .013), (1.38, .024, .080, .010), (1.54, -.040, .046, .002)]
    blade(s, rows, "Weapon", STEEL, STEEL_EDGE)
    veil(s, rows)
    for y0, dy, z1 in ((.58, -.050, .190), (.90, .045, .145), (1.14, .06, .110)):  # hooks on the back
        s.tube([G + V((0, y0, .034)), G + V((0, y0 + dy * .2, .090)), G + V((0, y0 + dy + .05, z1))], [.030, .019, .002], "weapon", mat="Weapon", color=(.60, .70, .72), seg=4, flat=.5)
    for sx in (-1, 1):
        for k in range(3):  # the Slate, cut deep into the steel
            slate(s, k, G + V((sx * .0165, .64 + k * .235, -.026)), Z, Y, .047, r=.0068)
        # A crack that runs through the runes, with grave light in it.
        s.tube([G + V((sx * .0125, y, z)) for y, z in ((.44, -.012), (.52, -.040), (.545, -.008), (.75, -.050), (.775, -.012), (.98, -.058), (1.00, -.018), (1.20, -.055), (1.24, -.030), (1.42, -.045))], [.002] + [.0042] * 8 + [.001], "weapon", mat="FocusGrave", seg=3)
    for sg in (-1, 1):
        s.tube([G + V((0, .37, sg * .012)), G + V((0, .385, sg * .080)), G + V((0, .44, sg * .135)), G + V((0, .55, sg * .145))], [.022, .022, .015, .002], "weapon", mat="Metal", color=IRON, seg=6)
    for sx in (-1, 1):
        skull(s, G + V((sx * .024, .405, 0)), (sx, .15, 0), Y, .038)


def wreck_cleaver(s):
    """A slab of ship's hull with an anchor's fluke for a hook, and the ship's lantern on a chain."""
    rows = [(.10, .026, .036, .016), (.17, .075, .110, .019), (.40, .078, .150, .019), (.44, .080, .132, .019), (.70, .082, .176, .019), (.735, .083, .158, .019), (.98, .086, .205, .017), (1.14, .080, .190, .015), (1.24, .020, .105, .010)]
    blade(s, rows, "Weapon", (.34, .33, .33), (.86, .84, .80), .70)
    for sx in (-1, 1):
        for i, (y0, y1, z0, z1, c) in enumerate(((.18, .47, -.080, .050, 1.0), (.49, .78, -.105, .055, .78), (.80, 1.08, -.120, .058, 1.1))):  # hull plates
            s.sheet(lambda u, v, a=(sx, y0, y1, z0, z1): G + V((a[0] * (.0195 + .004 * math.sin(math.pi * u) * math.sin(math.pi * v)), a[1] + (a[2] - a[1]) * u, a[3] + (a[4] - a[3]) * v)), 3, 2, .007, "weapon", mat="Metal", color=shade(RUST, c * 1.25))
            for y in (y0 + .022, y1 - .022):
                for z in (z0 + .018, z1 - .016):
                    s.ball(G + V((sx * .027, y, z)), .0095, "weapon", (.62, .58, .54), mat="Metal", seg=5, rows=3)
            slate(s, i, G + V((sx * .030, (y0 + y1) / 2, (z0 + z1) / 2)), Z, Y, .050, r=.0070)
    s.tube([G + V((0, y, z)) for y, z in ((1.02, .060), (1.05, .115), (1.00, .175), (.90, .205), (.80, .195))], [.026, .025, .022, .017, .010], "weapon", mat="Metal", color=(.40, .40, .42), seg=6)  # the fluke
    s.spike(G + V((0, .86, .185)), G + V((0, .74, .270)), .042, "weapon", (.62, .62, .62), mat="Metal", seg=4, flat=.35)
    s.loft([{"at": G + V((0, y, 0)), "rx": r, "ry": r * 1.15, "side": X, "front": Z, "bones": "weapon"} for y, r in ((-.32, .020), (-.30, .027), (-.24, .021), (0, .020), (.08, .024), (.12, .032))], seg=8, color=DRIFTWOOD)
    for y in (-.20, -.155, -.03, .015, .06, .10):
        ring(s, y, .027, .014, shade(ROPE, .9), "Detail")
    for y, z, r in ((.985, -.150, .018), (1.02, -.128, .013), (.96, -.122, .011), (.30, .060, .014), (.33, .072, .010)):  # barnacles
        s.loft([{"at": G + V((.016 + h * r, y, z)), "rx": k * r, "ry": k * r, "side": Y, "front": Z, "bones": "weapon", "color": c} for h, k, c in ((-.3, 1.1, BONE), (.8, .7, BONE), (.75, .5, (.25, .3, .3)))], seg=6, color=BONE)
    # The lantern.
    a, b, c = (G + V(p) for p in ((0, -.33, 0), (0, -.40, -.10), (0, -.41, -.24)))
    for p, q, w, n in ((a, b, "chain_a_wreck_cleaver", 3), (b, c, "chain_b_wreck_cleaver", 3)):
        d = (q - p).normalized()
        for k in range(n):
            at, side = p.lerp(q, (k + .5) / n), (X if k % 2 else X.cross(d).normalized())
            s.tube([at + d * (.030 * math.cos(t)) + side * (.013 * math.sin(t)) for t in (2 * math.pi * i / 6 for i in range(7))], .0052, w, color=(.36, .34, .34), mat="Metal", seg=4, caps=False)
    w = "chain_b_wreck_cleaver"
    for y, r in ((-.005, .034), (-.090, .036)):
        s.loft([{"at": c + V((0, 0, y + d)), "rx": q, "ry": q, "side": X, "front": Y, "bones": w} for d, q in ((.016, r * .45), (.004, r), (-.006, r))], seg=6, color=RUST, mat="Metal")
    for k in range(4):
        t = math.pi * (k / 2 + .25)
        s.tube([c + V((math.cos(t) * .031, math.sin(t) * .031, z)) for z in (-.008, -.088)], .0040, w, color=(.36, .34, .34), mat="Metal", seg=4)
    s.ball(c + V((0, 0, -.050)), .025, w, WHITE, mat="FocusAmber", seg=7, rows=5, squash=(1, 1, 1.35))


def tide_greatsword(s):
    """A gold hilt that holds a wave in the shape of a blade."""
    rows = [(.17, .040, .040, .018), (.24, .095, .070, .020), (.36, .062, .078, .020), (.50, .080, .056, .019), (.66, .054, .078, .018), (.82, .078, .052, .017), (.98, .050, .072, .015), (1.12, .092, .050, .014), (1.25, .138, .044, .012), (1.35, .150, .010, .009), (1.43, .118, -.040, .006), (1.50, .060, -.052, .002)]
    blade(s, rows, "Water", (.18, .52, .66), (.90, 1.0, 1.0), .72)
    veil(s, rows, .030)
    for sx in (-1, 1):  # the gold spine that keeps the water in line, broken into three
        for k in range(3):
            y = .30 + .33 * k
            s.tube([G + V((sx * .021, y + t, .014 * math.sin(t * 22 + k))) for t in (0, .05, .10, .15, .20)], [.002, .0085, .0095, .0075, .001], "weapon", color=GOLD, mat="Metal", seg=5)
            slate(s, k, G + V((sx * .026, y + .245, .004)), Z, Y, .042, r=.0062)
    s.tube([G + V((0, y, z)) for y, z in ((.290, -.195), (.215, -.180), (.160, -.10), (.142, 0), (.160, .10), (.215, .180), (.290, .195))], [.003, .017, .021, .029, .021, .017, .003], "weapon", color=GOLD, mat="Metal", seg=7)
    for sg in (-1, 1):  # curls like breaking waves
        s.tube([G + V((0, .215 + .052 * math.sin(t) * (1 - t / 9), sg * (.180 + .046 * (1 - math.cos(t)) * (1 - t / 9)))) for t in (k * .8 for k in range(7))], [.015, .014, .012, .010, .008, .006, .002], "weapon", color=GOLD, mat="Metal", seg=5)
    for sx in (-1, 1):  # a shell over the crossing
        for k in range(5):
            t = math.radians(-64 + 32 * k)
            s.spike(G + V((sx * .020, .120, 0)), G + V((sx * .030, .120 + .092 * math.cos(t), .080 * math.sin(t))), .019, "weapon", (.94, .90, .84), mat="Detail", seg=4, flat=.5)
        s.ball(G + V((sx * .030, .132, 0)), .017, "weapon", WHITE, mat="FocusStorm", seg=7, rows=5)
    s.loft([{"at": G + V((0, y, 0)), "rx": .0155, "ry": .0185, "side": X, "front": Z, "bones": "weapon"} for y in (-.25, .14)], seg=8, color=paint(.18, .30, .36, "leather"))
    s.tube([G + V((.0185 * math.cos(k * .9), -.23 + .0155 * k, .021 * math.sin(k * .9))) for k in range(22)], .0040, "weapon", color=GOLD, mat="Metal", seg=4)
    ring(s, -.255, .024, .008, GOLD)
    s.ball(G + V((0, -.295, 0)), .036, "weapon", (.86, .96, 1.0), mat="Water", seg=9, rows=6)
    for k in range(3):
        t = 2 * math.pi * k / 3
        s.tube([G + V((.030 * math.cos(t) * a, y, .030 * math.sin(t) * a)) for y, a in ((-.26, .7), (-.295, 1.25), (-.335, .3))], [.008, .007, .002], "weapon", color=GOLD, mat="Metal", seg=4)


# ------------------------------------------------------------------ staffs
def living_staff(s):
    """A young tree that never stopped growing. It holds a heartwood seed, and stones circle it."""
    for k in range(2):  # two trunks grown around each other
        s.tube([G + V((.0135 * math.cos(i * .85 + math.pi * k), -.80 + .125 * i, .0135 * math.sin(i * .85 + math.pi * k))) for i in range(15)], [.012] + [.0155 - .0002 * i for i in range(14)], "weapon", color=shade(BARK, 1.75 if k else 1.25), seg=6)
    s.tube([G + V((.024 * math.cos(i * .85 + 1.57), .17 + .068 * i, .024 * math.sin(i * .85 + 1.57))) for i in range(11)], [.002] + [.0065] * 9 + [.002], "weapon", mat="GlowLeaf", seg=4)  # sap that glows on its way up
    for i in range(5):  # shoots along the trunk
        t = i * 2.4
        d = V((math.cos(t), 0, math.sin(t)))
        p = G + V((0, .22 + .13 * i, 0)) + d * .016
        s.leaf(p, p + d * .075 + V((0, .050, 0)), .022, d.cross(Y), "weapon", mix(LEAF, LEAF_LIGHT, i % 2), curl=.008)
    for k in range(5):  # roots that grip the ground
        t = 2 * math.pi * k / 5
        d = V((math.cos(t), 0, math.sin(t)))
        s.tube([G + V((0, -.76, 0)), G + V((0, -.84, 0)) + d * .030, G + V((0, -.93 - .012 * (k % 2), 0)) + d * .052], [.013, .010, .002], "weapon", color=BARK, seg=4)
    for y in (-.10, -.04, .06, .11):
        ring(s, y, .029, .013, LINEN, "Detail", 7)
    for k in range(7):  # ogham cuts up the trunk
        s.box(G + V((0, .24 + k * .050, .026)), (.042 if k % 3 else .026, .008, .012), color=(.95, .90, .62), bones="weapon", bevel=0)
    top = G + V((0, .92, 0))
    for a in range(5):  # branches that cup the seed like fingers
        t = 2 * math.pi * a / 5
        d = V((math.cos(t), 0, math.sin(t)))
        q = V((-math.sin(t), 0, math.cos(t)))
        s.tube([top + V((0, -.04, 0)), top + d * .088 + V((0, .030, 0)), top + d * .156 + q * .022 + V((0, .130, 0)), top + d * .158 + q * .046 + V((0, .250, 0)), top + d * .118 + q * .066 + V((0, .365 + .040 * (a % 2), 0))], [.020, .0185, .0155, .011, .002], "weapon", color=shade(BARK, 1.6), seg=5)
        for k in range(2):
            p = top + d * (.154 + .002 * k) + q * (.024 + .022 * k) + V((0, .135 + .11 * k, 0))
            s.leaf(p, p + d * .110 + q * .025 + V((0, .050 + .035 * k, 0)), .034, d.cross(Y), "weapon", mix(LEAF, LEAF_LIGHT, (a + k) % 3 / 2), curl=.008)
    s.ball(G + V((0, 1.07, 0)), .064, "open_ogham_seer", WHITE, mat="FocusLeaf", seg=9, rows=7, squash=(1, 1.25, 1))
    for a in range(6):  # petals that open when it casts
        t = 2 * math.pi * a / 6 + .3
        d = V((math.cos(t), 0, math.sin(t)))
        s.leaf(G + V((0, 1.00, 0)) + d * .030, G + V((0, 1.115, 0)) + d * .085, .030, d + V((0, -.4, 0)), "open_ogham_seer", mix((.93, .82, .90), (.98, .96, .86), a % 2), curl=.014)
    for k in range(3):  # the stones: one for each rune of the Slate
        t = 2 * math.pi * k / 3
        d = V((math.cos(t), 0, math.sin(t)))
        c = G + V((0, 1.08 + .018 * (k - 1), 0)) + d * .250
        s.ball(c, .054, "spin_ogham_seer", shade(STONE, .85 + .12 * k), seg=7, rows=5, squash=(.95, 1.25, .8))
        for sg in (-1, 1):
            slate(s, k, c + d * sg * .049, V((-d.z, 0, d.x)), Y, .052, "spin_ogham_seer", r=.0085)


def witchbone_staff(s):
    """A beast's spine with its skull still on. The jaw drops open when it speaks a spell."""
    pole(s, -.92, .93, .012, shade(OLD_BONE, .62), bend=.012, seg=6)
    for k in range(13):  # vertebrae
        y = -.84 + .137 * k
        if -.12 < y < .12:
            continue
        r = .024 + .006 * (k / 12)
        s.ball(G + V((0, y, 0)), r, "weapon", shade(BONE, .82 + .12 * (k % 2)), seg=7, rows=4, squash=(1, 1.3, 1))
        s.spike(G + V((0, y, .012)), G + V((0, y - .020, .046 + .018 * (k / 12))), .013, "weapon", shade(BONE, .9), seg=4, flat=.6)
    for y in (-.10, -.05, .0, .05, .10):
        ring(s, y, .023, .020, paint(.24, .16, .28, "leather"), "Detail", 7)
    for y, r in ((.62, .070), (.70, .078), (.78, .070)):  # ribs that fold around a small flame
        for sx in (-1, 1):
            s.tube([G + V((sx * r * math.sin(t), y - .012 * t, r * math.cos(t))) for t in (0, .6, 1.2, 1.8, 2.4, 2.8)], [.0085, .0085, .0080, .0070, .0055, .001], "weapon", color=shade(BONE, .9), seg=4)
    s.ball(G + V((0, .70, -.030)), .022, "weapon", WHITE, mat="FocusRune", seg=6, rows=5, squash=(.9, 1.6, .9))
    top = G + V((0, .98, 0))
    s.ball(top + V((0, .02, .012)), .072, "weapon", BONE, seg=11, rows=8, squash=(.88, 1.0, 1.0), axis=(0, 1, 0))
    s.loft([{"at": top + V((0, y, z)), "rx": a, "ry": b, "side": X, "front": Y, "bones": "weapon"} for z, y, a, b in ((-.02, .010, .052, .046), (-.085, .006, .038, .030), (-.145, -.004, .031, .021), (-.185, -.012, .024, .016), (-.198, -.016, .010, .008))], seg=9, color=shade(BONE, .95))
    s.loft([{"at": top + V((0, y, z)), "rx": a, "ry": b, "side": X, "front": Y, "bones": "open_witchbone_staff"} for z, y, a, b in ((-.020, -.036, .040, .012), (-.085, -.062, .031, .011), (-.140, -.078, .022, .009), (-.160, -.080, .009, .005))], seg=7, color=shade(BONE, .85))
    for sx in (-1, 1):
        s.ball(top + V((sx * .040, .030, -.050)), .021, "weapon", (.05, .03, .06), seg=7, rows=5, squash=(.7, 1, 1))
        s.ball(top + V((sx * .044, .030, -.055)), .0145, "weapon", WHITE, mat="FocusRune", seg=7, rows=5)
        for k in range(4):
            z = -.090 - .028 * k
            s.spike(top + V((sx * (.033 - .004 * k), -.014 - .003 * k, z)), top + V((sx * (.031 - .004 * k), -.040 - .010 * (k == 3), z - .004)), .0070, "weapon", shade(BONE, 1.05), seg=4, flat=.9)
        horn = [top + V((sx * x, y, z)) for x, y, z in ((.050, .055, .010), (.120, .090, .030), (.175, .165, .020), (.170, .260, -.020), (.120, .330, -.050))]
        s.tube(horn, [.022, .020, .016, .010, .002], "weapon", color=shade(BONE, .62), seg=6)
        for k in range(3):
            s.ball(horn[1].lerp(horn[2], k / 3), .0215 - .002 * k, "weapon", shade(BONE, .5), seg=6, rows=3, squash=(1, .35, 1), axis=horn[2] - horn[1])
    # The Slate: one rune on the brow, and two on bone charms that hang from the horns.
    slate(s, 0, top + V((0, .066, -.040)), X, V((0, .72, .70)), .036, r=.0054)
    for k, sx in ((1, -1), (2, 1)):
        p = top + V((sx * .172, .185, .012))
        s.tube([p, p + V((0, -.055, 0))], .0030, "weapon", color=(.35, .2, .4), seg=3)
        s.ball(p + V((0, -.095, 0)), .034, "weapon", shade(BONE, .9), seg=7, rows=5, squash=(.8, 1.35, .35))
        for sg in (-1, 1):
            slate(s, k, p + V((0, -.095, sg * .012)), X, Y, .032, r=.0048)


def unwritten_staff(s):
    """A pen for a world that isn't finished. Blank pages circle its nib until a rune is carved."""
    pole(s, -.92, .80, .0165, INK, "Metal", bend=.0)
    for k in range(3):
        s.tube([G + V((.020 * math.cos(t + k * 2.09), -.86 + .062 * i, .020 * math.sin(t + k * 2.09))) for i, t in ((i, i * .42) for i in range(11))], .0040, "weapon", color=GOLD, mat="Metal", seg=3)
    for y in (-.88, -.10, .10, .28, .80):
        ring(s, y, .026, .011, GOLD)
    s.spike(G + V((0, -.89, 0)), G + V((0, -1.00, 0)), .022, "weapon", GOLD, mat="Metal", seg=5, flat=1)
    for sg in (-1, 1):  # two arms that hold the rings without touching them
        s.tube([G + V((0, .80, 0)), G + V((0, .845, sg * .055)), G + V((0, .90, sg * .100)), G + V((0, .985, sg * .098))], [.018, .015, .011, .002], "weapon", color=GOLD, mat="Metal", seg=6)
    c = G + V((0, 1.08, 0))
    # The nib: a split pen point that burns with unwritten words.
    s.loft([{"at": c + V((0, y, 0)), "rx": a, "ry": b, "side": X, "front": Z, "bones": "weapon"} for y, a, b in ((-.150, .002, .004), (-.085, .014, .032), (-.02, .018, .044), (.07, .014, .034), (.285, .001, .002))], seg=6, mat="FocusStorm")
    s.tube([c + V((.017, y, 0)) for y in (-.03, .06, .17)], [.004, .003, .001], "weapon", color=INK, mat="Metal", seg=3)
    for bone_, r, gap, a, b, w in (("spin", .150, .9, X, Y, .0105), ("turn", .190, 1.3, Z, Y, .0085)):  # broken rings
        for half in range(2):
            pts = [c + (V(a) * math.cos(t) + V(b) * math.sin(t)) * r for t in (half * math.pi + gap / 2 + (math.pi - gap) * k / 9 for k in range(10))]
            s.tube(pts, [.002] + [w] * 8 + [.002], bone_ + "_unwritten_staff", color=GOLD if bone_ == "spin" else (.80, .84, .92), mat="Metal", seg=5)
            for k in (2, 5, 7):
                d = (pts[k] - c).normalized()
                s.spike(pts[k], pts[k] + d * .034, .009, bone_ + "_unwritten_staff", GOLD, mat="Metal", seg=4)
    for k in range(3):  # the pages
        t = 2 * math.pi * k / 3 + .5
        d, q = V((math.cos(t), 0, math.sin(t))), V((-math.sin(t), 0, math.cos(t)))
        p = c + d * .245 + V((0, .03 * (k - 1), 0))
        s.sheet(lambda u, v, p=p, d=d, q=q: p + q * ((u - .5) * .105) + V((0, (v - .5) * .150, 0)) + d * (.016 * math.sin(math.pi * u) + .012 * math.sin(v * 5)), 3, 3, .004, "spin_unwritten_staff", color=paint(.93, .89, .78, "cloth"))
        for sg in (-1, 1):
            slate(s, k, p + d * (.018 + sg * .008), q, Y, .062, "spin_unwritten_staff", r=.0050)


def thundercloud(s, c, long=3.9, r=.222):
    """One dark, uneven shelf of cloud, bent around the glass: many small billows grown into each other over a
    flat floor, torn thin at both ends. Its inner edge glows, so the glass stands clear against the dark."""
    def heavy(u):
        return (math.sin(math.pi * u) ** .6) * (.70 + .45 * math.exp(-((u - .38) / .17) ** 2) + .16 * math.exp(-((u - .80) / .07) ** 2))
    spin = "spin_stormcaller"
    puffs = []  # (along the arc, out, up, radius), measured from the middle of the arc
    for k in range(84):
        u = (k + s.rng.random()) / 84
        h, a = heavy(u), s.rng.uniform(-.35, math.pi + .35)
        puffs.append((u * long * r, .036 * h * math.cos(a), .036 * h * max(0, math.sin(a)), s.rng.uniform(.018, .036) * (.4 + .7 * h)))

    def at(u, v):  # how far the billows reach in this direction: their skin, without the seams between balls
        a, along = 2 * math.pi * v, u * long * r
        x, y, far = math.cos(a), math.sin(a), .004
        for p, o, up, size in puffs:
            near = o * x + up * y
            gap = size * size - (along - p) ** 2 - (o * y - up * x) ** 2
            if gap > 0:
                far = max(far, near + math.sqrt(gap))
        if y < 0:  # the flat floor
            far = min(far, .016 / max(.05, -y))
        t = long * u
        return c + V((math.cos(t) * (r + far * x), far * y, math.sin(t) * (r + far * x)))

    def color(u, v):
        p = at(u, v) - c
        return mix((.030, .042, .085), (.210, .255, .390), min(1, max(0, p.y / .075)) ** .8)
    s.sheet(at, 64, 18, .003, spin, color=color)
    line = [c + V((math.cos(long * u) * q, -.012 * heavy(u), math.sin(long * u) * q)) for u, q in ((u, r - .054 * heavy(u) - .006) for u in (.08 + .84 * k / 34 for k in range(35)))]
    s.tube(line, [.001] + [.0050 + .0022 * math.sin(k * 2.7) for k in range(33)] + [.001], spin, mat="GlowStorm", seg=5)


def storm_staff(s):
    """Horns that hold a storm in a cage of glass. Its own small thundercloud follows it around."""
    from storm_body import BONE as HORN, FEATHER, FEATHER_LIGHT, SILVER, TOTEM, lightning
    pole(s, -.92, .88, .0195, shade(TOTEM, .95), bend=.016)
    s.tube([G + V((.021 * math.cos(k * .75), .20 + k * .040, .021 * math.sin(k * .75))) for k in range(17)], .0060, "weapon", color=shade(DARK_LEATHER, 1.4), seg=4)
    s.loft([{"at": G + V((0, y, 0)), "rx": r, "ry": r, "side": X, "front": Z, "bones": "weapon"} for y, r in ((-.90, .024), (-.94, .025), (-1.03, .001))], seg=6, color=SILVER, mat="Metal")
    top = G + V((0, .88, 0))
    for sg in (-1, 1):
        s.tube([top + V((0, -.06, 0)), top + V((0, .010, sg * .075)), top + V((0, .105, sg * .130)), top + V((0, .220, sg * .118)), top + V((0, .335, sg * .050))], [.020, .022, .019, .013, .002], "weapon", color=HORN, seg=7)
        s.tube([top + V((0, -.02, 0)), top + V((sg * .060, .040, 0)), top + V((sg * .090, .120, 0)), top + V((sg * .070, .200, 0))], [.013, .013, .010, .002], "weapon", color=shade(HORN, .8), seg=5)
        for y, z in ((.03, .092), (.10, .130)):
            s.ball(top + V((0, y, sg * z)), .0235, "weapon", SILVER, mat="Metal", seg=7, rows=4, squash=(1, .5, 1))
    s.loft([{"at": top + V((0, .010 + .26 * k, 0)), "rx": .038 * q, "ry": .038 * q, "side": X, "front": Z, "bones": "weapon"} for k, q in ((0, .35), (.35, 1), (.75, .75), (1.1, .04))], seg=5, mat="FocusStorm")
    for k in range(3):  # three splinters of storm glass: the Slate
        t = 2 * math.pi * k / 3 + .5
        d = V((math.cos(t), 0, math.sin(t)))
        s.loft([{"at": top + d * (.052 + .030 * v) + V((0, .030 + .19 * v, 0)), "rx": .0215 * q, "ry": .0215 * q, "side": X, "front": Z, "bones": "weapon"} for v, q in ((0, .3), (.35, 1), (.75, .75), (1.1, .04))], seg=5, mat="Slate%d" % (k + 1))
    s.box(top + V((0, -.085, 0)), (.066, .085, .070), color=TOTEM, bones="weapon", bevel=.35)  # a face under the horns
    for sx in (-1, 1):
        for sg in (-1, 1):
            s.ball(top + V((sx * .034, -.075, sg * .016)), .0085, "weapon", WHITE, mat="GlowStorm", seg=5, rows=3)
    for y in (-.88, -.09, .09, .74):
        ring(s, y, .027, .011, SILVER)
    for i, (x, c) in enumerate(((-.03, FEATHER), (.0, FEATHER_LIGHT), (.03, FEATHER))):
        a = G + V((x, .74, -.028))
        s.tube([a, a + V((x * .6, -.03, -.055))], .0035, "weapon", color=ROPE, seg=4)
        s.leaf(a + V((x * .6, -.03, -.055)), a + V((x * 1.8, -.075 + .01 * i, -.215 + .03 * i)), .021, X if x >= 0 else -X, "weapon", c, curl=.006)
    thundercloud(s, top + V((0, .150, 0)))
    lightning(s, top + V((0, .13, 0)), .105, "weapon", 5)


MAKE = {"barrow_knight": grave_glaive, "wreck_cleaver": wreck_cleaver, "tide_greatsword": tide_greatsword,
    "ogham_seer": living_staff, "witchbone_staff": witchbone_staff, "unwritten_staff": unwritten_staff, "stormcaller": storm_staff}


def build(who):
    for key in WHOSE[who]:
        MAKE[key](part("weapon_" + key))
