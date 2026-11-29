# Asset Replacement Verification

Verified via `tests/p05_1_systems_audit_test.gd`:

- **Cattle replacement**: `registry.replace_animal_visual("cattle", "res://assets/recovery/cattle.glb")`
- **Crop replacement**: `registry.replace_crop_visual("mature_gold", "res://assets/art_direction/green_crop.glb")`
- **Shelter replacement**: `registry.replace_building_visual("goth", "complete", "res://assets/art_direction/goth_fresh.glb")`
- **Preservation**: `world.simulation == before_sim`, `world.edits == before_edits`, and `goth` footprint `Vector2i(5, 6)` remain identical.

## Blender Export & Godot Replacement Procedure

1. In Blender (metres, Z-up), center the model at the footprint ground origin `(0, 0, 0)`, apply scale/rotation (`Ctrl+A`), and export `.glb` (`Y-up` conversion enabled) into `assets/`.
2. Run `godot --headless --path . --editor --import --quit` so Godot imports the `.glb`.
3. Register the path in `resources/world/building_visuals.tres` or `AssetRegistry.crop_visual_paths` / `animal_visual_paths` (or call `replace_*_visual()` at runtime). Gameplay IDs, footprints, inventories, and saves remain untouched.
