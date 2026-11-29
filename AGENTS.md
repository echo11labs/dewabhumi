# Dewabhumi — repository instructions

Build an original Nepal-inspired pastoral settlement strategy game in Godot 4, not a cinematic RPG. Read `docs/BLUEPRINT.md`, `docs/IMPLEMENTATION.md`, `docs/ASSETS.md`, `docs/RESOURCES.md` and `docs/QA.md` before changing code. Follow the primary visual reference in `references/primary-land-and-liege.jpeg`; `aspirational-ui.png` is a generated UI concept, not an achievable quality guarantee or historical evidence. If these conflict, the primary reference wins.

## Non-negotiable rules
- Inspect existing repository, assets, engine versions and Git status first. Preserve working code and user changes. Never delete or reset unrelated work.
- Use typed GDScript, Godot 4, Terrain3D, Waterways and Emil J water shader candidates. Verify exact compatible tags and licenses before installing; do not invent APIs. Waterfalls Dream is research only, never a build dependency.
- Build small, runnable increments. P00 and P01 are complete. P01.2 is accepted as the development baseline. Preserve the P01, P01.1 and P01.2 reference scenes. P02.1, P03, P04, P05 and P05.1 are accepted for continued development. P06 is complete for owner review. Preserve previous scene entry points. ART-01C is authorized. ART-01D, ART-01E, ART-02 and P07 await owner approval. No placeholder cubes or generic European assets in final screenshots.
- Prefer native APIs and small modules over overlapping frameworks. Keep simulation independent of rendering. No paid assets without approval. No network services required for gameplay.
- Do not claim a test passed unless executed. Report commands, exit status, screenshots, frame times, limitations and changed files. If Godot, Blender, GPU or GUI unavailable, state it and supply reproducible local commands; do not fabricate screenshots.
- Record dependency provenance, version, license and asset attribution. Do not redistribute reference-game artwork as game assets. No invented historical claims.
- Update `docs/STATUS.md` after each milestone with evidence, unresolved issues and next task. Commit only if requested. Ask before destructive actions or major architectural changes.


## P01.2 art direction

Retain real-time 3D, Terrain3D, Waterways, Material Maker exports, and Terrain3DInstancer. Use curated household properties, connected routes, recognizable agricultural states, and woodland edges around open cultivated land. Use the supplied Land & Liege screenshot for spatial hierarchy, restrained materials, and readability. Use fictionalized Nepal-inspired architecture and crops where details remain unverified. Use actual Godot capture evidence and evaluate graphics separately from frame-time results.


## P02 world and asset boundaries

Keep logical cell data, gameplay definitions, resources and saves independent of rendered files. Preserve stable IDs when updating GLBs or materials. Use the Terrain3D, Waterways, Terrain3DInstancer and orthographic camera systems already integrated. Keep 64 m logical chunks separate from Terrain3D regions. Store the exact versioned generated base and sparse world edits. Validate seeded generation, replay, navigation, assets, and performance against actual project runs. Develop production art and gameplay on separate tracks.

## P04 simulation boundaries

Authoritative people, jobs, inventories, needs and household records live in WorldData. Advance construction through delivered stock and labor in normal gameplay. Keep worker presentation replaceable and keep phase benchmark claims tied to measured population, activities, speed and sampling duration.

## P05 agriculture and livestock boundaries

Seasonal calendar, soil modifications, fields, pastures, animals, herds, and food storage/spoilage live in `WorldData.simulation` (Schema 4). Crop and animal definitions are data-driven (`resources/world/crop_definitions.tres`, `resources/world/animal_definitions.tres`). Crop/cattle/shelter visual assets remain replaceable via `AssetRegistry` without altering gameplay state.
