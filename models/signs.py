# Blender payload: enamel warning signs on a wooden post, facing -x, towards the traffic. Send kit.py first,
# and after this one of the scripts that paint something on them. It starts an empty scene.
clear()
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
