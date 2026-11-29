# Product and technical blueprint

## Vision and scope
Dewabhumi is a fictionalized Gopala-era Nepal-inspired pastoral settlement strategy game. Player starts with a few households and cattle, gathers wood and food, constructs shelter and storage, establishes paths and fields, and grows a self-sustaining settlement. Historical claims, chronology, crops, buildings and technologies need independent review; do not present modern rural references as authenticated ancient reconstructions.

Primary reference: Land & Liege screenshot supplied by owner. Borrow its distant elevated view, muted natural colors, compact readable structures, fine ground texture, irregular field boundaries, sparse trees and consistent shadows. Secondary references: Settlers IV (workers), Age of Empires II (directional asset conventions), Townsmen (progression), Ostriv/Foundation (organic paths), Norland (readability), Farthest Frontier (agriculture), Empires (hybrid approach). Do not copy copyrighted assets or claim their exact internal implementations are known. Waterfalls Dream is optional future technical inspiration only.

## Visual contract
Orthographic camera, starting yaw 45°, pitch 35.264° downward; tune with side-by-side screenshots. Fine pixel detail, not oversized pixels, voxel blocks, thick outlines, photorealism or cinematic depth of field. Start 960×540 internal world viewport with nearest-neighbor 2× presentation at 1920×1080; compare 640×360 and native 1080p. UI renders at native resolution. Keep zoom discrete where needed; map mouse coordinates through actual viewport rect and account for letterboxing. Test camera pan for shimmer. No excessive grass geometry, bloom, dense fog, dramatic cliffs or snow peaks in initial map. Generated UI image is an aspirational layout only, not the primary art benchmark.

Palette starting values (not sampled): grass #637C46, light grass #82935B, forest #3E5735, dirt #9A8963, soil #796449, thatch #B5A16D, timber #68523C, mud #C4B38F, stone #82837A, water #527F83. One directional sun, consistent shadows, neutral ambient light. Avoid baked and realtime double shadows.

## Architecture decisions
Godot 4 Forward+ candidate; pin exact version only after dependency smoke test. Typed GDScript. Terrain3D confirmed. Waterways confirmed candidate for rivers; Emil J shader confirmed candidate for ponds. Use simple mesh/animated texture fallback if compatibility fails. Compare hybrid Sprite3D assets (four building orientations, eight worker directions) with optimized GLB meshes using identical terrain, camera, assets and lighting. Do not assume Land & Liege uses either. Choose one after approval; simulation must remain shared.

Prototype: 128×128 m logical play area inside supported Terrain3D region size, three building types, 5 tree variants, two fields, one stream, bridge, fences, five villagers. MVP: 512×512 m = 262,144 m², 1 m logical cells, 0–30 m relief, 12+ building types, 30–50 villagers. All numbers are proposed targets. RTX 3060 12 GB, i9-10900K, 32 GB RAM; 1080p 60 FPS target, not measured.

## Gameplay
Core loop: gather → deliver → construct → produce → consume → expand. Pause and 1×/2×/4× speed; fixed simulation tick independent of rendering. Start at 5 households (population and stock configured in scenario resource), no combat or multiplayer in MVP. Player selects construction type, previews footprint, rotates, validates slope/occupancy/path access, reserves resources, assigns work, sees construction stages and receives completed capacity. Workers reserve jobs and stock, navigate, collect, deliver, complete or release reservations on failure. Farms progress through soil/seedling/mature/harvested states; livestock consume food/water and provide configurable products. Use fictional balancing values explicitly, not historical yields. Show shortage and blocked-job reasons. Prevent negative stock and duplicate reservations. Save/load entire settlement; no cloud requirement.

## Interface
Top bar: time controls, year/season, food, wood, stone, population/housing. Bottom construction categories: housing, farming, livestock, production, storage, infrastructure. Selected item shows cost, footprint, requirements and placement error. Left optional objectives panel; right inspector for selected building/villager. Bottom-right minimap with camera rectangle, click to navigate. Escape cancels placement, right-click cancels or deselects; WASD/edge pan optional, wheel zoom, Q/E rotate by 90° only after renderer supports it. Keyboard focus must not trigger world actions. UI scales independently from pixel world; readable labels, tooltips, contrast, no mandatory tiny text.

## Data and ownership
WorldGrid: integer Vector2i cell, elevation, slope, fertility, moisture, occupancy ID, path cost. World seed and generator version persist. BuildingDefinition Resource: id, display name, category, footprint, cost dictionary, max slope, work ticks, capacity, stage asset IDs. BuildingState: stable ID, definition ID, cell, orientation, stage, delivered stock, progress, workers. VillagerState: ID, household, cell/position, needs, job ID, inventory. Job: ID, type, target, source, priority, reserved worker, status. Stock ledger: location, resource ID, quantity, reserved. FarmState: polygon/cells, crop ID, growth ticks, stage. AnimalState: ID, species, pen, needs. Store integer quantities and stable IDs, not scene node paths. Signals notify UI; rendering observes data and never owns economy. Validate all IDs and save schema on load.

## Non-goals
No physically simulated global water, voxel terrain, complex combat, huge open world, photorealism, individual grass physics, online multiplayer or historical certainty in first release. Advanced weather and waterfalls only after visual/performance gates.

## P01.2 — Applied art direction

Use roof and wall values to differentiate structures at 60 m gameplay framing. Keep the majority of residential plots visibly separated by entrances, yards, and paths. Reserve substantial contiguous space for fenced fields and open pasture. Use small young trees and hedges near holdings, compact trees along woodland edges, and unobstructed settlement approaches. The earlier rendering comparison remains a baseline. Real-time 3D is the approved renderer.
