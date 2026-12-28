"""The Knight's spine for the scale above the action bar (specs/balance-knight BK5).

Sculpts one backbone from distance fields and renders it three times from the side: bare, soaked in
blood, and with rotting flesh on it. The game mixes the three pictures, one vertebra at a time.

Run:  <python with bpy, numpy, scikit-image> tools/blender/spine_meter.py [out folder] [width] [samples]
"""
import math
import os
import sys

import bpy
import numpy as np
from skimage.measure import marching_cubes

OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/ui/spine"
WIDTH = int(sys.argv[2]) if len(sys.argv) > 2 else 1536
SAMPLES = int(sys.argv[3]) if len(sys.argv) > 3 else 96
SIDE = 10            # vertebrae on each side of the middle one
VIEW = (21.6, 5.4)   # what the camera sees, about in vertebra lengths (4 to 1)
RES = 0.028
rng = np.random.default_rng(11)

xs = np.arange(-10.8, 10.8, RES, dtype=np.float32)
ys = np.arange(-1.25, 0.75, RES, dtype=np.float32)
zs = np.arange(-2.75, 2.75, RES, dtype=np.float32)


# ------------------------------------------------------------------ distance fields

def value_noise(shape, cell, seed):
    """Smooth noise from 0 to 1 on the grid. `cell` is its size along x, y and z."""
    r = np.random.default_rng(seed)
    out = None
    dims = [int(n * RES / c) + 3 for n, c in zip(shape, cell)]
    out = r.random(dims, dtype=np.float32)
    for axis, (n, c) in enumerate(zip(shape, cell)):
        t = np.arange(n, dtype=np.float32) * RES / c
        i = t.astype(int)
        f = t - i
        f = f * f * (3 - 2 * f)
        f = f.reshape([-1 if a == axis else 1 for a in range(3)])
        out = np.take(out, i, axis) * (1 - f) + np.take(out, i + 1, axis) * f
    return out


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def capsule(p, a, b, ra, rb, flat=1.0):
    """A tapering rod. `flat` above 1 makes it thinner in depth."""
    x, y, z = p
    d = np.subtract(b, a, dtype=np.float32)
    t = np.clip(((x - a[0]) * d[0] + (y - a[1]) * d[1] + (z - a[2]) * d[2]) / float(d @ d), 0, 1)
    q = np.sqrt((x - a[0] - d[0] * t) ** 2 + ((y - a[1] - d[1] * t) * flat) ** 2 + (z - a[2] - d[2] * t) ** 2)
    return q - (ra + (rb - ra) * t)


def drum(p, z0, r_end, r_mid, half):
    x, y, z = p
    r = r_mid + (r_end - r_mid) * np.clip(np.abs(x) / half, 0, 1) ** 2.2
    side = np.sqrt((y * 0.95) ** 2 + (z - z0) ** 2) - r
    cap = np.abs(x) - half
    return np.minimum(np.maximum(side, cap), 0) + np.hypot(np.maximum(side, 0), np.maximum(cap, 0)) - 0.05


def blade(p, corners, thick):
    """A flat plate with these corners (x, z), counter-clockwise, thicker along its rim."""
    x, y, z = p
    d = np.full(np.broadcast(x, z).shape, -9.0, np.float32)
    for (ax, az), (bx, bz) in zip(corners, corners[1:] + corners[:1]):
        n = math.hypot(bx - ax, bz - az)
        d = np.maximum(d, ((x - ax) * (bz - az) - (z - az) * (bx - ax)) / n)
    w = np.abs(y) - (thick + 0.06 * np.clip(1 + d / 0.13, 0, 1))
    return np.minimum(np.maximum(d, w), 0) + np.hypot(np.maximum(d, 0), np.maximum(w, 0)) - 0.035


def place(i):
    """Where vertebra i sits: x, height, tilt, size."""
    n = abs(i)
    along = 1.1 * n - 0.0135 * n * n
    return math.copysign(along, i), -0.2 - 0.0095 * n * n + (0.05 * math.sin(i * 1.9)), math.radians(1.7 * i + 3 * math.sin(i * 2.3)), (1.16 if i == 0 else 1.0 - 0.027 * n)


def vertebra(p, i):
    m = -1.0 if i < 0 else 1.0
    x, y, z = p
    p = (x * m, y, z)       # processes lean away from the middle
    j = lambda s: float(rng.uniform(-s, s))
    d = drum(p, -0.28, 0.5 + j(0.02), 0.385 + j(0.02), 0.37)
    for s in (-1, 1):
        d = smin(d, capsule(p, (0, 0.24 * s, 0.0), (-0.03, 0.26 * s, 0.5), 0.15, 0.13), 0.12)
        d = smin(d, capsule(p, (-0.46, 0.27 * s, 0.62), (0.44, 0.29 * s, 0.44), 0.10, 0.12), 0.09)
    d = smin(d, capsule(p, (0.0, -0.3, 0.42), (0.13 + j(0.04), -0.86, 0.5 + j(0.05)), 0.13, 0.15), 0.1)
    if i == 0:
        # The middle one is broad and snapped off, with one long splinter.
        d = smin(d, blade(p, [(-0.36, 0.4), (0.36, 0.4), (0.22, 1.42), (-0.2, 1.24)], 0.07), 0.12)
        d = smin(d, blade(p, [(-0.06, 1.1), (0.23, 1.1), (0.19, 1.6), (0.08, 1.98)], 0.03), 0.05)
    else:
        lean, top = 0.95 + j(0.13), 1.5 + j(0.13)
        d = smin(d, blade(p, [(-0.3, 0.42), (0.34, 0.42), (lean + 0.13, top - 0.2 + j(0.06)), (lean + 0.05, top), (lean - 0.14, top - 0.03 + j(0.06))], 0.05), 0.12)
        d = smin(d, capsule(p, (lean - 0.12, 0, top - 0.06), (lean + 0.12, 0, top - 0.17), 0.1, 0.12), 0.09)
    # A stump of a snapped rib, bending down towards the viewer.
    if i != 0:
        long = 1.0 + j(0.35) - 0.03 * abs(i)
        a, b = (-0.12, -0.46, 0.02), (0.06, -0.86, -0.32)
        c = (0.24 + j(0.1), -0.9, -0.42 - 0.75 * long)
        rib = smin(capsule(p, a, b, 0.13, 0.1), capsule(p, b, c, 0.1, 0.085), 0.05)
        cut = (z - c[2]) * 0.8 + (p[0] - c[0]) * (0.9 + j(0.5)) - 0.03
        d = smin(d, np.maximum(rib, -cut), 0.05)
    return d


grid_shape = (len(xs), len(ys), len(zs))
bone = np.full(grid_shape, 9.0, np.float32)
web = np.full(grid_shape, 9.0, np.float32)
disc = np.full(grid_shape, 9.0, np.float32)
Y, Z = np.meshgrid(ys, zs, indexing="ij")
for i in range(-SIDE, SIDE + 1):
    cx, cz, turn, size = place(i)
    lo, hi = np.searchsorted(xs, [cx - 1.45, cx + 1.45])
    X = xs[lo:hi, None, None] - cx
    c, s = math.cos(turn), math.sin(turn)
    p = ((X * c - (Z[None] - cz) * s) / size, np.broadcast_to(Y[None], (hi - lo,) + Y.shape) / size, (X * s + (Z[None] - cz) * c) / size)
    d = vertebra(p, i) * size
    bone[lo:hi] = np.minimum(bone[lo:hi], d)
    web[lo:hi] = smin(web[lo:hi], d, 0.42)
    if i < SIDE:
        q = (p[0] - 0.53, p[1], p[2])
        disc[lo:hi] = np.minimum(disc[lo:hi], drum(q, -0.28, 0.37, 0.42, 0.1) * size)

fine = value_noise(grid_shape, (0.12, 0.12, 0.12), 1)
mid = value_noise(grid_shape, (0.35, 0.35, 0.35), 2)
big = value_noise(grid_shape, (0.9, 0.9, 0.9), 3)
bone += (fine - 0.5) * 0.04 + (mid - 0.5) * 0.1
disc += (fine - 0.5) * 0.08

# Rotting flesh: a thin, holed skin that spans the gaps, with strings hanging from it.
flesh = smin(web, disc, 0.2) - 0.035 - 0.12 * mid * big * 2.0
holes = value_noise(grid_shape, (0.55, 0.8, 0.42), 5) * 0.6 + mid * 0.25 + fine * 0.15
flesh = np.maximum(flesh, (0.50 - holes) * 0.75)
strings = np.full(grid_shape, 9.0, np.float32)
for n in range(46):
    x = float(rng.uniform(-9.8, 9.8))
    z = float(rng.uniform(-0.75, -0.3)) - 0.0105 * x * x
    drop = float(rng.uniform(0.35, 1.25))
    lo, hi = np.searchsorted(xs, [x - 0.5, x + 0.5])
    P = (np.broadcast_to(xs[lo:hi, None, None], (hi - lo,) + Y.shape), Y[None], Z[None])
    y = float(rng.uniform(-0.75, -0.35))
    end = (x + float(rng.uniform(-0.18, 0.18)), y, z - drop)
    strings[lo:hi] = np.minimum(strings[lo:hi], capsule(P, (x, y, z), end, float(rng.uniform(0.07, 0.15)), 0.018, 1.8))
strings += (mid - 0.5) * 0.12 + (fine - 0.5) * 0.05
flesh = smin(flesh, strings, 0.1)

# Blood that has run down and hangs from the undersides.
runs = np.full(grid_shape, 9.0, np.float32)
for n in range(64):
    x = float(rng.uniform(-9.8, 9.8))
    z = -0.8 - 0.0095 * x * x
    drop = float(rng.uniform(0.3, 1.1))
    lo, hi = np.searchsorted(xs, [x - 0.4, x + 0.4])
    P = (np.broadcast_to(xs[lo:hi, None, None], (hi - lo,) + Y.shape), Y[None], Z[None])
    y = float(rng.uniform(-0.3, -0.05))
    r = float(rng.uniform(0.022, 0.04))
    d = capsule(P, (x, y, z), (x, y, z - drop), r * 1.5, r)
    d = smin(d, capsule(P, (x, y, z - drop), (x, y, z - drop - 0.07), r * 1.9, r * 2.2), 0.06)
    runs[lo:hi] = np.minimum(runs[lo:hi], d)
clots = np.maximum(bone - 0.045 - 0.05 * mid, (0.60 - (value_noise(grid_shape, (0.4, 0.5, 0.7), 8) * 0.7 + mid * 0.3)) * 0.8)
runs = smin(np.maximum(runs, -(bone - 0.0)), clots, 0.05)


# ------------------------------------------------------------------ Blender

def mesh(name, field, material):
    v, f, _, _ = marching_cubes(field, 0.0)
    v = v * RES + np.array([xs[0], ys[0], zs[0]])
    me = bpy.data.meshes.new(name)
    me.vertices.add(len(v))
    me.vertices.foreach_set("co", v.astype(np.float32).ravel())
    me.loops.add(f.size)
    me.loops.foreach_set("vertex_index", f[:, ::-1].astype(np.int32).ravel())
    me.polygons.add(len(f))
    me.polygons.foreach_set("loop_start", np.arange(0, f.size, 3, dtype=np.int32))
    me.update(calc_edges=True)
    me.shade_smooth()
    me.materials.append(material)
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    print(name, len(f), "triangles", flush=True)
    return ob


class Mat:
    """A few helpers so the node set-ups below stay short."""

    def __init__(self, name):
        self.m = bpy.data.materials.new(name)
        self.m.use_nodes = True
        self.t = self.m.node_tree
        self.bsdf = self.t.nodes["Principled BSDF"]
        self.co = self.t.nodes.new("ShaderNodeTexCoord").outputs["Object"]

    def node(self, kind, **inputs):
        n = self.t.nodes.new(kind)
        for k, v in inputs.items():
            self.put(n.inputs[k.replace("_", " ")], v)
        return n

    def put(self, socket, v):
        if isinstance(v, bpy.types.NodeSocket):
            self.t.links.new(v, socket)
        else:
            socket.default_value = v

    def noise(self, scale, detail=6.0, stretch=None, rough=0.6):
        co = self.co
        if stretch:
            n = self.node("ShaderNodeMapping", Vector=co)
            n.inputs["Scale"].default_value = stretch
            co = n.outputs[0]
        return self.node("ShaderNodeTexNoise", Vector=co, Scale=scale, Detail=detail, Roughness=rough).outputs["Fac"]

    def ramp(self, fac, *stops):
        n = self.node("ShaderNodeValToRGB", Fac=fac)
        r = n.color_ramp
        while len(r.elements) < len(stops):
            r.elements.new(0.5)
        for e, (at, c) in zip(r.elements, stops):
            e.position = at
            e.color = c if len(c) == 4 else (*c, 1)
        return n.outputs[0]

    def mix(self, fac, a, b, mode="MIX"):
        n = self.t.nodes.new("ShaderNodeMix")
        n.data_type = "RGBA"
        n.blend_type = mode
        self.put(n.inputs[0], fac)
        self.put(n.inputs[6], a if isinstance(a, bpy.types.NodeSocket) else (*a, 1))
        self.put(n.inputs[7], b if isinstance(b, bpy.types.NodeSocket) else (*b, 1))
        return n.outputs[2]

    def cavity(self, lo=0.43, hi=0.53):
        g = self.t.nodes.new("ShaderNodeNewGeometry").outputs["Pointiness"]
        return self.ramp(g, (lo, (0, 0, 0)), (hi, (1, 1, 1)))

    def ao(self, distance):
        n = self.node("ShaderNodeAmbientOcclusion", Distance=distance)
        n.samples = 8
        return self.ramp(n.outputs["AO"], (0.25, (0, 0, 0)), (0.85, (1, 1, 1)))

    def bump(self, height, strength, distance=0.05):
        self.put(self.bsdf.inputs["Normal"], self.node("ShaderNodeBump", Height=height, Strength=strength, Distance=distance).outputs[0])

    def set(self, **kw):
        for k, v in kw.items():
            self.put(self.bsdf.inputs[k.replace("_", " ")], v)


def bone_colour(m):
    c = m.ramp(m.noise(2.2), (0.3, (0.40, 0.30, 0.18)), (0.48, (0.68, 0.57, 0.40)), (0.7, (0.86, 0.79, 0.63)))
    c = m.mix(m.ramp(m.noise(9, 8), (0.34, (1, 1, 1)), (0.47, (0, 0, 0))), c, (0.27, 0.16, 0.08))
    c = m.mix(m.cavity(), (0.075, 0.045, 0.025), c)
    return m.mix(m.ao(0.55), (0.03, 0.018, 0.012), c)


def bone_material():
    m = Mat("bone")
    m.set(Base_Color=bone_colour(m), Roughness=0.55, Subsurface_Weight=0.12, Subsurface_Scale=0.06)
    m.bump(m.noise(26, 8, (0.5, 1, 1)), 0.55, 0.03)
    return m.m


def bloody_bone_material():
    m = Mat("bloody bone")
    wet = m.ramp(m.noise(1.5, 9, (1.3, 1, 0.42), 0.68), (0.40, (0, 0, 0)), (0.47, (1, 1, 1)))
    blood = m.ramp(m.noise(3.2, 5), (0.32, (0.045, 0.001, 0.002)), (0.62, (0.27, 0.006, 0.008)), (0.8, (0.40, 0.012, 0.012)))
    blood = m.mix(m.cavity(0.42, 0.5), (0.02, 0.0, 0.001), blood)
    stained = m.mix(0.62, bone_colour(m), (0.26, 0.035, 0.02))
    m.set(Base_Color=m.mix(wet, stained, blood), Roughness=m.ramp(wet, (0, (0.5, 0.5, 0.5)), (1, (0.13, 0.13, 0.13))), Coat_Weight=wet, Coat_Roughness=0.06)
    m.bump(m.noise(14, 6), 0.4, 0.03)
    return m.m


def blood_material():
    m = Mat("blood")
    m.set(Base_Color=m.ramp(m.noise(4), (0.35, (0.05, 0.001, 0.002)), (0.7, (0.24, 0.004, 0.006))), Roughness=0.12, Coat_Weight=1.0, Coat_Roughness=0.04, Subsurface_Weight=0.2, Subsurface_Scale=0.04)
    m.bump(m.noise(9, 4), 0.25, 0.03)
    return m.m


def disc_material(colour):
    m = Mat("disc")
    m.set(Base_Color=m.mix(m.ao(0.4), (0.012, 0.007, 0.005), m.mix(m.noise(8), colour, tuple(v * 0.35 for v in colour))), Roughness=0.6)
    m.bump(m.noise(22, 6, (2.5, 1, 1)), 0.6, 0.04)
    return m.m


def flesh_material():
    m = Mat("flesh")
    c = m.ramp(m.noise(1.25, 7, None, 0.7), (0.30, (0.07, 0.03, 0.045)), (0.42, (0.27, 0.08, 0.10)), (0.51, (0.30, 0.27, 0.13)), (0.61, (0.42, 0.47, 0.24)), (0.75, (0.66, 0.58, 0.34)))
    c = m.mix(m.ramp(m.noise(7, 8), (0.50, (0, 0, 0)), (0.64, (1, 1, 1))), c, (0.05, 0.028, 0.02))
    c = m.mix(m.ramp(m.noise(4.3, 4), (0.61, (0, 0, 0)), (0.68, (1, 1, 1))), c, (0.25, 0.035, 0.04))
    c = m.mix(m.cavity(0.44, 0.52), (0.018, 0.012, 0.01), c)
    c = m.mix(m.ao(0.5), (0.03, 0.02, 0.016), c)
    m.set(Base_Color=c, Roughness=m.ramp(m.noise(6), (0.35, (0.2, 0.2, 0.2)), (0.65, (0.55, 0.55, 0.55))), Coat_Weight=0.45, Coat_Roughness=0.2, Subsurface_Weight=0.25, Subsurface_Scale=0.08)
    m.bump(m.noise(13, 8, (0.55, 1, 1.6)), 0.8, 0.05)
    return m.m


def light(kind, at, energy, colour, size):
    d = bpy.data.lights.new(kind, "AREA")
    d.energy, d.color, d.shape, d.size, d.size_y = energy, colour, "RECTANGLE", 24, size
    ob = bpy.data.objects.new(kind, d)
    ob.location = at
    aim = np.array([0, 0, -0.2]) - np.array(at)
    from mathutils import Vector
    ob.rotation_euler = Vector(aim).to_track_quat("-Z", "Y").to_euler()
    bpy.context.collection.objects.link(ob)


bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.world = bpy.data.worlds.new("dark")
sc.world.use_nodes = True
sc.world.node_tree.nodes["Background"].inputs[0].default_value = (0.05, 0.06, 0.075, 1)
light("key", (-3, -7, 7), 1500, (1.0, 0.93, 0.82), 2.0)
light("fill", (3, -10, -1), 260, (0.75, 0.85, 1.0), 5.0)
light("rim", (0, 6, 5), 700, (0.65, 0.85, 1.0), 1.5)
cam = bpy.data.cameras.new("cam")
cam.type, cam.ortho_scale = "ORTHO", VIEW[0]
ob = bpy.data.objects.new("cam", cam)
ob.location, ob.rotation_euler = (0, -20, 0), (math.pi / 2, 0, 0)
bpy.context.collection.objects.link(ob)
sc.camera = ob
sc.render.engine = "CYCLES"
sc.cycles.samples = SAMPLES
sc.cycles.use_denoising = True
sc.cycles.max_bounces = 5
sc.render.film_transparent = True
sc.render.resolution_x, sc.render.resolution_y = WIDTH, WIDTH // 4
sc.render.image_settings.color_mode = "RGBA"
sc.view_settings.view_transform = "AgX"
sc.view_settings.look = "AgX - Medium High Contrast"
sc.view_settings.exposure = 0.45

b = mesh("bone", bone, bone_material())
d = mesh("disc", disc, disc_material((0.16, 0.10, 0.06)))
f = mesh("flesh", flesh, flesh_material())
r = mesh("runs", runs, blood_material())
bare, wet = b.data.materials[0], bloody_bone_material()
dry_disc, red_disc = d.data.materials[0], disc_material((0.17, 0.012, 0.012))
os.makedirs(OUT, exist_ok=True)
for name in ("bare", "blood", "grave"):
    b.data.materials[0] = wet if name == "blood" else bare
    d.data.materials[0] = red_disc if name == "blood" else dry_disc
    f.hide_render, r.hide_render = name != "grave", name != "blood"
    sc.render.filepath = os.path.abspath(os.path.join(OUT, name + ".png"))
    bpy.ops.render.render(write_still=True)
    print("rendered", name, flush=True)
