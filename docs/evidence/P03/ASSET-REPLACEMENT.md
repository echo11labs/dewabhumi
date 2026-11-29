# Replace a visual asset

Keep the gameplay ID, footprint, placement rules, cost and capacities in the definition resource. Make replacements in the visual data and compare the finished scene against the original footprint in Godot.

1. In Blender, set metres and apply transforms. Match the existing model orientation, ground origin and proportions. Check that doors, approaches and any visible overhangs make sense within the rotated footprint. Export a GLB and inspect its materials, normals and mesh size.
2. Update the visual entry in `resources/world/building_visuals.tres` for the existing ID. Match the scale and base pivot of the original. Use the stage references for custom foundation, frame and enclosure models. Keep gameplay collision and placement in the definition and occupancy system.
3. For a fence, replace the fence rail mesh in the visual resource and match its normalized rail axis and proportions. Existing transforms span the same segments and gate openings. The saved fence geometry and traversal rules remain associated with their original cells.
4. For vegetation, replace the mesh and reduced canopy scene in the existing vegetation visual entry. Match the ground pivot, scale, material and reduced-geometry LOD. The presentation batches the new variant under the same definition and slot. Harvest ID, yield and availability stay in world data.
5. Load an existing save and verify the original site, fence and harvestable tree IDs. Check costs and footprint, open and close the gate, and harvest/regrow the tree. No save migration is required for a visual change.

The capture harness compares exact edit dictionaries across a Jhupro visual swap, a fence rail swap and a tree LOD swap, and verifies the vegetation gameplay definition also remains unchanged.
