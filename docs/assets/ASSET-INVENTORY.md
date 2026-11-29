# Dewabhumi Asset Inventory (ART-00)

## Summary of Current Repository Assets

- **Blender Sources** (`assets/source/`): `recovery.blend` (1,041,322 B), `art_direction.blend` (649,301 B) — Blender 5.2.2 LTS.
- **Buildings** (`assets/art_direction/`, `assets/recovery/`, `assets/generated/`): `jhupro` (`_aged/_dark/_fresh`), `kuti` (`_aged/_dark/_fresh`), `goth` (`_aged/_dark/_fresh`), `chhapro` (`_aged/_dark/_fresh`), `granary` (`_aged/_dark/_fresh`), `workshop` (`_aged/_dark/_fresh`). *Note: Construction stages `foundation`, `frame`, `walls` currently use procedural `ConstructionPresentation` fallbacks.*
- **Characters & Livestock**: `worker0.glb`–`worker4.glb` (unrigged static meshes); `assets/recovery/cattle.glb` (static mesh, no rig/animations).
- **Crops & Vegetation**: `seedling.glb`, `millet.glb`, `green_crop.glb`, `gold_crop.glb`, `stubble.glb`, `tree0`–`tree7` (+ `_lod.glb`), `bush0`–`bush3.glb`, `fern.glb`, `reeds.glb`, `tuft.glb`.
- **Props**: `bank_stone.glb`, `basket.glb`, `pottery.glb`, `wood_stack.glb`.
- **Terrain Materials** (`assets/recovery/materials/`): 8 Material Maker exports (`bare_soil`, `dry_grass`, `field_soil`, `forest_floor`, `gravel`, `meadow`, `sediment`, `worn_path`) with albedo, normal, and heightmap PNGs.
- **Audio**: `AudioRouter` buses (`Master`, `UI`, `Environment`, `Effects`) wired in P06; **0** `.wav`/`.ogg`/`.mp3` files currently in repository.
- **Registry Mappings** (`world/asset_registry.gd`): Stable IDs in `building_definitions.tres`, `building_visuals.tres`, `vegetation_definitions.tres`, `vegetation_visuals.tres`, `crop_visual_paths`, and `animal_visual_paths`.
