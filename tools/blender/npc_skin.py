"""Paints human skin for the townsfolk: pores, wrinkles, blotches, freckles and a natural hairline.

Everything is worked out from the place of a spot on the body, not from a flat picture, so there are no
stretched pores and no visible seams. Used by npcs.py. Only needs numpy and Blender's picture saver.
"""
import numpy as np


def _hash(i, j, k, seed):
    h = (i * 374761393 + j * 668265263 + k * 2147483647 + seed * 974634777) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return (h ^ (h >> 16)) & 0xFFFFFFFF


def value(p, size, seed=0):
    """Soft noise from -1 to 1. `size` is how wide one blob is, in metres."""
    q = p / size
    c = np.floor(q).astype(np.int64)
    f = (q - c).astype(np.float32)
    f = f * f * f * (f * (f * 6 - 15) + 10)
    out = np.zeros(len(p), np.float32)
    for a in (0, 1):
        for b in (0, 1):
            for d in (0, 1):
                w = (f[:, 0] if a else 1 - f[:, 0]) * (f[:, 1] if b else 1 - f[:, 1]) * (f[:, 2] if d else 1 - f[:, 2])
                out += w * (_hash(c[:, 0] + a, c[:, 1] + b, c[:, 2] + d, seed) / 2147483648.0 - 1).astype(np.float32)
    return out


def cells(p, size, seed=0):
    """Distance to the closest of many scattered points, in shares of `size`, and a number per point."""
    q = p / size
    c = np.floor(q).astype(np.int64)
    best, who = np.full(len(p), 9, np.float32), np.zeros(len(p), np.float32)
    for a in (-1, 0, 1):
        for b in (-1, 0, 1):
            for d in (-1, 0, 1):
                n = c + (a, b, d)
                h = [_hash(n[:, 0], n[:, 1], n[:, 2], seed + s) / 4294967296.0 for s in (0, 11, 23)]
                far = np.sqrt(sum((n[:, i] + h[i] - q[:, i]) ** 2 for i in range(3))).astype(np.float32)
                near = far < best
                best[near], who[near] = far[near], _hash(n[near, 0], n[near, 1], n[near, 2], seed + 37) / 4294967296.0
    return best, who


def spread(tris, uvs, size, extra):
    """Lay triangles out on a picture. Gives each pixel its place on the body and the `extra` values.
    tris: n x 3 x 3 places. uvs: n x 3 x 2, 0 to 1. extra: n x 3 x k."""
    place = np.zeros((size, size, 3 + extra.shape[2]), np.float32)
    hit = np.zeros((size, size), bool)
    data = np.concatenate((tris, extra), 2)
    px = uvs * size - .5
    for t, d in zip(px, data):
        lo, hi = np.maximum(np.floor(t.min(0)).astype(int), 0), np.minimum(np.ceil(t.max(0)).astype(int), size - 1)
        if (hi < lo).any() or (hi - lo).max() > size * .5:
            continue
        x, y = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
        a, b, c = t
        area = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(area) < 1e-9:
            continue
        u = ((x - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (y - a[1])) / area
        v = ((b[0] - a[0]) * (y - a[1]) - (x - a[0]) * (b[1] - a[1])) / area
        inside = (u >= -.02) & (v >= -.02) & (u + v <= 1.02)
        yy, xx = y[inside], x[inside]
        place[yy, xx] = a_mix(d, u[inside], v[inside])
        hit[yy, xx] = True
    return place, hit


def a_mix(d, u, v):
    return d[0] * (1 - u - v)[:, None] + d[1] * u[:, None] + d[2] * v[:, None]


def grow(picture, hit, steps=6):
    """Bleed the colours over the edges of each piece, so no seam shows from afar."""
    picture, hit = picture.copy(), hit.copy()
    for _ in range(steps):
        for ax, sh in ((0, 1), (0, -1), (1, 1), (1, -1)):
            near = np.roll(hit, sh, ax) & ~hit
            picture[near] = np.roll(picture, sh, ax)[near]
            hit |= near
    return picture


def normals(height, place, hit):
    """A normal picture from heights in metres, measured on the real surface."""
    def step(a, ax):
        return (np.roll(a, -1, ax) - np.roll(a, 1, ax))
    ok = hit & np.roll(hit, 1, 0) & np.roll(hit, -1, 0) & np.roll(hit, 1, 1) & np.roll(hit, -1, 1)
    du, dv = np.linalg.norm(step(place, 1), axis=2), np.linalg.norm(step(place, 0), axis=2)
    ok &= (du < .02) & (dv < .02)
    x = np.where(ok, -step(height, 1) / np.maximum(du, 1e-5), 0)
    y = np.where(ok, step(height, 0) / np.maximum(dv, 1e-5), 0)
    n = np.stack((np.clip(x, -1.5, 1.5), np.clip(y, -1.5, 1.5), np.ones_like(x)), 2)
    return n / np.linalg.norm(n, axis=2, keepdims=True)


def save(path, picture):
    """Rows go from the top down, values from 0 to 1."""
    import bpy
    h, w = picture.shape[:2]
    im = bpy.data.images.new("skin", w, h)
    im.colorspace_settings.name = "Non-Color"
    im.pixels.foreach_set(np.dstack((picture[::-1], np.ones((h, w), np.float32))).astype(np.float32).ravel())
    im.file_format = "JPEG"
    im.filepath_raw = path
    im.save(quality=94)
    bpy.data.images.remove(im)
