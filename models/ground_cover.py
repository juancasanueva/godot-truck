# Blender payload: trims scanned rocks and plants for the game, and makes grass tufts. Send kit.py first.
clear()


def scan(folder, only_=None):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=RAW + folder + '/' + folder + '_' + ('2k' if folder != 'x' else '') + '.gltf')
    made = sorted([o for o in bpy.data.objects if o not in before and o.type == 'MESH'], key=name_of)
    return [o for i, o in enumerate(made) if only_ is None or i in only_]


def name_of(o):
    return o.name


def settle(o, name, faces, sink=.12, size=None):
    """Applies the scan's transform, cuts its triangles, and puts the origin just above its base."""
    for m in list(o.modifiers):
        o.modifiers.remove(m)
    me = o.data
    me.transform(o.matrix_world)
    o.parent = None
    o.matrix_world = Matrix()
    count_ = sum(len(p.vertices) - 2 for p in me.polygons)
    if count_ > faces:
        d = o.modifiers.new('d', 'DECIMATE')
        d.ratio = faces / count_
        dg = bpy.context.evaluated_depsgraph_get()
        o.data = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
        o.modifiers.clear()
        me = o.data
    xs, ys, zs = zip(*[v.co for v in me.vertices])
    mid = Vector(((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, min(zs) + (max(zs) - min(zs)) * sink))
    k = size / max(max(xs) - min(xs), max(ys) - min(ys)) if size else 1.
    me.transform(Matrix.Scale(k, 4) @ Matrix.Translation(-mid))
    o.name = me.name = name
    return o


grey = [settle(o, 'Grey%d' % i, 2600) for i, o in enumerate(scan('rock_moss_set_02'))]
warm = [settle(o, 'Warm%d' % i, 3200) for i, o in enumerate(scan('rock_moss_set_01'))]
boulder = [settle(o, 'Boulder', 9000, .08) for o in scan('boulder_01')]
cliff = [settle(o, 'Cliff', 9000, .04) for o in scan('rock_face_02')]
stump = [settle(o, 'Stump', 6000, .05) for o in scan('tree_stump_01')]
for name, group in (('grey', grey), ('warm', warm), ('boulder', boulder), ('cliff', cliff), ('stump', stump)):
    export(group, 'scenery/rocks/' + name + '.glb')
fern = [settle(o, 'Fern%d' % i, 1200, .02) for i, o in enumerate(scan('fern_02'))]
yellow = [settle(o, 'Dandelion%d' % i, 1500, .02) for i, o in enumerate(scan('dandelion_01', (1, 3, 4)))]
violet = [settle(o, 'Periwinkle%d' % i, 1100, .0) for i, o in enumerate(scan('periwinkle_plant', (1, 2, 4)))]
for name, group in (('fern', fern), ('dandelion', yellow), ('periwinkle', violet)):
    export(group, 'scenery/plants/' + name + '.glb')
print(count(grey + warm + boulder + cliff + stump + fern + yellow + violet))


def tuft(name, blades, high, spread, seed, seeds=0):
    """Curved blades. Vertex colour is (sway, openness, tint); uv.y runs up each blade."""
    r = random.Random(seed)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new('UVMap')
    shade = bm.verts.layers.float_color.new('Color')
    for i in range(blades + seeds):
        stalk = i >= blades
        a, d = r.uniform(0, tau), spread * r.random() ** .6
        root = Vector((d * cos(a), d * sin(a), -.02))
        b = a + r.uniform(-1.1, 1.1)
        out = Vector((cos(b), sin(b), 0))
        side = Vector((-sin(b), cos(b), 0))
        turn = r.uniform(-.7, .7)
        side = (side * cos(turn) + out * sin(turn)).normalized()
        h = high * r.uniform(.55, 1.1) * (1.55 if stalk else 1.)
        bend = h * r.uniform(.12, .75) * (.45 if stalk else 1.)
        w = r.uniform(.0042, .0080) * (high / .2) ** .35 * (.45 if stalk else 1.)
        tint = r.random()
        rows = []
        for k, f in enumerate((0, .40, .74, 1.)):
            p = root + out * bend * f ** 2 + Vector((0, 0, h * (f - .22 * bend / h * f ** 2.4)))
            half_ = w * (1. - .30 * f) if k < 3 else 0
            rows.append([(p - side * half_, 0., f), (p + side * half_, 1., f)] if k < 3 else [(p, .5, 1.)])
        vs = []
        for row in rows:
            line = []
            for p, u, f in row:
                v = bm.verts.new(p)
                v[shade] = (f * f, .25 + .75 * f, tint, 1)
                line.append((v, (u, f)))
            vs.append(line)
        for a_, b_ in zip(vs, vs[1:]):
            q = [a_[0], a_[1], b_[1], b_[0]] if len(b_) == 2 else [a_[0], a_[1], b_[0]]
            f = bm.faces.new([v for v, c in q])
            for loop, (v, c) in zip(f.loops, q):
                loop[uv].uv = c
        if stalk:
            # A seed head: three crossed slivers at the tip.
            tip = rows[-1][0][0]
            for j in range(3):
                e = Vector((cos(j * 1.05), sin(j * 1.05), 0)) * .0085
                q = [bm.verts.new(p) for p in (tip + Vector((0, 0, -.055)), tip - Vector((0, 0, .025)) + e, tip + Vector((0, 0, .02)), tip - Vector((0, 0, .025)) - e)]
                for v in q:
                    v[shade] = (1, 1, 2., 1)
                f = bm.faces.new(q)
                for loop, c in zip(f.loops, ((.5, 1), (1, 1), (.5, 1), (0, 1))):
                    loop[uv].uv = c
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(fresh('grass'))
    me.shade_smooth()
    # Blades are lit mostly like the ground they stand on.
    me.normals_split_custom_set([(me.vertices[l.vertex_index].normal * .25 + Vector((0, 0, 1))).normalized() for l in me.loops])
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return o


tufts = [tuft('Short', 20, .13, .13, 1), tuft('Meadow', 20, .24, .15, 2, 2), tuft('Tall', 18, .40, .15, 3, 5), tuft('Lawn', 34, .10, .30, 4)]
export(tufts, 'scenery/plants/grass.glb')
print(count(tufts))
