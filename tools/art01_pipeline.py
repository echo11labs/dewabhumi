import bpy
import os
import sys
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
src_gltf, dst_blend, dst_glb, target_span_str, target_tris_str, tint_hex = argv
target_span = float(target_span_str)
target_tris = int(target_tris_str)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src_gltf)

meshes = [o for o in bpy.data.objects if o.type == "MESH"]
if not meshes:
    raise RuntimeError("No mesh objects imported from " + src_gltf)

# If multiple sub-meshes exist, pick the largest clean hero mesh
meshes.sort(key=lambda o: len(o.data.polygons), reverse=True)
hero = meshes[0]
for extra in meshes[1:]:
    bpy.data.objects.remove(extra, do_unlink=True)

bpy.ops.object.select_all(action="DESELECT")
hero.select_set(True)
bpy.context.view_layer.objects.active = hero
if len(hero.data.polygons) > 30000:
    bpy.ops.mesh.separate(type="LOOSE")
    parts = [o for o in bpy.data.objects if o.type == "MESH"]
    parts.sort(key=lambda o: len(o.data.polygons), reverse=True)
    hero = parts[0]
    for extra in parts[1:]:
        bpy.data.objects.remove(extra, do_unlink=True)
    bpy.ops.object.select_all(action="DESELECT")
    hero.select_set(True)
    bpy.context.view_layer.objects.active = hero
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

# Validate UVs and images
if not hero.data.uv_layers:
    raise RuntimeError("Missing UV layer on " + src_gltf)
valid_images = 0
for img in bpy.data.images:
    if img.size[0] > 0 and img.size[1] > 0:
        valid_images += 1
if valid_images == 0:
    raise RuntimeError("No valid loaded textures found for " + src_gltf)

# Muted earthy tinting on Principled BSDF if requested
if tint_hex and tint_hex != "none":
    r = int(tint_hex[0:2], 16) / 255.0
    g = int(tint_hex[2:4], 16) / 255.0
    b = int(tint_hex[4:6], 16) / 255.0
    for mat in hero.data.materials:
        if mat and mat.use_nodes:
            for node in mat.node_tree.nodes:
                if node.type == "BSDF_PRINCIPLED":
                    if "Roughness" in node.inputs and not node.inputs["Roughness"].is_linked:
                        node.inputs["Roughness"].default_value = max(0.75, node.inputs["Roughness"].default_value)
                    # Add a subtle multiply mix on Base Color if linked
                    bc = node.inputs.get("Base Color")
                    if bc and bc.is_linked:
                        link = bc.links[0]
                        mix = mat.node_tree.nodes.new("ShaderNodeMix")
                        mix.data_type = "RGBA"
                        mix.blend_type = "MULTIPLY"
                        mix.inputs["Factor"].default_value = 0.45
                        mix.inputs[7].default_value = (r, g, b, 1.0)
                        mat.node_tree.links.new(link.from_socket, mix.inputs[6])
                        mat.node_tree.links.new(mix.outputs[2], bc)

# Merge duplicate split vertices before decimation so Collapse works cleanly
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.remove_doubles(threshold=0.015)
bpy.ops.object.mode_set(mode="OBJECT")

# Decimate to target triangle budget (two passes if needed for dense scans)
for _pass in range(2):
    cur_tris = sum(max(1, len(p.vertices) - 2) for p in hero.data.polygons)
    if cur_tris <= target_tris:
        break
    mod = hero.modifiers.new("Decimate", "DECIMATE")
    mod.ratio = max(0.001, min(1.0, float(target_tris) / float(cur_tris)))
    mod.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=mod.name)

# Normalize scale & ground-level origin
min_co = Vector((1e9, 1e9, 1e9))
max_co = Vector((-1e9, -1e9, -1e9))
for v in hero.bound_box:
    w = hero.matrix_world @ Vector(v)
    min_co = Vector((min(min_co.x, w.x), min(min_co.y, w.y), min(min_co.z, w.z)))
    max_co = Vector((max(max_co.x, w.x), max(max_co.y, w.y), max(max_co.z, w.z)))

span = max(max_co.x - min_co.x, max_co.y - min_co.y, 0.001)
scale = target_span / span
cx = (min_co.x + max_co.x) * 0.5
cy = (min_co.y + max_co.y) * 0.5
cz = min_co.z
hero.location = (hero.location - Vector((cx, cy, cz))) * scale
hero.scale = hero.scale * scale
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

os.makedirs(os.path.dirname(dst_blend), exist_ok=True)
os.makedirs(os.path.dirname(dst_glb), exist_ok=True)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=dst_blend)
bpy.ops.export_scene.gltf(
    filepath=dst_glb,
    export_format="GLB",
    use_selection=True,
    export_yup=True,
    export_apply=True,
    export_image_format="AUTO",
)
final_tris = sum(max(1, len(p.vertices) - 2) for p in hero.data.polygons)
print(f"PIPELINE_OK|{dst_glb}|tris={final_tris}|images={valid_images}|span={target_span:.2f}")
