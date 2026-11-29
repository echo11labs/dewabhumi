# Status

## P00 — Fresh setup

Initialized a clean Godot project and Git repository. Pinned Godot 4.6.3 and Terrain3D v1.0.2. Blender 5.2.2 LTS generated thirteen original GLB models. The editor, headless project, and Windows release open. Headless import and graphical editor checks are clean with the optional Terrain3D editor dock disabled. The Terrain3D extension logs a Godot compatibility deprecation at runtime. Its isolated sample logged a navigation script error at shutdown. The water candidates remain optional and the lab uses an original stream mesh and shader.

## P01 — Visual lab

Built one shared settlement with two selectable rendering adapters. Captured the paired comparison in-engine on the RTX 3060, including three internal resolutions, a close view, and stepped pan frames. The real-time 3D route retains clearer ground contact and structure detail in the close views. Both adapters passed the 1080p lab frame-time targets on the RTX 3060. Real-time 3D scored 83.25/100 and hybrid 74.5/100 against an 85/100 threshold. Recommend real-time 3D for the next visual pass. P02 is paused pending the visual gate and owner approval.

[Visual lab evidence](evidence/P01.md) · [Dependencies and assets](DEPENDENCIES.md)


## P01.1 — Visual quality recovery

The owner approved real-time 3D and rejected the P01 graphical benchmark, with a separate visual assessment of approximately 43/100. The original comparison and benchmark are preserved as the baseline. The recovery scene is now the project entry point and contains 16 buildings, clustered foliage, three fields and two livestock enclosures. It uses Waterways for the river, Material Maker maps in Terrain3D, and Terrain3DInstancer for vegetation. The Windows RTX 3060 release measured 3.93 ms p95 at 1080p during camera pan and zoom. Graphical acceptance remains with the owner. P02 remains paused.

[Dependency audit](P01.1-DEPENDENCY-AUDIT.md) · [P01.1 evidence](evidence/recovery/P01.1.md)


## P01.2 — Art direction

The owner reviewed P01.1 at approximately 69/100 for graphical quality. The P01.2 lab is a separate scene with 24 structures, ten yards, six gardens, six fields and two pastures. It retains the P01.1 renderer and integrated tools. The Windows RTX 3060 release recorded 4.52 ms p95 at 1080p in pan and zoom. The owner accepted P01.2 for development and approved P02. Production building, vegetation and crop art may be upgraded independently of gameplay. P03–P07 are pending.

[P01.2 implementation and evidence](evidence/P01.2/README.md)


## P02 — Authorized

The owner accepted P01.2 for development. The recorded 1080p RTX 3060 pan-and-zoom baseline is 4.52 ms p95 and 4.68 ms p99 on the Windows release with stationary actors. Godot 4.6.3, Terrain3D v1.0.2-stable and Waterways cd4c633 are pinned. The reference scenes hand-author building placements, routes, field polygons, and tree exclusion zones. Their viewport, terrain textures, water material and vegetation assets are reusable. The pre-P02 working tree had no Git HEAD. The rollback checkpoint is `.local/P01.2-checkpoint.tar` with a detached SHA-256 in `.local/P01.2-checkpoint.sha256`. The archive excludes tool downloads and generated editor caches.


## P02 — Ready for owner review

The P02 world scene opens a 512 m generated world. The phase includes seeded water and terrain, seven biomes, soil and buildability layers, natural resources, chunk indexing, traversal, and versioned saves. Separate gameplay and visual tables let a Jhupro keep its ID, footprint, cost and capacity when its GLB changes. The model-switch and save/reload evidence is recorded. The fixed-seed suite passed 264 checks across 11 seeds. The RTX 3060 release measured 4.70 ms p95 during native 1080p pan and zoom. At that review, P03 awaited approval.

[P02 evidence](evidence/P02/README.md)

## P02.1 and P03 — Owner review

The owner provisionally accepted P02 and authorized construction. P02.1 blends forest, ground and bank materials independently of gameplay biomes, softens the visible river junction, reduces glare and carries the terrain beyond the playable grid. The P02 rollback archive is `.local/P02-checkpoint.tar`.

F5 starts the P03 construction scene. Buildings, grades, roads, fences, gates, bridges, fields and pastures share the same persistent occupancy and terrain data. Placement gives specific validation feedback. Construction stages can be advanced through the development inspector. The original scene entry points remain available. The owner subsequently approved P04.

[P03 evidence](evidence/P03/README.md)

The final Windows release recorded 4.33 ms p95 and 4.39 ms p99 at native 1080p with 250 buildings, infrastructure and an active placement preview. All 78 P03 checks, 264 fixed-seed P02 checks and 9 native presentation checks passed. The evidence includes a verified save round trip and building, fence and vegetation swaps. The benchmark excludes active population simulation.

## P04 — Authorized after P03 review

P03 is accepted for continued development. The P03 pre-change checkpoint is `.local/P03-checkpoint.tar`. The starting performance reference is P03's 4.332 ms p95 construction stress case on RTX 3060 at 1080p. The catalogue now keeps the category, selected card, preview and placement information synchronized. P04 introduces physical inventory movement and labor while preserving the P03 scene. P05 awaits owner review.

## P04 — Ready for owner review

F5 runs the 12-adult settlement. Settlers reserve jobs, travel, harvest, carry, deliver, build, consume supplies and rest. A completed Jhupro housed one three-person household in the normal gameplay captures. The 2,500-tick test reopened an active save and completed the house, yard and workshop through labor. Timber, stone, clay, food, water, tools and worked timber reconciled exactly. P04 passed 37 checks. P02 and P03 passed 351 regression checks.

At native 1080p on the RTX 3060 and i9-10900K, 100 active villagers measured 4.379 ms p95 at 1× and 4.188 ms at 4× in the packaged release. The fixtures also ran at 12, 50, 250 and 500. The exploratory runs still show route retries and occasional long ticks. P05 remains paused for owner approval.

[P04 evidence](evidence/P04/README.md)

## P05 — Ready for owner review

F5 runs the pastoral and agricultural settlement with 12 villagers and 4 starting cattle. Added Nepal-inspired `SeasonalCalendar`, `SoilSystem`, `IrrigationSystem`, `CropDefinition` (Millet, Rice, Barley), `CropField`, `CropGrowthSystem`, `AgricultureManager`, `LivestockManager` (`AnimalData`, `PastureManager`, `HerdManager`, `AnimalNeedsSystem`, `AnimalProductionSystem`, `BreedingSystem`), `FoodStorageSystem`, `FoodConsumptionSystem`, `FoodSustainabilityAnalyzer`, MultiMesh crop visuals, cattle actors, UI inspection panels, and Schema 4 persistence with Schema 1–3 migration.

Preliminary P04 maintenance audited route caching and retries, adding `.local/P04-checkpoint.tar`, partial cache eviction, cell-localized path invalidation, bounded exponential retry backoff, and diagnostic counters. All 34 P05 checks, 41 P04 checks, 78 P03 checks, 264 P02 world checks, and 9 P02 presentation checks passed with zero resource discrepancies across all 15 tracked resources. On the Windows RTX 3060 / i9-10900K release at 1080p, 100 villagers and 30 cattle measured 4.620 ms p95 (248.72 FPS) at 1× and 4.768 ms p95 (243.05 FPS) at 4× with 0 retries. P06 remains paused for owner review.

[P05 evidence](evidence/P05/README.md)

## P05.1 — Gameplay acceptance & economic validation

Completed full P05.1 audit on `.local/p05-1-build/Dewabhumi.exe`. Fixed starting seed shortage for Rice (`24` seeds/crop), made river water deposits renewable, added direct riverbank drinking fallback when communal storage is full of grain, capped manure collection at `24`, raised Granary capacity to `240`, and fixed `_terrain_texture()` compressed/mipmapped image conversion in `scenes/recovery/settlement.gd`.

Verified 5-year (14,400-tick) economic sustainability for `12/4`, `50/15`, and `100/30` with positive net food production and zero resource discrepancies. Verified independent crop balancing (Millet, Rice, Barley), all 17 livestock behaviors, navigation/job recovery, Schema 1–4 migrations, and asset replacement. On RTX 3060 / i9-10900K at 1080p, `100/30` measured `7.105 ms` p95 (`205.72 FPS`) at `1×` and `7.078 ms` p95 (`203.16 FPS`) at `4×` with `0` abandoned jobs. P06 remains paused for owner approval.

[P05.1 audit evidence](evidence/P05.1/README.md)

## P06 — Player experience, interface & progression

F5 now launches `scenes/app/dewabhumi_app.tscn` with a functional Main Menu (`Continue`, `New Settlement`, `Load Settlement`, `Settings`, `Credits`, `Exit`), New Settlement Configuration, staged World Generation screen, Pause Menu, Save/Load Slot Manager, Settings, Help/Tutorial, and `GameplayHUD` (persistent top HUD, bottom category/thumbnail/unlock construction toolbar, right contextual inspector, minimap + overlays, event-driven notifications, 10-step interactive tutorial, and 9-tab Settlement Management window).

Implemented 4-stage `SettlementProgression`, `ObjectiveTracker` (11 gameplay objectives), controlled `PopulationGrowth`, `DifficultyConfig` (`Relaxed`, `Standard`, `Challenging`, `Custom`), `NotificationManager`, `TutorialManager`, `SettingsManager`, `SaveSlotManager`, and `AudioRouter`. All 27 P06 checks and all 465 P02–P05.1 regression checks passed (492 total, 0 failures). On RTX 3060 / i9-10900K at 1080p with full P06 UI active, `100` villagers / `30` cattle measured `4.521 ms` p95 (`251.62 FPS`) at `1×` and `4.905 ms` p95 (`245.81 FPS`) at `4×`. P07 remains paused for owner review.

[P06 evidence](evidence/P06/README.md)

## ART-01A & ART-01B — Production pipeline, nature assets & environmental audio

Created `.local/ART-00-checkpoint.tar`. Repaired the Blender-to-Godot GLB pipeline in `tools/art01_pipeline.py` and `tools/validate_art01_glb.py` (importing glTF + textures, merging loose vertices, decimating to budget, grounding `min_z = 0`, packing images into self-contained GLBs). Integrated 4 MultiMesh-batched CC0 Poly Haven GLBs (`woodland_boulder.glb`, `medium_rock.glb`, `river_stone.glb`, `timber_debris.glb`) into `WorldPopulationPresentation` and extracted 3 CC0 ambientCG 1K-PNG ground packs (`Ground109`, `Ground106`, `Ground054`).

Implemented `AudioManager` (`scenes/app/audio_manager.gd`) with 19 CC0-original `.ogg` streams across `Environment` loops, a bounded 12-voice `AudioStreamPlayer3D` pool, a 4-voice `UI` pool, distance attenuation, real-time cooldowns (pause & 4× safe), and persistent `SettingsManager`/`AudioRouter` volumes. All 512 checks passed (0 failures). On RTX 3060 / i9-10900K at 1080p, `100/30` measured `4.631 ms` p95 (`245.81 FPS`) at `1×` and `5.959 ms` p95 (`236.26 FPS`) at `4×`. ART-01C/D/E and P07 remain paused for owner approval.

[ART-01AB evidence](evidence/ART-01AB/README.md)

## ART-01C — Ready for owner review

ART-01C is implemented on the P06/ART-01AB baseline with presentation-only changes; save schemas, resource IDs, yields, seed costs, growth durations and economic balancing are untouched. A takeover review of the first pass found three defects the test suite could not see, and they are now fixed: the Blender authoring run had been failing silently (`No module named 'numpy.ma'` from a user extension's numpy shadowing Blender's, fixed with `--factory-startup`) so canopy meshes were stale and detached from their trunks; hex colours passed to `SurfaceTool.set_color()` were being consumed as linear and rendered roughly two stops too bright; and ground cover was too sparse to be visible (about one tuft per 200 m2).

Sal, Peepal and Khair were rebuilt with root flare, tapered trunks and a filled, connected crown, plus new sapling, dead-tree, stump, fallen-branch, litter, grass-tuft and bank-reed meshes; the world now renders the authored canopy and lets Terrain3D reduce it by distance (`lod0_range` 46 m, `lod1_range` 104 m). Ground cover samples every second cell with three colour-variant MultiMeshes (~23.6k grass, ~4.9k fern, ~0.8k reed instances at seed 14791) and reeds follow the river polylines so banks read as a continuous edge. A new deterministic `ValleyWoodlandDetail` scatters ~820 saplings, 63 dead trees, 198 stumps, 441 fallen branches and ~2.6k litter patches through the same occupancy gate. Crops gained species silhouettes, tillering, leaf blades and dense seed heads at 0.94-1.28 m tall. Terrain gained two-scale tint variation, a wet sediment band and muted earth tints. The 228-triangle cattle placeholder was replaced by a CC0 rigged cow (4740 triangles, idle/walk clips) behind the stable `cattle` ID. Ambience was raised and the `Environment` bus gained a 6 dB amplify: measured gameplay audio moved from -54.4 dB mean / -26.8 dB peak to -30.6 dB mean / -2.8 dB peak.

All ART-01C checks pass (69), with 264 P02, 9 P02 presentation, 78 P03, 37 P04, 34 P05, 43 P05.1 audit, 27 P06 and 20 ART-01AB checks at 0 failures; the P05.1 five-year runs for 12/4, 50/15 and 100/30 report `sustainable=true` with `err=0`. On RTX 3060 / i9-10900K at native 1080p in the packaged release, the accepted 100/30 configuration measured 7.76 ms p95 at 1x and 11.94 ms at 4x stationary, and 7.77 / 12.59 ms during camera pan — inside the 16.67 ms target. The exploratory 250/75 configuration meets the target at 1x (10.75 / 11.08 ms) but misses it at 4x (27.10 / 27.71 ms). GPU time rose from ~3.9 ms to ~6.0-6.4 ms; `docs/evidence/ART-01C/PERFORMANCE.md` records the full sixteen-sample matrix and `LIMITS.md` the remaining art gaps.

ART-01D, ART-01E, ART-02 and P07 remain paused for owner approval.

[ART-01C evidence](evidence/ART-01C/README.md)

### ART-01C Windows scope recheck

Restored the pre-ART-01D building registry and kept the candidate models on disk. The Windows Lab export excludes the paused building assets. The 100/30 moving-camera recheck measured 7.280 ms p95 at 1× and 10.440 ms p95 at 4× with conserved resources. At 4×, p99 reached 134.007 ms. The 78 construction checks and 69 visual checks passed. Later phases still await owner approval.

[Scope recheck and raw log](evidence/ART-01C/README.md#windows-scope-recheck)

### Player-facing construction repair

The full-screen app Control was swallowing map clicks before construction input could process them. The gameplay view now accepts those clicks when the HUD is active, keeps menu input isolated, and maps clicks through the scaled render surface. Placement results are visible in the HUD.

Godot 4.6.3 Forward+ on the RTX 3060 ran `--path . --script res://tests/p06_player_input_test.gd` and exited 0. At a 2548 × 1320 window size, the test used the real New Settlement, Jhupro and speed controls. The map placed one planned site and rejected a repeat click. The simulation recorded three deliveries and four labor jobs, housed three villagers and conserved settlement stock. P03 construction passed 78 checks and P06 progression passed 27 checks using `--headless --path . --script` with their respective test scripts. The native run emitted a Terrain3D deprecation warning and an ObjectDB shutdown warning. This run covers one founding workflow on seed 14791 at 4× and does not evaluate overall game design or balance.

[Native run log](evidence/P06/player-input.log) · [In-engine capture](evidence/P06/player-workflow.png)

### Procedural map boundary and tree visuals

The out-of-bounds landscape and its straight river extension now soften into world-space haze. Five downloaded mature broadleaf variants and three saplings replace the eight existing tree visuals behind stable IDs. The Godot RTX 3060 capture recorded all four zoom levels for seed 14791. Nine Terrain3D presentation and harvest/regrowth checks passed. Release performance remains unmeasured for this visual change.

[Matched screenshots, logs and attribution](evidence/landscape-boundary/README.md)
