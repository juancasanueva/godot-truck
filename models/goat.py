# Blender payload: a Valais Blackneck goat. Send kit.py first.
# Its coat, colours and movements are made by the shaders in cargo/; this file gives the shape and, as vertex
# colours, how long the hair is (red, in decimetres), what a part is made of (green: 0 coat, .25 horn, .5 hoof,
# .75 eye, .9 strap, .95 brass, 1 skin) and how far along a horn a point lies (blue).
clear()
FLOOR = -.33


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


paint(body, [coat(v.co, v.normal) for v in body.data.vertices])
paint(ears, (.10, 0., 0.))

hard = []


def horn(points, sides):
    n = len(points) - 1
    o = tube(points, [.0185 * (1. - k / n) ** .62 + .0022 + .0011 * sin(k / n * 95.) * (1. - k / n) for k in range(n + 1)], sides)
    paint(o, [(0., .25, (v.index // sides) / n) for v in o.data.vertices])
    hard.append(o)


for s_ in (-1, 1):
    curve = []
    for k in range(27):
        f = k / 26
        a = .55 + 1.75 * f
        curve.append((.492 - .235 * (1. - cos(a)) + .035, s_ * (.024 + .115 * f ** 1.4), .578 + .205 * (sin(a) - sin(.55)) * 1.9 * (1. - .34 * f)))
    horn(curve, 12)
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
o = turned_shell(((.004, .052), (.022, .050), (.031, .040), (.036, .010), (.043, -.030), (.047, -.036), (.043, -.036), (.034, .008)), 20, .78)
o.data.transform(Matrix.Translation((.440, 0, .195)))
paint(o, (0., .95, 0.))
hard.append(o)


export_painted([fuse([body, ears], 'Coat'), fuse(hard, 'Horns')], 'cargo/goat.glb')
