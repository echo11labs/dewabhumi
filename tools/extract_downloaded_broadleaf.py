"""Extract individual downloaded broadleaf meshes to Godot-sized GLBs."""
import json
import struct
import sys
from pathlib import Path

import bpy
from mathutils import Vector

source, output = map(Path, sys.argv[sys.argv.index("--") + 1:])
packs = {
    "oak_trees_pack_17var_lods_seasons_gameready.glb": [
        ("Big_oak_tree__001_LOD2", "broadleaf_0", 7.0),
        ("Medium_oak_tree__002_LOD2", "broadleaf_1", 7.5),
        ("Big_oak_tree__003_LOD2", "broadleaf_2", 6.4),
        ("Sapling_oak_tree_001_LOD0", "broadleaf_5", 2.9),
        ("Sapling_oak_tree_002_LOD0", "broadleaf_6", 3.4),
        ("Sapling_oak_tree_003_LOD0", "broadleaf_7", 3.0),
    ],
    "maple_trees_pack_lowpoly_game_ready_lods.glb": [
        ("Acer_medium_1_LOD2", "broadleaf_3", 6.7),
        ("Acer_medium_2_LOD2", "broadleaf_4", 7.2),
    ],
}

for filename, variants in packs.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(source / filename))
    for material in bpy.data.materials:
        if material.node_tree:
            for node in material.node_tree.nodes:
                if node.type == "BSDF_PRINCIPLED":
                    for name in ("Metallic", "Roughness", "Normal"):
                        for link in list(node.inputs[name].links):
                            material.node_tree.links.remove(link)
                    node.inputs["Metallic"].default_value = 0
                    node.inputs["Roughness"].default_value = .9
    for image in bpy.data.images:
        width, height = image.size
        largest = max(width, height)
        if largest > 512:
            image.scale(round(width * 512 / largest), round(height * 512 / largest))
    for prefix, name, height in variants:
        pieces = [obj for obj in bpy.context.scene.objects
                  if obj.type == "MESH" and obj.name.startswith(prefix + "_")]
        if len(pieces) != 2:
            raise RuntimeError(f"{prefix}: expected bark and foliage, got {pieces}")
        bpy.ops.object.select_all(action="DESELECT")
        copies = []
        for obj in pieces:
            duplicate = obj.copy()
            duplicate.data = obj.data.copy()
            bpy.context.collection.objects.link(duplicate)
            duplicate.parent = None
            duplicate.matrix_world = obj.matrix_world.copy()
            duplicate.select_set(True)
            copies.append(duplicate)
        bpy.context.view_layer.objects.active = copies[0]
        bpy.ops.object.join()
        tree = bpy.context.object
        tree.name = name
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        bounds = [Vector(corner) for corner in tree.bound_box]
        base = min(v.z for v in bounds)
        scale = height / (max(v.z for v in bounds) - base)
        # Use the centre of the trunk at its base, so leaning crowns keep their shape.
        roots = [v.co for v in tree.data.vertices if v.co.z < base + .10 / scale]
        center = sum(roots, Vector()) / len(roots)
        anchor = Vector((center.x, center.y, base))
        for vertex in tree.data.vertices:
            vertex.co = (vertex.co - anchor) * scale
        tree.data.calc_loop_triangles()
        print(name, len(tree.data.loop_triangles), height, flush=True)
        path = output / f"{name}.glb"
        bpy.ops.export_scene.gltf(filepath=str(path), use_selection=True)
        # Alpha cutouts write depth and cast shadows across instanced canopies.
        glb = path.read_bytes()
        json_length, chunk_type = struct.unpack_from("<II", glb, 12)
        document = json.loads(glb[20:20 + json_length])
        for material in document["materials"]:
            if material.get("alphaMode") == "BLEND":
                material["alphaMode"] = "MASK"
                material["alphaCutoff"] = .26
        payload = json.dumps(document, separators=(",", ":")).encode()
        payload += b" " * (-len(payload) % 4)
        remaining = glb[20 + json_length:]
        path.write_bytes(glb[:8] + struct.pack("<III", 20 + len(payload) + len(remaining),
                         len(payload), chunk_type) + payload + remaining)
        bpy.data.objects.remove(tree, do_unlink=True)
