"""Muirne's clothes and hair. Run by npcs.py, which has all the tools used here.

A strong woman who has weighed metal all her life: a heavy wool dress with wide sleeves, a scarred
leather apron, a checked shawl held by one silver ring pin, a red braid, and a belt with a purse and keys."""
dress = gown(.075, .16, .19, [(-.3, .070), (0, .080), (.5, .080), (1, .078), (1.35, .078), (1.5, .078)], 1.32)
wear_cloth(s, dress, "Main", (.40, .15, .11), skirt_bones, border=(.022, (.20, .22, .14)))
front_ = apron(dress, SHOULDER - .11, .36, .105, .25, (.34, .20, .11))
line = ring_of(tree_of(dress, front_), BELT, .010)
belt_of(line, (.15, .085, .05))
purse(line[9], (.27, .15, .08))
keyring = line[41]
s.tube([keyring + V((-.012, .012 + math.sin(a) * .020, -.045 + math.cos(a) * .020)) for a in (k * .5236 for k in range(13))], .003, "hips", color=(.5, .5, .5), mat="Iron", seg=5, caps=False)
for k in range(3):
    top = keyring + V((-.012, -.004 + .016 * k, -.064))
    s.tube([top, top + V((-.002, .004 * (k - 1), -.075))], .0035, "hips", color=(.42, .36, .30), mat="Iron", seg=5)
    s.box(top + V((-.002, .010 + .004 * (k - 1), -.066)), (.004, .018, .014), bones="hips", color=(.42, .36, .30), mat="Iron")
CHECK = ((.47, .42, .34), (.17, .21, .13), (.42, .07, .06))  # undyed wool, moss, and one thread of hawthorn red


def lay(corners):
    """Where a piece of the shawl lies in the weave: around the shoulders, and down."""
    t = [math.atan2(p.x, p.y - .02) for p in corners]
    t = [k + math.tau if k < t[0] - math.pi else k - math.tau if k > t[0] + math.pi else k for k in t]
    return [(k * .27, .8 * (math.hypot(p.x, p.y - .02) - p.z)) for k, p in zip(t, corners)]


shawl = mantle(dress, .235, .175, .110, "Check", (1, 1, 1), .010, up=.035, lay=lay)
over = tree_of(shawl)
rim = {}
for v in shawl.data.vertices:  # a fringe of twisted wool along the lower edge
    k = int(math.atan2(v.co.x, v.co.y - .02) / math.tau * 210)
    if k not in rim or v.co.z < rim[k].z:
        rim[k] = v.co.copy()
for k, p in rim.items():
    out = V((p.x, p.y - .02, 0)).normalized()
    s.tube([p + out * .003, p + out * .006 + V((rng.gauss(0, .002), 0, -.022)), p + out * .004 + V((rng.gauss(0, .005), 0, -rng.uniform(.040, .055)))], [.0034, .0030, .0016], "chest", color=shade(CHECK[rng.choice((0, 0, 1))], rng.uniform(.6, .9)), mat="Main", seg=5)
# One open ring of dull silver with a long pin holds it. Thorns stand on the ring.
at, lies = over.ray_cast(V((-.055, 1, NECK - .090)), -Y)[:2]
lies = lies if lies.y > 0 else -lies
side = Z.cross(lies).normalized()
up_ = lies.cross(side)
SILVER = (.86, .86, .84)


def ring(a, r=.036, off=.010):
    return at + lies * off + (side * math.sin(a) + up_ * math.cos(a)) * r


s.tube([ring(math.pi + .30 + (math.tau - .60) * k / 28) for k in range(29)], .0050, "chest", color=SILVER, mat="Metal", seg=8)
for a in (math.pi + .30, math.pi - .30):
    s.ball(ring(a), .0095, "chest", SILVER, mat="Metal", seg=10, rows=6)
for k in range(5):
    a = math.pi + 1.1 + (math.tau - 2.2) * k / 4
    s.spike(ring(a, .038), ring(a + .12, .046, .012), .0036, "chest", SILVER, mat="Metal", seg=5)
s.tube([at + lies * .016 + up_ * .048 + side * .014, at + lies * .017, at + lies * .008 - up_ * .085 - side * .024], [.0036, .0032, .0010], "chest", color=SILVER, mat="Metal", seg=6)
sprig(at - side * .052 + lies * .004, lies, "chest", up=up_ - side * .5)
shoes((.22, .14, .09), .16)
skin(s, lambda v: MAIN[v] in ("head", "neck") or MAIN[v][:4] in ("hand", "fore") or (MAIN[v] == "chest" and REST[v][2] > NECK - .10))
eyes(s)
bun = V((.012, BACK + .004, EYE_Z - .030 * UNIT))


def back(root, at, share):
    """From an uneven parting over the tops of the ears, then to the knot in the neck."""
    sg = 1 if root.x > .006 else -1
    ear = V((sg * .088 * UNIT, MID.y - .012, EYE_Z + .012 * UNIT))
    to_ear, to_bun = ear - at, bun - at
    k = ease(.10, .60, share + .5 * max(0, MID.y - root.y) / .08)
    return to_ear.normalized() * (1 - k) + to_bun.normalized() * k


combed(s, 2300, scalp, back, lambda p: ((p - bun).length * 1.12 + .045 * max(0, p.y - MID.y) / .1), lift=(.003, .019), wave=.0022, tidy=.13, thick=lambda p: 1 + 5 * math.exp(-((p.x - .006) / .012) ** 2) + 1.2 * (p.y > MID.y + .05))
# Locks that slipped out at the temples and in the neck.
for sg, x0, n_ in ((-1, .058, 16), (1, .061, 11), (1, .030, 4)):
    for _ in range(n_):
        p, n = on_head(sg * (x0 + rng.uniform(-.006, .006)) * UNIT, EYE_Z + (.052 if x0 > .04 else .069) * UNIT + rng.uniform(-.006, .004))
        long_ = rng.uniform(.07, .15) if x0 > .04 else rng.uniform(.03, .06)
        curl = rng.uniform(.006, .014)
        pts = [p + n * (.004 + .012 * math.sin(math.pi * min(1, k / 7))) + V((sg * (.016 * k / 9 + curl * math.sin(k * .8)), .004 * math.sin(k), -long_ * (k / 9) ** 1.2)) for k in range(10)]
        s.ribbon(pts, [(n + V((sg * .3, .2, 0))).normalized()] * 10, rng.uniform(.006, .012), "head", hair_tone(p, HAIR), root=.8, strip=rng.choice((3, 4, 5, 6)))
braid(s, [bun, V((.030, BACK - .010, NECK + .055)), V((.085, BACK + .03, NECK + .010)), V((.125, .07, NECK - .035)), V((.120, .165, NECK - .10)), V((.110, .205, NECK - .20)), V((.105, .205, NECK - .30))], .027, lambda p: {"head": 1.0} if p.z > NECK + .06 else {"chest": 1.0})
s.tube([V((.105, .205, NECK - .295)), V((.105, .205, NECK - .320))], .0165, "chest", color=(.30, .19, .11), mat="Leather", seg=10)
for _ in range(60):  # the loose end of the braid
    o = V((rng.gauss(0, .5), rng.gauss(0, .5), 0))
    s.ribbon([V((.105, .205, NECK - .315 - .085 * k / 5)) + o * .012 * (1 + .5 * math.sin(k * .6)) for k in range(6)], [(o + Y * .3).normalized()] * 6, .012, "chest", hair_tone(bun, HAIR))
brows(s, 135, .0080)
