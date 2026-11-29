# Implementation sequence

Each phase: read requirements, inspect existing code, implement smallest change, run project and tests, capture evidence, update STATUS. Do not advance past a failed gate. Paths below are proposed; adapt to existing repo and document mapping.

## P00 — Setup and audit
1. Install Git, Git LFS, Godot 4 and Blender from official sites if absent. On Windows use PowerShell; record executable paths. Run `git status --short`, `git rev-parse --show-toplevel`, `godot --version`, `blender --version` (use full executable paths if not on PATH). Never reset existing changes.
2. Find project.godot, addons, scenes, .blend/.glb assets, rigs and animation clips. Record existing working scenes and baseline screenshots. Back up untracked assets before modifications.
3. Check upstream releases for Terrain3D, Waterways Godot 4 branch and Emil J. Read requirements, licenses and installation instructions. Pin exact commit/tag in dependency manifest; verify Windows x86_64 binaries. Do not blindly use newest versions. Install one at a time in a sandbox project; enable plugins in Project Settings > Plugins when required. Open demo scenes and check console. Test coexistence. If incompatible, keep Terrain3D and use simple water fallback; document and request approval for permanent replacement.
4. Configure Git LFS for large binary assets if appropriate (`git lfs track '*.blend' '*.glb'`); ignore .godot cache, temporary renders and local secrets. Do not ignore source assets or addon files needed for reproducibility.
5. Establish headless smoke test: `godot --headless --path . --editor --import --quit` then `godot --headless --path . --quit-after 120`. Check logs as well as exit codes. GUI test is separate.
Gate: editor opens, no parse/import errors, version manifest complete, existing project still runs.

## P01 — Visual lab (mandatory approval)
Create `scenes/lab/visual_lab.tscn` with Node3D root, Terrain3D, directional light, WorldEnvironment, orthographic camera rig, water, asset roots and native-resolution CanvasLayer UI. Follow installed Terrain3D demo for region creation and API signatures. Create 128×128 m test area, low rolling terrain, meadow/dirt/soil textures, one narrow stream, two fields, three dwellings, 5 tree variants, fence, bridge and five workers. Use actual Nepal-inspired models, not placeholder geometry for approval. Keep terrain beyond test area visually unobtrusive.

Camera: target pivot at ground, yaw 45°, pitch -35.264°, orthographic size initially 60 m; position camera along rotated local +Z at distance sufficient for clipping. Test 30/60/120 m zoom. Use one world SubViewport with own World3D or explicitly shared world; display texture in UI container with nearest filtering. Resize to integer multiples where possible. Disable temporal AA and motion blur for pixel test; compare shadow filtering. Map input to viewport coordinates before projecting rays. Test pan at fractional world positions and snap camera translation in camera-plane pixel increments if needed (world units per pixel = orthographic vertical span / viewport height, accounting for keep_aspect). Do not snap gameplay positions.

Create two render adapters: A uses Sprite3D with fixed orientation matching camera projection, transparent alpha and consistent ground anchors; B uses GLB MeshInstance3D. For A test occlusion behind buildings, slope contact, transparent sorting, camera rotations and shadows; if billboards fail, test depth-aware meshes or choose B. Both adapters consume same world positions and definitions. Use the same sun, camera and seed. Render 640×360, 960×540, native 1080p; compare full screen and crops. No fake screenshot. Capture camera pan video or consecutive frames to inspect shimmer. Run benchmark per QA.md. Present side-by-side evidence and recommendation, then STOP for approval.

## P01.2 — Art direction and settlement composition (mandatory approval)

The 3D architecture is approved and P01.1 is the reviewed baseline. Preserve `scenes/lab/visual_lab.tscn` and `scenes/recovery/settlement.tscn`. Use `scenes/art_direction/art_direction.tscn` for a curated 20–30-structure village. Test property boundaries, crop distribution, materials and lighting with matched captures. Use 960×540, 1280×720 and 1920×1080 internal resolutions and the existing camera path. Keep comparisons, graphical notes, and technical benchmark results in `docs/evidence/P01.2/`. The owner's assessment of P01.1 was 69/100. The artistic acceptance target remains 85/100 with explicit owner approval. Successful technical tests leave this gate pending.

## P02 — Procedural world generation and world data

The accepted P01.2 environment is the development baseline. Open `scenes/world/world_demo.tscn` to generate the 512 × 512 m valley. The generator builds native terrain, connected channels, seven biomes, soil and traversal data, resources, vegetation and a starting foundation. Use logical chunks of 64 m by default. A data resource defines generation settings and stable gameplay definitions. Presentation resolves models and material paths through separate tables.

The reference scenes remain reproducible through their scene files. The versioned save contains the exact generated base and sparse edits with persistent IDs. Test at least ten fixed seeds, including signed edge inputs, before review. Publish actual captures and an RTX 3060 release benchmark. P03 requires separate owner approval.

[P02 architecture and evidence](evidence/P02/README.md)

## P03 — Construction and infrastructure
Study Kenney starter kit, reuse only licensed isolated components. Create BuildingDefinition resources, registry and placement controller. Raycast terrain from mouse, snap logical footprint, rotate by 90°, validate every occupied cell and slope; preview green/red and show reason. Reserve resources atomically only on confirmation. Cancel releases reservation; demolition releases occupancy and invalidates jobs. Construction stages: foundation, frame, walls, complete; require delivered materials and work ticks. Paths use Curve3D/terrain texture painting, with logical path costs. Fences follow polygon edges; bridges require valid banks and explicit walkable connection. Test overlaps, rotated rectangular footprints, edge cells, insufficient resources, cancellation and inaccessible sites.

## P04 — Economy, jobs and movement
Implement fixed tick scheduler (start 5 Hz, configurable), central stock ledger, job queue, reservations and worker states. Jobs: gather wood, haul, build, farm, feed animals. A job has one worker reservation; inventory transactions are atomic and never negative. Pathfinding uses AStarGrid2D on logical XZ cells or NavigationServer3D if validated; choose one primary solution. Stagger path requests, cache paths and invalidate when occupancy changes. Movement interpolates render positions; animation direction from velocity, idle when stopped. Unreachable jobs retry with backoff, release reservation and show reason. Avoid one physics body per distant worker. Test two workers competing for last stock, cancellation during delivery, blocked routes and pause/speed changes.

## P05 — Agriculture and livestock
Create field polygon editor, rasterize to cells, reject overlaps/water/steep land. Soil preparation, sowing, growth and harvest use tick-based data and four visual stages. Fertility/moisture affect configurable fictional yields; water proximity can influence moisture without fluid simulation. Pen capacity, animal needs and production are data-driven. Test empty fields, seasonal changes, resource shortages and harvest accounting. Historical crop and species list requires review.

## P06 — UI, persistence and progression
Implement native Control scenes for top bar, build catalog, inspector, objectives, minimap, pause/settings. Signals update values, not per-frame polling. Minimap caches static terrain and updates dynamic markers at limited frequency. Add versioned save JSON in user://, write temporary file then replace safely, retain backup; validate schema and reject corrupt data without losing existing saves. Store seed, generator version, world modifications, buildings, jobs, villagers, animals, stock, clock and ID counters. Restore references by stable IDs. Test round trip, corrupt save, unknown schema and interrupted save. Add onboarding goals and configurable starting scenario.

## P07 — Polish, optimization and release
Expand to 512×512 m and 30–50 workers only after lab passes. Use Terrain3DInstancer/MultiMesh for static foliage, spatial batches, LOD where visible, shared materials and texture atlases. Profile CPU/GPU separately, avoid per-frame regeneration, cap pathfinding work. Add subtle wind, water animation, audio, optional rain and season textures; disable expensive effects by default. Test 100-worker stress scenario separately. Configure Windows export templates, export preset and clean build; verify on target desktop without editor. Package licenses and credits. Do not claim release-ready until QA gates pass.

## Proposed project layout
```
project.godot
addons/                 # pinned third-party dependencies
scenes/lab/             # controlled rendering tests
scenes/world/           # terrain, camera, render adapters
scenes/ui/              # native resolution interface
scripts/core/           # clock, IDs, signals, registry
scripts/world/          # grid, generator, occupancy
scripts/simulation/     # jobs, stock, workers, farms, animals
scripts/render/         # sprite and mesh adapters
scripts/persistence/    # save schema and migrations
resources/definitions/  # typed building/crop/animal resources
assets/source/          # Blender masters or links to source repository
assets/generated/       # GLB, PNG atlases, metadata
 tools/                 # Blender export and asset validation scripts
 tests/                 # headless test runner and fixtures
 docs/                  # this package and evidence
```



## P03 implementation

`world/construction` connects registry definitions, a shared occupancy index, footprint and infrastructure validators, localized grading and lifecycle transactions to the P02 `WorldData`. `scenes/construction` owns previews, catalogue input and visual adapters. The WorldGrid handles traversal for roads, fences, gates and bridges from committed records. Save schema 2 retains the generated base and sparse edits and supports a safe schema 1 read.

[P03 architecture, controls and evidence](evidence/P03/README.md)

## P04 live simulation

`world/simulation` uses a fixed clock, a centralized scheduler, a worker state machine, inventory transactions, a ledger, household assignment and a route cache over WorldGrid. The same P03 ConstructionManager applies foundation changes and stage transitions after delivery and labor. Existing Terrain3DInstancer batches follow timber depletion and scheduled regrowth. `scenes/simulation` adapts records into actors, snapshots and native controls. Schema 3 attaches a versioned simulation payload and reads earlier world schemas.

[P04 architecture and economy rules](evidence/P04/ARCHITECTURE.md)
