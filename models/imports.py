"""Writes import settings: compressed textures with mipmaps, and no automatic LODs for cards.
With file names (from the repository root) it only writes those."""
import glob
import os
import sys

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
TEXTURE = '''[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://%s"

[params]

compress/mode=2
compress/high_quality=%s
compress/normal_map=%d
mipmaps/generate=true
detect_3d/compress_to=0
'''
SCENE = '''[remap]

importer="scene"
importer_version=1
type="PackedScene"

[deps]

source_file="res://%s"

[params]

meshes/ensure_tangents=%s
meshes/generate_lods=%s
meshes/create_shadow_meshes=true
animation/import=false
'''
only = set(sys.argv[1:])
kept = [f for kind in ('webp', 'glb') for f in glob.glob('*/**/*.' + kind, recursive=True) if not f.startswith('models/') and not (kind == 'webp' and f.startswith('docs/'))]
if only - set(kept):
    sys.exit('no such texture or model: ' + ', '.join(sorted(only - set(kept))))
for f in glob.glob('*/**/*.webp', recursive=True):
    if f.startswith(('models/', 'docs/')) or only and f not in only:
        continue
    normal = f.endswith(('_normal.webp', '_nor_gl.webp')) and 'trees/' not in f
    open(f + '.import', 'w').write(TEXTURE % (f, 'true', 1 if normal else 2))
for f in glob.glob('*/**/*.glb', recursive=True):
    if f.startswith('models/') or only and f not in only:
        continue
    cards = any(k in f for k in ('trees.glb', 'grass.glb', 'massif.glb', 'plants/'))
    open(f + '.import', 'w').write(SCENE % (f, 'false' if 'massif' in f or 'grass' in f else 'true', 'false' if cards else 'true'))
