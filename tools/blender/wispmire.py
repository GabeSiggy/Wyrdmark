"""Builds the enemies and bosses of Wispmire Hollow: assets/models/wispmire/<name>.glb.

    python tools/blender/wispmire.py               all of them
    python tools/blender/wispmire.py peat_thrall   one of them

The bodies are the real human ones from anatomy.py. wispmire_kit.py holds what they all share.
Animations have the names that RiggedTrashModel plays: idle, run, windup, release, swing, death.

What each design is meant to feel like, and what to keep: art/design-notes/wispmire.md
"""
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
ALL = ["peat_thrall", "bog_keener", "fiachra", "old_lanthorn", "siofra", "turf_cutter", "thornknight", "hollow_courtier", "changeling", "drowned_rower", "will_o_wisp", "wisp_swarm"]
WHO = next((a for a in sys.argv[1:] if a in ALL), None)
if WHO is None:
    sys.exit(max([subprocess.run([sys.executable, __file__, c]).returncode for c in ALL]))

from wispmire_kit import *  # noqa: E402,F403


def tanned(light, dark):
    """Peat tans skin like leather: darkest on the hands and feet, redder where the bone is near."""
    def color(p, w):
        far = sum(v for k, v in w.items() if k[:-2] in ("hand", "fore", "foot", "shin"))
        return mix(light, dark, min(1, .15 + .75 * far))
    return color


def peat_thrall():
    c = Creature("peat_thrall", "stormcaller", 1.86, hands=(CLAW, CLAW), thin=lambda c: dried(c, .012, .045, .10, .010, .011))
    s, j = c.s, c.j
    c.skin(tanned((.36, .20, .115), (.15, .088, .055)))
    c.eyeballs(.0085, .006)
    c.hair(FOX, 60, .22)
    waist = j["hips"][0].z
    # Rotten hide around the hips, tied with a cord.
    c.drape(waist + .06, waist - .40, .010, .05, paint(.20, .125, .075, "hide"), tears=.55, pleats=7, deep=.012, seed=3)
    c.rope(waist + .030, .011, .008, turns=3, tilt=.012, drop=.02)
    # What is left of a skin cape hangs from one shoulder.
    top = j["chest"][1].z - .03
    c.drape(top, waist + .02, .012, .03, paint(.16, .10, .06, "hide"), tears=.6, pleats=6, deep=.014, start=.36, end=.90, bones=lambda p: {"chest": 1.0}, seed=11)
    # The cord he was strangled with. Its end still hangs down his chest.
    neck = j["neck"][0].z + .030
    c.rope(neck, .0085, .001, turns=2, tilt=.006)
    m0, r0 = c.ring(neck, band=.02, collar=True)
    knot = V((.018, r0[0] + m0[1] + .014, neck - .012))
    s.ball(knot, .017, {"neck": .6, "chest": .4}, shade(CORD, .9), seg=7, rows=5)
    way = [knot] + [c.near((.03 + .012 * i, .3, neck - .06 * i), .010, True)[0] for i in range(1, 6)]
    c.cord(way, .0075)
    c.tuft(way[-1], -Z, 14, .05, CORD, wide=.002, spread=.006)
    # Two hazel stakes held him down in the bog. He pulled himself loose with them still in him.
    for a, b, r in (((.055, .18, 1.30), (.37, -.46, 2.01), .022), ((-.10, .17, 1.18), (-.16, -.24, 1.10), .010)):
        k = c.crown / 1.86
        s.loft([{"at": V(a).lerp(V(b), t) * k, "rx": r * w, "ry": r * w, "side": X, "front": Z, "bones": "chest", "color": col} for t, w, col in ((0, .15, paint(.55, .42, .26, "wood")), (.10, .9, paint(.42, .30, .19, "wood")), (.5, 1.05, BOG_OAK), (.97, 1, BOG_OAK), (1, .8, paint(.5, .38, .24, "wood")))], seg=7)
    # Roots have grown over one shoulder and arm, and down a leg.
    up, fo, ha = (j[b][0] for b in ("upper_l", "fore_l", "hand_l"))
    for i in range(4):
        o = V((-.05 + .03 * i, .07 - .05 * i, .04))
        c.root([V((-.06, -.08 + .05 * i, up.z + .04)), up + o, up.lerp(fo, .5) + V((-.06, .05 - .04 * i, 0)), fo + V((-.04 + .03 * i, -.05 + .03 * i, 0)), fo.lerp(ha, .6) + V((-.05, .04 - .03 * i, 0))], .0135, off=.006)
    for i in range(3):
        c.root([(.10, .10 - .08 * i, waist - .05), (.18, .06 - .06 * i, waist - .28), (.10 + .05 * i, .09, waist - .50), (.17, .02 - .04 * i, .30), (.12, .08 - .05 * i, .06)], .0135, off=.006)
    # Moss where the water lay.
    rng = s.rng
    for _ in range(60):
        p, n = c.near((rng.uniform(-.24, .10), rng.uniform(-.2, .12), up.z + rng.uniform(-.10, .07)), .002)
        if n.z > -.2:
            c.tuft(p, n * .4, 46, .038, mix(MOSS, MOSS_LIGHT, rng.random() * .7), wide=.0026, spread=.05, droop=1.6)
    for _ in range(9):
        a = rng.uniform(0, 6.28)
        p = c.near((math.sin(a) * .3, math.cos(a) * .3, waist + .03), .02, True)[0]
        c.tuft(p, (math.sin(a), math.cos(a), 0), 16, .17, RUSH if rng.random() < .5 else MOSS, wide=.005)
    c.finish((.62, 1.0, .55), dirt=.60)
    dead_clips(c, hunch=1.0)
    c.save()


def fiachra():
    c = Creature("fiachra", "barrow_knight", 2.05, hands=(FIST, CLAW), thin=lambda c: dried(c, .010, .035, .05, .009, .011))
    s, j, rng = c.s, c.j, c.s.rng
    c.skin(tanned((.30, .155, .085), (.115, .066, .042)))
    c.eyeballs(.0095, .005)
    c.hair(FOX, 85, .36, .024)
    # Beard of the same bog-red hair.
    e = c.eye
    for i in range(46):
        a = rng.uniform(-1.25, 1.25)
        p, n = c.near((math.sin(a) * .09, e.y - .07 + math.cos(a) * .11, e.z - rng.uniform(.082, .125)), -.003)
        tip = p + V((math.sin(a) * .02, .045 + .03 * math.cos(a), -.21 * rng.uniform(.6, 1.15) * (.45 + .55 * math.cos(a))))
        s.lock(p, p.lerp(tip, .5) + n * .022, tip, .020, .6, lambda q: blend(q.z, [(e.z - .20, "beard"), (e.z - .10, "head")]), shade(FOX, rng.uniform(.75, 1.15)), "Hairy")
    waist = j["hips"][0].z
    # The torc: two gold rods twisted together, open at the throat, with a ball on each end.
    z0 = j["neck"][0].z - .004
    mid, ring = c.ring(z0 + .01, band=.03, collar=True)
    pts = []
    for i in range(37):
        a = math.radians(20 + 320 * i / 36)
        r = max(.092, ring[int(a / 6.2832 * 48) % 48] + .028)
        pts.append(V((math.sin(a) * r * 1.12, mid[1] + math.cos(a) * r * 1.18, z0 + .014 - .052 * math.cos(a))))
    c.cord(pts, .021, OLD_GOLD, "Crown", bones={"chest": .75, "neck": .25}, twist_=3)
    for p in (pts[0], pts[-1]):
        s.ball(p, .033, "chest", OLD_GOLD, mat="Crown", seg=12, rows=8)
        s.ball(p + V((0, .026, 0)), .013, "chest", shade(OLD_GOLD, 1.1), mat="Crown", seg=8, rows=5)
    c.rope(z0 + .050, .0085, .001, turns=2)
    # A crown of blackened stakes, driven upright into a gold band.
    top = e.z + .052
    m2, r2 = c.ring(top, band=.014)
    s.sheet(lambda u, v: V((math.sin(u * TAU) * (r2[int(u * 48) % 48] + .008), m2[1] + math.cos(u * TAU) * (r2[int(u * 48) % 48] + .008), top - .014 + .034 * v - .010 * math.cos(u * TAU))), 24, 2, .005, "head", OLD_GOLD, "Crown")
    for i in range(13):
        a = TAU * i / 13 + .1
        o = V((math.sin(a), math.cos(a), 0))
        b0 = V((0, m2[1], top)) + o * (r2[int(a / TAU * 48) % 48] + .014)
        ln = (.24 if i % 3 == 0 else .15) * rng.uniform(.85, 1.15) * (1.15 - .25 * o.y)
        c.root([b0 - Z * .02, b0 + Z * ln * .5 + o * .025, b0 + Z * ln + o * (.075 - .03 * o.y)], .0115, BOG_OAK, "head", end=.12, gnarl=.25)
    # Plaid kilt, once a king's, and a wide belt with a gold plate.
    w1, w2 = paint(.17, .085, .055, "cloth"), paint(.12, .115, .06, "cloth")
    c.drape(waist + .055, .50, .012, .10, lambda u, v: shade(mix(w1, w2, .9 if (int(u * 44) % 6 < 2) != (int(v * 16) % 5 < 2) else .1), 1.05 - .4 * v), tears=.42, pleats=12, deep=.020, seed=8, nu=52, nv=20)
    m3, r3 = c.ring(waist + .0, band=.05)
    band = lambda u, v: V((math.sin(u * TAU) * (r3[int(u * 48) % 48] + .030), m3[1] + math.cos(u * TAU) * (r3[int(u * 48) % 48] + .030), waist - .015 + .085 * v))  # noqa: E731
    s.sheet(band, 40, 3, .009, "hips", paint(.15, .09, .055, "leather"))
    front = V((0, m3[1] + r3[0] + .040, waist + .028))
    s.loft([{"at": front + Y * d, "rx": r, "ry": r * .8, "side": X, "front": Z, "bones": "hips"} for d, r in ((-.01, .070), (.004, .070), (.010, .060), (.012, .045), (.022, .036), (.028, .012))], seg=20, color=OLD_GOLD, mat="Crown")
    for i in range(10):
        if i not in (0, 9):
            a = TAU * (i / 10 + .02)
            q = band(a / TAU, .5)
            s.ball(q + V((math.sin(a), math.cos(a), 0)) * .006, .020, "hips", OLD_GOLD, mat="Crown", seg=9, rows=5, squash=(1, 1, .5), axis=(math.sin(a), math.cos(a), 0))
    # Arm rings.
    for n, f, sx in SIDES:
        a, b = j["upper_" + n][0], j["fore_" + n][0]
        d = (b - a).normalized()
        for t in (.44, .50, .56) if n == "l" else (.40,):
            q = a.lerp(b, t)
            sd = d.cross(Y).normalized()
            s.loft([{"at": q + sd * math.cos(k) * .062 + d.cross(sd) * math.sin(k) * .066, "rx": .0085, "ry": .0085, "up": d, "bones": "upper_" + n} for k in [TAU * i / 20 for i in range(21)]], seg=6, color=OLD_GOLD, mat="Crown", caps=(False, False))
    # The right arm has grown into a maul of turf and bog oak.
    el, wr = j["fore_r"][0], j["hand_r"][0]
    d = (wr - el).normalized()
    sd = d.cross(Y).normalized()
    fr = d.cross(sd)

    def lump(k, a):
        return 1 + .30 * noise.noise(V((math.cos(a) * 1.7, math.sin(a) * 1.7, k * 5))) + .10 * noise.noise(V((math.cos(a) * 5, math.sin(a) * 5, k * 15)))
    rows = ((.18, .052), (.35, .075), (.55, .105), (.80, .150), (1.05, .190), (1.32, .205), (1.55, .185), (1.70, .130), (1.76, .04))
    ln = (wr - el).length
    s.loft([{"at": el + d * ln * t, "rx": r, "ry": r, "side": sd, "front": fr, "bones": {"fore_r": 1.0}, "radius": (lambda a, t=t: lump(t, a))} for t, r in rows], seg=26, color=PEAT)
    for i in range(15):
        a = TAU * i / 15 + rng.uniform(-.15, .15)
        path = []
        for t, r in ((.02, .050), (.35, .082), (.70, .140), (1.0, .194), (1.30, .218), (1.55, .200), (1.72, .13)):
            a += rng.uniform(-.16, .16)
            path.append(el + d * ln * t + (sd * math.cos(a) + fr * math.sin(a)) * r * lump(t, a))
        c.root(path, rng.uniform(.011, .022), mix(ROOT, BOG_OAK, rng.random()), "fore_r", end=.6, gnarl=.5)
        if i % 2:
            q = path[4]
            o = (sd * math.cos(a) + fr * math.sin(a))
            c.root([q, q + o * .07 + d * .03, q + o * .13 + d * .09], .017, BOG_OAK, "fore_r", end=.08, gnarl=.3)
        if i % 3 == 0:
            c.tuft(path[3], (path[3] - (el + d * ln)).normalized(), 44, .06, mix(MOSS, MOSS_LIGHT, .3), "fore_r", wide=.0055, spread=.09, droop=1.5)
    # Roots creep from it up his arm and over his chest.
    up = j["upper_r"][0]
    for i in range(6):
        c.root([el + V((.05, .06 - .025 * i, 0)), up.lerp(el, .5) + V((.06, .09 - .04 * i, 0)), up + V((.02, .10 - .045 * i, .03)), V((.10, .20 - .08 * i, up.z - .02)), V((-.02 - .02 * i, .25 - .09 * i, up.z - .14 - .03 * i))], .013, off=.004)
    # A mantle of living moss and rushes across the shoulders.
    for _ in range(170):
        a = rng.uniform(0, TAU)
        p, n = c.near((math.sin(a) * rng.uniform(.10, .30), -.03 + math.cos(a) * .16, up.z + .10), .006)
        if n.z > .05 and p.z > up.z - .06 and abs(p.x) > .07:
            c.tuft(p, n * .5, 26, .075, mix(MOSS, MOSS_LIGHT, rng.random() ** 2), droop=1.8, wide=.0055, spread=.06)
    c.finish((1.0, .62, .18), budget=72000, dirt=.62, extra={"Crown": material("Crown", rough=.3, metal=.9)})
    dead_clips(c, hunch=.45, heavy=True)
    c.save()


def old_lanthorn():
    c = Creature("old_lanthorn", "stormcaller", 1.95, hands=(FIST, LIMP), arms=1.22, legs=1.05, thin=lambda c: dried(c, .006, .03, .16, 0, 0))
    s, j, rng = c.s, c.j, c.s.rng
    c.skin(tanned((.24, .19, .14), (.13, .10, .075)), keep=lambda c: (c.w["head"] < .2) & (c.w["neck"] < .7) & (c.w["foot_r"] + c.w["foot_l"] < .5))
    waist, neck = j["hips"][0].z, j["neck"][0].z
    # Stilt legs bound with rag and cord.
    for n, f, sx in SIDES:
        for a, b, col in ((j["thigh_" + n][0], j["shin_" + n][0], paint(.17, .15, .12, "cloth")), (j["shin_" + n][0], j["foot_" + n][0], paint(.24, .20, .15, "cloth"))):
            for k in range(13):
                q = a.lerp(b, .10 + .80 * k / 13)
                s.loft([{"at": q + Z * h, "rx": r, "ry": r * 1.05, "side": X, "front": Y, "bones": c.bones_at(q)} for h, r in ((.060, .046), (.045, .050), (-.03, .050 + .006 * rng.random()), (-.048, .044))], seg=12, color=shade(col, rng.uniform(.7, 1.2)), caps=(False, False), wobble=.004)
        k = j["shin_" + n][0]
        c.cord([k + V((math.sin(t * 1.4) * .058, .062 * math.cos(t * 1.4), .05 - .011 * t)) for t in range(14)], .007)
        # Root toes grip the mire.
        ft = j["foot_" + n][0]
        for i in range(7):
            a = -2.2 + 4.4 * i / 6
            o = V((math.sin(a), math.cos(a), 0))
            c.root([ft + Z * .22, ft + o * .05 + Z * .02, V((ft.x, ft.y, .025)) + o * .16, V((ft.x, ft.y, .008)) + o * .27], .030, BOG_OAK, "foot_" + n, end=.12)
    # A long coat, split at the front, under a straw rain cape.
    c.drape(j["chest"][1].z - .10, waist - .95, .012, .24, paint(.115, .125, .10, "cloth"), tears=.34, pleats=9, deep=.026, start=.035, end=.965, nu=52, nv=26, seed=5)
    c.rope(waist + .06, .012, .032, turns=3, tilt=.01)
    sl = arm_w
    for n, f, sx in SIDES:
        a, b, h = j["upper_" + n][0], j["fore_" + n][0], j["hand_" + n][0]
        rows = [(a.lerp(b, t), r) for t, r in ((-.06, .062), (.10, .078), (.45, .066), (.85, .062))] + [(b.lerp(h, t), r) for t, r in ((.10, .066), (.45, .076), (.80, .098), (.98, .118))]
        s.loft([{"at": p, "rx": r, "ry": r * 1.05, "up": Y, "bones": (lambda q, n=n, z=b.z: {"upper_" + n: min(1, max(0, (q.z - z + .05) / .10)) + .001, "fore_" + n: 1 - min(1, max(0, (q.z - z + .05) / .10))}),
            "radius": (lambda t, k=k: 1 + .07 * math.sin(t * 5 + k) + .05 * math.sin(t * 9 - k))} for k, (p, r) in enumerate(rows)], seg=18, color=paint(.10, .11, .09, "cloth"), caps=(False, False))
        for i in range(60):
            t = TAU * i / 60
            sd = (h - b).normalized().cross(Y).normalized()
            o = sd * math.cos(t) + Y * math.sin(t)
            p = b.lerp(h, .95) + o * .108
            s.strand([p, p + V((0, 0, -.05)) + o * .006, p + V((0, 0, -rng.uniform(.08, .19)))], .009, "fore_" + n, paint(.10, .11, .09, "hairy"), "Detail", o)
    chest = j["chest"][1].z
    for z, ln, n, off, fl in ((chest - .22, .62, 620, .050, .34), (chest - .10, .52, 620, .062, .46), (chest - .02, .44, 560, .058, .62)):
        c.thatch(z, ln, n, off, fl, mix(RUSH, MOSS_LIGHT, .25), .0075)
    for i in range(420):  # the top tier lies over the shoulders
        a = rng.uniform(0, TAU)
        o = V((math.sin(a), math.cos(a), 0))
        p = V((o.x * .075, o.y * .07, neck + .055))
        q = c.near((o.x * .30, o.y * .20, chest + .02), .035)[0]
        t = q + V((o.x * .10, o.y * .10, -.24 * rng.uniform(.7, 1.3)))
        s.strand([p, p.lerp(q, .55) + Z * .035, q + o * .02, t], .008 * rng.uniform(.6, 1.4), lambda w: {"chest": 1.0}, shade(mix(RUSH, MOSS_LIGHT, .15), rng.uniform(.5, 1.3)), "Detail", o * .6 + Z + V([rng.gauss(0, .45) for _ in range(3)]))
    # His head is a lantern: a bronze cage with panes of old horn, and a wisp inside.
    h0 = neck + .14
    hy = c.eye.y - .075
    mid = V((0, hy, h0))
    c.root([V((0, -.01, neck - .02)), V((0, .02, neck + .07)), mid], .036, BOG_OAK, {"neck": .7, "chest": .3}, end=.9)
    six = [TAU * (i + .5) / 6 for i in range(6)]
    rad, tall = .150, .36
    for z, r, k in ((0, 1.10, .017), (.030, 1.0, .011), (tall, 1.0, .011), (tall + .025, 1.12, .017)):
        s.loft([{"at": mid + V((math.sin(a) * rad * r, math.cos(a) * rad * r, z)), "rx": k, "ry": k, "up": Z, "bones": "head"} for a in six + six[:1]], seg=6, color=OLD_BRONZE, caps=(False, False))
    s.loft([{"at": mid + Z * z, "rx": r, "ry": r, "side": X, "front": Y, "bones": "head"} for z, r in ((-.03, .05), (-.012, .13), (.0, .160), (.012, .150))], seg=12, color=OLD_BRONZE)
    for a in six:
        o = V((math.sin(a), math.cos(a), 0)) * rad
        s.tube([mid + o + Z * z for z in (0, .12, .24, tall + .02)], [.012, .009, .009, .012], "head", OLD_BRONZE, seg=6)
    for i in range(6):  # horn panes; the front one is split like a mouth
        a, b = (V((math.sin(t), math.cos(t), 0)) * (rad * .965) for t in (six[i - 1], six[i]))
        if i == 0:
            for lo, hi, l, r in ((.03, .13, 0, 1), (.21, .345, 0, .36), (.20, .345, .64, 1), (.29, .345, .36, .64)):
                s.sheet(lambda u, v: mid + a.lerp(b, l + (r - l) * u) + Z * (lo + (hi - lo) * v + .022 * noise.noise(V((u * 5 + l * 3, v, lo * 9))) * (1 if .1 < u < .9 else 0)), 5, 3, .003, "head", (1, 1, 1), "Horn")
        else:
            s.sheet(lambda u, v: mid + a.lerp(b, u) + Z * (.03 + .315 * v), 5, 5, .003, "head", (1, 1, 1), "Horn")
    s.ball(mid + V((0, 0, .17)), .062, "head", (1, 1, 1), "Eyes", seg=14, rows=10, squash=(1, 1, 1.35))
    s.spike(mid + V((0, 0, .22)), mid + V((.02, 0, .335)), .045, "head", (1, 1, 1), "Eyes", seg=8, flat=1)
    # A broken roof of slate-dark bronze, a wide rush hat over it and a ring on top.
    s.loft([{"at": mid + Z * (tall + z), "rx": r, "ry": r, "side": X, "front": Y, "bones": "head"} for z, r in ((.03, .175), (.05, .165), (.12, .085), (.16, .050), (.20, .048), (.22, .012))], seg=12, color=OLD_BRONZE)
    for i in range(760):
        a = rng.uniform(0, TAU)
        o = V((math.sin(a), math.cos(a), 0))
        ln = rng.uniform(.30, .44) * (1.1 + .12 * math.sin(a * 3))
        p = mid + Z * (tall + .19 + rng.uniform(0, .03)) + o * .03
        s.strand([p, p + o * ln * .45 - Z * .055, p + o * ln * .8 - Z * .125, p + o * ln - Z * rng.uniform(.18, .27)], .010 * rng.uniform(.6, 1.4), "head", shade(RUSH, rng.uniform(.45, 1.2)), "Detail", o * .35 + Z)
    # The crook, taller than he is, hung with caught wisps.
    w = j["weapon"][0]
    base, up = V((w.x + .03, w.y + .02, .05)), c.crown + .30
    shaft = [base, V((w.x + .01, w.y, w.z * .6)), w, V((w.x + .03, w.y + .02, w.z + .75)), V((w.x, w.y, up - .1))]
    hook = [V((w.x, w.y + .23 - .23 * math.cos(math.radians(t)), up - .1 + .26 * math.sin(math.radians(t)))) for t in (30, 65, 100, 135, 170, 205, 235)]
    c.root(shaft + hook, .026, BOG_OAK, "weapon", end=.55, gnarl=.22)
    for q, ln, k in ((hook[-1], .20, 1.0), (hook[3], .34, .8), (V((w.x + .02, w.y + .02, w.z + .72)), .22, .7)):
        q = q + Y * (.05 if k == .7 else 0)
        lamp = q - Z * ln
        s.tube([q, q.lerp(lamp, .5), lamp + Z * .05 * k], .003, "weapon", CORD, seg=4)
        for t in range(6):
            a = TAU * t / 6
            o = V((math.sin(a), math.cos(a), 0))
            s.tube([lamp + Z * .055 * k, lamp + o * .045 * k + Z * .025 * k, lamp + o * .048 * k - Z * .03 * k, lamp - Z * .062 * k], .0042, "weapon", OLD_BRONZE, seg=4)
        s.ball(lamp - Z * .004, .026 * k, "weapon", (1, 1, 1), "Eyes", seg=9, rows=7)
    c.finish((.50, 1.0, .72), budget=85000, dirt=1.0, wrinkle=.8, extra={"Horn": material("Horn", (.55, .36, .13), rough=.4, glow=(.06, .075, .03), paint=False)})
    dead_clips(c, hunch=.35, staff=True)
    c.save()


def bog_keener():
    c = Creature("bog_keener", "fae_woman", 1.80, hands=(CLAW, CLAW), arms=1.10, thin=lambda c: dried(c, .004, .02, .20, .012, .012))
    s, j, rng = c.s, c.j, c.s.rng
    c.skin(tanned((.25, .19, .14), (.12, .085, .06)))
    c.eyeballs(.0095, .005)
    waist, chest = j["hips"][0].z, j["chest"][1].z
    # A burial shroud of grey linen, black where it stood in the water.
    linen = paint(.40, .385, .32, "cloth")
    c.snug(lambda c: (c.arms < .5) & (c.points[:, 2] > waist - .05) & (c.w["head"] < .05) & (c.points[:, 2] < chest + .02), .009, shade(linen, .85), "Cloth", .009)
    c.drape(chest - .20, .05, .010, .20, linen, tears=.20, pleats=10, deep=.030, seed=2, nu=60, nv=34)
    c.drape(chest - .15, waist - .35, .026, .10, shade(linen, .72), tears=.50, pleats=8, deep=.022, seed=6, nu=52, nv=20)
    for z, t in ((chest - .25, .02), (waist + .06, -.015), (waist - .02, .02)):
        c.rope(z, .0085, .030, tilt=t, turns=1)
    c.shawl(.24, shade(linen, .62), seed=7, tears=.45)
    for n, f, sx in SIDES:  # torn sleeves
        a, b, h = j["upper_" + n][0], j["fore_" + n][0], j["hand_" + n][0]
        for i in range(120):
            k, t = rng.random(), rng.uniform(0, TAU)
            p = a.lerp(b, k * 1.1) if k < .9 else b.lerp(h, (k - .9) * 3)
            o = V((math.cos(t), math.sin(t), 0))
            q = c.near(p + o * .1, .006)[0]
            s.strand([q, q + o * .02 - Z * .05, q + o * .015 - Z * rng.uniform(.10, .26)], .022, c.bones_at(q), of(shade(linen, rng.uniform(.4, 1.0)), "hairy"), "Detail", o)
    # Long black hair, wet, with weed in it, hanging over half her face.
    black = paint(.045, .040, .030, "hairy")
    c.hair(black, 110, .74, .024, face=.45, lie=.75, bones=lambda p: blend(p.z, [(c.eye.z - .30, "chest"), (c.eye.z - .10, "head")]))
    c.hair(mix(MOSS, black, .4), 12, .66, .018, cap=False, face=.45, lie=.8, bones=lambda p: blend(p.z, [(c.eye.z - .30, "chest"), (c.eye.z - .10, "head")]))
    for _ in range(40):
        a = rng.uniform(0, TAU)
        p, n = c.near((math.sin(a) * .3, math.cos(a) * .3, chest + .01), .012, True)
        c.tuft(p, n, 40, .045, mix(MOSS, MOSS_LIGHT, rng.random() * .5), wide=.0028, spread=.05, droop=1.7)
    c.finish((.70, .95, 1.0), dirt=.80)
    dead_clips(c, hunch=.6)
    c.save()


def robed(c):
    """Under a floor-length robe there is no need for legs, and they would push through it at a run."""
    legs = sum(c.w[b + n] for b in ("thigh_", "shin_") for n in "rl" if b + n in c.w)
    return (c.points[:, 2] > c.j["hips"][0].z + .02) | (c.points[:, 2] < .16) | (legs + c.w["hips"] < .5)


def wide_sleeves(c, color, inner, flare=.055, hang_=.30):
    j = c.j
    for n, f, sx in SIDES:
        b, h = j["fore_" + n][0], j["hand_" + n][0]
        d = (h - b).normalized()

        def at(u, v, b=b, d=d, h=h):
            t = TAU * u
            side = d.cross(Y).normalized()
            o = side * math.cos(t) * .8 + d.cross(side) * math.sin(t)
            return b.lerp(h, .02 + .90 * v) + o * (.050 + flare * v ** 1.6) + (-Y * hang_ * .5 - Z * hang_) * v ** 1.8 * max(0, -o.y) * (1 + .12 * math.sin(t * 7))
        c.s.sheet(at, 26, 14, .003, "fore_" + n, lambda u, v: mix(color, inner, v), "Detail")


def turf_cutter():
    c = Creature("turf_cutter", "barrow_knight", 2.12, hands=(FIST, CLAW), thin=lambda c: dried(c, .005, .0, .02, .008, .010))
    s, j, rng = c.s, c.j, c.s.rng
    c.skin(tanned((.27, .15, .09), (.10, .062, .042)))
    c.eyeballs(.010, .006)
    waist, chest = j["hips"][0].z, j["chest"][1].z
    hide, wool = paint(.19, .115, .07, "leather"), paint(.16, .145, .115, "cloth")
    c.snug(lambda c: ((c.w["thigh_r"] + c.w["thigh_l"] + c.w["shin_r"] + c.w["shin_l"] + c.w["hips"]) > .5) & (c.points[:, 2] > .30), .010, wool, "Cloth", .012)
    c.drape(chest - .12, .42, .014, .05, hide, tears=.16, pleats=5, deep=.012, start=-.20, end=.20, seed=4, nu=36, nv=26)
    c.drape(waist + .04, waist - .34, .018, .08, shade(wool, .7), tears=.4, pleats=8, seed=5, start=.18, end=.82)
    c.rope(waist + .03, .015, .018, turns=3, tilt=.01)
    for sx in (-1, 1):  # creel straps
        c.root([V((sx * .15, .3, waist + .10)), V((sx * .17, .3, chest - .16)), V((sx * .15, .06, chest + .05)), V((sx * .13, -.2, chest - .06))], .015, hide, "chest", off=.018, end=1, gnarl=.05)
    # On his back a creel of willow, piled with wet turf.
    for k in range(13):
        z, w = chest - .52 + .045 * k, .17 + .006 * k
        s.tube([V((math.cos(a) * w, -.275 + math.sin(a) * w * .72, z + .012 * math.sin(a * 9 + k * math.pi))) for a in [TAU * i / 36 for i in range(37)]], .011, "chest", shade(paint(.30, .21, .12, "wood"), rng.uniform(.6, 1.2)), seg=5)
    for k in range(9):
        for lay in range(3):
            q = V((rng.uniform(-.10, .10), -.275 + rng.uniform(-.06, .06), chest - .10 + .10 * lay + rng.uniform(0, .05)))
            ax = (Matrix.Rotation(rng.uniform(0, 3), 3, "Z") @ Matrix.Rotation(rng.uniform(-.4, .4), 3, "X"))
            s.box(q, (.24, .11, .08), axes=ax, bones="chest", color=shade(PEAT, rng.uniform(.8, 1.5)))
            if lay == 2:
                c.tuft(q + Z * .04, Z, 40, .06, mix(MOSS, MOSS_LIGHT, rng.random()), "chest", wide=.003, spread=.09, droop=.5)
    # A rush hood hides all but his eyes.
    e = c.eye
    for i in range(1100):
        a = rng.uniform(0, TAU)
        o = V((math.sin(a), math.cos(a), 0))
        top = V((0, e.y - .10, c.crown + .05))
        mid = V((0, e.y - .085, e.z + .045)) + o * .135
        if o.y > .55:
            tip = mid + o * .05 - Z * rng.uniform(0, .05)
        else:
            tip = mid + o * rng.uniform(.10, .17) - Z * rng.uniform(.22, .36)
        s.strand([top + o * .01, top.lerp(mid, .55) + o * .035, mid, tip], .0085 * rng.uniform(.6, 1.4), "head", shade(RUSH, rng.uniform(.4, 1.15)), "Detail", o + Z * .5)
    for n, f, sx in SIDES:
        a, b = j["fore_" + n][0], j["hand_" + n][0]
        c.bark(a.lerp(b, .15), a.lerp(b, .92), .060, .046, "fore_" + n, hide, 6)
    # The slean: a turf spade with a second blade standing at its side.
    lo, hi = c.pole(.42, 1.95, .021)
    iron = paint(.36, .35, .33, "iron")
    def blade(point):
        x, y, z = point
        return lo + V((.8 * x + .6 * y, -.6 * x + .8 * y, z))
    s.sheet(lambda u, v: blade((0, (u - .5) * (.20 + .02 * v), .10 - .46 * v - .03 * math.sin(u * math.pi))), 8, 10, .014, "weapon", lambda u, v: shade(iron, 1.5 if v > .92 else .9), "Weapon")
    s.sheet(lambda u, v: blade((.16 * u + .004, .10 + .02 * v, .04 - .36 * v - .05 * u)), 6, 8, .012, "weapon", lambda u, v: shade(iron, 1.5 if u > .9 or v > .92 else .9), "Weapon")
    s.box(hi, (.05, .20, .04), bones="weapon", color=BOG_OAK)
    c.finish((1.0, .70, .25), dirt=.75)
    dead_clips(c, hunch=.6, staff=True, bow=.6)
    c.save()


def thornknight():
    c = Creature("thornknight", "ogham_seer", 2.15, hands=(FIST, FIST))
    s, j, rng = c.s, c.j, c.s.rng
    under, bark, silver = paint(.055, .06, .045, "leather"), paint(.24, .185, .13, "wood"), paint(.42, .40, .33, "iron")
    c.snug(lambda c: (c.points[:, 2] > -1) & (c.w["head"] < .9), .004, under, "Cloth", .003)
    waist, chest = j["hips"][0].z, j["chest"][1].z
    # Plates of living blackthorn grown to fit him.
    for z, r in ((chest - .10, 0), (chest - .20, 1), (chest - .30, 2), (chest - .39, 3), (chest - .47, 4)):
        m, q = c.ring(z - .05, band=.05)
        for i in range(9):
            a0 = TAU * (i + .5 * (r % 2)) / 9

            def at(u, v, a0=a0, z=z, m=m, q=q):
                a = a0 + (u - .5) * .98 * (1 - .55 * v ** 3)
                return V((0, m[1], z + .05 - .19 * v)) + V((math.sin(a), math.cos(a), 0)) * (q[int(a / TAU * 48) % 48] + .016 + .016 * math.sin(v * 3) + .012 * (1 - 2 * abs(u - .5)))
            s.sheet(at, 6, 7, .010, torso_bones(c), shade(bark, rng.uniform(.6, 1.25)), "Detail")
    for n, f, sx in SIDES:
        for a, b, r0, r1, k in (("upper_", "fore_", .066, .054, 6), ("fore_", "hand_", .058, .044, 6), ("thigh_", "shin_", .098, .070, 7), ("shin_", "foot_", .070, .054, 7)):
            c.bark(j[a + n][0].lerp(j[b + n][0], .12), j[a + n][0].lerp(j[b + n][0], .92), r0, r1, a + n, bark, k)
        sh, ft = j["upper_" + n][0], j["foot_" + n][0]
        for k in range(4):  # shoulder: broad plates that end in thorns
            def at(u, v, k=k, sh=sh, sx=sx):
                a = (u - .5) * 2.5
                return sh + V((sx * (.02 + (.10 + .035 * k) * math.sin(.35 + v * 1.25)), math.sin(a) * (.115 + .006 * k) * (1 - .25 * v), .085 - .035 * k - (.05 + .03 * k) * v + .03 * math.cos(a)))
            s.sheet(at, 9, 5, .010, {"chest": .4, "upper_" + n: .6}, shade(bark, rng.uniform(.7, 1.3)), "Detail")
        for k in range(7):
            q = sh + V((sx * rng.uniform(.02, .13), rng.uniform(-.09, .09), .07))
            c.root([q, q + V((sx * .05, rng.gauss(0, .03), .07)), q + V((sx * .10, rng.gauss(0, .05), rng.uniform(.12, .24)))], .013, BOG_OAK, {"chest": .4, "upper_" + n: .6}, end=.05, gnarl=.15)
        for i in range(4):
            o = V((sx * .02 * (i - 1.5), .11 - .02 * abs(i - 1.5), 0))
            c.root([ft + Z * .05 - Y * .05, ft + o * .6 - Z * .02, V((ft.x, ft.y, .02)) + o * 1.9], .030, BOG_OAK, "foot_" + n, end=.25, gnarl=.15)
    c.drape(waist + .05, .52, .020, .10, paint(.13, .055, .045, "cloth"), tears=.35, pleats=9, seed=3)
    for i in range(16):
        a = TAU * i / 16
        q = c.near((math.sin(a) * .3, math.cos(a) * .3, waist + .03), .030, True)[0]
        s.leaf(q + Z * .03, q - Z * .20, .075, V((math.sin(a), math.cos(a), 0)), c.cloth_bones, shade(bark, rng.uniform(.6, 1.2)), "Detail")
    for i in range(9):
        a = TAU * i / 9
        c.briar([V((math.sin(a + k * .5) * .3, math.cos(a + k * .5) * .3, waist + (chest - waist) * k / 5)) for k in range(6)], .008, .030, thorn=.034)
    for i in range(70):
        a = rng.uniform(0, TAU)
        q, n = c.near((math.sin(a) * .3, math.cos(a) * .3, rng.uniform(waist, chest)), .040, True)
        s.leaf(q, q + V((rng.gauss(0, .03), rng.gauss(0, .03), -.03)), .022, n, c.bones_at(q), mix(paint(.16, .22, .085, "leaf"), paint(.40, .22, .07, "leaf"), rng.random()), "Detail")
    # A closed helm of silver bark: two eye slits, a spine and a crest of thorns.
    e = c.eye
    m = V((0, e.y - .092, e.z))
    s.loft([{"at": m + V((0, y, z)), "rx": a, "ry": b, "side": X, "front": Y, "bones": "head"} for z, a, b, y in ((-.150, .050, .075, .035), (-.120, .078, .108, .018), (-.05, .100, .128, .004), (.0, .106, .130, 0), (.05, .106, .128, -.002), (.10, .088, .108, -.006), (.135, .050, .062, -.01), (.15, .012, .015, -.01))], seg=18, color=silver, mat="Weapon")
    s.sheet(lambda u, v: m + V(((u - .5) * .030 * (1.2 - v), .134 + .016 * (1 - abs(2 * u - 1)) - .10 * max(0, v - .6) ** 1.4 * 2, -.14 + .28 * v)), 4, 10, .008, "head", shade(silver, 1.2), "Weapon")
    for sx in (-1, 1):
        s.tube([m + V((sx * x, y, z)) for x, y, z in ((.020, .1315, -.002), (.045, .121, .004), (.072, .100, .014))], [.003, .0065, .003], "head", (1, 1, 1), "Eyes", seg=6)
        for k in range(6):
            q = m + V((sx * (.09 - .008 * k), .05 - .035 * k, .06 + .010 * k))
            c.root([q, q + V((sx * .025, -.085, .06 + .008 * k)), q + V((-sx * .036, -.19 - .017 * k, .11 + .014 * k))], .013, BOG_OAK, "head", end=.05, gnarl=.15)
    # A spear of blackthorn, and a shield woven from branches.
    lo, hi = c.pole(.10, 2.35, .018)
    s.sheet(lambda u, v: hi + V((0, (u - .5) * .13 * math.sin(math.pi * min(1, v * 1.0 + .08)) ** .8 * (1.15 - v), .40 * v)), 6, 10, .014, "weapon", shade(silver, 1.4), "Weapon")
    for k in range(5):
        a = TAU * k / 5
        q = hi + V((0, 0, -.03 * k))
        c.root([q, q + V((math.sin(a) * .06, math.cos(a) * .06, .03)), q + V((math.sin(a) * .08, math.cos(a) * .08, .12))], .008, BOG_OAK, "weapon", end=.05, gnarl=.1)
    g = j["hand_l"][0].lerp(j["fore_l"][0], .4) + V((-.10, .03, 0))
    # Staggered hedge stakes. The shield bends around the forearm.
    def hedge(u, v, lift=0):
        return g + V((.060 * u * u + lift + .20 * u - .065, .23 * u + .055 * v,
                      .42 * v + .13 * u - .07 * u * u))
    for i in range(15):
        u = (i - 7) / 7
        top = 1.05 + .14 * math.cos(2.5 * i) + .30 * u
        c.root([hedge(u, -.94 + .30 * u * u), hedge(u, 0), hedge(u, .65),
                hedge(u + .09, top, -.055)], .021, BOG_OAK, "fore_l", end=.06, gnarl=.12)
    for k in range(16):
        v = -.72 + .091 * k
        weave = [hedge(i / 14, v + .015 * math.cos(i),
                       .024 * math.cos(i * math.pi / 2 + k * math.pi)) for i in range(-14, 15)]
        s.tube(weave, .016, "fore_l", shade(bark, rng.uniform(.65, 1.25)), seg=6)
        if k % 2:
            tip = weave[0 if k % 4 == 1 else -1]
            c.root([tip, tip - X * .05, tip - X * .10 + Z * .065], .016, BOG_OAK, "fore_l", end=.04)
    c.finish((.75, 1.0, .35), dirt=.40)
    dead_clips(c, hunch=.12, staff=True, bow=.35)
    c.save()


def torso_bones(c):
    lo, hi = c.j["spine"][0].z, c.j["chest"][0].z
    return lambda p: blend(p.z, [(lo, "hips"), (lo + .04, "spine"), (hi + .03, "chest"), (9, "chest")])


def hollow_courtier():
    c = Creature("hollow_courtier", "ogham_seer", 1.98, hands=(LIMP, LIMP), arms=1.08)
    s, j, rng = c.s, c.j, c.s.rng
    c.skin(paint(.46, .47, .43, "hide"), keep=robed)
    waist, chest, neck = j["hips"][0].z, j["chest"][1].z, j["neck"][0].z
    robe, under = paint(.20, .085, .10, "cloth"), paint(.075, .055, .075, "cloth")
    c.snug(lambda c: (c.w["hand_r"] + c.w["hand_l"] < .4) & (c.points[:, 2] > waist - .06) & (c.w["head"] < .03) & (c.points[:, 2] < neck + .04), .007, robe, "Cloth", .004)
    c.drape(waist + .05, .02, .012, .20, lambda u, v: mix(under, (.02, .02, .025), v), tears=.06, pleats=13, deep=.026, seed=14, nu=64, nv=32)
    c.drape(chest - .16, .16, .018, .20, lambda u, v: mix(robe, under, v * .8), tears=.12, pleats=10, deep=.026, start=.06, end=.94, seed=15, nu=64, nv=34)
    wide_sleeves(c, robe, under, .075, .40)
    c.rope(waist + .06, .010, .030, OLD_GOLD, mat="Crown", turns=2)
    # A high collar of fern and feather.
    for k in range(3):
        for i in range(30):
            a = math.radians(40 + 280 * (i + .5 * (k % 2)) / 29)
            o = V((math.sin(a), math.cos(a), 0))
            q = V((0, j["neck"][0].y, neck - .01)) + V((o.x * .115, o.y * .085, 0))
            tip = q + o * (.10 + .035 * k) + Z * (.20 - .055 * k) * (1 - .35 * o.y)
            s.leaf(q, tip, .040, -o + Z * .4, "chest", mix(paint(.10, .15, .08, "leaf"), paint(.36, .24, .09, "leaf"), k / 3 + rng.uniform(0, .3)), "Detail", curl=.02)
    c.hair(paint(.50, .47, .38, "hairy"), 105, .52, .022, face=.35, lie=.7, bones=lambda p: blend(p.z, [(c.eye.z - .28, "chest"), (c.eye.z - .10, "head")]))
    # A mask of birch bark without a mouth.
    e, birch = c.eye, paint(.66, .62, .52, "hide")

    def mask(u, v):
        x = (u - .5) * .156 * (1 - .42 * max(0, .5 - v) ** 1.2 * 2)
        return V((x, e.y + .036 - 6.2 * x * x + .010 * math.exp(-(x / .012) ** 2) * (.4 < v < .8), e.z - .125 + .20 * v))
    s.sheet(lambda u, v: mask(u, v) - Y * .004, 14, 16, .006, "head", birch, "Detail")
    c.painted(mask, 28, 64, "head", lambda u, v: shade(birch, .25 if (int(v * 32) * 7919 + int(u * 7)) % 9 == 0 else 1.0), "Detail", Y)
    for sx in (-1, 1):
        s.tube([V((sx * x, mask(.5 + sx * x / .156, .62).y + .004, e.z + z)) for x, z in ((.016, -.006), (.034, .003), (.056, .012))], [.002, .0055, .002], "head", (1, 1, 1), "Eyes", seg=6)
        base = V((sx * .06, e.y - .02, e.z + .075))
        c.root([base, base + V((sx * .05, -.01, .10)), base + V((sx * .03, -.03, .22)), base + V((sx * .09, -.05, .33))], .010, BOG_OAK, "head", end=.1, gnarl=.25)
        c.root([base + V((sx * .05, -.01, .10)), base + V((sx * .12, .02, .17)), base + V((sx * .13, .02, .25))], .007, BOG_OAK, "head", end=.1, gnarl=.25)
    c.finish((1.0, .55, .85), dirt=.25, wrinkle=.2, extra={"Crown": material("Crown", rough=.3, metal=.9)})
    queen_clips(c)
    c.save()


def changeling():
    def unfinished(c):
        """A body somebody began and never finished: the face is only pressed in."""
        p = c.points.copy()
        e = np.array(c.eye)
        d = p - (0, e[1] - .085, e[2] - .01)
        r = np.linalg.norm(d / (.074, .098, .125), axis=1)
        k = (c.w["head"] > .75) * np.clip((p[:, 2] - e[2] + .13) / .04, 0, 1) * .88
        face = p + d * ((1 / np.maximum(r, .2) - 1) * k)[:, None]
        # One deep thumb press and a dragged brow in the unfinished clay.
        x, y, z = (face - e).T
        front = k * np.clip((y + .04) / .04, 0, 1)
        socket = np.exp(-((x + .03) / .023)**2 - ((z + .01) / .018)**2)
        ridge = np.exp(-((z - .017 - .27 * x) / .012)**2 - (x / .064)**4)
        face[:, 1] += front * (.012 * ridge - .017 * socket)
        return face
    c = Creature("changeling", "ogham_seer", 1.82, hands=(CLAW, CLAW), arms=1.16, thin=lambda c: dried(type("B", (), {**c.__dict__, "points": unfinished(c)})(), .004, .02, .16, 0, .0))
    s, j, rng = c.s, c.j, c.s.rng
    clay, bark = paint(.42, .39, .33, "hide"), paint(.10, .075, .05, "hide")
    c.skin(lambda p, w: mix(clay, bark, min(1, max(0, noise.noise(V(p) * 5) * 2.4 + .25)) if p[2] < c.eye.z - .1 else .05))
    waist, chest, e = j["hips"][0].z, j["chest"][1].z, c.eye
    for sx in (-1, 1):  # two holes with a light far inside, and a split for a mouth
        pit = V((sx * .031, e.y + (-.006 if sx < 0 else .005), e.z + .008 * sx))
        s.ball(pit, .015 if sx < 0 else .010, "head", (.02, .015, .01), seg=10, rows=6, squash=(1, .5, 1.5))
        s.ball(pit + Y * .007, .0028, "head", (1, 1, 1), "Eyes", seg=8, rows=5)
    s.tube([V((x, e.y + .013 - 5 * x * x, e.z - .059 + .22 * x)) for x in (-.034, -.017, 0, .017, .034)], [.001, .004, .0045, .004, .001], "head", (.02, .012, .01), seg=5)
    # Roots still hold it together.
    for i in range(14):
        a = TAU * i / 14
        c.root([V((math.sin(a + k * .45) * .3, math.cos(a + k * .45) * .3, waist - .05 + (chest - waist + .02) * k / 5)) for k in range(6)], .011, off=.004, end=.5, trunk=True)
    for n, f, sx in SIDES:
        for q in range(4):
            for a, b in (("upper_", "fore_"), ("fore_", "hand_"), ("thigh_", "shin_"), ("shin_", "foot_")):
                h, t = j[a + n][0], j[b + n][0]
                c.root([h.lerp(t, k / 4) + V((math.cos(q * 1.57 + k * .7), math.sin(q * 1.57 + k * .7), 0)) * .12 for k in range(5)], .009, off=.003, end=.6)
    for k in range(9):
        a = math.radians(-150 + 300 * k / 8 + 180)
        q = V((math.sin(a) * .06, e.y - .09 + math.cos(a) * .08, e.z + .07))
        c.root([q, q + V((math.sin(a) * .07, math.cos(a) * .07, .06)), q + V((math.sin(a) * .10, math.cos(a) * .10, .17 * rng.uniform(.6, 1.3)))], .023 if k in (2, 3) else .011, ROOT, "head", end=.07, gnarl=.4)
    c.drape(waist + .06, waist - .30, .012, .06, paint(.10, .115, .06, "cloth"), tears=.5, pleats=7, seed=21)
    for z in (0, .05, .10, .15):
        for i in range(34):
            a = TAU * (i + rng.random()) / 34
            q = c.near((math.sin(a) * .3, math.cos(a) * .3, waist + .04 - z), .026, True)[0]
            o = V((math.sin(a), math.cos(a), 0))
            s.leaf(q, q - Z * .10 + o * .02, .05, o, c.cloth_bones, mix(paint(.14, .17, .06, "leaf"), paint(.34, .18, .06, "leaf"), rng.random()), "Detail")
    for _ in range(50):
        a = rng.uniform(0, TAU)
        q, n = c.near((math.sin(a) * .3, math.cos(a) * .3, chest + rng.uniform(-.07, .0)), .004, True)
        c.tuft(q, n * .5, 40, .035, mix(MOSS, MOSS_LIGHT, rng.random()), wide=.0026, spread=.05, droop=1.6)
    c.finish((.85, 1.0, .60), dirt=.45, wrinkle=.6)
    dead_clips(c, hunch=.9)
    c.save()


def swollen(p, eye):
    """Skin that was weeks under bog water: slate blue, blotched violet where the blood settled, dark veins."""
    c = (.31, .335, .385)
    blotch = ease(min(1, max(0, (noise.noise(p * 6.5) + .25) / .6)))
    c = mix(c, (.29, .19, .32), min(1, .60 * blotch + .55 * max(0, 1 - p.z / .9)))
    q = p + noise.noise_vector(p * 14) * .02
    vein = max(0, 1 - abs(noise.noise(q * 17)) * 15) * max(0, noise.noise(p * 5 + V((9, 0, 0))) + .45)
    c = mix(c, (.13, .08, .24), min(1, .75 * vein))
    c = mix(c, (.50, .53, .50), .28 * ease(min(1, max(0, (noise.noise(p * 10) - .15) / .4))))
    for sx in (-1, 1):  # bruised round the eyes
        c = mix(c, (.17, .08, .24), .75 * math.exp(-((p - V((sx * eye.x, eye.y, eye.z))).length / .026) ** 2))
    return mix(c, (.16, .08, .22), .8 * math.exp(-(p.x / .026) ** 2 - ((p.z - eye.z + .066) / .008) ** 2) * (p.y > eye.y - .05))


def drowned_rower():
    """A ferryman of the Hollow Court. He rowed the lost to the mound in a boat of hide and hazel (a
    currach), and drowned under it. He still carries it on his back, the way such boats are carried."""
    def puffed(c):
        """Water swells a face unevenly: one cheek, heavy lids (one almost shut), split lips."""
        p, e = c.points.copy(), np.array(c.eye)
        skin = (c.w["head"] > .5) & ~c.eyes

        def bump(at, wide, by):
            d = np.linalg.norm((p - np.array(at)) / np.array(wide), axis=1)
            p[skin] += (np.exp(-d ** 2)[:, None] * np.array(by))[skin]
        for sx, k in ((1, 1.0), (-1, .35)):
            bump((sx * .050, e[1] - .012, e[2] - .050), (.030, .040, .030), (sx * .013 * k, .010 * k, -.006 * k))  # cheek
            bump((sx * .055, e[1] - .040, e[2] - .095), (.030, .045, .026), (sx * .010 * k, .003 * k, -.010 * k))  # jowl
            bump((sx * e[0], e[1] + .006, e[2] - .017), (.019, .020, .009), (0, .008 * k + .002, .002 * k))  # bag under the eye
            bump((sx * e[0], e[1] + .006, e[2] + .013), (.021, .022, .010), (0, .007 * k + .002, -.010 * k - .002))  # upper lid
        bump((.010, e[1] + .015, e[2] - .070), (.020, .020, .009), (.003, .007, -.003))
        bump((0, e[1] - .02, e[2] - .115), (.045, .040, .022), (0, .004, -.007))
        return p
    c = Creature("drowned_rower", "drowned_raider", 1.88, hands=(FIST, CLAW), thin=puffed)  # the name in the files; players see Drowned Ferryman
    s, j, rng = c.s, c.j, c.s.rng
    c.skin(WHITE, keep=lambda c: (c.arms > .3) | (c.w["head"] > .02) | (c.w["neck"] > .3) | (c.points[:, 2] < .56))
    s.dyes["Skin"] = lambda p: swollen(V(p), c.eye)
    c.eyeballs(.0105, .003)
    waist, chest, e = j["hips"][0].z, j["chest"][1].z, c.eye
    # A long linen shirt, once saffron yellow, and a sash of rushes.
    linen = paint(.27, .205, .105, "cloth")
    c.snug(lambda c: (c.w["head"] < .05) & (c.points[:, 2] > waist - .06) & (c.points[:, 2] < chest - .04) & (c.w["fore_r"] + c.w["fore_l"] + c.w["hand_r"] + c.w["hand_l"] < .3), .013, shade(linen, .8), "Cloth", .014)
    c.drape(chest - .125, waist - .02, .018, .030, lambda u, v: shade(linen, 1.05 - .3 * v), tears=.05, pleats=17, deep=.012, seed=33, nu=60, nv=20, bones=torso_bones(c))
    c.drape(waist + .06, .46, .014, .11, lambda u, v: mix(linen, paint(.07, .058, .04, "cloth"), v ** .8), tears=.36, pleats=12, deep=.022, seed=31, nu=60, nv=26)
    c.rope(waist + .035, .012, .040, turns=3, tilt=.012)
    c.shawl(.20, paint(.105, .125, .085, "cloth"), seed=34)
    c.hair(paint(.060, .048, .036, "hairy"), 70, .30)
    # The boat. `t` runs from the stern at his calves to the bow over his head; `a` goes across it.
    back, front = V((0, -.56, .50)), V((0, .02, 2.12))
    d = (front - back).normalized()
    out = V((0, -d.z, d.y))

    def hull(t, a, lift=0.0):
        w = .43 * math.sin(math.pi * min(1, .13 + .80 * t)) ** .62 * (1 - .50 * max(0, t - .72) / .28)
        deep = .33 * math.sin(math.pi * min(1, .16 + .72 * t)) ** .6
        middle = back.lerp(front, t) + Y * (.46 * max(0, t - .66) ** 1.5 / .34 ** .5) - Z * (.10 * max(0, t - .8))
        q = math.radians(a)
        return middle + X * ((w + lift) * math.copysign(abs(math.sin(q)) ** .8, q)) + out * ((deep + lift) * max(0, math.cos(q)) ** .75)
    hazel, tar = paint(.33, .235, .14, "wood"), paint(.085, .062, .046, "hide")
    gone = {(2, 0), (4, 3), (6, 1)}  # panels the bog has eaten
    for i in range(8):
        for k in range(4):
            seed = rng.uniform(0, 50)

            def panel(u, v, i=i, k=k, seed=seed):
                rag = .5 * noise.noise(V((u * 5 + seed, v * 5, 1)))
                u2, v2 = u, v
                if (i, k) in gone:  # what is left is a torn flap along one side
                    v2 = v * (.34 + rag * .7)
                a = -90 + 45 * (k + u2 * 1.05 - .025)
                sag = -.022 * math.sin(math.pi * u) * math.sin(math.pi * v)
                return hull((i + v2 * 1.04) / 8.04, max(-90, min(90, a)), .012 + sag + .006 * noise.noise(V((u * 4 + seed, v * 4, 7))))
            tone = shade(tar, rng.uniform(.75, 1.7))
            s.sheet(panel, 7, 7, .006, "chest", lambda u, v, tone=tone: shade(tone, .6 if v < .07 or u < .05 else 1.0), "Detail", under=shade(paint(.20, .135, .085, "hide"), rng.uniform(.7, 1.1)))
    for i in range(9):  # ribs of bent hazel, and laths along them
        s.tube([hull(min(.995, i / 8), a, -.010) for a in range(-90, 91, 12)], .0125, "chest", shade(hazel, rng.uniform(.7, 1.15)), seg=6)
    for a in (-66, -40, -14, 14, 40, 66):
        s.tube([hull(t / 24, a, -.022) for t in range(25)], .0085, "chest", shade(hazel, rng.uniform(.7, 1.1)), seg=5)
    for sx in (-1, 1):  # the rim, two rods lashed together
        for lift in (.004, .026):
            c.root([hull(t / 12, 90 * sx, lift) for t in range(13)], .0150, hazel, "chest", end=1, gnarl=.10)
        for t in range(26):
            q, nx = hull(t / 25, 90 * sx, .015), hull(min(1, t / 25 + .01), 90 * sx, .015)
            s.tube([q + (X * math.cos(k) + out * math.sin(k)) * .030 + (nx - q) * k * .10 for k in [TAU * m / 8 for m in range(10)]], .0045, "chest", shade(CORD, rng.uniform(.5, 1.0)), seg=4)
    for t in (.30, .56):  # the seat boards
        l, r_ = hull(t, -88, -.02), hull(t, 88, -.02)
        s.loft([{"at": l.lerp(r_, k / 6) + out * (.05 + .01 * math.sin(k)), "rx": .055, "ry": .011, "side": d, "front": out, "bones": "chest"} for k in range(7)], seg=8, color=shade(hazel, .75), power=4)
    # Ropes that hold it on his shoulders.
    for sx in (-1, 1):
        sh = V((sx * .135, 0, chest))
        way = [hull(.80, 60 * sx, -.02)] + [c.near(sh + V(q), .014, True)[0] for q in ((0, -.05, .06), (0, .06, .04), (-sx * .01, .16, -.08), (sx * .02, .16, -.20), (sx * .07, .06, -.30))] + [hull(.44, 70 * sx, -.02)]
        c.cord(way, .012, bones="chest")
    # What grows on a boat that lay in a bog.
    for _ in range(150):
        t, a = rng.random(), rng.uniform(-85, 85)
        if noise.noise(V((t * 4, a / 30, 3))) > -.05:
            for _ in range(30):
                t2, a2 = min(1, max(0, t + rng.gauss(0, .022))), max(-90, min(90, a + rng.gauss(0, 7)))
                q = hull(t2, a2, .004)
                n = (q - hull(t2, a2, -.05)).normalized()
                g = shade(mix(MOSS, MOSS_LIGHT, rng.random() * .8), rng.uniform(.6, 1.2))
                s.strand([q, q + n * .014 - Z * .006, q + n * .012 - Z * rng.uniform(.018, .045)], .0095, "chest", g, "Leaf", n)
    for sx in (-1, 1):  # weed trails from the rim
        for i in range(44):
            q = hull(.06 + .90 * rng.random() ** .8, 90 * sx, .02)
            ln = rng.uniform(.10, .38)
            s.lock(q, q + X * sx * .02 - Z * ln * .5, q + V((sx * rng.uniform(0, .05), rng.gauss(0, .03), -ln)), .016, .4, "chest", shade(mix(KELP_GREEN, RUSH, rng.random() * .5), rng.uniform(.7, 1.3)), "Hairy")
    # A lantern hangs from the bow, right before his face, with somebody's wisp in it.
    bow = hull(.99, 0, .0)
    lamp = V((.0, max(e.y + .22, bow.y + .02), e.z - .10))
    c.root([bow - d * .10, bow + V((0, .05, .02)), V((0, lamp.y, bow.z + .01))], .014, hazel, "chest", end=.7, gnarl=.1)
    top = V((0, lamp.y, bow.z + .01))
    lamp = V((0, lamp.y, max(lamp.z, top.z - .36)))
    s.tube([top, top.lerp(lamp, .5), lamp + Z * .075], .0035, "chest", CORD, seg=4)
    for k in range(7):
        a = TAU * k / 7
        o = V((math.sin(a), math.cos(a), 0))
        s.tube([lamp + Z * .080, lamp + o * .044 + Z * .045, lamp + o * .056 - Z * .01, lamp + o * .040 - Z * .062, lamp - Z * .075], .0048, "chest", shade(hazel, .8), seg=5)
    for z, r_ in ((.040, .047), (-.012, .058), (-.058, .043)):
        s.tube([lamp + V((math.sin(TAU * k / 16) * r_, math.cos(TAU * k / 16) * r_, z)) for k in range(17)], .0045, "chest", shade(hazel, .9), seg=5)
    s.ball(lamp - Z * .008, .027, "chest", (1, 1, 1), "Eyes", seg=10, rows=7, squash=(1, 1, 1.35))
    for _ in range(26):  # bog weed caught on his arms, chest and sash
        n_ = rng.choice("rl")
        q = rng.choice((j["fore_" + n_][0].lerp(j["hand_" + n_][0], rng.uniform(.1, .7)), j["upper_" + n_][0].lerp(j["fore_" + n_][0], rng.uniform(.5, 1)), V((rng.uniform(-.16, .16), .2, waist + rng.uniform(.0, .06)))))
        p, n = c.near(q + V((rng.gauss(0, .05), .10, .04)), .006)
        ln = rng.uniform(.08, .24)
        s.lock(p, p + n * .012 - Z * ln * .5, p + n * .006 - Z * ln, .013, .4, c.bones_at(p), shade(mix(KELP_GREEN, MOSS, rng.random()), rng.uniform(.7, 1.3)), "Hairy")
    # Rag wrappings on the shins.
    for n, f, sx in SIDES:
        a, b = j["shin_" + n][0], j["foot_" + n][0]
        c.cord([c.near(a.lerp(b, .12 + .80 * k / 60) + V((math.cos(k * .8), math.sin(k * .8), 0)) * .14, .008)[0] for k in range(61)], .008)
    # The long narrow oar such boats use: hardly any blade. It broke, and he tied it together.
    wood = paint(.30, .225, .15, "wood")
    lo, hi = c.pole(.04, 1.50, .021, wood, .05)
    s.sheet(lambda u, v: lo + V(((u - .5) * (.044 + .062 * min(1, v * 1.6)), .009 * math.cos((u - .5) * 3), .62 - .60 * v + (.035 * noise.noise(V((u * 6, 1, 1))) if v > .94 else 0))), 6, 16, .020, "weapon", lambda u, v: shade(wood, 1.9 if u < .16 or v > .93 else .7 + .3 * abs(math.sin(u * 9))), "Detail")
    w = j["weapon"][0]
    c.root([V((w.x + .045, w.y + .01, 1.30)), V((w.x + .03, w.y + .02, 1.60)), V((w.x + .035, w.y, 2.05))], .020, wood, "weapon", end=.85, gnarl=.08)
    for z in (1.33, 1.44):
        c.cord([V((w.x + .032 + math.cos(k * .9) * .036, w.y + .01 + math.sin(k * .9) * .030, z + .003 * k)) for k in range(26)], .0062, bones="weapon")
    c.finish((.45, 1.0, .75), dirt=.75, budget=52000)
    dead_clips(c, hunch=.55, staff=True, bow=.6)
    c.save()


KELP_GREEN = paint(.10, .14, .06, "hairy")


def light(name, many):
    """Wisps: a flame that something caged in thorns and rushes. `many` small ones make a swarm."""
    figure.empty_scene()
    s = figure.part("body")
    rng = s.rng
    bones, at = {"root": (None, (0, 0, 0), (0, .2, 0)), "hips": ("root", (0, 0, 1.3), (0, 0, 1.4))}, []
    for i in range(many):
        k = 1.0 if many == 1 else rng.uniform(.26, .46)
        # A loose halo with two outriders. Keep the existing drift bones.
        radius = .245 + .025 * i if i < many - 2 else .64
        q = V((0, 0, 1.35)) if many == 1 else V((math.sin(i * 2.4) * radius, math.cos(i * 2.4) * radius, 1.35 + rng.uniform(-.14, .14) + radius * math.cos(i * 2.4)))
        bones[f"wisp_{i}"] = ("hips", q, q + Z * .1)
        bones[f"tail_{i}"] = (f"wisp_{i}", q - Z * .10 * k, q - Z * .4 * k)
        at.append((q, k))
    arm = skeleton(name, bones)
    for i, (q, k) in enumerate(at):
        b, tail = f"wisp_{i}", f"tail_{i}"
        s.loft([{"at": q + V((.012 * math.sin(z * 30) * k, 0, z * k)), "rx": r * k, "ry": r * k, "side": X, "front": Y, "bones": b} for z, r in ((-.09, .01), (-.07, .05), (-.02, .078), (.04, .066), (.11, .036), (.18, .014), (.23, .002))], seg=12, color=(1, 1, 1), mat="Eyes")
        for n in range(15 if many == 1 else 8):  # the cage
            a, r, path = rng.uniform(0, TAU), .135 * k, []
            for z in range(9):
                t = -1.45 + 2.9 * z / 8
                a += rng.uniform(-.28, .42)
                path.append(q + V((math.cos(t) * math.sin(a) * r, math.cos(t) * math.cos(a) * r, math.sin(t) * r * 1.25 + .03 * k)))
            s.tube(path, [.0085 * k * rng.uniform(.6, 1.3) for _ in path], b, shade(BOG_OAK, rng.uniform(.8, 1.8)), seg=6)
            for p in path[1:-1:2]:
                o = (p - q).normalized()
                s.spike(p, p + (o + V((rng.gauss(0, .5), rng.gauss(0, .5), rng.gauss(0, .5)))).normalized() * .05 * k, .007 * k, b, shade(BOG_OAK, 1.6), seg=4, flat=1)
        for _ in range(110 if many == 1 else 34):  # wet rushes and rag trail below it
            a = rng.uniform(0, TAU)
            o = V((math.sin(a), math.cos(a), 0))
            p, ln = q - Z * .12 * k + o * .05 * k, rng.uniform(.25, .80) * k
            sway = V((rng.gauss(0, .06), rng.gauss(0, .06), 0)) * k
            s.strand([p, p - Z * ln * .3 + o * .05 * k, p - Z * ln * .65 + sway, p - Z * ln + sway * 2], .011 * k * rng.uniform(.5, 1.6), tail, shade(rng.choice((RUSH, MOSS, paint(.34, .33, .27, "hairy"))), rng.uniform(.5, 1.3)), "Detail", o)
        for sx in (-1, 1):  # four thin wings, like a dragonfly's
            for up in (0, 1):
                def wing(u, v, sx=sx, up=up, q=q, k=k):
                    w = (.093 if up and many == 1 else .055) * math.sin(math.pi * min(1, .06 + .92 * v)) ** .6
                    return q + V((sx * (.09 + .50 * v), -.05 - .13 * v + .008 * math.sin(u * 9), .05 + (.26 if up else -.02) * v + (u - .5) * 2 * w)) * k
                s.sheet(wing, 5, 12, .0015 * k, b, lambda u, v: shade(paint(.40, .52, .46, "leaf"), 1.7 if up and v > .81 else .45 if abs((v * 9 + u * 2) % 1 - .5) > .42 or u < .1 else 1.0), "Detail")
    c = Creature.__new__(Creature)
    c.soft = {}  # Wisps skip the humanoid constructor and have no painted sheets.
    c.name, c.s, c.arm, c.eye = name, s, arm, V((0, 0, 9))
    c.finish((.45, 1.0, .75), dirt=.01, wrinkle=0, budget=14000 if many == 1 else 45000)
    m = Mover(arm)

    def drift(t, fast=1.0, lean=0.0, spread=1.0):
        p = {"move": (.05 * math.sin(TAU * t), 0, .06 * math.sin(TAU * t * 2)), "hips": (lean, 0, 0)}
        for i in range(many):
            a = TAU * t + i * 1.7
            p[f"wisp_{i}"] = (9 * math.sin(a), 7 * math.cos(a), 24 * math.sin(a * 1 + i) * spread)
            p[f"tail_{i}"] = (12 * math.sin(a - 1.2) - lean, 10 * math.cos(a - 1.2), 0)
        return p
    m.clip("idle", 3.0, drift, step=4)
    m.clip("run", 1.2, lambda t: drift(t, 1, -22))
    m.clip("windup", 1.0, lambda t: plus(drift(t), {"move": (0, -.15 * ease(t), .18 * ease(t)), "hips": (16 * t, 0, 0)}))
    m.clip("release", .7, lambda t: plus(drift(t), {"move": (0, .5 * math.sin(math.pi * t), .18 * (1 - t)), "hips": (16 - 46 * math.sin(math.pi * t) - 16 * t, 0, 0)}), step=1)
    m.clip("swing", .6, lambda t: plus(drift(t), {"move": (0, .35 * math.sin(math.pi * t), 0), "hips": (-30 * math.sin(math.pi * t), 0, 0)}), step=1)
    m.clip("death", 1.0, lambda t: plus(drift(t * .3), {"move": (0, 0, -1.2 * t * t), "hips": (70 * t, 0, 40 * t)}), step=1)
    c.save()


def will_o_wisp():
    light("will_o_wisp", 1)


def wisp_swarm():
    light("wisp_swarm", 11)


OGHAM = ((1, 3), (-1, 2), (0, 4), (1, 5), (-1, 1), (0, 2), (1, 1), (-1, 4))


def siofra():
    c = Creature("siofra", "fae_woman", 1.98, hands=(LIMP, LIMP), arms=1.05)
    s, j, rng = c.s, c.j, c.s.rng
    pale = paint(.66, .60, .56, "hide")
    c.skin(lambda p, w: mix(pale, (.22, .30, .27), .75 * sum(v for k, v in w.items() if k[:-2] in ("hand",))), keep=robed)
    c.eyeballs(.0118, .000)
    waist, chest, neck = j["hips"][0].z, j["chest"][1].z, j["neck"][0].z
    # A gown the colour of deep moss over black water, closed to the throat.
    gown, dark = paint(.060, .115, .085, "cloth"), paint(.030, .042, .040, "cloth")
    c.snug(lambda c: (c.arms < 2) & (c.w["hand_r"] + c.w["hand_l"] < .4) & (c.points[:, 2] > waist - .06) & (c.w["head"] < .03) & (c.points[:, 2] < neck + .03), .006, gown, "Main", .003)
    c.drape(waist + .03, .015, .010, .36, lambda u, v: mix(gown, dark, v), tears=.05, pleats=13, deep=.034, seed=4, nu=72, nv=36)
    c.drape(waist + .035, .22, .020, .40, lambda u, v: mix(paint(.13, .20, .13, "cloth"), gown, v), tears=.22, pleats=11, deep=.030, start=.09, end=.91, seed=9, nu=64, nv=30)
    # Living leaves lie over the bodice like scales.
    leaf = paint(.16, .22, .085, "leaf")
    for row in range(9):
        z = waist + .02 + (chest - .02 - waist - .02) * row / 8
        for i in range(26):
            a = TAU * (i + .5 * (row % 2)) / 26
            p, n = c.near((math.sin(a) * .3, math.cos(a) * .3, z), .010, True)
            s.leaf(p, p - Z * .066 + n * .012, .034, n, c.bones_at(p), mix(leaf, paint(.42, .25, .08, "leaf"), rng.random() ** 2.2), "Detail")
    # Around her hips hang strips of linen with the names she stole, in Ogham that still glows.
    m, r = c.ring(waist, band=.04)
    for i in range(15):
        a = TAU * (i + .5) / 15
        o, sd = V((math.sin(a), math.cos(a), 0)), V((math.cos(a), -math.sin(a), 0))
        ln, q = rng.uniform(.48, .82), r[int(a / TAU * 48) % 48]
        bend = rng.uniform(-.03, .03)
        lay = lambda u, v, o=o, sd=sd, ln=ln, q=q, bend=bend: V((0, m[1], waist + .025 - ln * v)) + o * (q + .040 + .46 * (ln * v) ** 1.35 + .010 * math.sin(v * 9 + ln * 20)) + sd * ((u - .5) * .046 + bend * v)  # noqa: E731
        s.sheet(lay, 2, 14, .003, c.cloth_bones, paint(.50, .45, .33, "cloth"))
        up = lambda v, u=.5, k=.0045: lay(u, v) + o * k  # noqa: E731
        s.tube([up(.10 + .8 * k / 9) for k in range(10)], .0016, c.cloth_bones, (1, 1, 1), "Name", seg=3)
        for k in range(9):
            side, many = OGHAM[(i * 3 + k) % 8]
            for e in range(many):
                v = .12 + .088 * k + .013 * e
                s.tube([up(v, .5 if side else .22), up(v, .5 + .34 * (side or .82))], .0018, c.cloth_bones, (1, 1, 1), "Name", seg=3)
    c.rope(waist + .035, .010, .030, OLD_GOLD, mat="Crown")
    # Open sleeves that reach the knee.
    for n, f, sx in SIDES:
        a, b, h = j["upper_" + n][0], j["fore_" + n][0], j["hand_" + n][0]
        d = (h - b).normalized()
        def sleeve_at(u, v, a=b, d=d, h=h, sx=sx):
            t = TAU * u
            q = a.lerp(h, .02 + .90 * v)
            side = d.cross(Y).normalized()
            hang = max(0, -(side * math.cos(t) + d.cross(side) * math.sin(t)).y)
            wide = .046 + .055 * v ** 1.6
            return q + (side * math.cos(t) * .8 + d.cross(side) * math.sin(t)) * wide + (-Y * .16 - Z * .30) * v ** 1.8 * hang * (1 + .12 * math.sin(t * 7))
        s.sheet(sleeve_at, 26, 14, .003, "fore_" + n, lambda u, v: mix(gown, paint(.13, .20, .13, "cloth"), v), "Detail")
    # The mantle: four wings of a great moth, folded down her back.
    pale_wing, rust, night = paint(.52, .56, .40, "hairy"), paint(.38, .20, .09, "hairy"), paint(.06, .06, .05, "hairy")
    for sx in (-1, 1):
        for low, (span, drop, rise) in enumerate(((.62, .50, .30), (.46, .98, .02))):
            root = V((sx * .045, -.115, chest - .02 - .12 * low))

            def wing(u, v, sx=sx, low=low, span=span, drop=drop, rise=rise, root=root):
                a = u * 1.0
                out = span * v * (math.cos(a * 1.35) * .95 + .16) * (1 + .05 * math.sin(a * 22) * v)
                z = v * (rise * (1 - a) ** 1.5 - drop * a ** 1.1)
                return root + V((sx * out, -.05 - .20 * v - .12 * v * (1 - a) + .02 * math.sin(a * 14) * v, z))

            def scale(u, v, low=low):
                eye = math.hypot((u - .46) * 1.4, v - .62)
                if eye < .055:
                    return night
                if eye < .10:
                    return paint(.80, .72, .42, "hairy")
                if eye < .135:
                    return rust
                vein = abs((u * 9) % 1 - .5) > .44
                c_ = mix(pale_wing, rust, max(0, min(1, (v - .80) * 6)) * .9 + (.35 if u < .07 else 0))
                if u < .055 and not low:
                    return mix(c_, (.86, .83, .65), .88)
                return shade(c_, (.55 if vein else 1.0) * (.75 + .3 * v))
            c.painted(wing, 72, 52, "cape_1", scale, "Leaf", (0, 1, 0))
            for i in range(420):  # fur along the front edge and the shoulders
                v = rng.random()
                p = wing(.01, v)
                s.strand([p, p + V((sx * .008, .012, .012)), p + V((sx * .02, rng.gauss(0, .014), .030))], .003, "cape_1", shade(rust, rng.uniform(.6, 1.3)), "Hairy", Y)
    for i in range(1900):  # a ruff of moth fur
        a = rng.uniform(0, TAU)
        o = V((math.sin(a), math.cos(a), 0))
        p = V(c.shoulders.find_nearest(V((o.x * .15, -.02 + o.y * .13, neck - .015 - .030 * max(0, o.y) + rng.uniform(-.015, .02))))[0]) + o * .004
        ln = rng.uniform(.05, .11)
        s.strand([p, p + o * ln * .55 + Z * ln * (.30 - .3 * max(0, o.y)), p + o * ln - Z * ln * (.12 + .4 * max(0, o.y))], .0052, {"chest": .8, "neck": .2}, shade(mix(pale_wing, rust, rng.random() ** 3), rng.uniform(.6, 1.25)), "Hairy", o + Z * .5)
    # White hair to the waist.
    white = paint(.72, .74, .68, "hairy")
    c.hair(white, 130, .70, .022, face=.40, lie=.70, bones=lambda p: blend(p.z, [(c.eye.z - .30, "chest"), (c.eye.z - .10, "head")]))
    # A crown of hawthorn, grown into antlers, with red haws and a thin gold moon.
    top = c.eye.z + .055
    m2, r2 = c.ring(top, band=.014)
    for k in range(3):
        c.root([V((math.sin(a) * (r2[int(a / TAU * 48) % 48] + .012), m2[1] + math.cos(a) * (r2[int(a / TAU * 48) % 48] + .012), top + .010 * math.sin(a * 4 + k * 2))) for a in [TAU * i / 14 for i in range(14)] + [0]], .0065, BOG_OAK, "head", end=.95, gnarl=.4)
    for sx in (-1, 1):
        beam = [V((sx * .070, m2[1] + .045, top)), V((sx * .125, m2[1] + .03, top + .11)), V((sx * .215, m2[1] - .02, top + .22)), V((sx * .235, m2[1] - .03, top + .36)), V((sx * .175, m2[1] - .01, top + .50))]
        c.root(beam, .015, BOG_OAK, "head", end=.22, gnarl=.22)
        for i, (k, ln) in enumerate(((0, .13), (1, .20), (1, .12), (2, .19), (2, .11), (3, .15), (3, .10))):
            q = beam[k].lerp(beam[k + 1], rng.uniform(.3, .9))
            d = V((sx * (.8 if i % 2 else -.35), .55 if i % 3 else -.4, .75)).normalized()
            c.root([q, q + d * ln * .5, q + d * ln + Z * .03], .008, BOG_OAK, "head", end=.08, gnarl=.3)
            for _ in range(3):
                h = q + d * ln * rng.uniform(.3, .9) + V((rng.gauss(0, .012), rng.gauss(0, .012), -.012))
                s.ball(h, .0075, "head", paint(.45, .03, .025, "leather"), seg=7, rows=5)
            for _ in range(4):
                h = q + d * ln * rng.uniform(.2, .95)
                o = V((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, .6))).normalized()
                s.leaf(h, h + o * .036, .020, Z, "head", mix(leaf, paint(.42, .25, .08, "leaf"), rng.random()), "Detail")
    c.finish((.70, 1.0, .82), budget=66000, dirt=.28, wrinkle=0.0, extra={"Crown": material("Crown", rough=.3, metal=.9), "Name": material("Name", (.6, 1, .75), glow=(.45, 1.0, .65), paint=False)})
    queen_clips(c)
    c.save()


# ------------------------------------------------------------------ movement
def queen_clips(c):
    """She never hurries: upright, chin high, drifting more than walking."""
    m = Mover(c.arm)
    base = {"move": (0, 0, -.015), "hips": (0, 2, 12), "spine": (2, -2, -3), "chest": (5, -2, -5), "neck": (-2, 0, -2), "head": (-6, 4, -3), "foot_l": (.06, 0, 0, 0), "foot_r": (-.06, 0, 0, .01),
        "upper_r": (10, -14, 0), "fore_r": (62, 0, 0), "hand_r": (10, 0, 0), "upper_l": (2, 12, 0), "fore_l": (24, 0, 0), "cape_1": (0, 0, 0)}

    if c.name == "hollow_courtier":
        base["upper_l"] = (8, 36, 0)

    def idle(t):
        a, b = math.sin(TAU * t), math.sin(TAU * t - 1)
        return plus(base, {"move": (0, 0, .006 * b), "chest": (1.5 * b, 0, a), "head": (-b, 0, 3 * a), "fore_r": (5 * b, 0, 0), "hand_r": (6 * a, 0, 0), "upper_l": (0, 2 * b, 0), "cape_1": (3 * b, 0, 0), "robe_b": (2 * a, 0, 0), "robe_f": (-2 * a, 0, 0)})

    def run(t):
        w = math.sin(TAU * t)
        p = plus(base, {"move": (0, .02, -.02 + .012 * abs(w)), "hips": (-6, 0, 5 * w), "chest": (-2, 0, -5 * w), "robe_f": (10, 0, 0), "robe_b": (-20, 0, 0), "cape_1": (-10 + 3 * w, 0, 0), "upper_l": (-10, 0, 0), "upper_r": (-8, 0, 0)})
        for n, o in (("r", 0), ("l", .5)):
            u = (t + o) % 1
            p["foot_" + n] = (.46 * (.5 - u * 2), 0, 0) if u < .5 else (.46 * (ease(u * 2 - 1) - .5), .12 * math.sin(math.pi * (u * 2 - 1)), -20 * (2 - u * 2))
        return p
    up = plus(base, {"move": (0, -.03, .02), "chest": (12, 0, -6), "head": (-8, 0, 4), "upper_r": (92, -26, 0), "fore_r": (-10, 0, 0), "upper_l": (84, 26, 0), "fore_l": (18, 0, 0), "cape_1": (-16, 0, 0)})
    down = plus(base, {"move": (0, .08, -.04), "chest": (-14, 0, 8), "head": (8, 0, -4), "upper_r": (52, 4, 0), "fore_r": (-40, 0, 0), "upper_l": (56, -4, 0), "fore_l": (0, 0, 0), "cape_1": (14, 0, 0)})
    low = {k: v for k, v in base.items() if not k.startswith("foot")}
    knees = low | {"move": (0, 0, -.46), "thigh_r": (30, 0, 0), "shin_r": (-108, 0, 0), "thigh_l": (26, 0, 0), "shin_l": (-104, 0, 0), "chest": (12, 0, 0), "head": (20, 0, 0)}
    dead = low | {"move": (0, .25, -.86), "hips": (-82, 0, 16), "head": (10, 0, 40), "upper_r": (70, -30, 0), "upper_l": (20, 30, 0), "thigh_l": (20, 0, 0), "shin_l": (-40, 0, 0), "thigh_r": (4, 0, 0), "shin_r": (-10, 0, 0)}
    m.clip("idle", 4.0, idle, step=4)
    m.clip("run", 1.0, run)
    m.clip("windup", 1.0, keys([(0, base), (.7, up), (1, up)]))
    m.clip("release", .7, keys([(0, up), (.2, down), (.5, down), (1, base)]), step=1)
    m.clip("swing", .6, keys([(0, base), (.3, plus(base, {"chest": (4, 0, -18), "upper_r": (44, -30, 0)})), (.5, plus(base, {"chest": (-6, 0, 18), "upper_r": (40, 24, 20), "fore_r": (-30, 0, 0)})), (1, base)]), step=1)
    m.clip("death", 1.8, keys([(0, low), (.45, knees), (.9, dead), (1, dead)]))


def dead_clips(c, hunch=1.0, heavy=False, staff=False, bow=1.0):
    """How the bog dead move: bent forward, head hanging, one shoulder low, and then suddenly fast."""
    m = Mover(c.arm)
    h = hunch
    big = c.legs
    base = {"move": (.01, -.02 * h, -.06 * h - .02 - .10 * big), "hips": (-10 * h, 3, 10), "spine": (-14 * h, 3, -3), "chest": (-17 * h, 5, -6), "neck": (8 * h, -4, 0), "head": (22 * h, -9 * h, 6),
        "foot_l": (.20 + .2 * big, 0, 0, -.05), "foot_r": (-.16 - .2 * big, 0, 0, .06), "robe_f": (12 * h, 0, 0), "robe_b": (-4, 0, 0)}
    if staff:
        base |= {"upper_r": (26, -10, 0), "fore_r": (62, 0, 0), "hand_r": (-55, 0, 0), "upper_l": (22, 8, 0), "fore_l": (38, 0, 0), "hand_l": (-20, 0, 0)}
    elif heavy:
        base |= {"upper_r": (4, -16, 0), "fore_r": (16, 0, 0), "upper_l": (20, 16, 0), "fore_l": (44, 0, 0), "hand_l": (-10, 0, 0)}
    else:
        base |= {"upper_r": (52, -8, 0), "fore_r": (44, 0, 0), "hand_r": (-34, 0, 0), "upper_l": (34, 14, 0), "fore_l": (28, 0, 0), "hand_l": (-14, 0, 0)}

    if c.name == "bog_keener":
        base.update(upper_r=(60, -39, 0), upper_l=(54, 42, 0), fore_r=(66, 0, 0), fore_l=(63, 0, 0))

    def idle(t):
        a, b = math.sin(TAU * t), math.sin(TAU * t - 1)
        jerk = math.exp(-((t - .62) / .025) ** 2)  # a twitch of the head
        return plus(base, {"move": (.014 * a, 0, .010 * b), "chest": (2.5 * b, 0, 2 * a), "head": (-3 * b, 11 * jerk, 9 * jerk), "upper_r": (4 * b, 0, 0), "upper_l": (-4 * b, 0, 0), "fore_r": (4 * a, 0, 0), "fore_l": (-3 * a, 0, 0), "robe_b": (2 * b, 0, 0)})
    stride = (.50 if heavy else .58) * (1 + 1.1 * big)

    def run(t):
        w = math.sin(TAU * t)
        p = plus(base, {"move": (.02 * w, .02, -.03 + .03 * abs(math.sin(TAU * t + .5))), "hips": (-6, 0, 9 * w - 10), "chest": (-4, 4 * w, -11 * w), "head": (5, 0, 4 * w), "upper_r": (-20 * math.cos(TAU * t), 0, 0), "upper_l": (20 * math.cos(TAU * t), 0, 0), "robe_b": (-14, 0, 0), "robe_f": (10, 0, 0)})
        for n, o in (("r", 0), ("l", .5)):
            u = (t + o) % 1
            if u < .5:
                k = u / .5
                y, z, r = stride * (.5 - k), .05 * max(0, k - .7) / .3, -36 * max(0, k - .6) / .4 + 10 * max(0, .15 - k) / .15
            else:
                k = (u - .5) / .5
                y, z, r = stride * (ease(k) - .5), .05 * (1 - k) + (.20 + .20 * big) * math.sin(math.pi * min(1, k * 1.05)), -55 * (1 - k) ** 1.5 + 10 * k
            p["foot_" + n] = (y, z, r, .03 if n == "r" else -.03)
        return p
    up = plus(base, {"move": (0, -.07, .03), "hips": (6, 0, -18), "spine": (12, 0, -8), "chest": (18, 0, -14), "head": (-10, 0, 20), "upper_r": (105 if not staff else 60, -14, 0), "fore_r": (10, 0, 0), "upper_l": (60, 18, 0), "fore_l": (16, 0, 0)})
    down = plus(base, {"move": (0, .16, -.12), "hips": (-10 * bow, 0, 16), "spine": (-12 * bow, 0, 8), "chest": (-14 * bow, 0, 16), "head": (14 * bow, 0, -12), "upper_r": (18, 8, 14), "fore_r": (-30, 0, 0), "upper_l": (10, 0, -10), "fore_l": (-14, 0, 0)})
    half = plus(base, {"chest": (8, 0, -16), "hips": (0, 0, -10), "upper_r": (52, -18, 0), "fore_r": (24, 0, 0), "head": (-4, 0, 12)})
    cut = plus(base, {"move": (0, .09, -.05), "chest": (-10, 0, 20), "hips": (-4, 0, 10), "upper_r": (14, 16, 26), "fore_r": (-22, 0, 0), "head": (6, 0, -14)})
    dead = {"move": (0, .30, -.80 - big), "hips": (-84, 4, 10), "spine": (-4, 0, 6), "chest": (6, 0, 8), "neck": (6, 0, 12), "head": (12, 0, 30), "upper_r": (120, -20, 0), "fore_r": (30, 0, 0), "upper_l": (20, 24, 0), "fore_l": (24, 0, 0), "thigh_r": (6, -6, 0), "shin_r": (-10, 0, 0), "thigh_l": (18, 8, 0), "shin_l": (-34, 0, 0)}
    knees = {k: v for k, v in base.items() if not k.startswith("foot")} | {"move": (0, .04, -.46 - .5 * big), "hips": (-4, 0, 8), "thigh_r": (24, 0, 0), "shin_r": (-104, 0, 0), "thigh_l": (20, 0, 0), "shin_l": (-100, 0, 0)}
    slow = 1.5 if heavy or big else 1.0
    m.clip("idle", 3.4, idle, step=3)
    m.clip("run", .70 * slow, run, step=1)
    m.clip("windup", 1.0, keys([(0, base), (.6, up), (1, plus(up, {"chest": (4, 0, -3)}))]))
    m.clip("release", .7, keys([(0, up), (.18, down), (.5, down), (1, base)]), step=1)
    m.clip("swing", .6, keys([(0, base), (.28, half), (.46, cut), (.62, cut), (1, base)]), step=1)
    m.clip("death", 1.1 * slow, keys([(0, {k: v for k, v in base.items() if not k.startswith("foot")}), (.45, knees), (.85, dead), (1, dead)]), step=1)


globals()[WHO]()
