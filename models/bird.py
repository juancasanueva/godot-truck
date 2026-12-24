# Blender payload: a mountain chough, sitting and flying. Send kit.py first.
# scenery/birds/bird.gdshader colours it and moves its wings. The vertex colours tell what a part is made of
# (green: 0 feather, .5 bill, .75 leg, 1 eye) and, for wings, how far out a point lies (red).
clear()


def bird(name, flying):
    parts = []
    lean = .10 if flying else .55
    ball(parts, (0, 0, 0), (.120, .055, .052), lean)
    ball(parts, (.045 * cos(lean) * 1.3, 0, .045 * sin(lean) * 1.3 + .004), (.070, .050, .050), lean)
    head = (.135, 0, .020) if flying else (.092, 0, .108)
    ball(parts, head, (.037, .031, .031))
    limb(parts, [(.05, 0, .02 if flying else .045, .043), (*head, .030)])
    tail = [(-.10, 0, -.012, .024), (-.225, 0, -.030, .016)] if flying else [(-.075, 0, -.058, .024), (-.180, 0, -.125, .014)]
    limb(parts, tail)
    body = merge(parts, .0055, 5, 700)
    for v in body.data.vertices:
        # The tail is a flat fan.
        far = step(-.09, -.20, v.co.x)
        v.co.y *= 1. + 1.6 * far
    paint(body, (0., 0., 0.))
    items = [body]
    o = tube([(head[0] + .026, 0, head[2] - .002), (head[0] + .050, 0, head[2] - .005), (head[0] + .070, 0, head[2] - .014)], [.0095, .0065, .001], 8, 1., 1.)
    paint(o, (0., .5, 0.))
    items.append(o)
    for s_ in (-1, 1):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=1, radius=.0055)
        o = raw_object(bm)
        o.data.transform(Matrix.Translation((head[0] + .017, s_ * .026, head[2] + .007)))
        paint(o, (0., 1., 0.))
        items.append(o)
        if flying:
            # A wing is a thin plate: leading edge, trailing edge, and fingers at the tip.
            outline = [(.075, .0), (.092, .10), (.080, .20), (.040, .30), (-.005, .385), (-.022, .375), (-.020, .335), (-.050, .345), (-.055, .30), (-.085, .295), (-.082, .22), (-.092, .13), (-.085, .0)]
            bm = bmesh.new()
            rows = 9
            grid = []
            for r in range(rows + 1):
                y = .385 * r / rows
                front, back = [max([x_at(outline, y, k)]) for k in (0, 1)]
                grid.append([bm.verts.new((front + (back - front) * c / 4, s_ * (.030 + y), .016 + .018 * sin(pi * c / 4) * (1. - r / rows))) for c in range(5)])
            for a, b in zip(grid, grid[1:]):
                for c in range(4):
                    bm.faces.new((a[c], a[c + 1], b[c + 1], b[c]))
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            o = raw_object(bm)
            o.data.shade_smooth()
            paint(o, [(max(abs(v.co.y) - .030, 0.) / .385, 0., 0.) for v in o.data.vertices])
        else:
            parts = []
            ball(parts, (-.035, s_ * .043, -.012), (.125, .020, .046), lean + .12)
            limb(parts, [(-.09, s_ * .036, -.052, .022), (-.165, s_ * .022, -.105, .010)])
            o = merge(parts, .006, 3, 220)
            paint(o, (0., 0., 0.))
            items.append(o)
            o = tube([(.012, s_ * .022, -.045), (.010, s_ * .022, -.095)], [.0045, .0040], 6, 1., 1.)
            paint(o, (0., .75, 0.))
            items.append(o)
            o = tube([(-.018, s_ * .022, -.097), (.034, s_ * .024, -.097)], [.0045, .003], 6, 1., 1.)
            paint(o, (0., .75, 0.))
        items.append(o)
    return fuse(items, name)


def x_at(outline, y, side):
    """Where the front (0) or the back (1) edge of the wing is, so far out."""
    top = 4
    points = outline[:top + 1] if side == 0 else outline[top:][::-1]
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        lo, hi = min(y0, y1), max(y0, y1)
        if lo <= y <= hi and hi > lo:
            return x0 + (x1 - x0) * (y - y0) / (y1 - y0)
    return points[-1][0]


export_painted([bird('Sitting', False), bird('Flying', True)], 'scenery/birds/bird.glb')
