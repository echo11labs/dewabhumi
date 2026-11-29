import bpy
import sys
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
src_blend, dst_glb = argv[0], argv[1]

bpy.ops.wm.open_mainfile(filepath=src_blend)
meshes = [o for o in bpy.data.objects if o.type == "MESH"]
bpy.ops.object.select_all(action="DESELECT")
for o in meshes:
    o.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

min_co = Vector((1e9, 1e9, 1e9))
max_co = Vector((-1e9, -1e9, -1e9))
for o in meshes:
    for v in o.bound_box:
        w = o.matrix_world @ Vector(v)
        min_co = Vector((min(min_co.x, w.x), min(min_co.y, w.y), min(min_co.z, w.z)))
        max_co = Vector((max(max_co.x, w.x), max(max_co.y, w.y), max(max_co.z, w.z)))

span = max(max_co.x - min_co.x, max_co.y - min_co.y, 0.001)
scale = 1.35 / span
cx = (min_co.x + max_co.x) * 0.5
cy = (min_co.y + max_co.y) * 0.5
cz = min_co.z
for o in meshes:
    o.location = (o.location - Vector((cx, cy, cz))) * scale
    o.scale = o.scale * scale
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bpy.ops.export_scene.gltf(filepath=dst_glb, export_format="GLB", use_selection=True, export_yup=True)
print("NORMALIZED_GLB:", dst_glb)
