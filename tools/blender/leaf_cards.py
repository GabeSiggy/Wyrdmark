"""Photographs scanned plants from the side into one picture of leaves, for trees, bushes and grass.

    python tools/fetch_scans.py --models CACHE
    python tools/blender/leaf_cards.py CACHE

A scanned fir has 700,000 triangles. The game draws its branches as flat cards instead, cut out of
assets/scans/leaves/color.png: 4 by 4 pictures. Row 0: fir branches. Row 1: leafy clumps. Row 2: grass.
Row 3: two heathers, a flower spike and a nettle. Sculpt.card() uses them.
Needs: pip install bpy numpy pillow scipy
"""
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image, ImageFilter
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "assets", "scans", "leaves")
CELL = 512
CACHE = sys.argv[1]
rng = np.random.default_rng(7)


def load(name):
    """Every part of a plant as (object name, points, triangles, uv per corner, material per triangle, pictures)."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f"{CACHE}/{name}/{name}.gltf")
    parts = []
    for o in bpy.context.scene.objects:
        if o.type != "MESH":
            continue
        me = o.data
        me.transform(o.matrix_world)
        me.calc_loop_triangles()
        co = np.empty(len(me.vertices) * 3)
        me.vertices.foreach_get("co", co)
        n = len(me.loop_triangles)
        tri = np.empty(n * 3, int)
        me.loop_triangles.foreach_get("vertices", tri)
        loops = np.empty(n * 3, int)
        me.loop_triangles.foreach_get("loops", loops)
        uv = np.empty(len(me.loops) * 2)
        me.uv_layers[0].data.foreach_get("uv", uv)
        mats = np.empty(n, int)
        me.loop_triangles.foreach_get("material_index", mats)
        images = []
        for m in me.materials:
            pic = next(x.image for x in m.node_tree.nodes if x.type == "TEX_IMAGE" and "diff" in x.image.name)
            images.append(bpy.path.abspath(pic.filepath) or pic.name)
        parts.append((o.name, co.reshape(-1, 3), tri.reshape(-1, 3), uv.reshape(-1, 2)[loops].reshape(-1, 3, 2), mats, images))
    return sorted(parts, key=lambda p: p[0])


def islands(points, tri):
    n = len(points)
    e = np.concatenate([tri[:, :2], tri[:, 1:]])
    return connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(n, n)), directed=False)[1]


def shoot(pieces, width, height, middle, target):
    """`pieces` are (corner points n*3*3, uv n*3*2, picture). Looks along -z at the x,y plane."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for i, (corners, uv, image) in enumerate(pieces):
        me = bpy.data.meshes.new(f"m{i}")
        flat = corners.reshape(-1, 3)
        me.from_pydata(flat.tolist(), [], np.arange(len(flat)).reshape(-1, 3).tolist())
        me.uv_layers.new().data.foreach_set("uv", uv.reshape(-1))
        mat = bpy.data.materials.new(f"m{i}")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        nodes.clear()
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(image)
        glow = nodes.new("ShaderNodeEmission")
        # A little real shading, so leaves inside the clump are darker than those on top.
        ao = nodes.new("ShaderNodeAmbientOcclusion")
        ao.inputs["Distance"].default_value = max(width, height) * 0.12
        ao.samples = 4
        mix = nodes.new("ShaderNodeMixRGB")
        mix.blend_type = "MULTIPLY"
        mix.inputs[0].default_value = 0.6
        out = nodes.new("ShaderNodeOutputMaterial")
        link = mat.node_tree.links.new
        link(tex.outputs[0], mix.inputs[1])
        link(ao.outputs["AO"], mix.inputs[2])
        link(mix.outputs[0], glow.inputs[0])
        # The scans paint black where a leaf ends.
        light = nodes.new("ShaderNodeRGBToBW")
        solid = nodes.new("ShaderNodeMath")
        solid.operation = "GREATER_THAN"
        solid.inputs[1].default_value = 0.006
        clear = nodes.new("ShaderNodeBsdfTransparent")
        either = nodes.new("ShaderNodeMixShader")
        link(tex.outputs[0], light.inputs[0])
        link(light.outputs[0], solid.inputs[0])
        link(solid.outputs[0], either.inputs[0])
        link(clear.outputs[0], either.inputs[1])
        link(glow.outputs[0], either.inputs[2])
        link(either.outputs[0], out.inputs[0])
        me.materials.append(mat)
        o = bpy.data.objects.new(f"o{i}", me)
        bpy.context.collection.objects.link(o)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    bpy.context.collection.objects.link(cam)
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = max(width, height)
    cam.data.clip_end = 100
    cam.location = (middle[0], middle[1], 20)
    sc = bpy.context.scene
    sc.camera = cam
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 24
    sc.cycles.use_denoising = False
    sc.render.film_transparent = True
    sc.render.resolution_x = sc.render.resolution_y = CELL
    sc.view_settings.view_transform = "Standard"
    sc.render.image_settings.color_mode = "RGBA"
    sc.render.filepath = target
    bpy.ops.render.render(write_still=True)
    return Image.open(target).convert("RGBA")


def fir():
    name, pts, tri, uv, mats, images = load("fir_sapling_medium")[0]
    label = islands(pts, tri)
    owner = label[tri[:, 0]]
    wood = [i for i in np.unique(owner[mats == 0]) if 40 < (owner == i).sum() < 700]
    middles = np.array([pts[tri[owner == i]].reshape(-1, 3).mean(0) for i in wood])
    skeleton = [pts[tri[owner == i]].reshape(-1, 3) for i in wood]
    tree = cKDTree(np.concatenate(skeleton))
    whose = np.repeat(np.arange(len(wood)), [len(s) for s in skeleton])
    centre = pts[tri].mean(1)
    near, idx = tree.query(centre)
    mine = np.where(near < 0.6, whose[idx], -1)
    # The biggest branches at middle height make the best pictures.
    length = np.array([np.linalg.norm(s[:, :2], axis=1).max() - np.linalg.norm(s[:, :2], axis=1).min() for s in skeleton])
    best = np.argsort(-length)[:8]
    shoots = []
    for b in best:
        pick = mine == b
        s = skeleton[b]
        reach = np.linalg.norm(s[:, :2], axis=1)
        base, tip = s[reach.argmin()], s[reach.argmax()]
        y = (tip - base) / np.linalg.norm(tip - base)
        x = np.cross(y, [0, 0, 1.0])
        x /= np.linalg.norm(x)
        turn = np.stack([x, y, np.cross(x, y)])
        shoots.append([((pts[tri[k]] - base) @ turn.T, uv[k], images[m]) for m in range(len(images)) for k in [pick & (mats == m)] if k.any()])
    # A full bough is one long shoot with shorter ones fanning out from it.
    for i in range(4):
        pieces = list(shoots[i])
        for k, (lean, up, size) in enumerate(((0.62, 0.16, 0.7), (-0.62, 0.2, 0.7), (0.5, 0.42, 0.5), (-0.52, 0.46, 0.5), (0.0, 0.1, 0.85))):
            c, s = np.cos(lean), np.sin(lean)
            spin = np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
            for corners, u, image in shoots[(i + 1 + k) % 8]:
                pieces.append((corners @ spin.T * size + np.array([0, up * 1.5, -0.03 * (k + 1)]), u, image))
        every = np.concatenate([p[0].reshape(-1, 3) for p in pieces])
        top = np.percentile(every[:, 1], 99.8)
        yield pieces, top * 1.04, top * 1.04, (0, top * 0.5)


def clumps():
    name, pts, tri, uv, mats, images = load("island_tree_02")[0]
    centre = pts[tri].mean(1)
    leaves = centre[mats == 1]
    crown = leaves.mean(0)
    for a in (0.3, 1.9, 3.4, 5.0):
        way = np.array([np.cos(a), np.sin(a), 0.55])
        way /= np.linalg.norm(way)
        along = (leaves - crown) @ way
        off = np.linalg.norm((leaves - crown) - along[:, None] * way, axis=1)
        at = crown + way * (np.percentile(along[off < 0.3], 92) - 0.35)
        x = np.cross([0, 0, 1.0], way)
        x /= np.linalg.norm(x)
        turn = np.stack([x, np.cross(way, x), way])
        d = centre - at
        # A ragged edge instead of a cut circle.
        ang = np.arctan2(d @ turn[1], d @ turn[0])
        size = 0.55 * (1 + 0.14 * np.sin(ang * 5 + a) + 0.1 * np.sin(ang * 9 + 2 * a))
        pick = np.linalg.norm(d, axis=1) < size
        pieces = [((pts[tri[pick & (mats == m)]] - at) @ turn.T, uv[pick & (mats == m)], images[m]) for m in range(len(images)) if (pick & (mats == m)).any()]
        yield pieces, 1.3, 1.3, (0, 0)


def side_on(name, wanted, copies, spread, size, tall=1.0, lean=0.25):
    """Several copies of small plants standing in a row, seen from the side."""
    parts = [p for p in load(name) if p[0].replace("_LOD0", "").endswith(tuple(wanted))]
    pieces = []
    for i in range(copies):
        _, pts, tri, uv, mats, images = parts[i % len(parts)]
        a = rng.random() * 6.28
        turn = np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, tall]])
        p = pts - np.array([(pts[:, 0].min() + pts[:, 0].max()) / 2, (pts[:, 1].min() + pts[:, 1].max()) / 2, 0])
        p = p @ turn.T * rng.uniform(0.75, 1.1)
        x = 0.0 if copies == 1 else (rng.random() - 0.5) * spread
        flat = np.stack([p[:, 0] + x + p[:, 2] * x * lean, p[:, 2], -p[:, 1] + rng.random() * 0.2], 1)
        for m in range(len(images)):
            if (mats == m).any():
                pieces.append((flat[tri[mats == m]], uv[mats == m], images[m]))
    return pieces, size, size, (0, size * 0.5)


def main():
    os.makedirs(OUT, exist_ok=True)
    jobs = list(fir()) + list(clumps())
    for i in range(4):
        jobs.append(side_on("grass_medium_02", ["_c", "_d", "_e"], 11, 0.42, 0.55, 1.15))
    jobs.append(side_on("shrub_02", ["_a"], 1, 0, 1.75))
    jobs.append(side_on("shrub_02", ["_c", "_b"], 2, 0.5, 1.9))
    jobs.append(side_on("shrub_03", ["_a", "_b", "_c"], 6, 0.3, 0.45))
    jobs.append(side_on("nettle_plant", ["tall_a", "tall_b"], 7, 0.14, 0.24))
    sheet = Image.new("RGBA", (CELL * 4, CELL * 4))
    for i, job in enumerate(jobs):
        shot = shoot(*job, "/tmp/leaf_card.png")
        # Colour the empty parts like the leaves around them, or far away the edges turn black.
        back = shot.copy()
        for r in (2, 4, 8, 16, 32, 64):
            wide = shot.filter(ImageFilter.GaussianBlur(r))
            a = np.asarray(wide).astype(float)
            b = np.asarray(back).astype(float).copy()
            hole = (b[..., 3] < 8) & (a[..., 3] > 2)
            b[hole, :3] = a[hole, :3]
            b[hole, 3] = 255
            back = Image.fromarray(b.astype(np.uint8), "RGBA")
        out = np.asarray(back).copy()
        solid = np.asarray(shot)
        keep = solid[..., 3] > 60
        out[keep] = solid[keep]
        out[..., 3] = solid[..., 3]
        sheet.paste(Image.fromarray(out, "RGBA"), (i % 4 * CELL, i // 4 * CELL))
        print("## card", i)
    sheet.save(os.path.join(OUT, "color.png"))


main()
