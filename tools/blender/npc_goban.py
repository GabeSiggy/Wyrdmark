"""Goban's clothes, beard and hammer. Run by npcs.py, which has all the tools used here.

The smith of the Carver's Workshop: a barrel of a man in a sweat-stained linen tunic with short wide
sleeves, a thick burnt apron, wool trousers, heavy boots, and a full black beard."""
trousers = cut([trunk([(HIP - .16, .012, 0, 0), (HIP - .05, .022, 0, 0), (HIP + .05, .020, 0, 0), (BELT, .012, 0, 0), (BELT + .04, .012, 0, 0)])] + [tube([(V(human.joint["thigh_" + n]).lerp(V(human.joint["calf_" + n]), t) if t <= 1 else V(human.joint["calf_" + n]).lerp(V(human.joint["foot_" + n]), t - 1), r, r * 1.08, X, Y) for t, r in ((.05, .118), (.4, .116), (1, .096), (1.5, .098), (1.85, .080))], 24) for n in "rl"],
    lambda p: p.z > BELT + .015 or p.z < .24)
drop(trousers, pin=lambda p: 1.0 if p.z > BELT - .02 or p.z < .27 else 0, room=.07, frames=40)
wear_cloth(s, trousers, "Main", (.24, .21, .18), body_bones, seen=lambda p: p.z < .545)  # the rest is under the tunic
resting(trousers, .004)
tunic = gown(.52, .10, .12, [(-.3, .092), (0, .104), (.5, .104), (.8, .104), (1.0, .106), (1.1, .106)], .86, room=.09)
wear_cloth(s, tunic, "Trim", lambda p: mix((.62, .55, .43), (.30, .25, .20), .5 * max(0, noise.noise(p * 5) + .25)), skirt_bones, border=(.016, (.36, .20, .12)))
front_ = apron(tunic, SHOULDER - .13, .40, .135, .25, (.34, .20, .12), deep=.13)
burnt = tree_of(front_)
for sg in (-1, 1):  # straps over the shoulders
    a = front_.data.vertices[0 if sg < 0 else 26].co
    under = tree_of(tunic)
    pts = []
    for k in range(13):
        y = a.y - (a.y - (BACK - .06)) * k / 12
        hit = under.ray_cast(V((sg * (.125 - .02 * k / 12), y, 3)), -Z)[0]
        pts.append((hit or V((sg * .12, y, SHOULDER - .1))) + Z * .008)
    pts = [a + V((-sg * .012, .006, -.015))] + [p for p in pts if p.z > SHOULDER - .16]
    s.tube(pts, .021, "chest", color=(.19, .11, .07), mat="Leather", seg=8, flat=.28)
    s.ball(a + V((-sg * .012, .014, -.015)), .012, "chest", BRONZE, mat="Metal", seg=8, rows=4)
for path in VOWS["Fire"]:  # his vow, burnt into the leather
    pts = [burnt.ray_cast(V((x_ * .125, 1, SHOULDER - .29 + y_ * .125)), -Y)[0] for x_, y_ in path]
    s.tube([p + Y * .0015 for p in pts if p], .0052, "chest", color=(.030, .018, .012), mat="Rope", seg=6)
sprig(a + V((.004, .022, .012)), V((.1, 1, .2)), "chest")
line = ring_of(tree_of(tunic, front_), BELT, .012)
belt_of(line, (.13, .075, .045), .022)
purse(line[41], (.22, .13, .08))
for k in range(3):  # carving tools in the belt
    at = line[7 + k] + V((.010, .012, 0))
    s.tube([at + Z * .075, at - Z * .02], [.012, .009], "hips", color=(.45, .30, .18), mat="Wood", seg=8)
    s.tube([at - Z * .02, at + V((0, .006, -.13))], [.006, .0045], "hips", color=(.50, .50, .52), mat="Iron", seg=6)
shoes((.17, .105, .07), .30, .016)
for n in "rl":  # the cuff of the boot
    a = SPOT["calf_" + n].lerp(SPOT["foot_" + n], .56)
    d = (SPOT["foot_" + n] - SPOT["calf_" + n]).normalized()
    s.loft([{"at": a + d * t, "rx": r, "ry": r * 1.08, "side": X, "front": Y, "bones": "shin_" + n} for t, r in ((.055, .074), (.045, .084), (-.02, .088), (-.035, .080))], seg=16, color=(.24, .15, .09), mat="Leather")
skin(s, lambda v: MAIN[v] in ("head", "neck") or MAIN[v][:4] in ("hand", "fore", "uppe") or (MAIN[v] == "chest" and REST[v][2] > NECK - .10))
eyes(s)
for n in "rl":  # leather around the wrists
    a, d = SPOT["hand_" + n], (SPOT["hand_" + n] - SPOT["lowerarm_" + n]).normalized()
    f_ = (Y - d * d.y).normalized()
    s.loft([{"at": a - d * t, "rx": r, "ry": r, "side": d.cross(f_), "front": f_, "bones": "fore_" + n} for t, r in ((.018, .036), (.022, .041), (.07, .045), (.125, .053), (.13, .046))], seg=16, color=(.25, .15, .09), mat="Leather", caps=(False, False))
# The hammer, held low.
fist = sum((SPOT[f"{f}_0{k}_r"] for f in ("index", "middle", "ring", "pinky") for k in (2, 3)), V((0, 0, 0))) / 8
d = (SPOT["index_02_r"] - SPOT["pinky_02_r"]).normalized()
s.tube([fist - d * .10, fist + d * .10, fist + d * .30], [.0165, .0150, .0140], "hand_r", color=(.42, .27, .15), mat="Wood", seg=10)
a_ = d.cross(X).normalized()
m_ = Matrix((a_.cross(d), a_, d)).transposed()
s.box(fist + d * .30, (.068, .165, .070), axes=m_, bones="hand_r", color=(.55, .55, .58), mat="Metal", bevel=.35)
for q in (-1, 1):
    s.box(fist + d * .30 + a_ * q * .080, (.078, .030, .080), axes=m_, bones="hand_r", color=(.62, .62, .64), mat="Metal", bevel=.4)
nape = V((0, BACK - .012, EYE_Z - .045 * UNIT))


def back(root, at, share):
    k = ease(.15, .75, share)
    return V((root.x * .8, -1, .25)).normalized() * (1 - k) + (nape - at).normalized() * k


combed(s, 1700, scalp, back, lambda p: (p - nape).length * .95 + .05, lift=(.002, .013), wave=.0030, tidy=.14, wide=.0140)


def flow(root, at, share):
    """A thick, springy beard, trimmed short on the cheeks. The moustache lies outward."""
    sg = 1 if root.x > 0 else -1
    if root.z > MOUTH_Z + .005:
        return V((sg * (1.1 - .5 * share), .35, -.35 - .9 * share))
    return V((-root.x * 3 * share, .75 * (1 - share) + .05, -.5 - .6 * share))


combed(s, 3800, beard_zone, flow, lambda p: .042 if p.z > MOUTH_Z + .005 else max(.035, .115 - 1.5 * max(0, abs(p.x) - .02)), lift=(.002, .013), wave=.0050, tidy=.22, wide=.0105, color=BEARD)
brows(s, 240, .0105)
