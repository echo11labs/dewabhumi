# P01.2 dependency audit

Godot 4.6.3 remains the pinned engine. P01.2 uses the same real-time 3D render path, hardware setup, and existing addon versions as P01.1. There are no added runtime addons or shader dependencies.

| Component | P01.2 responsibility | Evidence |
| --- | --- | --- |
| Terrain3D v1.0.2-stable, MIT | Stores the height and material maps. The eight existing terrain surfaces are retained. The scene modifies asset tint, detail scale and normal depth. Native control maps distinguish grazed pasture and prepared furrows. | `addons/terrain_3d/terrain.gdextension`, `_paint_land_use` and `_grade_ground` |
| Waterways 0.3 at cd4c633, MIT | Builds the variable-width river and renders its existing depth-aware shader. P01.2 extends the curve and adjusts the existing shoreline settings. Uniform downstream flow is used. | `addons/waterways`, `_waterways` and `_river_extent` |
| Material Maker 1.8, MIT, offline | The eight P01.1 albedo, normal and relief exports remain the source for the scene. P01.2 applies Godot-side surface tint to these exports. | `assets/recovery/graphs`, `assets/recovery/materials` |
| Terrain3DInstancer, provided by Terrain3D | Places the original near and reduced tree meshes, shrubs, reeds, and bank stones. Uses seeded woodland density and explicit clearance around fields, roads, and yards. | `_distribute_vegetation`, inherited `_commit_vegetation` |
| Blender 5.2.2 LTS, GPL-3.0-or-later tool | Reuses original geometry recipes to export eighteen building materials on six building shapes and two mature crop colourways. The prior tree meshes are reused. | `tools/make_art_direction_models.py`, `assets/source/art_direction.blend`, `assets/art_direction` |
| ProtonScatter and Emil J | Evaluated in P01.1. Both remain outside the runtime. | [P01.1 verification and licensing](../../P01.1-DEPENDENCY-AUDIT.md) |

Most fence and crop elements are batched with built-in Godot MultiMesh. Static villagers, cattle and props reuse original project GLBs. No supplied reference pixels are imported into the game. Refer to the P01.1 audit for upstream URLs, licenses, and precise pins.

Terrain3D continues to emit a Godot compatibility deprecation warning. Its optional editor dock and the Waterways editor plugin are disabled. Their runtime integrations remain active.
