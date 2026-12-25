"""Downloads the photo-scanned surfaces and models listed in tools/scans.json and packs them for the game.

    python tools/fetch_scans.py              everything that is missing
    python tools/fetch_scans.py blocks sand  only these (downloads them again)
    python tools/fetch_scans.py --models DIR the scanned models, into a folder outside the game

Needs Python with Pillow (pip install pillow). Both sources give their work away under CC0, which
means anyone may use, change and share it, also in a game that is sold. Each surface becomes
assets/scans/<name>/ with:
    color.jpg    what colour it is
    normal.jpg   its small bumps (OpenGL style, green points up)
    orm.jpg      red = soft shadow, green = roughness, blue = metal
    height.jpg   how far it sticks out, for tools/blender/real_scenery.py
Downloaded models are far too heavy for the game: tools/blender/scan_props.py makes light ones out
of them. SOURCES.md is written again on every run.
"""
import io
import json
import os
import sys
import urllib.request
import zipfile
from concurrent.futures import ThreadPoolExecutor

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "assets", "scans")
POLY = "https://api.polyhaven.com"
AMBIENT = "https://ambientcg.com/get?file={id}_2K-JPG.zip"
KINDS = {"surfaces": "surface", "models": "prop", "leaves": "leaf pictures"}
# Poly Haven asks every program to say what it is.
WHO = {"User-Agent": "godot-asset-fetch/1.0"}


def get(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers=WHO), timeout=120) as page:
        return page.read()


def picture(data, mode="RGB"):
    return Image.open(io.BytesIO(data)).convert(mode)


def surface_poly(entry):
    files = json.loads(get(f"{POLY}/files/{entry['id']}"))

    def one(kind, mode="RGB"):
        return picture(get(files[kind]["2k"]["jpg"]["url"]), mode)
    return {"color": one("Diffuse"), "normal": one("nor_gl"), "orm": one("arm"), "height": one("Displacement", "L")}


def surface_ambient(entry):
    pack = zipfile.ZipFile(io.BytesIO(get(AMBIENT.format(id=entry["id"]))))
    names = pack.namelist()

    def one(kind, mode, missing):
        found = [n for n in names if n.endswith(f"_{kind}.jpg")]
        return picture(pack.read(found[0]), mode) if found else Image.new("L", color.size, missing)
    color = picture(pack.read(next(n for n in names if n.endswith("_Color.jpg"))))
    orm = Image.merge("RGB", (one("AmbientOcclusion", "L", 255), one("Roughness", "L", 180), one("Metalness", "L", 0)))
    return {"color": color, "normal": one("NormalGL", "RGB", 128), "orm": orm, "height": one("Displacement", "L", 128)}


def save_surface(name, entry):
    folder = os.path.join(OUT, name)
    os.makedirs(folder, exist_ok=True)
    maps = surface_poly(entry) if entry["source"] == "polyhaven" else surface_ambient(entry)
    size = entry.get("pixels", 2048)
    for kind, image in maps.items():
        side = min(size, 1024) if kind == "height" else size
        if image.size != (side, side):
            image = image.resize((side, side), Image.LANCZOS)
        image.save(os.path.join(folder, kind + ".jpg"), quality=90)
    return name


def save_model(name, entry, cache):
    folder = os.path.join(cache, entry["id"])
    model = json.loads(get(f"{POLY}/files/{entry['id']}"))["gltf"][entry.get("resolution", "1k")]["gltf"]
    wanted = {entry["id"] + ".gltf": model["url"], **{path: f["url"] for path, f in model["include"].items()}}
    for path, url in wanted.items():
        target = os.path.normpath(os.path.join(folder, path))
        if not target.startswith(os.path.normpath(folder) + os.sep):
            raise ValueError(f"{name}: strange file name {path}")
        os.makedirs(os.path.dirname(target), exist_ok=True)
        with open(target, "wb") as f:
            f.write(get(url))
    return name


def write_sources(scans):
    lines = ["# Where the scans come from", "", "Made by `tools/fetch_scans.py`. Do not edit by hand; edit `tools/scans.json`.",
        "Everything here is CC0 1.0 (free for any use, also in a sold game, no credit needed).", "", "| Name | Kind | Source |", "|---|---|---|"]
    for kind in ("surfaces", "models", "leaves"):
        for name, entry in sorted(scans[kind].items()):
            page = f"https://polyhaven.com/a/{entry['id']}" if entry["source"] == "polyhaven" else f"https://ambientcg.com/view?id={entry['id']}"
            lines.append(f"| {name} | {KINDS[kind]} | {page} |")
    with open(os.path.join(OUT, "SOURCES.md"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")


def fetch_models(models, cache):
    failed = 0
    with ThreadPoolExecutor(6) as pool:
        waiting = [(n, pool.submit(save_model, n, e, cache)) for n, e in models.items()
            if not os.path.exists(os.path.join(cache, e["id"], e["id"] + ".gltf"))]
        for name, result in waiting:
            try:
                print("got", result.result())
            except Exception as error:
                failed += 1
                print("FAILED", name, error)
    return failed


def main(only):
    with open(os.path.join(HERE, "scans.json"), encoding="utf-8") as f:
        scans = json.load(f)
    if only and only[0] == "--models":
        return fetch_models({**scans["models"], **scans["leaves"]}, only[1])
    unknown = set(only) - set(scans["surfaces"])
    if unknown:
        sys.exit(f"not in tools/scans.json: {', '.join(sorted(unknown))}")
    jobs = [(save_surface, n, e, os.path.join(OUT, n, "height.jpg")) for n, e in scans["surfaces"].items()]
    jobs = [j for j in jobs if (j[1] in only if only else not os.path.exists(j[3]))]
    failed = 0
    with ThreadPoolExecutor(6) as pool:
        for job, result in [(j, pool.submit(j[0], j[1], j[2])) for j in jobs]:
            try:
                print("got", result.result())
            except Exception as error:  # one missing scan should not stop the rest
                failed += 1
                print("FAILED", job[1], error)
    os.makedirs(OUT, exist_ok=True)
    write_sources(scans)
    return failed


if __name__ == "__main__":
    sys.exit(1 if main(sys.argv[1:]) else 0)
