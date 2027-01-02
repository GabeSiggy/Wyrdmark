"""Makes the skins of Glassmere's animals: one smooth body each, with bones, colours and fur direction.

    python tools/glassmere_beasts.py      (needs numpy, scipy and scikit-image)
    godot --headless --path . -s tools/glassmere_beasts.gd

The first step writes build files to tools/out/glassmere_beasts/, the second turns them into
assets/models/glassmere/*.res. Everything is made here from simple shapes: no outside art.
Metres. Every animal faces -Z and stands on y = 0.
"""
import json
from pathlib import Path

import numpy as np
from scipy import ndimage
from skimage import measure

OUT = Path(__file__).resolve().parents[1] / "tools/out/glassmere_beasts"
LEGS = ["fl", "fr", "bl", "br"]


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255.0


def quad(L, H, R, neck, head, muzzle, ear, tail, thick, thin, **c):
    """Points of anything on four legs. L chest to rump, H height of the belly line, R chest radius."""
    y = H + R * 0.75
    bones = {"torso": (None, (0, y, 0))}
    shapes = []  # bone, a, b, radius a, radius b, squash x

    def add(bone, a, b, ra, rb, sx=1.0):
        shapes.append((bone, np.array(a, float), np.array(b, float), ra, rb, sx))

    add("torso", (0, y - R * .02, -L * .36), (0, y + R * .05, -L * .08), R * .98, R * .98, .78)
    add("torso", (0, y + R * .05, -L * .08), (0, y + R * .22, L * .26), R * .95, R * .74, .82)
    add("torso", (0, y + R * .2, L * .24), (0, y + R * .12, L * .4), R * .78, R * .8, .86)
    add("torso", (0, y + R * .55, -L * .34), (0, y + R * .5, -L * .1), R * .42, R * .4, .7)
    n0 = np.array([0, y + R * .4, -L * .43])
    n2 = n0 + np.array(neck)
    n1 = n0 + np.array(neck) * np.array([1, .48, .62])
    bones["neck"] = ("torso", n0)
    add("neck", n0 - np.array([0, R * .2, -R * .2]), n1, R * .62, R * .42, .8)
    add("neck", n1, n2, R * .42, R * .32, .85)
    bones["head"] = ("neck", n2)
    h = n2 + np.array([0, head * .35, -head * .45])
    nose = h + np.array([0, -muzzle * .32, -muzzle])
    add("head", h, h + np.array([0, -head * .1, -head * .5]), head, head * .86, .84)
    add("head", h + np.array([0, -head * .2, -head * .5]), nose, head * .7, head * .36, .82)
    add("head", h + np.array([0, -head * .55, -head * .1]), nose + np.array([0, -head * .25, muzzle * .15]), head * .5, head * .24, .8)
    tip = np.array([0, y + R * .5, L * .5])
    bones["tail"] = ("torso", tip)
    for a, b, ra, rb in tail:
        add("tail", tip + np.array(a), tip + np.array(b), ra, rb)
    for s, side in ((-1, "l"), (1, "r")):
        # Ears: thin leaves.
        root = h + np.array([s * head * .55, head * .7, head * .35])
        add("head", root, root + np.array([s * ear[0], ear[1], ear[2]]) * .55, ear[3] * .55, ear[3], .75)
        add("head", root + np.array([s * ear[0], ear[1], ear[2]]) * .55, root + np.array([s * ear[0], ear[1], ear[2]]), ear[3], .004, .75)
        x = s * R * .5
        front = np.array([x, y - R * .15, -L * .33])
        knee = np.array([x * .96, H * .5, -L * .34])
        bones["leg_f" + side] = ("torso", front)
        bones["shin_f" + side] = ("leg_f" + side, knee)
        add("leg_f" + side, front, (x, H * .8, -L * .31), thick * 1.25, thick * .78, .8)
        add("leg_f" + side, (x, H * .8, -L * .31), knee, thick * .78, thin * 1.45)
        add("shin_f" + side, knee, (x * .95, H * .14, -L * .335), thin * 1.3, thin)
        add("shin_f" + side, (x * .95, H * .14, -L * .335), (x * .95, thin * 1.1, -L * .335 - thin * 1.8), thin * 1.1, thin * 1.25)
        hip = np.array([x * .95, y + R * .05, L * .34])
        hock = np.array([x, H * .52, L * .34 + H * .17])
        bones["leg_b" + side] = ("torso", hip)
        bones["shin_b" + side] = ("leg_b" + side, hock)
        add("leg_b" + side, hip, (x * 1.1, H * .84, L * .26), thick * 1.7, thick * 1.1, .72)
        add("leg_b" + side, (x * 1.1, H * .84, L * .26), hock, thick * 1.1, thin * 1.5, .9)
        add("shin_b" + side, hock, (x, H * .14, L * .34 + H * .12), thin * 1.45, thin)
        add("shin_b" + side, (x, H * .14, L * .34 + H * .12), (x, thin * 1.1, L * .34 + H * .12 - thin * 1.8), thin * 1.1, thin * 1.25)
    eyes = [list(h + np.array([s * head * .68, head * .22, -head * .52])) for s in (-1, 1)]
    return {"bones": bones, "shapes": shapes, "eyes": eyes, "eye": head * .17, "nose": list(nose), "nose_size": head * .3,
            "crown": list(h + np.array([0, head * .75, head * .1])), "y": y, "L": L, "H": H, "R": R, "k": R * .28, **c}


BEASTS = {
    "deer": quad(1.15, .74, .225, (0, .5, -.3), .088, .2, (.1, .1, .03, .038), [((0, 0, 0), (0, -.1, .06), .045, .035)], .078, .021,
                 coat="6f4526", back="4a2d1a", belly="80684c", sock="33231a", rump="b8a486", step=.0125),
    "stag": quad(1.4, .86, .285, (0, .56, -.36), .105, .24, (.11, .1, .03, .042), [((0, 0, 0), (0, -.12, .07), .05, .038)], .097, .026,
                 coat="553420", back="38241a", belly="6b543d", sock="2a1d16", rump="a89272", mane="2f2018", step=.0145),
    "fawn": quad(.66, .5, .125, (0, .27, -.16), .066, .11, (.07, .08, .02, .028), [((0, 0, 0), (0, -.06, .04), .028, .02)], .046, .0145,
                 coat="7d4c2a", back="5a3620", belly="957b5c", sock="4a3324", rump="ddcdb0", spots="d9c6a2", step=.0085),
    "fox": quad(.6, .25, .108, (0, .13, -.13), .066, .13, (.03, .095, .01, .034), [((0, 0, 0), (0, -.05, .16), .035, .062), ((0, -.05, .16), (0, -.1, .36), .062, .066), ((0, -.1, .36), (0, -.1, .5), .066, .012)], .046, .0165,
                coat="8a421b", back="6a3016", belly="a89a84", sock="1e1512", rump="8a421b", tip="ddd2c0", step=.0085),
    "hare": quad(.34, .13, .09, (0, .09, -.055), .05, .055, (.012, .15, .05, .019), [((0, 0, 0), (0, .02, .035), .026, .024)], .05, .0135,
                 coat="5f4a33", back="413324", belly="86765d", sock="6a543c", rump="c9bda6", step=.006),
}


def owl():
    b = {"torso": (None, (0, 0, 0)), "head": ("torso", (0, .4, 0))}
    v = lambda *a: np.array(a, float)
    s = [("torso", v(0, .13, .01), v(0, .3, 0), .115, .125, 1.0), ("torso", v(0, .08, .05), v(0, -.1, .1), .07, .035, 1.3),
         ("torso", v(-.1, .3, .01), v(-.085, .04, .075), .05, .03, .7), ("torso", v(.1, .3, .01), v(.085, .04, .075), .05, .03, .7),
         ("torso", v(-.045, .03, -.05), v(-.045, .0, -.085), .024, .018, 1), ("torso", v(.045, .03, -.05), v(.045, .0, -.085), .024, .018, 1),
         ("head", v(0, .42, 0), v(0, .44, -.01), .115, .11, 1.06),
         ("head", v(-.06, .5, -.04), v(-.085, .565, -.03), .028, .004, 1), ("head", v(.06, .5, -.04), v(.085, .565, -.03), .028, .004, 1),
         ("head", v(0, .435, -.105), v(0, .405, -.135), .016, .005, 1)]
    return {"bones": b, "shapes": s, "eyes": [[-.046, .452, -.1], [.046, .452, -.1]], "eye": .02, "nose": [0, 0, 0], "nose_size": 0, "crown": [0, 0, 0],
            "y": .2, "L": .3, "H": 0, "R": .12, "k": .03, "coat": "5b4632", "back": "3f3024", "belly": "a8926e", "owl": True, "step": .0085}


def distance(p, shape):
    _, a, b, ra, rb, sx = shape
    q = p.copy()
    mid = (a[0] + b[0]) * .5
    q[..., 0] = mid + (q[..., 0] - mid) / sx
    ab = b - a
    t = np.clip(((q - a) @ ab) / max(ab @ ab, 1e-9), 0, 1)
    return (np.linalg.norm(q - a - t[..., None] * ab, axis=-1) - (ra + (rb - ra) * t)) * min(sx, 1)


def soft_min(ds, k):
    m = ds[0]
    for d in ds[1:]:
        h = np.clip(.5 + .5 * (d - m) / k, 0, 1)
        m = m * h + d * (1 - h) - k * h * (1 - h)
    return m


def make(name, b):
    step = b["step"] * 1.3
    ends = np.array([e for s in b["shapes"] for e in (s[1] - max(s[3], s[4]) * 1.3, s[2] - max(s[3], s[4]) * 1.3, s[1] + max(s[3], s[4]) * 1.3, s[2] + max(s[3], s[4]) * 1.3)])
    lo, hi = ends.min(0) - step * 3, ends.max(0) + step * 3
    axes = [np.arange(lo[i], hi[i], step) for i in range(3)]
    grid = np.stack(np.meshgrid(*axes, indexing="ij"), -1)
    # Left and right legs never melt into each other: each side is blended with the body first.
    def body(p):
        mids = [s for s in b["shapes"] if not s[0].startswith(("leg", "shin")) ]
        m = soft_min([distance(p, s) for s in mids], b["k"] * .55)
        for leg in LEGS:
            own = [s for s in b["shapes"] if s[0].endswith("_" + leg)]
            if own:
                d = soft_min([distance(p, s) for s in own], b["k"] * .3)
                h = np.clip(.5 + .5 * (d - m) / (b["k"] * .8), 0, 1)
                m = m * h + d * (1 - h) - b["k"] * .8 * h * (1 - h)
        return m
    field = body(grid)
    v, f, _, _ = measure.marching_cubes(field, 0, spacing=(step,) * 3)
    v += lo
    e = step * .5
    n = np.stack([body(v + np.eye(3)[i] * e) - body(v - np.eye(3)[i] * e) for i in range(3)], -1)
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    # Bones: each point follows the shapes nearest to it.
    ids = list(b["bones"])
    near = np.full((len(v), len(ids)), 9.0)
    flow = np.zeros_like(v)
    best = np.full(len(v), 9.0)
    for s in b["shapes"]:
        d = distance(v, s)
        i = ids.index(s[0])
        near[:, i] = np.minimum(near[:, i], d)
        better = d < best
        best = np.where(better, d, best)
        flow[better] = (s[2] - s[1]) / (np.linalg.norm(s[2] - s[1]) + 1e-9)
    w = np.exp(-(near - near.min(1, keepdims=True)) / (b["R"] * .13))
    order = np.argsort(-w, 1)[:, :4]
    pick = np.take_along_axis(w, order, 1)
    if pick.shape[1] < 4:
        pad = 4 - pick.shape[1]
        pick, order = np.pad(pick, ((0, 0), (0, pad))), np.pad(order, ((0, 0), (0, pad)))
    pick /= pick.sum(1, keepdims=True)
    # Colours: dark along the spine, pale below, each kind's own marks, darker in every fold.
    rng = np.random.default_rng(4)
    noise = ndimage.gaussian_filter(rng.standard_normal((48, 48, 48)), 1.6)
    noise /= noise.std()
    at = lambda scale: ndimage.map_coordinates(noise, ((v * scale) % 47).T, order=1)
    top = np.clip((n[:, 1] + .25) / 1.1 + at(30) * .08, 0, 1)
    c = rgb(b["belly"]) + (rgb(b["coat"]) - rgb(b["belly"])) * np.clip(top * 3.2, 0, 1)[:, None]
    c += (rgb(b["back"]) - c) * (np.clip((n[:, 1] - .55) / .4, 0, 1) * (v[:, 1] > b["y"]))[:, None] * .85
    def paint(mask, color, much=1.0):
        nonlocal c
        m = np.clip(mask, 0, 1)[:, None] * much
        c = c + (rgb(color) - c) * m
    if "owl" in b:
        bars = np.sin(v[:, 1] * 150 + at(40) * 1.1) * .5 + .5
        paint(bars * (v[:, 2] < -.01) * (v[:, 1] < .36), "4a3726", .6)
        paint((at(70) > .9).astype(float), "b39f7c", .5)
        for s in (-1, 1):
            r = np.linalg.norm(v - np.array([s * .046, .45, -.11]), axis=1)
            paint(np.clip((.062 - r) / .012, 0, 1), "a8957a")
            paint(np.clip((.03 - r) / .01, 0, 1), "2c2118")
        paint((v[:, 2] < -.117).astype(float), "3a3026")
    else:
        legs = np.clip((b["H"] * .55 - v[:, 1]) / (b["H"] * .2), 0, 1)
        paint(legs, b["sock"], .9)
        paint(np.clip((v[:, 2] - b["L"] * .47) / .05, 0, 1) * (v[:, 1] > b["H"]), b["rump"])
        muzzle = np.linalg.norm(v - np.array(b["nose"]), axis=1)
        paint(np.clip((b["nose_size"] * 1.5 - muzzle) / (b["nose_size"] * .8), 0, 1), "1b1412")
        throat = (near[:, ids.index("head")] < .01) & (n[:, 1] < -.1)
        paint(throat.astype(float), b["belly"], .8)
        if "mane" in b:
            paint((near[:, ids.index("neck")] < .012) * (.55 + .2 * at(25)), b["mane"])
        if "spots" in b:
            rows = (np.sin(v[:, 2] * 62) * np.sin(v[:, 1] * 74 + np.floor(v[:, 2] * 19.7) * 1.6)) > .72
            paint(rows * (v[:, 1] > b["y"] - .02) * (np.abs(v[:, 2]) < b["L"] * .46), b["spots"])
        if "tip" in b:
            paint(np.clip((v[:, 2] - b["L"] * .5 - .34) / .03, 0, 1), b["tip"])
    c *= (1 + at(22) * .09 + at(60) * .05)[:, None]
    fold = np.clip(body(v + n * b["R"] * .35) / (b["R"] * .35), 0, 1)
    c *= (.5 + .5 * fold)[:, None]
    ground = lambda a: [round(float(x), 5) for x in np.asarray(a).ravel()]
    bones = [{"id": i, "parent": p or "", "at": ground(np.array(a) - (np.array(b["bones"][p][1]) if p else 0))} for i, (p, a) in b["bones"].items()]
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / f"{name}.json").write_text(json.dumps({
        "bones": bones, "points": ground(v), "normals": ground(n), "flow": ground(flow), "colors": ground(np.clip(c, 0, 1)),
        "links": order.ravel().tolist(), "weights": ground(pick), "faces": f[:, ::-1].ravel().tolist(),
        "eyes": [ground(e) for e in b["eyes"]], "eye": b["eye"], "crown": ground(b["crown"])}))
    print(name, len(v), "points", len(f), "triangles")


for name, b in BEASTS.items():
    make(name, b)
make("owl", owl())
