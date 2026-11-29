# ART-00 Asset Replacement & Save Compatibility

Verified via `tests/p05_1_systems_audit_test.gd` (**43 checks, 0 failures**) and `tests/p06_ui_progression_test.gd` (**27 checks, 0 failures**):

- **Stable IDs**: `AssetRegistry` decouples gameplay IDs (`jhupro`, `goth`, `millet`, `cattle`, etc.) from `.glb` paths in `building_visuals.tres`, `crop_visual_paths`, and `animal_visual_paths`.
- **Verified Swaps**: Replaced cattle (`cattle.glb`), mature crop (`green_crop.glb`), and shelter (`goth_fresh.glb`) visuals at runtime; `world.simulation`, `world.edits`, footprints (`5×6`), inventories, and Schema 4 save/load round-trips remained 100% identical.
