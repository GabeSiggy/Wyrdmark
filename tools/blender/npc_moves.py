"""How the townsfolk stand, work and greet you. Run by npcs.py:

    MOVES=1 python tools/blender/npcs.py

It writes a skeleton and its animations without a model, so a person can learn a new gesture without
being built again. The method is the one the classes use (idles.py): weight on one leg, every part of the
body a little later than the one below it, and feet and resting hands that stay where they are.
"""
import math
import os

import bpy
from mathutils import Matrix, Quaternion, Vector

from idles import Body, breathing, drift, follow, path, swell
from kit import skeleton, turn

V = Vector


def bones(human, spot, crown):
    j = human.joint
    out = {"hips": (None, V(j["pelvis"]), V(j["spine_01"])), "spine": ("hips", V(j["spine_01"]), V(j["spine_03"])),
        "chest": ("spine", V(j["spine_03"]), V(j["neck_01"])), "neck": ("chest", V(j["neck_01"]), V(j["head"])), "head": ("neck", V(j["head"]), V((0, j["head"][1], crown)))}
    for n in "rl":
        out["upper_" + n] = ("chest", spot["upperarm_" + n], spot["lowerarm_" + n])
        out["fore_" + n] = ("upper_" + n, spot["lowerarm_" + n], spot["hand_" + n])
        out["hand_" + n] = ("fore_" + n, spot["hand_" + n], spot["middle_01_" + n])
        out["thigh_" + n] = ("hips", spot["thigh_" + n], spot["calf_" + n])
        out["shin_" + n] = ("thigh_" + n, spot["calf_" + n], spot["foot_" + n])
        out["foot_" + n] = ("shin_" + n, spot["foot_" + n], spot["ball_" + n])
    return out


def grid(aim, palm):
    a = V(aim).normalized()
    p = V(palm)
    p = (p - a * p.dot(a)).normalized()
    return Matrix((a, p, a.cross(p))).transposed()


class Stance(Body):
    """Poses for a body that was modelled standing, with its arms already where they rest."""

    def __init__(self, arm, spot, tip, eye_z):
        super().__init__(arm)
        self.wrist = {n: V(spot["hand_" + n]) for n in "rl"}
        self.lies = {}
        for n in "rl":
            aim = (spot["middle_01_" + n] - self.wrist[n]).normalized()
            across = spot["index_01_" + n] - spot["pinky_01_" + n]
            palm = aim.cross(across)
            if palm.dot(tip["middle_02_" + n] - spot["middle_01_" + n]) < 0:
                palm = -palm
            self.lies[n] = grid(aim, palm)
        self.eye, self.shoulder = eye_z, self.b["upper_r"].head_local.z

    def hand(self, n, pose, move, turns):
        """`on` is what carries the hand: a bone, or "world" for one that rests on a table. `go` is a list of
        (how much, wrist, where the fingers point, where the palm looks), as places on the resting body.
        `rest` turns the hand away from how it was modelled, in degrees."""
        upper, fore = self.b["upper_" + n], self.b["fore_" + n]
        at, q = V(self.wrist[n]), turn(pose.get("rest", (0, 0, 0)))
        for k, place, aim, palm in pose.get("go", ()):
            turned = min(1, max(0, k))  # a spring goes a touch past its goal
            at = at.lerp(V(place), k)
            q = q.slerp((grid(aim, palm) @ self.lies[n].transposed()).to_quaternion(), turned)
        at += V(pose.get("add", (0, 0, 0)))
        held = min(1, max((g[0] for g in pose.get("go", ())), default=0))

        def carried(on):
            if on == "world":
                return at, q
            p0, q0 = self.place(on, move, turns)
            return p0 + q0 @ (at - self.b[on].head_local), q0 @ q
        goal, facing = carried(pose["on"])
        if held and pose["on"] != "chest":  # a hand that has let go moves with the chest
            p1, q1 = carried(pose.get("then", "chest"))
            goal, facing = goal.lerp(p1, max(0, held)), facing.slerp(q1, max(0, held))
        start, _ = self.place("upper_" + n, move, turns)
        _, cq = self.place("chest", move, turns)
        line = (self.wrist[n] - upper.head_local).normalized()
        bend = fore.head_local - upper.head_local
        bend = (bend - line * bend.dot(line)).normalized()
        pole = cq @ (bend + V(pose.get("elbow", (0, 0, 0))))
        _, _, qf = self.two_bones("upper_" + n, "fore_" + n, start, goal, pole, cq, turns, bend, (fore.head_local, self.wrist[n]))
        if pose.get("loose"):  # the hand stays in line with the arm
            turns["hand_" + n] = turn(pose.get("turn", (0, 0, 0)))
            return
        # The forearm takes half of the twist, or the wrist would wring like a wet towel.
        local = qf.inverted() @ facing
        along = (self.wrist[n] - fore.head_local).normalized()
        tw = 2 * math.atan2(V((local.x, local.y, local.z)).dot(along), local.w)
        tw = (tw + math.pi) % math.tau - math.pi
        half = Quaternion(along, tw * .5)
        turns["fore_" + n] = turns["fore_" + n] @ half
        turns["hand_" + n] = half.inverted() @ local

    def solve(self, pose, before=None):
        move, turns = self.trunk(pose)
        for n in "lr":
            ft = self.b["foot_" + n].head_local
            f = pose.get("foot_" + n, {})
            self.leg(n, {**f, "at": (ft.x + f.get("x", 0), ft.y + f.get("y", 0))}, move, turns)
        for n in "lr":
            self.hand(n, pose["hand_" + n], move, turns)
        return move, turns


class Person:
    """What everybody does: breathe, shift the weight from leg to leg, look around. Numbers per person."""
    loop, breaths, sway, stoop, robe = 16.0, 4, 1.0, 0.0, False  # `robe`: the feet stay under the hem
    weight = [(0, .8), (4.6, .8), (6.6, -.7), (10.8, -.7), (12.8, .8)]
    look = [(0, 0), (1.8, 0), (2.5, 16), (4.6, 16), (5.4, 0), (7.6, 0), (8.4, -20), (10.4, -20), (11.6, 4), (14.8, 4)]
    nod = [(0, 0), (6.0, 0), (6.8, -5), (9.0, -5), (10.0, 0)]

    def __init__(self, stance):
        L, w = self.loop, None
        self.s = stance
        w = path(self.weight, L)
        self.breath = breathing(L, self.breaths)
        self.hips, self.chest, self.head = follow(w, L, .60, .8), follow(w, L, .42, .65), follow(w, L, .36, .7)
        self.eyes, self.turns = follow(path(self.look, L), L, 1.4, .85), follow(path(self.look, L), L, .7, .8)
        self.nods = follow(path(self.nod, L), L, 1.2, .85)
        self.a, self.b = drift(L, 1), drift(L, 2)

    def stand(self, t, **g):
        """The body without its arms. Gestures: `lean` ahead, `side` turn, `up` look up (degrees)."""
        w, c, h, b = (f(t) for f in (self.hips, self.chest, self.head, self.breath))
        w, c, h = w * self.sway, c * self.sway, h * self.sway
        a, e, look, late = self.a(t), self.b(t), self.eyes(t), self.turns(t)
        lean, side, up = g.get("lean", 0), g.get("side", 0), g.get("up", 0)
        still = 1 - g.get("still", 0)
        look, late, nod = look * still, late * still, self.nods(t) * still
        return {
            "move": (.034 * w, .006 * a - .0016 * lean, -.012 - .004 * b),
            "hips": (-.5 * lean * .5, -2.4 * w, 2.2 * w + .12 * late + .2 * side),
            "spine": (-self.stoop * .5 - .7 * b - .4 * lean, 2.0 * w + .6 * c, -1.2 * c + .10 * late + .2 * side),
            "chest": (-self.stoop * .5 + 1.9 * b - .35 * lean, 2.3 * c + .6 * a, -1.6 * c + .15 * late + .25 * side),
            "neck": (.4 * self.stoop - 1.0 * b + .3 * lean + .4 * up + .4 * nod, -1.0 * c, .35 * look + .3 * side),
            "head": (.6 * self.stoop - .5 * b + .3 * lean + .6 * up + .6 * nod + 1.2 * e, -1.6 * h + 1.6 * a - .05 * look, .65 * look + .4 * side + 1.0 * e),
            # The free leg stands a little out and ahead, turned away.
            "foot_r": {"y": .01, "yaw": -3} if self.robe else {"x": .025, "y": -.02, "yaw": -9, "knee": 3},
            "foot_l": {"y": .02, "yaw": 4} if self.robe else {"x": -.02, "y": .035, "yaw": 11, "knee": 3},
        }

    def write(self):
        clip = lambda name, long_, f: self.s.clip(name, long_, lambda t: f(max(0, t)))  # noqa: E731
        self.s.clip("idle", self.loop, self.pose)
        self.clips(clip)


def slow(start, up, hold, down, speed=1.5, damp=.85):
    """A gesture that starts by itself, goes a touch too far and settles."""
    return follow(lambda t: swell(start, up, hold, down)(t % 12), 12, speed, damp)


class Muirne(Person):
    """One hand on the counter, the other on her hip. She weighs dust in her palm, and leans in to see who is coming."""
    stoop, sway, robe = 2.0, .65, True

    def pose(self, t, weigh=0.0, bob=0.0, lean=0.0, offer=0.0, **g):
        z = self.s.shoulder
        p = self.stand(t, lean=9 * lean + 2 * offer, still=max(weigh, offer, lean), up=-15 * weigh + 5 * lean, side=g.get("side", 0) - 8 * weigh)
        p["hand_r"] = {"on": "world", "go": [(weigh, (.17, .36, z - .26 + .018 * bob), (-.35, .9, .05), (-.05, .05, 1)), (offer, (.30, .37, z - .30), (.45, .85, .0), (-.25, .1, 1))],
            "elbow": (.2 * weigh, 0, -.4 * weigh)}
        p["hand_l"] = {"on": "hips", "add": (0, 0, .004 * self.breath(t))}
        return p

    def clips(self, clip):
        up = slow(.1, .9, 2.3, 1.0)
        beat = lambda t: math.sin((t - 1.3) * 7.5) * swell(1.2, .3, 1.2, .5)(t)  # noqa: E731
        clip("fidget_1", 5.4, lambda t: self.pose(t, weigh=up(t), bob=beat(t)))
        into, who = slow(.1, .8, 2.6, 1.0), follow(lambda t: path([(0, 0), (.7, 0), (1.3, 26), (2.0, 26), (2.7, -22), (3.4, -22), (4.2, 0), (12, 0)])(t % 12), 12, 1.6, .85)
        clip("fidget_2", 5.4, lambda t: self.pose(t, lean=into(t), side=who(t)))
        o, yes = slow(.05, .5, .9, .8, 2.0), lambda t: math.sin(t * 7.0) * swell(.1, .25, .5, .4)(t)
        clip("talk", 3.0, lambda t: nodding(self.pose(t, offer=o(t)), 6 * yes(t)))


class Cathal(Person):
    """He reads, bent a little over his book, and looks at the world over the top of it."""
    loop, stoop, sway, robe = 18.0, 9.0, .5, True
    weight = [(0, .7), (6.0, .7), (8.6, -.6), (13.0, -.6), (15.6, .7)]
    # Along the lines, back again, and up when something moves on the square.
    look = [(0, -5), (1.6, 5), (2.0, -5), (3.6, 5), (4.0, -5), (5.4, 3), (6.2, 18), (8.4, 18), (9.4, -5), (11.0, 5), (11.4, -5), (13.0, 5), (13.4, -5), (15.2, 5), (17.4, -5)]
    nod = [(0, -15), (5.2, -16), (6.2, 4), (8.4, 4), (9.4, -14), (17.4, -16)]

    def pose(self, t, page=(0, 0, 0), stroke=0.0, rub=0.0, up=0.0, lean=0.0):
        z, e = self.s.shoulder, self.s.eye
        p = self.stand(t, still=max(up, lean, .6 * max(page)), up=up * 4 - 12 * max(page), lean=6 * lean)
        w = self.s.wrist["r"]
        out, over, across = page
        down = (-.75, .55, -.35)
        p["hand_l"] = {"on": "chest", "loose": True, "add": (0, .004 * self.a(t), .006 * self.breath(t))}
        p["hand_r"] = {"on": "fore_l", "then": "fore_l" if max(page) > stroke else "chest", "go": [
            (out, (w.x + .15, w.y + .02, w.z + .06), (-.5, .85, .15), (-.75, -.3, .3)),
            (over, (w.x + .13, w.y + .03, w.z + .19), down, (-.4, -.2, -1)),
            (across, (w.x - .08, w.y + .02, w.z + .21), (-.80, .50, -.25), (-.5, -.2, -1)),
            (stroke, (.085, .245, e - .285 - .05 * rub), (-.45, .05, .9), (-.35, -1, .1))], "elbow": (.3 * max(page) + .3 * stroke, 0, 0)}
        return p

    def clips(self, clip):
        a, b, c = slow(.1, .45, 2.6, .5, 2.0), slow(.45, .45, 1.9, .5, 2.0), slow(1.2, .6, .4, .7, 1.6)
        clip("fidget_1", 4.8, lambda t: self.pose(t, page=(a(t), b(t), c(t))))
        s_, look = slow(.2, 1.0, 2.8, 1.1), slow(.0, .6, 3.8, 1.0)
        rub = path([(0, 0), (1.5, 0), (2.2, 1), (2.6, 0), (3.4, 1), (3.9, 0), (12, 0)])
        clip("fidget_2", 6.4, lambda t: self.pose(t, stroke=s_(t), rub=rub(t), up=look(t)))
        o, yes = slow(.0, .5, 1.3, .8, 1.8), lambda t: math.sin(t * 6.0) * swell(.3, .25, .5, .4)(t)
        clip("talk", 3.2, lambda t: nodding(self.pose(t, up=o(t), lean=o(t)), 6 * yes(t)))


class Goban(Person):
    """Heavy and planted, the hammer hanging from one hand. He looks its head over, and wipes his brow."""
    loop, stoop, sway = 15.0, 4.0, 1.15
    weight = [(0, -.7), (4.4, -.7), (6.4, .8), (10.4, .8), (12.4, -.7)]
    look = [(0, 0), (2.0, 0), (2.8, -14), (4.6, -14), (5.6, 0), (8.0, 0), (8.8, 22), (11.0, 22), (12.2, 0)]

    def __init__(self, stance):
        super().__init__(stance)
        self.hang = follow(path(self.weight, self.loop), self.loop, .5, .35)  # the hammer swings after him

    def pose(self, t, lift=0.0, roll=0.0, wipe=0.0, along=0.0, offer=0.0):
        z, e = self.s.shoulder, self.s.eye
        p = self.stand(t, still=max(lift, wipe, offer), up=-13 * lift + 7 * wipe, side=-10 * lift, lean=3 * offer)
        h = self.hang(t)
        turn_ = math.radians(50 * roll)
        # The hammer points a little outward, so its head shows beside the apron.
        p["hand_r"] = {"on": "chest", "rest": (0, 0, -42), "add": (.030 + .004 * h, .010 * h, .003 * self.breath(t)), "go": [(lift, (.15, .36, z - .23), (-.60, .80, .10), (-math.cos(turn_), -.5 - .5 * math.sin(turn_), .5 * math.sin(turn_)))], "elbow": (.2 * lift, 0, -.3 * lift)}
        p["hand_l"] = {"on": "chest", "add": (0, .006 * self.b(t), .004 * self.breath(t)), "go": [(wipe, (-.075 + .10 * along, .235, e + .055), (.93, .30, .10), (.1, .35, -1)), (offer, (-.27, .34, z - .33), (-.30, .9, .05), (.2, .1, 1))],
            "elbow": (-.9 * wipe, .2 * wipe, .5 * wipe)}
        return p

    def clips(self, clip):
        up = slow(.1, .9, 2.8, 1.0, 1.3)
        roll = follow(lambda t: path([(0, 0), (1.3, 0), (2.0, 1), (2.7, -.6), (3.4, 0), (12, 0)])(t % 12), 12, 1.6, .8)
        clip("fidget_1", 5.8, lambda t: self.pose(t, lift=up(t), roll=roll(t)))
        w, along = slow(.1, .7, 1.4, .9, 1.7), path([(0, 0), (1.0, 0), (1.9, 1), (12, 1)])
        clip("fidget_2", 4.4, lambda t: self.pose(t, wipe=w(t), along=along(t)))
        o, yes = slow(.05, .5, .8, .8, 1.8), lambda t: math.sin(t * 6.5) * swell(.05, .25, .5, .4)(t)
        clip("talk", 2.8, lambda t: nodding(self.pose(t, offer=o(t)), 7 * yes(t)))


def nodding(p, deg):
    p["head"] = (p["head"][0] - deg, *p["head"][1:])
    return p


def build(who, human, spot, tip, crown, eye_z, out):
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob)
    arm = skeleton("Person", bones(human, spot, crown))
    # The game only sees a skeleton if something is attached to it.
    mesh = bpy.data.meshes.new("speck")
    mesh.from_pydata([(0, 0, 0), (.001, 0, 0), (0, .001, 0)], [], [(0, 1, 2)])
    speck = bpy.data.objects.new("speck", mesh)
    bpy.context.collection.objects.link(speck)
    speck.parent = arm
    speck.vertex_groups.new(name="hips").add([0, 1, 2], 1.0, "REPLACE")
    speck.modifiers.new("skeleton", "ARMATURE").object = arm
    {"muirne": Muirne, "cathal": Cathal, "goban": Goban}[who](Stance(arm, spot, tip, eye_z)).write()
    os.makedirs(os.path.dirname(out), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_animations=True, export_animation_mode="NLA_TRACKS",
        export_yup=True, export_skins=True, export_optimize_animation_size=True, export_image_format="NONE", export_materials="NONE")
    print(who, "moves", os.path.getsize(out) // 1024, "KB")
