"""How the enemies of folk.py move: run, windup, release, swing and death (models spec V17, V44).

Every pose is a change to the enemy's own stance, and says where hands and feet go in metres and which way the
weapon points (kit.Mover). S is the height of the shoulder, HIP the height of the hips.
"""
import math

from figure import TAU, plus, put, twist
from kit import keys

STEP, CONTACT = .86, .36  # how far a foot travels on the ground, in metres, and for which share of a stride
# Who: seconds a stride takes, how far the body leans, how much it rolls from side to side, how high the feet lift.
GAIT = {"drowned_huscarl": (.78, 11, 5, .20), "huscarl_shieldbearer": (.78, 15, 3, .17), "ebbwalker_harpooner": (.66, 17, 3, .26), "ebbwalker_tidecaller": (.80, 14, 5, .13), "barrow_wight": (.70, 26, 4, .24)}


def run(who, stance, S):
    _, lean, roll, lift = GAIT[who]
    # Where the hands are on the run: right hand, weapon, left hand, shield.
    r, w, le, sh = {"drowned_huscarl": ((.44, .02, S - .52), (.28, -.62, .10), (-.32, .32, S - .34), (.35, .80, .30)),
        "huscarl_shieldbearer": ((.42, .06, S - .40), (.10, .88, .34), (-.22, .40, S - .40), (.75, .62, .10)),
        "ebbwalker_harpooner": ((.40, .02, S - .34), (.06, .97, .20), (-.40, .16, S - .42), (-.1, .8, -.2)),
        "ebbwalker_tidecaller": ((.40, .30, S - .34), (.26, .30, .90), (-.40, .20, S - .46), (-.2, .7, .1)),
        "barrow_wight": ((.52, -.06, S - .48), (.36, -.72, -.10), (-.40, .50, S - .24), (.1, .85, .2))}[who]

    def at(t):
        s1, c1 = math.sin(TAU * t), math.cos(TAU * t)
        bob = math.cos(2 * TAU * (t - .42))
        p = {"move": (.02 * s1, .03, -.09 + .030 * bob), "hips": (-lean * .4, roll * s1, 9 * c1), "spine": (-lean * .25, -roll * .5 * s1, -6 * c1), "chest": (-lean * .35 - 1.5 * bob, -roll * .5 * s1, -9 * c1),
            "neck": (lean * .4, 0, 2 * c1), "head": (lean * .5 + 2 * bob, 0, 3 * c1), "robe_f": (14 + 8 * abs(s1), 0, 0), "robe_b": (-20 - 8 * abs(s1), 0, 0), "cape_1": (-10, 0, 0), "cape_2": (-10 - 3 * bob, 0, 0), "cape_3": (-6 - 4 * s1, 0, 0)}
        if who == "barrow_wight":
            p["cape_1"] = (lean * .8, 0, 0)
        for n, o in (("r", 0), ("l", .5)):
            u = (t + o) % 1
            if u < CONTACT:
                k = u / CONTACT
                go, z, toe = .38 - STEP * k, .07 * max(0, k - .55) / .45, -40 * max(0, k - .5) / .5 + 12 * max(0, .2 - k) / .2
            else:
                k = (u - CONTACT) / (1 - CONTACT)
                go = .38 - STEP + STEP * k * k * (3 - 2 * k)
                z = .07 * (1 - k) + lift * math.sin(math.pi * min(1, k * 1.05) ** .8) * (1 - .35 * k)
                toe = -40 * (1 - k) - 30 * math.sin(math.pi * k) * (1 - k) + 12 * k
            p["foot_" + n] = (go - .02, max(z, 0), toe, .03 if n == "l" else -.03)
        p["reach_r"] = (r[0], r[1] - .05 * c1, r[2] + .02 * bob)
        p["reach_l"] = (le[0], le[1] + .05 * c1, le[2] + .02 * bob)
        p["point"], p["point_l"] = w, sh
        return p
    return at


def fall_back(S, HIP, spin, arm):
    """Knees give way, then he goes over backwards and rocks once."""
    down = -(HIP - .24)

    def pose(lie, sink, back, turn_, r, w, le, sh, head, thigh, shin):
        return {"move": (0, back, sink), "hips": (lie, 0, turn_), "spine": (3, 0, 0), "chest": (5, 0, 0), "neck": (head * .4, 0, 0), "head": (head, 0, spin), "reach_r": r, "point": w, "reach_l": le, "point_l": sh,
            "thigh_l": (thigh, 8, 0), "shin_l": (shin, 0, 0), "thigh_r": (thigh * .5 - 6, -9, 0), "shin_r": (shin * .7, 0, 0)}
    out = (.60, .02, S - .28)
    end = pose(87, down, -.42, spin, out, (.5, .12, .7), (-.52 + arm, .16, S - .34), (.5, .7, -.2), 8, 8, -14)
    return [(0, {}), (.20, pose(10, -.10, -.03, spin * .3, (.48, .24, S - .10), (.4, .5, .7), (-.42, .28, S - .10), (.4, .8, .2), 18, 20, -34)),
        (.42, pose(34, -.34, -.16, spin * .7, (.56, .20, S - .02), (.5, .3, .8), (-.50, .30, S - .02), (.4, .8, .1), 22, 44, -72)),
        (.72, end), (.80, plus(end, {"move": (0, 0, .025), "hips": (-3, 0, 0), "head": (-10, 0, 0), "shin_l": (-8, 0, 0)})), (.90, end), (1, end)]


def fall_forward(S, HIP, spin):
    """Down on both knees, a last breath, then onto the face."""
    knees = {"move": (0, -.02, -(HIP - .56)), "hips": (-8, 0, 0), "spine": (-10, 0, 0), "chest": (-14, 0, spin * .3), "neck": (-8, 0, 0), "head": (-20, 0, 0), "thigh_l": (6, 7, 0), "shin_l": (-92, 0, 0), "thigh_r": (10, -7, 0), "shin_r": (-96, 0, 0),
        "robe_f": (30, 0, 0), "robe_b": (-24, 0, 0), "reach_r": (.44, .24, S - .52), "point": (.5, .4, .72), "reach_l": (-.34, .24, S - .62), "point_l": (.2, .8, -.4)}
    down = {"move": (0, .34, -(HIP - .22)), "hips": (-84, 0, spin), "spine": (-2, 0, 0), "chest": (2, 0, 0), "neck": (10, 0, 0), "head": (14, 0, 34), "thigh_l": (2, 6, 0), "shin_l": (-10, 0, 0), "thigh_r": (0, -8, 0), "shin_r": (-18, 0, 0),
        "robe_f": (2, 0, 0), "robe_b": (0, 0, 0), "cape_1": (6, 0, 0), "reach_r": (.54, .10, S + .12), "point": (.75, .05, .65), "reach_l": (-.44, .12, S + .10), "point_l": (.1, .3, 1)}
    return [(0, {}), (.26, knees), (.44, plus(knees, {"chest": (-5, 0, 0), "head": (-6, 0, 0)})), (.72, down), (.79, plus(down, {"move": (0, 0, .02), "hips": (3, 0, 0)})), (.88, down), (1, down)]


def moves(who, stance, S, HIP, mover):
    """Add the five moves to `mover`. The stance itself is the idle."""
    # A foot that is not named keeps its place; lying down has no feet to plant.
    seq = lambda points: keys([(t, put(stance, p)) for t, p in points])  # noqa: E731
    lie = lambda points: keys([(t, {k: v for k, v in put(stance, p).items() if not k.startswith("foot_")}) for t, p in points])  # noqa: E731
    wide = {"foot_l": (.30, 0, 0, -.05), "foot_r": (-.24, 0, -8, .07)}
    lunge = {"foot_l": (.46, 0, 0, -.04), "foot_r": (-.34, .04, -30, .06)}
    guard = {"reach_l": stance["reach_l"], "point_l": stance["point_l"]}

    if who == "drowned_huscarl":  # the clapper goes up over the shoulder and comes down like a bell stroke
        up = {**twist(-34, 9, .02, -.06, head=20), **wide, "reach_r": (.38, -.16, S + .30), "point": (.12, -.72, .55), "reach_l": (-.34, .46, S - .24), "point_l": (.30, .85, .25)}
        hit = {**twist(26, -34, .16, .16, head=-10), **lunge, "reach_r": (.10, .62, S - .44), "point": (-.10, .93, -.42), "reach_l": (-.48, .02, S - .42), "point_l": (.2, .7, .3), "cape_1": (-16, 0, 0), "cape_2": (-12, 0, 0)}
        over = {**twist(4, -10, .04, .06), **lunge, "reach_r": (.26, .52, S + .22), "point": (.02, .72, .66), "reach_l": (-.44, .20, S - .30), "point_l": (.3, .8, .3)}
        wind, release = [(0, {}), (.30, {**twist(-20, -8, .06, -.02), "reach_r": (.46, -.10, S - .50), "point": (.25, -.55, -.45)}), (.70, up), (1, plus(up, {"chest": (4, 0, -4), "reach_r": (0, -.03, .03)}))], [(0, up), (.13, over), (.22, hit), (.28, plus(hit, {"move": (0, 0, .02), "chest": (4, 0, 0)})), (.60, hit), (1, {})]
        swing = [(0, {}), (.24, {**twist(-38, 4, .03, -.02, head=20), **wide, "reach_r": (.50, -.12, S - .06), "point": (.62, -.62, .30), **guard}), (.42, {**twist(18, -12, .08, .10, head=-8), **wide, "reach_r": (.22, .58, S - .20), "point": (-.10, .98, .05), **guard}),
            (.54, {**twist(40, -12, .08, .10, head=-22), **wide, "reach_r": (-.10, .46, S - .34), "point": (-.86, .46, -.10), **guard}), (.68, {**twist(38, -10, .07, .08, head=-20), **wide, "reach_r": (-.12, .42, S - .36), "point": (-.92, .30, -.12), **guard}), (1, {})]
        death, last = fall_back(S, HIP, 14, 0), 1.15
    elif who == "huscarl_shieldbearer":  # he opens the gate, and the fork comes through
        up = {**twist(-42, 6, .07, -.10, head=30), **wide, "reach_r": (.42, -.26, S - .16), "point": (.02, .99, .06), "reach_l": (-.12, .52, S - .36), "point_l": (.80, .56, .10)}
        hit = {**twist(30, -18, .14, .20, head=-18), **lunge, "reach_r": (.20, .72, S - .22), "point": (-.04, .99, -.10), "reach_l": (-.58, .10, S - .42), "point_l": (.1, .9, .1)}
        wind, release = [(0, {}), (.35, {**twist(8, -8, .08, .04), "reach_l": (-.16, .54, S - .40), "point_l": (.80, .56, .10)}), (.75, up), (1, plus(up, {"reach_r": (0, -.04, .01), "chest": (0, 0, -3)}))], [(0, up), (.16, hit), (.24, plus(hit, {"reach_r": (0, .03, 0)})), (.55, hit), (1, {})]
        bash = {**twist(-26, -14, .08, .20, head=16), **lunge, "reach_l": (-.08, .66, S - .34), "point_l": (.92, .36, .06), "reach_r": (.46, -.06, S - .36), "point": (.12, .30, .94)}
        swing = [(0, {}), (.26, {**twist(30, 3, .05, -.06, head=-20), **wide, "reach_l": (-.34, .26, S - .42), "point_l": (.60, .75, .10)}), (.44, bash), (.60, bash), (1, {})]
        death, last = fall_back(S, HIP, -10, .22), 1.25
    elif who == "ebbwalker_harpooner":  # sights along the free arm, then his whole body goes behind the harpoon
        up = {**twist(-56, 10, .06, -.12, head=42), **wide, "reach_r": (.44, -.24, S + .16), "point": (-.02, .99, -.03), "reach_l": (-.18, .66, S + .02), "point_l": (0, 1, .1)}
        hit = {**twist(44, -30, .12, .24, head=-20), **lunge, "foot_r": (-.40, .10, -48, .05), "reach_r": (.12, .74, S - .06), "point": (.0, .99, -.10), "reach_l": (-.50, -.20, S - .44), "point_l": (-.2, -.5, -.6)}
        haul = {**twist(-20, 8, .12, -.06, head=14), **wide, "reach_r": (.36, .22, S - .34), "point": (.04, .97, .16), "reach_l": (-.10, .42, S - .34), "point_l": (.6, .6, 0)}
        wind, release = [(0, {}), (.30, {**twist(-24, 0, .05), "reach_r": (.44, .02, S - .10), "point": (.10, .90, .40)}), (.72, up), (1, plus(up, {"reach_r": (0, -.04, .01), "chest": (3, 0, -3)}))], [(0, up), (.15, hit), (.34, hit), (.58, haul), (.72, haul), (1, {})]
        swing = [(0, {}), (.26, {**twist(-34, 3, .04, -.05, head=24), **wide, "reach_r": (.42, -.20, S - .22), "point": (.03, .99, .04)}), (.42, {**twist(24, -16, .10, .16, head=-10), **lunge, "reach_r": (.20, .68, S - .20), "point": (-.02, .99, -.08), "reach_l": (-.48, .02, S - .44)}),
            (.56, {**twist(20, -14, .09, .14, head=-10), **lunge, "reach_r": (.20, .64, S - .22), "point": (-.02, .99, -.08), "reach_l": (-.48, .02, S - .44)}), (1, {})]
        death, last = fall_back(S, HIP, 22, -.10), .95
    elif who == "ebbwalker_tidecaller":  # lifts the water with both arms, then throws it off the staff
        up = {**twist(-14, 16, .0, -.04, head=8), **wide, "reach_r": (.42, .24, S + .20), "point": (.16, .10, .98), "reach_l": (-.44, .30, S + .26), "point_l": (-.2, .3, .9), "robe_f": (10, 0, 0), "robe_b": (-12, 0, 0)}
        hit = {**twist(24, -26, .12, .16, head=-6), **lunge, "reach_r": (.20, .64, S - .16), "point": (-.02, .92, .38), "reach_l": (-.46, -.06, S - .40), "point_l": (-.2, .5, -.5), "robe_b": (-18, 0, 0)}
        wind, release = [(0, {}), (.30, {**twist(4, -10, .10, .02), "reach_r": (.42, .34, S - .42), "point": (.20, .24, .95), "reach_l": (-.34, .46, S - .62), "point_l": (0, .7, -.5)}), (.75, up), (1, plus(up, {"move": (0, 0, .02), "reach_l": (.02, 0, .04), "reach_r": (0, 0, .03)}))], [(0, up), (.20, hit), (.48, hit), (1, {})]
        swing = [(0, {}), (.30, {**twist(-26, 6, .02, -.03, head=16), "reach_r": (.42, .02, S - .10), "point": (.24, -.15, .95), "reach_l": (-.36, .44, S - .22), "point_l": (0, .9, .3)}), (.48, {**twist(18, -14, .06, .10, head=-6), **wide, "reach_r": (.26, .60, S - .20), "point": (.02, .78, .62), "reach_l": (-.44, .06, S - .42), "point_l": (0, .6, -.5)}),
            (.62, {**twist(18, -13, .06, .09, head=-6), **wide, "reach_r": (.26, .58, S - .21), "point": (.02, .78, .62), "reach_l": (-.44, .06, S - .42), "point_l": (0, .6, -.5)}), (1, {})]
        death, last = fall_forward(S, HIP, 10), 1.35
    else:  # the Barrow Wight: a claw to hold you, a sword from below
        low = {k: v for k, v in stance.items() if k in ("neck", "head", "claw_l", "cape_1", "cape_2")}
        up = {**twist(-30, -6, .06, -.06), **low, **wide, "reach_r": (.44, -.20, S + .24), "point": (.30, -.62, .62), "reach_l": (-.24, .66, S - .12), "point_l": (.1, .9, .3)}
        hit = {**twist(34, -30, .12, .16), **low, **lunge, "reach_r": (.02, .62, S - .42), "point": (-.62, .74, -.24), "reach_l": (-.56, .10, S - .30), "point_l": (-.2, .8, .1)}
        wind, release = [(0, {}), (.65, up), (1, plus(up, {"reach_r": (0, -.03, .03)}))], [(0, up), (.20, hit), (.50, hit), (1, {})]
        swing = [(0, {}), (.24, up), (.42, hit), (.58, plus(hit, {"chest": (0, 0, 6)})), (1, {})]
        death, last = fall_forward(S, HIP, -12), 1.6
    mover.clip("run", GAIT[who][0], run(who, stance, S), step=1)
    mover.clip("windup", 1.0, seq(wind))
    mover.clip("release", {"huscarl_shieldbearer": .85, "ebbwalker_harpooner": 1.0}.get(who, .9), seq(release), step=1)
    mover.clip("swing", {"huscarl_shieldbearer": .8, "ebbwalker_harpooner": .7}.get(who, .85), seq(swing), step=1)
    mover.clip("death", last, lie(death), step=1)
