# Blender payload: logs across the road, broken bridge ends and the signs that warn of them. Send kit.py first.
clear()


def rough_log(group, side, end, a, b, r, knots=5, snapped=False, sides=22):
    """A trunk with its bark, a little bent and uneven. `snapped` tears the end at b into splinters."""
    a, b = Vector(a), Vector(b)
    place = Matrix.Translation(a) @ (b - a).to_track_quat('Z', 'Y').to_matrix().to_4x4()
    length = (b - a).length
    bm = bmesh.new()
    rings = []
    steps = max(int(length / .22), 3)
    sway = [luck.uniform(-1, 1) for _ in range(4)]
    lumps = [(luck.random() * tau, luck.uniform(.12, .88) * length, luck.uniform(.10, .22)) for _ in range(knots)]
    for k in range(steps + 1):
        z = length * k / steps
        bend = Vector((sway[0] * sin(pi * z / length), sway[1] * sin(pi * z / length), 0)) * r * .10
        ring = []
        for i in range(sides):
            w = tau * i / sides
            s = r * (1.03 - .06 * z / length) * (1 + .020 * sin(3 * w + sway[2] * 3 + z) + .014 * sin(7 * w + z * 2.3))
            for lw, lz, lh in lumps:
                d = ((w - lw + pi) % tau - pi) * r
                s += lh * r * 1.1 * max(0, 1 - (d * d + (z - lz) ** 2) / (.09 ** 2)) ** 1.5
            top = z
            if snapped and k == steps:
                top += r * (1.9 * luck.random() ** 1.6 + .5 * sin(w + sway[3] * 3))
            ring.append(bm.verts.new((s * cos(w) + bend.x, s * sin(w) + bend.y, top)))
        rings.append(ring)
    for p, q in zip(rings, rings[1:]):
        for i in range(sides):
            bm.faces.new((p[i], p[(i + 1) % sides], q[(i + 1) % sides], q[i]))
    o = raw_object(bm)
    o.matrix_world = place
    keep(group, o, side, 0., angle=50.)
    for ring, way in ((rings_at(length, 0, r, sides, 1.03), -1), (rings_at(length, length, r, sides, .97), 1)):
        if snapped and way > 0:
            splinters(group, end, place, length, r)
            continue
        bm = bmesh.new()
        rim = [bm.verts.new(v) for v in ring]
        bm.faces.new(rim if way > 0 else rim[::-1])
        o = raw_object(bm)
        o.matrix_world = place
        keep(group, o, end, 0.)


def rings_at(length, z, r, sides, grow):
    return [(r * grow * .985 * cos(tau * i / sides), r * grow * .985 * sin(tau * i / sides), z) for i in range(sides)]


def splinters(group, m, place, length, r, n=26):
    """The torn wood inside a snapped trunk: thin wedges of uneven length."""
    for _ in range(n):
        w, d = luck.random() * tau, r * .86 * luck.random() ** .5
        x, y = d * cos(w), d * sin(w)
        tall = r * luck.uniform(.5, 3.4)
        wide = r * luck.uniform(.16, .34)
        bm = bmesh.new()
        foot = [bm.verts.new((x + wide * cos(tau * k / 4 + w), y + wide * .6 * sin(tau * k / 4 + w), length - r * .6)) for k in range(4)]
        tip = bm.verts.new((x * 1.08, y * 1.08, length + tall * .8))
        for k in range(4):
            bm.faces.new((foot[k], foot[(k + 1) % 4], tip))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        o = raw_object(bm)
        o.matrix_world = place
        keep(group, o, m, 0., angle=20.)


def bark(name, along):
    """Pine bark wrapped along the part, worn through to bare wood where wheels pass."""
    m = fresh(name)
    t = m.node_tree
    at, rnd = parts_offset(t)
    x = t.nodes.new('ShaderNodeSeparateXYZ')
    t.links.new(at, x.inputs[0])
    flat = t.nodes.new('ShaderNodeCombineXYZ')
    long, wide, deep_ = {'x': (0, 1, 2), 'y': (1, 0, 2)}[along]
    t.links.new(calc(t, 'ADD', x.outputs[wide], x.outputs[deep_]), flat.inputs[0])
    t.links.new(x.outputs[long], flat.inputs[1])
    at = flat.outputs[0]
    skin = photo(t, 'pine_bark/pine_bark_diff_2k.jpg', 1.6, at, box=False)
    deep = photo(t, 'pine_bark/pine_bark_disp_2k.jpg', 1.6, at, True, False) if have('pine_bark/pine_bark_disp_2k.jpg') else noise(t, 18., 8., .7)
    wood = photo(t, 'weathered_planks/weathered_planks_diff_2k.jpg', .9, at, box=False)
    middle = calc(t, 'ABSOLUTE', t_position(t, long))
    worn_ = calc(t, 'ADD', fade(t, middle, 1.5, .5, -.25, .22), noise(t, 4., 8., .7))
    bare = fade(t, worn_, .60, .68)
    color = blend(t, bare, skin, blend(t, 1., wood, (.86, .74, .60), 'MULTIPLY'))
    dirt = fade(t, noise(t, 2.6, 7., .65), .45, .72, 0., .5)
    color = blend(t, dirt, color, DUST)
    occ = node(t, 'ShaderNodeAmbientOcclusion', Distance=.12)
    occ.samples = 8
    height = blend(t, bare, deep, (.62, .62, .62))
    b = node(t, 'ShaderNodeBump', Strength=.9, Distance=.010, Height=height)
    return finish_material(m, color, fade(t, bare, 0., 1., .92, .74), 0., b.outputs[0], occ.outputs['AO'])


def t_position(t, axis):
    x = t.nodes.new('ShaderNodeSeparateXYZ')
    t.links.new(t.nodes.new('ShaderNodeNewGeometry').outputs['Position'], x.inputs[0])
    return x.outputs[axis]


def have(path):
    try:
        bpy.data.images.load(RAW + path, check_existing=True)
        return True
    except RuntimeError:
        return False


def fresh_wood(name, axis, rings=True):
    """Sawn or torn wood: pale, with year rings around the given axis when it was sawn."""
    m = fresh(name)
    t = m.node_tree
    fine = noise(t, 60., 5., .7)
    color = blend(t, fine, (.30, .185, .090), (.55, .385, .215))
    if rings:
        u, v = [t_position(t, k) for k in range(3) if k != axis]
        far = calc(t, 'SQRT', calc(t, 'ADD', calc(t, 'MULTIPLY', u, u), calc(t, 'MULTIPLY', v, v)))
        far = calc(t, 'ADD', far, calc(t, 'MULTIPLY', noise(t, 9., 3.), .018))
        year = calc(t, 'SINE', calc(t, 'MULTIPLY', far, 640.))
        color = blend(t, fade(t, year, .1, .9, 0., .45), color, (.20, .115, .055))
        color = blend(t, fade(t, noise(t, 5., 6.), .4, .75, .15, .7), color, (.20, .165, .13))
    occ = node(t, 'ShaderNodeAmbientOcclusion', Distance=.06)
    occ.samples = 8
    color = blend(t, fade(t, occ.outputs['AO'], .9, .3, 0., .8), color, (.05, .03, .018))
    b = node(t, 'ShaderNodeBump', Strength=.6, Distance=.003, Height=fine)
    return finish_material(m, color, .8, 0., b.outputs[0], occ.outputs['AO'])


# The log lies along y, as the road's width.
trunk = bark('Bark across', 'y')
sawn = fresh_wood('Sawn ends', 1)
rough_log('Log', trunk, sawn, (0, -2.1, 0), (0, 2.1, 0), .17)

# A broken bridge end: x = 0 is the edge of the last whole plank, the hole is towards +x.
beams = timber('Broken beams', (.80, .72, .62), .45, mud=.4)
torn = fresh_wood('Torn wood', 0, False)
across = timber('Broken planks', (.95, .92, .88), .40, mud=.6, along='y')
for s_, reach in ((-1, .62), (1, .34)):
    rough_log('Splinters', beams, torn, (-1.5, s_ * 1.45, -.19), (reach, s_ * 1.45, -.19 - .05 * reach), .125, 0, True, 18)
# Two plank halves that still hang from their nails, and one that fell across the beam.
for at, size, turn in (((.19, -1.15, -.055), 1.55, (.10, .16, .03)), ((.24, 1.42, -.10), .95, (-.20, .34, -.10)), ((.50, -1.52, -.16), .60, (.32, .50, .16))):
    lean = Matrix.Rotation(turn[0], 4, 'X') @ Matrix.Rotation(turn[1], 4, 'Y') @ Matrix.Rotation(turn[2], 4, 'Z')
    box('Splinters', across, at, (.26, size, .09), .009, lean)
    inner = -1 if at[1] > 0 else 1
    for k in range(11):
        w = -.12 + .24 * k / 10
        tip = luck.uniform(.05, .30)
        bm = bmesh.new()
        foot = [bm.verts.new((w + e * .018, inner * (size / 2 - .03), z)) for e, z in ((-1, -.040), (1, -.040), (1, .040), (-1, .040))]
        top = bm.verts.new((w + luck.uniform(-.01, .01), inner * (size / 2 + tip), luck.uniform(-.03, .03)))
        for i in range(4):
            bm.faces.new((foot[i], foot[(i + 1) % 4], top))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        o = raw_object(bm)
        o.matrix_world = Matrix.Translation(at) @ lean
        keep('Splinters', o, torn, 0., angle=20.)

# Enamel warning signs on a wooden post. They face -x, towards the traffic.
post = timber('Sign posts', (1.0, .92, .80), .40, mud=.4, along='z')
red = worn('Red enamel', (.46, .022, .014), .32, chip=.45, rust=.35, mud=.15, dust=.25, mud_low=.3, mud_high=1.1)
cream = worn('Cream enamel', (.74, .71, .62), .34, chip=.25, rust=.25, mud=.15, dust=.2, mud_low=.3, mud_high=1.1)
black = plain('Black enamel', (.016, .015, .014), .45, 0., .1, 50.)
bolt = worn('Bolts', (.30, .30, .29), .5, .8, rust=.8, mud=.1)
MID = 1.98


def corners(size, r):
    return rounded([(-size * .5, -size * .2887), (size * .5, -size * .2887), (0, size * .5774)], r, 8)


def flat_shape(group, outline, thick=.004, depth=0.):
    prism(group, black, [(-y, MID + z) for y, z in outline], -.052 - thick - depth, -.050 - depth, 0., 'yz')


def disc(y, z, r, n=20):
    return [(y + r * cos(tau * k / n), z + r * sin(tau * k / n)) for k in range(n)]


def stroke(points, w):
    """A thick line through points, as one outline."""
    left, right = [], []
    for i, p in enumerate(points):
        a, b = Vector(points[max(i - 1, 0)]), Vector(points[min(i + 1, len(points) - 1)])
        d = (b - a).normalized()
        left.append((p[0] - d.y * w / 2, p[1] + d.x * w / 2))
        right.append((p[0] + d.y * w / 2, p[1] - d.x * w / 2))
    return left + right[::-1]


def little_truck(group, y, z, tilt=0., k=1.):
    turn = Matrix.Rotation(tilt, 2)

    def put_(points):
        out = []
        for p in points:
            v = turn @ (Vector(p) * k)
            out.append((v.x + y, v.y + z))
        return out
    flat_shape(group, put_([(-.115, .028), (.030, .028), (.030, .048), (-.115, .048)]))
    flat_shape(group, put_([(-.108, .048), (-.092, .048), (-.092, .082), (-.108, .082)]))
    flat_shape(group, put_([(-.050, .048), (-.034, .048), (-.034, .082), (-.050, .082)]))
    flat_shape(group, put_([(.036, .028), (.118, .028), (.118, .062), (.092, .066), (.078, .104), (.036, .104)]))
    for w in (-.070, .078):
        flat_shape(group, put_(disc(w, .022, .024)), .006)


def sign(group):
    rod(group, post, (.02, 0, -.5), (.02, 0, 2.52), .055, .050, 14, .010)
    prism(group, red, [(-y, MID + z) for y, z in corners(.86, .055)], -.044, -.034, .003, 'yz')
    prism(group, cream, [(-y, MID + z) for y, z in corners(.62, .030)], -.051, -.043, .0015, 'yz')
    for z in (-.215, .41):
        lathe(group, bolt, [(0, .010), (.011, .009), (.014, .004), (.014, 0)], (-.044, 0, MID + z), 'x', 12)


sign('Logsign')
flat_shape('Logsign', [(-.20, -.140), (.20, -.140), (.20, -.112), (-.20, -.112)])
for y in (-.125, 0, .125):
    flat_shape('Logsign', [(y + .047 * cos(pi * k / 14), -.112 + .062 * sin(pi * k / 14)) for k in range(15)])
little_truck('Logsign', 0, -.030, .13, 1.2)

sign('Sagsign')
hang = [(-.215 + .43 * k / 16, -.030 - .085 * (1 - (2 * k / 16 - 1) ** 2)) for k in range(17)]
flat_shape('Sagsign', stroke(hang, .026))
for y in (-.198, .198):
    flat_shape('Sagsign', [(y - .017, -.150), (y + .017, -.150), (y + .017, -.020), (y - .017, -.020)])
little_truck('Sagsign', 0, -.104, 0., 1.15)

sign('Jumpsign')
for s_ in (-1, 1):
    flat_shape('Jumpsign', [(s_ * .235, -.150), (s_ * .235, -.092), (s_ * .092, -.092 + (.018 if s_ < 0 else 0)), (s_ * .118, -.150)][::s_])
little_truck('Jumpsign', 0, -.034, .16, 1.25)

sign('Icesign')
for k in range(3):
    w = pi * k / 3 + pi / 2
    d = Vector((cos(w), sin(w)))
    e = Vector((-d.y, d.x))
    c = Vector((0, .018))
    flat_shape('Icesign', stroke([tuple(c - d * .150), tuple(c + d * .150)], .020), .004 + .0006 * k)
    for s_ in (-1, 1):
        for f in (-1, 1):
            flat_shape('Icesign', stroke([tuple(c + d * s_ * .075), tuple(c + d * s_ * .122 + e * f * .047)], .016), .0036 + .0004 * f + .0002 * s_)

# The blue plate under a jump sign: the least speed that clears the hole. The game writes the number.
blue = worn('Blue enamel', (.012, .070, .240), .32, chip=.4, rust=.3, mud=.15, dust=.25, mud_low=.3, mud_high=1.1)
face = [(.21 * cos(tau * k / 48), 1.42 + .21 * sin(tau * k / 48)) for k in range(48)]
prism('Speedplate', cream, face, -.044, -.034, .003, 'yz')
prism('Speedplate', blue, [(y * .92, 1.42 + (z - 1.42) * .92) for y, z in face], -.050, -.043, .0015, 'yz')

sizes = {'Speedplate': 256}
made = []
for group in list(pieces):
    o = gather(group, group)
    unwrap(o, .003)
    made.append(o)
# Bake
for o in made:
    bake(o, sizes.get(o.name, 1024), 'scenery/skin/', 5)
export(made, 'scenery/dangers.glb')
print(count(made))
