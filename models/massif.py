"""Computes the mountains around the road: rock is pushed up while rivers cut into it.

Writes scenery/mountains/massif.glb (tiles) and massif_detail.webp (normal.xy, height, wear)."""
import subprocess
import sys

import numpy as np

import gltf

SPAN = 6400.0
rng = np.random.default_rng(12)


def value_noise(x, y, seed):
    """Smooth lattice noise in -1..1, with quintic fades."""
    table = np.random.default_rng(seed).random((256, 256)).astype(np.float32) * 2 - 1
    xi, yi = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = (x - xi).astype(np.float32), (y - yi).astype(np.float32)
    fx, fy = (f * f * f * (f * (f * 6 - 15) + 10) for f in (fx, fy))
    a, b = table[yi & 255, xi & 255], table[yi & 255, (xi + 1) & 255]
    c, d = table[(yi + 1) & 255, xi & 255], table[(yi + 1) & 255, (xi + 1) & 255]
    return (a + (b - a) * fx) + ((c + (d - c) * fx) - (a + (b - a) * fx)) * fy


def fbm(x, y, octaves, seed, ridged=False):
    total, size, weight = 0, .5, 1.
    for o in range(octaves):
        n = value_noise(x * 2 ** o + o * 17.3, y * 2 ** o - o * 9.1, seed + o)
        if ridged:
            n = (1 - np.abs(n)) ** 2 * weight
            weight = np.clip(n * 1.6, 0, 1)
        total = total + n * size
        size *= .5
    return total


def resize(a, n):
    f = np.linspace(0, len(a) - 1, n)
    i = np.minimum(f.astype(int), len(a) - 2)
    w = (f - i).astype(np.float32)
    w = w * w * (3 - 2 * w) * .35 + w * .65
    rows = a[i] * (1 - w)[:, None] + a[i + 1] * w[:, None]
    return rows[:, i] * (1 - w) + rows[:, i + 1] * w


def rivers(h, uplift, base, cell, turns, cut):
    """Stream-power erosion, solved from the outlets upwards so that steps can be long."""
    n = len(h)
    ways = [(a, b, float(np.hypot(a, b))) for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b]
    index = np.arange(n * n).reshape(n, n)
    edge = np.zeros((n, n), bool)
    edge[[0, -1]] = edge[:, [0, -1]] = True
    fixed = (edge | base).ravel()
    for t in range(turns):
        best, to = np.zeros((n, n), np.float32), index.copy()
        length = np.ones((n, n), np.float32)
        # A little chance in the choice of path hides the grid.
        for a, b, d in ways:
            drop = (h - np.roll(h, (-a, -b), (0, 1))) / d * (1 + .35 * rng.random((n, n), np.float32))
            better = drop > best
            best[better], length[better] = drop[better], d
            to[better] = np.roll(index, (-a, -b), (0, 1))[better]
        flat = h.ravel()
        order = np.argsort(flat, kind='stable').tolist()
        goal = to.ravel().tolist()
        area = [1.] * (n * n)
        for i in reversed(order):
            j = goal[i]
            if j != i:
                area[j] += area[i]
        k = (cut * np.sqrt(np.array(area)) / length.ravel()).tolist()
        level = (flat + uplift.ravel()).tolist()
        held = fixed.tolist()
        old = flat.tolist()
        for i in order:
            j = goal[i]
            if held[i]:
                level[i] = old[i]
            elif j != i:
                level[i] = (level[i] + k[i] * level[j]) / (1 + k[i])
        h = np.array(level, np.float32).reshape(n, n)
        for turn in range(3):
            for a, b, d in ways:
                over = np.maximum(h - np.roll(h, (-a, -b), (0, 1)) - 1.05 * cell * d, 0) * .12
                over[edge] = 0
                h = h - over + np.roll(over, (a, b), (0, 1))
    return h


def setting(n):
    axis = (np.arange(n) + .5) / n * SPAN - SPAN / 2
    x, z = np.meshgrid(axis, axis)
    off = np.hypot(np.maximum(np.abs(x) - 850, 0), z * np.where(z > 0, .85, 1.))
    off = off + fbm(x / 420, z / 420, 4, 61) * 260
    rise = np.clip((off - 330) / 1500, 0, 1)
    uplift = rise ** 1.25 * (.55 + .9 * np.clip(fbm(x / 1500 + 3, z / 1500, 4, 40) + .5, 0, 1.2))
    return uplift.astype(np.float32), off < 230


h = rng.random((160, 160), np.float32) * 4
for n, turns in ((160, 130), (320, 34)):
    lift, base = setting(n)
    h = resize(h, n) + rng.random((n, n), np.float32) * .6
    h[base] = 0
    h = rivers(h, lift * 15., base, SPAN / n, turns, .105)
N = len(h)
# Spread the range out: the road needs sky above the peaks.
SPAN *= 2
h = (h - 3) * .60
axis = (np.arange(N) + .5) / N * SPAN - SPAN / 2
X, Z = np.meshgrid(axis, axis)
off = np.hypot(np.maximum(np.abs(X) - 700, 0), Z)
near = np.clip((off - 90) / 420, 0, 1)
near = near * near * (3 - 2 * near)
lean = 1 / (1 + np.exp(-np.clip(Z / 200, -30, 30)))
h = h + near * (fbm(X / 330, Z / 330, 5, 70) * 74 + 16 - 60 * lean)
print('height', h.min().round(), h.max().round(), 'peaks seen from the road', [round(float(np.degrees(np.arctan(h[:N // 2, c] / np.maximum(-Z[:N // 2, c], 60)).max())), 1) for c in range(N // 3, 2 * N // 3, 9)])

# Detail map at 2048: the carved relief plus fine rock noise where it is steep.
big = 2048
fine = resize(resize(h, 900), big)
gy, gx = np.gradient(fine, SPAN / big)
steep = np.clip(np.hypot(gx, gy) - .35, 0, 1)
bx, bz = np.meshgrid(np.arange(big) / big * 61, np.arange(big) / big * 61)
fine = fine + fbm(bx, bz, 5, 90, True).astype(np.float32) * 34 * steep + fbm(bx * 2, bz * 2, 4, 95) * 2.5
gy, gx = np.gradient(fine, SPAN / big)
n = np.stack([-gx, np.ones_like(gx), -gy], 2)
n /= np.linalg.norm(n, axis=2, keepdims=True)
ring = sum(np.roll(fine, s, a) for s, a in ((6, 0), (-6, 0), (6, 1), (-6, 1))) / 4
hollow = np.clip((ring - fine) / 14 + .5, 0, 1)
out = np.stack([n[..., 0] * .5 + .5, n[..., 2] * .5 + .5, hollow, np.clip((fine + 100) / 1200, 0, 1)], 2)
raw = (np.clip(out, 0, 1) * 255 + .5).astype(np.uint8)
subprocess.run(['magick', '-size', f'{big}x{big}', '-depth', '8', 'rgba:-', '-define', 'webp:exact=true', '-define', 'webp:alpha-quality=95', '-quality', '94',
                '../scenery/mountains/massif_detail.webp'], input=raw.tobytes(), check=True)

# Mesh: 8 x 8 tiles of 20 m cells.
M = 640
pick = np.linspace(0, big - 1, M + 1)
j = pick.round().astype(int)
H, G = fine[np.ix_(j, j)].astype(np.float32), n[np.ix_(j, j)].astype(np.float32)
coord = (j + .5) / big * SPAN - SPAN / 2
tiles = {}
T = 8
c = M // T
for a in range(T):
    for b in range(T):
        r, q = slice(a * c, a * c + c + 1), slice(b * c, b * c + c + 1)
        x, z = np.meshgrid(coord[q], coord[r])
        p = np.stack([x, H[r, q], z], 2).reshape(-1, 3)
        uv = np.stack([x / SPAN + .5, z / SPAN + .5], 2).reshape(-1, 2)
        k = np.arange((c + 1) * (c + 1)).reshape(c + 1, c + 1)
        s, t, o, e = k[:-1, :-1].ravel(), k[:-1, 1:].ravel(), k[1:, :-1].ravel(), k[1:, 1:].ravel()
        tri = np.stack([s, o, t, t, o, e], 1).reshape(-1, 3)
        tiles[f'Tile{a}{b}'] = [('massif', {'POSITION': p, 'NORMAL': G[r, q].reshape(-1, 3), 'TEXCOORD_0': uv}, tri)]
gltf.save('../scenery/mountains/massif.glb', tiles)
H.tofile('../scenery/mountains/massif.bin')
print('grid', H.shape, 'from', coord[0], 'to', coord[-1])

sun = np.float32([-.55, .5, -.67])
view = np.clip(n @ (sun / np.linalg.norm(sun)), 0, 1) ** .8 * 230 + 15
subprocess.run(['magick', '-size', f'{big}x{big}', '-depth', '8', 'gray:-', '-resize', '1000x1000', sys.argv[1]], input=view.astype(np.uint8).tobytes(), check=True) if len(sys.argv) > 1 else None
