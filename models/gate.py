"""Takes the tailgate out of truck.glb into meshes of its own, Gate (the boards) and Hinges (the straps),
so that the game can let it down. Run it from anywhere after a new export of the truck; needs numpy."""
import json
import os
import struct
import sys

import numpy as np

PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../truck/truck.glb')
KIND = {5126: np.float32, 5123: np.uint16, 5125: np.uint32}
WIDE = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
# What belongs to it, as (mesh, new name, lowest corner, highest corner) in metres.
PARTS = (('Bed', 'Gate', (-2.57, 1.225, -.97), (-2.52, 1.64, .97)),
         ('Frame', 'Hinges', (-2.58, 1.19, -.75), (-2.555, 1.64, .75)))

raw = open(PATH, 'rb').read()
long, = struct.unpack('<I', raw[12:16])
g = json.loads(raw[20:20 + long])
blob = bytearray(raw[28 + long:])
if any(m['name'] == 'Gate' for m in g['meshes']):
    sys.exit('the tailgate is out already')


def read(i):
    a = g['accessors'][i]
    v = g['bufferViews'][a['bufferView']]
    n = WIDE[a['type']]
    return np.frombuffer(blob, KIND[a['componentType']], a['count'] * n, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, n).copy()


def add(array, like, target):
    """Appends an accessor of the same kind as another one."""
    blob.extend(b'\0' * (-len(blob) % 4))
    g['bufferViews'].append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': array.nbytes, 'target': target})
    blob.extend(array.tobytes())
    a = dict(g['accessors'][like], bufferView=len(g['bufferViews']) - 1, count=len(array))
    a.pop('byteOffset', None)
    if 'min' in a:
        a['min'], a['max'] = array.min(0).tolist(), array.max(0).tolist()
    g['accessors'].append(a)
    return len(g['accessors']) - 1


for name, new, low, high in PARTS:
    mesh = next(m for m in g['meshes'] if m['name'] == name)
    part = mesh['primitives'][0]
    at = read(part['attributes']['POSITION'])
    faces = read(part['indices'])
    kind = faces.dtype
    faces = faces.reshape(-1, 3)
    inside = ((at >= low) & (at <= high)).all(1)[faces].all(1)

    def cut(chosen):
        used, small = np.unique(chosen, return_inverse=True)
        return {'attributes': {k: add(read(i)[used], i, 34962) for k, i in part['attributes'].items()},
                'indices': add(small.reshape(-1, 1).astype(kind), part['indices'], 34963), **({'material': part['material']} if 'material' in part else {})}
    out, rest = cut(faces[inside]), cut(faces[~inside])
    print(name, len(faces), '->', new, int(inside.sum()))
    mesh['primitives'] = [rest]
    g['meshes'].append({'name': new, 'primitives': [out]})
    g['nodes'].append({'name': new, 'mesh': len(g['meshes']) - 1})
    g['scenes'][0]['nodes'].append(len(g['nodes']) - 1)

# Leave out what nothing points to any more.
used = sorted({i for m in g['meshes'] for p in m['primitives'] for i in [*p['attributes'].values(), p['indices']]})
packed = bytearray()
views, accessors = [], []
for i in used:
    a = dict(g['accessors'][i])
    data = read(i).tobytes()
    packed.extend(b'\0' * (-len(packed) % 4))
    views.append(dict({k: v for k, v in g['bufferViews'][a['bufferView']].items() if k == 'target'}, buffer=0, byteOffset=len(packed), byteLength=len(data)))
    packed.extend(data)
    a['bufferView'] = len(views) - 1
    a.pop('byteOffset', None)
    accessors.append(a)
for m in g['meshes']:
    for p in m['primitives']:
        p['attributes'] = {k: used.index(i) for k, i in p['attributes'].items()}
        p['indices'] = used.index(p['indices'])
packed.extend(b'\0' * (-len(packed) % 4))
g['bufferViews'], g['accessors'], g['buffers'] = views, accessors, [{'byteLength': len(packed)}]
head = json.dumps(g, separators=(',', ':')).encode()
head += b' ' * (-len(head) % 4)
with open(PATH, 'wb') as f:
    f.write(struct.pack('<III', 0x46546C67, 2, 28 + len(head) + len(packed)))
    f.write(struct.pack('<II', len(head), 0x4E4F534A) + head)
    f.write(struct.pack('<II', len(packed), 0x004E4942) + packed)
