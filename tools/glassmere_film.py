"""Puts place names, a line of text and a small map on the filmed walk through Glassmere.

    pip install pillow
    python tools/glassmere_film.py FRAMES OUT.mp4

FRAMES is the folder from `glassmere.tscn -- --autotest=glassmere --film=FRAMES` (numbered .jpg and
walk.json). Needs ffmpeg. Frame numbers after OUT save only
those pictures, to look at.
"""
import json
import math
import pathlib
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = pathlib.Path(__file__).parent.parent
MAP = json.loads((ROOT / "specs/glassmere/layout/glassmere.json").read_text())
W, H, FPS = 1280, 720, 24
# What the line under each name says. Short: a place is on screen for about four seconds.
LINES = {
    "title": ("Glassmere", "A walk through the rough version"),
    "gate": ("The Arch", "You start here. After this, go anywhere"),
    "mile": ("Bent Mile", "The milestones count up, then back down"),
    "drift": ("Leaf Drift", "Briar hounds hunt between the leaves"),
    "stones": ("Three Stones", "Lost? Look up. The sky is your map"),
    "thorn": ("Thorn Walk", "The thorns hurt until the Hart is dead"),
    "hart": ("The Rut", "BOSS: The Briar Hart. Its charges grow walls"),
    "ford": ("Stag Ford", "The bones of older stags. Water helps lightning"),
    "fall": ("The Hanging Fall", "A waterfall that stopped in mid-air"),
    "roots": ("Root Hall", "A cave held up by one tree's roots"),
    "nessa": ("The Vane", "BOSS: Nessa of the Gale. Watch the feather"),
    "hut": ("Falconer's House", "One of nine houses that can hide a cellar"),
    "wall": ("The Split Wall", "The tree fell, but it never landed"),
    "tree": ("The Listening Tree", "It grows up into the other forest"),
    "tree_top": ("The Listening Tree", "Climb above the leaves and read the sky"),
    "orchard": ("The Last Orchard", "BOSS: The Last Orchardist. His blows land later"),
    "hives": ("Hive Lane", "The bees wake if you touch them"),
    "burnt": ("Burnt Row", "Something taps under the floor"),
    "widow": ("The Widow Under the Loom", "SECRET BOSS. Her house changes every run"),
    "cider": ("Cider House", "The press drips upward"),
    "kiln": ("Ember Court", "BOSS: The Hollow Kiln. Safe ground runs out"),
    "ash": ("Ash Gallery", "Ash that falls and never lands"),
    "under": ("The Understone", "Its pool still shows the lake with water in it"),
    "blind": ("Blind Gallery", "Too dark to see. Follow the creek's sound"),
    "wash": ("Washing Place", "Sheets caught in the middle of a gust"),
    "hush": ("Hush", "The villagers move only when you look away"),
    "daughter": ("Hush", "A girl, caught between two breaths"),
    "mill": ("Dry Mill", "The wheel stopped in the middle of a turn"),
    "s7": ("South jetty", "It opens when three bosses are dead"),
    "mere": ("The Mere", "The empty lake"),
    "queen": ("Queen Aerona", "FINAL BOSS. She stops time for everyone"),
    "still": ("Queen Aerona", "Stillness"),
    "end": ("Glassmere", "Two forests, and one queen between them"),
}
BOSSES = ["hart", "nessa", "orchard", "kiln"]
BIG, WIDE = 190, 214.0  # size of the small map, and the metres from its middle to its edge


def font(size, bold=False):
    for name in (["DejaVuSerif-Bold.ttf"] if bold else ["DejaVuSans.ttf"]) + ["Arial.ttf"]:
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    return ImageFont.load_default(size)


NAME, LINE, SMALL = font(38, True), font(21), font(14)


def spot(x, z, scale=1):
    half = BIG * scale / 2
    return half + x / WIDE * half * 0.94, half + z / WIDE * half * 0.94


def small_map():
    k = 4
    img = Image.new("RGBA", (BIG * k, BIG * k), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse((0, 0, BIG * k - 1, BIG * k - 1), fill=(18, 22, 20, 175), outline=(214, 160, 92, 220), width=6)
    a, b = spot(-46, -46, k), spot(46, 46, k)
    d.ellipse((*a, *b), fill=(70, 104, 104, 200))
    for w in MAP["ways"]:
        d.line([spot(p[0], p[1], k) for p in w["points"]], fill=(190, 176, 150, 190), width=7)
    for b in BOSSES:
        x, y = spot(MAP["places"][b]["x"], MAP["places"][b]["z"], k)
        d.ellipse((x - 20, y - 20, x + 20, y + 20), fill=(232, 106, 44, 255))
    return img.resize((BIG, BIG), Image.LANCZOS)


def words(title, line):
    img = Image.new("RGBA", (W, 150), (0, 0, 0, 0))
    for y in range(150):
        img.paste((0, 0, 0, int(165 * (y / 150) ** 1.3)), (0, y, W, y + 1))
    d = ImageDraw.Draw(img)
    d.text((48, 52), title, font=NAME, fill=(255, 226, 180, 255), stroke_width=2, stroke_fill=(20, 12, 8, 220))
    d.text((50, 102), line, font=LINE, fill=(240, 236, 226, 255), stroke_width=1, stroke_fill=(20, 12, 8, 220))
    return img


def faded(img, k):
    out = img.copy()
    out.putalpha(img.getchannel("A").point(lambda a: int(a * k)))
    return out


def main():
    folder = pathlib.Path(sys.argv[1])
    walk = json.loads((folder / "walk.json").read_text())
    chart = small_map()
    cards = {key: words(*text) for key, text in LINES.items()}
    strength, shown, out = 0.0, None, None
    only = [int(n) for n in sys.argv[3:]]
    if not only:
        out = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS),
            "-i", "-", "-c:v", "libx264", "-preset", "medium", "-crf", "26", "-maxrate", "3500k", "-bufsize", "7M", "-pix_fmt", "yuv420p", "-movflags", "+faststart", sys.argv[2]], stdin=subprocess.PIPE)
    cuts = [i for i, f in enumerate(walk) if f[5]] + [len(walk)]
    for i, (x, _y, z, turn, place, _cut) in enumerate(walk):
        # The name stays for three seconds or more, also when the place itself is passed quickly.
        if place and place != shown and (strength <= 0.0 or not shown):
            shown, since, strength = place, i, 0.0
        elif place and place != shown:
            strength -= 0.15
        if shown:
            staying = place == shown or (place == "" and i - since < 84)
            strength = min(1.0, strength + 0.1) if staying else strength - 0.06
            if strength <= 0.0 and place != shown:
                shown = None
        if only and i not in only:
            continue
        img = Image.open(folder / f"{i:05d}.jpg").convert("RGB")
        if place == "still":
            img = Image.blend(img, img.convert("L").convert("RGB"), min(0.8, (i - since) / 20))
        if shown:
            card = faded(cards[shown], max(0.0, strength))
            img.paste(card, (0, H - 150), card)
        if place not in ("title", "widow", "end"):
            img.paste(chart, (W - BIG - 24, 24), chart)
            d = ImageDraw.Draw(img, "RGBA")
            px, pz = spot(x, z)
            px, pz = px + W - BIG - 24, pz + 24
            tip = [(px + math.sin(turn + a) * r, pz + math.cos(turn + a) * r) for a, r in ((0, 11), (2.5, 8), (-2.5, 8))]
            d.polygon(tip, fill=(255, 255, 255, 255), outline=(20, 14, 10, 255))
        # A short dip to black at every cut.
        near = min(min(abs(i - c), abs(i + 1 - c)) for c in cuts)
        if near < 7:
            img = Image.blend(Image.new("RGB", img.size), img, near / 7)
        if only:
            img.save(f"{sys.argv[2]}-{i}.jpg", quality=90)
        else:
            out.stdin.write(img.tobytes())
    if out:
        out.stdin.close()
        sys.exit(out.wait())


if __name__ == "__main__":
    main()
