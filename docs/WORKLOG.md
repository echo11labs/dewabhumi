# Worklog

Reverse chronological. One entry per working session.

## 2026-11-29 — ART-01C takeover review

Reviewed the inherited ART-01C pass against its own evidence and found it did not match the phase goal.

Diagnosis:

- The Blender authoring script was exiting non-zero (`ModuleNotFoundError: No module named 'numpy.ma'`)
  because a user extension's numpy shadowed Blender's. The wrapper still produced GLBs, so the stale
  canopies shipped unnoticed: thin poles with detached leaf clusters.
- Hex colours were written straight into vertex colours and consumed as linear, washing grass and crops
  two stops toward straw.
- Ground cover sampled every third cell behind a 32% gate — about one tuft per 200 m2, invisible at the
  gameplay camera.
- MultiMesh instance colours overrode mesh vertex colours, flattening every blade to one tint.
- Ambience was effectively inaudible (-54.4 dB mean) because loop volumes and bus gain were both low.

Changes:

- `tools/make_valley_trees.py` rewritten: connected canopies, tapered trunks, root flare; new sapling,
  dead tree, stump, fallen branch, litter, grass tuft and bank reed assets, each with a reduced variant.
- `valley_plant_mesh.gd`: taller species-specific crops, real fern fronds, three colour variants,
  `srgb_to_linear()` on every authored colour.
- `valley_ground_cover.gd`: every-second-cell sampling, variant batching, and river-polyline bank placement
  for reeds.
- `valley_woodland_detail.gd` (new): deterministic sapling/dead-wood/litter scatter, ~4.1k instances.
- `world_population_presentation.gd`: authored canopy with distance LOD instead of the reduced mesh.
- `world_terrain_presentation.gd`: wet sediment band, muted earth tints, two-scale tint variation.
- `settlement_actors.gd`: three crop clusters per cell, lane distribution, animal animation playback.
- `audio_router.gd` / `audio_manager.gd`: ambience levels raised, 6 dB `Environment` bus amplify; measured
  -30.6 dB mean / -2.8 dB peak.
- Cattle replaced with the CC0 Styloo cow behind the stable `cattle` ID; yaw corrected 180 degrees from the
  rig's joint layout.

Verification:

- `art01c_visual_test` 69/0, `p05_agriculture_livestock_test` 34/0, `p05_1_systems_audit_test` 43/0,
  plus `p02_world` 264, `p02_presentation` 9, `p03` 78, `p04` 37, `p05_1_sustainability` 3/3
  `sustainable=true`, `p06` 27, `art01_ab` 20 — all exit 0, 0 failures.
- Packaged release benchmarked at 12/4, 50/15, 100/30 and 250/75, stationary and pan, 1x and 4x.
  100/30: 7.76 / 11.94 ms p95 stationary, 7.77 / 12.59 ms pan. 250/75 at 4x misses target (27.1-27.7 ms).
- Evidence regenerated in `docs/evidence/ART-01C/`; the earlier pass is kept in `iteration-1/`.

## 2026-11-28 — ART-01C first pass (superseded)

Built the initial vegetation, terrain and agriculture presentation. Recorded evidence and passed the test
suite, but the visual result was not reviewed critically. See the entry above for what was wrong.
