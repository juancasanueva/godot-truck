# Blender payload: a man and a woman of the village, facing -y. Send kit.py first.
# Vertex colours: r is what a point belongs to (0 skin, .2 coat, .4 trousers or skirt, .6 hat or scarf,
# .7 hair, .8 leather and eyes, 1 linen), g tells the arms apart (0 none, .5 left, 1 right).
clear()
SKIN, COAT, LEGS, HAT, HAIR, DARK, LINEN = 0., .2, .4, .6, .7, .8, 1.


def part(made, o, what, arm=0.):
    paint(o, (what, arm, luck.random()))
    made.append(o)


def melted(shapes, voxel, smooth, faces):
    """Balls (3 + 3 numbers) and limbs (a list of points) under one skin."""
    parts = []
    for s in shapes:
        if isinstance(s[0], tuple):
            limb(parts, s)
        else:
            ball(parts, s[:3], s[3:6])
    return merge(parts, voxel, smooth, faces)


def head(made, old):
    part(made, melted([(0, -.012, 1.625, .078, .096, .112), (0, -.040, 1.560, .058, .062, .055), (0, -.108, 1.612, .017, .026, .022), (0, -.092, 1.650, .055, .020, .016),
                       (-.082, .006, 1.612, .012, .022, .032), (.082, .006, 1.612, .012, .022, .032), (-.036, -.080, 1.590, .026, .024, .024), (.036, -.080, 1.590, .026, .024, .024),
                       [(0, .012, 1.40, .054), (0, .006, 1.56, .050)]], .011, 3, 900), SKIN)
    for x in (-.031, .031):
        e = []
        ball(e, (x, -.098, 1.630), (.0105, .006, .0085))
        part(made, merge(e, .003, 1, 60), DARK)
    m = []
    limb(m, [(-.026, -.106, 1.560, .0045), (0, -.111, 1.557, .0055), (.026, -.106, 1.560, .0045)])
    part(made, merge(m, .003, 1, 80), DARK if not old else HAIR)


def arms(made, wide, r, sleeve):
    for s, tag in ((-1, .5), (1, 1.)):
        part(made, melted([[(s * wide, .005, 1.405, r * 1.12), (s * (wide + .030), .012, 1.15, r * .92), (s * (wide + .032), -.020, .925, r * .74)]], .016, 2, 420), sleeve, tag)
        part(made, melted([(s * (wide + .032), -.028, .860, .024, .040, .052), (s * (wide + .034), -.030, .806, .021, .036, .040), [(s * (wide + .020), -.055, .862, .013), (s * (wide + .010), -.075, .830, .011)]], .009, 1, 260), SKIN, tag)
        part(made, melted([(s * (wide + .032), -.020, .925, r * .86, r * .86, .018)], .010, 1, 90), LINEN, tag)


def man():
    made = []
    part(made, melted([[(-.075, 0, .93, .098), (-.092, -.012, .50, .070), (-.098, .015, .13, .058)], [(.075, 0, .93, .098), (.092, -.012, .50, .070), (.098, .015, .13, .058)], (0, .005, .96, .155, .115, .12)], .018, 3, 900), LEGS)
    for x in (-.100, .100):
        part(made, melted([(x, -.045, .045, .050, .125, .045), (x, .020, .085, .050, .062, .085)], .013, 2, 240), DARK)
    part(made, melted([[(0, .005, .93, .150), (0, 0, 1.12, .150), (0, .005, 1.33, .150)], [(-.165, .005, 1.405, .066), (0, .008, 1.425, .075), (.165, .005, 1.405, .066)], (-.09, -.03, 1.27, .10, .10, .12), (.09, -.03, 1.27, .10, .10, .12)], .018, 4, 1100), COAT)
    # Shirt front, belt and buttons.
    part(made, melted([(0, -.100, 1.385, .040, .044, .062), (0, -.120, 1.33, .018, .030, .075)], .010, 1, 180), LINEN)
    part(made, turned_shell([(.160, .915), (.166, .925), (.166, .955), (.160, .965)], 28, .96), DARK)
    for k in range(3):
        b = []
        ball(b, (0, -.158, 1.03 + k * .085), (.010, .006, .010))
        part(made, merge(b, .004, 1, 40), LINEN)
    head(made, True)
    part(made, melted([(0, .022, 1.655, .086, .092, .090), (0, .050, 1.58, .070, .052, .075)], .014, 2, 320), HAIR)
    part(made, melted([[(-.034, -.112, 1.578, .011), (0, -.122, 1.584, .014), (.034, -.112, 1.578, .011)]], .006, 1, 160), HAIR)
    part(made, turned_shell([(.0, 1.800), (.060, 1.800), (.082, 1.785), (.094, 1.700), (.097, 1.688), (.158, 1.672), (.164, 1.676), (.097, 1.696)], 28, 1.12), HAT)
    part(made, turned_shell([(.0965, 1.690), (.0965, 1.716), (.093, 1.717)], 28, 1.12), DARK)
    arms(made, .222, .056, COAT)
    return fuse(made, 'Man')


def woman():
    made = []
    part(made, turned_shell([(.128, 1.06), (.150, 1.02), (.205, .84), (.262, .56), (.305, .27), (.312, .235), (.296, .235)], 32, .92), LEGS)
    # The skirt hangs in folds.
    for v in made[-1].data.vertices:
        a = atan2(v.co.y, v.co.x)
        k = 1. + .055 * sin(a * 9.) * step(1.0, .3, v.co.z)
        v.co.x *= k
        v.co.y *= k
    apron = turned_shell([(.135, 1.055), (.162, 1.01), (.222, .84), (.281, .56), (.310, .36)], 40, .94)
    bm = bmesh.new()
    bm.from_mesh(apron.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.y > -.55 * hypot(v.co.x, v.co.y)], context='VERTS')
    bm.to_mesh(apron.data)
    bm.free()
    part(made, apron, LINEN)
    for x in (-.075, .075):
        part(made, melted([[(x, .0, .40, .050), (x, .010, .10, .036)]], .014, 1, 160), LINEN)
        part(made, melted([(x, -.040, .040, .042, .112, .040)], .012, 1, 180), DARK)
    part(made, melted([[(0, .005, 1.03, .118), (0, 0, 1.15, .118), (0, .005, 1.31, .126)], [(-.135, .005, 1.392, .056), (0, .008, 1.405, .064), (.135, .005, 1.392, .056)], (-.062, -.075, 1.265, .066, .060, .066), (.062, -.075, 1.265, .066, .060, .066)], .016, 4, 1000), COAT)
    head(made, False)
    part(made, melted([(0, .012, 1.652, .094, .104, .104), (0, .055, 1.575, .080, .062, .085)], .014, 2, 420), HAT)
    part(made, melted([(-.052, -.052, 1.702, .040, .042, .030), (.052, -.052, 1.702, .040, .042, .030), (0, -.058, 1.722, .044, .040, .026)], .011, 1, 200), HAIR)
    part(made, melted([[(-.050, -.066, 1.520, .014), (0, -.080, 1.500, .017), (.050, -.066, 1.520, .014)]], .008, 1, 120), HAT)
    arms(made, .190, .047, LINEN)
    return fuse(made, 'Woman')


export_painted([man(), woman()], 'scenery/village/folk.glb')
