#!/usr/bin/env python3
"""Makes finished .glb files use the shared pictures in assets/scans and assets/pbr
instead of their own copies.

    python3 tools/share_scans.py                          every model in assets/salt_court
    python3 tools/share_scans.py path/to/model.glb ...    only these

A model that carries its own copy of a scan makes the game store that picture again. This looks for
pictures inside the model that are exactly the same file as one in those folders, takes them out, and
writes down where the shared one is. Nothing you can see changes. Running it twice does no harm.
"""
import hashlib
import json
import os
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SHARED = ["assets/scans", "assets/pbr"]
JSON_CHUNK, BIN_CHUNK = 0x4E4F534A, 0x004E4942


def read(path: Path) -> tuple[dict, bytes]:
    data = path.read_bytes()
    if data[:4] != b"glTF":
        raise SystemExit(f"{path} is not a .glb file")
    doc, blob, at = {}, b"", 12
    while at < len(data):
        size, kind = struct.unpack_from("<II", data, at)
        chunk = data[at + 8:at + 8 + size]
        if kind == JSON_CHUNK:
            doc = json.loads(chunk)
        elif kind == BIN_CHUNK:
            blob = chunk
        at += 8 + size
    return doc, blob


def write(path: Path, doc: dict, blob: bytes) -> None:
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    blob += b"\0" * (-len(blob) % 4)
    size = 12 + 8 + len(text) + 8 + len(blob)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, size) + struct.pack("<II", len(text), JSON_CHUNK) + text
                     + struct.pack("<II", len(blob), BIN_CHUNK) + blob)


def views_used(node: object, out: list[dict]) -> None:
    """Collects everything in the file that points at a piece of its data."""
    if isinstance(node, dict):
        if isinstance(node.get("bufferView"), int):
            out.append(node)
        for value in node.values():
            views_used(value, out)
    elif isinstance(node, list):
        for value in node:
            views_used(value, out)


def share(path: Path, scans: dict[str, Path]) -> int:
    doc, blob = read(path)
    views = doc.get("bufferViews", [])
    gone: set[int] = set()
    for image in doc.get("images", []):
        if "bufferView" not in image:
            continue
        view = views[image["bufferView"]]
        start = view.get("byteOffset", 0)
        scan = scans.get(hashlib.md5(blob[start:start + view["byteLength"]]).hexdigest())
        if scan is None:
            continue
        gone.add(image.pop("bufferView"))
        image.pop("mimeType", None)
        image["uri"] = Path(os.path.relpath(scan, path.resolve().parent)).as_posix()
    if not gone:
        return 0
    users: list[dict] = []
    views_used(doc, users)
    gone -= {user["bufferView"] for user in users}
    kept, packed, new_index = [], bytearray(), {}
    for i, view in enumerate(views):
        if i in gone:
            continue
        start = view.get("byteOffset", 0)
        packed += b"\0" * (-len(packed) % 4)
        new_index[i] = len(kept)
        kept.append({**view, "byteOffset": len(packed)})
        packed += blob[start:start + view["byteLength"]]
    for user in users:
        user["bufferView"] = new_index[user["bufferView"]]
    doc["bufferViews"] = kept
    doc["buffers"][0]["byteLength"] = len(packed)
    write(path, doc, bytes(packed))
    return len(gone)


def main() -> None:
    scans = {hashlib.md5(p.read_bytes()).hexdigest(): p for folder in SHARED for p in sorted((ROOT / folder).rglob("*.jpg"))}
    paths = [Path(p) for p in sys.argv[1:]] or sorted((ROOT / "assets/salt_court").rglob("*.glb"))
    for path in paths:
        before = path.stat().st_size
        count = share(path, scans)
        print(f"{path.name}: {count} shared, {before / 1e6:.1f} to {path.stat().st_size / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
