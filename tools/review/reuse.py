"""List Wyrdmark reuse candidates from current Git paths, without network access."""
import argparse
import os
from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parents[2]
TOPICS = [
    ("Combat • Godot / Jolt / GoHitHurt", r"combat|player|boss|keeper|hitbox|physics|camera|target|weapon", "tests/check.sh"),
    ("Navigation • WalkMap / Recast", r"walk|path|nav|route|level|dungeon|enemy|enemies|salt_court|keeper", "scripts/core/walk_map.gd"),
    ("Crowds • encounter scripts / LimboAI", r"boss|threat|enemies|keeper|swarm|crowd", "scripts/enemies/"),
    ("Forge • Sculpt / EZ Tree / Terrain3D / Voxel Tools", r"creative|forge|trees|terrain|scenery|level|glassmere", "tools/creative/palette.gd"),
    ("Effects • Fx / Effekseer", r"fx|effect|zone_look|particle|shader|tell|ability|spell", "scripts/core/fx.gd"),
    ("Visual review • Blender / Forward+", r"art/|assets/|models|blender|scenery|creative|keeper|camera|visual", "tools/blender/"),
    ("Workflow • project skills / pstack / gstack", r"skills/|agents.md|claude.md|handover|github/|review/|engineering", "AGENTS.md"),
]


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT)


def paths(*args):
    return {os.fsdecode(p) for p in git(*args).split(b"\0") if p}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--base", help="Compare working tree to this Git revision")
    args = parser.parse_args()
    tracked = paths("ls-files", "-z")
    changed = None
    if args.base:
        try:
            base = git("rev-parse", "--verify", "--end-of-options", args.base + "^{commit}").decode().strip()
        except subprocess.CalledProcessError:
            parser.error("Base is unavailable. Fetch and verify the intended revision.")
        changed = paths("diff", "--name-only", "--no-renames", "-z", base, "--")
        changed |= paths("ls-files", "--others", "--exclude-standard", "-z")
        print("Base", base, "• changed paths", len(changed))
    print("HEAD", git("rev-parse", "HEAD").decode().strip())
    broad = changed is None or "project.godot" in changed
    count = 0
    for title, pattern, location in TOPICS:
        matches = sorted(p for p in changed or [] if re.search(pattern, p, re.I))
        if not broad and not matches:
            continue
        count += 1
        known = any(p.startswith(location) for p in tracked) if location.endswith("/") else location in tracked
        print(title, "•", location if known else "locate equivalent on this branch")
        for path in matches[:3]:
            print("  ", repr(path))
    if not count:
        print("No automatic matches. Check scope manually.")
    print("Read docs/tool-reuse.md. Record baseline, trial, outcome and next trigger.")


if __name__ == "__main__":
    main()
