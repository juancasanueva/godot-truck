# Blender payload: the freight, bridge timber and roadside things. Send kit.py first.
clear()
steel = worn('Churn steel', (.40, .40, .39), .34, 1., chip=.3, rust=.25, mud=.25, dust=.3, mud_low=-.4, mud_high=.25, under=(.3, .3, .3))
rind = fresh('Rind')
t = rind.node_tree
g = t.nodes.new('ShaderNodeNewGeometry')
sp = t.nodes.new('ShaderNodeSeparateXYZ')
t.links.new(g.outputs['Position'], sp.inputs[0])
wide, fine, pores = noise(t, 6., 6., .6), noise(t, 34., 8., .7), noise(t, 160., 3., .6)
c = blend(t, fade(t, wide, .30, .70), (.42, .20, .055), (.60, .34, .115))
c = blend(t, fade(t, fine, .45, .70, 0., .55), c, (.24, .105, .030))
c = blend(t, fade(t, fine, .52, .36, 0., .35), c, (.66, .48, .26))
# Cloth marks around the rim.
turn = calc(t, 'ARCTAN2', sp.outputs[1], sp.outputs[0])
weave = calc(t, 'MULTIPLY', calc(t, 'SINE', calc(t, 'MULTIPLY', turn, 170.)), calc(t, 'SINE', calc(t, 'MULTIPLY', sp.outputs[2], 330.)))
occ = node(t, 'ShaderNodeAmbientOcclusion', Distance=.05)
h = calc(t, 'ADD', calc(t, 'ADD', calc(t, 'MULTIPLY', fine, 1.4), calc(t, 'MULTIPLY', pores, .35)), calc(t, 'MULTIPLY', weave, .10))
finish_material(rind, c, calc(t, 'ADD', .50, calc(t, 'MULTIPLY', fine, .25)), 0., node(t, 'ShaderNodeBump', Strength=.55, Distance=.004, Height=h).outputs[0], occ.outputs['AO'])
brand = plain('Brand', (.055, .022, .010), .8, 0., .5, 50.)
R, H = .30, .17
side_ = [(R - .030 + .030 * sin(a), H / 2 - .030 + .030 * cos(a)) for a in [pi / 2 * k / 7 for k in range(8)]]
belly = [(R + .004 * cos(pi * z / H), z) for z in (.03, 0, -.03)]
lathe('Cheese', rind, [(0, H / 2 - .006), (.12, H / 2 - .005), (.22, H / 2 - .001)] + side_ + belly + [(r, -z) for r, z in reversed(side_)] + [(.22, -H / 2 + .001), (.12, -H / 2 + .005), (0, -H / 2 + .006)], (0, 0, 0), 'z', 72, angle=60.)
for z, flip in ((H / 2 - .0055, 1), (-H / 2 + .0055, -1)):
    face = Matrix.Translation((0, 0, z)) @ (Matrix() if flip > 0 else Matrix.Rotation(pi, 4, 'X'))
    for r in (.150, .205):
        pipe('Cheese', brand, [face @ Vector((r * cos(tau * k / 60), r * sin(tau * k / 60), 0)) for k in range(60)], .0032, True)
    for k, letter in enumerate('MURMELHORN * ALPKAESE * '):
        a = pi / 2 - tau * k / 24
        cu = bpy.data.curves.new('t', 'FONT')
        cu.body = letter
        cu.size = .046
        cu.align_x = cu.align_y = 'CENTER'
        cu.extrude = .0018
        cu.resolution_u = 2
        o = bpy.data.objects.new('t', cu)
        bpy.context.collection.objects.link(o)
        o.matrix_world = face @ Matrix.Translation((.178 * cos(a), .178 * sin(a), .0004)) @ Matrix.Rotation(a - pi / 2, 4, 'Z')
        bpy.context.view_layer.update()
        keep('Cheese', o, brand, 0.)
    prism('Cheese', brand, [(-.10, -.055), (.10, -.055), (.055, .02), (.030, -.010), (-.020, .075)], -.0015, .0022, 0., 'xy', face)

# Milk churn.
body = [(0, -.31), (.165, -.31), (.182, -.300), (.186, -.285), (.182, -.270), (.180, -.10), (.184, -.09), (.184, -.07), (.180, -.06), (.180, .08), (.172, .125), (.140, .175), (.112, .200),
        (.106, .225), (.106, .250), (.116, .256), (.118, .266), (.108, .270), (.100, .268)]
lathe('Churn', steel, body, (0, 0, 0), 'z', 64, angle=50.)
lathe('Churn', steel, [(.100, .262), (.122, .268), (.126, .276), (.122, .284), (.070, .292), (.050, .294), (.046, .300), (0, .302)], (0, 0, 0), 'z', 56, angle=50.)
pipe('Churn', steel, [(-.045, 0, .292), (-.045, 0, .325), (.045, 0, .325), (.045, 0, .292)], .008, corner=.02)
for s_ in (-1, 1):
    pipe('Churn', steel, [(s_ * .170, -.045, .118), (s_ * .205, -.045, .150), (s_ * .205, .045, .150), (s_ * .170, .045, .118)], .009, corner=.03)
    pipe('Churn', steel, [(s_ * .108, 0, .232), (s_ * .142, 0, .250), (s_ * .124, 0, .280)], .005, corner=.015)
words_ = bpy.data.curves.new('t', 'FONT')

# Bridge plank (runs across the road, along y) and a trestle frame.
cross = timber('Bridge plank', (.95, .92, .88), .40, mud=.6, along='y')
logs = timber('Logs', (.80, .72, .62), .45, mud=.4)
upright = timber('Upright logs', (.80, .72, .62), .45, mud=.4, along='z')
across = timber('Cross logs', (.80, .72, .62), .45, mud=.4, along='y')
nails = worn('Nails', (.10, .09, .08), .6, .6, rust=1., mud=.4)
box('Plank', cross, (0, 0, 0), (.285, 4.0, .10), .010)
for s_ in (-1, 1):
    for e in (-.06, .06):
        lathe('Plank', nails, [(0, .056), (.010, .054), (.012, .048)], (e, s_ * 1.45, 0), 'z', 10)
for s_ in (-1, 1):
    rod('Trestle', logs, (-1.7, s_ * 1.45, -.19), (1.7, s_ * 1.45, -.19), .135, .125, 18, .012)
    rod('Trestle', upright, (0, s_ * 1.55, -.36), (0, s_ * 1.95, -5.2), .125, .15, 16, .01)
    rod('Trestle', across, (0, s_ * 1.70, -2.3), (0, -s_ * 1.62, -.75), .06, .06, 12, .006)
rod('Trestle', across, (0, -1.95, -.44), (0, 1.95, -.44), .125, .125, 16, .012)
rod('Trestle', across, (0, -1.95, -2.4), (0, 1.95, -2.4), .085, .085, 14, .01)

# Snow pole and a dry stone cairn's post; the finish gantry of the market.
pole = worn('Pole', (.42, .035, .020), .5, chip=.7, rust=.3, mud=.5, dust=.2, upper=(.62, .60, .55), split=1.05, mud_low=-.1, mud_high=.6)
rod('Pole', pole, (0, 0, -.4), (0, 0, 1.55), .035, .030, 14, .006)
post = timber('Posts', (1.05, .95, .82), .40, mud=.3, along='z')
lintel = timber('Lintel', (1.05, .95, .82), .40, mud=.3, along='y')
sign = timber('Sign', (1.35, 1.2, 1.0), .35, mud=.15, along='y')
ink = plain('Sign paint', (.62, .56, .43), .7, 0., .5, 40.)
for s_ in (-1, 1):
    box('Gantry', post, (0, s_ * 2.75, 2.2), (.24, .24, 5.6), .02)
    beam('Gantry', post, (0, s_ * 2.70, 3.7), (0, s_ * 1.75, 4.62), .15, .15, .012)
    prism('Gantry', post, [(s_ * 2.75 - .33, 5.0), (s_ * 2.75 + .33, 5.0), (s_ * 2.75, 5.28)], -.24, .24, .01, 'yz')
box('Gantry', lintel, (0, 0, 4.72), (.24, 5.8, .26), .02)
for k in range(4):
    box('Gantry', sign, (0, 0, 4.03 + k * .15), (.06, 3.5, .144), .006)
for s_, turn in ((-1, pi / 2), (1, -pi / 2)):
    cu = bpy.data.curves.new('t', 'FONT')
    cu.body = 'MARKTPLATZ'
    cu.size = .50
    cu.align_x = cu.align_y = 'CENTER'
    cu.extrude = .006
    o = bpy.data.objects.new('t', cu)
    bpy.context.collection.objects.link(o)
    o.matrix_world = Matrix.Translation((s_ * .033, 0, 4.245)) @ Matrix.Rotation(-turn if s_ < 0 else pi / 2, 4, 'Z') @ Matrix.Rotation(pi / 2, 4, 'X')
    bpy.context.view_layer.update()
    keep('Gantry', o, ink, 0.)
for y in (-1.2, 1.2):
    rod('Gantry', nails, (0, y, 4.6), (0, y, 4.5), .012, sides=8)
sizes = {'Cheese': 1024, 'Churn': 1024, 'Plank': 512, 'Trestle': 1024, 'Pole': 256, 'Gantry': 2048}
made = []
for group in list(pieces):
    o = gather(group, group)
    unwrap(o, .003)
    made.append(o)
for o in made:
    bake(o, sizes[o.name], 'cargo/skin/' if o.name in ('Cheese', 'Churn') else 'scenery/skin/', 5)
export(made[:2], 'cargo/cargo.glb')
export(made[2:], 'scenery/timber.glb')
print(count(made))
