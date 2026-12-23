"""Reads and writes just enough glTF for the scan tools (plain Python with numpy)."""
import glob
import json
import struct

import numpy as np

KIND = {5126: np.float32, 5123: np.uint16, 5125: np.uint32}
WIDE = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


def load(folder):
    g = json.load(open(glob.glob(folder + '/*.gltf')[0]))
    blob = np.memmap(folder + '/' + g['buffers'][0]['uri'], dtype=np.uint8, mode='r')

    def read(i):
        a = g['accessors'][i]
        v = g['bufferViews'][a['bufferView']]
        n = WIDE[a['type']]
        at = v.get('byteOffset', 0) + a.get('byteOffset', 0)
        return np.frombuffer(blob, KIND[a['componentType']], a['count'] * n, at).reshape(-1, n)
    return g, read


def save(path, meshes):
    """meshes: {name: [(material, {attribute: array}, triangles)]}"""
    g = {'asset': {'version': '2.0'}, 'scene': 0, 'scenes': [{'nodes': []}], 'nodes': [], 'meshes': [],
         'materials': [], 'accessors': [], 'bufferViews': [], 'buffers': []}
    blob = bytearray()
    names = []

    def add(array, target):
        array = np.ascontiguousarray(array)
        g['bufferViews'].append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': array.nbytes, 'target': target})
        flat = array.reshape(len(array), -1)
        kind = {np.dtype('float32'): 5126, np.dtype('uint32'): 5125}[array.dtype]
        entry = {'bufferView': len(g['bufferViews']) - 1, 'componentType': kind, 'count': len(array),
                 'type': {1: 'SCALAR', 2: 'VEC2', 3: 'VEC3', 4: 'VEC4'}[flat.shape[1]]}
        if target == 34962 and flat.shape[1] == 3:
            entry['min'], entry['max'] = flat.min(0).tolist(), flat.max(0).tolist()
        g['accessors'].append(entry)
        blob.extend(array.tobytes())
        return len(g['accessors']) - 1

    for name, parts in meshes.items():
        prims = []
        for material, attributes, faces in parts:
            if material not in names:
                names.append(material)
                g['materials'].append({'name': material})
            prims.append({'attributes': {k: add(np.asarray(v, np.float32), 34962) for k, v in attributes.items()},
                          'indices': add(np.asarray(faces, np.uint32).reshape(-1), 34963), 'material': names.index(material)})
        g['meshes'].append({'name': name, 'primitives': prims})
        g['nodes'].append({'name': name, 'mesh': len(g['meshes']) - 1})
        g['scenes'][0]['nodes'].append(len(g['nodes']) - 1)
    g['buffers'].append({'byteLength': len(blob)})
    head = json.dumps(g).encode()
    head += b' ' * (-len(head) % 4)
    with open(path, 'wb') as f:
        f.write(struct.pack('<III', 0x46546C67, 2, 28 + len(head) + len(blob)))
        f.write(struct.pack('<II', len(head), 0x4E4F534A) + head)
        f.write(struct.pack('<II', len(blob), 0x004E4942) + blob)
