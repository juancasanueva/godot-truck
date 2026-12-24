# Blender payload, sent before every model script through the Blender MCP (safe mode).
# Shapes are collected per group with a material each, then unwrapped and baked to one set of textures.
import bpy
import bmesh
import random
from math import sin, cos, pi, tau, radians, hypot, atan2
from mathutils import Vector, Matrix

# REPO is the project folder, ending in a slash. It is set by a line sent before this file, because
# safe mode does not let a script ask where it is.
RAW = REPO + "models/source/"
luck = random.Random(5)


def clear():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for pool in (bpy.data.meshes, bpy.data.curves, bpy.data.materials, bpy.data.images):
        for item in list(pool):
            if item.users == 0:
                pool.remove(item)


# --- Shader nodes ---------------------------------------------------------------------------------

def put(t, socket, value):
    if value is None:
        return
    if isinstance(value, bpy.types.NodeSocket):
        t.links.new(value, socket)
    elif isinstance(value, (tuple, list)) and len(value) == 3 and socket.type == 'RGBA':
        socket.default_value = (*value, 1)
    else:
        socket.default_value = value


def node(t, kind, **sockets):
    n = t.nodes.new(kind)
    for name, value in sockets.items():
        put(t, n.inputs[name.replace('_', ' ')], value)
    return n


def calc(t, op, a, b=None, c=None, clamp=False):
    n = t.nodes.new('ShaderNodeMath')
    n.operation = op
    n.use_clamp = clamp
    for i, v in enumerate((a, b, c)):
        put(t, n.inputs[i], v)
    return n.outputs[0]


def blend(t, fac, a, b, mode='MIX'):
    n = t.nodes.new('ShaderNodeMix')
    n.data_type = 'RGBA'
    n.blend_type = mode
    n.clamp_factor = True
    put(t, n.inputs[0], fac)
    put(t, n.inputs[6], a)
    put(t, n.inputs[7], b)
    return n.outputs[2]


def fade(t, value, lo, hi, a=0., b=1.):
    n = t.nodes.new('ShaderNodeMapRange')
    n.interpolation_type = 'SMOOTHSTEP'
    for i, v in enumerate((value, lo, hi, a, b)):
        put(t, n.inputs[i], v)
    return n.outputs[0]


def noise(t, scale, detail=4., rough=.55, at=None, stretch=None, warp=0.):
    if at is None:
        at = t.nodes.new('ShaderNodeNewGeometry').outputs['Position']
    if stretch:
        n = t.nodes.new('ShaderNodeVectorMath')
        n.operation = 'MULTIPLY'
        put(t, n.inputs[0], at)
        n.inputs[1].default_value = stretch
        at = n.outputs[0]
    n = node(t, 'ShaderNodeTexNoise', Vector=at, Scale=scale, Detail=detail, Roughness=rough, Distortion=warp)
    return n.outputs[0]


def photo(t, path, scale=1., at=None, data=False, box=True):
    n = t.nodes.new('ShaderNodeTexImage')
    n.image = bpy.data.images.load(RAW + path, check_existing=True)
    if data:
        n.image.colorspace_settings.name = 'Non-Color'
    if box:
        n.projection = 'BOX'
        n.projection_blend = .2
    if at is None:
        at = t.nodes.new('ShaderNodeNewGeometry').outputs['Position']
    m = node(t, 'ShaderNodeMapping', Vector=at)
    m.inputs['Scale'].default_value = (scale, scale, scale)
    t.links.new(m.outputs[0], n.inputs['Vector'])
    return n.outputs['Color']


def parts_offset(t, amount=7.):
    """Position moved by a random step per part, so no two planks share a grain."""
    a = t.nodes.new('ShaderNodeAttribute')
    a.attribute_name = 'part'
    s = t.nodes.new('ShaderNodeVectorMath')
    s.operation = 'SCALE'
    t.links.new(a.outputs['Color'], s.inputs[0])
    s.inputs['Scale'].default_value = amount
    v = t.nodes.new('ShaderNodeVectorMath')
    v.operation = 'ADD'
    t.links.new(t.nodes.new('ShaderNodeNewGeometry').outputs['Position'], v.inputs[0])
    t.links.new(s.outputs[0], v.inputs[1])
    return v.outputs[0], a.outputs['Color']


def finish_material(m, color, rough, metal, normal=None, ao=None):
    """Stores the three channels the bake needs next to a normal preview shader."""
    t = m.node_tree
    p = node(t, 'ShaderNodeBsdfPrincipled', Base_Color=color, Roughness=rough, Metallic=metal)
    if normal is not None:
        t.links.new(normal, p.inputs['Normal'])
    out = t.nodes.new('ShaderNodeOutputMaterial')
    t.links.new(p.outputs[0], out.inputs[0])
    for tag, value in (('bake_color', color), ('bake_orm', None)):
        e = t.nodes.new('ShaderNodeEmission')
        e.name = tag
        if tag == 'bake_color':
            put(t, e.inputs[0], value)
        else:
            c = t.nodes.new('ShaderNodeCombineColor')
            put(t, c.inputs[0], ao if ao is not None else 1.)
            put(t, c.inputs[1], rough)
            put(t, c.inputs[2], metal)
            t.links.new(c.outputs[0], e.inputs[0])
    return m


def fresh(name):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.node_tree.nodes.clear()
    return m


MUD = (.150, .108, .070)
DUST = (.30, .245, .18)


def worn(name, color, rough=.45, metal=0., chip=.5, rust=.5, mud=.6, dust=.4, upper=None, split=0., bump=.15,
         mud_low=.45, mud_high=1.25, under=(.23, .22, .21), base=None, grain=None):
    """Any hard surface: a finish chipped at its edges, rust, mud from below and dust from above.
    `upper` paints everything over the height `split` in a second colour."""
    m = fresh(name)
    t = m.node_tree
    g = t.nodes.new('ShaderNodeNewGeometry')
    place = t.nodes.new('ShaderNodeSeparateXYZ')
    t.links.new(g.outputs['Position'], place.inputs[0])
    facing = t.nodes.new('ShaderNodeSeparateXYZ')
    t.links.new(g.outputs['Normal'], facing.inputs[0])
    height = place.outputs[2]
    if base is None:
        base = color
    if upper:
        base = blend(t, fade(t, height, split - .002, split + .002), base, upper)
    wide = noise(t, 1.7, 5.)
    fine = noise(t, 23., 6., .62)
    grit = noise(t, 140., 3., .6)
    # Sun-bleached patches.
    base = blend(t, fade(t, wide, .42, .72, 0., .28), base, blend(t, .5, base, (.62, .55, .48)))
    base = blend(t, fade(t, fine, .3, .75, 0., .16), base, (.08, .06, .05))
    occ = node(t, 'ShaderNodeAmbientOcclusion', Distance=.22)
    occ.samples = 8
    ao = occ.outputs['AO']
    cavity = fade(t, ao, .95, .35)
    round_ = node(t, 'ShaderNodeBevel', Radius=.011)
    round_.samples = 6
    d = t.nodes.new('ShaderNodeVectorMath')
    d.operation = 'DOT_PRODUCT'
    t.links.new(round_.outputs[0], d.inputs[0])
    t.links.new(g.outputs['Normal'], d.inputs[1])
    edge = fade(t, d.outputs['Value'], .995, .90)
    scuff = calc(t, 'MULTIPLY', edge, fade(t, noise(t, 9., 7., .68), .60 - .22 * chip, .66 - .2 * chip), clamp=True)
    patch = fade(t, noise(t, 4.3, 9., .66), .74 - .16 * rust, .77 - .14 * rust)
    patch = calc(t, 'MULTIPLY', patch, fade(t, calc(t, 'ADD', cavity, fade(t, height, 1.5, .7, 0., .7)), .15, .8), clamp=True)
    bare = calc(t, 'MAXIMUM', scuff, patch)
    rusty = blend(t, fine, (.055, .024, .012), (.24, .085, .030))
    raw = blend(t, fade(t, noise(t, 31., 5.), .40, .58), rusty, under)
    halo = fade(t, noise(t, 4.3, 9., .66), .70 - .16 * rust, .77 - .14 * rust, 0., .55)
    shade = blend(t, calc(t, 'MULTIPLY', halo, fade(t, height, 1.6, .8, .2, 1.)), base, (.20, .085, .035))
    shade = blend(t, bare, shade, raw)
    # Runs of dirt below ledges and in corners.
    runs = calc(t, 'MULTIPLY', fade(t, noise(t, 1., 5., .6, stretch=(26., 26., 1.3)), .50, .72), .5)
    dirt = calc(t, 'ADD', calc(t, 'MULTIPLY', cavity, .75), runs)
    dirt = calc(t, 'MULTIPLY', dirt, fade(t, fine, .2, .6), clamp=True)
    shade = blend(t, calc(t, 'MULTIPLY', dirt, .85), shade, (.060, .046, .034))
    splash = calc(t, 'ADD', fade(t, height, mud_high, mud_low, 0., 1.), calc(t, 'MULTIPLY', calc(t, 'SUBTRACT', noise(t, 5., 8., .7), .5), 1.7))
    splash = calc(t, 'MULTIPLY', fade(t, splash, .62, .95), mud, clamp=True)
    drops = calc(t, 'MULTIPLY', fade(t, noise(t, 46., 2., .5), .66, .70), fade(t, height, mud_high + .5, mud_low, 0., mud), clamp=True)
    splash = calc(t, 'MAXIMUM', splash, drops)
    powder = calc(t, 'MULTIPLY', fade(t, facing.outputs[2], .25, .9), fade(t, wide, .25, .7, .35, 1.))
    powder = calc(t, 'MULTIPLY', powder, dust, clamp=True)
    shade = blend(t, powder, shade, DUST)
    shade = blend(t, splash, shade, blend(t, wide, MUD, DUST))
    matte = calc(t, 'ADD', rough, calc(t, 'MULTIPLY', calc(t, 'SUBTRACT', fine, .5), .22))
    matte = blend(t, bare, matte, (.72, .72, .72))
    matte = blend(t, calc(t, 'MAXIMUM', splash, calc(t, 'MAXIMUM', powder, calc(t, 'MULTIPLY', dirt, .6))), matte, (.92, .92, .92))
    alloy = calc(t, 'MULTIPLY', calc(t, 'MAXIMUM', metal, calc(t, 'MULTIPLY', scuff, .55)),
                 calc(t, 'SUBTRACT', 1., calc(t, 'MAXIMUM', splash, powder)), clamp=True)
    relief = calc(t, 'ADD', calc(t, 'MULTIPLY', bare, -.35), calc(t, 'MULTIPLY', splash, calc(t, 'ADD', .5, grit)))
    relief = calc(t, 'ADD', relief, calc(t, 'MULTIPLY', fine, .10))
    if grain is not None:
        relief = calc(t, 'ADD', relief, grain)
    b = node(t, 'ShaderNodeBump', Strength=bump * 3., Distance=.004, Height=relief)
    return finish_material(m, shade, matte, alloy, b.outputs[0], ao)


def timber(name, tint=(1., 1., 1.), scale=.9, source='weathered_planks', mud=.35, along='x', paint=None):
    """Weathered boards from a photographed plank set, offset per board, with old paint on them if asked."""
    m = fresh(name)
    t = m.node_tree
    at, rnd = parts_offset(t)
    # The photographed boards run up the image: lay that along the part, and wrap across it.
    x = t.nodes.new('ShaderNodeSeparateXYZ')
    t.links.new(at, x.inputs[0])
    flat = t.nodes.new('ShaderNodeCombineXYZ')
    long, wide, deep_ = {'x': (0, 1, 2), 'y': (1, 0, 2), 'z': (2, 0, 1)}[along]
    t.links.new(calc(t, 'ADD', x.outputs[wide], x.outputs[deep_]), flat.inputs[0])
    t.links.new(x.outputs[long], flat.inputs[1])
    at = flat.outputs[0]
    color = photo(t, source + '/' + source + '_diff_2k.jpg', scale, at, box=False)
    arm = t.nodes.new('ShaderNodeSeparateColor')
    t.links.new(photo(t, source + '/' + source + '_arm_2k.jpg', scale, at, True, False), arm.inputs[0])
    deep = photo(t, source + '/' + source + '_disp_2k.jpg', scale, at, True, False)
    v = t.nodes.new('ShaderNodeSeparateColor')
    t.links.new(rnd, v.inputs[0])
    color = blend(t, 1., color, tint, 'MULTIPLY')
    if paint:
        left = calc(t, 'ADD', noise(t, 17., 6., .62, at, (1., .22, 1.)), calc(t, 'MULTIPLY', deep, .35))
        coat = blend(t, fade(t, noise(t, 5., 5., .6, at), .3, .75, 0., .35), paint, tuple(c * .72 for c in paint))
        color = blend(t, fade(t, left, .50, .58), color, coat)
    color = blend(t, calc(t, 'MULTIPLY', v.outputs[1], .45), color, (.035, .026, .020))
    occ = node(t, 'ShaderNodeAmbientOcclusion', Distance=.16)
    occ.samples = 8
    ao = occ.outputs['AO']
    color = blend(t, fade(t, ao, .9, .3, 0., .7), color, (.030, .022, .016))
    stain = calc(t, 'MULTIPLY', fade(t, noise(t, 3.1, 7., .65), .48, .70), mud)
    color = blend(t, stain, color, DUST)
    b = node(t, 'ShaderNodeBump', Strength=.8, Distance=.004, Height=deep)
    return finish_material(m, color, calc(t, 'MAXIMUM', arm.outputs[1], .62), 0., b.outputs[0], ao)


def plain(name, color, rough=.6, metal=0., spots=.12, scale=60.):
    m = fresh(name)
    t = m.node_tree
    n = noise(t, scale, 5.)
    occ = node(t, 'ShaderNodeAmbientOcclusion', Distance=.1)
    occ.samples = 8
    ao = occ.outputs['AO']
    dark = tuple(c * .35 for c in color)
    c = blend(t, fade(t, n, .35, .75, 0., spots * 2.), color, dark)
    c = blend(t, fade(t, ao, .9, .3, 0., .6), c, dark)
    b = node(t, 'ShaderNodeBump', Strength=.35, Distance=.002, Height=n)
    return finish_material(m, c, calc(t, 'ADD', rough, calc(t, 'MULTIPLY', calc(t, 'SUBTRACT', n, .5), .2)), metal, b.outputs[0], ao)


# --- Shapes ---------------------------------------------------------------------------------------

pieces = {}


def keep(group, o, m, bevel=.004, segments=2, angle=34.):
    """Applies modifiers, tags the part and files it under its group."""
    bpy.context.view_layer.objects.active = o
    if bevel:
        b = o.modifiers.new('b', 'BEVEL')
        b.width = bevel
        b.segments = segments
        b.limit_method = 'ANGLE'
        b.angle_limit = radians(32)
        b.harden_normals = False
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    me.transform(o.matrix_world)
    if o.matrix_world.determinant() < 0:
        me.flip_normals()
    bpy.data.objects.remove(o, do_unlink=True)
    me.materials.clear()
    me.materials.append(m)
    for p in me.polygons:
        p.material_index = 0
    me.shade_smooth()
    me.set_sharp_from_angle(angle=radians(angle))
    a = me.color_attributes.get('part') or me.color_attributes.new('part', 'FLOAT_COLOR', 'POINT')
    c = (luck.random(), luck.random(), luck.random(), 1.)
    for d in a.data:
        d.color = c
    n = bpy.data.objects.new(group + '.part', me)
    bpy.context.collection.objects.link(n)
    pieces.setdefault(group, []).append(n)
    return n


def raw_object(bm, name='raw'):
    me = bpy.data.meshes.new(name)
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return o


def box(group, m, at, size, bevel=.006, turn=None, taper=None, segments=2):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.)
    for v in bm.verts:
        k = taper if taper and v.co.z > 0 else (1., 1.)
        v.co = Vector((v.co.x * size[0] * k[0], v.co.y * size[1] * k[1], v.co.z * size[2]))
    o = raw_object(bm)
    o.matrix_world = Matrix.Translation(at) @ (turn if turn else Matrix())
    return keep(group, o, m, bevel, segments)


def aim(a, b):
    a, b = Vector(a), Vector(b)
    return Matrix.Translation((a + b) / 2) @ (b - a).to_track_quat('Z', 'Y').to_matrix().to_4x4(), (b - a).length


def rod(group, m, a, b, r, r2=None, sides=20, bevel=.003):
    bm = bmesh.new()
    place, length = aim(a, b)
    bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=r, radius2=r if r2 is None else r2, depth=length)
    o = raw_object(bm)
    o.matrix_world = place
    return keep(group, o, m, bevel)


def beam(group, m, a, b, w, h, bevel=.004):
    bm = bmesh.new()
    place, length = aim(a, b)
    bmesh.ops.create_cube(bm, size=1.)
    for v in bm.verts:
        v.co = Vector((v.co.x * w, v.co.y * h, v.co.z * length))
    o = raw_object(bm)
    o.matrix_world = place
    return keep(group, o, m, bevel)


def lathe(group, m, profile, at, axis='y', sides=64, bevel=0., angle=34.):
    """Turns (radius, offset) pairs around an axis."""
    bm = bmesh.new()
    rings = []
    for r, h in profile:
        if r < 1e-5:
            rings.append([bm.verts.new((0, 0, h))])
        else:
            rings.append([bm.verts.new((r * cos(tau * i / sides), r * sin(tau * i / sides), h)) for i in range(sides)])
    for p, q in zip(rings, rings[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            ring = [p[i % len(p)], p[j % len(p)], q[j % len(q)], q[i % len(q)]]
            unique = []
            for v in ring:
                if v not in unique:
                    unique.append(v)
            if len(unique) > 2:
                bm.faces.new(unique)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = raw_object(bm)
    turn = {'z': Matrix(), 'y': Matrix.Rotation(-pi / 2, 4, 'X'), 'x': Matrix.Rotation(pi / 2, 4, 'Y')}[axis]
    o.matrix_world = Matrix.Translation(at) @ turn
    return keep(group, o, m, bevel, angle=angle)


def pipe(group, m, points, r, closed=False, sides=8, corner=0., angle=34.):
    """A tube through points, with rounded corners."""
    pts = [Vector(p) for p in points]
    if corner:
        soft = []
        n = len(pts)
        for i, p in enumerate(pts):
            if not closed and i in (0, n - 1):
                soft.append(p)
                continue
            a, b = pts[i - 1], pts[(i + 1) % n]
            u, v = (a - p), (b - p)
            c = min(corner, u.length * .49, v.length * .49)
            s, e = p + u.normalized() * c, p + v.normalized() * c
            for k in range(6):
                f = k / 5
                soft.append(s.lerp(p, f).lerp(p.lerp(e, f), f))
        pts = soft
    cu = bpy.data.curves.new('pipe', 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth = r
    cu.bevel_resolution = max(sides // 4, 1)
    cu.use_fill_caps = True
    s = cu.splines.new('POLY')
    s.points.add(len(pts) - 1)
    for p, q in zip(s.points, pts):
        p.co = (*q, 1)
    s.use_cyclic_u = closed
    o = bpy.data.objects.new('pipe', cu)
    bpy.context.collection.objects.link(o)
    bpy.context.view_layer.update()
    return keep(group, o, m, 0., angle=angle)


def prism(group, m, outline, y0, y1, bevel=.004, plane='xz', turn=None, segments=2):
    """Extrudes an outline drawn in (x, z), (x, y) or (y, z)."""
    o = prism_raw(outline, y0, y1, plane)
    if turn:
        o.matrix_world = turn
    return keep(group, o, m, bevel, segments)


def prism_raw(outline, y0, y1, plane='xz'):
    bm = bmesh.new()
    sides = []
    for d in (y0, y1):
        ring = []
        for a, b in outline:
            ring.append(bm.verts.new({'xz': (a, d, b), 'xy': (a, b, d), 'yz': (d, a, b)}[plane]))
        sides.append(ring)
    bm.faces.new(sides[0])
    bm.faces.new(sides[1])
    n = len(outline)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((sides[0][i], sides[0][j], sides[1][j], sides[1][i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return raw_object(bm)


def rounded(points, r, steps=5):
    """Rounds the corners of a 2D outline."""
    out = []
    n = len(points)
    for i in range(n):
        p = Vector(points[i])
        u, v = Vector(points[i - 1]) - p, Vector(points[(i + 1) % n]) - p
        c = min(r, u.length * .49, v.length * .49)
        s, e = p + u.normalized() * c, p + v.normalized() * c
        for k in range(steps + 1):
            f = k / steps
            out.append(tuple(s.lerp(p, f).lerp(p.lerp(e, f), f)))
    return out


def carve(o, cutter, solver='EXACT'):
    bpy.context.view_layer.objects.active = o
    b = o.modifiers.new('cut', 'BOOLEAN')
    b.operation = 'DIFFERENCE'
    b.object = cutter
    b.solver = solver
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    o.modifiers.clear()
    o.data = me
    bpy.data.objects.remove(cutter, do_unlink=True)


def twin(o, group=None):
    """Mirrors a part to the other side of the truck."""
    me = o.data.copy()
    me.transform(Matrix.Scale(-1, 4, (0, 1, 0)))
    me.flip_normals()
    n = bpy.data.objects.new(o.name, me)
    bpy.context.collection.objects.link(n)
    for g, items in pieces.items():
        if o in items:
            items.append(n)
            break
    return n


# --- Baking ---------------------------------------------------------------------------------------

def only(o):
    for other in bpy.context.selected_objects:
        other.select_set(False)
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def gather(group, name):
    items = pieces.pop(group)
    for other in bpy.context.selected_objects:
        other.select_set(False)
    for o in items:
        o.select_set(True)
    bpy.context.view_layer.objects.active = items[0]
    with bpy.context.temp_override(active_object=items[0], selected_editable_objects=items, selected_objects=items):
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = name
    o.data.name = name
    return o


def unwrap(o, margin=.003, angle=66.):
    only(o)
    while o.data.uv_layers:
        o.data.uv_layers.remove(o.data.uv_layers[0])
    o.data.uv_layers.new(name='UVMap')
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=radians(angle), island_margin=margin, area_weight=0., correct_aspect=True, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode='OBJECT')


def bake(o, size, folder, samples=6, near=()):
    """Color, occlusion-roughness-metal and normal maps, then one plain material that uses them.
    Only the objects named in `near` darken the corners of this one."""
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    s.cycles.samples = samples
    s.cycles.use_denoising = False
    s.render.bake.margin = 6
    s.render.bake.use_selected_to_active = False
    away = []
    o.hide_render = False
    for other in bpy.data.objects:
        if other != o and other.name not in near and not other.hide_render:
            other.hide_render = True
            away.append(other)
    only(o)
    made = {}
    for kind in ('color', 'orm', 'normal'):
        image = bpy.data.images.new(o.name + '_' + kind, size, size, alpha=False, float_buffer=False)
        if kind != 'color':
            image.colorspace_settings.name = 'Non-Color'
        for m in o.data.materials:
            t = m.node_tree
            n = t.nodes.get('bake_target') or t.nodes.new('ShaderNodeTexImage')
            n.name = 'bake_target'
            n.image = image
            t.nodes.active = n
            out = next(x for x in t.nodes if x.type == 'OUTPUT_MATERIAL')
            source = next(x for x in t.nodes if x.type == 'BSDF_PRINCIPLED') if kind == 'normal' else t.nodes['bake_' + kind]
            t.links.new(source.outputs[0], out.inputs[0])
        bpy.ops.object.bake(type='NORMAL' if kind == 'normal' else 'EMIT', margin=6)
        image.filepath_raw = REPO + folder + o.name + '_' + kind + '.png'
        image.file_format = 'PNG'
        image.save()
        made[kind] = image
    for other in away:
        other.hide_render = False
    wear(o, made)
    return made


def wear(o, made):
    m = fresh(o.name)
    t = m.node_tree
    p = t.nodes.new('ShaderNodeBsdfPrincipled')
    out = t.nodes.new('ShaderNodeOutputMaterial')
    t.links.new(p.outputs[0], out.inputs[0])
    c = t.nodes.new('ShaderNodeTexImage')
    c.image = made['color']
    t.links.new(c.outputs[0], p.inputs['Base Color'])
    r = t.nodes.new('ShaderNodeTexImage')
    r.image = made['orm']
    split = t.nodes.new('ShaderNodeSeparateColor')
    t.links.new(r.outputs[0], split.inputs[0])
    t.links.new(split.outputs[1], p.inputs['Roughness'])
    t.links.new(split.outputs[2], p.inputs['Metallic'])
    n = t.nodes.new('ShaderNodeTexImage')
    n.image = made['normal']
    nm = t.nodes.new('ShaderNodeNormalMap')
    t.links.new(n.outputs[0], nm.inputs['Color'])
    t.links.new(nm.outputs[0], p.inputs['Normal'])
    o.data.materials.clear()
    o.data.materials.append(m)
    for f in o.data.polygons:
        f.material_index = 0
    a = o.data.color_attributes.get('part')
    if a:
        o.data.color_attributes.remove(a)


def export(objects, path):
    """Meshes only: the game assigns the baked textures itself, with mipmaps and compression."""
    for other in bpy.context.selected_objects:
        other.select_set(False)
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.export_scene.gltf(filepath=REPO + path, export_format='GLB', use_selection=True, export_apply=True,
                              export_yup=True, export_materials='PLACEHOLDER', export_animations=False, export_tangents=True)


def count(objects):
    return {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objects}


# Living things are balls and limbs melted together. Their coats and movements are left to shaders, which
# find out from the vertex colours what every point belongs to.

def ball(parts, at, size, turn=0.):
    """An egg, its nose turned up by `turn`."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.)
    bmesh.ops.transform(bm, matrix=Matrix.Translation(at) @ Matrix.Rotation(-turn, 4, 'Y') @ Matrix.Diagonal((*size, 1.)), verts=bm.verts)
    parts.append(raw_object(bm))


def limb(parts, points):
    """A chain of (x, y, z, radius)."""
    for a, b in zip(points, points[1:]):
        bm = bmesh.new()
        place, length = aim(a[:3], b[:3])
        bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=a[3], radius2=b[3], depth=length)
        bmesh.ops.transform(bm, matrix=place, verts=bm.verts)
        parts.append(raw_object(bm))
    for p in points:
        ball(parts, p[:3], (p[3], p[3], p[3]))


def merge(parts, voxel, smooth, faces):
    """One skin over all the parts."""
    only(parts[0])
    for o in parts:
        o.select_set(True)
    bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    r = o.modifiers.new('r', 'REMESH')
    r.mode = 'VOXEL'
    r.voxel_size = voxel
    s = o.modifiers.new('s', 'SMOOTH')
    s.factor = .5
    s.iterations = smooth
    dg = bpy.context.evaluated_depsgraph_get()
    n = len(o.evaluated_get(dg).data.polygons) * 2
    d = o.modifiers.new('d', 'DECIMATE')
    d.ratio = min(1., faces / n)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    bpy.data.objects.remove(o, do_unlink=True)
    me.shade_smooth()
    n = bpy.data.objects.new('part', me)
    bpy.context.collection.objects.link(n)
    return n


def step(a, b, x):
    f = min(max((x - a) / (b - a), 0.), 1.)
    return f * f * (3. - 2. * f)


def paint(o, colors):
    """Writes the vertex colours: one for all, or a list with one for every vertex."""
    a = o.data.color_attributes.new('Color', 'FLOAT_COLOR', 'POINT')
    for i, d in enumerate(a.data):
        d.color = (*(colors[i] if isinstance(colors, list) else colors), 1.)
    o.data.color_attributes.active_color = a


def tube(points, radii, sides=12, wide=1.25, high=.85):
    """Rings along a curve, a little flattened, closed at the far end: a horn or a rope."""
    bm = bmesh.new()
    rings = []
    for k, p in enumerate(points):
        p = Vector(p)
        way = (Vector(points[min(k + 1, len(points) - 1)]) - Vector(points[max(k - 1, 0)])).normalized()
        q = way.to_track_quat('Z', 'Y').to_matrix()
        rings.append([bm.verts.new(p + q @ Vector((radii[k] * wide * cos(tau * i / sides), radii[k] * high * sin(tau * i / sides), 0))) for i in range(sides)])
    for p, q in zip(rings, rings[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            bm.faces.new((p[i], p[j], q[j], q[i]))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = raw_object(bm)
    o.data.shade_smooth()
    return o


def turned_shell(profile, sides=20, flat=1.):
    """A thin bell: (radius, height) going round."""
    bm = bmesh.new()
    rings = [[bm.verts.new((r * cos(tau * i / sides), r * flat * sin(tau * i / sides), z)) for i in range(sides)] for r, z in profile]
    for p, q in zip(rings, rings[1:]):
        for i in range(sides):
            bm.faces.new((p[i], p[(i + 1) % sides], q[(i + 1) % sides], q[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = raw_object(bm)
    o.data.shade_smooth()
    return o


def fuse(items, name):
    """One object from several, unwrapped, with no material of its own."""
    only(items[0])
    for o in items:
        o.select_set(True)
    bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = o.data.name = name
    o.data.materials.clear()
    unwrap(o, .003)
    return o


def export_painted(made, path):
    """Shapes with vertex colours and without materials."""
    for o in made:
        print(o.name, [round(d, 3) for d in o.dimensions], [round(min(v.co[k] for v in o.data.vertices), 3) for k in range(3)])
    print(count(made))
    for other in bpy.context.selected_objects:
        other.select_set(False)
    for o in made:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=REPO + path, export_format='GLB', use_selection=True, export_apply=True, export_yup=True, export_materials='PLACEHOLDER',
                              export_animations=False, export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True)
