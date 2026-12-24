# Blender payload: the village at the end of the road. Send kit.py first, then this file, then a line
# that calls make('Chalet') or another of the houses, one at a time.
# Every building faces -y, towards the road, and stands on z = 0 with a footing that reaches into the ground.
clear()


def block(group, m, at, size, bevel=.006, turn=None):
    """A box with a single chamfer, or none where nobody would see it."""
    return box(group, m, at, size, bevel if bevel > .0055 else 0., turn, None, 1)


def masonry(name, tint, scale=.42, light=0.):
    m = fresh(name)
    t = m.node_tree
    p = 'stacked_stone_wall/stacked_stone_wall_'
    grey = node(t, 'ShaderNodeHueSaturation', Saturation=.28, Value=1.5, Color=photo(t, p + 'diff_2k.jpg', scale))
    color = blend(t, 1., grey.outputs[0], tint, 'MULTIPLY')
    color = blend(t, light, color, (.62, .58, .50))
    occ = node(t, 'ShaderNodeAmbientOcclusion', Distance=.3)
    occ.samples = 8
    color = blend(t, fade(t, occ.outputs['AO'], .9, .3, 0., .7), color, (.05, .042, .035))
    b = node(t, 'ShaderNodeBump', Strength=1., Distance=.03, Height=photo(t, p + 'disp_2k.jpg', scale, None, True))
    return finish_material(m, color, .9, 0., b.outputs[0], occ.outputs['AO'])


def plaster(name, color):
    """Lime wash: patchy, splashed at the foot, darker below ledges."""
    m = fresh(name)
    t = m.node_tree
    place = t.nodes.new('ShaderNodeSeparateXYZ')
    t.links.new(t.nodes.new('ShaderNodeNewGeometry').outputs['Position'], place.inputs[0])
    c = blend(t, fade(t, noise(t, .9, 6.), .35, .7, 0., .45), color, tuple(k * .80 for k in color))
    c = blend(t, fade(t, noise(t, 1., 5., .6, stretch=(9., 9., .7)), .52, .75, 0., .35), c, (.36, .32, .26))
    foot = calc(t, 'ADD', fade(t, place.outputs[2], 1.1, .1), calc(t, 'SUBTRACT', noise(t, 3., 6.), .5))
    c = blend(t, fade(t, foot, .35, 1., 0., .7), c, (.26, .21, .15))
    occ = node(t, 'ShaderNodeAmbientOcclusion', Distance=.5)
    occ.samples = 8
    c = blend(t, fade(t, occ.outputs['AO'], .9, .35, 0., .55), c, (.14, .115, .09))
    b = node(t, 'ShaderNodeBump', Strength=.5, Distance=.01, Height=noise(t, 14., 8., .65))
    return finish_material(m, c, .92, 0., b.outputs[0], occ.outputs['AO'])


def shingles(name, along, dark, pale, moss=.5):
    """Split larch, laid in rows; every row is a part, and is cut into shingles here."""
    m = fresh(name)
    t = m.node_tree
    at, rnd = parts_offset(t, 9.)
    x = t.nodes.new('ShaderNodeSeparateXYZ')
    t.links.new(at, x.inputs[0])
    u = calc(t, 'DIVIDE', x.outputs[{'x': 0, 'y': 1}[along]], .19)
    w = t.nodes.new('ShaderNodeTexWhiteNoise')
    w.noise_dimensions = '1D'
    t.links.new(calc(t, 'FLOOR', u), w.inputs['W'])
    own = w.outputs[0]
    gap = fade(t, calc(t, 'ABSOLUTE', calc(t, 'SUBTRACT', calc(t, 'FRACT', u), .5)), .43, .49)
    grain = noise(t, 1., 6., .6, stretch=(34., 6., 6.) if along == 'x' else (6., 34., 6.))
    c = blend(t, own, dark, pale)
    c = blend(t, fade(t, grain, .35, .7, 0., .5), c, tuple(k * .5 for k in dark))
    c = blend(t, calc(t, 'MULTIPLY', fade(t, noise(t, 1.1, 7., .65), .52, .68), moss), c, (.13, .15, .05))
    c = blend(t, gap, c, (.02, .017, .014))
    occ = node(t, 'ShaderNodeAmbientOcclusion', Distance=.12)
    occ.samples = 8
    c = blend(t, fade(t, occ.outputs['AO'], .9, .4, 0., .7), c, (.02, .017, .014))
    b = node(t, 'ShaderNodeBump', Strength=1., Distance=.016, Height=calc(t, 'SUBTRACT', calc(t, 'ADD', own, calc(t, 'MULTIPLY', grain, .4)), gap))
    return finish_material(m, c, .85, 0., b.outputs[0], occ.outputs['AO'])


rubble = masonry('Rubble', (.92, .90, .86))
white = plaster('White wash', (.78, .74, .66))
rose = plaster('Yellow wash', (.76, .62, .40))
larch = timber('Larch', (.62, .36, .20), .42, mud=.1)
upright = timber('Larch upright', (.56, .33, .19), .42, mud=.1, along='z')
deep = timber('Larch deep', (.60, .36, .21), .42, mud=.1, along='y')
pale = timber('Pale wood', (1.05, .96, .80), .42, mud=.1)
green = timber('Green shutters', (.8, .8, .8), .42, mud=.05, along='z', paint=(.045, .115, .070))
red = timber('Red shutters', (.8, .8, .8), .42, mud=.05, along='z', paint=(.30, .030, .018))
frame = plain('Window frames', (.70, .67, .58), .6, 0., .1, 40.)
iron = worn('Iron', (.05, .05, .055), .55, .6, .3, .5, .0, .1)
gold = plain('Gilding', (.75, .50, .13), .32, 1., .1, 30.)
ink = plain('Paint', (.030, .026, .024), .6, 0., .1, 40.)
river = plain('River stone', (.32, .31, .29), .9, 0., .35, 9.)
rows_x = shingles('Shingles x', 'x', (.115, .095, .080), (.30, .27, .235))
rows_y = shingles('Shingles y', 'y', (.115, .095, .080), (.30, .27, .235))
snout = shingles('Shingles spire', 'x', (.10, .065, .045), (.22, .15, .11), .25)

# What the game lights or colours itself: window panes and flowers.
extras = {}


def extra(group, o, color):
    paint(o, color)
    extras.setdefault(group, []).append(o)


def pane(group, at, w, h, turn):
    bm = bmesh.new()
    for x, z in ((-w / 2, 0), (w / 2, 0), (w / 2, h), (-w / 2, h)):
        bm.verts.new((x, 0, z))
    bm.faces.new(bm.verts)
    o = raw_object(bm)
    o.data.transform(Matrix.Translation(at) @ turn)
    extra(group + 'Panes', o, (luck.random(), luck.random(), 0))


def blooms(group, a, b):
    """Geraniums in a box from a to b."""
    a, b = Vector(a), Vector(b)
    n = int((b - a).length / .055)
    for i in range(n):
        for k in range(3):
            p = a.lerp(b, (i + luck.random()) / n) + Vector((0, luck.uniform(-.09, .07), luck.uniform(-.10, .16)))
            s = luck.uniform(.030, .055)
            bm = bmesh.new()
            bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1.)
            for v in bm.verts:
                v.co = p + v.co * s * luck.uniform(.8, 1.2)
            up = p.z - a.z > .02 and luck.random() < .75
            extra(group + 'Blooms', raw_object(bm), (luck.uniform(.45, .75), .015, .02) if up else (.035, luck.uniform(.09, .16), .02))


def facing(side):
    """The turn of a wall that looks front, back, left or right."""
    return Matrix.Rotation({'front': 0., 'right': pi / 2, 'back': pi, 'left': -pi / 2}[side], 4, 'Z')


def window(group, at, w, h, side='front', shutter=None, box_=False, arch=False):
    """`at` is the middle of the sill, on the face of the wall."""
    turn = facing(side)
    put_ = Matrix.Translation(at) @ turn

    def on(x, y, z):
        return put_ @ Vector((x, y, z))
    pane(group, on(0, -.015, 0), w, h, turn)
    for x in (-w / 2, w / 2):
        block(group, frame, on(x, -.03, h / 2), (.075, .10, h + .07), .008, turn)
    for z in (0, h):
        block(group, frame, on(0, -.03, z), (w + .07, .10, .075), .008, turn)
    block(group, frame, on(0, -.03, h / 2), (.045, .06, h), .005, turn)
    block(group, frame, on(0, -.03, h * .60), (w, .06, .040), .005, turn)
    if shutter:
        for s in (-1, 1):
            x = s * (w * .5 + w * .25 + .07)
            for k in range(3):
                block(group, shutter, on(x + (k - 1) * w * .165, -.055, h / 2), (w * .155, .035, h + .02), .005, turn)
            for z in (h * .2, h * .8):
                block(group, shutter, on(x, -.085, z), (w * .46, .03, .085), .005, turn)
    if box_:
        block(group, larch, on(0, -.20, -.17), (w + .3, .24, .20), .008, turn)
        blooms(group, on(-w / 2 - .1, -.20, -.05), on(w / 2 + .1, -.20, -.05))


def door(group, at, w, h, m, side='front'):
    turn = facing(side)
    put_ = Matrix.Translation(at) @ turn
    n = 5
    for k in range(n):
        block(group, m, put_ @ Vector(((k - (n - 1) / 2) * w / n, -.02, h / 2)), (w / n - .008, .06, h), .006, turn)
    for z in (h * .18, h * .8):
        block(group, m, put_ @ Vector((0, -.065, z)), (w * .94, .035, .12), .006, turn)
    for x in (-w / 2 - .07, w / 2 + .07):
        block(group, upright, put_ @ Vector((x, -.03, h / 2)), (.14, .18, h), .01, turn)
    block(group, larch, put_ @ Vector((0, -.03, h + .08)), (w + .30, .20, .17), .01, turn)
    rod(group, iron, put_ @ Vector((w * .36, -.10, h * .46)), put_ @ Vector((w * .36, -.10, h * .54)), .014, sides=8)
    block(group, river, put_ @ Vector((0, -.35, -.05)), (w + .5, .7, .16), .03, turn)


def roof(group, half, ridge, eave, a, b, axis, over, m, step=.27, stones=False):
    """Two slopes from the ridge to `over` beyond the walls. The ridge runs along `axis` from a to b."""
    pitch = (ridge - eave) / half
    lean = atan2(pitch, 1.)
    length = hypot(half + over, (half + over) * pitch)
    turn = Matrix() if axis == 'x' else Matrix.Rotation(pi / 2, 4, 'Z')
    middle = (a + b) / 2
    for s in (-1, 1):
        def on(along, down, up):
            """A point on this slope, `down` metres from the ridge and `up` over the boards."""
            x = down * cos(lean) + up * sin(lean)
            z = ridge - down * sin(lean) + up * cos(lean)
            return turn @ Vector((along, s * x * (-1 if axis == 'x' else 1), z))
        tilt = turn @ Matrix.Rotation(lean * (s if axis == 'x' else -s), 4, 'X')
        # Boards under the shingles, then rows from the eave upwards, each lying on the one below.
        block(group, larch if axis == 'x' else deep, on(middle, length / 2, .04), (b - a - .06, length, .07), .006, tilt)
        n = int(length / step)
        for k in range(n + 1):
            down = length + .05 - k * length / n
            block(group, m, on(middle + luck.uniform(-.015, .015), max(down - .16, .10), .115), (b - a, .40, .026), 0.,
                turn @ Matrix.Rotation((lean - .075) * (s if axis == 'x' else -s), 4, 'X'))
        for x in (a + .02, b - .02):
            beam(group, larch, on(x, -.02, .02), on(x, length, .02), .05, .24, .008)
        if stones:
            for d in (length * .36, length * .74):
                rod(group, larch if axis == 'x' else deep, on(a + .1, d, .20), on(b - .1, d, .20), .055, .045, 8, 0.)
                x = a + .5
                while x < b - .4:
                    bm = bmesh.new()
                    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1.)
                    size = [luck.uniform(.11, .20) for _ in range(3)]
                    for v in bm.verts:
                        v.co = Vector((v.co.x * size[0] * 1.3, v.co.y * size[1], v.co.z * size[2] * .7)) * luck.uniform(.93, 1.07)
                    o = raw_object(bm)
                    o.matrix_world = Matrix.Translation(on(x, d - .16, .25)) @ Matrix.Rotation(luck.random() * 6., 4, 'Z')
                    keep(group, o, river, 0., angle=60.)
                    x += luck.uniform(.7, 1.3)
    for k in range(int((b - a) / .5)):
        x = a + (k + .5) * (b - a) / int((b - a) / .5)
        for s in (-1, 1):
            block(group, m, turn @ Vector((x, s * .085, ridge + .135)), ((b - a) / int((b - a) / .5) - .01, .24, .03), 0., turn @ Matrix.Rotation(-s * lean, 4, 'X'))


def boards(group, half, ridge, eave, z0, y, sign, axis='x', wide=.20, thick=.07):
    """A wall of boards that follows the slopes above the eaves. It stands at y (or x) and looks that way."""
    z = z0
    while z < ridge - .25:
        w = half if z + wide < eave else half * (ridge - z - wide * .8) / (ridge - eave)
        if w > .15:
            size = (w * 2, thick, wide - .006) if axis == 'x' else (thick, w * 2, wide - .006)
            at = (0, y + sign * luck.uniform(0, .008), z + wide / 2) if axis == 'x' else (y + sign * luck.uniform(0, .008), 0, z + wide / 2)
            block(group, larch if axis == 'x' else deep, at, size, .010)
        z += wide


def chimney(group, x, y, z0, z1, m):
    block(group, m, (x, y, (z0 + z1) / 2), (.62, .62, z1 - z0), .02)
    block(group, river, (x, y, z1 + .04), (.78, .78, .09), .015)
    for a in (-.24, .24):
        for b in (-.24, .24):
            block(group, m, (x + a, y + b, z1 + .20), (.12, .12, .26), .01)
    block(group, river, (x, y, z1 + .37), (.84, .84, .08), .015)


def firewood(group, a, b, y, z0, z1):
    x = a
    while x < b:
        z = z0
        while z < z1:
            r = luck.uniform(.055, .085)
            rod(group, deep if luck.random() < .6 else pale, (x + luck.uniform(-.02, .02), y - .22, z + r), (x + luck.uniform(-.02, .02), y + .22, z + r), r, sides=7, bevel=0.)
            z += r * 1.75
        x += .15


def chalet():
    g = 'Chalet'
    w, d = 4.2, 4.0
    base, eave, ridge = 2.55, 5.0, 7.7
    block(g, rubble, (0, 0, base / 2 - 1.0), (w * 2, d * 2, base + 2.0), .04)
    block(g, larch, (0, 0, base + .06), (w * 2 + .16, d * 2 + .16, .22), .02)
    for s in (-1, 1):
        boards(g, w, ridge, eave, base + .16, s * (d - .02), s)
        z = base + .16
        while z < eave:
            block(g, deep, (s * (w - .02 + luck.uniform(0, .008)), 0, z + .10), (.07, d * 2, .194), .010)
            z += .20
        # Beams that cross at the corners.
        for k in range(12):
            z = base + .26 + k * .20
            for e in (-1, 1):
                block(g, larch, (e * (w + .02), s * (d - .10), z), (.34, .13, .17), .02)
                block(g, deep, (e * (w - .10), s * (d + .02), z + .02), (.13, .34, .17), .02)
        for e in (-1, 1):
            beam(g, deep, (e * (w - .1), s * (d - .1), eave - .12), (e * (w - .1), s * (d + 1.15), eave - .12), .18, .22, .015)
    beam(g, deep, (0, -d - 1.35, ridge - .16), (0, d + .8, ridge - .16), .20, .24, .015)
    roof(g, w, ridge, eave, -d - .85, d + 1.45, 'y', .95, rows_y, stones=True)
    # Balcony over the whole front, on struts.
    f = -d
    for k in range(7):
        block(g, larch, (0, f - .12 - k * .165, base + .20), (w * 2 + .5, .155, .055), .006)
    for x in (-w, -w / 3, w / 3, w):
        beam(g, deep, (x, f, base + .08), (x, f - 1.22, base + .08), .14, .17, .012)
        beam(g, upright, (x, f - .02, base - .85), (x, f - .95, base + .02), .11, .11, .012)
        block(g, upright, (x, f - 1.17, base + .72), (.10, .10, 1.04), .012)
    for z in (base + .32, base + 1.20):
        block(g, larch, (0, f - 1.17, z), (w * 2 + .3, .07, .09), .01)
    n = 58
    for k in range(n):
        block(g, upright, (-w + (k + .5) * w * 2 / n, f - 1.17, base + .76), (.105, .028, .80), .004)
    block(g, larch, (0, f - 1.33, base + 1.10), (w * 2 - .6, .22, .19), .01)
    blooms(g, (-w + .4, f - 1.34, base + 1.22), (w - .4, f - 1.34, base + 1.22))
    for x in (-2.7, 2.7):
        window(g, (x, f - .03, 3.45), .85, 1.05, shutter=green)
    door(g, (0, f - .03, base + .22), .95, 1.95, green)
    window(g, (0, f - .03, 5.75), .75, .80, shutter=green)
    door(g, (-2.35, f, 0.), 1.15, 2.05, upright)
    for x in (.55, 2.55):
        window(g, (x, f, .95), .85, .95, shutter=green, box_=True)
    for s, side in ((-1, 'left'), (1, 'right')):
        for y in (-2., 1.6):
            window(g, (s * (w + .02), y, 3.40), .80, 1.0, side, green)
            window(g, (s * w, y, 1.0), .75, .85, side)
    chimney(g, 1.7, 1.2, 5.0, 8.0, rubble)
    # A bench by the door.
    block(g, larch, (.35, f - .42, .46), (1.7, .34, .06), .01)
    block(g, larch, (.35, f - .10, .78), (1.7, .05, .28), .01)
    for x in (-.35, 1.05):
        block(g, larch, (x, f - .40, .20), (.09, .30, .46), .01)


def house():
    g = 'House'
    w, d = 5.2, 3.6
    eave, ridge = 5.1, 7.9
    block(g, rubble, (0, 0, -.72), (w * 2 + .12, d * 2 + .12, 2.44), .04)
    block(g, rose, (0, 0, .5 + (eave - .5) / 2), (w * 2, d * 2, eave - .5), .03)
    for s in (-1, 1):
        prism(g, rose, [(-d, eave - .05), (d, eave - .05), (d * .42, eave + (ridge - eave) * .58), (-d * .42, eave + (ridge - eave) * .58)], s * w - .12 * s - .12, s * w - .12 * s + .12, .0, 'yz')
        z = eave + (ridge - eave) * .40
        while z < ridge - .2:
            k = d * (ridge - z - .16) / (ridge - eave)
            if k > .12:
                block(g, deep, (s * (w + .03), 0, z + .1), (.07, k * 2, .194), .010)
            z += .20
    roof(g, d, ridge, eave, -w - .95, w + .95, 'x', .85, rows_x)
    f = -d
    k = -w + .2
    while k < w:
        for s in (-1, 1):
            beam(g, deep, (k, s * d, eave - .06), (k, s * (d + .80), eave - .56), .12, .15, .01)
        k += .62
    for x in (-4.0, -1.35, 1.35, 4.0):
        window(g, (x, f, 3.35), .85, 1.15, shutter=red, box_=True)
    for x in (-3.9, 3.7):
        window(g, (x, f, 1.05), 1.0, 1.15, shutter=red, box_=x > 0)
    door(g, (0, f, .12), 1.25, 2.15, red)
    # A shop window and the sign over it.
    window(g, (-1.95, f, .95), 1.25, 1.25)
    for s, side in ((-1, 'left'), (1, 'right')):
        for y in (-1.6, 1.6):
            window(g, (s * w, y, 3.35), .80, 1.1, side, red)
            window(g, (s * w, y, 1.05), .80, 1.1, side, red)
        window(g, (s * (w + .06), 0, 6.15), .70, .75, side)
    block(g, larch, (0, f - .06, 2.80), (4.6, .07, .46), .012)
    cu = bpy.data.curves.new('t', 'FONT')
    cu.body = 'KÄSEREI'
    cu.size = .42
    cu.align_x = cu.align_y = 'CENTER'
    cu.space_character = 1.25
    cu.extrude = .008
    o = bpy.data.objects.new('t', cu)
    bpy.context.collection.objects.link(o)
    o.matrix_world = Matrix.Translation((0, f - .105, 2.79)) @ Matrix.Rotation(pi / 2, 4, 'X')
    bpy.context.view_layer.update()
    keep(g, o, gold, 0.)
    # A cheese on an iron arm.
    pipe(g, iron, [(2.05, f, 3.0), (2.05, f - .95, 3.0)], .018)
    pipe(g, iron, [(2.05, f, 2.65), (2.05, f - .45, 2.72), (2.05, f - .85, 3.0)], .012)
    lathe(g, gold, [(0, -.07), (.24, -.07), (.29, -.03), (.29, .03), (.24, .07), (0, .07)], (2.05, f - .62, 2.60), 'x', 28)
    for y in (-.74, -.50):
        rod(g, iron, (2.05, f + y, 2.8), (2.05, f + y, 3.0), .006, sides=6, bevel=0.)
    chimney(g, -2.6, .9, 6.2, 8.5, rose)
    chimney(g, 3.1, .7, 6.4, 8.4, rose)
    firewood(g, 2.75, 5.1, f - .24, -.05, .85)


def church():
    g = 'Church'
    w, l, eave, ridge = 3.4, 6.4, 5.4, 10.4
    y0 = 1.6
    block(g, white, (0, y0 + l, eave / 2 - 1.), (w * 2, l * 2, eave + 2.), .03)
    for y in (y0 + .12, y0 + l * 2 - .12):
        prism(g, white, [(-w, eave - .02), (w, eave - .02), (0, ridge - .02)], y - .12, y + .12, 0., 'xz')
    roof(g, w, ridge, eave, y0 - .35, y0 + l * 2 + .45, 'y', .55, rows_y)
    for s, side in ((-1, 'left'), (1, 'right')):
        for k in range(3):
            y = y0 + 2.6 + k * 3.6
            window(g, (s * w, y, 1.7), .85, 2.5, side)
            prism(g, frame, [(y - .50, 4.2), (y - .30, 4.62), (y, 4.80), (y + .30, 4.62), (y + .50, 4.2), (y + .42, 4.2), (y + .24, 4.52), (y, 4.66), (y - .24, 4.52), (y - .42, 4.2)],
                  s * w - .05, s * w + .07, 0., 'yz')
        for y in (y0 + .8, y0 + 4.4, y0 + 8., y0 + 11.8):
            prism(g, white, [(s * (w - .1), -1.), (s * (w + .75), -1.), (s * (w + .75), 1.6), (s * (w - .1), 3.6)], y - .32, y + .32, .02, 'xz')
    # The tower stands in front, with the door in it.
    t, top = 1.75, 11.6
    block(g, white, (0, 0, top / 2 - 1.), (t * 2, t * 2, top + 2.), .03)
    for z in (4.6, 8.2, top):
        block(g, river, (0, 0, z), (t * 2 + .22, t * 2 + .22, .20), .03)
    door(g, (0, -t, .10), 1.5, 2.5, upright)
    prism(g, river, [(-1.0, 2.75), (-.55, 3.40), (0, 3.65), (.55, 3.40), (1.0, 2.75), (.80, 2.75), (.45, 3.22), (0, 3.42), (-.45, 3.22), (-.80, 2.75)], -t - .10, -t + .02, .0, 'xz')
    window(g, (0, -t, 5.3), .60, 1.3)
    for side in ('front', 'back', 'left', 'right'):
        turn = facing(side)
        # A clock face below the belfry, at ten to three or thereabouts.
        o = lathe(g, frame, [(0, -.05), (.62, -.05), (.62, .03), (0, .03)], turn @ Vector((0, -t - .02, 7.35)), 'y' if side in ('front', 'back') else 'x', 40)
        lathe(g, gold, [(.62, -.06), (.70, -.06), (.70, .06), (.62, .06), (.62, -.06)], turn @ Vector((0, -t - .02, 7.35)), 'y' if side in ('front', 'back') else 'x', 40)
        for k in range(12):
            a = tau * k / 12
            block(g, ink, turn @ Vector((.50 * sin(a), -t - .078, 7.35 + .50 * cos(a))), (.035, .012, .13), 0., turn @ Matrix.Rotation(a, 4, 'Y'))
        for a, r, k in ((-1.05, .42, .045), (1.50, .30, .06)):
            block(g, ink, turn @ Vector((r * .5 * sin(a), -t - .092, 7.35 + r * .5 * cos(a))), (k, .012, r), 0., turn @ Matrix.Rotation(a, 4, 'Y'))
        # Louvres where the bells hang.
        for x in (-.55, .55):
            block(g, ink, turn @ Vector((x, -t - .005, 9.95)), (.74, .02, 1.95), 0., turn)
            for k in range(9):
                block(g, larch if side in ('front', 'back') else deep, turn @ Vector((x, -t - .03, 9.12 + k * .21)), (.74, .15, .03), 0., turn @ Matrix.Rotation(.7, 4, 'X'))
            for e in (-.41, .41):
                block(g, river, turn @ Vector((x + e, -t - .03, 9.95)), (.12, .12, 2.05), .01, turn)
            block(g, river, turn @ Vector((x, -t - .03, 11.0)), (.94, .12, .14), .01, turn)
    # A spire that turns from four sides to eight.
    n = 34
    high, z0 = 8.6, top + .10
    for k in range(n):
        a, b = k / n, (k + 1.25) / n
        for i in range(8):
            def corner(f, j):
                r = (t + .42) * (1. - f) + .03 + .30 * max(0., 1. - f * 7.) ** 2
                q = tau * (j + .5) / 8
                flare = 1. / max(abs(cos(q)), abs(sin(q)))
                return Vector((r * cos(q), r * sin(q), 0)) * (1. + (flare - 1.) * max(0., 1. - f * 3.2)) + Vector((0, 0, z0 + high * f))
            bm = bmesh.new()
            p = [corner(min(a, 1.), i), corner(min(a, 1.), i + 1), corner(min(b, 1.), i + 1), corner(min(b, 1.), i)]
            out = (p[0] + p[1]) / 2
            out = Vector((out.x, out.y, 0)).normalized() * .05
            bm.faces.new([bm.verts.new(q) for q in (p[0] + out, p[1] + out, p[2], p[3])])
            bm.faces.new([bm.verts.new(q) for q in (p[1] + out, p[0] + out, p[0], p[1])])
            keep(g, raw_object(bm), snout, 0.)
    tip = z0 + high
    rod(g, iron, (0, 0, tip - .2), (0, 0, tip + 1.5), .035, .02, 8)
    lathe(g, gold, [(0, -.17), (.11, -.13), (.17, 0), (.11, .13), (0, .17)], (0, 0, tip + .30), 'z', 18)
    beam(g, gold, (0, 0, tip + .5), (0, 0, tip + 1.55), .06, .06, .01)
    beam(g, gold, (-.34, 0, tip + 1.18), (.34, 0, tip + 1.18), .06, .06, .01)


def stall():
    g = 'Stall'
    cloth_a = plain('Awning red', (.40, .035, .022), .85, 0., .15, 90.)
    cloth_b = plain('Awning white', (.76, .72, .62), .85, 0., .12, 90.)
    for x in (-1.5, 1.5):
        block(g, upright, (x, -.85, 1.05), (.09, .09, 2.5), .01)
        block(g, upright, (x, .85, 1.25), (.09, .09, 2.9), .01)
        beam(g, deep, (x, -.9, 2.28), (x, .9, 2.72), .07, .09, .01)
    n = 14
    for k in range(n):
        x0, x1 = -1.75 + 3.5 * k / n, -1.75 + 3.5 * (k + 1) / n
        m = cloth_a if k % 2 else cloth_b
        bm = bmesh.new()
        rows = []
        for i in range(7):
            f = i / 6
            y = -1.45 + 2.45 * f
            sag = -.10 * sin(pi * f)
            rows.append([bm.verts.new((x, y, 2.18 + .60 * f + sag - .03 * sin(pi * ((x + 1.75) / 3.5 * 2 % 1.)))) for x in (x0, x1)])
        low = [bm.verts.new((x0, -1.47, 1.98)), bm.verts.new(((x0 + x1) / 2, -1.48, 1.93)), bm.verts.new((x1, -1.47, 1.98))]
        bm.faces.new((low[0], low[1], low[2], rows[0][1], rows[0][0]))
        for p, q in zip(rows, rows[1:]):
            bm.faces.new((p[0], p[1], q[1], q[0]))
        o = raw_object(bm)
        s = o.modifiers.new('s', 'SOLIDIFY')
        s.thickness = .012
        keep(g, o, m, 0., angle=50.)
    for k in range(5):
        block(g, larch, (0, -.95 + k * .19, .92), (3.1, .18, .045), .006)
    for k in range(4):
        block(g, larch, (0, -1.0, .16 + k * .20), (3.0, .035, .19), .006)
    for x in (-1.45, 1.45):
        for k in range(4):
            block(g, deep, (x, -.55, .16 + k * .20), (.035, .85, .19), .006)
        block(g, upright, (x, -.16, .30), (.07, .07, 1.2), .01)
    # Crates of apples and cabbages beside the cheeses that the game puts here.
    apple = plain('Apples', (.42, .055, .020), .35, 0., .3, 20.)
    leaf = plain('Cabbage', (.20, .32, .10), .6, 0., .4, 25.)
    for x, m, r in ((-1.02, apple, .045), (1.05, leaf, .10)):
        for a, b, size in ((-.33, 0, (.02, .52, .17)), (.33, 0, (.02, .52, .17)), (0, -.26, (.66, .02, .17)), (0, .26, (.66, .02, .17)), (0, 0, (.66, .52, .02))):
            block(g, pale, (x + a, -.62 + b, 1.03 if size[2] > .1 else .955), size, .004)
        y = -.21
        while y < .22:
            q = -.27
            while q < .28:
                bm = bmesh.new()
                bmesh.ops.create_icosphere(bm, subdivisions=2 if r > .06 else 1, radius=r * luck.uniform(.9, 1.1))
                o = raw_object(bm)
                o.matrix_world = Matrix.Translation((x + q + luck.uniform(-.01, .01), -.62 + y, 1.06 + luck.uniform(0, .05)))
                keep(g, o, m, 0., angle=80.)
                q += r * 2.05
            y += r * 2.05


def fountain():
    g = 'Fountain'
    water = plain('Water', (.045, .075, .080), .04, 0., .05, 3.)
    r = 1.25
    outer = [(r * cos(tau * (k + .5) / 8), r * sin(tau * (k + .5) / 8)) for k in range(8)]
    o = prism_raw(outer, -.9, .78, 'xy')
    inner = [(x * .80, y * .80) for x, y in outer]
    cut = prism_raw(inner, .18, 1.4, 'xy')
    carve(o, cut)
    keep(g, o, river, .03)
    prism(g, river, [(x * 1.45, y * 1.45) for x, y in outer], -.9, .06, .03, 'xy')
    prism(g, water, [(x * .81, y * .81) for x, y in outer], .5, .66, 0., 'xy')
    lathe(g, river, [(.30, -.2), (.30, .80), (.22, .86), (.20, 1.55), (.26, 1.62), (.26, 1.74), (.17, 1.82), (.13, 1.92), (0, 1.96)], (0, 0, 0), 'z', 24)
    lathe(g, gold, [(0, 1.92), (.10, 1.96), (.14, 2.06), (.10, 2.16), (0, 2.20)], (0, 0, 0), 'z', 18)
    for k in range(4):
        a = tau * k / 4 + pi / 4
        pipe(g, iron, [(.18 * cos(a), .18 * sin(a), 1.30), (.52 * cos(a), .52 * sin(a), 1.32), (.60 * cos(a), .60 * sin(a), 1.20)], .022, corner=.08)
    for k in range(16):
        a = tau * k / 16
        ring = .27
        p = Vector((ring * cos(a), ring * sin(a), .86))
        q = p + Vector((0, 0, luck.uniform(.10, .18)))
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=1, radius=.07)
        o = raw_object(bm)
        o.data.transform(Matrix.Translation(q))
        extra(g + 'Blooms', o, (.62, .02, .03) if k % 2 else (.06, .14, .03))


def make(which, size=2048):
    if which == 'Chalet':
        chalet()
    elif which == 'House':
        house()
    elif which == 'Church':
        church()
    elif which == 'Stall':
        stall()
    elif which == 'Fountain':
        fountain()
    o = gather(which, which)
    unwrap(o, .0012)
    others = []
    for name in list(extras):
        items = extras[name]
        only(items[0])
        for i in items:
            i.select_set(True)
        bpy.ops.object.join()
        e = bpy.context.view_layer.objects.active
        e.name = e.data.name = name
        e.data.materials.clear()
        others.append(e)
    bake(o, size, 'scenery/village/skin/', 6)
    for other in bpy.context.selected_objects:
        other.select_set(False)
    for e in [o] + others:
        e.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.export_scene.gltf(filepath=REPO + 'scenery/village/' + which.lower() + '.glb', export_format='GLB', use_selection=True, export_apply=True, export_yup=True,
                              export_materials='PLACEHOLDER', export_animations=False, export_tangents=True, export_vertex_color='ACTIVE', export_all_vertex_colors=False,
                              export_active_vertex_color_when_no_material=True)
    print(count([o] + others), [round(d, 2) for d in o.dimensions])
