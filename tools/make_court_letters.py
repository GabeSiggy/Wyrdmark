"""Cuts the Hollow Court letters: the game's own font for names and headings (specs/title-screen T8).

Every letter is a few pen strokes. A broad nib held at an angle is swept along them, the way the
scribes of Irish books wrote, so thick and thin come by themselves. Capitals are the same letters
written larger with a thicker nib. Nothing is taken from another font.

    pip install fonttools shapely numpy
    python3 tools/make_court_letters.py

Writes assets/ui/fonts/hollow_court.ttf.
"""
import sys
from pathlib import Path

import numpy as np
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from shapely.geometry import MultiPoint, Polygon
from shapely.geometry.polygon import orient
from shapely.ops import unary_union

OUT = Path(__file__).resolve().parent.parent / "assets/ui/fonts/hollow_court.ttf"
UNIT = 1000
TOP = 500           # height of a small letter
ANGLE = np.radians(24)


def arc(cx, cy, rx, ry, a, b, n=48):
    t = np.radians(np.linspace(a, b, n))
    return [(cx + rx * np.cos(k), cy + ry * np.sin(k)) for k in t]


def curve(*p, n=44):
    """A Bezier curve through any number of control points."""
    p = np.array(p, float)
    out = []
    for t in np.linspace(0, 1, n):
        q = p.copy()
        while len(q) > 1:
            q = q[:-1] * (1 - t) + q[1:] * t
        out.append(tuple(q[0]))
    return out


def stem(x, top=TOP, foot=0, lean=0):
    """An upright with the wedge head and the small flick at the foot that Irish scribes gave it."""
    return [[(x - 52, top - 52), (x - 20, top - 14), (x + 6, top + 4)], [(x + lean, top), (x + lean * 0.5, (top + foot) / 2), (x, foot + 30), (x + 8, foot + 8), (x + 34, foot + 6)]]


O = [arc(235, 250, 200, 243, 62, 250), arc(235, 250, 200, 243, 62, -110)]
LETTERS = {
    # letter: (strokes, width)
    "A": ([curve((95, 420), (150, 530), (250, 520), (300, 380), (330, 250), (350, 60), (430, 20)), curve((318, 300), (190, 300), (50, 240), (60, 110), (80, -20), (240, -20), (345, 130))], 450),
    "B": (stem(90, 720) + [curve((90, 60), (90, 0), (170, 0), (210, 0), (400, 10), (420, 250), (360, 330)), curve((92, 300), (180, 360), (290, 380), (365, 320))], 445),
    "C": ([arc(245, 250, 205, 243, 75, 300), [(300, 484), (350, 470), (385, 432)]], 425),
    "D": ([arc(235, 225, 195, 220, 100, 262), curve((60, 690), (190, 690), (330, 560), (430, 400), (440, 200), (400, 0), (230, 6)), curve((180, 440), (250, 460), (330, 430), (395, 350))], 480),
    "E": ([arc(245, 250, 205, 243, 78, 300), curve((290, 488), (390, 470), (400, 340), (330, 290), (200, 262), (62, 262))], 430),
    "F": (stem(100, TOP, -190) + [curve((100, 470), (170, 520), (270, 500), (350, 470)), curve((100, 262), (200, 262), (250, 270), (310, 282))], 365),
    "G": ([arc(245, 250, 205, 243, 75, 290), [(300, 484), (350, 470), (385, 432)], curve((255, 232), (330, 250), (400, 250), (425, 245)), curve((392, 240), (400, 90), (400, -60), (330, -190), (190, -180), (120, -130))], 470),
    "H": (stem(90, 720) + [curve((92, 330), (150, 470), (330, 540), (385, 380), (400, 220), (390, 90), (345, -40), (290, -70))], 465),
    "I": (stem(95), 200),
    "J": ([[(43, 448), (75, 486), (101, 504)], curve((95, 500), (100, 300), (110, 100), (100, -100), (40, -190), (-60, -160))], 210),
    "K": (stem(90, 720) + [curve((345, 500), (330, 400), (220, 290), (95, 262)), curve((170, 282), (260, 250), (300, 60), (430, 6))], 435),
    "L": ([[(38, 668), (70, 706), (96, 724)], curve((90, 720), (90, 400), (80, 150), (90, -20), (230, -10), (335, 50))], 350),
    "M": ([curve((200, 20), (60, -10), (30, 170), (45, 330), (150, 530), (290, 480), (300, 380)), [(303, 400), (300, 200), (300, 10)], curve((300, 380), (310, 500), (460, 530), (560, 330), (575, 170), (545, -10), (400, 20))], 625),
    "N": (stem(90) + [curve((92, 340), (150, 470), (330, 560), (370, 380), (372, 200), (362, 20), (385, 0), (440, 20))], 465),
    "O": (O, 470),
    "P": (stem(95, TOP, -200) + [curve((95, 400), (200, 540), (420, 540), (430, 250), (420, -20), (230, -30), (98, 50))], 465),
    "Q": ([arc(240, 250, 200, 243, 70, 270), curve((300, 482), (360, 470), (385, 430)), curve((240, 7), (320, 20), (360, 80), (385, 140)), [(388, 470), (386, 100), (380, -200)]], 475),
    "R": (stem(95, TOP, -60) + [curve((96, 380), (190, 530), (390, 560), (390, 400), (370, 300), (250, 270), (200, 272)), curve((230, 270), (310, 220), (320, 30), (440, 2))], 445),
    "S": ([curve((365, 430), (310, 540), (70, 530), (90, 370), (120, 250), (370, 270), (370, 130), (350, -40), (110, -30), (50, 80))], 425),
    "T": ([curve((30, 410), (50, 500), (140, 500), (240, 480), (330, 462), (390, 480), (420, 520)), curve((220, 480), (60, 380), (40, 30), (200, 5), (300, 0), (345, 60))], 415),
    "U": ([[(43, 448), (75, 486), (101, 504)], curve((95, 500), (80, 250), (60, -20), (210, 0), (330, 20), (372, 180), (378, 250)), *stem(380)], 480),
    "V": ([[(20, 448), (52, 486), (78, 504)], curve((72, 500), (110, 320), (170, 150), (218, 12)), curve((218, 12), (330, 180), (420, 330), (350, 500))], 430),
    "W": ([[(43, 448), (75, 486), (101, 504)], curve((95, 500), (50, 300), (40, 0), (180, 4), (290, 20), (330, 200), (330, 470)), curve((330, 470), (290, 200), (320, 0), (430, 4), (610, 30), (660, 360), (560, 505))], 655),
    "X": ([curve((40, 470), (150, 540), (190, 330), (230, 250), (280, 120), (330, -30), (430, 30)), curve((400, 480), (330, 480), (260, 300), (210, 220), (150, 60), (110, -20), (30, 10))], 450),
    "Y": ([[(18, 448), (50, 486), (76, 504)], curve((70, 500), (80, 300), (130, 210), (215, 200)), curve((380, 500), (350, 330), (280, 100), (200, -60), (130, -200), (20, -180))], 410),
    "Z": ([curve((45, 400), (70, 510), (160, 490), (260, 480), (360, 490)), [(352, 486), (220, 260), (55, 16)], curve((55, 14), (150, 30), (250, -20), (330, -10), (375, 60), (380, 90))], 415),
    "0": (O, 470), "1": (stem(130), 260),
    "2": ([curve((60, 390), (90, 540), (350, 560), (340, 350), (300, 200), (130, 80), (50, 12)), curve((50, 12), (180, 30), (280, -20), (390, 50))], 430),
    "3": ([curve((60, 430), (130, 540), (340, 530), (330, 380), (300, 270), (190, 262), (170, 262)), curve((180, 262), (370, 270), (400, 60), (260, -60), (110, -70), (40, 10))], 410),
    "4": ([curve((260, 500), (190, 330), (120, 200), (40, 130)), [(40, 130), (200, 130), (400, 140)], [(300, 320), (298, 100), (290, -90)]], 430),
    "5": ([[(110, 490), (230, 490), (350, 505)], [(112, 490), (100, 380), (92, 285)], curve((92, 285), (200, 340), (380, 320), (380, 130), (350, -40), (140, -70), (45, 10))], 420),
    "6": ([curve((350, 620), (160, 560), (30, 330), (40, 130), (100, -30), (370, -40), (400, 130), (400, 330), (200, 360), (70, 220))], 445),
    "7": ([curve((40, 430), (70, 510), (180, 480), (390, 495)), curve((385, 494), (290, 300), (210, 120), (170, -90))], 400),
    "8": ([curve((350, 430), (300, 620), (50, 560), (90, 400), (160, 290), (380, 250), (380, 110), (330, -50), (60, -40), (50, 110), (80, 260), (330, 290), (350, 430))], 430),
    "9": ([curve((370, 300), (270, 160), (60, 190), (55, 330), (70, 540), (350, 560), (390, 370), (400, 150), (300, -20), (150, -90))], 445),
    ".": ([[(70, 26), (90, 26)]], 175), ",": ([curve((80, 30), (110, 0), (90, -60), (50, -100))], 175),
    ":": ([[(75, 46), (95, 46)], [(75, 360), (95, 360)]], 185), "-": ([[(50, 240), (160, 244), (250, 262)]], 305),
    "'": ([curve((80, 720), (110, 690), (90, 620), (60, 580))], 170), "!": ([[(90, 700), (84, 400), (80, 190)], [(72, 26), (92, 26)]], 190),
    "?": ([curve((45, 590), (90, 740), (330, 740), (320, 570), (290, 430), (180, 400), (170, 200)), [(160, 26), (180, 26)]], 380),
    "·": ([[(72, 250), (92, 250)]], 175),
}


def write(strokes, nib, size, rough=0.9):
    """Sweeps the nib along the strokes and joins everything to one shape."""
    c, s = np.cos(ANGLE), np.sin(ANGLE)
    thin = nib * 0.17
    corners = np.array([(nib / 2 * c * i - thin / 2 * s * j, nib / 2 * s * i + thin / 2 * c * j) for i in (-1, 1) for j in (-1, 1)])
    parts = []
    for line in strokes:
        line = np.array(line, float) * size
        for a, b in zip(line[:-1], line[1:]):
            parts.append(MultiPoint(np.vstack([corners + a, corners + b])).convex_hull)
    # A hair of ink spread rounds the corners, as on real vellum.
    return unary_union(parts).buffer(7).buffer(-4).simplify(rough)


def glyph(shape):
    pen = TTGlyphPen(None)
    for poly in getattr(shape, "geoms", [shape]):
        if not isinstance(poly, Polygon) or poly.area < 40:
            continue
        for ring in [orient(poly, -1).exterior, *orient(poly, -1).interiors]:
            pts = [(round(x), round(y)) for x, y in ring.coords[:-1]]
            pen.moveTo(pts[0])
            for p in pts[1:]:
                pen.lineTo(p)
            pen.closePath()
    return pen.glyph()


def build():
    glyphs, widths, table = {".notdef": TTGlyphPen(None).glyph(), "space": TTGlyphPen(None).glyph()}, {".notdef": (400, 0), "space": (230, 0)}, {32: "space", 160: "space"}
    for ch, (strokes, width) in LETTERS.items():
        name = f"u{ord(ch):04X}"
        if ch.isalpha():
            big, small = write(strokes, 104, 1.32), write(strokes, 84, 1.0)
            for shape, code, k in [(big, ord(ch), 1.32), (small, ord(ch.lower()), 1.0)]:
                n = f"u{code:04X}"
                glyphs[n], widths[n], table[code] = glyph(shape), (round(width * k) + 14, 0), n
        else:
            glyphs[name], widths[name], table[ord(ch)] = glyph(write(strokes, 84, 1.0)), (width + 10, 0), name
    table[0x2019] = table[ord("'")]
    fb = FontBuilder(UNIT, isTTF=True)
    fb.setupGlyphOrder(list(glyphs))
    fb.setupCharacterMap(table)
    fb.setupGlyf(glyphs)
    fb.setupHorizontalMetrics({n: (w, fb.font["glyf"][n].xMin if fb.font["glyf"][n].numberOfContours else 0) for n, (w, _) in widths.items()})
    fb.setupHorizontalHeader(ascent=980, descent=-300)
    fb.setupNameTable({"familyName": "Hollow Court", "styleName": "Regular", "licenseDescription": "Made for Wyrdmark by tools/make_court_letters.py. CC0."})
    fb.setupOS2(sTypoAscender=980, sTypoDescender=-300, usWinAscent=1000, usWinDescent=320)
    fb.setupPost()
    # The same file every time it is made, so git shows a change only when a letter changed.
    fb.font["head"].created = fb.font["head"].modified = 0
    fb.font.recalcTimestamp = False
    OUT.parent.mkdir(parents=True, exist_ok=True)
    fb.save(OUT)


if __name__ == "__main__":
    build()
    if "--look" in sys.argv:
        from PIL import Image, ImageDraw, ImageFont
        im = Image.new("RGB", (1500, 900), (16, 18, 26))
        d = ImageDraw.Draw(im)
        for i, (t, s) in enumerate([("WYRDMARK", 190), ("ABCDEFGHIJKLM", 110), ("NOPQRSTUVWXYZ", 110), ("abcdefghijklmnopqrstuvwxyz", 70), ("Aoife of the Hollow Courts 0123456789", 60), ("Enter Hawmoor - Wreck Captain, Grief Binder", 50), ("Choose your character: who walks tonight?", 36)]):
            d.text((30, 10 + [0, 210, 345, 480, 580, 680, 770][i]), t, font=ImageFont.truetype(str(OUT), s), fill=(236, 214, 160))
        im.save("/tmp/font.png")
