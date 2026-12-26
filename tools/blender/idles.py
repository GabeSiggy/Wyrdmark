"""How the player's classes stand: one long idle each, and the little gestures that break it up.

    python tools/blender/idles.py                 every class
    python tools/blender/idles.py ogham_seer      one class

Writes assets/models/heroes/idles/<class>.glb: a skeleton and its animations, no model. The skeleton is
built by the same code as heroes.py, so the clips fit the model, and a model can be rebuilt without
touching how it stands. ClassModel puts these clips over the plain idle that is inside the model.

What keeps a stance from looking stiff (models spec V46):
- The weight rests on one leg, and hips, chest and head all face a little differently.
- Nothing moves in time. The hips lead, and chest, head and hands follow later, each on its own spring.
- Breathing, shifting the weight and looking around each have their own rhythm.
- Feet and a planted staff stay exactly where they are while the body moves above them.
"""
import math
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

CLASSES = ["barrow_knight", "ogham_seer", "stormcaller"]

import bpy  # noqa: E402
from mathutils import Matrix, Quaternion, Vector  # noqa: E402

import anatomy  # noqa: E402
import figure  # noqa: E402
import weapons  # noqa: E402
from kit import skeleton, turn  # noqa: E402

V = Vector
TAU = 2 * math.pi
RATE = 30


# ------------------------------------------------------------------ rhythm

def smooth(k):
    k = min(1.0, max(0.0, k))
    return k * k * k * (k * (6 * k - 15) + 10)


def path(points, loop=None):
    """A value that moves smoothly between (second, value) points, and holds where two are the same."""
    pts = list(points)
    if loop:
        pts = [(pts[-1][0] - loop, pts[-1][1])] + pts + [(pts[0][0] + loop, pts[0][1])]

    def at(t):
        t = t % loop if loop else t
        for (a, x), (b, y) in zip(pts, pts[1:]):
            if t <= b:
                return x + (y - x) * smooth((t - a) / (b - a)) if t > a else x
        return pts[-1][1]
    return at


def follow(goal, loop, speed=1.2, damp=.7):
    """What hangs behind `goal` on a spring: it starts late, goes a touch too far and settles."""
    n, sub = round(loop * RATE), 8
    x, v, out = goal(0), 0.0, []
    w, dt = TAU * speed, 1 / RATE / sub
    for i in range(n * 3):
        if i >= n * 2:
            out.append(x)
        for j in range(sub):
            v += (w * w * (goal((i + j / sub) / RATE) - x) - 2 * damp * w * v) * dt
            x += v * dt

    def at(t):
        k = (t % loop) * RATE
        i = int(k)
        return out[i % n] + (out[(i + 1) % n] - out[i % n]) * (k - i)
    return at


def drift(loop, seed, turns=(2, 3, 5)):
    """Slow wandering between about -1 and 1 that never repeats inside the loop."""
    return lambda t: sum(math.sin(TAU * (n * t / loop + ((seed * .37 + i * .61) % 1))) / (i + 1) for i, n in enumerate(turns)) / 1.6


def breathing(loop, count, deep=(1.0, .8, 1.15, .9)):
    """0 is empty and 1 is full. In takes less time than out, then a short rest."""
    one = loop / count

    def at(t):
        i, k = divmod((t % loop) / one, 1)
        d = deep[int(i) % len(deep)]
        return d * (smooth(k / .40) if k < .40 else 1 - smooth((k - .44) / .46))
    return at


def swell(start, up, hold, down):
    """A gesture's strength: 0, up to 1, hold, back to 0."""
    return path([(0, 0), (start + .001, 0), (start + up, 1), (start + up + hold, 1), (start + up + hold + down, 0), (99, 0)])


# ------------------------------------------------------------------ the body

def frame(d, f):
    d = V(d).normalized()
    f = V(f)
    f = (f - d * f.dot(d)).normalized()
    return Matrix((d, f, d.cross(f))).transposed()


def swing(d0, f0, d1, f1):
    """The turn that takes a bone from direction d0 with its front at f0, to d1 with its front at f1."""
    return (frame(d1, f1) @ frame(d0, f0).transposed()).to_quaternion()


class Body:
    """Puts a pose on the skeleton. All places are in metres: x to its right, y ahead, z up."""

    def __init__(self, arm):
        self.arm = arm
        self.b = arm.data.bones
        self.rest = {b.name: b.matrix_local.to_quaternion() for b in self.b}
        for pb in arm.pose.bones:
            pb.rotation_mode = "QUATERNION"

    def place(self, name, move, turns):
        """Where a bone starts, and how far it is turned."""
        chain, b = [], self.b[name]
        while b:
            chain.append(b)
            b = b.parent
        at, q, last = V((0, 0, 0)), Quaternion(), V((0, 0, 0))
        for b in reversed(chain):
            at = at + q @ (b.head_local - last)
            if b.name == "hips":
                at = at + move
            q = q @ turns.get(b.name, Quaternion())
            last = b.head_local
        return at, q

    def trunk(self, p):
        return V(p["move"]), {k: turn(p[k]) for k in ("hips", "spine", "chest", "neck", "head")}

    def two_bones(self, a_name, b_name, start, goal, pole, base, turns, front, ends):
        """Bend a limb so that it ends at `goal`, with its joint towards `pole`."""
        up, lo = self.b[a_name], self.b[b_name]
        a, b = (ends[0] - up.head_local).length, (ends[1] - lo.head_local).length
        to = goal - start
        dist = min(max(to.length, abs(a - b) + .02), (a + b) * .9985)
        d = to.normalized()
        out = (V(pole) - d * d.dot(V(pole))).normalized()
        k = math.acos(max(-1, min(1, (a * a + dist * dist - b * b) / (2 * a * dist))))
        joint = start + (d * math.cos(k) + out * math.sin(k)) * a
        end = start + d * dist
        f0 = V(front)
        qa = swing(ends[0] - up.head_local, f0, joint - start, out)
        qb = swing(ends[1] - lo.head_local, f0, end - joint, out)
        turns[a_name], turns[b_name] = base.inverted() @ qa, qa.inverted() @ qb
        return joint, end, qb

    def leg(self, n, foot, move, turns):
        """foot: at (x, y), yaw (left is more), heel (degrees up, over the ball of the foot), knee (degrees
        the knee points away from the toes). Or "air": where the ankle hangs, with `toe` degrees."""
        thigh, shin, ft = (self.b[k + n] for k in ("thigh_", "shin_", "foot_"))
        hip, _ = self.place("thigh_" + n, move, turns)
        q = turn((0, 0, foot.get("yaw", 0))) @ turn((-foot.get("heel", 0) + foot.get("toe", 0), 0, 0))
        if "air" in foot:
            goal = V(foot["air"])
        else:
            ball = V((ft.head_local.x, ft.tail_local.y - .02, 0))
            goal = V((foot["at"][0], foot["at"][1], foot.get("lift", 0))) + turn((0, 0, foot.get("yaw", 0))) @ V((0, ball.y - ft.head_local.y, 0)) + q @ (ft.head_local - ball)
        ahead = turn((0, 0, foot.get("yaw", 0) + foot.get("knee", 0))) @ V((0, 1, 0))
        _, _, qs = self.two_bones("thigh_" + n, "shin_" + n, hip, goal, ahead, turns["hips"], turns, (0, 1, 0), (shin.head_local, ft.head_local))
        turns["foot_" + n] = qs.inverted() @ q

    def arm_to(self, n, hand, move, turns):
        """hand: at (the wrist, or the grip if it holds something), aim (where the weapon or the fingers
        point), back (where the back of the hand looks; left out, the wrist stays straight), elbow."""
        sx = 1 if n == "r" else -1
        ha = self.b["hand_" + n]
        start, _ = self.place("upper_" + n, move, turns)
        _, cq = self.place("chest", move, turns)
        pole = V(hand.get("elbow", (sx * .8, -.6, -.5)))
        ends = (self.b["fore_" + n].head_local, ha.head_local)
        rest_pole = V((sx * .4, -.9, .2))
        goal = V(hand["at"])
        grip = self.b["weapon"].head_local - ha.head_local if n == "r" else V((0, 0, 0))
        if "aim" not in hand:
            _, _, qf = self.two_bones("upper_" + n, "fore_" + n, start, goal, pole, cq, turns, rest_pole, ends)
            turns["hand_" + n] = turn(hand.get("turn", (0, 0, 0)))
            return
        aim = V(hand["aim"]).normalized()
        q = Quaternion()
        for _ in range(24):
            joint, end, qf = self.two_bones("upper_" + n, "fore_" + n, start, goal - q @ grip, pole, cq, turns, rest_pole, ends)
            back = V(hand["back"]) if "back" in hand else joint - end
            q = swing((0, 1, 0), (0, 0, 1), aim, back)
            if hand.get("spin"):
                q = Quaternion(aim, math.radians(hand["spin"])) @ q
        # A real forearm turns along with the hand. Without it the wrist wrings like a wet towel.
        local = qf.inverted() @ q
        along = (ends[1] - ends[0]).normalized()
        tw = 2 * math.atan2(V((local.x, local.y, local.z)).dot(along), local.w)
        tw = (tw + math.pi) % TAU - math.pi
        half = Quaternion(along, tw * .5)
        turns["fore_" + n] = turns["fore_" + n] @ half
        turns["hand_" + n] = half.inverted() @ local

    def solve(self, pose, before=None):
        """`before` is the pose a moment ago: hands given as "near" follow where the chest was then."""
        move, turns = self.trunk(pose)
        for n in "lr":
            self.leg(n, pose["foot_" + n], move, turns)
        m0, t0 = self.trunk(before or pose)
        at, q = self.place("chest", m0, t0)
        chest = self.b["chest"].head_local
        for n in "lr":
            hand = dict(pose["hand_" + n])
            if "near" in hand:  # beside the resting body, and carried along by the chest
                free = q @ turn((0, 0, -pose.get("faces", 0)))
                hand["at"] = at + free @ (V(hand["near"]) - chest)
            self.arm_to(n, hand, move, turns)
        for k, v in pose.items():
            if k in self.rest and k not in turns:
                turns[k] = turn(v)
        return move, turns

    def clip(self, name, seconds, pose_at, step=2, late=.16):
        scene = bpy.context.scene
        scene.render.fps = RATE
        act = bpy.data.actions.new(name)
        ad = self.arm.animation_data_create()
        ad.action = act
        frames, last = round(seconds * RATE), {}
        for f in sorted({*range(0, frames, step), frames}):
            t = f / RATE
            pose = pose_at(t)
            move, turns = self.solve(pose, pose_at(t - late))
            for pb in self.arm.pose.bones:
                r = self.rest[pb.name]
                q = r.inverted() @ turns.get(pb.name, Quaternion()) @ r
                if pb.name in last and last[pb.name].dot(q) < 0:
                    q.negate()
                last[pb.name] = q.copy()
                pb.rotation_quaternion = q
                pb.keyframe_insert("rotation_quaternion", frame=f)
                if pb.name in ("hips", "weapon"):
                    pb.location = r.inverted() @ (move if pb.name == "hips" else V((0, pose.get("slide", 0), 0)))
                    pb.keyframe_insert("location", frame=f)
        track = ad.nla_tracks.new()
        track.name = name
        track.strips.new(name, 0, act).name = name
        track.mute = True
        ad.action = None
        for pb in self.arm.pose.bones:
            pb.rotation_quaternion = Quaternion()
            pb.location = (0, 0, 0)


def mixed(a, b, k):
    """Part of the way from a to b. Works for numbers and points."""
    return a + (b - a) * k if isinstance(a, (int, float)) else tuple(x + (y - x) * k for x, y in zip(a, b))


def add(a, *more):
    return tuple(sum(c) for c in zip(a, *more))


# ------------------------------------------------------------------ the Barrow Knight
class Knight:
    """A dragoon's guard: side on, left shoulder ahead, the glaive in one line past the hip with the
    blade low in front. Heavy, patient, the knees always a little bent."""
    tag, loop = "sword", 14.0

    def __init__(self):
        L = self.loop
        self.breath = breathing(L, 4)
        weight = path([(0, .35), (3.2, .35), (4.6, -.55), (8.3, -.55), (10.0, .75), (12.6, .75)], L)
        self.hips, self.chest_, self.head_ = follow(weight, L, .9, .75), follow(weight, L, .65, .6), follow(weight, L, .5, .6)
        look = path([(0, 0), (5.0, 0), (5.6, 13), (7.6, 13), (8.3, -9), (9.6, -9), (10.6, 0)], L)
        self.look = follow(look, L, 1.5, .8)
        self.tip = follow(weight, L, .42, .45)
        self.a, self.b = drift(L, 1), drift(L, 2)

    def pose(self, t, roll=0.0, back=0.0, low=0.0, twirl=0.0):
        """Gestures: `roll` the shoulders, look `back`, sink `low`, `twirl` the glaive (turns)."""
        w, c, h, b, tip = self.hips(t), self.chest_(t), self.head_(t), self.breath(t), self.tip(t)
        a, e = self.a(t), self.b(t)
        return {
            "faces": -46,
            "move": (.020 - .010 * w, -.012 - .042 * w, -.075 + .012 * abs(w) - .006 * b - .055 * low),
            "hips": (-4 - 1.5 * low, 2.6 * w, -36 - 3.5 * w + 8 * back),
            "spine": (-5 + .6 * b - 3 * low - 3 * roll, -1.6 * c, -6 + 2.0 * c + 9 * back),
            "chest": (-3 + 2.4 * b - 3 * low + 7 * roll, -1.2 * c + 1.0 * a, -4 + 2.5 * c + 12 * back),
            "neck": (1 - 1.0 * b - 3 * roll, .6 * h, 18 - .8 * c + self.look(t) * .35 + 20 * back),
            "head": (3 - 1.0 * b + 1.2 * e + 3 * low + 8 * roll, 1.6 * h + 2.5 * back, 24 - 1.2 * h + self.look(t) * .65 + 24 * back),
            "pauldron_r": (0, -3.0 * b - 16 * roll, 0), "pauldron_l": (0, 3.0 * b + 16 * roll, 0),
            "foot_l": {"at": (-.105, .235), "yaw": 6, "knee": 4 - 3 * w}, "foot_r": {"at": (.175, -.215), "yaw": -58, "knee": 6 - 4 * w, "heel": max(0, 5 * -w)},
            "hand_r": {"near": (.375, -.085 + .010 * a + .05 * low, 1.055 + .012 * b + .05 * roll - .03 * low), "elbow": (.45, -.95, .1),
                "aim": (.26 + .020 * tip + .012 * e, .88, -.40 - .035 * tip + .014 * a + .11 * low - .06 * roll), "spin": 38 + 360 * twirl},
            "hand_l": {"near": (-.150, .405 + .008 * e + .05 * low, 1.125 + .014 * b + .010 * a + .06 * roll), "elbow": (-.75, -.65, -.1), "turn": (4 * e, 6 + 3 * a, 0)},
            "robe_f": (5 + 1.6 * a, 1.2 * w, -14), "robe_b": (-5 - 1.6 * e, 1.2 * w, -14),
        }

    def clips(self, m):
        m.clip("sword_idle", self.loop, self.pose)
        up, sink = swell(.2, .7, .15, .9), swell(1.3, .7, .3, .9)
        turn_ = path([(0, 0), (.55, 0), (1.55, 1), (9, 1)])
        m.clip("sword_fidget_1", 3.4, lambda t: self.pose(t, roll=up(t), low=sink(t), twirl=turn_(t)))
        behind = follow(lambda t: swell(.2, .8, 1.5, 1.0)(t % 8), 8, 1.3, .8)
        m.clip("sword_fidget_2", 4.4, lambda t: self.pose(t, back=behind(max(0, t))))


# ------------------------------------------------------------------ the Stormcaller
class Storm:
    """An old wizard at ease in the air: hip out, the staff hanging low in one hand and passing behind his
    back, the other hand playing with a spark. He bobs like a boat, and his legs trail behind that."""
    tag, loop = "staff", 16.0

    def __init__(self):
        L = self.loop
        self.breath = breathing(L, 4, (1.0, .85, 1.1, .8))
        self.bob = lambda t: math.sin(TAU * 3 * t / L) * .75 + math.sin(TAU * 5 * t / L + 1.1) * .25
        lean = path([(0, .8), (4.6, .8), (6.8, -.35), (10.4, -.35), (12.8, .8)], L)
        self.hips, self.chest_, self.head_ = follow(lean, L, .55, .6), follow(lean, L, .42, .55), follow(lean, L, .36, .55)
        both = lambda t: self.bob(t) * .5 + lean(t) * .5  # noqa: E731
        self.legs, self.shins = follow(self.bob, L, .55, .4), follow(both, L, .40, .35)
        look = path([(0, 0), (2.4, 0), (3.2, -12), (5.2, -12), (6.4, 4), (9.0, 4), (9.9, 15), (11.6, 15), (13.0, 0)], L)
        self.look = follow(look, L, 1.1, .8)
        self.staff = follow(both, L, .33, .4)
        self.a, self.b, self.c = drift(L, 1), drift(L, 2), drift(L, 3, (5, 7, 11))

    def pose(self, t, spark=0.0, beard=0.0, sky=0.0):
        """Gestures: lift a `spark` to his eyes, stroke his `beard`, look up at the `sky`."""
        w, c, h, b, bob = self.hips(t), self.chest_(t), self.head_(t), self.breath(t), self.bob(t)
        a, e, f = self.a(t), self.b(t), self.c(t)
        lg, sh, st = self.legs(t), self.shins(t), self.staff(t)
        z = .20 + .030 * bob + .04 * sky
        x, y = .030 * w + .012 * a, .014 * e
        hand = {"near": (-.300 + .012 * a, .290 + .014 * e, 1.200 + .014 * b + .018 * a), "aim": (-.18 + .10 * e, .86, .30 + .12 * a), "back": (.10, -.25 + .1 * f, -1)}
        for k, near, aim, back in ((spark, (-.215, .330, 1.555 + .012 * f), (.10, .45, .88), (-.25, .85, -.4)), (beard, (-.075, .285, 1.535 - .055 * math.sin(4.0 * t)), (.55, -.25, .75), (-.35, .9, .25))):
            hand = {"near": mixed(hand["near"], near, k), "aim": mixed(hand["aim"], aim, k), "back": mixed(hand["back"], back, k)}
        curl = 10 * math.sin(TAU * .9 * t) * spark
        return {
            "faces": -8,
            "move": (x, y, z),
            "hips": (5 + 1.0 * bob, -7.5 * w, -8 - 6 * w),
            "spine": (-3 + .8 * b + 3 * sky, 5.5 * c, 4 * c),
            "chest": (-5 + 2.6 * b - 1.0 * lg + 5 * sky - 2 * beard, 3.6 * c + 1.0 * a, 4 + 4 * c),
            "neck": (0 - 1.0 * b + 7 * sky - 2 * spark, -1.5 * h, 2 - 1.5 * c + self.look(t) * .35 * (1 - spark - sky) + 6 * spark),
            "head": (2 - 1.2 * b + 1.4 * f + 14 * sky - 5 * spark - 2 * beard, -3.0 * h + 5 * beard - 3 * spark, 1 - 2 * h + self.look(t) * .65 * (1 - spark - sky) + 9 * spark - 10 * beard),
            "pauldron_r": (0, -2.4 * b, 0), "pauldron_l": (0, 2.4 * b, 0),
            "foot_r": {"air": (.135 + x * .4 + .012 * sh, -.055 + y - .022 * lg, .100 + z - .016 * lg), "toe": -42 - 5 * sh, "yaw": -8, "knee": -4},
            "foot_l": {"air": (-.085 + x * .3 + .018 * sh, -.215 + y - .030 * sh, .225 + z - .026 * lg), "toe": -58 - 7 * sh, "yaw": 10, "knee": 6},
            "hand_r": {"near": (.385 + .010 * st, -.060, 1.045 + .010 * b), "elbow": (.45, -.95, .1), "aim": (.40 + .05 * st, .66 + .04 * e, -.52 - .06 * st)},
            "hand_l": {**hand, "elbow": (-.55, -.7, -.6)},
            "claw_l": (14 + 9 * f + curl + 12 * beard, 0, 0), "thumb_l": (6 - 5 * f, 0, 6 * spark),
            "robe_f": (3 - 3.0 * lg, 1.5 * sh, 0), "robe_b": (-6 - 3.4 * sh, 1.5 * sh, 0),
            "beard": (1.5 * f, 1.2 * e, 0),
        }

    def clips(self, m):
        m.clip("staff_idle", self.loop, self.pose)
        s = follow(lambda t: swell(.2, 1.1, 2.0, 1.2)(t % 10), 10, 1.1, .8)
        m.clip("staff_fidget_1", 5.4, lambda t: self.pose(t, spark=s(max(0, t))))
        r = follow(lambda t: swell(.2, .9, 2.0, 1.0)(t % 10), 10, 1.1, .85)
        m.clip("staff_fidget_2", 5.0, lambda t: self.pose(t, beard=r(max(0, t))))
        k = follow(lambda t: swell(.2, 1.2, 1.8, 1.4)(t % 10), 10, .8, .8)
        m.clip("staff_fidget_3", 5.4, lambda t: self.pose(t, sky=k(max(0, t))))


# ------------------------------------------------------------------ the Ogham Seer
class Seer:
    """A druid leaning on a planted staff, one hoof tipped. Calm as a tree, but the head is a deer's: still
    for a long time, then quick."""
    tag, loop = "staff", 18.0
    BASE = (.515, .440, 0)  # where the staff stands
    LONG = 1.43  # from its foot to the hand
    FOOT = .935  # from the palm to its foot when it is held in the middle

    def __init__(self):
        L = self.loop
        self.breath = breathing(L, 4, (1.0, .9, 1.2, .8))
        lean = path([(0, .9), (6.4, .9), (8.0, .15), (12.2, .15), (14.0, .9)], L)
        self.hips, self.chest_, self.neck_ = follow(lean, L, .6, .7), follow(lean, L, .45, .65), follow(lean, L, .4, .65)
        look = path([(0, 0), (3.0, 0), (3.22, 17), (5.0, 17), (5.25, 6), (7.4, 6), (9.0, -8), (10.6, -8), (10.85, -22), (12.3, -22), (13.6, 0)], L)
        tilt = path([(0, 0), (3.3, 0), (3.6, 6), (5.0, 6), (5.6, 0), (10.9, 0), (11.2, -5), (12.3, -5), (13.2, 0)], L)
        self.look, self.tilt = follow(look, L, 2.4, .85), follow(tilt, L, 1.8, .8)
        self.slow = follow(look, L, .6, .8)
        self.a, self.b = drift(L, 1), drift(L, 2)

    def pose(self, t, alert=0.0, turn_=0.0, offer=0.0, paw=0.0, scrape=0.0):
        """Gestures: stand `alert` and `turn_` the head, `offer` a hand to a bird, `paw` the ground."""
        w, c, h, b = self.hips(t), self.chest_(t), self.neck_(t), self.breath(t) * (1 - .8 * alert)
        a, e = self.a(t), self.b(t)
        still = 1 - alert
        look = self.look(t) * still * (1 - offer)
        axis = V((.045 - .022 * c + .008 * a, -.045 - .018 * c + .010 * e, 1)).normalized()
        grip = V(self.BASE) + axis * self.LONG
        hand = {"near": (-.360 + .010 * a, .130 + .012 * e, 1.065 + .012 * b), "aim": (.25, .95 + .05 * a, -.10), "back": (-.05, -.10, 1)}
        hand = {"near": mixed(hand["near"], (-.470, .330 + .008 * a, 1.690 + .012 * b), offer), "aim": mixed(hand["aim"], (.35, .25, .90), offer), "back": mixed(hand["back"], (.15, -.55, -.75), offer)}
        return {
            "faces": 6,
            "move": (.018 + .070 * w - .05 * paw, .010 * e, -.050 - .012 * w - .005 * b + .030 * alert),
            "hips": (-5 + 3 * alert, -5.4 * w + 2 * paw, 12 + 4 * w),
            "spine": (-8 + .6 * b + 4 * alert, 5.0 * c - 2 * paw, -3 - 1.5 * c),
            "chest": (-5 + 2.4 * b + 4 * alert, 5.6 * c + .8 * a - 5 * offer, -4 + self.slow(t) * .15 * still + 8 * offer),
            "neck": (4 - 1.2 * b + 6 * alert - 5 * paw, -4.2 * h, -3 + look * .40 + turn_ * .4 + 8 * offer),
            "head": (5 - 1.2 * b + 1.0 * a * still + 4 * alert + 3 * offer - 9 * paw, -3.8 * h + self.tilt(t) * still + 7 * offer, -2 + look * .60 + turn_ * .6 + 15 * offer - 6 * paw),
            "pauldron_r": (0, -2.6 * b, 0), "pauldron_l": (0, 2.6 * b, 0),
            "foot_r": {"at": (.175, -.170), "yaw": -14, "knee": 0},
            "foot_l": {"at": (-.215, .030 + .10 * paw - .17 * scrape), "yaw": 20, "knee": 4 - 5 * w, "heel": 12 + 10 * w + 14 * paw, "lift": max(0, .11 * paw - .11 * scrape)},
            "hand_r": {"at": tuple(grip), "aim": tuple(axis), "elbow": (.55, -.35, -1)},
            "hand_l": {**hand, "elbow": (-.9, -.35, -.6)},
            "slide": -(self.LONG - self.FOOT),
            "robe_f": (4 + 1.4 * a + 5 * paw, 1.6 * c, 0), "robe_b": (-4 - 1.4 * e, 1.6 * c, 0),
            "beard": (1.4 * e, 1.0 * a, 0), "braid_r": (1.2 * a, 0, 0), "braid_l": (1.2 * e, 0, 0),
        }

    def clips(self, m):
        m.clip("staff_idle", self.loop, self.pose)
        up = follow(lambda t: swell(.1, .25, 2.7, 1.2)(t % 10), 10, 2.6, .85)
        ears = follow(lambda t: path([(0, 0), (.15, 0), (.35, 30), (1.5, 30), (1.75, -26), (2.9, -26), (3.6, 0), (99, 0)])(t % 10), 10, 2.8, .85)
        m.clip("staff_fidget_1", 4.8, lambda t: self.pose(t, alert=up(max(0, t)), turn_=ears(max(0, t))))
        o = follow(lambda t: swell(.2, 1.2, 2.2, 1.3)(t % 10), 10, .9, .8)
        m.clip("staff_fidget_2", 5.8, lambda t: self.pose(t, offer=o(max(0, t))))
        lift = swell(.2, .5, 1.5, .7)
        drag = path([(0, 0), (.75, 0), (1.05, 1), (1.4, 0), (1.55, 0), (1.85, 1), (2.2, 0), (99, 0)])
        m.clip("staff_fidget_3", 3.6, lambda t: self.pose(t, paw=lift(t), scrape=drag(t)))


STANDS = {"barrow_knight": Knight, "ogham_seer": Seer, "stormcaller": Storm}


def build(who):
    if who == "ogham_seer":
        import seer_body as shape
    elif who == "stormcaller":
        import storm_body as shape
    else:
        import knight_body as shape
    figure.empty_scene()
    bones = {**shape.bones(figure.body_bones()), **weapons.bones(who)}
    arm = skeleton("Hero", figure.reshape(bones, getattr(shape, "PROPORTIONS_OF_ITS_OWN", None), anatomy.Body(who, shape.TALL)))
    # The game only sees a skeleton if something is attached to it.
    mesh = bpy.data.meshes.new("speck")
    mesh.from_pydata([(0, 0, 0), (.001, 0, 0), (0, .001, 0)], [], [(0, 1, 2)])
    speck = bpy.data.objects.new("speck", mesh)
    bpy.context.collection.objects.link(speck)
    speck.parent = arm
    speck.vertex_groups.new(name="root").add([0, 1, 2], 1.0, "REPLACE")
    speck.modifiers.new("skeleton", "ARMATURE").object = arm
    STANDS[who]().clips(Body(arm))
    out = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models", "heroes", "idles", who + ".glb"))
    os.makedirs(os.path.dirname(out), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_animations=True, export_animation_mode="NLA_TRACKS",
        export_yup=True, export_skins=True, export_optimize_animation_size=True, export_image_format="NONE", export_materials="NONE")
    print("wrote", out, os.path.getsize(out) // 1024, "KB")


if __name__ == "__main__":
    who = next((a for a in sys.argv[1:] if a in CLASSES), None)
    if who is None:
        sys.exit(max(run.wait() for run in [subprocess.Popen([sys.executable, __file__, c]) for c in CLASSES]))
    build(who)
