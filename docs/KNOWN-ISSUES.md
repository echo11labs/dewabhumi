# Known issues

Open items only, newest first. Fixed items belong in `WORKLOG.md`.

## Art

1. **Reed and tuft tone reads pale.** The blades carry correct linear colour at source (verified in the GLB
   `COLOR_0` attribute), but render lighter than authored under the current sun and ambient fill. A tonal
   pass belongs in ART-01D.
2. **Cattle are a placeholder silhouette.** CC0 Holstein-style cow; no zebu hump, no grazing clip, calves
   are uniformly scaled. Owner intends to replace with own art.
3. **Distant terrain skirt seams** remain visible in wide shots; inherited from the terrain presentation.
4. **Grass aliases at the widest zoom** (165 m / 230 m spans) because blades are thin geometry with no
   imposter billboard.

## Performance

5. **250/75 at 4x misses the frame target** during camera pan (27.10-27.71 ms p95). 1x is inside target
   (10.75 / 11.08 ms). Cause is simulation tick cost (24-25 ms per tick at 4x) rather than art.
6. **Occasional 130-370 ms frame and tick outliers** appear in most benchmark samples, including 12/4, and
   were not isolated. `max_tick` matches `max_frame` in each case.
7. **`cpu_mib` reports 0.0** in the release build; `OS.get_static_memory_usage()` is not populated, so that
   benchmark field is unavailable rather than zero.

## Pipeline

8. **Blender needs `--factory-startup`.** Without it a user extension's numpy breaks the glTF exporter and
   the failure is easy to miss.
9. **Mixed CRLF/LF endings** in existing repository files make whole-file in-place rewrites fail; stage and
   `mv -f` instead.
10. **A single shell command cannot exceed roughly 295 s**, so the four-configuration benchmark matrix has
    to be run in pieces.

## Verification debt

11. **Cow facing was derived, not observed.** Front limbs sit at -Z in `cow_styloo.glb` (confirmed from skin
    joint translations), so the wrapper carries a 180 degree yaw. Nobody has watched a walking cow in a live
    session to confirm it does not moonwalk.
12. **No Git history exists.** Every file is untracked and there is no checkpoint newer than the
    pre-ART-01C tarball.
