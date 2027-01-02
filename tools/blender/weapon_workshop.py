"""Rebuild a weapon in a fresh folder, or audit the checked-in runtime sets."""
import argparse
import json
from pathlib import Path
import shutil
import struct
import subprocess
import sys

TOOLS = Path(__file__).resolve().parent
GAME = TOOLS.parents[1]
# Clay generator, detail generator, exported filename. The folder key also
# selects the palette in marrow_maps.py. Never infer a recipe from a filename.
RECIPES = {
    "marrow": ("marrow_clay", "marrow_forge", "marrow.glb"),
    "ember_sentence": ("sword_studies", "sword_forge", "ember_sentence.glb"),
    "sunshard": ("sword_studies", "sword_forge", "sunshard.glb"),
    "hollow_king": ("hollow_king", "king_forge", "blade.glb"),
    "gravekeepers_due": ("gravekeepers_due", "due_forge", "blade.glb"),
}


def check(folder, key):
    from PIL import Image
    name = "marrow.glb" if key == "marrow" else "blade.glb"
    raw = (folder / name).read_bytes()
    magic, version, size, length, tag = struct.unpack_from("<4sIII4s", raw)
    if (magic, version, size, tag) != (b"glTF", 2, len(raw), b"JSON"):
        raise ValueError(f"{key}: invalid binary glTF")
    doc = json.loads(raw[20:20+length])
    parts = [part for mesh in doc["meshes"] for part in mesh["primitives"]]
    if len(parts) != 1 or parts[0].get("mode", 4) != 4:
        raise ValueError(f"{key}: expected one triangle surface")
    part = parts[0]
    if not {"POSITION", "NORMAL", "TEXCOORD_0"} <= part["attributes"].keys():
        raise ValueError(f"{key}: missing position, normal or UV")
    count = doc["accessors"][part["indices"]]["count"]
    if count % 3 or not 0 < count < 75000*3:
        raise ValueError(f"{key}: check triangle budget ({count//3:,} triangles)")
    for channel in ("albedo", "normal", "orm", "heat"):
        with Image.open(folder / (channel + ".png")) as img:
            img.load()
            if img.size != (2048, 2048) or img.mode not in ("RGB", "RGBA"):
                raise ValueError(f"{key}: check {channel} dimensions or channels")
            if channel == "orm":
                low, high = img.getextrema()[1]
                if low == high:
                    raise ValueError(f"{key}: constant roughness")
    print(f"{key}: {count//3:,} triangles, one surface, four 2K maps")


def run(script, *args):
    subprocess.run([sys.executable, TOOLS / (script + ".py"), *args], check=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("stage", choices=["check", "clay", "finish"])
    parser.add_argument("key", choices=RECIPES, nargs="?")
    parser.add_argument("--root", type=Path, default=GAME / "assets/models",
                        help="runtime model directory for check")
    parser.add_argument("--out", type=Path, help="new work directory outside the game")
    parser.add_argument("--clay", type=Path, help="directory containing approved .blend")
    args = parser.parse_args()
    if args.stage == "check":
        errors = []
        for key in ([args.key] if args.key else RECIPES):
            if RECIPES[key][1]:
                try:
                    check(args.root / key, key)
                except (OSError, ValueError) as error:
                    errors.append(str(error))
            else:
                print(f"{key}: clay only, no runtime check")
        if errors:
            parser.exit(1, "\n".join(errors) + "\n")
        return
    if not args.key or not args.out:
        parser.error("choose a weapon and a new --out directory")
    clay, forge, filename = RECIPES[args.key]
    out = args.out.resolve()
    if out.is_relative_to(GAME) or out.exists():
        parser.error("use a new directory outside the game to protect prior work")
    if args.stage == "finish" and (not forge or not args.clay or not args.clay.is_dir()):
        parser.error("finish requires a registered forge and --clay directory")
    if args.key == "marrow" and args.stage == "finish":
        from importlib.util import find_spec
        optimizer = Path(find_spec("bpy").origin).parent / "meshoptimizer.dll"
        if not optimizer.is_file():
            parser.error("Reaper requires the Windows bpy meshoptimizer.dll")
    out.mkdir(parents=True)
    if args.stage == "clay":
        run(clay, out)
        return
    bake = out / "masters" / args.key
    runtime = out / "runtime" / args.key
    extra = [args.key] if forge == "sword_forge" else []
    run(forge, args.clay.resolve(), *extra, bake)
    run("marrow_maps", bake, runtime)
    if args.key == "marrow":
        run("marrow_budget", bake / filename, runtime / filename, optimizer)
    else:
        shutil.copy2(bake / filename, runtime / "blade.glb")
    check(runtime, args.key)


if __name__ == "__main__":
    main()
