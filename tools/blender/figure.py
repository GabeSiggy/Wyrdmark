"""A person-shaped body to build on: measures, skeleton, limbs, clothes and poses.

heroes.py uses the normal body. The bosses call fit() first to change the shoulders, arms and
trunk, and then use the same boots, sleeves, cloaks and hands. The legs keep their size: a giant
is built at about two metres and made bigger in the game.
"""
import json
import math
import os

import bpy
from mathutils import Matrix, Vector

from kit import KINDS, Sculptor, material, of, paint, shade

V = Vector
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))
WHITE = (1.0, 1.0, 1.0)
GREY = (0.62, 0.62, 0.62)
LEATHER = paint(0.44, 0.27, 0.15, "leather")
DARK_LEATHER = paint(0.26, 0.17, 0.12, "leather")
IRON = paint(0.50, 0.54, 0.58, "iron")
BRASS = paint(0.80, 0.64, 0.36, "iron")
GOLD = paint(0.96, 0.76, 0.38, "iron")
WOOD = paint(0.50, 0.33, 0.19, "wood")
DRIFTWOOD = paint(0.66, 0.56, 0.44, "wood")
BONE = paint(0.92, 0.87, 0.72, "bone")
ROPE = paint(0.78, 0.66, 0.42, "rope")
LEAF = paint(0.34, 0.47, 0.22, "leather")
LEAF_LIGHT = paint(0.52, 0.58, 0.32, "leather")
LINEN = paint(0.80, 0.74, 0.60, "cloth")
TROUSERS = paint(0.30, 0.27, 0.25, "cloth")
STONE = paint(0.60, 0.60, 0.56, "stone")

# ------------------------------------------------------------------ measures
SH, EL, WR = V((0.232, 0.0, 1.50)), V((0.362, -0.03, 1.245)), V((0.440, 0.045, 1.02))
HIP, KNEE, ANKLE = V((0.105, 0, 0.95)), V((0.135, 0.035, 0.53)), V((0.155, -0.03, 0.11))
# Extra distance from the middle to each leg.
SPREAD = 0.0
# How far past the wrist the grip is.
GRIP = 0.085
# Height, half width, half depth, forward offset.
TORSO = [(.92, .162, .128, 0), (1.02, .166, .130, 0), (1.12, .158, .124, .004), (1.22, .178, .138, .006), (1.34, .212, .156, .010),
    (1.45, .226, .154, .006), (1.53, .200, .132, 0), (1.585, .125, .102, 0), (1.62, .088, .082, .008)]
WAIST = [(1.0, "hips"), (1.14, "spine"), (1.22, "spine"), (1.36, "chest"), (9, "chest")]


def fit(shoulder=None, elbow=None, wrist=None, torso=None, waist=None, grip=None, spread=0.0, hip=None, knee=None, ankle=None):
    """Change the body everything below is fitted to."""
    global SH, EL, WR, D1, D2, PALM, TORSO, WAIST, GRIP, HIP, KNEE, ANKLE, SPREAD
    SH, EL, WR = V(shoulder or SH), V(elbow or EL), V(wrist or WR)
    TORSO, WAIST, GRIP = torso or TORSO, waist or WAIST, grip or GRIP
    D1, D2 = (EL - SH).normalized(), (WR - EL).normalized()
    PALM = WR + D2 * GRIP
    HIP, KNEE, ANKLE = (V(new) if new else p + X * (spread - SPREAD) for new, p in ((hip, HIP), (knee, KNEE), (ankle, ANKLE)))
    SPREAD = spread


fit()


def left(p):
    return V((-p[0], p[1], p[2]))


def body_bones():
    """The skeleton every person-shaped model shares. Add or move bones before calling skeleton()."""
    bones = {
        "root": (None, (0, 0, 0), (0, 0.2, 0)),
        "hips": ("root", (0, 0, 0.97), (0, 0, 1.08)),
        "spine": ("hips", (0, 0, 1.08), (0, 0, 1.26)),
        "chest": ("spine", (0, 0, 1.26), (0, 0, 1.56)),
        "neck": ("chest", (0, 0.01, 1.56), (0, 0.03, 1.66)),
        "head": ("neck", (0, 0.03, 1.66), (0, 0.03, 1.95)),
        "beard": ("head", (0, 0.12, 1.67), (0, 0.15, 1.42)),
        "lock_1": ("head", (0, -0.08, 1.72), (0, -0.12, 1.56)),
        "lock_2": ("lock_1", (0, -0.12, 1.56), (0, -0.14, 1.36)),
        "robe_f": ("hips", (0, 0.12, 1.00), (0, 0.20, 0.30)),
        "robe_b": ("hips", (0, -0.12, 1.00), (0, -0.22, 0.30)),
        "cape_1": ("chest", (0, -0.17, 1.48), (0, -0.21, 1.20)),
        "cape_2": ("cape_1", (0, -0.21, 1.20), (0, -0.25, 0.92)),
        "cape_3": ("cape_2", (0, -0.25, 0.92), (0, -0.29, 0.62)),
        "cape_4": ("cape_3", (0, -0.29, 0.62), (0, -0.33, 0.32)),
    }
    for n, f in (("r", V), ("l", left)):
        bones["braid_" + n] = ("head", f((0.105, 0.05, 1.72)), f((0.13, 0.10, 1.46)))
        bones["upper_" + n] = ("chest", f(SH), f(EL))
        bones["pauldron_" + n] = ("chest", f(SH), f(SH + V((0, 0, 0.12))))
        bones["fore_" + n] = ("upper_" + n, f(EL), f(WR))
        bones["hand_" + n] = ("fore_" + n, f(WR), f(WR + D2 * 0.16))
        bones["thigh_" + n] = ("hips", f(HIP), f(KNEE))
        bones["shin_" + n] = ("thigh_" + n, f(KNEE), f(ANKLE))
        bones["foot_" + n] = ("shin_" + n, f(ANKLE), f(ANKLE + V((0.02, 0.2, -0.06))))
    bones["weapon"] = ("hand_r", PALM, PALM + V((0, 0.4, 0)))
    return bones


# ------------------------------------------------------------------ proportions
# Every shape above is drawn on the old, stocky body: large head, short legs, thick waist. These numbers
# turn it into a tall, heroic grown-up, about seven and a half heads high (models spec V34).
# bone: (longer along the bone, thicker across it), or for the upright trunk (wider, deeper, taller).
# "_" stands for both sides.
PROPORTIONS = {"eye": (.038, .1275, 1.802), "hips": (.92, .92, 1.0), "spine": (.86, .86, 1.0), "chest": (1.10, .95, 1.0), "neck": (1.15, .92), "head": (.81, .81), "beard": (.84, .84),
    "lock_1": (.92, .84), "lock_2": (.92, .84), "braid_": (.92, .84), "pauldron_": (.94, .94), "upper_": (1.12, .92), "fore_": (1.12, .92),
    "thigh_": (1.15, .90), "shin_": (1.15, .80), "foot_": (.90, .90), "robe_f": (1.13, .96), "robe_b": (1.13, .96),
    "cape_1": (1.02, .98), "cape_2": (1.12, .98), "cape_3": (1.15, .98), "cape_4": (1.15, .98)}
_reshape = {}
# The real human body the class is measured on (anatomy.Body), or None.
human = None
# Limbs whose clothes are pulled onto the human shape. Bones with "_" are on both sides.
hugs = ("upper_", "fore_", "thigh_", "shin_")


def human_joints(bones, numbers):
    """Where the human body has its joints, measured from its hips, and how long its limbs are."""
    h = human
    j = {k: V(p) for k, p in h.joint.items()}
    base = j["thigh_r"].copy()
    base.x, base.y = 0, j["pelvis"].y
    spots = {"spine": j["spine_01"] - base, "chest": j["spine_03"] - base, "neck": j["neck_01"] - base, "head": j["head"] - base}
    size = {}
    for n, sx in (("r", 1), ("l", -1)):
        spots["upper_" + n], spots["thigh_" + n] = j["upperarm_" + n] - base, V((j["thigh_" + n].x, 0, 0))
        for bone, a, b in (("upper_", "upperarm_", "lowerarm_"), ("fore_", "lowerarm_", "hand_"), ("thigh_", "thigh_", "calf_"), ("shin_", "calf_", "foot_")):
            if bone + n in ("thigh_" + n, "shin_" + n) and numbers.get("own_legs"):
                continue
            old = (V(bones[bone + n][2]) - V(bones[bone + n][1])).length
            size[bone + n] = (j[b + n] - j[a + n]).length / old
    return spots, size


def reshape(bones, numbers=None, body=None):
    """The skeleton with better proportions. build_parts() then moves every shape along with its bones."""
    global human
    human = body
    numbers = PROPORTIONS | (numbers or {})
    spots, lengths = human_joints(bones, numbers) if body else ({}, {})
    after = {"hips": "spine", "spine": "chest", "chest": "neck", "neck": "head"}
    out = {}
    lift = 0.0

    def fitted(name, lift):
        parent, head, tail = bones[name]
        head, tail = V(head), V(tail)
        size = numbers.get(name, numbers.get(name[:-1], (1.0, 1.0)))
        if parent is None:
            at = head
        elif name == "hips":
            at = head + Z * lift
        else:
            at = move(parent, head)
        if name in spots:
            at = _reshape["hips"][1] + spots[name]
        if name[:-2] == "pauldron" and body and "sit" in numbers:  # a real shoulder is slimmer than the old sleeve
            x, y, z = numbers["sit"]
            at = at + V((x if name[-1] == "r" else -x, y, z))
        if name == "weapon" and body:
            import flesh
            at = flesh.grip_point("r")
        if name == "head" and body and numbers["eye"]:  # hats and hair sit where a real skull is
            seen, eye = V(body.spot["r-eye"]) - V(body.joint["head"]), V(numbers["eye"])
            size = (seen.x / eye.x,) * 2
            head = eye - seen / size[0]
            head.x = 0
        d = (tail - head).normalized()
        if name in lengths:
            size = (lengths[name], size[1])
        if len(size) == 3 or name == "neck":
            turn_ = Matrix.Diagonal(size if len(size) == 3 else (size[1], size[1], size[0]))
            if name in after and spots:  # follow the curve of a real back
                next_ = spots[after[name]] - spots.get(name, V((0, 0, 0)))
                gap = V(bones[after[name]][1]) - head
                turn_[2][2] = next_.z / gap.z
                turn_[1][2] = (next_.y - turn_[1][1] * gap.y) / gap.z
        else:
            long, wide = size
            turn_ = Matrix.Identity(3) * wide + Matrix([[d[i] * d[j] * (long - wide) for j in range(3)] for i in range(3)])
        _reshape[name] = (head, at, turn_)
        out[name] = (parent, at, at + turn_ @ (tail - head))

    def move(name, p):
        head, at, turn_ = _reshape[name]
        return at + turn_ @ (p - head)
    # Longer legs lift the hips until the ankles stand where the shoes need them.
    for _ in range(2):
        for name in bones:
            fitted(name, lift)
        ankle = _reshape["foot_r"]
        lift += ankle[0].z * numbers.get("foot_", (1, 1))[0] - ankle[1].z
    return out


def _moved(verts, weights, fixed=()):
    """Points, moved along with the bones they hang on."""
    out = []
    for i, (p, w) in enumerate(zip(verts, weights)):
        if i in fixed:
            out.append(p)
            continue
        total = sum(w.values())
        q = V((0, 0, 0))
        if human and p[2] > .86:  # the top of a skirt belongs to the belt, not to the legs
            k, w = min(1, (p[2] - .86) / .10), dict(w)
            for bone in [b for b in w if b[:6] == "thigh_"]:
                w["hips"] = w.get("hips", 0) + w[bone] * k
                w[bone] *= 1 - k
        for bone, k in w.items():
            head, at, turn_ = _reshape[bone]
            q += (at + turn_ @ (p - head)) * (k / total)
        out.append(q)
    return out


parts = {}


def empty_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def part(name, seed=1):
    parts[name] = Sculptor(seed + len(parts))
    return parts[name]


def blend(z, stops):
    for (z0, a), (z1, b) in zip(stops, stops[1:]):
        if z <= z1:
            k = min(1.0, max(0.0, (z - z0) / (z1 - z0)))
            return {a: 1 - k, b: k} if a != b else {a: 1.0}
    return {stops[-1][1]: 1.0}


def torso_w(p):
    return blend(p.z, WAIST)


# ------------------------------------------------------------------ the body everything is fitted to
def girth(z):
    """Half width, half depth and forward offset of the body at a height."""
    for a, b in zip(TORSO, TORSO[1:]):
        if z <= b[0]:
            k = min(1, max(0, (z - a[0]) / (b[0] - a[0])))
            return [x + (y - x) * k for x, y in zip(a[1:], b[1:])]
    return list(TORSO[-1][1:])


def on_body(a, z, off):
    """A point on the torso: `a` degrees around (0 is the front, 90 the right), `off` metres above it."""
    rx, ry, y = girth(z)
    t = math.radians(a)
    c, s_ = math.sin(t), math.cos(t)
    p = 2 / 2.4
    return V((math.copysign(abs(c) ** p, c) * (rx + off), y + math.copysign(abs(s_) ** p, s_) * (ry + off), z))


def folds(a, z, deep=.010):
    """How far cloth on the chest stands off at angle `a` and height `z`: gathered at the belt, pulled
    slantwise from the shoulders above it."""
    t = math.radians(a)
    low = min(1, max(0, (1.30 - z) / .26))
    gather = (1 - abs(math.sin(t * 9 + 1.6 * math.sin(t * 4 + 1) + z * 3))) ** 2
    slant = (1 - abs(math.sin(t * 3.5 + (z - 1.3) * 11 + .8 * math.sin(t * 5)))) ** 2.5
    return deep * (gather * low * 1.1 + slant * (1 - .6 * low))


def wrap(s, rows, bones_=torso_w, seg=16, power=2.4, **kw):
    """A layer around the torso from (height, metres above the body, colour or None) rows."""
    out = []
    for r in rows:
        rx, ry, y = girth(r[0])
        d = {"at": (0, y, r[0]), "rx": rx + r[1], "ry": ry + r[1], "side": X, "front": Y, "bones": bones_}
        if len(r) > 2 and r[2]:
            d["color"] = r[2]
        out.append(d)
    s.loft(out, seg=seg, power=power, **kw)


def along(t):
    return SH + (EL - SH) * t if t <= 1 else EL + (WR - EL) * (t - 1)


def arm_w(n):
    def w(p):
        k = min(1.0, max(0.0, ((V((abs(p.x), p.y, p.z)) - EL).dot((D1 + D2).normalized()) + .05) / .10))
        return {"upper_" + n: 1 - k, "fore_" + n: k}
    return w


SIDES = (("r", V, 1), ("l", left, -1))


def sleeve(s, rows, mat="Main", color=WHITE, seg=12, power=2.0, only=None):
    """A layer around both arms from (place, radius, colour or None) rows. 0 shoulder, 1 elbow, 2 wrist."""
    for n, f, sx in SIDES:
        if only and n != only:
            continue
        w = arm_w(n)
        s.loft([{"at": f(along(r[0])), "rx": r[1], "ry": r[1] * 1.06, "up": Y, "bones": {"chest": .5, "upper_" + n: .5} if r[0] < 0.02 else w,
            **({"color": r[2]} if len(r) > 2 and r[2] else {})} for r in rows], seg=seg, mat=mat, color=color, power=power)


def hands(s, mat="Skin", color=WHITE, cuff=None, size=1.0, only=None, puff=0.0, open_hands=()):
    """Closed hands. With a human body these are its own."""
    if human:
        import flesh
        names = {f"{b}_{n}" for n in (only or "rl") for b in ("hand", "claw", "thumb")}
        return flesh.wear(s, lambda w, p: sum(v for k, v in w.items() if k in names) > .02, mat, color, open_hands, puff)
    k_ = size
    color, cuff = of(color, "leather"), cuff and of(cuff, "leather")
    for n, f, sx in SIDES:
        if only and n != only:
            continue
        ha = "hand_" + n
        grip, out = f(PALM), f(X)
        s.loft([{"at": f(WR + D2 * (t * k_)), "rx": a * k_, "ry": b * k_, "up": Y, "bones": ha} for t, a, b in [(-.02, .036, .036), (.02, .040, .046), (.06, .030, .054), (.09, .022, .048)]], seg=10, color=color, mat=mat, power=2.6)
        for i in range(4):
            y = .039 - i * .026
            arc = [20 - 230 * k / 5 for k in range(6)]
            pts = [grip + out * (.039 * k_ * math.cos(math.radians(a))) + Z * (.039 * k_ * math.sin(math.radians(a))) + Y * (y * k_ * (1 - .1 * k)) for k, a in enumerate(arc)]
            s.tube(pts, .0152 * k_, ha, color=color, mat=mat, seg=5)
        s.loft([{"at": grip + (out * a + Y * b + Z * c) * k_, "rx": r * k_, "ry": r * k_, "up": Z, "bones": ha} for a, b, c, r in [(-.026, .03, .045, .017), (-.04, .056, .018, .018), (-.026, .068, -.018, .016), (.0, .066, -.038, .011)]], seg=5, color=color, mat=mat)
        if cuff:
            s.loft([{"at": f(WR + D2 * (t * k_)), "rx": r * k_, "ry": r * k_, "up": Y, "bones": {"fore_" + n: .6, ha: .4}} for t, r in [(-.075, .056), (-.065, .063), (-.005, .050), (.01, .040)]], seg=11, color=cuff, mat=mat)


def hand_bones(bones, *sides):
    """Fingers and a thumb that can curl, for open_hand()."""
    for n, f, sx in SIDES:
        if n in sides:
            bones["claw_" + n] = ("hand_" + n, f(WR + V((0, .10, 0))), f(WR + V((0, .3, 0))))
            bones["thumb_" + n] = ("hand_" + n, f(WR + V((-.035, .03, -.005))), f(WR + V((-.09, .14, -.05))))


def open_hand(s, n, color, joints, claws=None, thick=1.0, long=1.0, mat="Detail"):
    """An empty hand with separate fingers. They point along +Y at rest, so "point" aims them."""
    f = left if n == "l" else V
    joints, claws = of(joints, "bone"), claws and of(claws, "bone")
    ha, cl, th = "hand_" + n, "claw_" + n, "thumb_" + n
    w0 = WR
    s.loft([{"at": f(w0 + V((0, y, z))), "rx": a * (thick + 1) / 2, "ry": c * thick, "side": X, "front": Z, "bones": ha} for y, z, a, c in ((-.03, .0, .018, .018), (.0, .006, .026, .021), (.05, .008, .043, .019), (.10, .004, .046, .015), (.115, 0, .040, .010))], seg=9, color=color, mat=mat)
    for i in range(4):
        x = (.036 - .024 * i) * (thick + 1) / 2
        k = (.92, 1.08, 1.0, .82)[i] * long
        q = [w0 + V((x, .102, .004)), w0 + V((x * 1.35, .102 + .075 * k, .012)), w0 + V((x * 1.55, .102 + .140 * k, -.014)), w0 + V((x * 1.62, .102 + .180 * k, -.046))]
        for a_, b_, ra, rb in zip(q, q[1:], (.0115, .0100, .0090), (.0095, .0085, .0070)):
            s.tube([f(a_), f(b_)], [ra * thick, rb * thick], cl, color=color, mat=mat, seg=6)
            s.ball(f(a_), ra * (1.25 if claws else 1.05) * thick, cl, joints, mat=mat, seg=6, rows=4)
        if claws:
            s.spike(f(q[3] + V((0, -.008, .006))), f(q[3] + V((0, .036, -.080 * k))), .0085, cl, claws, seg=5, flat=.7, bend=(0, .016, 0))
        else:
            s.ball(f(q[3]), .0072 * thick, cl, color, mat=mat, seg=6, rows=4)
    q = [w0 + V((-.034, .03, .0)), w0 + V((-.072, .078, -.014)), w0 + V((-.082, .125, -.042))]
    for a_, b_ in zip(q, q[1:]):
        s.tube([f(a_), f(b_)], [.012 * thick, .009 * thick], th, color=color, mat=mat, seg=6)
        s.ball(f(a_), .0135 * thick, th, joints, mat=mat, seg=6, rows=4)
    if claws:
        s.spike(f(q[2]), f(q[2] + V((.006, .032, -.060))), .008, th, claws, seg=5, flat=.7)
    else:
        s.ball(f(q[2]), .0095 * thick, th, color, mat=mat, seg=6, rows=4)


def leg_w(n):
    return lambda p: blend(p.z, [(.44, "shin_" + n), (.60, "thigh_" + n), (.86, "thigh_" + n), (1.02, "hips")])


def trousers(s, color=TROUSERS, mat="Detail", slim=1.0):
    color = of(color, "cloth")
    for n, f, sx in SIDES:
        rows = [(1.0, .078, .086, .102), (.88, .100, .094, .108), (.74, .118, .092, .102), (.62, .128, .084, .092), (.54, .134, .076, .084), (.46, .139, .080, .086), (.40, .143, .074, .080), (.30, .148, .062, .068), (.2, .152, .05, .055)]
        s.loft([{"at": (sx * (x + SPREAD), .03 * math.sin((1 - z) * 3), z), "rx": a * slim, "ry": b * slim, "side": X, "front": Y, "bones": leg_w(n)} for z, x, a, b in rows],
            seg=12, color=color, mat=mat, wobble=.02)


def boots(s, top=.36, color=DARK_LEATHER, cuff=LEATHER, mat="Detail", wide=1.0, buckles=BRASS):
    color, cuff = of(color, "leather"), of(cuff, "leather")
    for n, f, sx in SIDES:
        ft, sn = "foot_" + n, "shin_" + n
        s.loft([{"at": f((SPREAD + .155, y, z)), "rx": a * wide, "ry": b, "side": X, "front": Z, "bones": ft} for y, z, a, b in
            [(-.10, .066, .040, .043), (-.08, .07, .056, .062), (-.02, .078, .060, .072), (.06, .068, .064, .061), (.13, .053, .065, .046), (.18, .045, .049, .035), (.20, .042, .026, .022)]], seg=11, color=color, mat=mat, power=2.6)
        s.loft([{"at": f((SPREAD + .155, y, .013)), "rx": a * wide, "ry": .015, "side": X, "front": Z, "bones": ft} for y, a in [(-.11, .042), (-.085, .061), (0, .067), (.12, .071), (.18, .053), (.205, .028)]], seg=8, color=shade(color, .6), mat=mat, power=4)
        rows = [(.085, .062, .1), (.14, .060, .6), (.22, .066, 1), (.32, .077, 1), (top - .02, .086, 1), (top, .088, 1)]
        s.loft([{"at": f((SPREAD + .155 - (z - .11) * .05, -.026 + (z - .11) * .10, z)), "rx": a * wide, "ry": a * 1.1 * wide, "side": X, "front": Y, "bones": {ft: 1 - k, sn: k}} for z, a, k in rows], seg=12, color=color, mat=mat)
        s.loft([{"at": f((SPREAD + .155 - (z - .11) * .05, -.026 + (z - .11) * .10, z)), "rx": a * wide, "ry": a * 1.1 * wide, "side": X, "front": Y, "bones": sn} for z, a in [(top - .05, .086), (top - .045, .095), (top + .012, .101), (top + .016, .090)]], seg=12, color=cuff, mat=mat)
        if buckles:
            s.loft([{"at": f((SPREAD + .155, y, z)), "rx": .068 * wide, "ry": .011, "side": X, "front": V((0, .5, .87)), "bones": ft} for y, z in [(.03, .128), (.052, .114)]], seg=8, color=buckles, mat="Metal")


def skirt(s, z0, z1, flare, mat="Main", color=WHITE, hem=None, hem_mat=None, tears=0.0, pleats=9, off=.012, split=0.0, seg=28, drop=0.0):
    """Cloth hanging from the belt. It swings with both legs and the robe bones."""
    def w(p):
        k = min(1.0, max(0.0, (1.0 - p.z) / 0.26))
        f = min(1.0, abs(p.x) / 0.15)
        n = "r" if p.x > 0 else "l"
        front = "robe_f" if p.y > 0 else "robe_b"
        low = min(1.0, max(0.0, (.66 - p.z) / .3)) * .9
        out = {"hips": 1 - k, "thigh_" + n: k * f * .86 * (1 - low), "shin_" + n: k * f * .86 * low, front: k * (1 - f * .86)}
        return out
    g, first = girth(z0), len(s.verts)

    def at(u, v):
        # u = 0 and 1 meet at the front, where the split is.
        a = 2 * math.pi * (split * (.35 + .65 * v) + (1 - 2 * split * (.35 + .65 * v)) * u) + math.pi / 2
        z = z0 + (z1 - z0) * v
        r = flare * v ** 1.25
        wave = 1 + (.012 + .035 * v) * math.sin(a * pleats)
        torn = -tears * (.5 + .5 * math.sin(a * 5 + 1)) * max(0, v - .75) * 4 - drop * v * max(0, -math.sin(a))
        return V((math.cos(a) * (g[0] + off + r) * wave, g[2] + math.sin(a) * (g[1] + off + r) * wave, z + torn))
    rows = 6 if z0 - z1 > .5 else 4
    if hem:
        s.sheet(lambda u, v: at(u, v * .9), seg, rows, .010, w, color=color, mat=mat)
        s.sheet(lambda u, v: at(u, .9 + v * .1) * 1.0 + V((0, 0, 0)), seg, 1, .018, w, color=hem, mat=hem_mat or mat)
    else:
        s.sheet(at, seg, rows, .010, w, color=color, mat=mat)
    s.hang |= set(range(first, len(s.verts)))


def cape(s, z1, width, mat="Trim", color=WHITE, tears=0.0, hem=None, hem_mat=None, collar=True, seg=12):
    """A cloak on the back. The cape bones make it stream and settle."""
    def w(p):
        return blend(-p.z, [(-1.50, "chest"), (-1.40, "cape_1"), (-1.20, "cape_1"), (-1.06, "cape_2"), (-.92, "cape_2"), (-.76, "cape_3"), (-.62, "cape_3"), (-.45, "cape_4"), (9, "cape_4")])

    broad, deep = SH.x / .232, girth(1.45)[1] - .154

    def at(u, v):
        x = (u - .5) * 2
        z = 1.545 + (z1 - 1.545) * v
        half = .205 + (width - .205) * min(1, v * 1.15) ** .8
        fold = .022 * math.sin(u * math.pi * 7) * min(1, v * 2)
        torn = tears * (.5 + .5 * math.sin(u * 23 + 2)) * max(0, v - .8) * 5
        y = -.150 - .035 * min(1, v * 4) - .15 * v + (.10 - .03 * v) * abs(x) ** 2.2 + fold
        return V((x * half * broad, y - deep * (1 - .5 * v), z + torn + .012 * (1 - abs(x)) * (1 - v)))
    body = .93 if hem else 1.0
    s.sheet(lambda u, v: at(u, v * body), seg, 9, .012, w, color=color, mat=mat)
    if hem:
        s.sheet(lambda u, v: at(u, body + v * (1 - body)), seg, 1, .020, w, color=hem, mat=hem_mat or mat)


def belt(s, z=1.045, color=LEATHER, buckle=BRASS, h=.034, off=.020, mat="Detail"):
    wrap(s, [(z - h - .008, off - .008), (z - h, off), (z + h, off), (z + h + .008, off - .008)], "hips", color=color, mat=mat)
    if buckle:
        y = on_body(0, z, off).y
        s.box((0, y + .004, z), (.095, .024, .085), color=buckle, bones="hips", mat="Metal", bevel=.5)
        s.box((0, y + .014, z), (.042, .018, .038), color=DARK_LEATHER, bones="hips")


def rune(s, at, right, up, size, bones_, mat, strokes=None, r=.0075):
    """A carved mark: strokes are lines of points in the mark's own square."""
    for line in strokes or RUNES[0]:
        s.tube([V(at) + V(right) * (x * size) + V(up) * (y * size) for x, y in line], r, bones_, mat=mat, seg=4)


def _vows():
    """The vow marks of the Hollow Courts, moved into a square from -1 to 1. The game reads the same file."""
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "vow-marks.json"), encoding="utf-8") as f:
        return {m["vow"]: [[(2 * x, 2 * y - .92) for x, y in line] for line in m["lines"]] for m in json.load(f)["marks"]}


VOWS = _vows()
RUNES = [VOWS[k] for k in ("Storm", "Stamina", "Might", "Haste")]


def barnacles(s, at, out, r, bones_, n=3):
    """A small cluster of shells growing along `out`."""
    out = V(out).normalized()
    a = out.cross(Z if abs(out.z) < .9 else X).normalized()
    b = out.cross(a)
    for i in range(n):
        t = 2.4 * i
        c = V(at) + (a * math.cos(t) + b * math.sin(t)) * (r * .85 * i ** .5 * 1.1)
        q = r * (1 - .16 * i)
        s.loft([{"at": c + out * (h * q), "rx": k * q, "ry": k * q, "up": a, "bones": bones_, "color": col} for h, k, col in
            ((-.4, 1.15, BONE), (.9, .7, BONE), (.8, .5, (.22, .28, .28)))], seg=6, color=BONE)


def walk(stance, step=.62, contact=.58, lift=.11, bob=.022, roll=5.0, arms=.06):
    """A heavy walk. It suits a speed of step / (contact * its length)."""
    def at(t):
        c1 = math.cos(TAU * t)
        p = plus(stance, {"move": (-.022 * math.sin(TAU * t), .02, -.03 - bob * math.cos(2 * TAU * t)), "hips": (-2, roll * .5 * math.sin(TAU * t), 7 * c1),
            "spine": (0, -roll * .4 * math.sin(TAU * t), -5 * c1), "chest": (-2, -roll * .3 * math.sin(TAU * t), -7 * c1), "head": (0, 0, 5 * c1),
            "reach_r": (0, -arms * c1, 0), "reach_l": (0, arms * c1, 0), "robe_f": (6 + 5 * abs(c1), 0, 0), "robe_b": (-6 - 5 * abs(c1), 0, 0)})
        for n, o in (("r", 0), ("l", .5)):
            u = (t + o) % 1
            if u < contact:
                k = u / contact
                go, z = step * (.5 - k), .05 * max(0, k - .7) / .3
                r = -30 * max(0, k - .65) / .35 + 14 * max(0, .15 - k) / .15
            else:
                k = (u - contact) / (1 - contact)
                go = step * (k * k * (3 - 2 * k) - .5)
                z = .05 * (1 - k) + lift * math.sin(math.pi * k)
                r = -30 * (1 - k) + 14 * k
            p["foot_" + n] = (go, max(z, 0), r, 0)
        return p
    return at


def build_parts(arm, mats, grime=1.0):
    """Turn every part into its own mesh on the skeleton. `grime` is how stained and muddy it all is."""
    total = 0
    same = set(parts) & {b.name for b in arm.data.bones}
    assert not same, f"a part and a bone can't share a name, one would be renamed on export: {same}"
    mats = mats | {k: material(k) for k in KINDS if any(k in sc.mats or k in sc.thin["mats"] for sc in parts.values())}
    only = os.environ.get("PARTS")  # a quick build of a few parts, for trying things out
    for name, sc in parts.items():
        if only and name not in only.split(","):
            continue
        used = [m for m in mats if m in set(sc.mats) | set(sc.thin["mats"])]
        if _reshape:
            sc.verts = _moved(sc.verts, sc.weights, sc.fixed | sc.cut[0])
            sc.thin["verts"] = _moved(sc.thin["verts"], sc.thin["weights"], sc.cut[1])
            if human and name.split("_")[0] in ("outfit", "body") and name != "body_head":
                import flesh
                many = len(sc.verts)
                both = flesh.hug(sc.verts + sc.thin["verts"], sc.weights + sc.thin["weights"], sc.fixed | sc.cut[0] | {many + i for i in sc.cut[1]}, hugs, sc.hang)
                sc.verts, sc.thin["verts"] = both[:many], both[many:]
        me = sc.build(name, arm, {m: mats[m] for m in used}, smooth_angle=32.0, patchy=.018, worn=True, grime=grime)
        n = sum(len(p.vertices) - 2 for p in me.data.polygons)
        total += n
        print(f"{name:24s} triangles {n:6d}  materials {len(used)}")
    print("all parts", total)


# ------------------------------------------------------------------ poses
TAU = 2 * math.pi


def plus(a, b):
    out = dict(a)
    for n, v in b.items():
        w = tuple(a.get(n, (0,) * len(v)))
        w += (0,) * (len(v) - len(w))
        out[n] = tuple(x + y for x, y in zip(w, tuple(v) + (0,) * (len(w) - len(v))))
    return out


def put(a, b):
    """Like plus, but replaces."""
    return {**a, **b}


def twist(z, lean=0.0, drop=0.0, fwd=0.0, head=None):
    """Turn the whole trunk: hips lead, chest goes furthest, eyes stay on the target."""
    return {"move": (0, fwd, -.045 - drop), "hips": (lean * .3, 0, z * .35), "spine": (lean * .3, 0, z * .3), "chest": (lean * .4, 0, z * .35), "neck": (-lean * .4, 0, -z * .35), "head": (-lean * .5, 0, -z * .5 if head is None else head)}
