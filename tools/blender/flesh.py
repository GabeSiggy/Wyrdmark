"""Puts the saved human body (anatomy.py) under the clothes of a class.

The skeleton already has the human's measures (figure.reshape). Here the human is bent into the same
rest pose, so that its skin, hands and face can be worn as they are, and so that clothes and armor can
be pulled onto the real shape of a chest, a shoulder or a calf.
"""
import math

import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

import figure
from anatomy import FINGERS, OURS

V = Vector
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))
# How far each finger joint is bent, in degrees: around a shaft, or open and at ease.
GRIP = {"index": (62, 78, 42), "middle": (68, 80, 45), "ring": (72, 80, 45), "pinky": (74, 78, 42), "thumb": (30, 28, 42)}
OPEN = {"index": (2, 8, 6), "middle": (8, 12, 8), "ring": (14, 16, 10), "pinky": (16, 18, 12), "thumb": (-6, 4, 6)}
_cache = {}


def _turn(a, b):
    return V(a).normalized().rotation_difference(V(b).normalized()).to_matrix()


def _about(axis, deg, at):
    return Matrix.Translation(at) @ Matrix.Rotation(math.radians(deg), 4, axis) @ Matrix.Translation(-V(at))


def hand_frame(n):
    """Along the hand, toward the thumb, and out of the palm, for the human's hand as it is."""
    h = figure.human
    j = {f: V(h.joint[f"{f}_01_{n}"]) for f in FINGERS}
    d = (j["middle"] - V(h.joint["hand_" + n])).normalized()
    side = j["index"] - j["pinky"]
    side = (side - d * side.dot(d)).normalized()
    palm = d.cross(side)
    bend = V(h.tip["middle_03_" + n]) - j["middle"]
    return d, side, palm if (bend - d * bend.dot(d)).dot(palm) > 0 else -palm


def bones_of_hand(n, bend):
    """A matrix for the hand and every finger bone: the fingers bent, the hand laid on our wrist."""
    h = figure.human
    d, side, palm = hand_frame(n)
    sx = 1 if n == "r" else -1
    wrist, at = V(h.joint["hand_" + n]), figure._reshape["hand_" + n][1]
    fore = (at - figure._reshape["fore_" + n][1]).normalized()
    if bend is OPEN:  # an open hand points forward at rest, palm down
        to = (Y, -X * sx, -Z)
    else:
        to = (fore, None, None)
        s = (Y - fore * Y.dot(fore)).normalized()
        out = fore.cross(s)
        to = (fore, s, out if out.x * sx < 0 else -out)
    a, b = Matrix((d, side, palm)).transposed(), Matrix(to).transposed()
    lay = Matrix.Translation(at) @ (b @ a.inverted()).to_4x4() @ Matrix.Translation(-wrist)
    out = {"hand_" + n: lay}
    for f in FINGERS:
        now = Matrix.Identity(4)
        aim = palm if f != "thumb" else (palm - side * .55).normalized()
        for k in range(3):
            name = f"{f}_0{k + 1}_{n}"
            a, b = V(h.joint[name]), V(h.tip[name])
            now = now @ _about((b - a).cross(aim).normalized(), bend[f][k], a)
            out[name] = lay @ now
    return out


def grip_point(n):
    """The middle of a closed fist."""
    h, m = figure.human, bones_of_hand(n, GRIP)
    spots = []
    for f in ("index", "middle", "ring", "pinky"):
        for k in (1, 2, 3):
            spots.append(m[f"{f}_0{k}_{n}"] @ V(h.joint[f"{f}_0{k}_{n}"]))
        spots.append(m[f"{f}_03_{n}"] @ V(h.tip[f"{f}_03_{n}"]))
    return sum(spots, V((0, 0, 0))) / len(spots)


def fitted(open_hands=()):
    """The human in our rest pose: points, and for each point our bones and how much they pull."""
    key = tuple(open_hands)
    if key in _cache:
        return _cache[key]
    h = figure.human
    r = figure._reshape
    base = V(h.joint["thigh_r"])
    base.x, base.y = 0, h.joint["pelvis"][1]
    trunk = Matrix.Translation(r["hips"][1] - base)
    m = {}
    for b in h.bones:
        part, n = (b[:-2], b[-1]) if b[-2:] in ("_l", "_r") else (b, "")
        if part in ("upperarm", "lowerarm", "thigh", "calf"):
            nxt = {"upperarm": "lowerarm_", "lowerarm": "hand_", "thigh": "calf_", "calf": "foot_"}[part] + n
            a, c = V(h.joint[b]), V(h.joint[nxt])
            a2, c2 = r[OURS[part] + n][1], r[OURS[nxt[:-2]] + n][1]
            m[b] = Matrix.Translation(a2) @ (_turn(c - a, c2 - a2) * 1.0).to_4x4() @ Matrix.Translation(-a)
        elif part in ("foot", "ball"):
            m[b] = Matrix.Translation(r["foot_" + n][1] - V(h.joint["foot_" + n]))
        elif part == "hand":
            m |= bones_of_hand(n, OPEN if n in open_hands else GRIP)
        elif part.split("_")[0] not in FINGERS:
            m[b] = trunk
    stack = np.array([np.array(m[b]) for b in h.bones])
    p = np.c_[h.points, np.ones(len(h.points))]
    blended = np.einsum("vb,bij->vij", h.weights, stack)
    points = np.einsum("vij,vj->vi", blended, p)[:, :3]
    # The forearm rolls with the hand, a little more toward the wrist.
    pull = []
    ours = []
    for b in h.bones:
        part, n = (b[:-2], b[-1]) if b[-2:] in ("_l", "_r") else (b, "")
        f = part.split("_")[0]
        if f in FINGERS:
            ours.append(("thumb_" if f == "thumb" else "claw_") + n if n in open_hands else "hand_" + n)
        else:
            o = OURS.get(part)
            ours.append(o + n if o and o.endswith("_") else o or "hips")
    for row in h.weights:
        w = {}
        for i in np.nonzero(row > .02)[0]:
            w[ours[i]] = w.get(ours[i], 0) + float(row[i])
        pull.append(w)
    _cache[key] = (points, pull)
    return _cache[key]


def wear(s, keep, mat, color=(1, 1, 1), open_hands=(), puff=0.0, eyes=False, shape=None):
    """Add the human's own skin to a part. `keep(pull, point)` picks the points; `color` may be a
    function of a point. `puff` metres thicker makes a glove of it.
    `shape` moves each point a last bit, for wrinkles. `eyes` takes the eyeballs instead of the skin."""
    h = figure.human
    points, pull = fitted(open_hands)
    take = np.array([keep(w, p) for w, p in zip(pull, points)])
    if puff:
        import bpy
        me = bpy.data.meshes.new("puff")
        me.from_pydata(points.tolist(), [], [list(dict.fromkeys(f)) for f in h.faces.tolist()])
        points = points + np.array([v.normal for v in me.vertices]) * puff
        bpy.data.meshes.remove(me)
    ids = {}
    for f in h.faces.tolist():
        f = list(dict.fromkeys(f))
        if not all(take[v] for v in f) or h.eyes[f[0]] != eyes:
            continue
        for v in f:
            if v not in ids:
                ids[v] = s.point(shape(V(points[v])) if shape else V(points[v]), pull[v])
                s.fixed.add(ids[v])
        mid = points[f].mean(0)
        s.face([ids[v] for v in f], color(mid) if callable(color) else color, mat)


def finger_plates(s, colors, r=.0125):
    """Small overlapping plates along every finger, and one over the back of the hand."""
    h = figure.human
    for n in "rl":
        m, first = bones_of_hand(n, GRIP), len(s.verts)
        d, side, palm = hand_frame(n)
        lay = m["hand_" + n]
        for f in FINGERS:
            for k in (1, 2, 3):
                name = f"{f}_0{k}_{n}"
                a, b = m[name] @ V(h.joint[name]), m[name] @ V(h.tip[name])
                turned = m[name].to_3x3()
                up = (turned @ -palm).normalized()
                along, q = b - a, r * (1.12, 1.0, .88)[k - 1] * (.86 if f == "pinky" else 1)
                s.loft([{"at": a + along * t + up * .0015, "rx": q * w, "ry": q * w, "up": up, "bones": "hand_" + n, "color": colors[c]} for t, w, c in
                    ((-.10, 1.10, 1), (-.04, 1.24, 1), (.12, 1.20, 0), (.80, 1.02, 0), (.86, .90, 0))], seg=8, mat="Plate")
        wrist, knuckle = V(h.joint["hand_" + n]), V(h.joint["middle_01_" + n])

        def back(u, v):
            at = wrist.lerp(knuckle, .20 + .74 * v) + side * ((u - .5) * (.070 + .020 * v)) - palm * (.0195 - .034 * abs(u - .5) ** 1.6 + .004 * v)
            return lay @ at
        s.sheet(back, 6, 4, .004, "hand_" + n, mat="Plate", color=colors[0])
        s.fixed |= set(range(first, len(s.verts)))


# ------------------------------------------------------------------ clothes that follow the body
TRUNK = ("hips", "spine", "chest")
LIMBS = {"upper_": ("upperarm", "fore_"), "fore_": ("lowerarm", "hand_"), "thigh_": ("thigh", "shin_"), "shin_": ("calf", "foot_")}
STEPS, AROUND = 14, 32


def _spin(p, a, axis, front, side):
    q = p - a
    t = q @ axis
    f, s_ = q @ front, q @ side
    return t, np.hypot(f, s_), np.arctan2(s_, f)


def _frame(a, b, trunk=False):
    axis = (b - a) / np.linalg.norm(b - a)
    front = np.array((0, 1.0, 0)) - axis * axis[1]
    front /= np.linalg.norm(front)
    return axis, front, np.cross(axis, front)


def _soft(t, times, wrap):
    for _ in range(times):
        up = np.vstack((t[:1], t, t[-1:]))
        t = (up[:-2] + 2 * t + up[2:]) / 4
        if wrap:
            t = (np.roll(t, 1, 1) + 2 * t + np.roll(t, -1, 1)) / 4
    return t


def _fill(t):
    """Fill gaps with the nearest row, then the nearest angle."""
    t = t.copy()
    for _ in range(max(t.shape)):
        gap = np.isnan(t)
        if not gap.any():
            break
        up = np.vstack((t[1:], t[-1:]))
        down = np.vstack((t[:1], t[:-1]))
        near = np.stack((up, down, np.roll(t, 1, 1), np.roll(t, -1, 1)))
        ok = ~np.isnan(near)
        mean = np.where(ok.any(0), np.where(ok, near, 0).sum(0) / np.maximum(ok.sum(0), 1), np.nan)
        t[gap] = mean[gap]
    return t


def _axes(limbs):
    r = figure._reshape
    out = {}
    hips, neck = np.array(r["hips"][1]), np.array(r["neck"][1])
    middle = (np.array(r["spine"][1]) + np.array(r["chest"][1])) / 2
    a, b = np.array((0, middle[1] * .5, hips[2] - .06)), np.array((0, middle[1] * .5, neck[2] - .01))
    out["trunk"] = (a, b, TRUNK)
    for o in limbs:
        for n in "rl":
            out[o + n] = (np.array(r[o + n][1]), np.array(r[LIMBS[o][1] + n][1]), (o + n,))
    return out


def _skin(limbs):
    """How far the human's skin is from the middle of each limb, by place and angle."""
    if "skin" in _cache:
        return _cache["skin"]
    h = figure.human
    points, pull = fitted()
    main = [max(w, key=w.get) for w in pull]
    out = {}
    for name, (a, b, bones) in _axes(limbs).items():
        near = {"trunk": ("hips", "spine", "chest", "neck")}.get(name)
        faces = []
        for f in h.faces.tolist():
            f = list(dict.fromkeys(f))
            m = main[f[0]]
            if (m in near) if near else (m in bones or (m[:-1] + "_" if False else m) in ("chest", "hips") or m[-2:] == name[-2:]):
                faces.append(f)
        tree = BVHTree.FromPolygons(points.tolist(), faces)
        axis, front, side = _frame(a, b)
        long = np.linalg.norm(b - a)
        table = np.full((STEPS, AROUND), np.nan)
        for i in range(STEPS):
            c = a + axis * long * i / (STEPS - 1)
            for k in range(AROUND):
                t = 2 * math.pi * k / AROUND
                d = front * math.cos(t) + side * math.sin(t)
                hit = tree.ray_cast(V(c), V(d), .32 if name == "trunk" else .16)
                if hit[0] is not None:
                    table[i, k] = hit[3]
        out[name] = _soft(_fill(table), 1, True)
    _cache["skin"] = out
    return out


def hug(points, pull, fixed, limbs, hang=(), gap=.012):
    """Move the points of a garment so that its inner layer lies on the human's skin. Layers above it
    move along, and cloth that hangs free stays where it is."""
    p = np.array([tuple(q) for q in points])
    move = np.zeros_like(p)
    skin = _skin(limbs)
    skirt = np.zeros(len(p), dtype=bool)
    skirt[list(hang)] = True
    free = np.array([i not in fixed for i in range(len(p))])
    for name, (a, b, bones) in _axes(limbs).items():
        w = np.array([sum(v for k, v in q.items() if k in bones) / max(1e-9, sum(q.values())) for q in pull]) * free
        if name == "trunk":  # a skirt hangs from the belt, so its top has to move as the belt does
            legs = np.array([sum(v for k, v in q.items() if k[:5] in ("hips", "thigh", "robe_")) / max(1e-9, sum(q.values())) for q in pull]) * free
            w = np.maximum(w, legs * np.clip((p[:, 2] - a[2] + .10) / .10, 0, 1))
            low = p[skirt, 2].min() if skirt.any() else 0
            fall = np.clip((p[:, 2] - low) / (a[2] + .10 - low), 0, 1)
            w[skirt] = (fall ** 2.2)[skirt]  # and it soon falls free
        elif name[:5] == "thigh":
            w = w * np.clip((a[2] - .02 - p[:, 2]) / .10, 0, 1) * ~skirt
        use = np.nonzero(w > .01)[0]
        if len(use) < 12:
            continue
        axis, front, side = _frame(a, b)
        long = np.linalg.norm(b - a)
        t, r, turn = _spin(p[use], a, axis, front, side)
        row = np.clip(t / long, 0, 1) * (STEPS - 1)
        col = (turn / (2 * math.pi) * AROUND) % AROUND
        # The inner layer: the closest cloth at each place.
        inner = np.full((STEPS, AROUND), np.nan)
        wide = 2 if name == "trunk" else AROUND
        solid = (w[use] > .4) & (t > -.03 * long) & (t < 1.03 * long)
        for i in range(STEPS):
            there = solid & (abs(row - i) < .8)
            for k in range(AROUND):
                off = abs((col - k + AROUND / 2) % AROUND - AROUND / 2)
                q = r[there & (off <= wide)]
                if len(q) >= 4:
                    inner[i, k] = np.percentile(q, 8)
        if np.isnan(inner).all():
            continue
        inner = _soft(_fill(inner), 2, True)
        change = _soft(np.clip(skin[name] + gap - inner, -.075, .045), 1, True)

        def look(table):
            i0, k0 = np.floor(row).astype(int), np.floor(col).astype(int) % AROUND
            i1, k1 = np.minimum(i0 + 1, STEPS - 1), (k0 + 1) % AROUND
            u, v = row - i0, col - np.floor(col)
            return (table[i0, k0] * (1 - u) + table[i1, k0] * u) * (1 - v) + (table[i0, k1] * (1 - u) + table[i1, k1] * u) * v
        far = np.clip((r - look(inner) - .05) / .13, 0, 1) * ~skirt[use]
        k = look(change) * (1 - far * far * (3 - 2 * far))
        k = np.maximum(k, -r * .8)
        d = (p[use] - a) - np.outer(t, axis)
        d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-6)
        move[use] += d * (k * w[use])[:, None]
    return [V(q) for q in p + move]
