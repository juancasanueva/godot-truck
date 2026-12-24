# Blender payload: a brown Alpine cow with her bell. Send kit.py first.
# Colours and movements are made by the shaders in scenery/cows/; this file gives the shape and, as vertex colours,
# how far she is from her own colour (red: pale rings and belly), what a part is made of (green: 0 coat, .25 horn,
# .5 lash, .75 eye, .9 strap, .95 brass) and how far along a horn a point lies (blue). Hoofs, nose and udder are found
# by the shader from where they are.
clear()

parts = []
ball(parts, (.02, 0, .96), (.74, .335, .345))
ball(parts, (-.08, 0, .87), (.58, .365, .335))
ball(parts, (.46, 0, .97), (.30, .255, .375))
ball(parts, (-.60, 0, 1.06), (.31, .275, .275))
ball(parts, (-.05, 0, 1.265), (.80, .060, .055))
ball(parts, (.42, 0, 1.285), (.22, .085, .085))
ball(parts, (-.84, 0, 1.17), (.09, .13, .10))
limb(parts, [(.50, 0, 1.10, .235), (.74, 0, 1.18, .175), (.95, 0, 1.30, .130)])
ball(parts, (.68, 0, .93), (.20, .030, .20), -.6)
ball(parts, (.87, 0, 1.10), (.16, .026, .12), -.6)
# The head hangs a little, with a broad forehead and a square muzzle.
ball(parts, (1.04, 0, 1.365), (.125, .100, .125))
ball(parts, (1.10, 0, 1.37), (.10, .108, .085), -.8)
limb(parts, [(1.10, 0, 1.325, .096), (1.22, 0, 1.20, .078), (1.31, 0, 1.095, .070)])
ball(parts, (1.335, 0, 1.065), (.066, .078, .060), -.7)
limb(parts, [(1.03, 0, 1.24, .062), (1.17, 0, 1.13, .050), (1.28, 0, 1.03, .046)])
ball(parts, (1.01, 0, 1.465), (.05, .075, .038))
ball(parts, (-.40, 0, .66), (.18, .150, .135))
for s_ in (-1, 1):
    # Hip, thigh and shoulder show under the skin.
    ball(parts, (-.44, s_ * .185, 1.195), (.12, .075, .060), -.2)
    ball(parts, (-.80, s_ * .085, 1.175), (.07, .050, .055))
    ball(parts, (-.62, s_ * .175, .93), (.20, .115, .27), .25)
    ball(parts, (.40, s_ * .185, 1.00), (.13, .100, .28), -.25)
    ball(parts, (1.145, s_ * .088, 1.365), (.036, .022, .026))
    limb(parts, [(.46, s_ * .155, .88, .150), (.44, s_ * .175, .66, .092), (.44, s_ * .175, .47, .062), (.44, s_ * .175, .41, .056), (.43, s_ * .175, .24, .038), (.43, s_ * .175, .125, .047), (.455, s_ * .175, .045, .056)])
    limb(parts, [(-.62, s_ * .150, .98, .190), (-.55, s_ * .185, .76, .135), (-.66, s_ * .185, .56, .080), (-.735, s_ * .180, .485, .058), (-.70, s_ * .180, .28, .041), (-.69, s_ * .180, .125, .048), (-.665, s_ * .180, .045, .058)])
    for x in (-.33, -.46):
        limb(parts, [(x, s_ * .06, .56, .024), (x, s_ * .065, .495, .015)])
limb(parts, [(-.86, 0, 1.215, .042), (-.93, 0, 1.10, .028), (-.945, 0, .85, .020), (-.945, 0, .66, .020), (-.945, 0, .56, .040), (-.945, 0, .46, .036), (-.945, 0, .37, .012)])
body = merge(parts, .016, 6, 7500)

parts = []
for s_ in (-1, 1):
    limb(parts, [(1.00, s_ * .085, 1.415, .024), (.985, s_ * .150, 1.42, .050), (.975, s_ * .225, 1.405, .055), (.965, s_ * .295, 1.38, .018)])
ears = merge(parts, .012, 3, 520)
for v in ears.data.vertices:
    v.co.x = .985 + (v.co.x - .985) * .45


def skin(p):
    x, y, z = p
    # Pale: the ring round the muzzle, inside the legs, the belly, and the line along the back.
    pale = .9 * step(1.225, 1.265, x) * step(1.335, 1.29, x)
    pale = max(pale, .55 * step(.78, .64, z) * step(.52, .60, z), .5 * step(1.24, 1.30, z) * step(.12, .03, abs(y)) * step(.75, .55, x))
    pale = max(pale, .5 * step(.115, .07, abs(y)) * step(.75, .6, z))
    return (pale, 0., 0.)


paint(body, [skin(v.co) for v in body.data.vertices])
paint(ears, (.25, 0., 0.))

hard = []
for s_ in (-1, 1):
    curve = []
    for k in range(17):
        f = k / 16
        curve.append((1.015 + .10 * f ** 1.6, s_ * (.062 + .17 * sin(f * 1.75)), 1.475 + .035 * f + .135 * f ** 2.2))
    o = tube(curve, [.024 * (1. - k / 16) ** .7 + .004 for k in range(17)], 12, 1., 1.)
    paint(o, [(0., .25, (v.index // 12) / 16) for v in o.data.vertices])
    hard.append(o)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=.020)
    o = raw_object(bm)
    o.data.transform(Matrix.Translation((1.150, s_ * .094, 1.362)))
    o.data.shade_smooth()
    paint(o, (0., .75, 0.))
    hard.append(o)
    # Lashes, so that she looks as kind as she is.
    o = tube([(1.128, s_ * .108, 1.378), (1.148, s_ * .118, 1.386), (1.170, s_ * .114, 1.378)], [.006, .008, .004], 6, 1.4, .5)
    paint(o, (0., .5, 0.))
    hard.append(o)

# A broad strap round the neck and a big bell.
tilt = Matrix.Translation((.80, 0, 1.165)) @ Matrix.Rotation(radians(24), 4, 'Y')
bm = bmesh.new()
rings = []
for r, z in ((.196, -.040), (.206, -.037), (.206, .037), (.196, .040)):
    rings.append([bm.verts.new(tilt @ Vector((r * 1.10 * cos(tau * i / 40), r * .92 * sin(tau * i / 40), z))) for i in range(40)])
for p, q in zip(rings, rings[1:]):
    for i in range(40):
        bm.faces.new((p[i], p[(i + 1) % 40], q[(i + 1) % 40], q[i]))
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
o = raw_object(bm)
paint(o, (0., .9, 0.))
hard.append(o)
o = turned_shell(((.004, .115), (.050, .112), (.078, .095), (.090, .040), (.100, -.040), (.114, -.095), (.108, -.095), (.085, .02)), 28, .72)
o.data.transform(Matrix.Translation((.865, 0, .845)))
paint(o, (0., .95, 0.))
hard.append(o)
export_painted([fuse([body, ears], 'Cow'), fuse(hard, 'Trim')], 'scenery/cows/cow.glb')
