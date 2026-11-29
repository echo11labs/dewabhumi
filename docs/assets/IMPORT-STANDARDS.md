# ART-00 Import Standards & Blender Pipeline

1. **Units & Coordinates**: Blender scene in metres, Z-up; export GLB with `+Y Up` enabled.
2. **Origin & Scale**: Ground center `(0, 0, 0)` at `min_z = 0`; apply Location, Rotation, and Scale (`Ctrl+A`) before export.
3. **Automation Script**: `tools/normalize_art00_candidate.py` demonstrates automated bounding-box centering, ground-snapping, scaling, and GLB export via Blender 5.2.2 LTS.
4. **Materials & Palette**: Pack textures into `.blend`/`.glb` and keep albedo values muted within Dewabhumi's palette (`docs/BLUEPRINT.md`), avoiding pure white (`#FFFFFF`) or neon saturation.
5. **Godot Import**: Run `godot --headless --path . --editor --import --quit` after adding any `.glb` or `.wav`/`.ogg`, and keep candidates isolated in `assets/lab_candidates/` until approved in `VISUAL-COMPARISON.md`.
