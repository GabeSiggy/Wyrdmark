"""Plans, checks and draws the open Wispmire (specs/wispmire-hollow/layout.md).

    pip install pillow numpy
    python tools/wispmire_map.py

Reads PLACES and WAYS below, bends every way, checks OM1 to OM5 and stops with an error if one fails.
Writes layout/wispmire.json, which the rough level is built from, and the map.
Metres; x is east, z is south, y is up. The hollow hill is the middle.
"""
import json
import math
import pathlib
import sys
from collections import defaultdict

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = pathlib.Path(__file__).parent.parent / "specs/wispmire-hollow/layout"
MOAT = 56.0  # black water round the hill
HILL = 43.0
COURT = 27.0

# id: (name, x, z, height, radius, kind, quarter)
PLACES = {
    "landing": ("The Last Ferry", -28, 226, 0, 11, "start", ""),
    "cross": ("Liar's Cross", -40, 178, 0, 10, "fork", "ring"),
    "reeds": ("Whispering Reeds", -96, 190, 0, 9, "pack", "ring"),
    "hags": ("The Hags", 22, 184, 0.5, 10, "pack", "ford"),
    "lines": ("Shroud Lines", 72, 160, 0.5, 10, "pack", "ford"),
    "fairy": ("The Fairy Ring", -8, 118, 0.6, 18, "event", ""),
    "ring": ("Lanthorn's Ring", -152, 146, 0, 24, "boss", "ring"),
    "fold": ("The Wisp Fold", -92, 116, 0, 10, "pack", "ring"),
    "camp": ("Cutters' Camp", -162, 84, 1, 12, "house", "king"),
    "long": ("The Long Cut", -108, 56, -5, 9, "pack", "king"),
    "deep": ("The Deep Cut", -152, 12, -6, 10, "pack", "king"),
    "oaks": ("The Drowned Wood", -104, -36, -6, 13, "under", "king"),
    "king": ("The King's Pool", -172, -62, -3, 24, "boss", "king"),
    "offer": ("Offering Stones", -120, -108, 0, 10, "pack", "king"),
    "names": ("The Names", -52, -114, 1, 12, "pack", "gallop"),
    "tower": ("The Leaning Tower", 22, -122, 1.5, 12, "sight", "gallop"),
    "far": ("Cold Landing", 88, -112, 0, 9, "pack", "gallop"),
    "gallop": ("The Gallop", 154, -70, -0.6, 27, "boss", "gallop"),
    "elk": ("The Great Elk", 96, -38, 0, 10, "pack", "gallop"),
    "crannog": ("The Crannog", 166, 16, 0.6, 16, "village", "ford"),
    "hoof": ("Hoof Stones", 98, 40, 0, 9, "pack", "gallop"),
    "weir": ("The Eel Weir", 176, 80, -0.5, 9, "pack", "ford"),
    "ford": ("The Washer's Ford", 128, 124, -0.6, 23, "boss", "ford"),
    "herons": ("Heron Stand", 56, 92, 0, 9, "quiet", "ford"),
    "south": ("South Door", 0, 64, 0, 7, "door", ""),
    "west": ("West Door", -64, 0, 0, 7, "door", ""),
    "north": ("North Door", 0, -64, 0, 7, "door", ""),
    "east": ("East Door", 64, 2, 0, 7, "door", ""),
}

# from, to, kind, how much it bends in metres (the sign is the side)
WAYS = [
    ("landing", "cross", "togher", 6), ("landing", "hags", "bank", 8),
    ("cross", "reeds", "bank", 6), ("cross", "hags", "togher", -6), ("cross", "fairy", "causeway", 6),
    ("reeds", "ring", "togher", 6), ("reeds", "fold", "togher", -4), ("ring", "fold", "causeway", 5),
    ("ring", "camp", "bank", 5), ("fold", "fairy", "bank", 8), ("fold", "long", "cut", 7), ("camp", "long", "cut", 6),
    ("camp", "deep", "cut", 8), ("long", "deep", "cut", 4), ("long", "west", "cut", -6), ("long", "oaks", "under", 9),
    ("deep", "king", "cut", 7), ("deep", "oaks", "under", 6), ("king", "offer", "bank", 6), ("oaks", "offer", "under", 7),
    ("oaks", "west", "under", 8), ("offer", "names", "togher", 9), ("names", "north", "causeway", 4),
    ("names", "tower", "bank", -7), ("tower", "north", "togher", 5), ("tower", "far", "togher", 8),
    ("far", "gallop", "shallow", 5), ("far", "elk", "togher", 7), ("gallop", "elk", "shallow", 5),
    ("gallop", "crannog", "shallow", 6), ("elk", "east", "causeway", 3), ("elk", "hoof", "shallow", -8),
    ("hoof", "east", "bank", 4), ("hoof", "crannog", "togher", 6), ("hoof", "ford", "shallow", 7),
    ("crannog", "weir", "togher", 5), ("weir", "ford", "shallow", 4), ("ford", "lines", "bank", 4),
    ("lines", "hags", "togher", 5), ("lines", "fairy", "bank", 7), ("hoof", "herons", "togher", 6), ("herons", "fairy", "bank", 5), ("herons", "lines", "shallow", -5),
    ("fairy", "south", "causeway", 5), ("south", "west", "rim", 0), ("west", "north", "rim", 0),
    ("north", "east", "rim", 0), ("east", "south", "rim", 0),
]
# kind: (width, colour, words for the legend)
KINDS = {
    "causeway": (5.5, (196, 196, 180), "stone causeway (lightning works)"),
    "togher": (4.5, (176, 128, 76), "timber trackway"),
    "bank": (6.5, (128, 116, 62), "peat bank"),
    "shallow": (7.0, (84, 158, 158), "shallows, knee-deep"),
    "cut": (6.0, (122, 72, 44), "turf cutting, walls 5 to 9 m"),
    "under": (5.5, (112, 92, 134), "under the bog"),
    "rim": (5.0, (146, 150, 118), "shore of the black water"),
}
BOSSES = {"ring": "Old Lanthorn", "king": "Fiachra", "gallop": "Dorcha", "ford": "The Washer"}
NEW = ("gallop", "ford")


def at(pid):
    _, x, z, y, *_ = PLACES[pid]
    return np.array([x, z, y], float)


def bend(way, index):
    a, b, kind, size = way
    p, q = at(a), at(b)
    t = np.linspace(0, 1, max(24, int(np.linalg.norm(q - p) / 2)))
    if kind == "rim":
        # Round the black water, never through it.
        a0, a1 = math.atan2(p[1], p[0]), math.atan2(q[1], q[0])
        turn = (a1 - a0 + math.pi) % math.tau - math.pi
        far = np.linalg.norm(p[:2]) * (1 - t) + np.linalg.norm(q[:2]) * t + 2.0 * np.sin(np.pi * t)
        return np.column_stack([np.cos(a0 + turn * t) * far, np.sin(a0 + turn * t) * far, t * 0])
    run = (q - p)[:2]
    length = np.linalg.norm(run)
    across = np.array([-run[1], run[0]]) / length
    turns = max(1, round(length / 50))
    wave = np.sin(np.pi * t) * 0.5 + np.sin(2 * np.pi * turns * t + index) * np.sin(np.pi * t) * 0.8
    flat = p[:2] + np.outer(t, run) + np.outer(wave * size, across)
    ra, rb = PLACES[a][4] / length, PLACES[b][4] / length
    s = np.clip((t - ra) / max(1e-6, 1 - ra - rb), 0, 1)
    return np.column_stack([flat, p[2] + (q[2] - p[2]) * s * s * (3 - 2 * s)])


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
    for i, (a, b, *_) in enumerate(WAYS):
        if "landing" not in (a, b) and len(reachable("landing", links, i)) != len(PLACES):
            wrong.append(f"OM1 only one way: {a} to {b}")
    for boss in BOSSES:
        free = reachable("landing", links, closed=[b for b in BOSSES if b != boss])
        if boss not in free:
            wrong.append(f"OM2 {boss} needs another boss first")
        open_ = reachable("landing", links, closed=list(BOSSES))
        if sum(o in open_ for o, _ in links[boss]) < 2:
            wrong.append(f"OM2 {boss} has fewer than two free ways in")
    for i, one_ in enumerate(lines):
        for j in range(i + 1, len(lines)):
            one, two = one_[:, :2], lines[j][:, :2]
            for pid in {*WAYS[i][:2]} & {*WAYS[j][:2]}:
                clear = PLACES[pid][4] + 9
                one = one[np.linalg.norm(one - at(pid)[:2], axis=1) > clear]
                two = two[np.linalg.norm(two - at(pid)[:2], axis=1) > clear]
            if len(one) and len(two):
                gap = np.linalg.norm(one[:, None] - two[None], axis=2).min()
                need = (KINDS[WAYS[i][2]][0] + KINDS[WAYS[j][2]][0]) / 2 + 4
                if gap < need:
                    wrong.append(f"OM3 {WAYS[i][:2]} and {WAYS[j][:2]} are {gap:.1f} m apart, need {need:.1f}")
        for pid in PLACES:
            if pid not in WAYS[i][:2]:
                gap = np.linalg.norm(one_[:, :2] - at(pid)[:2], axis=1).min() - PLACES[pid][4] - KINDS[WAYS[i][2]][0] / 2
                if gap < 4:
                    wrong.append(f"OM3 {WAYS[i][:2]} runs {gap:.1f} m from {pid}")
    steepest = 0.0
    for i, line in enumerate(lines):
        step = np.diff(line, axis=0)
        slope = float((np.abs(step[:, 2]) / np.linalg.norm(step[:, :2], axis=1)).max())
        steepest = max(steepest, slope)
        if slope > 0.30:
            wrong.append(f"OM4 {WAYS[i][:2]} is {slope:.0%} steep")
    # OM5: the next lamp is never far, or nobody could walk from light to light.
    far = max(zip(lengths, WAYS), key=lambda v: v[0])
    for l, w in zip(lengths, WAYS):
        if l > 115:
            wrong.append(f"OM5 {w[:2]} is {l:.0f} m without a lamp")
    walk = nearest("landing", links, lengths)
    print(f"{len(PLACES)} places, {len(WAYS)} ways, {sum(lengths):.0f} m. Steepest {steepest:.0%}, longest way {far[0]:.0f} m {far[1][:2]}")
    for boss, name in BOSSES.items():
        print(f"  ferry to {name}: {walk[boss]:.0f} m, {len(links[boss])} ways in. To the others:", {o: round(nearest(boss, links, lengths)[o]) for o in BOSSES if o != boss})
    print("  ferry to the hill:", round(min(walk[d] for d in ("south", "west", "north", "east"))), "m")
    return wrong, lengths


def font(size, bold=True):
    return ImageFont.truetype(f"/usr/share/fonts/truetype/dejavu/DejaVuSerif{'-Bold' if bold else ''}.ttf", size)


def draw(lines):
    S, left, top_z = 4.3, -222, -158
    W, top, H = int(448 * S), 150, int(412 * S) + 150 + 130
    rng = np.random.default_rng(5)
    ink = (14, 20, 20)

    def P(x, z):
        return (x - left) * S, (z - top_z) * S + top

    def disc(d, x, z, r, **k):
        a, b = P(x - r, z - r), P(x + r, z + r)
        d.ellipse([*a, *b], **k)

    im = Image.new("RGB", (W, H), (20, 31, 31))
    d = ImageDraw.Draw(im)
    dots = np.vstack([line[:, :2] for line in lines])
    # Tussocks and raised bog in the black water.
    for x, z in rng.uniform((-222, -158), (226, 254), (5200, 2)):
        if math.hypot(x, z) < MOAT + 2 or np.hypot(dots[:, 0] - x, dots[:, 1] - z).min() < 5.5:
            continue
        r = rng.uniform(0.8, 3.0)
        disc(d, x, z, r, fill=tuple(int(c * rng.uniform(0.6, 1)) for c in ((52, 56, 34) if rng.random() < 0.7 else (58, 44, 32))))
    for (a, b, kind, *_), line in zip(WAYS, lines):
        if kind in ("cut", "under"):
            d.line([P(x, z) for x, z, _ in line], fill=(58, 46, 32), width=int(19 * S), joint="curve")
    disc(d, 0, 0, MOAT, fill=(7, 11, 13))
    disc(d, 0, 0, HILL, fill=(44, 56, 38), outline=(92, 108, 70), width=4)
    disc(d, 0, 0, COURT, fill=(66, 58, 88), outline=(150, 132, 196), width=4)
    for dx, dz in ((0, 1), (-1, 0), (0, -1), (1, 0)):
        d.line([P(dx * COURT, dz * COURT), P(dx * 62, dz * 62)], fill=(96, 86, 122), width=int(6 * S))
    for (a, b, kind, *_), line in zip(WAYS, lines):
        wide, c, _ = KINDS[kind]
        pts = [P(x, z) for x, z, _ in line]
        d.line(pts, fill=ink, width=int((wide + 2) * S), joint="curve")
        d.line(pts, fill=c, width=int(wide * S), joint="curve")
        if kind == "togher":
            for i in range(len(pts) - 1):
                (x0, y0), (x1, y1) = pts[i], pts[i + 1]
                l = math.hypot(x1 - x0, y1 - y0) or 1
                nx, ny = -(y1 - y0) / l * wide * S / 2, (x1 - x0) / l * wide * S / 2
                d.line([(x0 + nx, y0 + ny), (x0 - nx, y0 - ny)], fill=(112, 78, 44), width=3)
    tint = {"start": (226, 214, 180), "fork": (150, 132, 76), "pack": (150, 132, 76), "quiet": (112, 142, 84), "event": (112, 142, 84), "house": (160, 132, 96),
            "village": (176, 138, 88), "under": (126, 106, 148), "sight": (196, 196, 180), "door": (150, 132, 196), "boss": (112, 30, 34)}
    for pid, (_, x, z, _, r, kind, _) in PLACES.items():
        disc(d, x, z, r, fill=tint[kind], outline=ink, width=5)
        if kind == "boss":
            disc(d, x, z, r - 2.5, outline=(255, 206, 110), width=4)
        if kind == "pack" or kind == "under":
            disc(d, x, z, 1.9, fill=(150, 28, 26), outline=(20, 8, 6), width=2)
    # Every lamp you can light, as it would look with all of them burning.
    glow = Image.new("RGB", (W, H))
    g = ImageDraw.Draw(glow)
    for pid, (_, x, z, _, r, kind, _) in PLACES.items():
        big = 15 if kind == "boss" else 8
        disc(g, x, z - (r if kind != "boss" else 0) * 0.5, big, fill=(150, 104, 40) if kind != "door" else (70, 56, 110))
    glow = glow.filter(ImageFilter.GaussianBlur(34))
    im = Image.fromarray(np.clip(np.asarray(im, int) + np.asarray(glow, int), 0, 255).astype("uint8"))
    d = ImageDraw.Draw(im)
    for x, z in rng.uniform((-205, -140), (210, 235), (150, 2)):
        if 8 < np.hypot(dots[:, 0] - x, dots[:, 1] - z).min() < 14 and math.hypot(x, z) > MOAT + 9 and all(math.hypot(x - v[1], z - v[2]) > v[4] + 3 for v in PLACES.values()):
            disc(d, x, z, 1.0, fill=(160, 255, 190))

    def label(x, z, text, size, colour):
        d.text((x, z), text, font=font(size), fill=colour, anchor="mm", stroke_width=5, stroke_fill=ink, align="center")
    c = P(0, 0)
    label(c[0], c[1] - 44, "THE HOLLOW HILL", 34, (226, 210, 255))
    label(c[0], c[1] - 2, "Queen Síofra", 28, (255, 226, 150))
    label(c[0], c[1] + 52, "sunk until three\nlights burn", 19, (214, 206, 226))
    for pid, (name, x0, z0, _, r, kind, _) in PLACES.items():
        x, z = P(x0, z0)
        if kind == "boss":
            label(x, z - 24, BOSSES[pid], 29, (255, 226, 150))
            label(x, z + 24, name + ("\nnew boss" if pid in NEW else ""), 20, (236, 220, 200))
        elif kind != "door":
            label(x, z - r * S - 16, name, 23, (244, 238, 220))
    d.rectangle([0, 0, W, 128], fill=ink)
    d.text((44, 20), "Wispmire, opened up", font=font(54), fill=(240, 236, 208))
    d.text((46, 88), "Black water everywhere else. Any boss first. The lights you light are your map.", font=font(25, False), fill=(190, 198, 176))
    x = W - 60 - 50 * S
    d.line([x, 58, x + 50 * S, 58], fill=(240, 230, 210), width=6)
    d.text((x - 20, 72), "50 m      north is up", font=font(22, False), fill=(240, 230, 210))
    d.rectangle([0, H - 112, W, H], fill=ink)
    x, z = 44, H - 98
    for c, words in [(v[1], v[2]) for v in KINDS.values()] + [((150, 28, 26), "enemies"), ((160, 255, 190), "false lights")]:
        need = 76 + d.textlength(words, font=font(22, False))
        if x + need > W - 20:
            x, z = 44, z + 46
        d.rectangle([x, z, x + 30, z + 26], fill=c)
        d.text((x + 40, z), words, font=font(22, False), fill=(214, 216, 196))
        x += need
    im.save(OUT / "map.jpg", quality=88)
    print("  wrote map.jpg", im.size)


if __name__ == "__main__":
    lines = [bend(way, i) for i, way in enumerate(WAYS)]
    wrong, lengths = check(lines)
    OUT.mkdir(parents=True, exist_ok=True)
    draw(lines)
    json.dump({
        "about": "Made by tools/wispmire_map.py. Metres: x east, z south, y up. Points are x, z, y.",
        "moat": MOAT, "hill": HILL, "court": COURT,
        "places": {p: {"name": v[0], "x": v[1], "z": v[2], "y": v[3], "radius": v[4], "kind": v[5], "quarter": v[6]} for p, v in PLACES.items()},
        "ways": [{"from": w[0], "to": w[1], "kind": w[2], "width": KINDS[w[2]][0], "length": round(l), "points": [[round(float(n), 1) for n in p] for p in line[::3]] + [[round(float(n), 1) for n in line[-1]]]} for w, l, line in zip(WAYS, lengths, lines)],
    }, open(OUT / "wispmire.json", "w"), separators=(",", ":"))
    print("\n".join(wrong) or "ALL GOOD: OM1 to OM5")
    sys.exit(bool(wrong))
