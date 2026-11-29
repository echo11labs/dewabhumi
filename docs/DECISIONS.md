# Decisions

Short records of choices that constrain later work. Append, never rewrite.

## D-001 — Trees ship as authored detail meshes with engine distance LOD

Terrain3D's `LODs` property is editor-only (`usage=64`) and cannot be assigned at runtime. Instead the world
installs the authored full-detail canopy and sets `lod0_range` 46 m, `lod1_range` 104 m with a 7 m fade
margin, letting Terrain3D reduce the scene mesh itself. This keeps one asset per species ID and avoids
maintaining a second `_lod` path in the registry (the `_lod` files remain on disk for future imposters).

## D-002 — Per-variant meshes instead of MultiMesh instance colours

`MultiMesh.use_colors` overrode mesh vertex colours and produced flat tinted blades. Ground cover therefore
builds three meshes per plant type and batches instances by variant. Cost is three draw calls per type;
benefit is that authored vertex colours survive.

## D-003 — Hex colours are converted once, at authoring

`Color("#hex")` holds sRGB numbers that Godot consumes as linear. Every procedural mesh calls
`srgb_to_linear()` before `SurfaceTool.set_color()`. Do not "fix" this by staging a brighter palette.

## D-004 — Reed placement follows river polylines, not a water-adjacency grid

Grid adjacency sampled too coarsely and produced near-zero reed counts. `ValleyGroundCover._riverbank()`
walks the authored river polylines and places clumps at a deterministic offset, which reads as a continuous
bank edge and remains read-only with respect to simulation state.

## D-005 — Third-party art is admitted only with recorded provenance

The owner authorized local use of the CC0 Styloo cow ("bypass the license for now, this is local build")
and stated that production will use their own assets. The cow is nevertheless recorded with author,
source URL, licence, SHA-256 and the exact transformation applied, because a local-only build still needs
to be auditable and replaceable. Anything local-only is listed explicitly in `evidence/ART-01C/ASSETS.md`.

## D-006 — Cow wrapper carries a 180 degree yaw

`cow_styloo.glb` faces -Z (front limbs at -Z in the skin joint translations); actor code points +Z along
travel. The fix lives in `cattle_visual.tscn` rather than in actor code, so the stable `cattle` ID and the
`replace_animal_visual` contract are untouched and future art can supply its own correction.

## D-007 — Density is preferred over headroom while p95 stays inside target

Ground cover was pushed to ~23.6k grass instances even though GPU time rose from ~3.9 ms to ~6.0-6.4 ms,
because the accepted 100/30 configuration still measures 7.8-12.6 ms p95 against a 16.67 ms target. Do not
thin the cover to chase the exploratory 250/75 case, whose 4x cost is simulation-driven.
