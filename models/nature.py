# Blender payload: bakes spruce boughs to cards and grows spruces from them. Send kit.py first;
# source/boughs.glb comes from boughs.py.
clear()
FIR = 'fir_sapling_medium/textures/fir_sapling_medium_'
bpy.ops.import_scene.gltf(filepath=RAW + 'boughs.glb')
SHEET = 5.2


def cell(k, side):
    """Where spray k starts on the sheet: its root, for the view from above or from the side."""
    x = -SHEET / 2 + .05 + (k % 2) * 2.55
    return (x, SHEET / 2 - 3.8 - .25 - (k // 2) * .7) if side else (x, SHEET / 2 - .95 - (k // 2) * 1.9)


def flat_material(name, stem, kind):
    """Emits the photographed colour, or the normal as the camera sees it."""
    m = fresh(name + kind)
    t = m.node_tree
    out = t.nodes.new('ShaderNodeOutputMaterial')
    e = t.nodes.new('ShaderNodeEmission')
    t.links.new(e.outputs[0], out.inputs[0])
    if kind == 'color':
        n = t.nodes.new('ShaderNodeTexImage')
        n.image = bpy.data.images.load(RAW + stem + 'diff_1k.jpg', check_existing=True)
        t.links.new(n.outputs[0], e.inputs[0])
    else:
        g = t.nodes.new('ShaderNodeNewGeometry')
        v = t.nodes.new('ShaderNodeVectorMath')
        v.operation = 'MULTIPLY_ADD'
        t.links.new(g.outputs['Normal'], v.inputs[0])
        v.inputs[1].default_value = v.inputs[2].default_value = (.5, .5, .5)
        t.links.new(v.outputs[0], e.inputs[0])
    return m


s = bpy.context.scene
s.render.engine = 'CYCLES'
s.cycles.samples = 24
s.cycles.use_denoising = False
s.cycles.max_bounces = 0
s.cycles.transparent_max_bounces = 4
s.render.film_transparent = True
s.view_settings.view_transform = 'Standard'
s.render.image_settings.file_format = 'PNG'
s.render.image_settings.color_mode = 'RGBA'
s.render.filter_size = 1.2


def camera(width, height, x, y):
    c = bpy.data.objects.new('cam', bpy.data.cameras.new('cam'))
    bpy.context.collection.objects.link(c)
    c.data.type = 'ORTHO'
    c.data.ortho_scale = max(width, height)
    c.location = (x, y, 30)
    c.data.clip_end = 100
    s.camera = c
    return c


def snap(path, w, h, raw=False):
    s.render.resolution_x, s.render.resolution_y = w, h
    s.render.resolution_percentage = 100
    s.view_settings.view_transform = 'Raw' if raw else 'Standard'
    s.render.filepath = path
    bpy.ops.render.render(write_still=True)


# --- Card sheet: each spray from above on the left, from the side on the right. -------------------
# A spray is several scanned boughs: (bough, scale, distance out, yaw, roll).
SPRAYS = (
    ((0, 1., 0., 0, 0), (2, .80, .30, 30, 20), (4, .84, .30, -31, -20), (5, .84, .72, 40, 14), (3, .62, .78, -40, -14), (5, .72, 1.12, 32, 0), (4, .50, 1.18, -32, 8), (2, .52, .10, 46, 0), (5, .70, .12, -48, 0)),
    ((1, 1., 0., 0, 0), (4, .82, .24, 34, 16), (2, .74, .32, -30, -20), (5, .92, .62, 42, 0), (5, .86, .70, -44, 10), (3, .52, 1.02, 30, 0), (4, .46, 1.10, -28, 0), (3, .52, .08, -52, 0)),
    ((2, 1., 0., 0, 0), (3, .74, .22, 36, 20), (4, .78, .26, -34, -16), (5, .78, .60, 42, 0), (5, .80, .62, -40, 0), (4, .50, .90, 26, 0), (5, .6, .95, -28, 0)),
    ((4, .92, 0., 0, 0), (5, .92, .14, 40, 20), (3, .60, .20, -38, -14), (5, .70, .50, 38, 0), (4, .52, .52, -36, 0), (5, .50, .82, 14, 0)),
)
for k in range(6):
    bpy.data.objects['bough%d' % k].hide_render = True
shapes = {}
sheet = []
for row, spray in enumerate(SPRAYS):
    pts = []
    for k, size, out, yaw, roll in spray:
        o = bpy.data.objects['bough%d' % k]
        # glTF import turns +y up into +z up: root at the origin, along +x.
        drop = -.05 - .12 * min(out, 1.) if out else 0.
        place = Matrix.Translation((out, 0, drop)) @ Matrix.Rotation(radians(yaw), 4, 'Z') @ Matrix.Rotation(radians(roll), 4, 'X') @ Matrix.Scale(size * .88, 4) @ o.matrix_world
        pts += [place @ v.co for v in list(o.data.vertices)[::3]]
        for side in (0, 1):
            n = bpy.data.objects.new('cell', o.data)
            bpy.context.collection.objects.link(n)
            turn = Matrix.Rotation(-pi / 2, 4, 'X') if side else Matrix()
            n.matrix_world = Matrix.Translation((*cell(row, side), 0)) @ turn @ place
            sheet.append(n)
    span = max(p.x for p in pts)
    slices = [[] for i in range(8)]
    for p in pts:
        slices[min(int(max(p.x, 0) / span * 8), 7)].append(p.z)
    shapes[row] = (span, [round(sum(c) / len(c), 3) if c else 0. for c in slices], round(max(abs(p.y) for p in pts), 2))
camera(SHEET, SHEET, 0, 0)
stems = {'needles': FIR + 'twigs_', 'wood': FIR + 'branches_'}
for kind in ('color', 'normal'):
    for me in {n.data for n in sheet}:
        for i, slot in enumerate(list(me.materials)):
            word = 'wood' if 'wood' in slot.name else 'needles'
            me.materials[i] = flat_material(word, stems[word], kind)
    snap(REPO + 'models/source/bough_' + kind + '.png', 2048, 2048, kind == 'normal')
print(shapes)

for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)


# --- Trees ----------------------------------------------------------------------------------------
def grow(name, height, reach, first, gap, around, girth, seed, dead=0, needles=True):
    """A spruce: trunk, dead stubs low down, then whorls of sprays. Vertex colour is
    (sway, openness, tint)."""
    r = random.Random(seed)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new('UVMap')
    paint_ = bm.verts.layers.float_color.new('Color')
    soft = {}
    lean = [(r.uniform(-1, 1), r.uniform(-1, 1)) for i in range(4)]

    def spine(h):
        f = h / height
        return Vector((.018 * height * sin(2.2 * f + lean[0][0] * 3) * f + .05 * lean[1][0] * sin(7 * f), .018 * height * sin(1.9 * f + lean[0][1] * 3) * f, h))

    def thick(h):
        f = h / height
        return girth * ((1 - f) ** .85 * .97 + .03) + girth * .55 * 2.718 ** (-h / (girth * 1.6))

    def tube(points, radii, sides, run, sway):
        rows = []
        for p, q in zip(points, radii):
            rows.append([bm.verts.new(p + Vector((q * cos(tau * i / sides), q * sin(tau * i / sides), 0)) * (1 + .10 * sin(3 * tau * i / sides + p.z * 1.3))) for i in range(sides)])
        for k, row in enumerate(rows):
            for v in row:
                v[paint_] = (sway * k / len(rows), .75, .5, 1)
        length = 0.
        for k in range(len(rows) - 1):
            step = (points[k + 1] - points[k]).length
            for i in range(sides):
                j = (i + 1) % sides
                f = bm.faces.new((rows[k][i], rows[k][j], rows[k + 1][j], rows[k + 1][i]))
                f.material_index = 0
                for loop, c in zip(f.loops, ((i, length), (i + 1, length), (i + 1, length + step), (i, length + step))):
                    loop[uv].uv = (c[0] / sides * run, c[1] * .7)
            length += step

    hs = [-.35, 0, .12, .3, .6] + [.6 + (height * .985 - .6) * (i + 1) / 12 for i in range(12)]
    tube([spine(max(h, 0)) + Vector((0, 0, min(h, 0))) for h in hs], [thick(max(h, 0)) for h in hs], 10, max(round(girth * 9), 1), .25)
    for i in range(dead):
        h = r.uniform(.8, first + .8 if needles else height * .93)
        a = r.uniform(0, tau)
        l = r.uniform(.25, .9) * (1 if needles else 1.3 * (1 - h / height) + .3)
        d = Vector((cos(a), sin(a), r.uniform(-.35, .05)))
        p = spine(h)
        tube([p, p + d * l * .5, p + d * l + Vector((0, 0, -.12 * l))], [.022, .014, .004], 4, 1, .1)

    def card(k, place, scale, crown, tint):
        span, sag, wide = shapes[k]
        cx, cy = cell(k, 0)
        cols = [span * i / 6 for i in range(7)]
        grid = []
        for x in cols:
            f = x / span
            z = sag[min(int(f * 8), 7)] + .05
            row = []
            for y in (-.92, 0., .92):
                v = bm.verts.new(place @ Vector((x * scale, y * scale, (z - (.17 * f if y else 0.)) * scale)))
                v[paint_] = (.25 + .75 * f, .30 + .70 * f ** .8 * crown, tint, 1)
                row.append(((x, y), v))
            grid.append(row)
        for a, b in zip(grid, grid[1:]):
            for i in range(2):
                f = bm.faces.new((a[i][1], b[i][1], b[i + 1][1], a[i + 1][1]))
                f.material_index = 1
                for loop, c in zip(f.loops, (a[i][0], b[i][0], b[i + 1][0], a[i + 1][0])):
                    loop[uv].uv = ((cx + c[0]) / SHEET + .5, (cy + c[1]) / SHEET + .5)
        cx, cy = cell(k, 1)
        q = [(0, -.45), (span, -.45), (span, .22), (0, .22)]
        vs = []
        for x, z in q:
            v = bm.verts.new(place @ Vector((x * scale, 0, z * scale)))
            v[paint_] = (.25 + .75 * x / span, .30 + .70 * (x / span) * crown, tint, 1)
            vs.append(v)
        f = bm.faces.new(vs)
        f.material_index = 1
        for loop, c in zip(f.loops, q):
            loop[uv].uv = ((cx + c[0]) / SHEET + .5, (cy + c[1]) / SHEET + .5)

    if needles:
        h = first
        turn = r.uniform(0, tau)
        while h < height * .975:
            f = (h - first) / (height - first)
            length = reach * ((1 - f) ** .82 * (.86 + .14 * min(f * 8, 1)) + .05)
            n = max(int(around * (1 - .35 * f) + .5), 3)
            for i in range(n):
                a = turn + tau * (i + r.uniform(-.28, .28)) / n
                l = length * r.uniform(.74, 1.12)
                pitch = -24 + 52 * f + r.uniform(-7, 7)
                at = spine(h + r.uniform(-.4, .4) * gap)
                place = Matrix.Translation(at) @ Matrix.Rotation(a, 4, 'Z') @ Matrix.Rotation(radians(-pitch), 4, 'Y') @ Matrix.Rotation(radians(r.uniform(-14, 14)), 4, 'X')
                k = r.choice((0, 1, 2)) if l > 1. else r.choice((1, 2, 3))
                card(k, place, l / shapes[k][0], .55 + .45 * f, r.random())
            turn += 2.4
            h += gap * (1 - .45 * f)
        for i in range(2):
            place = Matrix.Translation(spine(height * .965)) @ Matrix.Rotation(pi / 2 * i, 4, 'Z') @ Matrix.Rotation(radians(-88), 4, 'Y')
            card(3, place, height * .034 / shapes[3][0], 1., .5)
    me = bpy.data.meshes.new(name)
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    me.materials.append(BARK)
    me.materials.append(NEEDLES)
    me.color_attributes.active_color_index = 0
    me.shade_smooth()
    # Foliage is lit as one soft crown: normals point out of the tree, tilted by their card.
    normals = []
    for f in me.polygons:
        for li in f.loop_indices:
            v = me.vertices[me.loops[li].vertex_index]
            if f.material_index == 0:
                normals.append(v.normal.copy())
            else:
                out = Vector((v.co.x, v.co.y, 0))
                out = out.normalized() if out.length > .05 else Vector((0, 0, 1))
                up = v.normal if v.normal.z >= 0 else -v.normal
                normals.append((out * .75 + Vector((0, 0, .55)) + up * .45).normalized())
    me.normals_split_custom_set(normals)
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return o


BARK = fresh('bark')
NEEDLES = fresh('needles')
trees = [
    grow('SpruceTall', 15.5, 2.95, 1.5, .44, 6, .20, 3, 8),
    grow('SpruceMid', 10.2, 2.5, .55, .38, 6, .145, 8, 3),
    grow('SpruceYoung', 4.4, 1.25, .42, .25, 6, .060, 14),
    grow('SpruceOld', 18.5, 2.5, 5.2, .46, 6, .235, 21, 26),
    grow('Snag', 8.5, 0, 0, 1, 1, .17, 33, 34, False),
]
export(trees, 'scenery/trees/trees.glb')
print(count(trees))


# --- The same trees from far away: colour and normal seen from two sides. -------------------------
def distant(kind):
    for m, picture in ((BARK, 'pine_bark/pine_bark_diff_2k.jpg'), (NEEDLES, 'bough_color.png')):
        t = m.node_tree
        t.nodes.clear()
        out = t.nodes.new('ShaderNodeOutputMaterial')
        e = t.nodes.new('ShaderNodeEmission')
        i = t.nodes.new('ShaderNodeTexImage')
        i.image = bpy.data.images.load(RAW + picture, check_existing=True)
        if kind == 'color':
            a = t.nodes.new('ShaderNodeAttribute')
            a.attribute_name = 'Color'
            c = t.nodes.new('ShaderNodeSeparateColor')
            t.links.new(a.outputs['Color'], c.inputs[0])
            t.links.new(blend(t, 1., i.outputs[0], calc(t, 'POWER', c.outputs[1], 1.2), 'MULTIPLY'), e.inputs[0])
        else:
            g = t.nodes.new('ShaderNodeNewGeometry')
            q = t.nodes.new('ShaderNodeVectorTransform')
            q.vector_type = 'NORMAL'
            q.convert_from, q.convert_to = 'WORLD', 'CAMERA'
            t.links.new(g.outputs['Normal'], q.inputs[0])
            v = t.nodes.new('ShaderNodeVectorMath')
            v.operation = 'MULTIPLY_ADD'
            t.links.new(q.outputs[0], v.inputs[0])
            v.inputs[1].default_value = (.5, .5, -.5)
            v.inputs[2].default_value = (.5, .5, .5)
            t.links.new(v.outputs[0], e.inputs[0])
        if m == NEEDLES:
            x = t.nodes.new('ShaderNodeMixShader')
            t.links.new(calc(t, 'GREATER_THAN', i.outputs[1], .35), x.inputs[0])
            t.links.new(t.nodes.new('ShaderNodeBsdfTransparent').outputs[0], x.inputs[1])
            t.links.new(e.outputs[0], x.inputs[2])
            t.links.new(x.outputs[0], out.inputs[0])
        else:
            t.links.new(e.outputs[0], out.inputs[0])


s.cycles.transparent_max_bounces = 64
s.cycles.samples = 12
# Eight cells of 1 x 2 on a square sheet. The printed size is the metres one cell covers in width;
# the ground is at 3 % of its height.
for o in trees:
    o.hide_render = True
for i, o in enumerate(trees[:4]):
    wide = max(hypot(v.co.x, v.co.y) for v in o.data.vertices) * 2
    high = max(v.co.z for v in o.data.vertices)
    k = min(1.92 / high, .98 / wide)
    print(o.name, 'cell width', round(1 / k, 3))
    for turn in (0, 1):
        n = bpy.data.objects.new('far', o.data)
        bpy.context.collection.objects.link(n)
        n.matrix_world = Matrix.Translation((-1.5 + i, 200, 2. - 2 * turn - 2 + .06)) @ Matrix.Rotation(turn * pi / 2, 4, 'Z') @ Matrix.Scale(k, 4)
c = camera(4, 4, 0, 0)
c.location = (0, 190, 0)
c.rotation_euler = (pi / 2, 0, 0)
for kind in ('color', 'normal'):
    distant(kind)
    snap(RAW + 'far_' + kind + '.png', 2048, 2048, kind == 'normal')
