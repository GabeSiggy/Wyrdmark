"""Plans, checks and draws the Glassmere layout (specs/glassmere/layout.md).

    pip install pillow numpy
    python tools/glassmere_map.py

It reads PLACES and WAYS below, bends every way so nothing is straight, then checks GM1 to GM5
and stops with an error if one fails. It writes layout/glassmere.json (for whoever builds the level)
and two maps. Metres; x is east, z is south, y is up. The empty lake is the middle.
"""
import json
import math
import pathlib
import sys
from collections import defaultdict

import numpy as np
from PIL import Image, ImageDraw, ImageFont

OUT = pathlib.Path(__file__).parent.parent / "specs/glassmere/layout"
LAKE = 46.0  # rim of the empty lake

# id: (name, angle in degrees, distance from the lake's middle, height, radius, kind)
# Angles: 0 east, 90 south, 180 west, 270 north.
PLACES = {
    "gate": ("The Arch", 136, 208, 0, 11, "start"),
    "stones": ("Three Stones", 139, 168, 0, 9, "fork"),
    "mile": ("Bent Mile", 114, 158, -2, 7, "fork"),
    "drift": ("Leaf Drift", 155, 124, -2, 10, "pack"),
    "thorn": ("Thorn Walk", 163, 178, 2, 8, "pack"),
    "hart": ("The Rut", 186, 158, 2, 22, "boss"),
    "ford": ("Stag Ford", 197, 108, -1, 8, "pack"),
    "roots": ("Root Hall", 211, 160, 2, 11, "cave"),
    "fall": ("The Hanging Fall", 224, 112, 1, 11, "pack"),
    "nessa": ("The Vane", 242, 160, 10, 21, "boss"),
    "hut": ("Falconer's House", 257, 112, 5, 10, "house"),
    "tree": ("The Listening Tree", 272, 172, 9, 13, "sight"),
    "wall": ("The Split Wall", 288, 118, 4, 8, "pack"),
    "orchard": ("The Last Orchard", 306, 162, 6, 23, "boss"),
    "cider": ("Cider House", 333, 176, 3, 10, "house"),
    "hives": ("Hive Lane", 322, 110, 2, 8, "pack"),
    "burnt": ("Burnt Row", 347, 122, 0, 10, "house"),
    "kiln": ("Ember Court", 10, 166, -5, 21, "boss"),
    "ash": ("Ash Gallery", 33, 172, -8, 11, "cave"),
    "blind": ("Blind Gallery", 27, 112, -7, 9, "cave"),
    "under": ("The Understone", 53, 152, -9, 13, "cave"),
    "wash": ("Washing Place", 62, 104, -5, 9, "pack"),
    "hush": ("Hush", 86, 150, -2, 20, "village"),
    "mill": ("Dry Mill", 101, 106, -4, 10, "house"),
    "s1": ("South-west shore", 140, 74, -3, 6, "shore"),
    "s2": ("West jetty", 183, 72, -3, 6, "jetty"),
    "s3": ("North-west shore", 232, 72, 0, 6, "shore"),
    "s4": ("North jetty", 280, 72, 0, 6, "jetty"),
    "s5": ("North-east shore", 322, 72, 0, 6, "shore"),
    "s6": ("East jetty", 8, 72, -3, 6, "jetty"),
    "s7": ("South jetty", 84, 72, -4, 6, "jetty"),
}

# from, to, kind, how much it bends in metres, which side it bulges to
WAYS = [
    ("gate", "stones", "path", 7, 1), ("gate", "mile", "sunken", 9, 1),
    ("stones", "drift", "sunken", 11, 1), ("stones", "thorn", "thorn", 9, 1),
    ("mile", "hush", "path", 10, 1), ("mile", "mill", "sunken", 9, 1), ("mile", "drift", "cave", 11, 1),
    ("drift", "s1", "path", 8, 1), ("drift", "ford", "sunken", 9, 1),
    ("thorn", "hart", "thorn", 14, -1), ("hart", "ford", "sunken", 7, 1), ("hart", "roots", "cave", 6, 1),
    ("ford", "s2", "creek", 6, -1), ("ford", "fall", "creek", 9, 1), ("roots", "fall", "cave", 8, -1),
    ("roots", "nessa", "ridge", 7, 1), ("fall", "s3", "creek", 7, 1), ("fall", "hut", "path", 8, -1),
    ("nessa", "hut", "ridge", 7, 1), ("nessa", "tree", "ridge", 9, 1), ("hut", "wall", "sunken", 13, -1),
    ("hut", "s4", "path", 8, 1), ("tree", "orchard", "ridge", 9, 1), ("tree", "wall", "path", 7, 1),
    ("wall", "orchard", "path", 5, 1), ("wall", "s4", "sunken", 6, 1), ("wall", "hives", "path", 14, 1),
    ("orchard", "hives", "path", 11, 1), ("orchard", "cider", "sunken", 7, 1), ("hives", "s5", "sunken", 6, 1),
    ("hives", "burnt", "creek", 8, 1), ("cider", "burnt", "path", 7, 1), ("cider", "kiln", "path", 12, 1),
    ("burnt", "kiln", "sunken", 10, 1), ("burnt", "s6", "creek", 8, -1), ("kiln", "blind", "cave", 7, 1),
    ("kiln", "ash", "cave", 5, 1), ("ash", "under", "cave", 9, 1), ("blind", "s6", "sunken", 7, 1),
    ("blind", "wash", "creek", 12, 1), ("blind", "under", "cave", 14, 1), ("under", "hush", "cave", 11, 1),
    ("under", "wash", "cave", 5, -1), ("wash", "hush", "path", 8, 1), ("wash", "s7", "creek", 7, 1),
    ("hush", "mill", "path", 5, -1), ("mill", "s7", "creek", 6, 1), ("mill", "s1", "creek", 11, 1),
    ("s2", "s3", "shore", 5, -1), ("s4", "s5", "shore", 5, -1), ("s1", "s2", "shore", 4, -1), ("s5", "s6", "shore", 5, -1),
]
# kind: (width, colour on the map, name in the legend)
KINDS = {
    "path": (6.5, (214, 150, 74), "leaf path"),
    "sunken": (5.0, (176, 98, 48), "sunken lane, banks 5 to 9 m"),
    "thorn": (5.5, (170, 62, 58), "thorn lane"),
    "ridge": (6.0, (236, 204, 140), "ridge, open to the wind"),
    "creek": (6.0, (88, 168, 168), "creek bed, knee-deep"),
    "cave": (5.5, (120, 104, 128), "cave"),
    "shore": (5.0, (198, 176, 138), "lake shore"),
}
BOSSES = {"hart": "Briar Hart", "nessa": "Nessa of the Gale", "orchard": "Last Orchardist", "kiln": "Hollow Kiln"}
JETTIES = ["s2", "s4", "s6", "s7"]


def at(pid):
    _, angle, far, y, _, _ = PLACES[pid]
    a = math.radians(angle)
    return np.array([math.cos(a) * far, math.sin(a) * far, y], float)


def bend(way, index):
    """A winding line between two places. It starts and ends flat at the rim of each place."""
    a, b, kind, size, side = way
    p, q = at(a)[:2], at(b)[:2]
    run = q - p
    length = np.linalg.norm(run)
    across = np.array([-run[1], run[0]]) / length * side
    t = np.linspace(0, 1, max(24, int(length / 2)))
    turns = max(1, round(length / 48))
    wave = np.sin(np.pi * t) * 0.55 + np.sin(2 * np.pi * turns * t + index) * np.sin(np.pi * t) * 0.75
    flat = p + np.outer(t, run) + np.outer(wave * size, across)
    ya, yb = PLACES[a][3], PLACES[b][3]
    ra, rb = PLACES[a][4] / length, PLACES[b][4] / length
    s = np.clip((t - ra) / max(1e-6, 1 - ra - rb), 0, 1)
    return np.column_stack([flat, ya + (yb - ya) * s * s * (3 - 2 * s)])


def length_of(line):
    return float(np.linalg.norm(np.diff(line, axis=0), axis=1).sum())


def reachable(start, links, skip=-1, closed=()):
    seen, todo = {start}, [start]
    while todo:
        for other, i in links[todo.pop()]:
            if i != skip and other not in seen and other not in closed:
                seen.add(other)
                todo.append(other)
    return seen


def nearest(start, links, lengths):
    best, todo = {start: 0.0}, {start}
    while todo:
        here = min(todo, key=best.get)
        todo.remove(here)
        for other, i in links[here]:
            far = best[here] + lengths[i]
            if far < best.get(other, 1e9):
                best[other] = far
                todo.add(other)
    return best


def check(lines):
    links = defaultdict(list)
    for i, (a, b, *_) in enumerate(WAYS):
        links[a].append((b, i))
        links[b].append((a, i))
    lengths = [length_of(line) for line in lines]
    wrong = []
    # GM1: no way is the only way, except the first steps in from the Arch.
    for i, (a, b, *_) in enumerate(WAYS):
        if "gate" not in (a, b) and len(reachable("gate", links, i)) != len(PLACES):
            wrong.append(f"GM1 only one way: {a} to {b}")
    # GM2: any boss first. Each can be reached with the other three rooms shut, by two ways or more.
    for boss in BOSSES:
        others = [b for b in BOSSES if b != boss]
        if boss not in reachable("gate", links, closed=others):
            wrong.append(f"GM2 {boss} needs another boss first")
        doors = sum(1 for other, _ in links[boss] if other in reachable("gate", links, closed=list(BOSSES)))
        if doors < 2:
            wrong.append(f"GM2 {boss} has {doors} free door")
    # GM3: the ways never touch each other away from the places they share.
    for i in range(len(lines)):
        for j in range(i + 1, len(lines)):
            shared = {*WAYS[i][:2]} & {*WAYS[j][:2]}
            one, two = lines[i][:, :2], lines[j][:, :2]
            for pid in shared:
                clear = PLACES[pid][4] + 7
                one = one[np.linalg.norm(one - at(pid)[:2], axis=1) > clear]
                two = two[np.linalg.norm(two - at(pid)[:2], axis=1) > clear]
            if len(one) and len(two):
                gap = np.linalg.norm(one[:, None] - two[None], axis=2).min()
                need = (KINDS[WAYS[i][2]][0] + KINDS[WAYS[j][2]][0]) / 2 + 2.5
                if gap < need:
                    wrong.append(f"GM3 {WAYS[i][:2]} and {WAYS[j][:2]} are {gap:.1f} m apart, need {need:.1f}")
    for i, line in enumerate(lines):
        for pid in PLACES:
            if pid not in WAYS[i][:2]:
                gap = np.linalg.norm(line[:, :2] - at(pid)[:2], axis=1).min() - PLACES[pid][4]
                if gap < KINDS[WAYS[i][2]][0] / 2 + 2:
                    wrong.append(f"GM3 {WAYS[i][:2]} runs {gap:.1f} m from {pid}")
    # GM4: you can walk everywhere. No slope over 30%.
    steepest = 0.0
    for i, line in enumerate(lines):
        step = np.diff(line, axis=0)
        slope = float((np.abs(step[:, 2]) / np.linalg.norm(step[:, :2], axis=1)).max())
        steepest = max(steepest, slope)
        if slope > 0.30:
            wrong.append(f"GM4 {WAYS[i][:2]} is {slope:.0%} steep")
    # GM5: you never see far along a way. The longest straight look, in metres.
    longest = 0.0
    for i, line in enumerate(lines):
        look_here = 0.0
        half = KINDS[WAYS[i][2]][0] / 2
        # Measured from rim to rim: inside a room you may see right across it.
        for pid in WAYS[i][:2]:
            line = line[np.linalg.norm(line[:, :2] - at(pid)[:2], axis=1) > PLACES[pid][4]]
        for s in range(0, len(line), 3):
            for e in range(len(line) - 1, s + 1, -1):
                look = line[e, :2] - line[s, :2]
                far = np.linalg.norm(look)
                if far <= look_here:
                    break
                off = np.abs(np.cross(np.append(look / far, 0), np.column_stack([line[s:e, :2] - line[s, :2], np.zeros(e - s)]))[:, 2])
                if off.max() < half * 1.5:
                    look_here = far
                    break
        longest = max(longest, look_here)
        if look_here > 55:
            wrong.append(f"GM5 you can see {look_here:.0f} m along {WAYS[i][:2]}")
    walk = nearest("gate", links, lengths)
    print(f"{len(PLACES)} places, {len(WAYS)} ways, {sum(lengths):.0f} m of paths. Steepest {steepest:.0%}, longest look {longest:.0f} m")
    for boss, name in BOSSES.items():
        print(f"  Arch to {name}: {walk[boss]:.0f} m, {len(links[boss])} doors")
    for boss in BOSSES:
        print(f"  {boss} to the others:", {o: round(nearest(boss, links, lengths)[o]) for o in BOSSES if o != boss})
    print("  Arch to Hush:", round(walk["hush"]), "m.  dead ends:", [p for p in PLACES if len(links[p]) < 2])
    by = defaultdict(float)
    for w, l in zip(WAYS, lengths):
        by[w[2]] += l
    print("  by kind:", {k: round(v) for k, v in by.items()})
    return wrong, lengths


def font(size, bold=True):
    return ImageFont.truetype(f"/usr/share/fonts/truetype/dejavu/DejaVuSerif{'-Bold' if bold else ''}.ttf", size)


def draw(lines, name, title, sub, sky):
    """sky: the same map as it hangs overhead, with only what a player can read up there."""
    S, half = 4.6, 226
    W, top = int(half * 2 * S), 150
    H = int((half * 2 - 26) * S) + top + 120
    rng = np.random.default_rng(7)
    ink, paper = ((18, 34, 38), (32, 58, 62)) if sky else ((26, 17, 14), (58, 34, 24))
    im = Image.new("RGB", (W, H), ink)
    d = ImageDraw.Draw(im)

    def P(x, z):
        return (x + half) * S, (z + half - 14) * S + top

    dots = np.vstack([line[:, :2] for line in lines])
    spots = np.vstack([at(p)[:2] for p in PLACES])
    radii = np.array([PLACES[p][4] for p in PLACES])
    # Trees fill everything that isn't a way or a place, out to a ragged edge.
    leaves = [(150, 52, 26), (190, 92, 30), (168, 74, 34), (120, 44, 30), (196, 128, 48)]
    if sky:
        leaves = [(38, 84, 84), (54, 104, 98), (150, 84, 44), (44, 92, 92), (120, 66, 40)]
    for x, z in rng.uniform(-half, half, (9000, 2)):
        far = math.hypot(x, z)
        if far > 212 + 9 * math.sin(math.atan2(z, x) * 7) or far < LAKE + 5:
            continue
        gap = np.hypot(dots[:, 0] - x, dots[:, 1] - z).min()
        room = (np.hypot(spots[:, 0] - x, spots[:, 1] - z) - radii).min()
        r = rng.uniform(1.6, 3.6)
        if gap > 3.4 + r * 0.7 and room > 1 + r * 0.6:
            q = P(x, z)
            c = leaves[rng.integers(len(leaves))]
            shade = rng.uniform(0.35, 0.8)
            d.ellipse([q[0] - r * S, q[1] - r * S, q[0] + r * S, q[1] + r * S], fill=tuple(int(v * shade) for v in c))
    for rim, c in [(LAKE + 3, (90, 74, 58)), (LAKE, (46, 50, 52)), (LAKE - 7, (62, 66, 64)), (LAKE - 16, (78, 80, 74))]:
        if sky:
            c = tuple(int(v * k) for v, k in zip(c, (0.8, 1.5, 1.6)))
        a, b = P(-rim, -rim), P(rim, rim)
        d.ellipse([*a, *b], fill=c)
    for (a, b, kind, *_), line in zip(WAYS, lines):
        wide, c, _ = KINDS[kind]
        if sky:
            c = tuple(int(v * 0.45 + g * 0.3) for v, g in zip(c, (110, 190, 190)))
        points = [P(x, z) for x, z, _ in line]
        for w, tint in [(wide + 2.4, ink), (wide, c)]:
            d.line(points, fill=tint, width=int(w * S), joint="curve")
        if kind == "cave" and not sky:
            for i in range(2, len(points) - 2, 3):
                x, z = points[i]
                d.ellipse([x - 5, z - 5, x + 5, z + 5], fill=(70, 58, 78))
    for jetty in JETTIES:
        p = at(jetty)[:2]
        inward = p / np.linalg.norm(p)
        d.line([P(*p), P(*(inward * (LAKE - 9)))], fill=(150, 118, 78), width=14)
    colours = {"start": (240, 226, 190), "fork": (214, 150, 74), "pack": (206, 138, 66), "cave": (132, 114, 142), "house": (196, 190, 178),
               "village": (196, 190, 178), "sight": (236, 204, 140), "shore": (198, 176, 138), "jetty": (222, 190, 130), "boss": (122, 30, 30)}
    for pid, (_, _, _, _, r, kind) in PLACES.items():
        x, z = P(*at(pid)[:2])
        c = colours[kind]
        if sky:
            c = tuple(int(v * 0.4 + g * 0.35) for v, g in zip(c, (110, 190, 190)))
            if kind == "boss":
                c = (232, 150, 60)
        R = r * S
        d.ellipse([x - R, z - R, x + R, z + R], fill=c, outline=ink, width=4)
        if kind == "boss":
            d.ellipse([x - R + 12, z - R + 12, x + R - 12, z + R - 12], outline=(240, 196, 90), width=4)
        if kind in ("house", "village"):
            homes = [(0, 0)] if kind == "house" else [(-10, -6), (8, -9), (11, 6), (-3, 10), (-13, 7)]
            for hx, hz in homes:
                u = 3.6 * S
                d.rectangle([x + hx * S - u, z + hz * S - u * 0.75, x + hx * S + u, z + hz * S + u * 0.75], fill=(92, 88, 84) if not sky else (60, 96, 96), outline=ink, width=3)
        if kind == "pack" and not sky:
            d.ellipse([x - 8, z - 8, x + 8, z + 8], fill=(140, 30, 26), outline=(20, 8, 6), width=2)
    # Labels last, so nothing covers them.
    def label(x, z, text, size, colour):
        d.text((x, z), text, font=font(size), fill=colour, anchor="mm", stroke_width=5, stroke_fill=ink, align="center", spacing=2)
    c = P(0, 0)
    label(c[0], c[1] - 14, "THE MERE", 46, (250, 226, 170))
    label(c[0], c[1] + 30, "the empty lake" if not sky else "she hangs here, face down", 24, (226, 214, 190))
    for pid, (title_, _, _, y, r, kind) in PLACES.items():
        x, z = P(*at(pid)[:2])
        if kind in ("shore", "jetty") or (sky and kind not in ("boss", "start", "sight", "village")):
            continue
        if kind == "boss":
            label(x, z - 12, BOSSES[pid].replace(" of ", "\nof ") if not sky else "lantern", 27, (255, 226, 150))
            if not sky:
                label(x, z + 38, title_, 20, (236, 214, 190))
        else:
            label(x, z - r * S - 16, title_, 24, (246, 236, 220))
    d.rectangle([0, 0, W, 128], fill=ink)
    d.text((44, 20), title, font=font(54), fill=(248, 232, 204))
    d.text((46, 88), sub, font=font(25, False), fill=(206, 186, 160))
    x = W - 60 - 50 * S
    d.line([x, 58, x + 50 * S, 58], fill=(240, 230, 210), width=6)
    d.text((x, 72), "50 m        north is up", font=font(22, False), fill=(240, 230, 210))
    if not sky:
        d.rectangle([0, H - 112, W, H], fill=ink)
        x, z = 44, H - 98
        for wide, c, words in KINDS.values():
            need = 44 + d.textlength(words, font=font(23, False)) + 34
            if x + need > W - 20:
                x, z = 44, z + 46
            d.rectangle([x, z, x + 32, z + 28], fill=c)
            d.text((x + 42, z), words, font=font(23, False), fill=(226, 210, 188))
            x += need
        d.ellipse([x + 6, z + 6, x + 22, z + 22], fill=(140, 30, 26), outline=(250, 200, 180), width=2)
        d.text((x + 34, z), "enemies", font=font(23, False), fill=(226, 210, 188))
    im.save(OUT / name, quality=88)
    print("  wrote", name, im.size)


if __name__ == "__main__":
    lines = [bend(way, i) for i, way in enumerate(WAYS)]
    wrong, lengths = check(lines)
    OUT.mkdir(parents=True, exist_ok=True)
    draw(lines, "map-1-forest.jpg", "Glassmere", "Every way bends. Nothing on it is the only way.", False)
    draw(lines, "map-2-sky.jpg", "Look up: the forest above", "It hangs over the same spots, so the sky is your map. A lantern burns over every boss still alive.", True)
    json.dump({
        "about": "Made by tools/glassmere_map.py. Metres: x east, z south, y up. Points are x, z, y.",
        "lake_radius": LAKE,
        "places": {p: {"name": v[0], "x": round(at(p)[0], 1), "z": round(at(p)[1], 1), "y": v[3], "radius": v[4], "kind": v[5]} for p, v in PLACES.items()},
        "ways": [{"from": w[0], "to": w[1], "kind": w[2], "width": KINDS[w[2]][0], "length": round(l), "points": [[round(float(n), 1) for n in p] for p in line[::3]] + [[round(float(n), 1) for n in line[-1]]]} for w, l, line in zip(WAYS, lengths, lines)],
    }, open(OUT / "glassmere.json", "w"), separators=(",", ":"))
    print("\n".join(wrong) or "ALL GOOD: GM1 to GM5")
    sys.exit(bool(wrong))
