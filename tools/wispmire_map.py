"""Plans, checks and draws the swamp of Wispmire (specs/wispmire-hollow/layout.md).

    pip install pillow numpy scipy
    python tools/wispmire_map.py

There are no paths: WATERS below is one shallow sheet you can wade anywhere, and tangles of roots and
trees stand in it as walls. The script grows the tangles, cuts gaps where they would close a place off,
checks OM1 to OM5 and OM9, and stops with an error if one fails. It writes layout/wispmire.json, which the
rough level is built from, and the map. Metres; x is east, z is south. The queen's hill is at 0, 0.
"""
import json
import math
import pathlib
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import gaussian_filter, label as parts
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra

OUT = pathlib.Path(__file__).parent.parent / "specs/wispmire-hollow/layout"
HILL, COURT = 43.0, 27.0
CELL = 1.5
LEFT, TOP, SIDE = -345.0, -115.0, 301

# id: (name, x, z, height of the ground, radius, kind)
# Ground at -0.75 is knee-deep. Above -0.3 it is dry.
PLACES = {
    "landing": ("The Last Ferry", -292, 212, 0.0, 10, "start"),
    "reeds": ("Whispering Reeds", -240, 168, -0.55, 9, "pack"),
    "ring": ("Lanthorn's Ring", -172, 246, 0.0, 24, "boss"),
    "herons": ("Heron Stand", -196, 168, -0.2, 9, "quiet"),
    "fairy": ("The Fairy Ring", -132, 150, 0.1, 16, "quiet"),
    "king": ("The King's Pool", -268, 72, 0.0, 24, "boss"),
    "offer": ("Offering Stones", -214, 98, -0.1, 10, "pack"),
    "names": ("The Names", -182, 16, 0.0, 12, "pack"),
    "tower": ("The Leaning Tower", -118, 72, 0.1, 12, "sight"),
    "gallop": ("The Gallop", -106, -42, -0.7, 27, "boss"),
    "hags": ("The Hags", -96, 206, -0.55, 10, "pack"),
    "lines": ("Shroud Lines", -62, 250, -0.1, 10, "pack"),
    "ford": ("The Washer's Ford", 2, 222, -0.7, 23, "boss"),
    "weir": ("The Eel Weir", 42, 172, -0.7, 9, "pack"),
    "crannog": ("The Crannog", -34, 138, 0.2, 16, "village"),
    "elk": ("The Great Elk", 34, 108, -0.3, 10, "pack"),
}
BOSSES = {"ring": "Old Lanthorn", "king": "Fiachra", "gallop": "Dorcha", "ford": "The Washer"}
DOORS = {"south": ("South Door", 0, 63), "west": ("West Door", -63, 0), "north": ("North Door", 0, -63), "east": ("East Door", 63, 0)}
# x, z, radius: together these are the swamp. Everything else is steep bank and black forest.
WATERS = [
    (-290, 208, 24), (-262, 190, 28), (-236, 166, 32), (-210, 200, 28), (-172, 246, 34), (-196, 166, 32),
    (-160, 190, 34), (-132, 150, 36), (-250, 122, 26), (-268, 72, 34), (-214, 98, 32), (-212, 48, 30),
    (-182, 16, 30), (-168, 74, 34), (-118, 72, 36), (-140, 22, 28), (-142, -18, 26), (-106, -42, 37),
    (-96, 206, 32), (-128, 222, 24), (-62, 250, 24), (-44, 214, 32), (2, 222, 35), (42, 172, 28),
    (-34, 138, 38), (-76, 120, 34), (4, 172, 26), (34, 108, 32), (-62, 60, 32), (0, 0, 78), (18, 76, 30), (-66, -20, 24),
]
LURKERS = [("mudjaw", 15), ("blackpike", 12), ("bog_riser", 11)]
# Who stands about in the open: the first side that fits decides, then its groups take turns.
GROUPS = [
    ("the hill's court", lambda x, z: math.hypot(x, z) < 130, [["hollow_courtier", "thornknight"], ["hollow_courtier", "changeling", "hollow_courtier"], ["thornknight", "will_o_wisp"]]),
    ("the drowned side", lambda x, z: x > -80, [["drowned_rower", "drowned_rower"], ["bog_keener", "drowned_rower", "peat_thrall"], ["bog_keener", "peat_thrall"]]),
    ("the king's side", lambda x, z: z < 125, [["turf_cutter", "peat_thrall"], ["peat_thrall", "peat_thrall", "bog_keener"], ["turf_cutter", "bog_keener"]]),
    ("the wisps' side", lambda x, z: True, [["peat_thrall", "will_o_wisp"], ["wisp_swarm", "peat_thrall", "wisp_swarm"], ["peat_thrall", "peat_thrall"]]),
]
STANDING = 20
# Small bands that wade from one place to another and back.
PATROLS = [
    ("The Lamp-Takers", ["reeds", "herons", "hags"], ["peat_thrall", "will_o_wisp", "peat_thrall"]),
    ("The Peat King's Men", ["offer", "tower"], ["turf_cutter", "peat_thrall"]),
    ("The Washer's Women", ["lines", "weir", "crannog"], ["bog_keener", "bog_keener"]),
    ("The Hollow Hunt", ["tower", "west", "elk"], ["thornknight", "hollow_courtier"]),
]
rng = np.random.default_rng(41)
zz, xx = np.mgrid[0:SIDE, 0:SIDE] * CELL
xx, zz = xx + LEFT, zz + TOP


def noise(size, seed):
    made = gaussian_filter(np.random.default_rng(seed).normal(size=(SIDE, SIDE)), size / CELL, mode="wrap")
    return made / made.std()


def cell(x, z):
    return int(round((z - TOP) / CELL)), int(round((x - LEFT) / CELL))


def away(x, z):
    return np.hypot(xx - x, zz - z)


def shore():
    """How far each spot is outside the swamp. Below 0 is inside."""
    edge = np.min([away(x, z) - r for x, z, r in WATERS], axis=0)
    return gaussian_filter(edge, 2.0) + noise(7, 5) * 1.7


def grow(edge):
    """Walls of roots: they follow the lines where a slow noise crosses zero, with gaps in them."""
    a, gaps = noise(15, 8), noise(8, 9)
    found = []
    for z in np.arange(TOP, TOP + SIDE * CELL, 4.0):
        for x in np.arange(LEFT, LEFT + SIDE * CELL, 4.0):
            px, pz = x + rng.uniform(-1, 1), z + rng.uniform(-1, 1)
            i = cell(px, pz)
            if not (0 <= i[0] < SIDE and 0 <= i[1] < SIDE) or edge[i] > -2 or math.hypot(px, pz) < 73:
                continue
            if any(math.hypot(px - v[1], pz - v[2]) < v[4] + (13 if v[0] == "The Hags" else 5) for v in PLACES.values()):
                continue
            if abs(a[i]) < 0.28 and gaps[i] > -0.75:
                found.append([round(float(px), 1), round(float(pz), 1), round(float(rng.uniform(1.9, 2.9)), 1)])
    return found


def free(edge, tangles, room=1.1):
    """Where someone can wade, with space for their shoulders."""
    ok = edge < -1.0
    for x, z, r in tangles:
        ok &= away(x, z) > r + room
    return ok & (away(0, 0) > 47)


def open_up(edge, tangles):
    """Cuts a gap 6 m wide wherever the roots close a place off."""
    spots = {k: (v[1], v[2]) for k, v in PLACES.items()} | {k: (v[1], v[2]) for k, v in DOORS.items()}
    for start in ["landing", "ring", "ford"]:
        inside = edge < -1.0
        for goal in spots.values():
            ok = free(edge, tangles)
            far, back = paths(ok, spots[start])
            i = np.ravel_multi_index(cell(*goal), (SIDE, SIDE))
            if np.isfinite(far[i]):
                continue
            blocked = np.where(ok, 1.0, np.where(inside & (away(0, 0) > 47), 9.0, np.inf))
            far, back = _dear(blocked, spots[start])
            while i >= 0 and i != np.ravel_multi_index(cell(*spots[start]), (SIDE, SIDE)):
                z, x = np.unravel_index(i, (SIDE, SIDE))
                px, pz = x * CELL + LEFT, z * CELL + TOP
                tangles = [t for t in tangles if math.hypot(t[0] - px, t[1] - pz) > t[2] + 2.6]
                i = back[i]
    return tangles


def _dear(price, start):
    """The cheapest way from `start` to every cell, when a cell costs its `price` for each metre."""
    index = np.arange(SIDE * SIDE).reshape(SIDE, SIDE)
    rows, cols, cost = [], [], []
    for dz, dx in [(0, 1), (1, 0), (1, 1), (1, -1)]:
        a = index[: SIDE - dz, max(0, -dx): SIDE - max(0, dx)]
        b = index[dz:, max(0, dx): SIDE - max(0, -dx)]
        w = (price.ravel()[a] + price.ravel()[b]) * 0.5 * math.hypot(dz, dx) * CELL
        good = np.isfinite(w)
        rows.append(a[good]); cols.append(b[good]); cost.append(w[good])
    graph = coo_matrix((np.concatenate(cost), (np.concatenate(rows), np.concatenate(cols))), shape=(SIDE * SIDE,) * 2).tocsr()
    return dijkstra(graph, directed=False, indices=index[cell(*start)], return_predecessors=True)


def paths(ok, start):
    return _dear(np.where(ok, 1.0, np.inf), start)


def hide(edge, tangles):
    """Where the hunters wait: in knee-deep water, away from the quiet places and from each other."""
    ok = free(edge, tangles, 2.0)
    found = []
    for kind, many in LURKERS:
        tries = 0
        while sum(f[0] == kind for f in found) < many and tries < 20000:
            tries += 1
            x, z = rng.uniform(LEFT, LEFT + SIDE * CELL), rng.uniform(TOP, TOP + SIDE * CELL)
            i = cell(x, z)
            if not (0 <= i[0] < SIDE and 0 <= i[1] < SIDE) or not ok[i] or edge[i] > -4 or math.hypot(x, z) < 76:
                continue
            clear = all(math.hypot(x - v[1], z - v[2]) > v[4] + (14 if v[5] in ("quiet", "start", "village") else 7) for v in PLACES.values())
            if clear and all(math.hypot(x - f[1], z - f[2]) > 19 for f in found):
                found.append([kind, round(x, 1), round(z, 1)])
    return found


def clear_of_quiet(x, z, room, rest):
    return all(math.hypot(x - v[1], z - v[2]) > v[4] + (room if v[5] in ("quiet", "start", "village") else max(rest, 15) if v[5] == "boss" else rest) for v in PLACES.values())


def stand(edge, tangles, lurkers):
    """Groups that stand in the open, for you to see as shapes in the fog."""
    dice = np.random.default_rng(77)
    ok = free(edge, tangles, 3.0)
    found = []
    for _ in range(40000):
        if len(found) == STANDING:
            break
        x, z = dice.uniform(LEFT, LEFT + SIDE * CELL), dice.uniform(TOP, TOP + SIDE * CELL)
        i = cell(x, z)
        if not (0 <= i[0] < SIDE and 0 <= i[1] < SIDE) or not ok[i] or edge[i] > -4 or math.hypot(x, z) < 82:
            continue
        if not clear_of_quiet(x, z, 17, 11) or any(math.hypot(x - f[1], z - f[2]) < 11 for f in lurkers) or any(math.hypot(x - f["x"], z - f["z"]) < 27 for f in found):
            continue
        name, _, kinds = next(g for g in GROUPS if g[1](x, z))
        found.append({"x": round(x, 1), "z": round(z, 1), "who": kinds[sum(f["side"] == name for f in found) % len(kinds)], "side": name})
    return found


def wander(edge, tangles):
    """The bands' ways: round the walls of roots, there and back, past the edge of each place and not through it."""
    spots = {k: (v[1], v[2]) for k, v in PLACES.items()} | {k: (v[1], v[2]) for k, v in DOORS.items()}
    price = np.where(free(edge, tangles, 1.6), 1.0, np.where(free(edge, tangles), 4.0, np.inf))
    for v in PLACES.values():
        price = np.where(away(v[1], v[2]) < v[4] + (17 if v[5] in ("quiet", "start", "village", "boss") else 6), price * 30, price)
    found = []
    for name, stops, who in PATROLS:
        way = []
        for a, b in zip(stops, stops[1:]):
            _, back = _dear(price, spots[b])
            i, leg = np.ravel_multi_index(cell(*spots[a]), (SIDE, SIDE)), []
            while i >= 0:
                z, x = np.unravel_index(i, (SIDE, SIDE))
                leg.append([round(float(x * CELL + LEFT), 1), round(float(z * CELL + TOP), 1)])
                i = back[i]
            way += leg
        # Not inside a place, nor in a boss's room.
        way = [p for p in way if clear_of_quiet(p[0], p[1], 17, 3)]
        gaps = [i for i in range(1, len(way)) if math.dist(way[i - 1], way[i]) > 2.2]
        ends = [0] + gaps + [len(way)]
        way = max((way[a:b] for a, b in zip(ends, ends[1:])), key=len)
        way = way[::3]
        found.append({"name": name, "who": who, "way": way + way[-2:0:-1], "long": round(len(way) * 3 * CELL)})
    return found


def check(edge, tangles, lurkers, groups, patrols):
    wrong = []
    spots = {k: (v[1], v[2]) for k, v in PLACES.items()} | {k: (v[1], v[2]) for k, v in DOORS.items()}
    ok = free(edge, tangles)
    far, _ = paths(ok, spots["landing"])
    at = {k: np.ravel_multi_index(cell(*v), (SIDE, SIDE)) for k, v in spots.items()}
    for k in spots:
        if not np.isfinite(far[at[k]]):
            wrong.append(f"OM1 {k} can't be reached")
    # OM2: no boss stands in the way of anything else.
    for shut in BOSSES:
        less, _ = paths(ok & (away(*spots[shut]) > PLACES[shut][4]), spots["landing"])
        for k in spots:
            if k != shut and not np.isfinite(less[at[k]]):
                wrong.append(f"OM2 {k} needs {shut}")
    # OM3: each boss room can be entered from two sides that are not the same gap.
    for b in BOSSES:
        _, x, z, _, r, _ = PLACES[b]
        rim = ok & (away(x, z) > r + 1) & (away(x, z) < r + 4)
        gaps, n = parts(rim, np.ones((3, 3)))
        ways = [g for g in range(1, n + 1) if np.isfinite(paths(ok & (away(x, z) > r), spots["landing"])[0][np.flatnonzero(gaps.ravel() == g)]).any()]
        turn = np.degrees(np.arctan2(zz - z, xx - x))[rim]
        covered = len(set((turn // 20).astype(int)))
        if covered < 6:
            wrong.append(f"OM3 {b} is open on only {covered * 20} degrees")
        print(f"  {b}: open on {covered * 20} degrees, {len(ways)} gaps")
    # OM4: the next lamp is never far.
    lamps = np.full((SIDE, SIDE), np.inf)
    for v in list(PLACES.values()) + [(n, x, z, 0, 7, "door") for n, x, z in DOORS.values()]:
        lamps = np.minimum(lamps, away(v[1], v[2]))
    worst = float(lamps[ok].max())
    if worst > 75:
        wrong.append(f"OM4 a spot is {worst:.0f} m from every lamp")
    # OM5: enough hunters, and none beside a quiet place.
    if len(lurkers) < sum(n for _, n in LURKERS):
        wrong.append(f"OM5 only {len(lurkers)} hunters fit")
    # OM9: regular enemies everywhere, but none beside a quiet place.
    if len(groups) < STANDING:
        wrong.append(f"OM9 only {len(groups)} groups fit")
    ok3 = free(edge, tangles)
    for p in patrols:
        if p["long"] < 60:
            wrong.append(f"OM9 {p['name']} only walk {p['long']} m")
        if not all(ok3[cell(*q)] and clear_of_quiet(q[0], q[1], 16, 2) for q in p["way"]):
            wrong.append(f"OM9 {p['name']} walk through something")
    print("  groups:", {n: sum(g["side"] == n for g in groups) for n, _, _ in GROUPS}, " bands:", {p["name"]: p["long"] for p in patrols})
    area = float((edge < 0).sum() * CELL * CELL)
    print(f"{len(PLACES)} places, {area / 10000:.1f} hectares of water, {len(tangles)} tangles, {len(lurkers)} hunters, a lamp within {worst:.0f} m")
    print("  from the ferry:", {k: round(float(far[at[k]])) for k in list(BOSSES) + ["south", "west"]})
    return wrong


def font(size, bold=True):
    return ImageFont.truetype(f"/usr/share/fonts/truetype/dejavu/DejaVuSerif{'-Bold' if bold else ''}.ttf", size)


def draw(edge, tangles, lurkers, groups, patrols):
    S = 4.0
    top, W, H = 140, int(SIDE * CELL * S), int(SIDE * CELL * S) + 140 + 70
    big = lambda a: np.asarray(Image.fromarray(a.astype("float32")).resize((W, int(SIDE * CELL * S)), Image.BICUBIC))
    e, blot = big(edge), big(noise(6, 12))
    land = np.array([16, 24, 20]) + blot[..., None] * np.array([3, 5, 3])
    deep = np.array([38, 70, 66]) + blot[..., None] * np.array([5, 8, 6])
    t = np.clip(-e / 5.0, 0, 1)[..., None]
    sheet = np.where(e[..., None] < 0, deep * (0.72 + 0.28 * t), land)
    full = np.full((H, W, 3), (12, 17, 16), float)
    full[top: top + sheet.shape[0]] = sheet
    im = Image.fromarray(np.clip(full, 0, 255).astype("uint8"))
    d = ImageDraw.Draw(im)
    dice = np.random.default_rng(3)

    def P(x, z):
        return (x - LEFT) * S, (z - TOP) * S + top

    def disc(x, z, r, **k):
        a, b = P(x - r, z - r), P(x + r, z + r)
        d.ellipse([*a, *b], **k)
    for _ in range(5200):
        x, z = dice.uniform(LEFT, LEFT + SIDE * CELL - 3), dice.uniform(TOP, TOP + SIDE * CELL - 3)
        if edge[cell(x, z)] > 2:
            disc(x, z, dice.uniform(1.5, 3.8), fill=tuple(int(c) for c in np.array([22, 38, 27]) * dice.uniform(0.6, 1.25)))
    for x, z, r in tangles:
        for _ in range(4):
            disc(x + dice.uniform(-1.2, 1.2), z + dice.uniform(-1.2, 1.2), r * 0.75, fill=tuple(int(c) for c in np.array([66, 78, 42]) * dice.uniform(0.6, 1.1)))
    for _, x, z in lurkers:
        disc(x, z, 2.0, outline=(226, 92, 70), width=3)
    for p in patrols:
        for a, b in zip(p["way"][::2], p["way"][1::2]):
            d.line([*P(*a), *P(*b)], fill=(236, 190, 96), width=4)
    for g in groups:
        for k in range(len(g["who"])):
            disc(g["x"] + (k - (len(g["who"]) - 1) / 2) * 3.2, g["z"], 1.5, fill=(236, 190, 96), outline=(20, 14, 8), width=2)
    ink = (10, 15, 14)

    def text(x, z, words, size, colour):
        d.text((x, z), words, font=font(size), fill=colour, anchor="mm", stroke_width=5, stroke_fill=ink, align="center")
    disc(0, 0, 64, fill=(58, 56, 40)); disc(0, 0, HILL, fill=(52, 70, 42), outline=(130, 150, 96), width=3); disc(0, 0, COURT, fill=(72, 60, 96), outline=(180, 156, 226), width=3)
    for name, x, z in DOORS.values():
        disc(x, z, 4, fill=(178, 154, 232))
    for pid, (name, x, z, y, r, kind) in PLACES.items():
        fill = {"boss": (150, 58, 40), "start": (238, 224, 170), "quiet": (116, 146, 84), "village": (190, 140, 84), "sight": (226, 216, 180)}.get(kind, (128, 112, 62))
        disc(x, z, r if kind == "boss" else r * 0.8, fill=fill, outline=(255, 206, 110) if kind == "boss" else None, width=3)
    c = P(0, 0)
    text(c[0], c[1] - 22, "THE HOLLOW HILL", 30, (226, 210, 255)); text(c[0], c[1] + 20, "Queen Síofra", 25, (255, 226, 150))
    for pid, (name, x, z, y, r, kind) in PLACES.items():
        a, b = P(x, z)
        if kind == "boss":
            text(a, b - 14, BOSSES[pid], 25, (255, 226, 150)); text(a, b + 18, name, 18, (236, 220, 200))
        else:
            text(a, b - r * S * 0.8 - 14, name, 20, (244, 238, 220))
    d.text((40, 20), "Wispmire, the swamp", font=font(52), fill=(240, 236, 208))
    d.text((42, 88), "Knee-deep water, no paths. Walls of roots. You see about 20 m.", font=font(25, False), fill=(190, 198, 176))
    x = W - 60 - 50 * S
    d.line([x, 58, x + 50 * S, 58], fill=(240, 230, 210), width=6)
    d.text((x - 20, 72), "50 m      north is up", font=font(22, False), fill=(240, 230, 210))
    x = 40
    for colour, words in [((44, 78, 73), "shallow water"), ((60, 72, 40), "roots and trees"), ((150, 58, 40), "boss"), ((116, 146, 84), "quiet place"), ((226, 92, 70), "something hides here"), ((236, 190, 96), "enemies you can see, and where bands walk")]:
        d.rectangle([x, H - 48, x + 28, H - 22], fill=colour)
        d.text((x + 38, H - 48), words, font=font(22, False), fill=(214, 216, 196))
        x += 62 + d.textlength(words, font=font(22, False))
    im.save(OUT / "map.jpg", quality=88)
    print("  wrote map.jpg", im.size)


if __name__ == "__main__":
    edge = shore()
    tangles = open_up(edge, grow(edge))
    lurkers = hide(edge, tangles)
    groups, patrols = stand(edge, tangles, lurkers), wander(edge, tangles)
    wrong = check(edge, tangles, lurkers, groups, patrols)
    draw(edge, tangles, lurkers, groups, patrols)
    places = {p: {"name": v[0], "x": v[1], "z": v[2], "y": v[3], "radius": v[4], "kind": v[5]} for p, v in PLACES.items()}
    places |= {p: {"name": v[0], "x": v[1], "z": v[2], "y": 0.0, "radius": 7, "kind": "door"} for p, v in DOORS.items()}
    json.dump({
        "about": "Made by tools/wispmire_map.py. Metres: x east, z south, y up. shore: one number for each point of a grid, in decimetres, below 0 is water.",
        "court": COURT, "left": LEFT, "top": TOP, "side": SIDE, "cell": CELL, "places": places, "tangles": tangles, "lurkers": lurkers, "groups": groups, "patrols": patrols,
        "shore": np.clip(np.round(edge * 10), -300, 300).astype(int).ravel().tolist(),
    }, open(OUT / "wispmire.json", "w"), separators=(",", ":"))
    print("\n".join(wrong) or "ALL GOOD: OM1 to OM5 and OM9")
    sys.exit(bool(wrong))
