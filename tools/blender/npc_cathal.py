"""Cathal's clothes, beard and book. Run by npcs.py, which has all the tools used here.

A thin old scholar who sells recipes: a long worn robe with wide sleeves, a moss green shoulder cape,
a rope belt with scroll cases, a bald crown over long white hair, and a book he never puts down."""
robe = gown(.045, .11, .13, [(-.3, .062), (0, .072), (.5, .078), (1, .088), (1.6, .120), (1.95, .135), (2.1, .14)], 1.88, room=.11, body_room=.028)
wear_cloth(s, robe, "Main", lambda p: mix((.42, .33, .25), (.20, .15, .12), ease(.35, .02, p.z)), skirt_bones, border=(.020, (.42, .15, .10)))
line = ring_of(tree_of(robe), BELT, .008)
for turn_ in (0, 1):
    s.tube([p + Z * (.012 * turn_ - .006 + .008 * math.sin(k * .8 + turn_ * 3)) for k, p in enumerate(line)], .0085, "hips", color=(.62, .52, .36), mat="Rope", seg=6, caps=False)
for k in (0, 1):  # the ends of the rope
    top = line[2] + V((.012 * k, .012, 0))
    s.tube([top, top + V((.004, .016, -.12)), top + V((.010 * k, .030, -.34 - .05 * k))], .0075, "hips", color=(.62, .52, .36), mat="Rope", seg=6)
    s.spike(top + V((.010 * k, .030, -.33 - .05 * k)), top + V((.010 * k, .032, -.41 - .05 * k)), .016, "hips", (.62, .52, .36), mat="Rope", seg=6)
for k, i in enumerate((42, 44)):  # scroll cases
    top = line[i] + V((-.020, .0, .010))
    s.tube([top, top + V((-.030, .01 * k, -.26))], .026, "hips", color=((.30, .16, .09), (.16, .22, .17))[k], mat="Leather", seg=12)
    for q in (0, 1):
        s.tube([top + V((-.030, .01 * k, -.26)) * (.04 + .88 * q), top + V((-.030, .01 * k, -.26)) * (.08 + .88 * q)], .0285, "hips", color=BRONZE, mat="Metal", seg=12)
purse(line[8], (.24, .15, .10))
cape = mantle(robe, .27, .195, .125, "Trim", (.20, .27, .17), .008, border=(.018, (.55, .42, .20)), up=.045)
pinned, lies = tree_of(cape).ray_cast(V((.125, 1, NECK - .115)), -Y)[:2]
sprig(pinned + Y * .008, lies if lies.y > 0 else -lies, "chest", up=V((.35, 0, 1)), size=1.15)
shoes((.20, .13, .09), .14)
skin(s, lambda v: MAIN[v] in ("head", "neck") or MAIN[v][:4] in ("hand", "fore") or (MAIN[v] == "chest" and REST[v][2] > NECK - .10))
eyes(s)
# The book lies open on both hands.
at = (TIP["index_01_r"] + TIP["index_01_l"]) / 2 + V((0, .025, .042))
tilt = Matrix.Rotation(math.radians(24), 3, "X")
hold = {"hand_l": .5, "hand_r": .5}
for sg in (-1, 1):
    m_ = tilt @ Matrix.Rotation(math.radians(-9 * sg), 3, "Y")
    s.box(at + m_ @ V((sg * .092, 0, 0)), (.180, .245, .008), axes=m_, bones="fore_l", color=(.36, .10, .07), mat="Leather", bevel=.3)
    s.box(at + m_ @ V((sg * .086, 0, .016)), (.165, .225, .026), axes=m_, bones="fore_l", color=(.80, .71, .54), mat="Cloth", bevel=.2)
    for k in range(11):  # lines of writing
        for j in range(7):
            q = at + m_ @ V((sg * .086 + (j - 3) * .019, .085 - .017 * k, .0300))
            if rng.random() < .82:
                u = m_ @ V((rng.uniform(-.004, .004), .0055, 0))
                s.tube([q - u, q + u], .0010, "fore_l", color=(.12, .07, .05), mat="Cloth", seg=4)
nape = V((0, BACK - .02, NECK + .02))


def fall(root, at, share):
    """Thin old hair: back over the ear, then straight down onto the collar."""
    k = ease(.0, .35, share)
    return V((root.x * 1.5, -.045, .01)).normalized() * (1 - k) + V((((.082 if root.x > 0 else -.082) - at.x) * 9, -.10 if at.z > NECK + .05 else -.02, -1)).normalized() * k


combed(s, 1200, scalp, fall, lambda p: .17 + .05 * noise.noise(p * 30), lift=(.003, .016), wave=.0045, tidy=.16, wide=.0150)


def flow(root, at, share):
    """A beard falls forward over the chin and then down, drawn to the middle. The moustache parts."""
    sg = 1 if root.x > 0 else -1
    if root.z > MOUTH_Z + .005:
        return V((sg * (.9 - .8 * share), .25, -.45 - share))
    return V((-root.x * (7.0 * share), .55 * (1 - share) ** 2 + .03, -.55 - .6 * share))


combed(s, 3400, beard_zone, flow, lambda p: .050 if p.z > MOUTH_Z + .005 else max(.05, .150 - 1.6 * max(0, abs(p.x) - .012)), lift=(.002, .012), wave=.0070, tidy=.13, wide=.0140, full=.35, steps=11, color=BEARD, over=None if os.environ.get("FACE") else tree_of(cape))
brows(s, 190, .0135)
