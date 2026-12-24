# Blender payload: a Valais Blackneck goat. Send kit.py first.
# Its coat, colours and movements are made by the shaders in cargo/; this file gives the shape and, as vertex
# colours, how long the hair is (red, in decimetres), what a part is made of (green: 0 coat, .25 horn, .5 hoof,
# .75 eye, .9 strap, .95 brass, 1 skin) and how far along a horn a point lies (blue).
clear()
FLOOR = -.33


def ball(parts, at, size, turn=0.):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.)
    bmesh.ops.transform(bm, matrix=Matrix.Translation(at) @ Matrix.Rotation(-turn, 4, 'Y') @ Matrix.Diagonal((*size, 1.)), verts=bm.verts)
    parts.append(raw_object(bm))


def limb(parts, points):
    """A chain of (x, y, z, radius)."""
    for a, b in zip(points, points[1:]):
        bm = bmesh.new()
        place, length = aim(a[:3], b[:3])
        bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=a[3], radius2=b[3], depth=length)
        bmesh.ops.transform(bm, matrix=place, verts=bm.verts)
        parts.append(raw_object(bm))
    for p in points:
        ball(parts, p[:3], (p[3], p[3], p[3]))


def merge(parts, voxel, smooth, faces):
    only(parts[0])
    for o in parts:
        o.select_set(True)
    bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    r = o.modifiers.new('r', 'REMESH')
    r.mode = 'VOXEL'
    r.voxel_size = voxel
    s = o.modifiers.new('s', 'SMOOTH')
    s.factor = .5
    s.iterations = smooth
    dg = bpy.context.evaluated_depsgraph_get()
    n = len(o.evaluated_get(dg).data.polygons) * 2
    d = o.modifiers.new('d', 'DECIMATE')
    d.ratio = min(1., faces / n)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    bpy.data.objects.remove(o, do_unlink=True)
    me.shade_smooth()
    n = bpy.data.objects.new('part', me)
    bpy.context.collection.objects.link(n)
    return n


def step(a, b, x):
    f = min(max((x - a) / (b - a), 0.), 1.)
    return f * f * (3. - 2. * f)


parts = []
ball(parts, (-.02, 0, .165), (.34, .135, .165))
ball(parts, (.19, 0, .185), (.165, .118, .180), .15)
ball(parts, (-.27, 0, .195), (.165, .118, .150))
ball(parts, (.02, 0, .290), (.30, .055, .062))
limb(parts, [(.24, 0, .245, .125), (.36, 0, .37, .088), (.455, 0, .49, .066)])
ball(parts, (.500, 0, .535), (.092, .056, .066), -.45)
limb(parts, [(.53, 0, .525, .052), (.60, 0, .482, .041), (.665, 0, .443, .034)])
limb(parts, [(.50, 0, .490, .036), (.63, 0, .432, .026)])
for s_ in (-1, 1):
    limb(parts, [(.215, s_ * .075, .12, .070), (.205, s_ * .080, .00, .046), (.215, s_ * .080, -.115, .033), (.210, s_ * .080, -.20, .023), (.212, s_ * .080, -.275, .027), (.225, s_ * .080, -.302, .028)])
    limb(parts, [(-.29, s_ * .070, .13, .095), (-.255, s_ * .085, .00, .062), (-.330, s_ * .085, -.085, .036), (-.345, s_ * .085, -.115, .033), (-.325, s_ * .085, -.215, .023), (-.318, s_ * .085, -.275, .027), (-.305, s_ * .085, -.302, .028)])
limb(parts, [(-.40, 0, .275, .030), (-.455, 0, .315, .024), (-.475, 0, .37, .014)])
body = merge(parts, .011, 7, 3400)

parts = []
for s_ in (-1, 1):
    limb(parts, [(.468, s_ * .045, .545, .015), (.455, s_ * .100, .548, .028), (.445, s_ * .165, .526, .021), (.438, s_ * .205, .506, .008)])
ears = merge(parts, .0075, 3, 420)
for v in ears.data.vertices:
    v.co.x = .455 + (v.co.x - .455) * .55


def coat(p, n):
    """How long the hair is. Short on the face and the shins, and a skirt along the flanks."""
    x, y, z = p
    neck = (x - .30) * .62 + (z - .30) * .78
    long = .070 + .018 * step(.10, -.02, z)
    long = long * (1. - step(.20, .27, neck)) + .010 * step(.20, .27, neck)
    # A fringe between the horns, and the beard.
    long += .040 * step(.05, .02, abs(y)) * step(.585, .600, z) * step(.55, .50, x)
    long += .070 * step(.030, .012, abs(y)) * step(-.2, -.7, n.z) * step(.52, .56, x) * step(.645, .62, x) * step(.46, .44, z)
    shin = step(-.02, -.11, z)
    long = long * (1. - shin) + .014 * shin
    if x < -.42 and z > .24:
        long = .050
    hoof = step(-.285, -.292, z)
    nose = step(.672, .684, x)
    return (long * (1. - hoof) * (1. - nose) / .1, .5 if hoof > .5 else (1. if nose > .5 else 0.), 0.)


def paint(o, fixed=None):
    """Writes the vertex colours: the coat by place, or one value for all."""
    a = o.data.color_attributes.new('Color', 'FLOAT_COLOR', 'POINT')
    for v, d in zip(o.data.vertices, a.data):
        d.color = (*(fixed or coat(v.co, v.normal)), 1.)
    o.data.color_attributes.active_color = a


paint(body)
paint(ears, (.10, 0., 0.))

hard = []


def sweep(points, sides):
    """A horn: rings along a curve, a little flattened."""
    bm = bmesh.new()
    rings = []
    for k, p in enumerate(points):
        p = Vector(p)
        way = (Vector(points[min(k + 1, len(points) - 1)]) - Vector(points[max(k - 1, 0)])).normalized()
        q = way.to_track_quat('Z', 'Y').to_matrix()
        f = k / (len(points) - 1)
        r = .0185 * (1. - f) ** .62 + .0022 + .0011 * sin(f * 95.) * (1. - f)
        rings.append([bm.verts.new(p + q @ Vector((r * 1.25 * cos(tau * i / sides), r * .85 * sin(tau * i / sides), 0))) for i in range(sides)])
    for p, q in zip(rings, rings[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            bm.faces.new((p[i], p[j], q[j], q[i]))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = raw_object(bm)
    o.data.shade_smooth()
    n = len(points) - 1
    paint(o, (0., .25, 0.))
    for v, d in zip(o.data.vertices, o.data.color_attributes['Color'].data):
        d.color = (0., .25, (v.index // sides) / n, 1.)
    hard.append(o)


for s_ in (-1, 1):
    curve = []
    for k in range(27):
        f = k / 26
        a = .55 + 1.75 * f
        curve.append((.492 - .235 * (1. - cos(a)) + .035, s_ * (.024 + .115 * f ** 1.4), .578 + .205 * (sin(a) - sin(.55)) * 1.9 * (1. - .34 * f)))
    sweep(curve, 12)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=.0125)
    o = raw_object(bm)
    o.data.transform(Matrix.Translation((.548, s_ * .044, .548)))
    o.data.shade_smooth()
    paint(o, (0., .75, 0.))
    hard.append(o)


# A strap round the neck with a bell on it.
tilt = Matrix.Translation((.335, 0, .345)) @ Matrix.Rotation(radians(38), 4, 'Y')
bm = bmesh.new()
rings = []
for r, z in ((.126, -.017), (.131, -.015), (.131, .015), (.126, .017)):
    rings.append([bm.verts.new(tilt @ Vector((r * 1.12 * cos(tau * i / 36), r * .92 * sin(tau * i / 36), z))) for i in range(36)])
for p, q in zip(rings, rings[1:]):
    for i in range(36):
        bm.faces.new((p[i], p[(i + 1) % 36], q[(i + 1) % 36], q[i]))
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
o = raw_object(bm)
paint(o, (0., .9, 0.))
hard.append(o)
bm = bmesh.new()
rings = []
for r, z in ((.004, .052), (.022, .050), (.031, .040), (.036, .010), (.043, -.030), (.047, -.036), (.043, -.036), (.034, .008)):
    rings.append([bm.verts.new((r * cos(tau * i / 20), r * .78 * sin(tau * i / 20), z)) for i in range(20)])
for p, q in zip(rings, rings[1:]):
    for i in range(20):
        bm.faces.new((p[i], p[(i + 1) % 20], q[(i + 1) % 20], q[i]))
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
o = raw_object(bm)
o.data.transform(Matrix.Translation((.440, 0, .195)))
o.data.shade_smooth()
paint(o, (0., .95, 0.))
hard.append(o)


def fuse(items, name):
    only(items[0])
    for o in items:
        o.select_set(True)
    bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = o.data.name = name
    o.data.materials.clear()
    unwrap(o, .003)
    return o


made = [fuse([body, ears], 'Coat'), fuse(hard, 'Horns')]
for o in made:
    print(o.name, [round(d, 3) for d in o.dimensions], [round(min(v.co[k] for v in o.data.vertices), 3) for k in range(3)])
print(count(made))
for other in bpy.context.selected_objects:
    other.select_set(False)
for o in made:
    o.select_set(True)
bpy.ops.export_scene.gltf(filepath=REPO + 'cargo/goat.glb', export_format='GLB', use_selection=True, export_apply=True, export_yup=True, export_materials='PLACEHOLDER',
                          export_animations=False, export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True)
