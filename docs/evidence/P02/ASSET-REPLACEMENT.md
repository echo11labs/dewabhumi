# Replace a P02 visual

1. Keep the gameplay ID in `resources/world/building_definitions.tres` or `vegetation_definitions.tres`. A Jhupro stays `jhupro`, with its 4 × 4 m logical footprint. The world record stores its entity ID, definition ID and footprint origin.
2. In Blender, work at metre scale, apply scale and rotation, and place the origin at the centre of the footprint at ground height. Match the approved prefab's forward orientation. Inspect the exported glTF preview in Godot, where Y is up. Check projection from the gameplay camera.
3. Fit the approved logical footprint. If an eave or prop overhangs, validate clearance and selection before shipping. Edit the logical collision proxy and interaction offset separately if gameplay needs an intentional change. Model bounds do not update them automatically.
4. Use shared materials and preserve visible scale, shadows, and readable geometry at the target zoom. For vegetation, provide a reduced silhouette at the same origin and dimensions. Texture and material variants stay on the visual side of the registry.
5. Export as GLB. Either replace the visual file at its existing path, or edit the complete model path in `resources/world/building_visuals.tres`. For vegetation, update `mesh` and `lod` in `vegetation_visuals.tres`. Stage keys are available for foundation, frame and walls. The current demo renders completed buildings.
6. Reimport, open the same saved world, inspect the visual, and check the footprint and interaction clearance. The P02 demo **Switch Jhupro visual** button demonstrates the alternate dark style with the same world record. The test suite switches the model and reloads the same entity, placement and data.

[Original visual baseline and export notes](../P01.2/README.md)
