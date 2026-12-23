"""Cuts single boughs out of a scanned spruce, laid flat for baking: root at the origin, along +x, sky side up (+y).

usage: python3 boughs.py source/fir_sapling_medium 0 source/boughs.glb"""
import sys

import numpy as np

import gltf


def parts(points, faces):
    """Connected pieces, welding equal positions."""
    _, weld = np.unique(np.round(points, 4), axis=0, return_inverse=True)
    t = weld.ravel()[faces]
    label = np.arange(t.max() + 1)
    while True:
        low = label[t].min(1)
        new = label.copy()
        for k in range(3):
            np.minimum.at(new, t[:, k], low)
        new = new[new]
        if (new == label).all():
            return label[t[:, 0]]
        label = new


def main(folder, which, out, wanted=6):
    g, read = gltf.load(folder)
    mesh = g['meshes'][which]
    data = {}
    for p in mesh['primitives']:
        name = g['materials'][p['material']]['name']
        data[name.rsplit('_', 1)[-1]] = [read(p['attributes'][k]) for k in ('POSITION', 'NORMAL', 'TEXCOORD_0')] + [read(p['indices']).reshape(-1, 3).astype(np.int64)]
    wood, needles = data['branches'], data['twigs']
    label = parts(wood[0], wood[3])
    lines = []
    for l in np.unique(label):
        v = wood[0][np.unique(wood[3][label == l])]
        reach = np.hypot(v[:, 0], v[:, 2])
        if np.ptp(v[:, 1]) > 3 or reach.max() - reach.min() < .5:
            continue
        lines.append((l, v))
    middle = needles[0][needles[3]].mean(1)
    # Nearest branch for every needle triangle, in slabs to keep memory low.
    spots = np.concatenate([v[::3] for _, v in lines])
    owner = np.concatenate([np.full(len(v[::3]), i) for i, (_, v) in enumerate(lines)])
    near = np.empty(len(middle), int)
    gap = np.empty(len(middle))
    for a in range(0, len(middle), 20000):
        d = ((middle[a:a + 20000, None] - spots[None]) ** 2).sum(2)
        k = d.argmin(1)
        near[a:a + 20000], gap[a:a + 20000] = owner[k], d[np.arange(len(k)), k] ** .5
    rank = []
    for i, (l, v) in enumerate(lines):
        mine = (near == i) & (gap < .42)
        reach = np.hypot(v[:, 0], v[:, 2])
        rank.append((reach.max() - reach.min(), i, mine.sum(), v[:, 1].mean()))
    rank.sort(reverse=True)
    print([(round(float(a), 2), int(n), round(float(h), 1)) for a, _, n, h in rank])
    picks = [r for r in rank if r[2] > 5000][::max(len([r for r in rank if r[2] > 5000]) // wanted, 1)][:wanted]
    meshes = {}
    for k, (length, i, n, h) in enumerate(picks):
        l, v = lines[i]
        reach = np.hypot(v[:, 0], v[:, 2])
        root, tip = v[reach < reach.min() + .03].mean(0), v[reach > reach.max() - .03].mean(0)
        x = (tip - root) / np.linalg.norm(tip - root)
        z = np.cross(x, [0, 1, 0])
        z /= np.linalg.norm(z)
        turn = np.stack([x, np.cross(z, x), z])
        chunks = []
        for name, d, keep in (('needles', needles, (near == i) & (gap < .42)), ('wood', wood, label == l)):
            f = d[3][keep]
            used, f = np.unique(f, return_inverse=True)
            chunks.append((name, {'POSITION': (d[0][used] - root) @ turn.T, 'NORMAL': d[1][used] @ turn.T, 'TEXCOORD_0': d[2][used]}, f.reshape(-1, 3)))
        box = chunks[0][1]['POSITION']
        print(k, 'length %.2f' % length, n, box.min(0).round(2), box.max(0).round(2))
        meshes['bough%d' % k] = chunks
    gltf.save(out, meshes)


main(sys.argv[1], int(sys.argv[2]), sys.argv[3])
