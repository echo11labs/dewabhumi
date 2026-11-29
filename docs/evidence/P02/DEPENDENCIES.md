# P02 dependency audit

The pinned environment uses Godot 4.6.3 stable (7d41c59c4), Terrain3D v1.0.2-stable (0077405), Waterways at cd4c633, and the existing offline Material Maker 1.8 texture workflow. The project retains Terrain3DInstancer and the P01.2 orthographic presentation. No runtime dependency was added.

| Integration | P02 use |
| --- | --- |
| Godot 4.6.3 | Typed GDScript, native Resources and UI, seeded FastNoiseLite and RNG, bounded AStarGrid2D traversal and binary file I/O. |
| Terrain3D and Terrain3DInstancer | One 512 m playable native region at 1 m spacing, eight surroundings, the existing material maps, and batched vegetation. The installed 512 m setting is applied using `change_region_size` and verified by the scene. |
| Waterways | The same mesh helper and depth-aware river material construct the visible trunk and tributary from gameplay data. Animation uses the existing uniform flow. |
| Material Maker and Blender | Existing texture outputs and meshes remain in use. Neither desktop authoring tool is required at runtime. P02 uses the original art unchanged. |
| ProtonScatter and Emil J | Status carried forward from the P01.1 audit. Neither is a runtime dependency. |

Terrain3D's existing compatibility deprecation notice is still emitted at initialization. The 512 m region API and clipmap camera behaviour were checked against the pinned source. [Terrain3D v1.0.2 source](https://github.com/TokisanGames/Terrain3D/blob/v1.0.2-stable/src/terrain_3d.cpp)

[P01.2 pins and provenance](../P01.2/DEPENDENCIES.md) · [External authoring tool and asset licensing](../../P01.1-DEPENDENCY-AUDIT.md)
