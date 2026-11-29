# ART-01C development evidence

ART-01C began with a verified local checkpoint and independent runs of the inherited project. See the
[takeover audit](TAKEOVER.md), [asset manifest](ASSETS.md), [known limitations](LIMITS.md) and
[measured performance](PERFORMANCE.md).

The gameplay entry remains `scenes/app/dewabhumi_app.tscn`. The environment work changes presentation
only. Save schemas, resource IDs, yields, seasons and economic balancing are inherited.

## Two passes are on disk

- `before-*.png` — the ART-01AB state before any ART-01C edit.
- `iteration-1/` — the first ART-01C pass (2026-11-28, before the takeover review).
- The current files at this level — the reviewed pass.

The first pass had recorded captures and a passing test suite, but its images were not reviewed
critically. Review found three real defects that the tests could not see:

1. **Tree crowns were detached.** The Blender authoring run had silently failed
   (`No module named 'numpy.ma'`, a user extension's bundled numpy shadowing Blender's own), so the
   shipped canopies were the older sparse ones: thin poles with leaf clumps floating beside them.
2. **Hex colours were consumed as linear values.** `SurfaceTool.set_color(Color("#54702f"))` stores sRGB
   numbers, which Godot treats as linear, so every procedural blade and crop rendered far too bright and
   desaturated. The meadow read as bleached straw.
3. **Ground cover was effectively absent.** Sampling every third cell behind a 32% gate produced about one
   tuft per 200 m², invisible at the default 45 m camera span.

## What this pass changed

- **Vegetation assets** (`tools/make_valley_trees.py`, Blender 5.2.2, `--factory-startup`): rebuilt Sal,
  Peepal and Khair with root flare, tapered trunks, a filled inner crown and overlapping branch blobs so
  canopies always connect to the stem. Added `sapling`, `dead_tree`, `stump`, `fallen_branch`, `litter`,
  `grass_tuft` and `bank_reeds`, each with an authored reduced variant. Editable master:
  `assets/source/art01c/valley_trees.blend`.
- **Canopy LOD**: the world now loads the authored full-detail mesh and lets Terrain3D reduce it by
  distance (`lod0_range` 46 m, `lod1_range` 104 m) instead of shipping the reduced canopy everywhere.
- **Ground cover** (`scenes/world/valley_ground_cover.gd`): samples every second cell, splits into three
  colour-variant MultiMeshes, and scatters grass, fern and reed from seed, biome, slope, patch noise and
  water adjacency. Reed clumps are also placed along the authored river polylines so the bank reads as a
  continuous edge. Roughly 24k grass, 5k fern and 0.9k reed instances per valley.
- **Woodland detail** (`scenes/world/valley_woodland_detail.gd`): deterministic MultiMesh scatter of
  saplings (~820), dead trees (~70), stumps (~195), fallen branches (~460) and leaf litter (~2.6k), gated
  by the same occupancy checks as the cover. Decoration only: nothing here writes simulation state.
- **Crops** (`scenes/world/valley_plant_mesh.gd`): species-specific silhouettes with tillering, leaf
  blades and dense seed heads, 0.94-1.28 m tall at maturity instead of 0.69-0.77 m, three clusters per
  field cell. Yields, seed costs and growth durations are untouched; stages still map through
  `CropField.visual_stage`.
- **Terrain** (`scenes/world/world_terrain_presentation.gd`): two-scale tonal variation, a wet sediment band
  from water adjacency, muted earth tints for the sediment and gravel surfaces, and a smaller bank sampling
  radius so the band does not read as a halo.
- **Cattle**: the 228-triangle untextured placeholder is replaced by the CC0 Styloo cow (4740 triangles,
  rigged, idle/walk clips) through `assets/production/animals/cattle_visual.tscn`. The stable `cattle`
  registry ID and `replace_animal_visual` are unchanged.
- **Audio**: ambience gain raised and a 6 dB `AudioEffectAmplify` added to the shared `Environment` bus.
  Measured gameplay recording went from -54.4 dB mean / -26.8 dB peak to -30.6 dB mean / -2.8 dB peak.

## Evidence files

| File | Content |
|---|---|
| `after-start-0..2.png` | Starting settlement at the three zoom stops (seed 14791) |
| `woodland.png`, `woodland-wide.png` | Woodland detail at close and normal span |
| `meadow.png`, `riverbank.png`, `riverbank-wide.png` | Open ground and bank treatment |
| `established.png` | Settlement with completed yard, house, granary and pasture |
| `field-*.png` | Five crop stages at a closer evidence framing |
| `iteration-1/` | Superseded first pass, kept for comparison |
| `gameplay-audio.wav`, `gameplay-audio-levels.txt` | 42.7 s bus recording and its measured levels |
| `audio-decode.txt` | Per-clip decode and level check |
| `glb-metrics.txt` | Triangle and surface counts for the authored GLBs |
| `art01c-bm-*.log` | Raw benchmark logs for all sixteen samples |
| `PERFORMANCE.md` | Benchmark matrix and assessment |

## Reproduction

```
.local/godot/Godot_v4.6.3-stable_win64_console.exe --headless --path . --editor --import --quit
.local/godot/Godot_v4.6.3-stable_win64_console.exe --headless --path . \
  --script res://tests/art01c_visual_test.gd --quit-after 600
.local/godot/Godot_v4.6.3-stable_win64_console.exe --path . --resolution 1920x1080 \
  --audio-driver Dummy res://scenes/app/dewabhumi_app.tscn -- \
  --capture-art01c res://docs/evidence/ART-01C after
```

Regenerate the vegetation assets with `bash .local/art01c-rebuild.sh` (Blender, import, test, capture),
or directly:

```
"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" --background --factory-startup \
  --python-exit-code 1 --python tools/make_valley_trees.py
```

`--factory-startup` is required: without it Blender loads user extensions whose bundled numpy breaks the
glTF exporter.

## Interpretation

The field screenshots are stage fixtures rendered by the Windows game. The fixture assigns real crop
definitions, places field records through the construction manager and then sets saved field state values
to show each render state. It does not measure crop progression. All captures use seed 14791 so
before/after and stage-to-stage comparisons share a camera and world.

## Windows scope recheck

The live building registry uses the pre-ART-01D mappings. The candidate registry remains in the local review folder and the authored models remain on disk. The Windows Lab export omits the candidate building models and their source directory. The fresh export log confirmed that the candidate imports were absent. P03 construction and ART-01C visual tests passed 78 and 69 checks respectively.

The new Windows build is `.local/art01c-review/Dewabhumi.exe`. The 100-villager, 30-cattle moving-camera replay at 1920×1080 measured 7.280 ms p95 at 1× and 10.440 ms p95 at 4×. Both samples conserved resources and reported zero abandoned jobs. The 4× p99 was 134.007 ms, so visible frame spikes are still possible. The benchmark exited with code 0 and logged the inherited Terrain3D deprecation and shutdown resource warnings.

[Raw scope recheck log](scope-review-100-pan.log) · [Full closure evidence](CLOSURE.md)
