# Blender payload: joins and unwraps every group of the truck. The bakes follow, one call each.
for group in list(pieces):
    o = gather(group, group)
    if group not in ('Glass', 'Lamps'):
        unwrap(o, .002)
print(count([o for o in bpy.data.objects if o.type == 'MESH']))
