# Blender payload: the mast of the windsock, which looks down the wind along x. Send kit.py first.
clear()
steel = worn('steel', (.74, .71, .64), .5, .0, .45, .6, .25, .2, mud_low=.1, mud_high=.5)
red = worn('red', (.52, .045, .025), .5, .0, .5, .5, .2, .2, mud_low=.1, mud_high=.5)
iron = worn('iron', (.16, .16, .17), .55, .7, .3, .8, .1, .2)
rock = plain('rock', (.34, .33, .31), .9, 0., .3, 30.)

box('Mast', rock, (0, 0, .02), (.52, .52, .30), .03, Matrix.Rotation(.3, 4, 'Z'), (.86, .86))
for k in range(4):
    z0, z1 = .16 + k * 1.2, .16 + (k + 1) * 1.2
    rod('Mast', red if k % 2 else steel, (0, 0, z0), (0, 0, z1), .052 - .006 * k, .046 - .006 * k, 20)
rod('Mast', iron, (0, 0, 4.94), (0, 0, 5.24), .016, .016, 10)
lathe('Mast', iron, [(0, 5.27), (.035, 5.25), (.045, 5.22), (.035, 5.19), (0, 5.17)], (0, 0, 0), 'z', 20)
for z in (4.98, 5.14):
    rod('Mast', iron, (0, 0, z - .02), (0, 0, z + .02), .034, .034, 14)
# The ring that holds the mouth of the sock open, on two arms.
pipe('Mast', iron, [(.12, .27 * cos(tau * i / 24), 4.9 + .27 * sin(tau * i / 24)) for i in range(24)], .011, True, 8)
pipe('Mast', iron, [(0, 0, 5.14), (.12, 0, 5.17)], .010)
for y in (-1, 1):
    pipe('Mast', iron, [(0, 0, 4.98), (.06, y * .12, 4.96), (.12, y * .262, 4.965)], .008)
# Wires to the ground.
for k in range(3):
    a = .4 + tau * k / 3
    foot = (1.05 * cos(a), 1.05 * sin(a), -.05)
    pipe('Mast', iron, [(.03 * cos(a), .03 * sin(a), 3.5), foot], .005, False, 4)
    rod('Mast', iron, (foot[0], foot[1], -.25), (foot[0], foot[1], .05), .014, .014, 8)

o = gather('Mast', 'Mast')
unwrap(o, .003)
bake(o, 1024, 'scenery/skin/', 5)
export([o], 'scenery/wind/mast.glb')
print(count([o]))
