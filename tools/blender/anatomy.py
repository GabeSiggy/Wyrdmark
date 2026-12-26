"""Real human bodies for the classes, made with MPFB2 (the MakeHuman add-on for Blender).

The add-on is only a tool: it is not part of this repo. Its body shapes, and everything it makes, are
CC0 (free for any use). This script saves one body per class in tools/blender/bodies/, so the models
can be built without the add-on.

    git clone --depth 1 https://github.com/makehumancommunity/mpfb2
    python tools/blender/anatomy.py mpfb2/src/mpfb
"""
import importlib
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
FOLDER = os.path.join(HERE, "bodies")

# The big sliders (0 to 1) and the small ones (folder/name: how much) of each body.
BODIES = {
    # A heavy fighter in his prime: broad back, thick neck, strong legs.
    "barrow_knight": ({"gender": 1, "age": .58, "muscle": 1.0, "weight": .62, "height": .72, "proportions": 1.0},
        {"torso/torso-vshape-incr": .45, "torso/torso-muscle-pectoral-incr": .4, "neck/neck-scale-horiz-incr": .25}),
    # A tall runner: long limbs, dry muscle, narrow waist.
    "ogham_seer": ({"gender": 1, "age": .5, "muscle": .92, "weight": .36, "height": .78, "proportions": .95},
        {"torso/torso-vshape-incr": .35, "legs/l-lowerleg-scale-vert-incr": .0}),
    # Old skin over bone.
    "stormcaller": ({"gender": 1, "age": .93, "muscle": .42, "weight": .12, "height": .72, "proportions": .55},
        {"nose/nose-hump-incr": .9, "nose/nose-scale-vert-incr": .5, "nose/nose-point-down": .5, "nose/nose-volume-incr": .15, "cheek/l-cheek-bones-incr": .8,
         "cheek/r-cheek-bones-incr": .8, "cheek/l-cheek-inner-decr": .8, "cheek/r-cheek-inner-decr": .8, "cheek/l-cheek-volume-decr": .7, "cheek/r-cheek-volume-decr": .7,
         "chin/chin-prominent-incr": .4, "chin/chin-height-incr": .3, "head/head-fat-decr": .6, "head/head-age-incr": .9, "ears/l-ear-shape-pointed": 1.0, "ears/r-ear-shape-pointed": 1.0, "eyebrows/eyebrows-trans-forward": .5, "forehead/forehead-trans-backward": .2,
         "ears/l-ear-scale-vert-incr": .7, "ears/r-ear-scale-vert-incr": .7, "eyes/l-eye-bag-incr": .8, "eyes/r-eye-bag-incr": .8, "eyes/l-eye-height2-incr": .8, "eyes/r-eye-height2-incr": .8,
         "hands/l-hand-fingers-length-incr": .5, "hands/r-hand-fingers-length-incr": .5}),
    # A house guard who drowned in his mail: big, heavy, hollow in the face.
    "drowned_huscarl": ({"gender": 1, "age": .72, "muscle": .86, "weight": .58, "height": .74, "proportions": .8},
        {"torso/torso-vshape-incr": .25, "cheek/l-cheek-volume-decr": .9, "cheek/r-cheek-volume-decr": .9, "head/head-fat-decr": .8, "eyes/l-eye-bag-incr": .9, "eyes/r-eye-bag-incr": .9, "cheek/l-cheek-bones-incr": .6, "cheek/r-cheek-bones-incr": .6}),
    # A lean sea raider, all rope and sinew.
    "ebbwalker": ({"gender": 1, "age": .55, "muscle": .95, "weight": .30, "height": .66, "proportions": .8},
        {"torso/torso-vshape-incr": .3, "head/head-fat-decr": .7, "cheek/l-cheek-bones-incr": .6, "cheek/r-cheek-bones-incr": .6}),
    # A tall fairy: long limbs, sharp bones.
    "fae_woman": ({"gender": 0, "age": .5, "muscle": .45, "weight": .25, "height": .8, "proportions": .95},
        {"cheek/l-cheek-bones-incr": .9, "cheek/r-cheek-bones-incr": .9, "ears/l-ear-shape-pointed": 1.0, "ears/r-ear-shape-pointed": 1.0, "ears/l-ear-scale-vert-incr": .6, "ears/r-ear-scale-vert-incr": .6, "head/head-fat-decr": .4}),
    # The same two after weeks under water: puffed face and hands, a swollen belly, no neck left.
    "drowned_guard": ({"gender": 1, "age": .72, "muscle": .62, "weight": .93, "height": .74, "proportions": .7},
        {"stomach/stomach-pregnant-incr": .85, "stomach/stomach-tone-decr": .6, "head/head-fat-incr": .8, "cheek/l-cheek-volume-incr": 1.0, "cheek/r-cheek-volume-incr": .45, "eyes/l-eye-bag-incr": 1.0, "eyes/r-eye-bag-incr": .5,
         "neck/neck-double-incr": .9, "neck/neck-scale-horiz-incr": .4, "hands/l-hand-fingers-diameter-incr": .9, "hands/r-hand-fingers-diameter-incr": .9}),
    "drowned_raider": ({"gender": 1, "age": .55, "muscle": .60, "weight": .86, "height": .66, "proportions": .75},
        {"stomach/stomach-pregnant-incr": 1.0, "stomach/stomach-tone-decr": .8, "head/head-fat-incr": .55, "cheek/l-cheek-volume-incr": .35, "cheek/r-cheek-volume-incr": 1.0, "eyes/l-eye-bag-incr": .4, "eyes/r-eye-bag-incr": 1.0,
         "neck/neck-double-incr": .5, "hands/l-hand-fingers-diameter-incr": .7, "hands/r-hand-fingers-diameter-incr": .7}),
    # A king who has starved in the dark for three hundred years.
    "barrow_wight": ({"gender": 1, "age": .88, "muscle": .34, "weight": .0, "height": .86, "proportions": .5},
        {"cheek/l-cheek-inner-decr": 1.0, "cheek/r-cheek-inner-decr": 1.0, "cheek/l-cheek-volume-decr": 1.0, "cheek/r-cheek-volume-decr": 1.0, "cheek/l-cheek-bones-incr": 1.0, "cheek/r-cheek-bones-incr": 1.0,
         "head/head-fat-decr": 1.0, "chin/chin-prominent-incr": .6, "hands/l-hand-fingers-length-incr": 1.0, "hands/r-hand-fingers-length-incr": 1.0, "hands/l-hand-fingers-diameter-decr": .7, "hands/r-hand-fingers-diameter-decr": .7, "stomach/stomach-pregnant-decr": .8}),
    # A trader of Runewick, in her forties.
    "trader": ({"gender": 0, "age": .62, "muscle": .5, "weight": .55, "height": .55, "proportions": .8}, {"cheek/l-cheek-bones-incr": .3, "cheek/r-cheek-bones-incr": .3}),
}
# Water bloats a body in places, more on one side than on the other. Each line: where the swelling is (right, front
# and up, as parts of the height), how wide, and how far it pushes out in metres.
SWELL = {
    "drowned_guard": [((.014, .075, .638), .125, .150), ((-.055, .040, .600), .08, .035), ((.026, .040, .905), .035, .010), ((-.020, .040, .880), .035, .008)],
    "drowned_raider": [((-.010, .070, .634), .120, .140), ((.055, .040, .600), .08, .035), ((-.028, .040, .905), .035, .011)],
}
# The add-on's bones, and ours. Its left is our left, but it looks the other way.
FINGERS = ("index", "middle", "ring", "pinky", "thumb")
OURS = {"pelvis": "hips", "spine_01": "spine", "spine_02": "spine", "spine_03": "chest", "neck_01": "neck", "head": "head", "clavicle": "chest", "upperarm": "upper_",
    "lowerarm": "fore_", "hand": "hand_", "thigh": "thigh_", "calf": "shin_", "foot": "foot_", "ball": "foot_"}


def make(add_on):
    """Make every body with the add-on found in the folder `add_on`."""
    import bpy
    import addon_utils
    import numpy as np
    bpy.ops.wm.read_factory_settings(use_empty=True)
    home = os.path.join(bpy.utils.user_resource("EXTENSIONS"), "user_default")
    if not os.path.exists(os.path.join(home, "mpfb")):
        shutil.copytree(add_on, os.path.join(home, "mpfb"))
    name = "bl_ext.user_default.mpfb"
    addon_utils.enable(name, default_set=True)
    human = importlib.import_module(name + ".services.humanservice").HumanService
    target = importlib.import_module(name + ".services.targetservice").TargetService
    sliders = importlib.import_module(name + ".entities.objectproperties").HumanObjectProperties
    data = os.path.join(home, "mpfb", "data", "targets")
    os.makedirs(FOLDER, exist_ok=True)
    for body, (big, small) in BODIES.items():
        ob = human.create_human()
        for key, value in ({"african": 0, "asian": 0, "caucasian": 1} | big).items():
            sliders.set_value(key, float(value), entity_reference=ob)
        target.reapply_macro_details(ob)
        for path, value in small.items():
            where = os.path.join(data, path + ".target.gz")
            if not os.path.exists(where):
                near = [f for f in os.listdir(os.path.dirname(where)) if os.path.basename(path).split("-")[0] in f]
                raise SystemExit(f"no slider {path}; there are {near}")
            if value:
                target.load_target(ob, where, weight=value)
        rig = human.add_builtin_rig(ob, "game_engine")
        shape = ob
        keys = shape.data.shape_keys
        co = np.array([v.co for v in shape.data.vertices])
        if keys:
            base = np.array([v.co for v in keys.key_blocks[0].data])
            co = base.copy()
            for k in keys.key_blocks[1:]:
                co += (np.array([v.co for v in k.data]) - base) * k.value
        groups = {g.index: g.name for g in ob.vertex_groups}
        only = {i for i, v in enumerate(ob.data.vertices) if any(groups[g.group] == "body" for g in v.groups)}
        eyes = {i for i, v in enumerate(ob.data.vertices) if any(groups[g.group] in ("helper-l-eye", "helper-r-eye") for g in v.groups)}
        bones = [b.name for b in rig.data.bones]
        keep = sorted(only | eyes)
        at = {v: i for i, v in enumerate(keep)}
        weights = np.zeros((len(keep), len(bones)), dtype=np.float32)
        for v in keep:
            for g in ob.data.vertices[v].groups:
                if groups[g.group] in bones:
                    weights[at[v], bones.index(groups[g.group])] = g.weight
        for v in eyes:
            weights[at[v]] = 0
            weights[at[v], bones.index("head")] = 1
        weights /= np.maximum(weights.sum(1, keepdims=True), 1e-6)
        faces = [[at[v] for v in p.vertices] for p in ob.data.polygons if all(v in at for v in p.vertices)]
        turned = np.array((-1, -1, 1.0))  # it looks towards -Y, we look towards +Y
        joints = np.array([[b.head_local, b.tail_local] for b in rig.data.bones]) * turned
        marks = {}
        for v in ob.data.vertices:
            for g in v.groups:
                if groups[g.group].startswith("joint-"):
                    marks.setdefault(groups[g.group][6:], []).append(co[v.index])
        spots = sorted(marks)
        where = np.array([np.mean(marks[n], 0) for n in spots]) * turned
        co = co[keep] * turned
        np.savez_compressed(os.path.join(FOLDER, body + ".npz"), points=co.astype(np.float32), faces=np.array([f + f[-1:] * (4 - len(f)) for f in faces], dtype=np.int32),
            weights=weights, bones=bones, joints=joints.astype(np.float32), eyes=np.array([v in eyes for v in keep]), spots=spots, where=where.astype(np.float32))
        print(body, len(keep), "points", len(faces), "faces", "tall", round(float(co[:, 2].max() - co[:, 2].min()), 3))


class Body:
    """One saved body, `tall` metres high, standing on the floor and looking along +Y."""

    def __init__(self, name, tall):
        import numpy as np
        d = np.load(os.path.join(FOLDER, name + ".npz"))
        points = d["points"].astype(float)
        low = points[:, 2].min()
        self.scale = tall / (points[:, 2].max() - low)
        fit = lambda p: (p - (0, 0, low)) * self.scale  # noqa: E731
        self.points, self.faces, self.weights, self.eyes = fit(points), d["faces"], d["weights"].astype(float), d["eyes"]
        for (x, y, z), wide, out in SWELL.get(name, []):
            away = self.points - np.array((x, y, z)) * tall
            push = out * np.exp(-(np.linalg.norm(away, axis=1) / wide) ** 2)
            to = self.points - np.array((x * .4, -.05, z)) * (tall, 1, tall)
            self.points = self.points + to / np.maximum(np.linalg.norm(to, axis=1, keepdims=True), 1e-6) * (push * ~self.eyes)[:, None]
        self.bones = [str(b) for b in d["bones"]]
        self.joint = {b: fit(j[0].astype(float)) for b, j in zip(self.bones, d["joints"])}
        self.tip = {b: fit(j[1].astype(float)) for b, j in zip(self.bones, d["joints"])}
        self.spot = {str(n): fit(p.astype(float)) for n, p in zip(d["spots"], d["where"])}
        self.crown = float(self.points[:, 2].max())


if __name__ == "__main__":
    make(sys.argv[1])
