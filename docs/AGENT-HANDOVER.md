# Agent handover

Read this first, then `docs/STATUS.md`, `AGENTS.md` and `docs/evidence/ART-01C/README.md`. This file is
written so an agent with no access to previous conversations can resume.

Last updated: 2026-11-29, end of the ART-01C takeover pass.

## Where the project stands

- Godot 4.6.3 (`.local/godot/Godot_v4.6.3-stable_win64_console.exe`), typed GDScript, Terrain3D v1.0.2,
  Waterways, Blender 5.2.2 LTS, Python 3.12, FFmpeg (DAZ Studio copy at
  `/c/Program Files/DAZ 3D/DAZStudio6/bin/ffmpeg`).
- Accepted phases: P00, P01, P01.1, P01.2, P02, P02.1, P03, P04, P05, P05.1, P06, ART-00, ART-01A,
  ART-01B. **ART-01C is implemented and verified, awaiting owner review.** ART-01D, ART-01E, ART-02 and
  P07 are **not authorized**; do not start them.
- The repository still has **no Git commits**. Every file is untracked. Do not run destructive Git
  commands; do not create a commit unless asked.

## Exact next action

Owner review of ART-01C evidence in `docs/evidence/ART-01C/` (before/after pairs, `PERFORMANCE.md`,
`LIMITS.md`). If accepted, the next authorized work is ART-01D, which should start with the reed/tuft tonal
pass and the decision on adopting KayKit Forest Nature (CC0) for undergrowth diversity.

## State of the working tree at handover

- Tests: `p02_world_test` 264, `p02_presentation_test` 9, `p03_construction_test` 78, `p04_simulation_test`
  37, `p05_agriculture_livestock_test` 34, `p05_1_sustainability_test` 5-year runs for 12/50/100 all
  `sustainable=true` with `err=0`, `p05_1_systems_audit_test` 43, `p05_balancing_scenarios` five scenarios
  `risk=Low`, `p06_ui_progression_test` 27, `art01_ab_validation_test` 20, `art01c_visual_test` 69. All
  exit 0 with 0 failures.
- Release build: `.local/art01c-ship2/Dewabhumi.exe` (exported 2026-11-28 22:55), console twin copied from
  `.local/windows_release_x86_64_console.exe`.
- Evidence captures: `docs/evidence/ART-01C/*.png`, superseded pass in `iteration-1/`.
- Benchmark raw logs: `docs/evidence/ART-01C/art01c-bm-*.log`.

## Toolchain quirks that will bite you

1. **Blender must run with `--factory-startup`.** User extensions ship a numpy that shadows Blender's own
   and the glTF exporter dies with `No module named 'numpy.ma'`. The failure is silent if you only check the
   exit code of the wrapper script.
2. **Existing files in this repo have mixed CRLF/LF endings.** Whole-file in-place rewrites can fail. Write
   the new content to `*.next.*` and `mv -f` it over the original.
3. **A single shell command may not exceed ~295 s.** Split long benchmark matrices; export first, then run
   configurations individually.
4. **Godot `Color("#hex")` is sRGB.** Vertex colours are consumed as linear, so call
   `Color.srgb_to_linear()` before `SurfaceTool.set_color()`. Omitting it washes everything out.
5. **MultiMesh `use_colors` overrides mesh vertex colour.** Use separate meshes per colour variant instead
   of per-instance tint, which is what the ground cover now does.
6. **Terrain3D exposes `lod0_range`/`lod1_range` but `LODs` is editor-only.** Do not try to assign LOD
   scene arrays at runtime; set ranges and let the engine reduce the scene's own mesh.
7. **`--capture-art01c <dir> <label>`** on `scenes/app/dewabhumi_app.tscn` writes the evidence set and a
   bus-recording WAV. Use `--audio-driver Dummy`; the record effect still captures the mix.
8. **`--benchmark-p05-1 --population=N --cattle=M [--pan-art01c]`** prints `P05.1 PERF ...` lines for 1x and
   4x in one run.

## Files this pass changed

`tools/make_valley_trees.py`, `scenes/world/valley_plant_mesh.gd`, `scenes/world/valley_ground_cover.gd`,
`scenes/world/valley_woodland_detail.gd` (new), `scenes/world/world_population_presentation.gd`,
`scenes/world/world_terrain_presentation.gd`, `scenes/construction/construction_demo.gd`,
`scenes/simulation/settlement_actors.gd`, `scenes/app/audio_manager.gd`, `scenes/app/valley_capture.gd`,
`world/progression/audio_router.gd`, `world/asset_registry.gd`, `resources/world/vegetation_visuals.tres`,
`assets/production/animals/cattle_visual.tscn` (new), `tests/art01c_visual_test.gd`, plus documentation.

## Rollback

`.local/ART-01C-takeover.tar` (SHA-256 recorded in `.local/ART-01C-takeover.tar.sha256`, and in
`docs/evidence/ART-01C/TAKEOVER.md`) is the pre-ART-01C snapshot. It is older than this pass; restoring it
loses all ART-01C work. There is no checkpoint newer than this pass — create one before the next large edit.
