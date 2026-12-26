"""Tells Godot how to import the scans: packed for the graphics card, with smaller copies for far away.

    python tools/scan_imports.py

Run it after adding a scan, then open the project (or run godot --headless --import). It only writes
.import files that are missing, so a setting changed in the editor stays.
"""
import glob
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))


def texture(path, normal):
    return f"""[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://{path}"

[params]

compress/mode=2
compress/high_quality=false
compress/normal_map={1 if normal else 2}
mipmaps/generate=true
mipmaps/limit=-1
roughness/mode=1
process/fix_alpha_border=false
detect_3d/compress_to=0
"""


for file in sorted(glob.glob(os.path.join(ROOT, "assets", "scans", "**", "*.*"), recursive=True)):
    if file.endswith((".jpg", ".png")) and not os.path.exists(file + ".import"):
        with open(file + ".import", "w", encoding="utf-8", newline="\n") as f:
            f.write(texture(os.path.relpath(file, ROOT).replace(os.sep, "/"), os.path.basename(file).startswith("normal")))
