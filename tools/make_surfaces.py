"""Makes the small repeating pictures that give characters their surface: weave, grain, rust, rings.

    pip install numpy pillow
    python tools/make_surfaces.py [look.png]

Every surface gets two 512 x 512 pictures in assets/textures/surfaces/:
    <name>.png    how light or dark each spot is (the model's own colour goes on top),
                  and in the see-through channel how rough it is
    <name>_n.png  which way each spot leans, so light catches it (a "normal map")
They repeat without a seam. V (downwards) runs along planks, hair and rope.
scripts/models/surfaces.gd says how big each one is on a model. Pass a file name to get a contact sheet.
"""
import os
import sys

import numpy as np
from PIL import Image

N = 512
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures", "surfaces")
rng = np.random.default_rng(11)
yy, xx = np.mgrid[0:N, 0:N] / N


def level(a, lo=1, hi=99):
    """Stretch to 0..1, cutting off the few most extreme spots."""
    p, q = np.percentile(a, (lo, hi))
    return np.clip((a - p) / (q - p), 0, 1)


def noise(across, along=None, soft=1.0):
    """Soft blobs that repeat. `across` and `along` say how many fit in the picture."""
    along = along or across
    f = np.fft.fft2(rng.standard_normal((N, N)))
    fy, fx = np.meshgrid(np.fft.fftfreq(N, 1 / N), np.fft.fftfreq(N, 1 / N), indexing="ij")
    f *= np.exp(-soft * ((fx / across) ** 2 + (fy / along) ** 2))
    f[0, 0] = 0
    return level(np.real(np.fft.ifft2(f)))


def rough_noise(size, steps=5):
    return level(sum(noise(size * 2 ** i) * .55 ** i for i in range(steps)))


def cells(count):
    """Distance to the nearest and second nearest of some scattered points."""
    a = np.full((N, N), 9.0)
    b = a.copy()
    side = int(round(count ** .5))
    for i in range(side):
        for j in range(side):
            px, py = (i + rng.uniform(.1, .9)) / side, (j + rng.uniform(.1, .9)) / side
            dx, dy = np.abs(xx - px), np.abs(yy - py)
            d = np.hypot(np.minimum(dx, 1 - dx), np.minimum(dy, 1 - dy)) * side
            b = np.minimum(b, np.maximum(a, d))
            a = np.minimum(a, d)
    return a, b


def scratches(count, length, width=.0016):
    out = np.zeros((N, N))
    for _ in range(count):
        a = rng.uniform(0, np.pi)
        dx, dy = ((xx - rng.random() + .5) % 1 - .5), ((yy - rng.random() + .5) % 1 - .5)
        s, t = dx * np.cos(a) + dy * np.sin(a), -dx * np.sin(a) + dy * np.cos(a)
        ln = length * rng.uniform(.4, 1)
        out = np.maximum(out, np.exp(-(t / width) ** 2) * np.clip(1 - np.abs(s) / ln, 0, 1) * rng.uniform(.4, 1))
    return out


def cloth():
    k = 44
    u, v = xx * k + .25 * (noise(8) - .5), yy * k + .25 * (noise(8) - .5)
    over = (np.floor(u) + np.floor(v)) % 2 > 0
    a, b = np.sin(np.pi * (u % 1)), np.sin(np.pi * (v % 1))
    weave = np.where(over, a ** .7 * (.55 + .45 * b), b ** .7 * (.55 + .45 * a))
    creases = level(np.abs(noise(5, 2.5) - .5) ** .6)
    slub = noise(3, 60) * .5 + noise(60, 3) * .5
    worn = rough_noise(4)
    return weave * .16 + creases * 1.1 + slub * .3, .50 + .07 * weave + .22 * creases + .22 * worn + .16 * (slub - .5), .86 + .12 * worn


def leather():
    a, b = cells(520)
    grain = np.clip((b - a) * 3.2, 0, 1) ** .6
    fold = level(np.abs(noise(5) - .5)) ** .45
    worn = rough_noise(4)
    return grain * .55 + fold * 1.0 + worn * .3, .45 + .18 * grain + .20 * fold + .32 * worn, .74 - .30 * worn * grain


def wood():
    bend = noise(2.2, 1.1) * 3.2 + noise(6, 1) * .7
    ring = (xx * 9 + bend) % 1
    ring = np.where(ring < .82, ring / .82, (1 - ring) / .18)
    fibre = noise(120, 3.0)
    crack = np.clip((noise(38, 1.6) - .80) * 6, 0, 1)
    worn = rough_noise(3)
    return ring * .55 + fibre * .5 - crack * 1.7, np.clip(.50 + .26 * ring + .22 * fibre + .18 * worn - .50 * crack, .1, 1), .72 + .20 * fibre


def hide():
    a, b = cells(900)
    pore = np.clip((b - a) * 2.6, 0, 1) ** .7
    vein = level(np.abs(noise(6) - .5)) ** .35
    blotch = rough_noise(4)
    return pore * .35 + vein * .75 + blotch * .5, .56 + .10 * pore + .16 * vein + .28 * blotch, .64 - .16 * blotch * pore


def bone():
    fibre = noise(70, 4)
    crack = np.clip((noise(26, 2.4) - .80) * 6, 0, 1)
    pits = np.clip((noise(70) - .82) * 6, 0, 1)
    stain = rough_noise(3)
    return fibre * .45 - crack * 1.3 - pits * .7, np.clip(.62 + .12 * fibre + .28 * stain - .45 * crack - .28 * pits, .1, 1), .55 + .25 * fibre


def rope():
    t = (xx * 4 + yy * 4) % 1
    strand = np.sin(np.pi * t) ** .6
    fibre = np.sin(2 * np.pi * (yy * 26 - xx * 10) + 3 * noise(12)) * .5 + .5
    return strand * 1.8 + fibre * .4 * strand, .30 + .48 * strand + .14 * fibre + .10 * noise(6), .92 + 0 * strand


def metal():
    a, _ = cells(80)
    dent = np.clip(a, 0, 1) ** 1.6
    cut = scratches(70, .22)
    rust = np.clip((rough_noise(4) - .52) * 3.2, 0, 1)
    speck = rough_noise(24)
    h = dent * .75 - cut * .5 + rust * (speck - .3) * .7
    return h, np.clip(.66 + .10 * speck + .10 * dent + .28 * cut - rust * (.20 + .22 * speck), .1, 1), .30 + .16 * speck + .42 * rust - .10 * cut


def steel():
    """Cleaner than metal(): hammered and scratched, but looked after."""
    a, _ = cells(110)
    dent = np.clip(a, 0, 1) ** 1.6
    cut = scratches(90, .2)
    speck = rough_noise(24)
    smear = rough_noise(5)
    return dent * .9 - cut * .6, .56 + .20 * dent + .30 * cut + .08 * speck + .10 * smear, .26 + .12 * speck + .18 * smear - .10 * cut


def skin():
    a, b = cells(1100)
    pore = np.clip((b - a) * 2.6, 0, 1) ** .7
    warm = noise(5)
    return pore * .5 + warm * .4, .84 + .05 * pore + .08 * warm, .60 - .10 * warm


def mail():
    k = 14
    best, inside = np.zeros((N, N)), np.zeros((N, N))
    for oy in range(-1, 3):
        for ox in range(-1, 3):
            row = np.floor(yy * k) + oy - .5
            cy = row + .5
            shift = .5 * (cy % 2)
            cx = np.floor(xx * k - shift) + ox + shift
            dx, dy = xx * k - cx, (yy * k - cy) * .92
            d = np.hypot(dx, dy)
            ring = np.sqrt(np.clip(1 - ((d - .56) / .155) ** 2, 0, 1))
            lean = .5 + .42 * dx * np.where(cy % 2 > .5, 1, -1) + .30 * dy
            h = np.where(ring > 0, ring * .55 + lean * .75, 0)
            best = np.maximum(best, h)
            inside = np.maximum(inside, ring)
    grime = rough_noise(5)
    return best * 2.6, np.clip(.10 + .52 * best * inside ** .3 + .30 * grime * (best > .1) , .06, 1), .34 + .30 * grime


def hair():
    lock = noise(16, 1.4)
    strand = noise(150, 2.0)
    fine = noise(70, 2.6)
    return lock * 1.6 + strand * .55 + fine * .8, np.clip(.30 + .36 * lock + .22 * fine + .20 * strand, .1, 1), .62 + .22 * strand


def fur():
    """Short coat: many fine hairs, no long grain."""
    tuft = noise(20, 9)
    hair_ = noise(120, 20)
    return tuft * .9 + hair_ * .7, .60 + .20 * tuft + .20 * hair_, .80 + .10 * tuft


def stone():
    a, b = cells(24)
    crack = np.clip(1 - (b - a + .10 * (noise(24) - .5)) * 14, 0, 1)
    grit = rough_noise(20, 4)
    lump = rough_noise(5)
    return lump * 1.2 + grit * .7 - crack * 1.6, np.clip(.55 + .25 * lump + .25 * grit - .45 * crack, .1, 1), .88 + 0 * lump


SURFACES = {f.__name__: f for f in (cloth, leather, wood, hide, bone, rope, metal, steel, skin, mail, hair, stone, fur)}
BRIGHT = {"mail": .60, "metal": .84, "skin": .94, "hair": .84}
# How deep each one looks.
DEPTH = {"cloth": 1.9, "leather": 3.2, "wood": 3.4, "hide": 2.4, "bone": 2.6, "rope": 5.0, "metal": 2.6, "steel": 2.2, "skin": 1.2, "mail": 5.5, "hair": 4.2, "fur": 2.6, "stone": 4.0}


def main():
    os.makedirs(OUT, exist_ok=True)
    sheet = []
    for name, make in SURFACES.items():
        h, light, rough = make()
        dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * DEPTH[name]
        dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * DEPTH[name]
        # Godot reads green as up, and pictures count downwards.
        n = np.stack([-dx, dy, np.ones_like(h)], -1)
        n /= np.linalg.norm(n, axis=-1, keepdims=True)
        # Every picture is about as bright, so the paint under it keeps its colour.
        light = np.clip(light * BRIGHT.get(name, .90) / light.mean(), .06, 1)
        grey = np.stack([light] * 3 + [np.clip(rough, .05, 1)], -1)
        a, b = Image.fromarray((grey * 255).astype(np.uint8), "RGBA"), Image.fromarray(((n * .5 + .5) * 255).astype(np.uint8), "RGB")
        a.save(os.path.join(OUT, name + ".png"))
        b.save(os.path.join(OUT, name + "_n.png"))
        sheet.append((a.convert("RGB"), b))
        print(f"{name:8s} light {light.mean():.2f}")
    if len(sys.argv) > 1:
        im = Image.new("RGB", (len(sheet) * 256, 512))
        for i, (a, b) in enumerate(sheet):
            im.paste(a.resize((256, 256)), (i * 256, 0))
            im.paste(b.resize((256, 256)), (i * 256, 256))
        im.save(sys.argv[1])


main()
