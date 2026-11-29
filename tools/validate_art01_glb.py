import bpy
import sys
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
glb_path, max_tris_str = argv[0], int(argv[1])

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb_path)

meshes = [o for o in bpy.data.objects if o.type == "MESH"]
assert len(meshes) >= 1, f"No meshes in {glb_path}"
tris = sum(max(1, len(p.vertices) - 2) for m in meshes for p in m.data.polygons)
assert tris <= max_tris_str, f"Triangle count {tris} exceeds budget {max_tris_str} in {glb_path}"
uvs = sum(len(m.data.uv_layers) for m in meshes)
assert uvs >= 1, f"Missing UVs in {glb_path}"
mats = sum(len(m.data.materials) for m in meshes)
assert mats >= 1, f"Missing materials in {glb_path}"
imgs = [i for i in bpy.data.images if i.size[0] > 0 and i.size[1] > 0]
assert len(imgs) >= 1, f"Missing embedded textures in {glb_path}"

min_z = min((m.matrix_world @ Vector(v)).z for m in meshes for v in m.bound_box)
assert abs(min_z) <= 0.08, f"Origin not grounded (min_z={min_z:.3f}) in {glb_path}"
print(f"VALIDATE_OK|{glb_path}|tris={tris}|imgs={len(imgs)}|min_z={min_z:.3f}")
