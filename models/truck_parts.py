# Blender payload: wheel, axle, cab interior and driver. Send after kit.py and truck.py.
tyre = fresh('Tyre')
t = tyre.node_tree
g = t.nodes.new('ShaderNodeNewGeometry')
sp = t.nodes.new('ShaderNodeSeparateXYZ')
t.links.new(g.outputs['Position'], sp.inputs[0])
radius = calc(t, 'SQRT', calc(t, 'ADD', calc(t, 'MULTIPLY', sp.outputs[0], sp.outputs[0]), calc(t, 'MULTIPLY', sp.outputs[2], sp.outputs[2])))
occ = node(t, 'ShaderNodeAmbientOcclusion', Distance=.05)
occ.samples = 8
n1, n2 = noise(t, 14., 8., .68), noise(t, 95., 4., .6)
cake = calc(t, 'ADD', fade(t, occ.outputs['AO'], .95, .45, 0., .75), calc(t, 'MULTIPLY', calc(t, 'SUBTRACT', n1, .5), 2.4))
cake = calc(t, 'MULTIPLY', fade(t, cake, .22, .60), fade(t, radius, .30, .44, .45, .95), clamp=True)
film = fade(t, n1, .3, .7, .25, .6)
c = blend(t, film, (.018, .017, .016), (.12, .095, .070))
c = blend(t, cake, c, blend(t, n2, (.105, .074, .046), (.22, .17, .115)))
bumps = calc(t, 'ADD', calc(t, 'MULTIPLY', cake, calc(t, 'ADD', .6, n2)), calc(t, 'MULTIPLY', n2, .2))
finish_material(tyre, c, blend(t, cake, (.74, .74, .74), (.95, .95, .95)), 0., node(t, 'ShaderNodeBump', Strength=.6, Distance=.004, Height=bumps).outputs[0], occ.outputs['AO'])
rim = worn('Rim', CREAM, .42, chip=.8, rust=.8, mud=.75, dust=0., mud_low=-.6, mud_high=.9)
hubred = worn('Hub', RED, .42, chip=.7, rust=.5, mud=.5, dust=0., mud_low=-.6, mud_high=.7)

lathe('Wheel', tyre, [(.262, -.112), (.290, -.128), (.335, -.146), (.385, -.151), (.425, -.146), (.447, -.132), (.4535, -.112), (.456, -.05), (.456, .05),
                      (.4535, .112), (.447, .132), (.425, .146), (.385, .151), (.335, .146), (.290, .128), (.262, .112)], (0, 0, 0), 'y', 112, angle=60.)
for r in (.318, .398):
    for s in (-1, 1):
        y = s * (.1395 if r < .33 else .1500)
        pipe('Wheel', tyre, [(r * cos(tau * k / 72), y, r * sin(tau * k / 72)) for k in range(72)], .0035, True)
N = 26
for i in range(N):
    for s in (-1, 1):
        a = tau * (i + (.25 if s > 0 else -.25)) / N
        spin = Matrix.Rotation(-a, 4, 'Y')
        # A slanted centre lug, a shoulder lug, and its tail on the sidewall.
        box('Wheel', tyre, spin @ Vector((.4655, s * .041, 0)), (.031, .090, .046), .004, spin @ Matrix.Rotation(s * .42, 4, 'X'), segments=1)
        b = a + tau * .23 / N
        spin = Matrix.Rotation(-b, 4, 'Y')
        box('Wheel', tyre, spin @ Vector((.4625, s * .112, 0)), (.034, .064, .058), .005, spin @ Matrix.Rotation(s * -.12, 4, 'X'), segments=1)
        box('Wheel', tyre, spin @ Vector((.430, s * .1445, 0)), (.048, .014, .034), .004, spin @ Matrix.Rotation(s * -.32, 4, 'Z'), segments=1)

dish = [(.268, -.120), (.277, -.126), (.280, -.118), (.268, -.108), (.250, -.098), (.244, -.060), (.240, -.030), (.222, -.022), (.205, -.034),
        (.170, -.064), (.125, -.078), (.100, -.078), (.0, -.078), (0., -.066), (.120, -.066), (.166, -.052), (.200, -.022), (.236, -.012), (.250, .098), (.280, .118), (.268, .124), (.244, .1), (.232, 0.)]
bm = bmesh.new()
rings = [[bm.verts.new((max(r, .0004) * cos(tau * i / 96), y, max(r, .0004) * sin(tau * i / 96))) for i in range(96)] for r, y in dish]
for a, b in zip(rings, rings[1:]):
    for i in range(96):
        bm.faces.new((a[i], a[(i + 1) % 96], b[(i + 1) % 96], b[i]))
bm.faces.new(rings[0])
bm.faces.new(rings[-1])
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
o = raw_object(bm)
for i in range(8):
    a = tau * i / 8
    x, z = .170 * cos(a), .170 * sin(a)
    u, v = cos(a), sin(a)
    carve(o, prism_raw([(x + .017 * cos(k) * u - .030 * sin(k) * v, z + .017 * cos(k) * v + .030 * sin(k) * u) for k in [tau * j / 24 for j in range(24)]], -.2, 0))
keep('Wheel', o, rim, .002, 1)
lathe('Wheel', hubred, [(.078, -.076), (.078, -.100), (.070, -.108), (.050, -.112), (.046, -.142), (.038, -.150), (0, -.151)], (0, 0, 0), 'y', 40)
lathe('Wheel', steel, [(.0, .13), (.20, .13), (.21, .10), (.21, .0), (0, 0)], (0, 0, 0), 'y', 48)
for i in range(6):
    a = tau * (i + .5) / 6
    p = (.100 * cos(a), .100 * sin(a))
    rod('Wheel', zinc, (p[0], -.076, p[1]), (p[0], -.098, p[1]), .0135, sides=6, bevel=.002)
    rod('Wheel', zinc, (p[0], -.096, p[1]), (p[0], -.108, p[1]), .007, sides=10, bevel=.001)
rod('Wheel', black, (.255 * cos(1.9), -.112, .255 * sin(1.9)), (.236 * cos(1.9), -.135, .236 * sin(1.9)), .005)

rod('Axle', steel, (0, -.78, 0), (0, .78, 0), .056)
lathe('Axle', steel, [(0, -.17), (.09, -.15), (.155, -.07), (.17, 0), (.155, .07), (.09, .15), (0, .17)], (0, .12, 0), 'y', 40)
lathe('Axle', steel, [(0, -.19), (.07, -.185), (.13, -.14), (.145, -.10), (.145, .0), (0, 0)], (0, .12, 0), 'x', 32)
for s in (-1, 1):
    box('Axle', steel, (0, s * .52, .05), (.14, .09, .06), .008)
    rod('Axle', steel, (.10, s * .52, .02), (.16, s * .60, .07), .02)
pipe('Axle', black, [(.03, -.74, .06), (.03, -.3, .075), (.03, .0, .19), (.03, .4, .07), (.03, .74, .06)], .007, corner=.08)

# Cab interior.
trim = plain('Trim', (.050, .045, .040), .7, 0., .3)
leather = plain('Seat', (.115, .060, .032), .55, 0., .5, 30.)
panel = worn('Dash', (.20, .17, .12), .5, chip=.4, rust=.2, mud=.2, dust=.6)
box('Crew', trim, (1.62, 0, 1.085), (1.36, 1.84, .05), .01)
box('Crew', trim, (.95, 0, 1.36), (.03, 1.76, .52), .01)
box('Crew', trim, (1.60, 0, 1.20), (.95, .42, .26), .05, segments=4)
box('Crew', panel, (2.20, 0, 1.44), (.24, 1.72, .22), .04, segments=4)
box('Crew', trim, (2.24, 0, 1.24), (.18, 1.66, .24), .02)
for y in (-.52, -.32):
    lathe('Crew', chrome, [(.062, .0), (.066, .012), (.058, .016), (.056, .008), (0, .008)], (2.075, y, 1.50), 'x', 32)
for s in (-1, 1):
    box('Crew', leather, (1.34, s * .50, 1.27), (.50, .54, .14), .05, segments=4)
    box('Crew', leather, (1.07, s * .50, 1.55), (.13, .54, .52), .05, Matrix.Rotation(radians(-8), 4, 'Y'), segments=4)
tilt = Matrix.Translation((1.86, -.50, 1.50)) @ Matrix.Rotation(radians(-32), 4, 'Y')
pipe('Crew', black, [tilt @ Vector((.215 * cos(a), .215 * sin(a), 0)) for a in [tau * k / 48 for k in range(48)]], .0135, True)
for a in (.5, 2.6, 4.71):
    rod('Crew', black, tilt @ Vector((0, 0, -.03)), tilt @ Vector((.21 * cos(a), .21 * sin(a), 0)), .009)
rod('Crew', black, tilt @ Vector((0, 0, .01)), tilt @ Vector((0, 0, -.42)), .026)
pipe('Crew', black, [(1.72, -.12, 1.30), (1.70, -.13, 1.52), (1.66, -.16, 1.62)], .010, corner=.05)
lathe('Crew', black, [(0, -.028), (.020, -.02), (.028, 0), (.020, .02), (0, .028)], (1.66, -.16, 1.635), 'z', 20)


def flesh(group, m, blobs, voxel=.007, turns=6):
    """Melts overlapping ellipsoids into one soft body."""
    bm = bmesh.new()
    for (at, size, tip) in blobs:
        place = Matrix.Translation(at) @ Matrix.Rotation(radians(tip), 4, 'Y') @ Matrix.Diagonal((*size, 1.))
        bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1., matrix=place)
    o = raw_object(bm)
    r = o.modifiers.new('r', 'REMESH')
    r.mode = 'VOXEL'
    r.voxel_size = voxel
    s = o.modifiers.new('s', 'SMOOTH')
    s.factor = .5
    s.iterations = turns
    d = o.modifiers.new('d', 'DECIMATE')
    d.ratio = .17
    return keep(group, o, m, 0., angle=80.)


def limb(group, m, points, radii):
    blobs = []
    for (a, b), (r0, r1) in zip(zip(points, points[1:]), zip(radii, radii[1:])):
        a, b = Vector(a), Vector(b)
        for k in range(9):
            f = k / 8
            r = r0 + (r1 - r0) * f
            blobs.append((a.lerp(b, f), (r, r, r), 0))
    return flesh(group, m, blobs, .011, 3)


skin = plain('Skin', (.42, .215, .135), .55, 0., .25, 120.)
hair = plain('Beard', (.27, .235, .20), .85, 0., .9, 160.)
eye = plain('Eye', (.02, .015, .012), .15, 0., 0.)


def knit(name, color, band=None, at=1.72):
    m = fresh(name)
    t = m.node_tree
    p = t.nodes.new('ShaderNodeNewGeometry').outputs['Position']
    x = t.nodes.new('ShaderNodeSeparateXYZ')
    t.links.new(p, x.inputs[0])
    row = calc(t, 'ABSOLUTE', calc(t, 'SINE', calc(t, 'MULTIPLY', x.outputs[2], 460.)))
    side = calc(t, 'ADD', x.outputs[0], x.outputs[1])
    col = calc(t, 'ABSOLUTE', calc(t, 'SINE', calc(t, 'MULTIPLY', side, 380.)))
    h = calc(t, 'MULTIPLY', row, col)
    c = blend(t, h, tuple(v * .45 for v in color), color)
    if band:
        w = calc(t, 'MULTIPLY', fade(t, calc(t, 'ABSOLUTE', calc(t, 'SUBTRACT', x.outputs[2], at)), .034, .030),
                 calc(t, 'GREATER_THAN', calc(t, 'SINE', calc(t, 'ADD', calc(t, 'MULTIPLY', side, 150.), calc(t, 'MULTIPLY', x.outputs[2], 160.))), .1))
        c = blend(t, w, c, band)
    occ = node(t, 'ShaderNodeAmbientOcclusion', Distance=.12)
    c = blend(t, fade(t, occ.outputs['AO'], .8, .2, 0., .7), c, (.01, .01, .01))
    return finish_material(m, c, .92, 0., node(t, 'ShaderNodeBump', Strength=.7, Distance=.004, Height=h).outputs[0], occ.outputs['AO'])


wool = knit('Jumper', (.050, .085, .062), (.55, .50, .40))
cap = knit('Cap', (.46, .20, .030), (.55, .50, .40), 2.075)
cloth = plain('Trousers', (.045, .040, .038), .9, 0., .4, 140.)
Y = -.50
flesh('Crew', wool, [((1.24, Y, 1.44), (.135, .185, .16), -6), ((1.25, Y, 1.60), (.130, .195, .15), -4), ((1.27, Y, 1.73), (.105, .185, .085), 0),
                     ((1.27, Y - .18, 1.725), (.072, .066, .070), 0), ((1.27, Y + .18, 1.725), (.072, .066, .070), 0), ((1.29, Y, 1.815), (.066, .068, .045), 0)], .010, 5)
for s in (-1, 1):
    hand = tilt @ Vector((-.02 if s < 0 else .02, s * .205, .012))
    limb('Crew', wool, [(1.27, Y + s * .205, 1.71), (1.43, Y + s * .255, 1.50), hand + Vector((-.075, s * .012, -.012))], (.064, .056, .040))
    flesh('Crew', skin, [(hand + Vector((-.035, 0, .004)), (.045, .036, .028), -30), (hand + Vector((.004, 0, .014)), (.030, .040, .022), -30), (hand + Vector((-.01, -s * .03, .02)), (.026, .012, .012), 0)], .006, 3)
    limb('Crew', cloth, [(1.28, Y + s * .10, 1.38), (1.66, Y + s * .13, 1.42), (1.78, Y + s * .13, 1.16)], (.085, .066, .052))

C = Vector((1.325, Y, 1.945))


def on_head(blobs):
    return [(C + Vector(p), s, a) for p, s, a in blobs]


flesh('Head', skin, on_head([((-.005, 0, .035), (.098, .078, .092), 0), ((.022, 0, -.030), (.072, .062, .072), 0), ((.045, 0, -.078), (.042, .042, .030), 0),
                             ((.094, 0, -.012), (.022, .015, .019), 20), ((.086, 0, .012), (.014, .010, .030), -18), ((.080, 0, .040), (.022, .060, .014), 0),
                             ((.066, .040, -.018), (.026, .022, .020), 0), ((.066, -.040, -.018), (.026, .022, .020), 0),
                             ((-.008, .080, -.002), (.020, .010, .030), 12), ((-.008, -.080, -.002), (.020, .010, .030), 12), ((-.020, 0, -.10), (.052, .052, .075), 14)]), .0042, 4)
flesh('Head', hair, on_head([((.052, 0, -.082), (.056, .058, .046), 0), ((.030, .046, -.055), (.044, .024, .050), 0), ((.030, -.046, -.055), (.044, .024, .050), 0),
                             ((.066, 0, -.118), (.036, .038, .036), 0), ((.090, .018, -.037), (.018, .026, .011), 18), ((.090, -.018, -.037), (.018, .026, .011), 18),
                             ((-.050, 0, -.015), (.052, .074, .050), 0)]), .0048, 3)
for s in (-1, 1):
    lathe('Head', eye, [(0, -.010), (.007, -.007), (.010, 0), (.007, .007), (0, .010)], C + Vector((.0835, s * .031, .017)), 'x', 16)
flesh('Head', hair, on_head([((.095, .032, .038), (.010, .022, .006), 0), ((.095, -.032, .038), (.010, .022, .006), 0)]), .003, 2)
flesh('Head', cap, on_head([((-.012, 0, .082), (.108, .088, .072), -8), ((-.014, 0, .055), (.110, .091, .034), -8), ((-.05, 0, .140), (.060, .060, .046), -20)]), .006, 4)
flesh('Head', plain('Bobble', (.55, .50, .40), .95, 0., .9, 90.), [(C + Vector((-.085, 0, .188)), (.036, .036, .034), 0)], .005, 1)
print({g: len(p) for g, p in pieces.items()})
