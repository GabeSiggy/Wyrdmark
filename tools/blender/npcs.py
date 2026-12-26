"""Builds the people of Runewick: Muirne (metal and rune dust), Cathal (recipes) and Goban (the workshop).

    python tools/blender/npcs.py              all three
    python tools/blender/npcs.py muirne        one of them

Their bodies come from npc_people.py. Their clothes are cut wide and then dropped onto the body with
Blender's cloth simulation while the arms come down, so they hang by their own weight. The result is
saved as assets/models/npcs/<name>.glb. How they stand and move is in npc_moves.py and goes to
assets/models/npcs/moves/<name>.glb. Run with MOVES=1 to make only that, in a few seconds.
Set DRAFT=1 for a quick build with little hair.

What each design is meant to feel like, and what to keep: art/design-notes/townsfolk.md
"""
import json
import math
import os
import random
import subprocess
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
NAMES = ["muirne", "cathal", "goban"]
WHO = next((a for a in sys.argv[1:] if a in NAMES), None)
if WHO is None:
    sys.exit(max(run.wait() for run in [subprocess.Popen([sys.executable, __file__, n]) for n in NAMES]))

import bpy  # noqa: E402
from mathutils import Matrix, Quaternion, Vector, noise  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402
from mathutils.kdtree import KDTree  # noqa: E402

import kit  # noqa: E402
import npc_moves  # noqa: E402
import npc_skin as paint_  # noqa: E402
from anatomy import FINGERS, OURS, Body  # noqa: E402
from kit import Sculptor, export, material, mix, shade, skeleton  # noqa: E402

kit.FINE = True
V = Vector
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))
DRAFT = bool(os.environ.get("DRAFT"))
TALL = {"muirne": 1.84, "cathal": 1.90, "goban": 1.98}[WHO]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models", "npcs", WHO + ".glb")
bpy.ops.wm.read_factory_settings(use_empty=True)
human = Body("npc_" + WHO, TALL)
FACES = [list(dict.fromkeys(f)) for f in human.faces.tolist()]
BODY_FACES = [f for f in FACES if not human.eyes[f[0]]]
rng = random.Random(4)


def ease(a, b, t):
    t = min(1, max(0, (t - a) / (b - a)))
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------------ standing: from arms out to arms at rest
# Where each wrist goes, which way the elbow and the hand point, and how far the fingers bend.
# Measured from the shoulder, in shares of the body's height: right, forward, up.
POSE = {
    "muirne": {"r": {"wrist": (.035, .165, -.190), "pole": (.8, -.5, -.6), "hand": (-.15, 1, -.42), "palm": (0, -.25, -1), "curl": .25},
        "l": {"wrist": (.050, .075, -.245), "pole": (1, -.55, -.1), "hand": (-.75, .35, -.55), "palm": (-.75, -.45, .1), "curl": .55}},
    "cathal": {"r": {"wrist": (-.010, .185, -.170), "pole": (.8, -.4, -.8), "hand": (-.55, .85, .10), "palm": (-.35, -.1, 1), "curl": .55},
        "l": {"wrist": (-.010, .185, -.170), "pole": (.8, -.4, -.8), "hand": (-.55, .85, .10), "palm": (-.35, -.1, 1), "curl": .55}},
    "goban": {"r": {"wrist": (.055, .095, -.245), "pole": (.7, -.8, -.2), "hand": (.05, .75, -.55), "palm": (-1, 0, 0), "curl": 1.0},
        "l": {"wrist": (.065, .030, -.290), "pole": (.8, -.8, -.1), "hand": (.02, .25, -1), "palm": (-1, .1, 0), "curl": .5}},
}[WHO]
BEND = {"index": (48, 62, 34), "middle": (54, 66, 36), "ring": (58, 66, 36), "pinky": (60, 64, 34), "thumb": (24, 24, 30)}


def turn_to(a, b):
    return V(a).normalized().rotation_difference(V(b).normalized())


def about(q, at, to=None):
    return Matrix.Translation(to if to is not None else at) @ q.to_matrix().to_4x4() @ Matrix.Translation(-V(at))


def matrices(k):
    """A matrix per bone. `k` is 0 for the body as it was made and 1 for the standing pose."""
    j = {b: V(p) for b, p in human.joint.items()}
    m = {b: Matrix.Identity(4) for b in human.bones}
    for n, sx in (("r", 1), ("l", -1)):
        p = POSE[n]
        side = lambda q: V((q[0] * sx, q[1], q[2]))  # noqa: E731
        s, e, w = j["upperarm_" + n], j["lowerarm_" + n], j["hand_" + n]
        a, b = (e - s).length, (w - e).length
        goal = s + side(p["wrist"]) * TALL
        d = goal - s
        far = min(d.length, (a + b) * .995)
        d.normalize()
        pole = side(p["pole"])
        out = (pole - d * d.dot(pole)).normalized()
        c = math.acos(max(-1, min(1, (a * a + far * far - b * b) / (2 * a * far))))
        elbow = s + (d * math.cos(c) + out * math.sin(c)) * a
        wrist = s + d * far
        q1 = Quaternion().slerp(turn_to(e - s, elbow - s), k)
        m1 = about(q1, s)
        q2 = Quaternion().slerp(turn_to(w - e, wrist - elbow), k)
        m2 = about(q2, e, m1 @ e)
        knuckle = {f: j[f"{f}_01_{n}"] for f in FINGERS}
        along = (knuckle["middle"] - w).normalized()
        across = knuckle["index"] - knuckle["pinky"]
        across = (across - along * across.dot(along)).normalized()
        palm = along.cross(across) * (1 if n == "r" else -1)
        if (V(human.tip["middle_03_" + n]) - knuckle["middle"]).normalized().dot(palm) < 0:
            palm = -palm
        to = side(p["hand"]).normalized()
        to_palm = side(p["palm"])
        to_palm = (to_palm - to * to.dot(to_palm)).normalized()
        now, then = Matrix((along, palm, along.cross(palm))).transposed(), Matrix((to, to_palm, to.cross(to_palm))).transposed()
        q3 = q2.slerp((then @ now.inverted()).to_quaternion(), k)
        m3 = about(q3, w, m2 @ w)
        m["upperarm_" + n], m["lowerarm_" + n], m["hand_" + n] = m1, m2, m3
        for f in FINGERS:
            run = Matrix.Identity(4)
            for i in range(3):
                name = f"{f}_0{i + 1}_{n}"
                a0, b0 = V(human.joint[name]), V(human.tip[name])
                aim = palm if f != "thumb" else (palm - across * .5).normalized()
                axis = (b0 - a0).cross(aim).normalized()
                run = run @ Matrix.Translation(a0) @ Matrix.Rotation(math.radians(BEND[f][i] * p["curl"] * k), 4, axis) @ Matrix.Translation(-a0)
                m[name] = m3 @ run
        clav = "clavicle_" + n
        if clav in m:
            pass
    return m


def posed(k):
    m = matrices(k)
    stack = np.array([np.array(m[b]) for b in human.bones])
    blended = np.einsum("vb,bij->vij", human.weights, stack)
    return np.einsum("vij,vj->vi", blended, np.c_[human.points, np.ones(len(human.points))])[:, :3]


def carve():
    """Bone under the skin: brow ridge, sunk eyes, cheekbones, hollow cheeks and a jaw. The body maker keeps
    all of these soft, and from a few metres away it is these planes that make a face, not the pores."""
    much = {"muirne": .85, "cathal": 1.15, "goban": 1.1}[WHO]
    P = human.points
    ball = P[human.eyes]
    right = ball[ball[:, 0] > 0]
    ex, ez = right[:, 0].mean(), right[:, 2].mean()
    u = (P[:, 2].max() - ez) / .115
    x, z = np.abs(P[:, 0]) / u, (P[:, 2] - ez) / u
    front = np.clip((P[:, 1] - (ball[:, 1].max() - .085 * u)) / (.05 * u), 0, 1) * (z > -.14) * ~human.eyes
    even = 1 + .16 * np.sign(P[:, 0])  # no face is the same left and right
    e = ex / u
    #  place (x, z), size, and push in millimetres: outward to the side, forward, up
    for x0, z0, wx, wz, dx, dy, dz in (
            (e, .021, .020, .007, 0, 3.4, -.6), (0, .022, .010, .008, 0, 1.4, 0),  # brow ridge and between the brows
            (e + .013, .012, .009, .006, 0, 2.2, -1.4),  # the fold that hangs over the outer lid
            (e - .017, .006, .006, .009, 0, -2.6, 0), (e, -.021, .014, .005, 0, -1.3, 0),  # around the eye
            (.064, .032, .012, .018, -2.6, -1.0, 0),  # temples
            (.047, -.024, .014, .008, 1.6, 2.6, 0), (.046, -.052, .013, .013, -1.6, -3.4, 0),  # cheekbone, and the hollow below it
            (.057, -.078, .012, .010, 2.6, 0, 0), (0, -.008, .0045, .016, 0, 1.3, 0), (.0115, -.012, .004, .014, 0, -1.2, 0)):  # jaw, bridge of the nose
        k = np.exp(-((x - x0) / wx) ** 2 - ((z - z0) / wz) ** 2) * front * even * much * u * .001
        P[:, 0] += k * dx * np.sign(P[:, 0])
        P[:, 1] += k * dy
        P[:, 2] += k * dz
    P[human.eyes, 1] -= .0010 * u


carve()
REST = posed(1)
FINAL = matrices(1)
SPOT = {b: FINAL[b] @ V(p) for b, p in human.joint.items()}  # joints in the standing pose
TIP = {b: FINAL[b] @ V(p) for b, p in human.tip.items()}


def ours(b):
    part, n = (b[:-2], b[-1]) if b[-2:] in ("_l", "_r") else (b, "")
    if part.split("_")[0] in FINGERS:
        return "hand_" + n
    o = OURS.get(part)
    return o + n if o and o.endswith("_") else o or "hips"


PULL = []
for row in human.weights:
    w = {}
    for i in np.nonzero(row > .02)[0]:
        w[ours(human.bones[i])] = w.get(ours(human.bones[i]), 0) + float(row[i])
    PULL.append(w)
MAIN = [max(w, key=w.get) for w in PULL]
near_body = KDTree(len(REST))
for i, p in enumerate(REST):
    near_body.insert(p, i)
near_body.balance()


near_made = KDTree(len(human.points))  # the same body as it was made, with its arms out
for i, p in enumerate(human.points):
    near_made.insert(p, i)
near_made.balance()
BORN = {}  # where each point of a dress was before it dropped


def body_bones(p, born=None):
    """The pull of the closest skin. For cloth that was sewn with the arms out, the skin it was close to then:
    once the arms hang, a sleeve lies against the ribs and nobody could tell the two apart."""
    out = {}
    for q, i, d in near_body.find_n(p, 8) if born is None else near_made.find_n(born, 8):
        for b, v in PULL[i].items():
            out[b] = out.get(b, 0) + v / (d + .01)
    total = sum(out.values())
    return {b: v / total for b, v in out.items() if v > .03 * total}


def front_bones(p):
    """An apron never follows the arms."""
    w = {b: v for b, v in skirt_bones(p).items() if not b.startswith(("upper", "fore", "hand"))}
    return w if sum(w.values()) > .05 else {"chest": 1.0}


def skirt_bones(p, born=None):
    """Cloth below the belt follows the hips, whatever leg it is close to."""
    k = ease(HIP + .02, HIP - .10, p.z) if p.z < HIP + .02 else 0
    w = {b: v * (1 - k) for b, v in body_bones(p, born).items() if not b.startswith(("hand", "fore")) or p.z > HIP + .1}
    w["hips"] = w.get("hips", 0) + k + .001
    return w


HIP = float(human.joint["thigh_r"][2])
WAIST = float(human.joint["spine_02"][2])
NECK = float(human.joint["neck_01"][2])
SHOULDER = float(human.joint["upperarm_r"][2])

# ------------------------------------------------------------------ cloth
STEPS = 8
scene = bpy.context.scene


def link(name, verts, faces):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(p) for p in verts], [], faces)
    ob = bpy.data.objects.new(name, me)
    scene.collection.objects.link(ob)
    return ob


def collider():
    """The body, moving from arms out to the standing pose in the first frames."""
    ob = link("collider", posed(0), BODY_FACES)
    ob.shape_key_add(name="Basis")
    for i in range(1, STEPS + 1):
        key = ob.shape_key_add(name=str(i))
        key.data.foreach_set("co", posed(i / STEPS).ravel())
        for j in range(STEPS + 1):
            key.value = 1.0 if i == j else 0.0
            key.keyframe_insert("value", frame=2 + j * 5)
    act = ob.data.shape_keys.animation_data.action
    for layer in act.layers:
        for strip in layer.strips:
            for bag in strip.channelbags:
                for c in bag.fcurves:
                    for key in c.keyframe_points:
                        key.interpolation = "LINEAR"
    solid(ob, .006)
    return ob


def solid(ob, thick):
    ob.modifiers.new("Collision", "COLLISION")
    ob.collision.thickness_outer = thick
    ob.collision.cloth_friction = 12


def slice_of(z, bones=("hips", "spine", "chest", "thigh_r", "thigh_l", "shin_r", "shin_l", "neck")):
    """Half width, half depth and middle of the trunk at a height."""
    p = np.array([q for q, b in zip(human.points, MAIN) if abs(q[2] - max(z, .16 * TALL / 1.8)) < .035 and b in bones])
    return (p[:, 0].max() - p[:, 0].min()) / 2, (p[:, 1].max() - p[:, 1].min()) / 2, (p[:, 1].max() + p[:, 1].min()) / 2


def tube(rings, seg=40):
    """A closed tube through (middle, half width, half depth, side, front)."""
    verts, faces = [], []
    for at, rx, ry, side, front in rings:
        for i in range(seg):
            t = 2 * math.pi * i / seg
            verts.append(V(at) + V(side) * math.cos(t) * rx + V(front) * math.sin(t) * ry)
    for k in range(len(rings) - 1):
        for i in range(seg):
            j = (i + 1) % seg
            faces.append([k * seg + i, k * seg + j, (k + 1) * seg + j, (k + 1) * seg + i])
    faces += [list(range(seg))[::-1], [len(verts) - seg + i for i in range(seg)]]
    return verts, faces


def trunk(rows):
    """Rings around the trunk: (height, room, extra half width, extra half depth)."""
    out = []
    for z, room, wx, wy in rows:
        rx, ry, y = slice_of(z)
        out.append(((0, y, z), rx + room + wx, ry + room + wy, X, Y))
    return tube(out)


def arm_tube(n, rows, start=-.35):
    """Rings along the arm as it was made: (place, half width). 0 shoulder, 1 elbow, 2 wrist."""
    j = [V(human.joint[b + n]) for b in ("upperarm_", "lowerarm_", "hand_")]
    out = []
    for t, r in rows:
        at = j[0] + (j[1] - j[0]) * t if t <= 1 else j[1] + (j[2] - j[1]) * (t - 1)
        d = ((j[1] - j[0]) if t < .8 else (j[2] - j[0]) if t < 1.2 else (j[2] - j[1])).normalized()
        front = (Y - d * d.y).normalized()
        out.append((at, r, r, d.cross(front), front))
    return tube(out, 24)


def along_arm(p):
    """How far along either arm a point lies, or None when it is off the arm."""
    best = None
    for n in "rl":
        j = [V(human.joint[b + n]) for b in ("upperarm_", "lowerarm_", "hand_")]
        for i in (0, 1):
            d = j[i + 1] - j[i]
            t = (p - j[i]).dot(d) / d.length_squared
            far = (p - (j[i] + d * min(1.3 if i else 1, max(0, t)))).length
            if best is None or far < best[0]:
                best = (far, i + max(0 if i else -1, t))
    return best


def cut(pieces, open_at, size=.013, smooth=6):
    """Join closed shapes into one piece of cloth, then cut the holes for head, hands and legs."""
    obs = [link("piece", *p) for p in pieces]
    bpy.ops.object.select_all(action="DESELECT")
    for ob in obs:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1:
        bpy.ops.object.join()
    ob = obs[0]
    m = ob.modifiers.new("Remesh", "REMESH")
    m.mode, m.voxel_size = "VOXEL", size
    bpy.ops.object.modifier_apply(modifier="Remesh")
    m = ob.modifiers.new("Smooth", "SMOOTH")
    m.iterations, m.factor = smooth, .5
    bpy.ops.object.modifier_apply(modifier="Smooth")
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if open_at(f.calc_center_median())], context="FACES")
    # Keep the biggest piece and tidy its edge.
    left, best = set(bm.verts), []
    while left:
        group, todo = [], [left.pop()]
        while todo:
            v = todo.pop()
            group.append(v)
            for e in v.link_edges:
                o = e.other_vert(v)
                if o in left:
                    left.remove(o)
                    todo.append(o)
        best = max(best, group, key=len)
    keep = set(best)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v not in keep], context="VERTS")
    for _ in range(6):
        rim = [v for v in bm.verts if v.is_boundary]
        new = {v: sum((e.other_vert(v).co for e in v.link_edges if e.is_boundary), V((0, 0, 0))) / max(1, sum(e.is_boundary for e in v.link_edges)) for v in rim}
        for v, p in new.items():
            v.co = v.co.lerp(p, .5)
    bm.to_mesh(ob.data)
    bm.free()
    return ob


def drop(ob, pin=None, mass=.35, stiff=12, bend=.4, room=.0, frames=75, gap=.005, itself=False):
    """Let the cloth fall. `pin(point)` says how firmly a spot is held (a belt). `room` makes it wider than cut."""
    if pin:
        g = ob.vertex_groups.new(name="pin")
        for v in ob.data.vertices:
            k = pin(v.co)
            if k > 0:
                g.add([v.index], k, "REPLACE")
    born = [v.co.copy() for v in ob.data.vertices]
    c = ob.modifiers.new("Cloth", "CLOTH")
    s = c.settings
    s.quality, s.mass, s.air_damping = 6, mass, 2.0
    s.tension_stiffness = s.compression_stiffness = stiff
    s.shear_stiffness, s.bending_stiffness = stiff * .4, bend
    s.tension_damping = s.compression_damping = 8
    s.bending_damping = 1.0
    s.shrink_min = -room
    if pin:
        s.vertex_group_mass = "pin"
    c.collision_settings.collision_quality = 3
    c.collision_settings.distance_min = gap
    c.collision_settings.use_self_collision = itself
    c.point_cache.frame_start, c.point_cache.frame_end = 1, frames
    for f in range(1, frames + 1):
        scene.frame_set(f)
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    ob.modifiers.clear()
    ob.data = me
    BORN[ob.name] = born
    scene.frame_set(1)
    return ob


def resting(ob, thick=.006):
    """Cloth that already hangs, for the next layer to lie on. It only counts from the moment the arms are down."""
    solid(ob, thick)


def seams(me, edges, bones, wide, color, mat):
    """A woven band sewn along every edge of a piece of cloth."""
    to = {}
    for a, b in edges:
        to.setdefault(a, []).append(b)
        to.setdefault(b, []).append(a)
    left = set(to)
    while left:
        loop = [left.pop()]
        while True:
            nxt = next((v for v in to[loop[-1]] if v in left), None)
            if nxt is None:
                break
            left.remove(nxt)
            loop.append(nxt)
        if len(loop) < 12:
            continue
        closed = loop[0] in to[loop[-1]]
        line = [me.vertices[v].co.copy() for v in loop]
        for _ in range(4):
            line = [p if not closed and i in (0, len(line) - 1) else (line[i - 1] + p * 2 + line[(i + 1) % len(line)]) / 4 for i, p in enumerate(line)]
        line = line[::2] + ([line[0]] if closed else [line[-1]])
        low = sum(p.z for p in line) / len(line)
        s.tube(line, wide * .45, bones, color=mix(color, MUD, .8 * WORN[0]) if low < .4 else mix(color, SOOT, .35 * WORN[1]), mat=mat, seg=6, caps=not closed)


MUD, SOOT = (.115, .085, .058), (.045, .038, .034)
WORN = {"muirne": (.55, .60), "cathal": (.85, .10), "goban": (.60, .95)}[WHO]  # how much mud, and how much soot


def dirty(c, p, mat):
    """What work and weather do to cloth: mud at the hem, soot and grease down the front and on the cuffs, sun on the shoulders."""
    wide, fine = noise.noise(p * 7 + V((3, 1, 8))), noise.noise(p * 26)
    c = shade(c, 1 + .16 * wide + .08 * fine)
    c = mix(c, shade(c, 1.35), .55 * ease(SHOULDER - .09, SHOULDER + .03, p.z))
    mud = ease(.46, .06, p.z + .13 * wide + .04 * fine) * WORN[0]
    belly = ease(-.02, .10, p.y) * ease(HIP - .42, HIP - .05, p.z) * ease(SHOULDER, SHOULDER - .16, p.z)
    if mat != "Leather":  # the apron keeps the rest of it clean
        belly *= ease(BELT - .12, BELT + .02, p.z)
    hand = max(ease(.27, .07, (p - SPOT[h]).length) * ease(-.03, .05, p.z - SPOT[h].z) for h in ("hand_r", "hand_l"))
    soot = min(.88, (belly * max(0, .42 + 1.1 * wide + .6 * fine) + hand * (.75 + .5 * fine)) * WORN[1])
    return mix(mix(c, MUD, mud), SOOT, soot)


def wear_cloth(s, ob, mat, color, bones, thick=.006, border=None, lay=None, seen=None):
    """Put the hanging cloth into the model, with a thickness, and a border colour along its edges."""
    me = ob.data
    n = len(me.vertices)
    m = ob.modifiers.new("Smooth", "SMOOTH")
    m.iterations, m.factor = 2, .4
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    normal = [v.normal.copy() for v in me.vertices]
    if sum(normal[p.vertices[0]].dot(p.normal) for p in me.polygons) < 0:
        normal = [-q for q in normal]
    rim = {}
    for p in me.polygons:
        for a, b in p.edge_keys:
            rim[(a, b)] = rim.get((a, b), 0) + 1
    edges = [e for e, k in rim.items() if k == 1]
    on_edge = KDTree(max(1, len(edges)))
    for i, (a, b) in enumerate(edges):
        on_edge.insert((me.vertices[a].co + me.vertices[b].co) / 2, i)
    on_edge.balance()
    far = [on_edge.find(v.co)[2] or 9 for v in me.vertices]
    if bones in (skirt_bones, body_bones):
        pull = [bones(v.co, p) for v, p in zip(me.vertices, BORN[ob.name])]
    else:
        pull = [bones(v.co) for v in me.vertices]
    base = len(s.verts)
    for k in (0, 1):
        for v, q, w in zip(me.vertices, normal, pull):
            s.point(v.co + q * (thick * (.5 - k)), w)
    plain = color if callable(color) else (lambda p: color)

    def tone(p):
        return dirty(plain(p), p, mat)
    for p in me.polygons:
        if seen and not seen(p.center):
            continue
        f = list(p.vertices)
        c = tone(p.center)
        # Weave runs around the body and down, in metres.
        t = [math.atan2(me.vertices[v].co.x, me.vertices[v].co.y - .02) for v in f]
        t = [a + 2 * math.pi if a < t[0] - math.pi else a - 2 * math.pi if a > t[0] + math.pi else a for a in t]
        uv = [(a * .22, me.vertices[v].co.z) for a, v in zip(t, f)]
        if lay:
            uv = lay([me.vertices[v].co for v in f])
        s.face([base + v for v in f], c, mat, uv)
        if min(far[v] for v in f) < .16:  # the inside only shows near an edge
            s.face([base + n + v for v in f][::-1], shade(c, .5), mat, uv[::-1])
    if border:
        close = KDTree(n)
        for v in me.vertices:
            close.insert(v.co, v.index)
        close.balance()
        seams(me, edges, lambda p: pull[close.find(p)[1]], *border, mat)
    for a, b in edges:
        if seen and not seen(me.vertices[a].co):
            continue
        s.face([base + a, base + b, base + n + b, base + n + a], shade(tone(me.vertices[a].co), .8), mat)


# ------------------------------------------------------------------ skin, face and hair
SKIN = {"muirne": (.86, .60, .47), "cathal": (.84, .63, .52), "goban": (.74, .50, .37)}[WHO]
HAIR = {"muirne": (.36, .155, .075), "cathal": (.72, .70, .66), "goban": (.10, .07, .055)}[WHO]
IRIS = {"muirne": (.20, .38, .24), "cathal": (.28, .42, .55), "goban": (.26, .15, .07)}[WHO]
EYES = []
for sg in (-1, 1):
    e = np.array([p for p, i in zip(REST, human.eyes) if i and p[0] * sg > 0])
    EYES.append((V((e.max(0) + e.min(0)) / 2), float((e.max(0) - e.min(0))[[0, 2]].mean() / 2)))
EYE_Z, EYE_X = EYES[1][0].z, EYES[1][0].x
HEAD_FACES = [f for f in BODY_FACES if MAIN[f[0]] == "head"]
skull = BVHTree.FromPolygons(REST.tolist(), HEAD_FACES)
hp = np.array([REST[v] for f in HEAD_FACES for v in f])
CROWN, FRONT, BACK = hp[:, 2].max(), hp[:, 1].max(), hp[:, 1].min()
MID = V((0, (FRONT + BACK) / 2 - .012, EYE_Z + .02))
UNIT = (CROWN - EYE_Z) / .115  # a measure for the face


def on_head(x, z):
    hit = skull.ray_cast(V((x, 1, z)), V((0, -1, 0)))
    return (hit[0], hit[1]) if hit[0] else (V((x, .1, z)), Y)


MOUTH_Z = EYE_Z - .058 * UNIT
CHIN_Z = min(p[2] for p, b in zip(REST, MAIN) if b == "head" and p[1] > FRONT - .05)


def edge(a, b, t):
    t = np.clip((t - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# The hairline: degrees around the head from the front, and height above the eyes. Lower at the temples,
# around the ear and down to the neck.
HAIRLINE = {"muirne": ((0, 14, 30, 44, 58, 72, 82, 92, 108, 125, 150, 180), (.071, .069, .074, .070, .048, .018, -.004, .020, .016, -.026, -.046, -.054)),
    "cathal": ((0, 40, 60, 74, 84, 94, 108, 125, 150, 180), (.12, .10, .046, .010, -.010, .022, .018, -.022, -.044, -.050)),
    "goban": ((0, 14, 30, 44, 58, 72, 82, 92, 108, 125, 150, 180), (.076, .076, .086, .078, .046, .012, -.020, .020, .016, -.024, -.044, -.050))}[WHO]


def hairy(P):
    """How thick the hair grows at each place on the head, 0 to 1. The edge is soft and uneven."""
    a = np.degrees(np.arctan2(np.abs(P[:, 0]), P[:, 1] - MID.y))
    z = (P[:, 2] - EYE_Z) / UNIT - np.interp(a, *HAIRLINE) + .006 * paint_.value(P, .011, 5) + .003 * paint_.value(P, .004, 6)
    k = edge(-.004, .012, z)
    if WHO == "cathal":  # bald on top
        k *= 1 - edge(.060, .082, (P[:, 2] - EYE_Z) / UNIT + .008 * paint_.value(P, .02, 8))
    return k


def scalp(p):
    return float(hairy(np.array([tuple(p)]))[0])


# Where the nose ends and the lips meet, read from the outline of the face.
line_ = [(z, on_head(0, z)[0].y) for z in np.linspace(EYE_Z - .095 * UNIT, EYE_Z - .012 * UNIT, 120)]
NOSE_Z = max(line_, key=lambda q: q[1])[0]
low_ = [q for q in line_ if NOSE_Z - .046 * UNIT < q[0] < NOSE_Z - .016 * UNIT]
dips = [(low_[i][1] - (low_[i - 6][1] + low_[i + 6][1]) / 2, low_[i][0]) for i in range(6, len(low_) - 6)]
MOUTH_Z = min(dips)[1]
print("face", round(EYE_Z, 3), "nose", round((NOSE_Z - EYE_Z) / UNIT, 3), "mouth", round((MOUTH_Z - EYE_Z) / UNIT, 3))
AGE = {"muirne": .6, "cathal": 1.0, "goban": .65}[WHO]


def ink(P):
    """The vow mark on the skin: Muirne's on the back of her right hand, Cathal's on the outer side of his. 0 to 1."""
    if WHO == "goban":
        return np.zeros(len(P))
    wrist = SPOT["hand_r"]
    along = (SPOT["middle_01_r"] - wrist).normalized()
    across = SPOT["index_01_r"] - SPOT["pinky_01_r"]
    across = (across - along * across.dot(along)).normalized()
    palm = along.cross(across)
    if palm.dot(TIP["middle_02_r"] - SPOT["middle_01_r"]) < 0:
        palm = -palm
    out, foot, tall = -palm, wrist + along * .020, .062
    if WHO == "cathal":  # his palms are up, under the book
        out = V((.85, .55, 0))
        out = (out - along * out.dot(along)).normalized()
        across, foot, tall = out.cross(along), wrist + along * .006, .052
    q = P - np.array(foot)
    x, y, z = q @ np.array(across) / tall, q @ np.array(along) / tall, q @ np.array(out)
    far = np.full(len(P), 9.0)
    for line in VOWS["Earth" if WHO == "muirne" else "Haste"]:
        for (ax, ay), (bx, by) in zip(line, line[1:]):
            dx, dy = bx - ax, by - ay
            t = np.clip(((x - ax) * dx + (y - ay) * dy) / max(1e-9, dx * dx + dy * dy), 0, 1)
            far = np.minimum(far, np.hypot(x - ax - dx * t, y - ay - dy * t))
    return edge(.052, .028, far) * (z > 0) * (z < .06) * np.clip(.80 + .22 * paint_.value(P, .003, 91), 0, 1)


def paint_skin(P, limb):
    """Colour, height and roughness of the skin at each place."""
    n, cells = paint_.value, paint_.cells
    x, z, front = np.abs(P[:, 0]) / UNIT, (P[:, 2] - EYE_Z) / UNIT, P[:, 1] - MID.y
    face = np.zeros(len(P)) if limb else edge(.0, .03, front) * edge(-.13, -.10, z)
    g = lambda x0, z0, wx, wz: np.exp(-((x - x0) / wx) ** 2 - ((z - z0) / wz) ** 2) * face  # noqa: E731
    big, mid, small, tiny = n(P, .034, 1), n(P, .012, 2), n(P, .0045, 3), n(P, .0016, 4)
    c = np.array(SKIN)[None] * (1 + .06 * big + .065 * mid + .06 * small + .05 * tiny)[:, None]
    nose, mouth_ = (NOSE_Z - EYE_Z) / UNIT, (MOUTH_Z - EYE_Z) / UNIT
    # Blood close to the surface: cheeks, nose, ears, chin and knuckles, always in patches.
    ear = 0 if limb else edge(.066, .078, x) * (np.abs(z + .005) < .05)
    red = .55 * g(.043, nose + .006, .020, .017) + .62 * g(0, nose, .017, .013) + .22 * g(0, mouth_ - .032, .018, .012) + .22 * g(0, .045, .04, .02) + .5 * ear
    red = np.clip(red * (1 + .7 * mid + .4 * small) + .13 * big + .10 * mid + (.16 if limb else .05), 0, 1)
    c *= 1 - red[:, None] * np.array((.10, .36, .36))
    # Depth that reads from across a street: darker sockets, hollows and sides, sun on brow, cheekbones and nose.
    e = EYE_X / UNIT
    low = .06 * g(e, .009, .021, .011) + .20 * g(e - .015, .003, .008, .012) + .40 * g(.050, -.050, .015, .016) + .30 * g(.013, -.012, .005, .018) + .35 * g(0, mouth_ - .016, .016, .005) + .25 * g(.066, .022, .012, .022)
    sunny = .22 * g(e, .026, .018, .006) + .24 * g(.045, -.025, .014, .008) + .20 * g(0, -.012, .0045, .022) + .12 * g(0, .050, .035, .020)
    c *= (1 - low * (.55 + .25 * AGE))[:, None] ** np.array((.75, 1.0, 1.05)) * (1 + sunny)[:, None]
    # Thin skin: bluish brown under the eyes, sallow around the mouth and on the temples.
    under = g(EYE_X / UNIT, -.017, .017, .009) * (.55 + .35 * AGE)
    lid = g(EYE_X / UNIT, .009, .019, .008)
    c *= 1 - under[:, None] * np.array((.26, .36, .28)) - lid[:, None] * np.array((.06, .14, .13))
    sallow = np.clip(g(0, mouth_, .040, .024) + .7 * g(.066, .025, .014, .02), 0, 1) * .5
    c *= 1 - sallow[:, None] * np.array((.05, .02, .10))
    # Freckles, or the spots of old age, which gather where the sun gets at them.
    sun = np.clip(.45 + .8 * mid + .5 * big, 0, 1) * (np.clip(g(.03, nose + .008, .045, .03) + .6 * g(0, .05, .07, .03) + .15, 0, 1) if not limb else .6)
    for size, seed, much in (((.0042, 21, .85), (.0065, 22, .6)) if WHO == "muirne" else ((.012, 23, .75), (.007, 24, .5)) if WHO == "cathal" else ((.009, 25, .35),)):
        d, who = cells(P + (small * .0006)[:, None], size, seed)
        spot = (1 - edge(.10 + .16 * who, .17 + .22 * who, d)) * (who < sun * 1.1) * much
        c *= 1 - spot[:, None] * np.array((.32, .50, .58))
    # Small broken veins on nose and cheeks.
    vein = edge(.90, 1.0, 1 - np.abs(n(P, .0055, 31)) * 3) * np.clip(red - .25, 0, 1) * AGE
    c *= 1 - vein[:, None] * np.array((.08, .42, .38))
    height = -.00005 * tiny + .00006 * small
    rough = .50 + .06 * mid + .05 * small
    # Pores: wide on nose and cheeks, fine elsewhere.
    wide = .35 + (0 if limb else .9 * g(0, nose + .008, .022, .022) + .7 * g(.034, nose + .004, .018, .018) + .3 * g(0, .05, .04, .02))
    d, who = cells(P, .00150, 41)
    pore = (1 - edge(.05, .42, d)) * wide * (.4 + who)
    height -= .00019 * pore
    c *= 1 - .26 * pore[:, None]
    # The fine net of lines that all skin has.
    d, _ = cells(P * (1, 1, 1.5), .0021, 43)
    height -= .00007 * edge(.3, .75, d)
    crease = np.zeros(len(P))
    if limb:
        crease += .35 * edge(.72, 1.0, np.sin(P @ np.array((310.0, 420.0, 900.0)) + 3 * mid)) * edge(-.2, .5, big)
    else:
        wander = z + .0035 * n(P, .030, 51) + .0012 * n(P, .008, 52)
        for z0, deep, reach in ((.036, .55, .034), (.046, .9, .046), (.0555, 1.0, .050), (.065, .7, .042)):  # forehead
            up = .010 * edge(0, .05, x) - .012 * edge(.02, .06, x) * x / .05
            crease += deep * np.exp(-((wander - z0 - up) / .00125) ** 2) * edge(reach + .012, reach - .006, x) * (.55 + .6 * n(P, .016, 53 + int(z0 * 1000))).clip(0, 1) * face
        for x0, lean in ((.0085, .10), (.0068, -.06)):  # between the brows, never the same left and right
            side = P[:, 0] > 0 if x0 > .008 else P[:, 0] < 0
            crease += .8 * np.exp(-((x - x0 - lean * (z - .026) + .0008 * mid) / .0011) ** 2) * np.exp(-((z - .027) / .010) ** 2) * side * face
        cx, cz = x - EYE_X / UNIT - .013, z + .002  # crow's feet
        ang, far = np.arctan2(cz, np.maximum(cx, 1e-4)), np.hypot(cx, cz)
        crease += .6 * np.maximum(0, np.cos(ang * 7.5 + 1.2 * n(P, .02, 57))) ** 8 * edge(.006, .011, far) * edge(.024, .012, far) * (cx > .001) * (np.abs(ang) < 1.1) * face
        for z0, deep in ((-.0125, .5), (-.0165, .75), (-.0215, .55)):  # under the eyes
            bow = z0 - .004 * np.cos((x - EYE_X / UNIT) / .016)
            crease += deep * np.exp(-((z - bow - .0010 * small) / .0008) ** 2) * edge(.019, .011, np.abs(x - EYE_X / UNIT)) * face
        fold = .0165 + .50 * np.clip(nose + .006 - z, 0, .05)  # from the nose to the mouth's corner
        crease += 1.1 * np.exp(-((x - fold + .0008 * mid) / .0016) ** 2) * edge(nose + .010, nose + .001, z) * edge(mouth_ - .012, mouth_ + .004, z) * face
        lipline = np.maximum(0, np.sin(P[:, 0] / UNIT * 2 * np.pi / .0040 + 1.5 * mid)) ** 6 * np.exp(-((z - mouth_ - .012) / .005) ** 2) * edge(.020, .012, x)
        crease += .35 * lipline * face
        neck = edge(-.095, -.12, z) * np.maximum(0, np.sin(wander * 2 * np.pi / .021)) ** 22
        crease += .40 * neck * edge(.065, .040, x) * edge(-.175, -.155, z)
    crease *= AGE
    height -= .00052 * crease
    c *= 1 - np.clip(crease, 0, 1.2)[:, None] * np.array((.16, .25, .25))
    if not limb:
        # Lips: uneven edge, dry vertical lines, darker where they meet.
        half = .0265
        t = np.clip(x / half, 0, 1)
        top = .0062 * (1 - t ** 2.2) * (1 - .16 * np.exp(-(x / .0035) ** 2)) + .0007 * small
        low = -.0088 * (1 - t ** 2.4) + .0008 * mid
        dz = z - mouth_ + .0016 * t * t
        lips = edge(top + .0012, top - .0014, dz) * edge(low - .0016, low + .0014, dz) * edge(half + .001, half - .004, x) * face
        dry = np.maximum(0, np.sin(P[:, 0] / UNIT * 2 * np.pi / .0017 + 2.5 * small)) ** 3
        c = c * (1 - .72 * lips[:, None]) + (np.array(SKIN) * (.80, .57, .56) * (1 + .10 * small + .08 * tiny)[:, None]) * (.72 * lips[:, None])
        c *= 1 - .10 * (lips * dry)[:, None]
        height -= .00016 * lips * dry
        seam = np.exp(-(dz / .0011) ** 2) * edge(half + .004, half - .004, x) * face
        c *= 1 - .55 * seam[:, None]
        rough += -.10 * lips - .10 * g(0, nose + .012, .014, .024) - .06 * g(0, .045, .035, .02) + .05 * under
        # Roots under the hair, and a shaved shadow where a beard grows.
        roots = hairy(P) * np.clip(.90 + .30 * tiny, 0, 1)
        c = c * (1 - .85 * roots[:, None]) + np.array(HAIR) * .50 * (.85 * roots[:, None])
        if WHO != "muirne":
            d, who = cells(P, .0012, 61)
            chin = beard_np(P)
            c = c * (1 - (.55 * chin)[:, None]) + np.array(BEARD) * .45 * (.55 * chin)[:, None]
        rough += .15 * roots
    if WHO != "cathal":  # soot, thick in the lines of the hands
        soot = np.clip(.18 * limb + .8 * n(P, .025, 71) + .5 * small, 0, 1) * ((.75 if limb else .34) if WHO == "goban" else (.60 if limb else .16))
        soot = np.clip(soot + (.5 * crease if limb else 0), 0, .85)
        c = c * (1 - soot[:, None]) + np.array((.09, .07, .06)) * soot[:, None]
        rough += .2 * soot
    if limb:
        c = c + (np.array((.075, .085, .10)) - c) * (.85 * ink(P))[:, None]
    return np.clip(c, .01, 1), height, np.clip(rough, .25, .95)


def bake(ob, name, limb, size):
    """Paint the skin of one piece onto two pictures."""
    me = ob.data
    n = len(me.polygons)
    co = np.array([tuple(v.co) for v in me.vertices], np.float32)
    quads = np.array([list(p.vertices) + [p.vertices[-1]] * (4 - len(p.vertices)) for p in me.polygons])
    uv = np.zeros((len(me.loops), 2), np.float32)
    me.uv_layers.active.data.foreach_get("uv", uv.ravel()) if False else None
    flat = np.empty(len(me.loops) * 2, np.float32)
    me.uv_layers.active.data.foreach_get("uv", flat)
    uv = flat.reshape(-1, 2)
    first = np.array([p.loop_start for p in me.polygons])
    many = np.array([p.loop_total for p in me.polygons])
    corner = np.stack([uv[first + np.minimum(k, many - 1)] for k in range(4)], 1)
    corner[:, :, 1] = 1 - corner[:, :, 1]
    tris = np.concatenate((quads[:, (0, 1, 2)], quads[:, (0, 2, 3)]))
    tuv = np.concatenate((corner[:, (0, 1, 2)], corner[:, (0, 2, 3)]))
    if not limb:  # what lies further out is painted last
        order = np.argsort(np.linalg.norm(co[tris].mean(1)[:, :2] - (0, MID.y), axis=1))
        tris, tuv = tris[order], tuv[order]
    place, hit = paint_.spread(co[tris], tuv, size, np.zeros((len(tris), 3, 0), np.float32))
    c, height, rough = paint_skin(place[hit].astype(np.float64), limb)
    pic = np.zeros((size, size, 3), np.float32)
    pic[hit] = c
    tall = np.zeros((size, size), np.float32)
    tall[hit] = height
    nm = paint_.normals(tall, place[:, :, :3], hit) * .5 + .5
    nm[:, :, 2] = .5
    nm[hit, 2] = rough
    base = os.path.join(os.path.dirname(OUT), WHO + "_" + name)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    paint_.save(base + "_c.jpg", paint_.grow(pic, hit))
    paint_.save(base + "_n.jpg", paint_.grow(nm, hit))


def skin(s, keep):
    """The human's own skin, cut finer than the body it comes from, with its pictures."""
    for name, limb, size in (("face", False, 2048), ("limb", True, 2048)):
        faces = [f for f in BODY_FACES if all(keep(v) for v in f) and all((MAIN[v][:4] in ("hand", "fore", "uppe")) == limb for v in f[:1])]
        if not faces:
            continue
        ids = {v: i for i, v in enumerate(dict.fromkeys(v for f in faces for v in f))}
        ob = link(name, [REST[v] for v in ids], [[ids[v] for v in f] for f in faces])
        bpy.ops.object.select_all(action="DESELECT")  # kit.py rounds it off once, that is fine enough
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        me = ob.data
        lay = me.uv_layers.new(name="UVMap")
        if limb:
            bpy.ops.object.mode_set(mode="EDIT")
            bpy.ops.mesh.select_all(action="SELECT")
            bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=.004)
            bpy.ops.object.mode_set(mode="OBJECT")
            lay = me.uv_layers.active
        else:
            low = min(v.co.z for v in me.vertices)
            for p in me.polygons:
                q = [me.vertices[v].co for v in p.vertices]
                if min(math.hypot(k.x, k.y - MID.y) for k in q) < .02 and q[0].z > EYE_Z:
                    for li, k in zip(p.loop_indices, q):  # the crown, where all angles meet, has its own corner
                        lay.data[li].uv = (.977 + .3 * k.x, .5 + .3 * (k.y - MID.y))
                    continue
                a = [math.atan2(k.x, k.y - MID.y) for k in q]
                a = [k + 2 * math.pi if k < max(a) - math.pi else k for k in a]
                for li, k, t in zip(p.loop_indices, q, a):
                    up = k.z - MID.z
                    if up > 0:
                        up = .1 * math.atan2(up, math.hypot(k.x, k.y - MID.y))
                    lay.data[li].uv = (.03 + .90 * (t / (2 * math.pi) + .5), .02 + .96 * (up - (low - MID.z)) / (.158 + MID.z - low))
        bake(ob, name, limb, size)
        at = [s.point(v.co, body_bones(v.co)) for v in me.vertices]
        s.fixed.update(at)
        for p in me.polygons:
            s.face([at[v] for v in p.vertices], (1, 1, 1), name.capitalize(), [tuple(lay.data[li].uv) for li in p.loop_indices])


def eyes(s):
    """Balls that show only between the lids, with the place on the ball as UV, and lashes."""
    for at, r in EYES:
        out = V((at.x * .10, 1, -.06)).normalized()
        side = out.cross(Z).normalized()
        up = side.cross(out)
        rows, spots = [], []
        for i in range(15):
            a = math.radians(1 + 7 * i)
            row = []
            for k in range(28):
                b = 2 * math.pi * k / 28
                u, w = math.sin(a) * math.cos(b), math.sin(a) * math.sin(b)
                dome = 1 + .045 * max(0, 1 - (math.sin(a) / .50) ** 2)  # the clear dome over the iris
                row.append(s.point(at + (out * math.cos(a) * dome + side * u + up * w) * r, "head"))
                spots.append((u, 1 - w) if a < math.pi / 2 else (math.cos(b), 1 - math.sin(b)))
            rows.append(row)
        s.fixed.update(v for row in rows for v in row)
        first = rows[0][0]
        for a, b in zip(rows, rows[1:]):
            for k in range(28):
                f = [a[(k + 1) % 28], b[(k + 1) % 28], b[k], a[k]]
                s.face(f, (1, 1, 1), "Eye", [spots[v - first] for v in f])
        s.face(rows[0], (1, 1, 1), "Eye", [spots[v - first] for v in rows[0]])
        # Lashes grow where the lids end: go up and down from the pupil until the ray meets skin.
        for lid, count, reach in ((1, 95, .0075), (-1, 30, .0030)):
            for _ in range(count):
                x = at.x + r * rng.uniform(-.98, .98)
                best = None
                for q in range(60):
                    z = at.z + lid * r * .012 * q * 1.4 - .001
                    hit = skull.ray_cast(V((x, 1, z)), -Y)
                    d = r * r - (x - at.x) ** 2 - (z - at.z) ** 2
                    ball = at.y + math.sqrt(d) if d > 0 else -1
                    if hit[0] and hit[0].y > ball:
                        best = hit[0]
                        break
                if best is None:
                    continue
                far = (x - at.x) / r
                d = V((far * .5, 1, lid * .25)).normalized()
                k = reach * rng.uniform(.6, 1.1) * (1.1 - .3 * abs(far)) * UNIT
                s.strand([best - d * .001, best + d * k * .5 + Z * lid * k * .05, best + d * k * .85 + Z * lid * k * .45], .00055, "head", shade(BROW, .45), "Hair", V((0, .3, 1)))


BEARD = {"muirne": HAIR, "cathal": (.60, .58, .54), "goban": (.13, .085, .06)}[WHO]
BROW = {"muirne": (.30, .15, .08), "cathal": (.70, .67, .62), "goban": (.09, .06, .05)}[WHO]


# How much of each material is left in the end. Skin keeps all: its pictures must not slide.
KEEP = {"Main": .26, "Trim": .26, "Check": .5, "Leather": .32, "Face": 1, "Limb": 1, "Eye": .5}


class Hairy(Sculptor):
    """Lays the shared hair cards (kit.py, tools/make_hair.py) along any path, not only as straight locks."""

    def _masks(self, me):
        """Once shadows and wear are known, take out every point that the shape can do without."""
        super()._masks(me)
        ob = bpy.context.view_layer.objects.active
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.separate(type="MATERIAL")
        bpy.ops.object.mode_set(mode="OBJECT")
        parts = list(bpy.context.selected_objects)
        for part in parts:
            kind = part.data.materials[part.data.polygons[0].material_index].name.split(".")[0]
            keep = KEEP.get(kind, .45)
            if keep < 1:
                bpy.context.view_layer.objects.active = part
                m = part.modifiers.new("Lighter", "DECIMATE")
                m.ratio = keep
                bpy.ops.object.modifier_apply(modifier="Lighter")
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.join()

    def ribbon(self, points, normals, wide, bones, color, root=.62, strip=None, deep=1.0):
        t, at, last = self.thin, len(self.thin["verts"]), len(points) - 1
        strip = self.rng.randrange(5) if strip is None else strip
        flip = self.rng.choice((-1, 1))
        across = (-1, 0, 1) if wide > .012 else (-1, 1)
        n_ = len(across)
        for k, (p, n) in enumerate(zip(points, normals)):
            # The picture starts thin at the root, so the first bit of it is left out.
            along = points[min(last, k + 1)] - points[max(0, k - 1)]
            side = along.cross(n)
            side = side.normalized() if side.length > 1e-9 else X
            w = bones(p) if callable(bones) else {bones: 1.0}
            b = wide * (1 - .45 * (k / last) ** 1.5)
            for sg in across:  # wide ones are bent like a gutter, around the head
                t["uv"][len(t["verts"])] = (kit.CARD + (strip + .5 + flip * sg * .47) / 8, .86 * (1 - k / last))
                t["verts"].append(p + side * (sg * b * .5) - n * (b * .16 * abs(sg)))
                t["weights"].append(w)
                t["normals"].append((n + side * sg * .28).normalized())
                t["open"].append((root + (1 - root) * min(1, 1.6 * k / last)) * deep)
        for k in range(last):
            for q in range(n_ - 1):
                a = at + n_ * k + q
                t["faces"].append([a, a + 1, a + n_ + 1, a + n_])
                t["colors"].append(color)
                t["mats"].append("Hair")


def hair_tone(p, color):
    """Locks differ in colour, and hair is lighter where the sun gets at it."""
    k = 1 + .22 * noise.noise(V(p) * 45) + rng.uniform(-.10, .10)
    c = shade(color, k)
    return mix(c, (.62, .58, .54), GRAY * max(0, .5 + noise.noise(V(p) * 28 + V((9, 3, 1))) * 1.6) * rng.random())


GRAY = {"muirne": .55, "cathal": .25, "goban": .35}[WHO]


SPANS = 6  # pieces in one card of hair


def combed(s, count, grow, way, length, lift=(.002, .014), wide=.0150, steps=9, wave=.0, drop_=0.0, color=HAIR, tidy=.12, thick=lambda p: 1.0, over=None, full=0.0):
    """Ribbons of hair over the head. `way(root, at, share)` is where a hair wants to go from `at`."""
    pick, area = [], []
    for f in HEAD_FACES:
        c = V(REST[f].mean(0))
        k = max(grow(V(REST[v])) for v in f)
        if k > .04:
            a, b = V(REST[f[1]] - REST[f[0]]), V(REST[f[-1]] - REST[f[0]])
            pick.append(f)
            area.append(a.cross(b).length * thick(c))
    made = 0
    while made < (count // 4 if DRAFT else count):
        f = rng.choices(pick, area)[0]
        w = [rng.random() ** 2 + .01 for _ in f]
        p = sum((V(REST[v]) * k for v, k in zip(f, w)), V((0, 0, 0))) / sum(w)
        k = grow(p)
        if rng.random() > k:
            made += .05
            continue
        made += 1
        edge_ = 1 - k  # thinner and shorter at the hairline
        long_ = length(p) * rng.uniform(.85, 1.25) * (1 - .3 * edge_)
        n = skull.find_nearest(p)[1]
        # Wide dark cards lie inside, thick ones over them, thinner ones on top, and a few loose wisps outside.
        pile = rng.random() ** (1 + full)  # `full` swaps wisps for wide cards, so long hair reads as one mass
        strip, broad, deep = (rng.randrange(3), 1.7, .68) if pile < .20 else (rng.randrange(3), 1.15, .92) if pile < .52 else (3 + rng.randrange(2), 1.0, 1.0) if pile < .86 else (5 + rng.randrange(2), 1.4, 1.0)
        layer = lift[0] + (lift[1] - lift[0]) * (pile + rng.uniform(-.1, .1)) * (1 - .8 * edge_)
        away = V((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))) * tidy
        phase, swing = rng.uniform(0, 6.28), rng.uniform(.5, 1.3) * wave
        pts, ns, at, d = [p - n * .0015], [n], p, None
        step = long_ / steps
        for q in range(steps):
            share = (q + 1) / steps
            want = V(way(p, at, share))
            want = want.normalized() if want.length > 1e-6 else d
            d = (want + away + V((0, 0, -drop_ * share)) if d is None else d * .45 + (want + away * (1 - .5 * share) + V((0, 0, -drop_ * share))) * .55).normalized()
            at = at + d * step
            hit = skull.find_nearest(at)
            out = (at - hit[0]).dot(hit[1])
            rise = layer * min(1, .35 + share * 1.6)
            m_ = hit[1] if hit[3] < .04 else ns[-1]
            if out < rise and hit[3] < .05:
                at = at + hit[1] * (rise - out)
            elif hit[3] < .035 and not drop_:
                at = at - hit[1] * min(out - rise, .7 * step)
            if over and at.z < CHIN_Z + .03:  # it lies on the clothes
                on = over.ray_cast(V((at.x, 1, at.z)), -Y)
                if on[0] and on[0].y + .010 + layer > at.y:
                    at.y, m_ = on[0].y + .010 + layer, on[1]
            sway = d.cross(m_).normalized() * (swing * math.sin(phase + share * 9)) if swing else V((0, 0, 0))
            pts.append(at + sway * share)
            ns.append((ns[-1] * .4 + m_ * .6).normalized())
        for _ in range(2):  # no kinks where it meets the clothes
            pts = [pts[0]] + [(pts[i - 1] + pts[i] * 2 + pts[i + 1]) / 4 for i in range(1, len(pts) - 1)] + [pts[-1]]
        few = sorted({round(q * steps / SPANS) for q in range(SPANS + 1)})  # grown in small steps, kept in larger ones
        pts, ns = [pts[q] for q in few], [ns[q] for q in few]
        s.ribbon(pts, ns, wide * min(1, .45 + long_ * 3.5) * broad * rng.uniform(.8, 1.2) * (1 - .5 * edge_), lambda q_: {"head": 1.0} if q_.z > NECK + .02 else {"head": .6, "chest": .4}, hair_tone(p, color), strip=strip, deep=deep)


def braid(s, path, r, bones, color=HAIR, twist=9.0):
    """Three thick locks wound around each other, made of ribbons, with hairs that have come loose."""
    n = 60
    pts = []
    for i in range(n + 1):
        t = i / n * (len(path) - 1)
        k = min(len(path) - 2, int(t))
        a, b, c, d = V(path[max(0, k - 1)]), V(path[k]), V(path[k + 1]), V(path[min(len(path) - 1, k + 2)])
        t -= k
        pts.append(((b * 2) + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t * t + (b * 3 - a - c * 3 + d) * t ** 3) / 2)
    for j in range(3):
        line, wide, dirs = [], [], []
        for i, p in enumerate(pts):
            d = (pts[min(n, i + 1)] - pts[max(0, i - 1)]).normalized()
            a = d.cross(Y).normalized()
            b = d.cross(a)
            t = i / n * twist * 2 * math.pi / 1.5 + j * 2 * math.pi / 3
            q = r * (1 - .45 * i / n) * (1 + .10 * math.sin(i * .5 + j))
            line.append(p + a * math.sin(t) * q * .75 + b * math.sin(2 * t) * q * .38)
            wide.append(q * .58)
            dirs.append((a, b))
        s.tube(line, [w * .85 for w in wide], bones, color=shade(color, .9), mat="Hairy", seg=8)
        for _ in range(60 if DRAFT else 190):
            i, m_ = rng.randrange(0, n - 8), 8
            t = rng.uniform(0, 2 * math.pi)
            loose = .5 * rng.random() ** 9
            o = [dirs[i + k][0] * math.cos(t) + dirs[i + k][1] * math.sin(t) for k in range(m_ + 1)]
            s.ribbon([line[i + k] + o[k] * wide[i + k] * (.88 + .12 * math.sin(math.pi * k / m_) + loose * math.sin(math.pi * k / m_)) for k in range(m_ + 1)], o, .0125, bones, hair_tone(line[i], color), root=.75)


def brows(s, count, long_, color=None):
    """Hair by hair: upright near the nose, lying outward toward the temple, and never the same twice."""
    for sg in (-1, 1):
        for _ in range(count):
            u = rng.random() ** .85
            x = (.0125 + .040 * u) * UNIT
            lift = .0008 * sg
            z = EYE_Z + UNIT * (.0165 + .0075 * math.sin(math.pi * min(1, .15 + u * .95) * .78) + lift + rng.gauss(0, .0019) * (1 - .55 * u))
            p, n = on_head(sg * x, z)
            d = V((sg * (.35 + 1.1 * u), .1, .75 - 1.15 * u + rng.gauss(0, .18))).normalized()
            d = (d - n * d.dot(n)).normalized()
            q = long_ * rng.uniform(.55, 1.2)
            s.strand([p - n * .0006, p + d * q * .5 + n * .0014, p + d * q + n * .0008 - Z * q * .12], .00075, "head", shade(color or BROW, rng.uniform(.55, 1.25)), "Hair", n)


def beard_np(P):
    x, z = np.abs(P[:, 0]) / UNIT, (P[:, 2] - EYE_Z) / UNIT
    m = (MOUTH_Z - EYE_Z) / UNIT
    rag = .004 * paint_.value(P, .008, 81) + .003 * paint_.value(P, .003, 82)
    cheek = m + .004 + 1.05 * np.maximum(0, x - .034) + rag  # climbs from the mouth's corner to the ear
    k = edge(cheek + .004, cheek - .006, z)
    lip = edge(.034, .027, x + rag) * edge(m + .0065, m + .0095, z) * edge(m + .0225, m + .0175, z + rag)  # moustache
    k = np.maximum(k, lip)
    k *= 1 - edge(.024, .018, x) * edge(m + .0085, m + .0065, z) * edge(m - .0115, m - .0095, z)  # the lips
    return k * edge(.0, .014, P[:, 1] - MID.y) * edge(-.128, -.112, z)


def beard_zone(p):
    return float(beard_np(np.array([tuple(p)]))[0])


long = lambda z: max(0, (HIP - z) / HIP)  # noqa: E731
HERE = os.path.dirname(os.path.abspath(__file__))
BELT = WAIST - .015
BRONZE = (.75, .52, .24)


def tree_of(*obs):
    verts, faces = [], []
    for ob in obs:
        n = len(verts)
        verts += [v.co.copy() for v in ob.data.vertices]
        faces += [[v + n for v in p.vertices] for p in ob.data.polygons]
    return BVHTree.FromPolygons(verts, faces)


def gown(hem, wide, deep, sleeve, cuff, room=.09, belt=BELT, body_room=.03):
    """A dress, robe or tunic: `sleeve` is the arm's (place, width) rows and `cuff` where the arm is cut."""
    rows = [(z, .035 + .02 * long(z), wide * long(z) ** .8, deep * long(z) ** .8) for z in (hem - .04, .2, .4, .6, HIP - .1) if z >= hem - .04]
    rows += [(HIP, .035, 0, 0), (belt, .016, 0, 0), (WAIST + .1, body_room, 0, 0), (SHOULDER - .10, body_room, 0, 0), (SHOULDER - .02, .015, 0, 0)]
    v, f = trunk(rows)
    rx_, ry_, y_ = slice_of(NECK + .05, ("neck", "chest"))
    collar = tube([((0, slice_of(SHOULDER - .06)[2], SHOULDER - .06), slice_of(SHOULDER - .06)[0], slice_of(SHOULDER - .06)[1], X, Y), ((0, y_, NECK + .01), .105, .088, X, Y), ((0, y_ + .004, NECK + .09), .078, .078, X, Y)])

    def hole(p):
        q = along_arm(p)
        return p.z < hem or p.z > NECK + .050 + .35 * (y_ - p.y) * (p.y > y_) or (q[1] > cuff and q[0] < .16 and abs(p.x) > .22)
    ob = cut([(v, f), collar, arm_tube("r", sleeve), arm_tube("l", sleeve)], hole)
    return drop(ob, pin=lambda p: ease(.030, .012, abs(p.z - belt)) if abs(p.x) < .25 else (0), room=room)


def apron(over, top, low, half, wide, color, mat="Leather", deep=.19, belt=BELT):
    """A flat apron on the front: held at the chest and by the belt."""
    verts, faces, nu, nv = [], [], 26, 50
    for j in range(nv + 1):
        v = j / nv
        z = top - (top - low) * v
        h = half + (wide - half) * ease(top - .10, belt + .02, z) if z > belt else wide
        rx, ry, y = slice_of(z)
        k = deep * long(z) ** .8
        for i in range(nu + 1):
            x = (i / nu - .5) * 2 * h
            verts.append(V((x, y + (ry + .050 + k) * math.sqrt(max(.12, 1 - (x / (rx + .06 + k)) ** 2)) + .012, z)))
    for j in range(nv):
        for i in range(nu):
            a = j * (nu + 1) + i
            faces.append([a, a + 1, a + nu + 2, a + nu + 1])
    ob = link("apron", verts, faces)
    resting(over)
    body.modifiers.clear()
    drop(ob, pin=lambda p: 1.0 if p.z > top - .02 or abs(p.z - belt) < .02 else 0, mass=.6, stiff=25, bend=4, frames=45, room=.03)
    wear_cloth(s, ob, mat, lambda p: shade(color, 1 + .25 * noise.noise(p * 11)), front_bones, thick=.007, border=(.012, shade(color, .55)))
    return ob


def ring_of(tree, z, off, n=48):
    rx, ry, y = slice_of(z)
    out = []
    for i in range(n + 1):
        t = 2 * math.pi * i / n
        d = V((math.sin(t), math.cos(t), 0))
        c, far = V((0, y, z)), 1 / math.hypot(d.x / (rx + .075), d.y / (ry + .085))
        hit = tree.ray_cast(c + d * far, -d, .6)
        out.append((hit[0] or c + d * (far - .06)) + d * off)
    for _ in range(3):
        out = [(out[i - 1 if i else -2] + out[i] * 2 + out[(i + 1) if i < n else 1]) / 4 for i in range(n + 1)]
    return out


def belt_of(line, color, h=.017, buckle=BRONZE):
    for dz in (-h, -h / 3, h / 3, h):
        s.tube([p + Z * dz for p in line], .0075, "hips", color=color, mat="Leather", seg=6, caps=False)
    front = line[0]
    if buckle:
        s.tube([front + V((math.sin(2 * math.pi * k / 16) * .030, .012, math.cos(2 * math.pi * k / 16) * .030)) for k in range(17)], .0055, "hips", color=buckle, mat="Metal", seg=6, caps=False)
        s.tube([front + V((-.036, .017, .004)), front + V((.036, .019, 0))], .0035, "hips", color=buckle, mat="Metal", seg=6)


def purse(at, color):
    s.ball(at + V((.030, .010, -.085)), .052, "hips", color, mat="Leather", seg=12, rows=8, squash=(.75, .95, 1.1))
    s.tube([at + V((.030, .010, -.030)) + V((math.sin(a), math.cos(a), 0)) * .020 for a in (k * .5236 for k in range(13))], .005, "hips", color=(.60, .50, .34), mat="Rope", seg=5, caps=False)
    s.spike(at + V((.028, .008, .005)), at + V((.030, .010, -.045)), .016, "hips", color, mat="Leather", seg=6)


def mantle(over, low, wide, deep, mat, color, thick, border=None, up=.050, size=.014, lay=None):
    """A short cape or fur around the neck and over the shoulders."""
    a, b, y = slice_of(NECK + .03, ("neck", "chest"))
    # Over the arms and shoulders, wherever those are now.
    rows = []
    for k in range(9):
        v = k / 8
        rows.append(((0, y - .010 * v, NECK + up + .03 - (low + up + .03) * v), .085 + wide * v ** .55, .088 + deep * v ** .6, X, Y))
    ob = cut([tube(rows)], lambda p: p.z > NECK + up or p.z < NECK - low + .02, size=size, smooth=3)
    resting(over)
    drop(ob, pin=lambda p: ease(NECK + up - .035, NECK + up - .015, p.z), mass=.5, stiff=20, bend=3, frames=45, gap=.010)
    wear_cloth(s, ob, mat, color, lambda p: {"chest": 1.0}, thick=thick, border=border, lay=lay)
    return ob


with open(os.path.join(HERE, "vow_marks.json")) as f_:
    VOWS = {q["vow"]: q["lines"] for q in json.load(f_)["marks"]}


def sprig(at, out, bones, up=Z, size=1.0):
    """A twig of hawthorn with leaves and red berries, the token of the town."""
    out = V(out).normalized()
    side = V(up).cross(out).normalized()
    up = out.cross(side)
    put = lambda x, y, z: at + (side * x + up * y + out * z) * size  # noqa: E731
    s.tube([put(0, -.050, .004), put(.004, 0, .012), put(-.004, .055, .014)], [.0026 * size, .0022 * size, .0010 * size], bones, color=(.16, .10, .07), mat="Wood", seg=5)
    for x, y, lean in ((.004, .008, 1), (-.002, .026, -1), (-.004, .050, .3), (.002, -.012, -1)):
        tip = V((lean * .036, .026, .010))
        mid, wide = tip * .55, V((-tip.y, tip.x, 0)).normalized() * .013
        spots = [s.point(put(x + q.x, y + q.y, .013 + q.z), bones) for q in (V((0, 0, 0)), mid + wide, tip, mid - wide, mid + V((0, 0, -.003)))]
        for a, b in ((0, 1), (1, 2), (2, 3), (3, 0)):
            for f in ([spots[a], spots[b], spots[4]], [spots[b], spots[a], spots[4]]):
                s.face(f, shade((.27, .36, .15), rng.uniform(.7, 1.2)), "Trim")
    for x, y in ((.012, -.004), (-.010, .004), (.002, -.018), (.014, .014), (-.012, -.014)):
        s.ball(put(x, y, .020), .0068 * size, bones, (.80, .055, .05), mat="Bone", seg=8, rows=6)


def shoes(color, top=.24, puff=.014, mat="Leather"):
    """Soft boots: the foot and shin a little thicker, with the toes as one."""
    points = REST.copy()  # smooth the toes away
    feet = [f for f in BODY_FACES if all(MAIN[v][:4] == "foot" for v in f)]
    near = {}
    for f in feet:
        for i, v in enumerate(f):
            near.setdefault(v, set()).update((f[i - 1], f[(i + 1) % len(f)]))
    for _ in range(45):
        old = points.copy()
        for v, q in near.items():
            if old[v][1] > SPOT["foot_r"].y + .03:
                points[v] = old[v] * .4 + old[list(q)].mean(0) * .6
    for v in near:
        if points[v][1] > SPOT["foot_r"].y + .03:
            points[v][2] = max(points[v][2], .012)
    for n in "rl":  # the toes go inside a boot of one round shape
        mine = [v for v in near if (REST[v][0] > 0) == (SPOT["foot_" + n].x > 0)]
        y0, tip = SPOT["ball_" + n].y - .035, max(REST[v][1] for v in mine) + .022

        def across(y):
            row = np.array([REST[v] for v in mine if abs(REST[v][1] - y) < .014])
            return (row[:, 0].max() + row[:, 0].min()) / 2, np.ptp(row[:, 0]) / 2, row[:, 2].max()
        (c0, w0, h0), (c1, _, _) = across(y0), across(y0 + .04)
        rings = []
        for i in range(12):
            u = i / 11
            y = y0 - .012 + (tip - y0 + .012) * math.sin(u * math.pi / 2)
            end = math.sqrt(max(.0006, 1 - ((y - y0 + .012) / (tip - y0 + .012)) ** 3.2))
            tall = (h0 + puff * 1.5) * (1 - .22 * u) * (.30 + .70 * end)
            rings.append({"at": V((c0 + (c1 - c0) * (y - y0) / .04 * .8, y, tall / 2)), "rx": (w0 + puff * 1.15) * end, "ry": tall / 2, "side": X, "front": Z, "bones": "foot_" + n})
        s.loft(rings, seg=16, color=color, mat=mat, power=2.4)
        for v in mine:
            k = .75 * ease(y0 - .005, y0 + .03, points[v][1])
            points[v] = points[v] * (1 - k) + np.array((c0, y0 + .01, h0 * .4)) * k
    me = link("feet", points, BODY_FACES).data
    normal = [v.normal.copy() for v in me.vertices]
    ids = {}
    for f in BODY_FACES:
        if not all(MAIN[v][:4] in ("foot", "shin") and REST[v][2] < top for v in f):
            continue
        for v in f:
            if v not in ids:
                ids[v] = s.point(V(points[v]) + normal[v] * (puff + .008 * (points[v][2] < .1)), PULL[v])
        s.face([ids[v] for v in f], shade(color, .6 if REST[f][:, 2].max() < .02 else 1), mat)


s = Hairy(3)
if os.environ.get("MOVES"):  # only the way they stand and move: seconds instead of minutes
    npc_moves.build(WHO, human, SPOT, TIP, CROWN, EYE_Z, os.path.join(os.path.dirname(OUT), "moves", WHO + ".glb"))
    sys.exit()
body = collider()
with open(os.path.join(HERE, "npc_" + WHO + ".py")) as own:
    text = own.read()
    if os.environ.get("FACE"):  # a quick build of head, hair and hands alone
        text = text[text.index("skin(s,"):]
    exec(compile(text, own.name, "exec"))

# ------------------------------------------------------------------ skeleton, model and movement
for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob)
arm = skeleton("Person", npc_moves.bones(human, SPOT, CROWN))
used = dict.fromkeys(s.mats + s.thin["mats"])
s.build(WHO.capitalize(), arm, {m: material(m) for m in used})
print(WHO, "triangles", sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons))
os.makedirs(os.path.dirname(OUT), exist_ok=True)
export(OUT)
