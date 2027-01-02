"""Reduce the baked Reaper for the Knight outfit budget. Run on fresh forge output."""
import ctypes as c
import json
from pathlib import Path
import struct
import sys

import numpy as np


def reduce_mesh(src, dest, library):
    data = src.read_bytes()
    size, kind = struct.unpack_from('<I4s', data, 12)
    assert data[:4] == b'glTF' and kind == b'JSON'
    doc = json.loads(data[20:20+size])
    binary = data[28+size:]
    primitive, = doc['meshes'][0]['primitives']
    pos = doc['accessors'][primitive['attributes']['POSITION']]
    idx = doc['accessors'][primitive['indices']]
    vertices = doc['bufferViews'][pos['bufferView']]
    faces = doc['bufferViews'][idx['bufferView']]
    assert pos['componentType'] == 5126 and pos['type'] == 'VEC3'
    assert vertices.get('byteStride', 12) == 12 and not pos.get('byteOffset')
    assert idx['componentType'] in (5123, 5125) and not idx.get('byteOffset')
    assert faces is doc['bufferViews'][-1] and len(doc['meshes']) == 1
    dtype = '<u2' if idx['componentType'] == 5123 else '<u4'
    points = np.frombuffer(binary, '<f4', 3*pos['count'], vertices.get('byteOffset', 0))
    indices = np.frombuffer(binary, dtype, idx['count'], faces['byteOffset']).astype(np.uint32)
    assert indices.max() < pos['count'] and indices.size % 3 == 0
    result = np.empty_like(indices)
    simplify = c.CDLL(str(library.resolve())).meshopt_simplify
    simplify.restype = c.c_size_t
    simplify.argtypes = [c.c_void_p, c.c_void_p, c.c_size_t, c.c_void_p,
                         c.c_size_t, c.c_size_t, c.c_size_t, c.c_float,
                         c.c_uint, c.POINTER(c.c_float)]
    error = c.c_float()
    # Lock open borders. Retain original positions, UVs, normals and tangents.
    count = simplify(result.ctypes.data, indices.ctypes.data, indices.size,
                     points.ctypes.data, pos['count'], 12, 72000*3, .001,
                     1, c.byref(error))
    print(indices.size//3, 'to', count//3, 'triangles, relative error', error.value)
    assert 70000*3 <= count <= 75000*3 and count % 3 == 0
    kept = result[:count]
    assert kept.max() < pos['count']
    idx['count'] = count
    if 'min' in idx:
        idx['min'], idx['max'] = [int(kept.min())], [int(kept.max())]
    packed = kept.astype(dtype).tobytes()
    faces['byteLength'] = len(packed)
    binary = binary[:faces['byteOffset']] + packed
    doc['buffers'][0]['byteLength'] = len(binary)
    binary += bytes(-len(binary) % 4)
    meta = json.dumps(doc, separators=(',', ':')).encode()
    meta += b' ' * (-len(meta) % 4)
    header = struct.pack('<4sIII4s', b'glTF', 2, 28+len(meta)+len(binary), len(meta), b'JSON')
    dest.write_bytes(header + meta + struct.pack('<I4s', len(binary), b'BIN\0') + binary)


if __name__ == '__main__':
    reduce_mesh(*map(Path, sys.argv[1:]))

