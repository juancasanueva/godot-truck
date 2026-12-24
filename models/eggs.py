# Blender payload: a crate of eggs, whole and broken. Send kit.py first.
clear()
L, W, H = .60, .40, .27
NX, NY, STEP = 8, 5, .0655
TOP = .062  # height of the tray above the middle of the crate

CREAM = (.80, .69, .47)
slat = timber('Slats', (4.6, 3.9, 2.9), 1.3, mud=.10, paint=CREAM)
end = timber('End boards', (4.6, 3.9, 2.9), 1.3, mud=.10, along='y', paint=CREAM)
post = timber('Posts', (4.2, 3.55, 2.6), 1.3, mud=.10, along='z', paint=CREAM)
pulp = plain('Pulp', (.36, .35, .33), .95, 0., .22, 420.)
stamp = plain('Stamp', (.30, .022, .014), .85, 0., .5, 60.)
nail = worn('Nails', (.20, .19, .18), .5, .6, rust=.9, mud=.2)


def shells(name):
    """Every egg has a colour of its own, from white to brown, with a few speckles."""
    m = fresh(name)
    t = m.node_tree
    at, rnd = parts_offset(t, 3.)
    v = t.nodes.new('ShaderNodeSeparateColor')
    t.links.new(rnd, v.inputs[0])
    c = blend(t, fade(t, v.outputs[0], .15, .85), (.74, .58, .42), (.46, .215, .105))
    c = blend(t, fade(t, v.outputs[1], .80, .84), c, (.80, .74, .64))
    dots = noise(t, 520., 2., .5, at)
    c = blend(t, fade(t, dots, .66, .72, 0., .55), c, (.20, .085, .04))
    c = blend(t, fade(t, noise(t, 60., 4., .6, at), .4, .8, 0., .25), c, (.80, .66, .52))
    occ = node(t, 'ShaderNodeAmbientOcclusion', Distance=.03)
    bump = node(t, 'ShaderNodeBump', Strength=.25, Distance=.0006, Height=noise(t, 900., 2., .5, at))
    return finish_material(m, c, .42, 0., bump.outputs[0], occ.outputs['AO'])


def wet(name, color, deep, rough):
    m = fresh(name)
    t = m.node_tree
    n = noise(t, 38., 4., .5)
    occ = node(t, 'ShaderNodeAmbientOcclusion', Distance=.03)
    return finish_material(m, blend(t, fade(t, n, .35, .7), color, deep), rough, 0., node(t, 'ShaderNodeBump', Strength=.3, Distance=.002, Height=n).outputs[0], occ.outputs['AO'])


shell = shells('Shell')
yolk = wet('Yolk', (.90, .36, .012), (.80, .25, .006), .10)
white = wet('White', (.78, .56, .20), (.72, .42, .08), .08)


def crate(group, torn=()):
    """Slats on corner posts, open along the top so that the eggs show. The torn ones have come loose."""
    for sx in (-1, 1):
        for sy in (-1, 1):
            box(group, post, (sx * (L / 2 - .030), sy * (W / 2 - .026), 0), (.030, .028, H - .004), .0015)
    for k in range(3):
        z = -H / 2 + .045 + k * .090
        for sy in (-1, 1) if k < 2 else ():
            loose = (k, sy) in torn
            turn = Matrix.Rotation(radians(luck.uniform(5., 8.) if loose else luck.uniform(-.4, .4)), 4, 'Y')
            box(group, slat, (luck.uniform(-.003, .003), sy * (W / 2 - .006 + (.010 if loose else 0.)), z - (.010 if loose else 0.)), (L - luck.uniform(0., .008), .010, .074), .0016, turn)
            for sx in (-1, 1):
                for dz in (-.018, .018):
                    lathe(group, nail, [(0, .0018), (.0032, .0012), (.0038, 0)], (sx * (L / 2 - .030), sy * (W / 2 - .0005), z + dz), 'y', 8)
        for sx in (-1, 1):
            box(group, end, (sx * (L / 2 - .008), 0, z), (.012, W - .024, .074), .0016)
    for sy in (-1, 1):
        box(group, slat, (0, sy * (W / 2 - .006), H / 2 - .014), (L - .003, .010, .024), .0016)
    for k in range(5):
        box(group, slat, (0, (k - 2) * .074, -H / 2 + .008), (L - .03, .064, .010), .0015)


def tray(group):
    """Moulded paper with a cup for every egg."""
    bm = bmesh.new()
    nx, ny = NX * 6, NY * 6
    grid = []
    for i in range(nx + 1):
        row = []
        for j in range(ny + 1):
            x, y = (i / 6 - NX / 2) * STEP, (j / 6 - NY / 2) * STEP
            dip = cos(tau * (i / 6 - .5)) + cos(tau * (j / 6 - .5))
            row.append(bm.verts.new((x, y, TOP - .012 - .0085 * dip)))
        grid.append(row)
    for i in range(nx):
        for j in range(ny):
            bm.faces.new((grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]))
    keep(group, raw_object(bm), pulp, 0., angle=80.)
    box(group, pulp, (0, 0, TOP - .026), (L - .026, W - .026, .004), 0.)


EGG = [(0, .0300), (.0085, .0288), (.0150, .0252), (.0196, .0190), (.0218, .0105), (.0222, .0010), (.0212, -.0080), (.0188, -.0160)]


def egg(group, at, tip=8.):
    n = lathe(group, shell, EGG, (0, 0, 0), 'z', 14, angle=80.)
    turn = Matrix.Rotation(luck.uniform(0., tau), 4, 'Z') @ Matrix.Rotation(radians(luck.uniform(-tip, tip)), 4, 'X')
    n.data.transform(Matrix.Translation(at) @ turn @ Matrix.Scale(luck.uniform(.94, 1.05), 4))
    return n


def cracked(group, at):
    """The lower half of an egg with a torn rim, lying as it fell."""
    bm = bmesh.new()
    sides, rings = 14, 5
    rim = [luck.uniform(-.004, .007) for _ in range(sides)]
    rows = []
    for k in range(rings + 1):
        a = pi / 2 * k / rings
        rows.append([bm.verts.new((.0222 * sin(a) * cos(tau * i / sides), .0222 * sin(a) * sin(tau * i / sides), -.024 * cos(a) + (rim[i] if k == rings else 0.))) for i in range(sides)] if k else [bm.verts.new((0, 0, -.024))])
    for p, q in zip(rows, rows[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            f = [p[i % len(p)], q[i], q[j]] + ([p[j]] if len(p) > 1 else [])
            bm.faces.new(f)
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.0009)
    n = keep(group, raw_object(bm), shell, 0., angle=60.)
    n.data.transform(Matrix.Translation(at) @ Matrix.Rotation(luck.uniform(0., tau), 4, 'Z') @ Matrix.Rotation(radians(luck.uniform(20., 150.)), 4, 'X'))


def puddle(group, m, at, r, high, flow=0.):
    """A flat drop with an uneven edge."""
    bm = bmesh.new()
    sides = 22
    p0, p1, p2 = (luck.uniform(0., tau) for _ in range(3))
    top = bm.verts.new((0, 0, high))
    rings = []
    for f, h in ((.45, .92), (.78, .62), (.95, .25), (1., 0.)):
        ring = []
        for i in range(sides):
            a = tau * i / sides
            q = r * f * (1. + .16 * sin(2 * a + p0) + .10 * sin(3 * a + p1) + .06 * sin(5 * a + p2))
            ring.append(bm.verts.new((q * cos(a), q * sin(a) * (1. + flow), high * h)))
        rings.append(ring)
    for i in range(sides):
        bm.faces.new((top, rings[0][i], rings[0][(i + 1) % sides]))
        for p, q in zip(rings, rings[1:]):
            bm.faces.new((p[i], q[i], q[(i + 1) % sides], p[(i + 1) % sides]))
    n = keep(group, raw_object(bm), m, 0., angle=80.)
    n.data.transform(at)


def run(group, m, x, side, high, low, wide):
    """What drips down the outside of the crate, thick at its end."""
    y = side * (W / 2 + .0005)
    pts = [(x + .003 * sin(k * 1.7 + x * 90.), high + (low - high) * k / 7) for k in range(8)]
    for k in range(7):
        a, b = pts[k], pts[k + 1]
        r = wide * (.62 + .10 * sin(k * 2.1)) if k < 6 else wide
        rod(group, m, (a[0], y, a[1]), (b[0], y, b[1]), r, r * (1.15 if k == 6 else 1.), 8, .0)
    lathe(group, m, [(0, wide * 1.25), (wide * .9, wide * .9), (wide * 1.25, 0), (wide * .9, -wide * .9), (0, -wide * 1.25)], (pts[-1][0], y, low), 'z', 10, angle=80.)


def words(group, text, size, at, side):
    cu = bpy.data.curves.new('t', 'FONT')
    cu.body = text
    cu.size = size
    cu.align_x = cu.align_y = 'CENTER'
    cu.extrude = .0004
    cu.resolution_u = 2
    o = bpy.data.objects.new('t', cu)
    bpy.context.collection.objects.link(o)
    o.matrix_world = Matrix.Translation(at) @ Matrix.Rotation(0. if side < 0 else pi, 4, 'Z') @ Matrix.Rotation(pi / 2, 4, 'X')
    bpy.context.view_layer.update()
    keep(group, o, stamp, 0.)


def cup(i, j):
    return ((i - NX / 2 + .5) * STEP, (j - NY / 2 + .5) * STEP)


crate('Crate')
tray('Crate')
for i in range(NX):
    for j in range(NY):
        x, y = cup(i, j)
        egg('Crate', (x + luck.uniform(-.001, .001), y + luck.uniform(-.001, .001), TOP + .008))
crate('Broken', ((1, 1), (0, -1)))
tray('Broken')
for i in range(NX):
    for j in range(NY):
        x, y = cup(i, j)
        fate = luck.random()
        if fate < .16:
            egg('Broken', (x, y, TOP + .006), 22.)
        else:
            cracked('Broken', (x + luck.uniform(-.012, .012), y + luck.uniform(-.012, .012), TOP + luck.uniform(.004, .020)))
            if fate < .62:
                puddle('Broken', yolk, Matrix.Translation((x + luck.uniform(-.01, .01), y + luck.uniform(-.01, .01), TOP + luck.uniform(.000, .006))), luck.uniform(.018, .026), .012)
for k in range(9):
    puddle('Broken', white, Matrix.Translation((luck.uniform(-.23, .23), luck.uniform(-.13, .13), TOP - .004)), luck.uniform(.045, .075), .008)
# It runs over the edge in a few places: a thin sheet at the top, and streaks of all lengths below it.
for side in (-1, 1):
    for at in (-.19, .02, .17):
        at += luck.uniform(-.03, .03)
        wide = luck.uniform(.028, .045)
        high = luck.choice((.036, .036, -.054))
        flat = Matrix.Rotation(-side * pi / 2, 4, 'X')
        puddle('Broken', white, Matrix.Translation((at, side * (W / 2 - .0012), high - .016)) @ flat @ Matrix.Diagonal((2.1, .80, 1., 1.)), wide, .0022)
        for k in range(6):
            x = at + (k - 2.5) * wide * .55 + luck.uniform(-.004, .004)
            run('Broken', yolk if k in (1, 2, 4) else white, x, side, high - .006, high - .02 - luck.random() ** 2 * .13, luck.uniform(.0030, .0062))
for group in ('Crate', 'Broken'):
    for side in (-1, 1):
        words(group, 'FRISCHE EIER', .058, (0, side * (W / 2 - .0008), -H / 2 + .134), side)
        words(group, 'MURMELHORN', .026, (0, side * (W / 2 - .0008), -H / 2 + .045), side)
made = []
for group in list(pieces):
    o = gather(group, group)
    flat = bmesh.new()
    flat.from_mesh(o.data)
    bmesh.ops.triangulate(flat, faces=flat.faces[:])
    flat.to_mesh(o.data)
    flat.free()
    unwrap(o, .003)
    made.append(o)
for o in made:
    bake(o, 1024, 'cargo/skin/', 6)
export(made, 'cargo/eggs.glb')
print(count(made), [tuple(round(d, 3) for d in o.dimensions) for o in made])
