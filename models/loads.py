# Blender payload: long logs with a rag on the end, chains for the open tailgate, and the milk vat.
# Send kit.py first.
clear()

# --- Logs: three of them side by side on one picture, taken apart after the bake. ------------------
LONG, THICK, SIDES, RINGS = 5.0, .155, 32, 44


def seen_along(t):
    """The bark runs along the log and closes round it: (round, along, 0), one picture to a turn."""
    a = t.nodes.new('ShaderNodeAttribute')
    a.attribute_name = 'bark'
    return a.outputs['Vector']


def bark():
    m = fresh('Bark')
    t = m.node_tree
    at = seen_along(t)
    color = photo(t, 'pine_bark/pine_bark_diff_2k.jpg', 1., at, box=False)
    arm = t.nodes.new('ShaderNodeSeparateColor')
    t.links.new(photo(t, 'pine_bark/pine_bark_arm_2k.jpg', 1., at, True, False), arm.inputs[0])
    deep = photo(t, 'pine_bark/pine_bark_disp_2k.jpg', 1., at, True, False)
    color = blend(t, 1., color, (1.35, 1.12, .92), 'MULTIPLY')
    fine = noise(t, 60., 6., .65, stretch=(.18, 1., 1.))
    # Where the harvester tore the bark off, the wood is pale and smooth.
    torn = fade(t, noise(t, 2.6, 5., .55, stretch=(.45, 1.6, 1.6)), .585, .615)
    wood = blend(t, fine, (.62, .40, .20), (.78, .56, .33))
    color = blend(t, torn, color, wood)
    moss = calc(t, 'MULTIPLY', fade(t, noise(t, 4.2, 7., .7), .57, .70), .55)
    color = blend(t, calc(t, 'MULTIPLY', moss, calc(t, 'SUBTRACT', 1., torn)), color, (.105, .125, .040))
    occ = node(t, 'ShaderNodeAmbientOcclusion', Distance=.05)
    occ.samples = 8
    height = calc(t, 'ADD', calc(t, 'MULTIPLY', deep, calc(t, 'SUBTRACT', 1., calc(t, 'MULTIPLY', torn, .85))), calc(t, 'MULTIPLY', fine, .10))
    height = calc(t, 'SUBTRACT', height, calc(t, 'MULTIPLY', torn, .30))
    b = node(t, 'ShaderNodeBump', Strength=.9, Distance=.016, Height=height)
    return finish_material(m, color, blend(t, torn, calc(t, 'MAXIMUM', arm.outputs[1], .75), (.52, .52, .52)), 0., b.outputs[0], calc(t, 'MULTIPLY', occ.outputs['AO'], arm.outputs[0]))


def sawn():
    """The cut end: rings, cracks from the middle, bark round the edge, and a forester's dot of paint."""
    m = fresh('Sawn')
    t = m.node_tree
    a = t.nodes.new('ShaderNodeAttribute')
    a.attribute_name = 'bark'
    s = t.nodes.new('ShaderNodeSeparateXYZ')
    t.links.new(a.outputs['Vector'], s.inputs[0])
    y, z = s.outputs[0], s.outputs[1]
    rough = noise(t, 9., 4., .5)
    far = calc(t, 'SQRT', calc(t, 'ADD', calc(t, 'MULTIPLY', y, y), calc(t, 'MULTIPLY', z, z)))
    far = calc(t, 'ADD', far, calc(t, 'MULTIPLY', calc(t, 'SUBTRACT', rough, .5), .10))
    rings = calc(t, 'ADD', calc(t, 'MULTIPLY', calc(t, 'SINE', calc(t, 'MULTIPLY', calc(t, 'POWER', far, .8), 120.)), .5), .5)
    color = blend(t, calc(t, 'MULTIPLY', rings, .75), (.80, .58, .34), (.52, .30, .13))
    color = blend(t, fade(t, far, .55, .25, 0., .45), color, (.50, .27, .11))
    turn = calc(t, 'ARCTAN2', y, z)
    ray = calc(t, 'ABSOLUTE', calc(t, 'SINE', calc(t, 'ADD', calc(t, 'MULTIPLY', turn, 3.5), calc(t, 'MULTIPLY', rough, 2.6))))
    crack = calc(t, 'MULTIPLY', fade(t, ray, .045, .012), fade(t, far, .74, .30))
    color = blend(t, crack, color, (.07, .035, .015))
    saw = noise(t, 1., 3., .6, a.outputs['Vector'], (1.2, 26., 1.))
    color = blend(t, fade(t, saw, .5, .8, 0., .30), color, (.40, .26, .14))
    dot = calc(t, 'SQRT', calc(t, 'ADD', calc(t, 'POWER', calc(t, 'SUBTRACT', y, .22), 2.), calc(t, 'POWER', calc(t, 'ADD', z, .14), 2.)))
    dot = calc(t, 'ADD', dot, calc(t, 'MULTIPLY', noise(t, 7., 5., .7, a.outputs['Vector']), .16))
    color = blend(t, fade(t, dot, .37, .32, 0., .88), color, (.62, .05, .025))
    edge = fade(t, far, .895, .915)
    color = blend(t, edge, color, (.085, .055, .035))
    h = calc(t, 'SUBTRACT', calc(t, 'ADD', calc(t, 'MULTIPLY', rings, .25), calc(t, 'MULTIPLY', saw, .5)), calc(t, 'MULTIPLY', crack, 1.4))
    b = node(t, 'ShaderNodeBump', Strength=.6, Distance=.004, Height=h)
    return finish_material(m, color, .80, 0., b.outputs[0], calc(t, 'SUBTRACT', 1., calc(t, 'MULTIPLY', crack, .7)))


hide, cut = bark(), sawn()


def log(number):
    """One log along x with its own thickness, bend and stubs, and its place on the picture."""
    bm = bmesh.new()
    seen = bm.verts.layers.float_vector.new('bark')
    uv = bm.loops.layers.uv.new('UVMap')
    turns = [luck.uniform(0, tau) for _ in range(6)]
    top, low = number * .235 + .008, number * .235 + .232

    def edge(x, a):
        thin = lerp(.162, .146, x / LONG + .5) if number != 1 else lerp(.150, .159, x / LONG + .5)
        r = thin * (1. + .022 * sin(2 * a + turns[0] + x * .6) + .014 * sin(3 * a + turns[1] - x * 1.4) + .010 * sin(5 * a + turns[2] + x * 4.))
        bend = .012 * sin(pi * (x / LONG + .5)) - .006
        return Vector((x, r * cos(a) + bend * cos(turns[3]), r * sin(a) + bend * sin(turns[3])))

    rows = []
    for i in range(RINGS + 1):
        x = -LONG / 2 + LONG * i / RINGS
        row = []
        for k in range(SIDES + 1):
            v = bm.verts.new(edge(x, tau * k / SIDES))
            v[seen] = (k / SIDES, x * .9 + number * .37, 0.)
            row.append(v)
        rows.append(row)
    for i in range(RINGS):
        for k in range(SIDES):
            f = bm.faces.new((rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k]))
            f.material_index = 0
            f.smooth = True
            for l, (p, q) in zip(f.loops, ((i, k), (i, k + 1), (i + 1, k + 1), (i + 1, k))):
                l[uv].uv = (.006 + .988 * p / RINGS, top + (low - top) * q / SIDES)
    for end, i, mid in ((-1, 0, (number * .142 + .073, .855)), (1, RINGS, (number * .142 + .503, .855))):
        x = end * LONG / 2
        centre = sum((v.co for v in rows[i][:-1]), Vector()) / SIDES
        ring = []
        for far in (1., .62):
            ring.append([])
            for k in range(SIDES + 1):
                v = bm.verts.new(centre.lerp(rows[i][k].co, far))
                v[seen] = (far * cos(tau * k / SIDES), far * sin(tau * k / SIDES), number * 3. + end)
                ring[-1].append(v)
        hub = bm.verts.new(centre)
        hub[seen] = (0., 0., number * 3. + end)
        for k in range(SIDES):
            for corners in ((ring[0][k], ring[0][k + 1], ring[1][k + 1], ring[1][k]), (ring[1][k], ring[1][k + 1], hub)):
                f = bm.faces.new(corners if end < 0 else tuple(reversed(corners)))
                f.material_index = 1
                f.smooth = False
                for l in f.loops:
                    l[uv].uv = (mid[0] + l.vert[seen][0] * .066, mid[1] + l.vert[seen][1] * .066)
    # Branches cut off short.
    for s in range(5):
        x, a = luck.uniform(-2.2, 2.2), luck.uniform(0, tau)
        out = Vector((luck.uniform(-.25, .25), cos(a), sin(a))).normalized()
        foot = edge(x, a) - out * .02
        r = luck.uniform(.013, .024)
        side = out.orthogonal().normalized()
        other = out.cross(side)
        lower = [bm.verts.new(foot + (side * cos(tau * k / 10) + other * sin(tau * k / 10)) * r * 1.5) for k in range(10)]
        upper = [bm.verts.new(foot + out * .055 + (side * cos(tau * k / 10) + other * sin(tau * k / 10)) * r) for k in range(10)]
        spot = (.90 + .030 * (s % 3), .75 + .06 * number + .028 * (s // 3))
        for k in range(10):
            for v, h in ((lower[k], 0.), (upper[k], .05)):
                v[seen] = (k / 10. * .3, x + h, 0.)
            f = bm.faces.new((lower[k], lower[(k + 1) % 10], upper[(k + 1) % 10], upper[k]))
            f.material_index = 0
            f.smooth = True
            for l, (u, w) in zip(f.loops, ((k, 0), (k + 1, 0), (k + 1, 1), (k, 1))):
                l[uv].uv = (spot[0] + u * .0012, spot[1] + w * .010)
        f = bm.faces.new(upper)
        f.material_index = 1
        for k, l in enumerate(f.loops):
            l.vert[seen] = (.5 * cos(tau * k / 10), .5 * sin(tau * k / 10), number + s * .1)
            l[uv].uv = (spot[0] + .021 + .005 * cos(tau * k / 10), spot[1] + .006 + .005 * sin(tau * k / 10))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new('Log%d' % number)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(hide)
    me.materials.append(cut)
    o = bpy.data.objects.new('Log%d' % number, me)
    bpy.context.collection.objects.link(o)
    return o


def lerp(a, b, k):
    return a + (b - a) * k


logs = [log(k) for k in range(3)]


# --- The vat. Its middle stands on z = 0 of the inside floor, 6 cm above the deck of the truck. ----
def copper():
    """Hammered copper gone brown with age, milk dried on it in runs, and a white film inside."""
    m = fresh('Copper')
    t = m.node_tree
    g = t.nodes.new('ShaderNodeNewGeometry')
    p = t.nodes.new('ShaderNodeSeparateXYZ')
    t.links.new(g.outputs['Position'], p.inputs[0])
    far = calc(t, 'SQRT', calc(t, 'ADD', calc(t, 'MULTIPLY', p.outputs[0], p.outputs[0]), calc(t, 'MULTIPLY', p.outputs[1], p.outputs[1])))
    z = p.outputs[2]
    inside = calc(t, 'MULTIPLY', fade(t, far, .812, .806), fade(t, z, RIM + .012, RIM + .002))
    blow = node(t, 'ShaderNodeTexVoronoi', Vector=g.outputs['Position'], Scale=19., Randomness=.75)
    blow.feature = 'SMOOTH_F1'
    put(t, blow.inputs['Smoothness'], .35)
    dent = blow.outputs['Distance']
    wide, fine = noise(t, 3.2, 6., .6), noise(t, 38., 6., .65)
    occ = node(t, 'ShaderNodeAmbientOcclusion', Distance=.14)
    occ.samples = 8
    ao = occ.outputs['AO']
    color = blend(t, fade(t, wide, .32, .68), (.70, .30, .165), (.46, .165, .080))
    color = blend(t, fade(t, dent, .25, .60, 0., .45), color, (.80, .42, .26))
    old = calc(t, 'ADD', fade(t, ao, .92, .45, 0., .9), fade(t, noise(t, 5.5, 8., .68), .54, .70, 0., .65), clamp=True)
    color = blend(t, old, color, (.115, .050, .030))
    green = calc(t, 'MULTIPLY', fade(t, ao, .75, .40), fade(t, fine, .45, .62, 0., .7))
    color = blend(t, green, color, (.13, .30, .23))
    # Milk that ran over earlier and dried: long tongues from the rim down.
    runs = noise(t, 1., 4., .55, stretch=(13., 13., .8))
    long = calc(t, 'ADD', calc(t, 'MULTIPLY', calc(t, 'SUBTRACT', RIM, z), .42), calc(t, 'MULTIPLY', fine, .07))
    tongue = calc(t, 'MULTIPLY', fade(t, calc(t, 'SUBTRACT', runs, long), .50, .56), .78)
    coat = calc(t, 'MULTIPLY', inside, fade(t, calc(t, 'ADD', z, calc(t, 'MULTIPLY', calc(t, 'SUBTRACT', noise(t, 7., 6., .6, stretch=(1., 1., .35)), .5), .5)), .68, .50))
    white = calc(t, 'MAXIMUM', tongue, calc(t, 'MULTIPLY', coat, .92))
    color = blend(t, white, color, blend(t, wide, (.80, .76, .66), (.70, .64, .52)))
    rough = calc(t, 'ADD', calc(t, 'ADD', .24, calc(t, 'MULTIPLY', fine, .16)), calc(t, 'MULTIPLY', old, .30))
    rough = blend(t, white, rough, (.55, .55, .55))
    height = calc(t, 'ADD', calc(t, 'MULTIPLY', dent, .9), calc(t, 'MULTIPLY', white, .10))
    b = node(t, 'ShaderNodeBump', Strength=.75, Distance=.010, Height=height)
    return finish_material(m, color, rough, calc(t, 'MULTIPLY', .8, calc(t, 'SUBTRACT', 1., calc(t, 'MAXIMUM', white, calc(t, 'MULTIPLY', old, .35)))), b.outputs[0], ao)


INNER, RIM, DECK = .80, .92, -.06
wall = copper()
iron = worn('Vat iron', (.060, .058, .056), .55, .8, chip=.5, rust=.7, mud=.10, dust=.25, mud_low=-.3, mud_high=0., bump=.2)
brass = worn('Vat brass', (.55, .35, .11), .32, 1., chip=.2, rust=0., mud=.05, dust=.2, mud_low=-.3, mud_high=0.)
wood = timber('Vat wood', (.95, .86, .74), .55, mud=.35, along='y')
wedge = timber('Vat wedges', (1.05, .92, .76), .55, mud=.3, along='x')
lathe('Vat', wall, [(0, 0), (.70, 0), (.765, .012), (.792, .045), (INNER, .10), (INNER, .50), (INNER, RIM - .02), (.806, RIM - .004), (.822, RIM + .010),
                    (.840, RIM + .012), (.853, RIM), (.853, RIM - .016), (.838, RIM - .026), (.824, RIM - .030), (.821, .50), (.821, .06), (.808, .008), (.77, -.010), (0, -.010)], (0, 0, 0), 'z', 96, angle=50.)
for z in (.66, .13):
    lathe('Vat', iron, [(.819, z - .030), (.830, z - .030), (.830, z + .030), (.819, z + .030)], (0, 0, 0), 'z', 96, .002)
    for k in range(24):
        a = tau * (k + .5) / 24
        out = Vector((cos(a), sin(a), 0))
        rod('Vat', iron, out * .828 + Vector((0, 0, z)), out * .8385 + Vector((0, 0, z)), .011, .007, 8, .002)
# Ring handles at the front and the back, on forged plates.
for s in (-1, 1):
    box('Vat', iron, (s * .834, 0, .66), (.012, .17, .15), .004)
    for y in (-.052, .052):
        rod('Vat', iron, (s * .838, y, .69), (s * .866, y, .69), .012, .010, 10, .002)
    pipe('Vat', brass, [(s * (.862 + .012 * sin(pi * k / 14)), .085 * cos(pi * k / 14) * (1. if k in (0, 14) else 1.02), .69 - .125 * sin(pi * k / 14)) for k in range(15)], .010, sides=12)
    rod('Vat', brass, (s * .862, -.092, .69), (s * .862, .092, .69), .010, sides=12)
# Two sleepers under it, and wedges against the rolling.
for x in (-.42, .42):
    box('Vat', wood, (x, 0, (DECK - .010) / 2), (.16, 1.62, -DECK - .010), .006)
for s in (-1, 1):
    for y in (-.33, .33):
        h = .20
        prism('Vat', wedge, [(s * .70, DECK), (s * 1.10, DECK), (s * 1.10, DECK + .05), (s * .845, DECK + h), (s * .826, DECK + h), (s * .826, DECK + .03)], y - .055, y + .055, .005)
        rod('Vat', iron, (s * 1.02, y, DECK + .08), (s * 1.02, y, DECK + .112), .013, .011, 8, .002)
# Four rods with turnbuckles pull it down to the deck.
for sx in (-1, 1):
    for sy in (-1, 1):
        top, foot = Vector((sx * .605, sy * .590, .66)), Vector((sx * .92, sy * .865, DECK + .03))
        box('Vat', iron, top - Vector((sx * .012, sy * .012, 0)), (.05, .05, .075), .006, Matrix.Rotation(sx * sy * pi / 4, 4, 'Z'))
        rod('Vat', iron, top, foot, .0085, sides=10)
        mid = top.lerp(foot, .52)
        way = (foot - top).normalized()
        side = way.cross(Vector((0, 0, 1))).normalized() * .017
        for e in (-1, 1):
            rod('Vat', iron, mid - way * .075 + side * e, mid + way * .075 + side * e, .0065, sides=8)
            rod('Vat', iron, mid + way * .075 * e - way * .014, mid + way * .075 * e + way * .014, .023, sides=6)
        box('Vat', iron, foot - Vector((0, 0, .025)), (.10, .10, .010), .002)
        lathe('Vat', iron, [(.012 + .008 * cos(tau * k / 8), .008 * sin(tau * k / 8)) for k in range(9)], foot, 'y', 12)

# --- Chains that hold the open tailgate, where they hang on the truck. ------------------------------
zinc = worn('Chain zinc', (.30, .30, .29), .42, .95, chip=.2, rust=.5, mud=.15, dust=.15, mud_low=1.0, mud_high=1.3)
FLOOR = 1.22
for s in (-1, 1):
    a, b = Vector((-2.595, s * .975, FLOOR + .425)), Vector((-2.925, s * .905, FLOOR + .032))
    n = 14
    spots = [a.lerp(b, k / n) - Vector((0, 0, .035 * sin(pi * k / n))) for k in range(n + 1)]
    for k in range(n):
        p, q = spots[k], spots[k + 1]
        way = (q - p).normalized()
        side = way.cross(Vector((0, s, 0))).normalized()
        if k % 2:
            side = way.cross(side)
        mid, half = (p + q) / 2, (q - p).length / 2 + .006
        ring = [mid + way * (half - .010) * (1 if cos(c) > 0 else -1) + way * .010 * cos(c) + side * .0105 * sin(c) for c in (tau * (i + .5) / 10 for i in range(10))]
        pipe('Chains', zinc, ring, .0042, closed=True, sides=4)
    lathe('Chains', zinc, [(.014 + .005 * cos(tau * k / 8), .005 * sin(tau * k / 8)) for k in range(9)], a, 'y', 12)
    lathe('Chains', zinc, [(.014 + .005 * cos(tau * k / 8), .005 * sin(tau * k / 8)) for k in range(9)], b, 'y', 12)


# --- The red rag: hangs from its top edge, which is nailed to the log. ------------------------------
def rag():
    """Down is -z, wide is y; it is torn at the bottom."""
    m = plain('Rag cloth', (.52, .030, .020), .92, 0., .35, 9.)
    bm = bmesh.new()
    wide, tall = 13, 15
    grid = []
    for j in range(tall + 1):
        k = j / tall
        row = []
        for i in range(wide + 1):
            u = i / wide - .5
            w = .16 + .17 * step(0., .5, k)
            fold = .018 * sin(u * 17.) * (1. - .4 * k) + .010 * sin(u * 9. + k * 5.)
            torn = (.030 * sin(i * 2.3) + .022 * sin(i * 5.1)) * step(.75, 1., k)
            row.append(bm.verts.new((fold, u * w, -.40 * k + torn)))
        grid.append(row)
    for p, q in zip(grid, grid[1:]):
        for i in range(wide):
            bm.faces.new((p[i], p[i + 1], q[i + 1], q[i]))
    return keep('Rag', raw_object(bm, 'rag'), m, 0., angle=180.)


rag()

# --- One picture for the three logs, one for each of the others. ------------------------------------
for k, o in enumerate(logs):
    o.location = (0, (k - 1) * .5, 1.5)
bpy.context.view_layer.update()
pile = []
for o in logs:
    twin_ = o.copy()
    twin_.data = o.data.copy()
    bpy.context.collection.objects.link(twin_)
    pile.append(twin_)
only(pile[0])
for o in pile:
    o.select_set(True)
bpy.ops.object.join()
pile = bpy.context.view_layer.objects.active
pile.name = 'Log'
skin = bake(pile, 2048, 'cargo/skin/', 6)
bpy.data.objects.remove(pile, do_unlink=True)
made = []
for o in logs:
    o.location = (0, 0, 0)
    wear(o, skin)
    made.append(o)
for group, size in (('Vat', 2048), ('Chains', 512), ('Rag', 256)):
    o = gather(group, group)
    unwrap(o, .003)
    bake(o, size, 'cargo/skin/', 6)
    made.append(o)
export(made, 'cargo/loads.glb')
print(count(made))
