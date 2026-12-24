# Blender payload: the signs that warn of cows, mud and wind. Send kit.py and signs.py first.


def moved(points, z):
    return [(y, z_ + z) for y, z_ in points]


sign('Cowsign')
cow = [(.170, .036), (.060, .030), (-.060, .042), (-.112, .070), (-.132, .068), (-.150, .044), (-.186, .004), (-.180, -.012), (-.160, -.013), (-.138, .002), (-.116, -.014),
       (-.108, -.046), (-.112, -.090), (-.108, -.142), (-.086, -.142), (-.086, -.092), (-.066, -.060), (.010, -.066), (.084, -.056), (.104, -.084), (.100, -.142),
       (.122, -.142), (.130, -.094), (.152, -.050), (.166, -.004)]
flat_shape('Cowsign', moved(cow, -.005))
flat_shape('Cowsign', moved(stroke([(-.118, .066), (-.122, .092), (-.140, .108)], .012), -.005), .0036)
flat_shape('Cowsign', moved(stroke([(-.100, .062), (-.078, .060), (-.062, .050)], .016), -.005), .0044)
flat_shape('Cowsign', moved(stroke([(.166, .030), (.186, .004), (.184, -.064)], .011), -.005), .0036)
flat_shape('Cowsign', moved(disc(.074, -.060, .020), -.005), .0044)
for x in (-.064, .080):
    flat_shape('Cowsign', moved([(x, -.060), (x + .022, -.060), (x + .018, -.142), (x - .002, -.142)], -.005), .0036)

sign('Mudsign')
little_truck('Mudsign', .012, -.080, .05, 1.35)
for k, (z, w) in enumerate(((-.094, .028), (-.140, .020))):
    flat_shape('Mudsign', stroke([(-.225 + .45 * i / 36 * (1. + .05 * k), z + .011 * sin(tau * i / 12)) for i in range(37)], w), .0066 + .0004 * k)
for y, z, r in ((.160, -.036, .012), (.188, -.008, .009), (.150, .000, .008), (.182, -.052, .008)):
    flat_shape('Mudsign', disc(y, z, r, 12), .0036)

sign('Windsign')
flat_shape('Windsign', [(.112, -.150), (.130, -.150), (.130, .098), (.112, .098)])
top, low = .092, .002
for k in range(5):
    a, b = .098 - .058 * k, .098 - .058 * k - (.058 if k % 2 == 0 else 0)
    if k % 2 == 0:
        f, g = k / 5, (k + 1) / 5
        flat_shape('Windsign', [(a, low + .026 * f), (a, top - .026 * f), (b, top - .026 * g), (b, low + .026 * g)][::-1])
    else:
        f, g = k / 5, (k + 1) / 5
        for z0, z1 in ((low + .026 * f, low + .026 * g), (top - .026 * f, top - .026 * g)):
            flat_shape('Windsign', stroke([(a, z0), (a - .058, z1)], .008), .0036)
for y0, y1, z in ((-.205, -.055, -.060), (-.215, .020, -.100), (-.190, -.020, -.140)):
    flat_shape('Windsign', stroke([(y0, z), (y1, z)], .014))

made = []
for group in list(pieces):
    o = gather(group, group)
    unwrap(o, .003)
    made.append(o)
# Bake
for o in made:
    bake(o, 1024, 'scenery/skin/', 5)
export(made, 'scenery/warnings.glb')
print(count(made))
