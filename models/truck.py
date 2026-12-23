# Blender payload: the hauler, an invented snub-nosed 4x4 with a stake bed. Send kit.py first.
# Forward is +x, up is +z. The side the game camera sees is -y, where the driver sits.
clear()
RED, CREAM = (.31, .026, .014), (.60, .52, .38)
paint = worn('Cab paint', RED, .34, chip=.62, rust=.55, mud=.85, dust=.35, upper=CREAM, split=1.475)
red = worn('Red paint', RED, .38, chip=.75, rust=.7, mud=.8, dust=.45)
cream = worn('Cream paint', CREAM, .38, chip=.6, rust=.5, mud=.5, dust=.4)
steel = worn('Chassis steel', (.022, .022, .023), .52, chip=.6, rust=.75, mud=.9, dust=.5, mud_low=.55, mud_high=1.35)
zinc = worn('Zinc', (.42, .42, .41), .42, .9, chip=.2, rust=.6, mud=.55, dust=.4, under=(.3, .3, .3))
chrome = worn('Old chrome', (.62, .61, .59), .16, 1., chip=.15, rust=.45, mud=.5, dust=.25)
rubber = plain('Seal rubber', (.014, .014, .014), .72)
black = plain('Black plastic', (.02, .02, .02), .5)
letters = worn('Lettering', (.72, .66, .52), .5, chip=.9, rust=.2, mud=.5, dust=.2)
deck = timber('Deck boards', (.95, .90, .84), .42)
board = timber('Side boards', (1.25, 1.12, .95), .42, mud=.25)
cross = timber('Cross boards', (1.25, 1.12, .95), .42, mud=.25, along='y')
brass = worn('Brass', (.55, .36, .12), .3, 1., chip=.1, rust=.1, mud=.4, dust=.3)

LEVELS = (.78, .90, 1.05, 1.25, 1.42, 1.47, 1.52, 1.70, 1.95, 2.16)


def table(z, rows):
    for (z0, v0), (z1, v1) in zip(rows, rows[1:]):
        if z <= z1:
            f = max((z - z0) / (z1 - z0), 0.)
            return v0 + (v1 - v0) * f
    return rows[-1][1]


def half(z):
    return table(z, ((.78, .955), (.90, .975), (1.05, .988), (1.25, .995), (1.42, .992), (1.47, .985), (1.52, .972), (1.70, .948), (1.95, .912), (2.16, .878)))


def nose(z):
    return table(z, ((.78, 2.375), (.90, 2.425), (1.05, 2.45), (1.25, 2.455), (1.42, 2.44), (1.47, 2.425), (1.52, 2.40), (1.70, 2.335), (1.95, 2.235), (2.16, 2.15)))


def ring(z, inset=0., z_at=None):
    """Rounded plan of the cab at one height, anticlockwise from the rear right."""
    w, f, r = half(z) - inset, nose(z) - inset, .90 + inset
    cf, cr = max(.25 - inset, .03), max(.09 - inset, .02)
    pts = []
    for (cx, cy, c, a0) in ((f - cf, w - cf, cf, 0), (r + cr, w - cr, cr, 90), (r + cr, -w + cr, cr, 180), (f - cf, -w + cf, cf, 270)):
        for k in range(13):
            a = radians(a0 + 90 * k / 12)
            pts.append(Vector((cx + c * cos(a), cy + c * sin(a), z_at if z_at is not None else z)))
    out = []
    n = len(pts)
    for i in range(n):
        a, b = pts[i], pts[(i + 1) % n]
        cuts = 12 if i % 13 == 12 else 1
        for k in range(cuts):
            out.append(a.lerp(b, k / cuts))
    return out


def shell(inset):
    rows = [ring(z, inset) for z in LEVELS]
    top = LEVELS[-1]
    for k in range(1, 9):
        a = pi / 2 * k / 8
        rows.append(ring(top, inset + .17 * (1 - cos(a)), top + .155 * sin(a) - inset * sin(a)))
    for k in (1, 2, 3, 4):
        rows.append(ring(top, inset + .17 + .16 * k, top + .155 + .009 * k - inset))
    return rows


def cab_shell():
    bm = bmesh.new()
    loops = []
    for rows, flip in ((shell(0.), False), (shell(.034), True)):
        rings = [[bm.verts.new(p) for p in row] for row in rows]
        loops.append(rings)
        n = len(rings[0])
        for a, b in zip(rings, rings[1:]):
            for i in range(n):
                j = (i + 1) % n
                q = (a[i], a[j], b[j], b[i])
                bm.faces.new(tuple(reversed(q)) if flip else q)
        bm.faces.new(tuple(reversed(rings[-1])) if flip else rings[-1])
    a, b = loops[0][0], loops[1][0]
    n = len(a)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((b[i], b[j], a[j], a[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return raw_object(bm, 'cab')


def disc_cutter(x, z, r, y0, y1):
    return prism_raw([(x + r * cos(tau * i / 72), z + r * sin(tau * i / 72)) for i in range(72)], y0, y1)


SIDE = rounded([(1.09, 1.57), (2.075, 1.57), (1.90, 2.12), (1.09, 2.12)], .06)
PANE = rounded([(.032, 1.60), (.765, 1.60), (.70, 2.10), (.032, 2.10)], .05)
BACK = rounded([(-.52, 1.64), (.52, 1.64), (.52, 2.06), (-.52, 2.06)], .07)

cab = cab_shell()
carve(cab, disc_cutter(1.55, .48, .635, -1.3, 1.3))
carve(cab, prism_raw(SIDE, -1.3, 1.3))
for s in (1, -1):
    carve(cab, prism_raw([(y * s, z) for y, z in PANE], 1.9, 2.8, 'yz'))
carve(cab, prism_raw(BACK, .7, 1.2, 'yz'))
GRILLE = rounded([(-.50, .985), (.50, .985), (.50, 1.33), (-.50, 1.33)], .10)
carve(cab, prism_raw(GRILLE, 2.2, 2.8, 'yz'))
keep('Cab', cab, paint, .003, 1, 38.)


def on_side(pts, out=0., s=-1):
    return [(x, s * (half(z) + out), z) for x, z in pts]


def on_nose(pts, out=0.):
    return [(nose(z) + out, y, z) for y, z in pts]


# Seals, door gaps, mouldings.
DOOR = rounded([(1.0, 1.165), (2.125, 1.165), (2.125, 1.50), (1.925, 2.165), (1.0, 2.165)], .05)
for s in (-1, 1):
    pipe('Cab', rubber, on_side(SIDE, -.004, s), .013, True)
    pipe('Cab', rubber, on_side(DOOR, -.0025, s), .0055, True)
    pipe('Cab', rubber, on_nose([(y * s, z) for y, z in PANE], -.004), .014, True)
    post = [(1.76, 1.57), (1.72, 2.12)]
    pipe('Cab', cream, on_side(post, -.012, s), .012)
    # Door handle, hinges, grab rail.
    box('Cab', chrome, (1.115, s * (half(1.42) + .012), 1.40), (.13, .012, .034), .004)
    pipe('Cab', chrome, [(1.07, s * (half(1.4) + .012), 1.40), (1.08, s * (half(1.4) + .042), 1.40), (1.16, s * (half(1.4) + .042), 1.40)], .009, corner=.02)
    for z in (1.25, 1.42):
        rod('Cab', paint, (2.137, s * (half(z) + .004), z - .035), (2.137, s * (half(z) + .004), z + .035), .013)
    pipe('Cab', zinc, [(.945, s * (half(1.3) + .002), 1.25), (.945, s * (half(1.3) + .045), 1.27), (.945, s * (half(1.9) + .045), 1.92), (.945, s * (half(1.9)), 1.94)], .011, corner=.04)
    # Drip rail over the doors.
    pipe('Cab', cream, [(.95, s * (half(2.16) + .012), 2.185), (1.6, s * (half(2.16) + .016), 2.195), (1.98, s * (half(2.16) + .012), 2.185), (2.06, s * (half(2.0) + .010), 2.03)], .010, corner=.05)
belt = [p + Vector((0, 0, 0)) for p in ring(1.475, -.004)]
pipe('Cab', cream, belt, .010, True)
pipe('Cab', rubber, [(.902, y, z) for y, z in BACK], .012, True)
rod('Cab', cream, (nose(1.60) - .008, 0, 1.59), (nose(2.10) - .008, 0, 2.11), .022)

# Grille: a dark box behind seven bars and a ring.
box('Cab', black, (2.33, 0, 1.157), (.05, 1.04, .38), 0)
for i in range(7):
    z = 1.02 + i * .046
    box('Cab', zinc, (nose(z) - .020, 0, z), (.030, 1.0, .020), .005)
for y in (-.25, 0, .25):
    box('Cab', zinc, (nose(1.15) - .035, y, 1.157), (.016, .014, .34), .003)
pipe('Cab', cream, on_nose(GRILLE, -.002), .014, True)
# Badge: a ridge line over a ring.
lathe('Cab', brass, [(0, .012), (.050, .012), (.056, .008), (.060, 0), (.060, -.01), (0, -.01)], (nose(1.405) + .002, 0, 1.405), 'x', 40)
prism('Cab', red, [(-.036, 1.385), (.036, 1.385), (.018, 1.412), (.008, 1.402), (-.010, 1.432)], nose(1.4) + .012, nose(1.4) + .019, .001, 'yz')

# Headlamps in round bowls, indicators, wipers, visor.
for s in (-1, 1):
    at = (2.42, s * .70, 1.155)
    lathe('Cab', paint, [(.105, -.10), (.150, -.05), (.156, .03), (.146, .052), (.128, .052), (.128, .03), (.0, .02)], at, 'x', 56)
    lathe('Cab', chrome, [(.150, .040), (.149, .058), (.139, .068), (.126, .064), (.122, .050), (.09, .022), (.04, .004), (0, .0)], at, 'x', 56)
    lathe('Lamps', plain('Lens', (.75, .75, .72), .08, 0., 0.), [(.128, .056), (.11, .069), (.07, .079), (.03, .084), (0, .085)], at, 'x', 48)
    lathe('Cab', rubber, [(.040, -.02), (.042, .012), (.034, .014), (0, .014)], (2.395, s * .845, 1.335), 'x', 24)
    lathe('Lamps', plain('Amber', (.75, .22, .02), .2, 0., 0.), [(.034, .012), (.028, .028), (.012, .036), (0, .037)], (2.395, s * .845, 1.335), 'x', 24)
    base = Vector((nose(1.575) + .012, s * .40, 1.565))
    tip = Vector((nose(1.97) + .016, s * .17, 1.97))
    rod('Cab', black, (base.x - .03, base.y, base.z), (base.x + .015, base.y, base.z), .014)
    pipe('Cab', black, [base, base.lerp(tip, .55)], .005)
    beam('Cab', rubber, base.lerp(tip, .28), tip, .010, .014, .002)
    # Mirrors on hooped arms.
    a = Vector((2.10, s * (half(1.62) + .0), 1.60))
    b = Vector((1.98, s * (half(2.10) + .0), 2.08))
    pipe('Cab', black, [a, a + Vector((.13, s * .17, .10)), Vector((2.20, s * 1.10, 1.98)), b], .009, corner=.05)
    box('Cab', black, (2.20, s * 1.115, 1.86), (.035, .155, .27), .014, segments=3)
    box('Cab', chrome, (2.181, s * 1.115, 1.86), (.004, .135, .25), .001)
bm = bmesh.new()
rows = []
for k, (dx, z) in enumerate(((.035, 2.235), (.10, 2.215), (.17, 2.175), (.172, 2.165), (.10, 2.203), (.030, 2.223))):
    rows.append([bm.verts.new((nose(2.16) + dx - .10 * (abs(j - 12) / 12) ** 3, .80 * (j - 12) / 12, z)) for j in range(25)])
for i in range(6):
    for j in range(24):
        bm.faces.new((rows[i][j], rows[i][j + 1], rows[(i + 1) % 6][j + 1], rows[(i + 1) % 6][j]))
bm.faces.new([r[0] for r in rows])
bm.faces.new([r[-1] for r in reversed(rows)])
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
keep('Cab', raw_object(bm), red, 0.)
for y in (-.6, 0, .6):
    rod('Cab', steel, (nose(2.1) + .01, y, 2.13), (nose(2.16) + .12, y, 2.195), .007)


def arc(group, m, x, z, r0, r1, y0, y1, a0, a1, steps=40, bevel=.004):
    outline = [(x + r1 * cos(radians(a0 + (a1 - a0) * i / steps)), z + r1 * sin(radians(a0 + (a1 - a0) * i / steps))) for i in range(steps + 1)]
    outline += [(x + r0 * cos(radians(a1 + (a0 - a1) * i / steps)), z + r0 * sin(radians(a1 + (a0 - a1) * i / steps))) for i in range(steps + 1)]
    return prism(group, m, outline, y0, y1, bevel)


# Front wings: liner, flare and rolled lip. Rear guards on stays.
for s in (-1, 1):
    a, b = sorted((s * .60, s * 1.085))
    arc('Cab', steel, 1.55, .48, .625, .637, a, b, 14, 166)
    a, b = sorted((s * .97, s * 1.095))
    arc('Cab', red, 1.55, .48, .630, .652, a, b, 8, 172)
    lip = [(1.55 + .645 * cos(radians(t)), s * 1.095, .48 + .645 * sin(radians(t))) for t in range(8, 173, 4)]
    pipe('Cab', red, lip, .013)
    a, b = sorted((s * .76, s * 1.09))
    arc('Frame', steel, -1.55, .50, .588, .598, a, b, 22, 158)
    box('Frame', rubber, (-2.17, s * .925, .56), (.012, .32, .36), .003)
    box('Frame', rubber, (.955, s * .93, .60), (.012, .26, .30), .003)
    # Step below the door.
    pipe('Frame', steel, [(2.30, s * .98, .80), (2.30, s * 1.02, .56), (2.30, s * 1.02, .54), (2.30, s * .80, .54)], .011, corner=.03)
    box('Frame', zinc, (2.29, s * .93, .545), (.17, .20, .018), .004)

# Bumper, hooks, plate and bell.
prism('Frame', cream, rounded([(-1.04, .63), (1.04, .63), (1.06, .73), (1.04, .84), (-1.04, .84), (-1.06, .73)], .03), 2.56, 2.60, .010, 'yz', segments=3)
for z in (.64, .83):
    box('Frame', cream, (2.545, 0, z), (.07, 2.06, .018), .005)
for s in (-1, 1):
    beam('Frame', steel, (2.30, s * .36, .76), (2.57, s * .36, .745), .07, .11)
    pipe('Frame', steel, [(2.59, s * .58, .74), (2.69, s * .58, .74), (2.71, s * .58, .70), (2.66, s * .58, .67)], .016, corner=.03)
    lathe('Frame', black, [(.03, -.06), (.066, -.02), (.07, .02), (.06, .03), (0, .02)], (2.64, s * .80, .91), 'x', 36)
    lathe('Lamps', plain('Fog lens', (.72, .58, .22), .1, 0., 0.), [(.059, .028), (.04, .036), (0, .04)], (2.64, s * .80, .91), 'x', 32)
    rod('Frame', steel, (2.60, s * .80, .84), (2.62, s * .80, .87), .010)
    for z in (.68, .79):
        for y in (.30, .95):
            rod('Frame', zinc, (2.60, s * y, z), (2.611, s * y, z), .012, sides=6)
box('Frame', letters, (2.606, 0, .735), (.008, .44, .11), .003)
lathe('Frame', brass, [(.0, .07), (.022, .068), (.036, .05), (.046, -.02), (.062, -.055), (.060, -.058), (.040, -.02), (0, .04)], (2.72, .33, .58), 'z', 40)
pipe('Frame', board, [(2.61, .33, .66), (2.72, .33, .66), (2.72, .33, .64)], .008, corner=.02)


def words(group, m, text, size, place, thick=.0012):
    cu = bpy.data.curves.new('t', 'FONT')
    cu.body = text
    cu.size = size
    cu.align_x = 'CENTER'
    cu.align_y = 'CENTER'
    cu.extrude = thick
    cu.resolution_u = 3
    o = bpy.data.objects.new('t', cu)
    bpy.context.collection.objects.link(o)
    o.matrix_world = place
    bpy.context.view_layer.update()
    return keep(group, o, m, 0.)


front = Matrix.Rotation(pi / 2, 4, 'Z') @ Matrix.Rotation(pi / 2, 4, 'X')
right = Matrix.Rotation(pi / 2, 4, 'X')
left = Matrix.Rotation(pi, 4, 'Z') @ right
words('Frame', black, 'MH 1418', .092, Matrix.Translation((2.611, 0, .733)) @ front)
for s, turn in ((-1, right), (1, left)):
    y = s * (half(1.395) + .001)
    words('Cab', letters, 'MURMELHORN', .088, Matrix.Translation((1.56, y, 1.395)) @ turn)
    words('Cab', letters, 'ALPINE DAIRY  No 7', .050, Matrix.Translation((1.56, s * (half(1.312) + .001), 1.312)) @ turn)

# Roof rack with a rolled tarpaulin, a shovel and rope.
canvas = plain('Canvas', (.105, .115, .070), .9, 0., .3, 90.)
rope = plain('Rope', (.36, .27, .16), .9, 0., .5, 200.)
for z, r in ((2.375, .013), (2.475, .011)):
    pipe('Cab', steel, [(1.02, -.66, z), (1.90, -.66, z), (1.90, .66, z), (1.02, .66, z)], r, True, corner=.09)
for x in (1.02, 1.32, 1.61, 1.90):
    for s in (-1, 1):
        rod('Cab', steel, (x, s * .66, 2.29), (x, s * .66, 2.475), .010, sides=10)
    rod('Cab', steel, (x, -.66, 2.375), (x, .66, 2.375), .010, sides=10)
bm = bmesh.new()
rows = []
for i in range(41):
    u = i / 40
    y = -.60 + 1.2 * u
    tie = 1. - .16 * sum(math_bump for math_bump in [2.718 ** (-((u - c) / .018) ** 2) for c in (.2, .5, .8)])
    rows.append([bm.verts.new((1.22 + .105 * tie * cos(a) * (1 + .05 * sin(5 * a + 9 * u)), y, 2.482 + .092 * tie * sin(a) * (1 + .06 * sin(3 * a + 21 * u)))) for a in [tau * k / 28 for k in range(28)]])
for p, q in zip(rows, rows[1:]):
    for k in range(28):
        bm.faces.new((p[k], p[(k + 1) % 28], q[(k + 1) % 28], q[k]))
bm.faces.new(rows[0])
bm.faces.new(list(reversed(rows[-1])))
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
keep('Cab', raw_object(bm), canvas, 0., angle=50.)
for u in (.2, .5, .8):
    y = -.60 + 1.2 * u
    pipe('Cab', rope, [(1.22 + .096 * cos(a), y, 2.482 + .085 * sin(a)) for a in [tau * k / 20 for k in range(20)]], .009, True)
for k in range(5):
    r = .150 - .004 * k
    pipe('Cab', rope, [(1.66 + r * cos(a) + .006 * sin(3 * a + k), .22 + r * sin(a), 2.395 + .017 * k) for a in [tau * j / 36 for j in range(36)]], .0105, True)
rod('Cab', board, (1.38, -.50, 2.402), (1.80, .42, 2.402), .016)
prism('Cab', steel, rounded([(-.10, -.14), (.10, -.14), (.115, .10), (0, .17), (-.115, .10)], .03), -.004, .004, .002, 'xy',
      Matrix.Translation((1.44, -.44, 2.408)) @ Matrix.Rotation(radians(155), 4, 'Z'))

# Exhaust stack with a slotted shield, on the side the camera sees.
pipe('Frame', steel, [(.30, -.42, .66), (.70, -.42, .66), (.845, -.60, .70), (.845, -.83, .80), (.845, -.83, 1.3), (.845, -.83, 2.52), (.80, -.83, 2.62)], .033, corner=.10, sides=14)
for i in range(9):
    lathe('Frame', zinc, [(.047, -.034), (.052, -.034), (.052, .034), (.047, .034)], (.845, -.83, 1.36 + i * .088), 'z', 28)
for z in (1.31, 2.12):
    box('Frame', steel, (.872, -.80, z), (.05, .10, .03), .004)

# Chassis: channel rails, cross-members, springs, tank, boxes.
for s in (-1, 1):
    c = [(0, -.095), (.065, -.095), (.065, -.083), (.012, -.083), (.012, .083), (.065, .083), (.065, .095), (0, .095)]
    prism('Frame', steel, [(s * (.40 - a), .84 + b) for a, b in c], -2.56, 2.44, .003, 'yz')
    for x in (1.55, -1.55):
        for k in range(6):
            r = .60 - k * .075
            pts = [(x + r * u, s * .52, .665 - .016 * k + .10 * (u * r / .6) ** 2) for u in [-1 + i / 8 for i in range(17)]]
            for a, b in zip(pts, pts[1:]):
                beam('Frame', steel, a, b, .012, .062, 0.)
        box('Frame', steel, (x, s * .52, .625), (.13, .085, .12), .006)
        for e in (-1, 1):
            box('Frame', steel, (x + e * .60, s * .49, .80), (.07, .07, .13), .008)
            pipe('Frame', steel, [(x + e * .045, s * .475, .56), (x + e * .045, s * .475, .70), (x + e * .045, s * .565, .70), (x + e * .045, s * .565, .56)], .009, corner=.02)
        rod('Frame', red, (x + .16, s * .60, .55), (x + .26, s * .46, .92), .030)
        rod('Frame', zinc, (x + .14, s * .625, .50), (x + .20, s * .54, .70), .014)
    for x in (-2.35, -1.95, -1.15, -.75, -.35, .05, .45):
        box('Frame', steel, (x, s * .70, .985), (.055, .60, .085), .004)
for x in (-2.50, -1.10, -.2, .7, 2.05):
    box('Frame', steel, (x, 0, .84), (.09, .76, .13), .006)
for s in (-1, 1):
    box('Frame', steel, (-.92, s * .40, 1.0), (3.36, .07, .12), .005)
lathe('Frame', zinc, [(0, -.36), (.17, -.36), (.195, -.345), (.20, -.33), (.20, .33), (.195, .345), (.17, .36), (0, .36)], (.10, -.74, .70), 'x', 56)
for x in (-.12, .32):
    pipe('Frame', steel, [(x, -.74 + .206 * cos(a), .70 + .206 * sin(a)) for a in [tau * k / 32 for k in range(32)]], .010, True)
    box('Frame', steel, (x, -.52, .84), (.05, .24, .05), .005)
lathe('Frame', black, [(0, .05), (.035, .05), (.040, .04), (.040, 0), (0, 0)], (.02, -.80, .895), 'z', 28)
box('Frame', steel, (.10, .74, .72), (.62, .40, .36), .014, segments=3)
for x in (-.08, .28):
    box('Frame', zinc, (x, .945, .78), (.05, .014, .07), .003)
for i in range(2):
    lathe('Frame', red, [(0, -.30), (.06, -.295), (.085, -.26), (.085, .26), (.06, .295), (0, .30)], (-.78, .62 + i * .19, .80), 'x', 32)
box('Frame', steel, (1.25, 0, .72), (.95, .52, .44), .03, segments=3)
rod('Frame', steel, (.80, 0, .66), (.35, 0, .62), .13, .09)
rod('Frame', zinc, (.35, 0, .62), (-1.42, 0, .52), .036)

# Bed: deck, edge rails, stakes, boards, headboard, tailgate.
FLOOR = 1.22
for i in range(10):
    y = -.98 + .098 + i * .196
    box('Bed', deck, (-.92, y, FLOOR - .026 + luck.uniform(-.002, .002)), (3.24, .190, .052), .004)
for s in (-1, 1):
    box('Frame', red, (-.92, s * 1.012, FLOOR - .055), (3.36, .055, .13), .008)
    for k in range(2):
        box('Bed', board, (-.92 + luck.uniform(-.006, .006), s * .999, FLOOR + .105 + k * .198), (3.26, .036, .182), .005)
    for x in (-2.44, -1.68, -.92, -.16, .60):
        box('Frame', red, (x, s * 1.043, FLOOR + .14), (.062, .048, .54), .005)
        for k in range(2):
            for e in (-.045, .045):
                rod('Frame', zinc, (x, s * 1.066, FLOOR + .105 + k * .198 + e), (x, s * 1.074, FLOOR + .105 + k * .198 + e), .009, sides=6)
    for x in (-2.0, -1.3, -.55, .2):
        pipe('Frame', zinc, [(x, s * 1.045, FLOOR - .10), (x, s * 1.075, FLOOR - .10), (x, s * 1.075, FLOOR - .15), (x, s * 1.045, FLOOR - .15)], .007, corner=.012)
    box('Frame', red, (-2.565, s * .985, FLOOR + .20), (.06, .07, .50), .005)
    pts = [Vector((-2.60, s * .90, FLOOR + .38)).lerp(Vector((-2.45, s * 1.01, FLOOR + .40)), k / 9) - Vector((0, 0, .05 * sin(pi * k / 9))) for k in range(10)]
    pipe('Frame', zinc, pts, .006)
    lathe('Frame', black, [(.02, -.02), (.058, -.01), (.06, .02), (.052, .024), (0, .024)], (-2.605, s * .80, 1.03), 'x', 32)
    lathe('Lamps', plain('Red lens', (.55, .015, .01), .16, 0., 0.), [(0, -.055), (.02, -.053), (.045, -.042), (.052, -.024)], (-2.585, s * .80, 1.03), 'x', 28)
for k in range(2):
    box('Bed', cross, (-2.545, 0, FLOOR + .105 + k * .205), (.036, 1.93, .190), .005)
for y in (-.7, 0, .7):
    box('Frame', steel, (-2.568, y, FLOOR + .19), (.010, .06, .42), .002)
box('Frame', red, (-2.565, 0, FLOOR - .055), (.055, 2.05, .13), .008)
box('Frame', red, (.735, 0, FLOOR - .055), (.07, 2.05, .13), .008)
for k in range(4):
    box('Bed', cross, (.715, 0, FLOOR + .105 + k * .200), (.036, 1.96, .186), .005)
for y in (-.96, -.34, .34, .96):
    box('Frame', red, (.758, y, FLOOR + .47), (.048, .062, 1.10), .005)
pipe('Frame', red, [(.758, -.96, FLOOR + 1.0), (.758, .96, FLOOR + 1.0)], .022)
for i in range(15):
    y = -.84 + i * .12
    rod('Frame', steel, (.752, y, FLOOR + .80), (.752, y, FLOOR + 1.0), .007, sides=8)

# Glass.
glass = plain('Glass', (.05, .06, .06), .05, 0., 0.)


def sheet(rows):
    bm = bmesh.new()
    grid = [[bm.verts.new(p) for p in row] for row in rows]
    for a, b in zip(grid, grid[1:]):
        for i in range(len(a) - 1):
            bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
    return keep('Glass', raw_object(bm), glass, 0.)


STEPS = [1.565 + .5625 * k / 8 for k in range(9)]
for s in (-1, 1):
    sheet([[(1.08 + (2.085 - .32 * (z - 1.565) - 1.08) * i / 6, s * (half(z) - .014), z) for i in (range(7) if s > 0 else range(6, -1, -1))] for z in reversed(STEPS)])
    sheet([[(nose(z) - .014, y, z) for y in ([.02 + .75 * i / 6 for i in range(7)] if s > 0 else [-.77 + .75 * i / 6 for i in range(7)])] for z in STEPS])
sheet([[(.905, y, z) for y in (.54, 0, -.54)] for z in (1.62, 1.85, 2.08)])
print({g: len(p) for g, p in pieces.items()})
