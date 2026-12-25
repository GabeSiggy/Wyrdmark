"""Turns downloaded scanned models into light props for the game.

    python tools/fetch_scans.py --models CACHE        downloads the models into the folder CACHE
    python tools/blender/scan_props.py CACHE [name]   packs them (or only one) into assets/scans/models

The downloads have far too many triangles and too big pictures. For every set in tools/scans.json this
writes assets/scans/models/<name>/ with:
    mesh.glb     the parts, each standing on y = 0 around its own middle, with fewer triangles
    color.jpg, normal.jpg, orm.jpg   one set of pictures shared by all parts
Needs Blender as a Python package: pip install bpy numpy pillow
"""
import glob
import json
import os
import sys

import bpy
import bmesh  # only exists once bpy is loaded
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
OUT = os.path.join(ROOT, "assets", "scans", "models")


def picture(folder, words, avoid, size, target, quality):
    found = [p for p in sorted(glob.glob(os.path.join(folder, "textures", "*.jpg")))
        if any(f"_{w}_" in p for w in words) and not any(a in os.path.basename(p) for a in avoid)]
    if not found:
        return
    image = Image.open(found[0]).convert("RGB")
    if words[0] == "arm" and "_rough_" in found[0]:
        rough = image.convert("L")
        image = Image.merge("RGB", (Image.new("L", rough.size, 255), rough, Image.new("L", rough.size, 0)))
    image.thumbnail((size, size), Image.LANCZOS)
    image.save(target, quality=quality)


def pack(name, entry, cache):
    source = os.path.join(cache, entry["id"])
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(source, entry["id"] + ".gltf"))
    wanted = entry.get("parts")
    kept = []
    for o in list(bpy.context.scene.objects):
        if o.type != "MESH" or (wanted and not any(o.name.endswith(w) for w in wanted)):
            bpy.data.objects.remove(o)
            continue
        o.data.transform(o.matrix_world)
        o.matrix_world = Matrix.Identity(4)
        kept.append(o)
    if entry.get("join"):
        with bpy.context.temp_override(active_object=kept[0], selected_editable_objects=kept):
            bpy.ops.object.join()
        kept = kept[:1]
    for i, o in enumerate(kept):
        o.name = o.data.name = f"part{i}"
        if entry.get("turn"):
            o.data.transform(Matrix.Rotation(np.radians(entry["turn"][0]), 4, "X") @ Matrix.Rotation(np.radians(entry["turn"][1]), 4, "Y"))
        # Weld first: scans arrive split along every seam of their picture, and split edges can't be thinned.
        work = bmesh.new()
        work.from_mesh(o.data)
        bmesh.ops.remove_doubles(work, verts=work.verts, dist=0.0002)
        work.to_mesh(o.data)
        work.free()
        target = entry["triangles"]
        o.data.calc_loop_triangles()
        have = len(o.data.loop_triangles)
        if have > target:
            m = o.modifiers.new("less", "DECIMATE")
            m.ratio = target / have
            m.use_collapse_triangulate = True
            deps = bpy.context.evaluated_depsgraph_get()
            o.data = bpy.data.meshes.new_from_object(o.evaluated_get(deps))
            o.modifiers.clear()
        co = np.empty(len(o.data.vertices) * 3)
        o.data.vertices.foreach_get("co", co)
        co = co.reshape(-1, 3)
        lo, hi = co.min(0), co.max(0)
        o.data.transform(Matrix.Translation(Vector((-(lo[0] + hi[0]) / 2, -(lo[1] + hi[1]) / 2, -lo[2]))))
        o.data.materials.clear()
        o.data.calc_loop_triangles()
        print("##", name, i, "size", np.round(hi - lo, 2), "triangles", have, "to", len(o.data.loop_triangles))
    folder = os.path.join(OUT, name)
    os.makedirs(folder, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(folder, "mesh.glb"), export_format="GLB", export_materials="NONE", export_animations=False, export_yup=True)
    size = entry.get("pixels", 1024)
    avoid = entry.get("not_pictures", [])
    picture(source, ["diff"], avoid, size, os.path.join(folder, "color.jpg"), 88)
    picture(source, ["nor_gl"], avoid, size, os.path.join(folder, "normal.jpg"), 90)
    picture(source, ["arm", "rough"], avoid, size, os.path.join(folder, "orm.jpg"), 85)


if __name__ == "__main__":
    with open(os.path.join(ROOT, "tools", "scans.json"), encoding="utf-8") as f:
        models = json.load(f)["models"]
    for key, value in models.items():
        if len(sys.argv) < 3 or key in sys.argv[2:]:
            pack(key, value, sys.argv[1])
