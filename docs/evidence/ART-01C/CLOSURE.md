# ART-01C closure verification

Build: `.local/art01c-ship6/Dewabhumi.exe` (Windows release, export 2026-11-29).
Machine: i9-10900K, RTX 3060 12 GB, 32 GB RAM, Windows, Vulkan Forward+, native 1920x1080,
`--audio-driver Dummy` for captures and benchmarks, VSync disabled for benchmarks.

## 1. Cattle behaviour, observed in the release runtime

The fixture `scenes/app/cattle_observation.gd` starts a settlement through the normal new-game path,
builds a completed Goth, encloses a pasture, then advances the real simulation in real time
(`clock.frequency` = 18 ticks/s, driven from wall-clock delta) while following one animal and logging
every rendered frame.

```
Dewabhumi.console.exe --resolution 1920x1080 --audio-driver Dummy -- \
  --observe-cattle F:/Game-Development/Dewabhumi-Godot/docs/evidence/ART-01C/cattle-observation-release
```

Outputs: `cattle-observation-release/` — 19 frames, `cattle-observation.csv` (per-frame state),
`cattle-observation-summary.txt`, `cattle-after-load.png`.

| Measurement | Result |
|---|---|
| Frames logged | 1 112 |
| Activity frames | walking 340, idle 377, grazing 243, drinking 182, returning_to_shelter 48, resting 249 |
| Walking frames (>0.10 m/s) | 346 |
| Facing error vs measured velocity | mean 5.7°, p95 34.1° |
| Shelter approach reached | yes (resting inside 6 m of the Goth) |
| Left shelter again | yes |
| Save/load restoration | animal id, position and activity restored exactly; actor rebuilt |
| Animation clips played | `walk`, `iddle` |

The facing figure compares the rendered actor's yaw against its measured world displacement on the same
frame, which is what a player sees. The p95 includes turns, where the actor is deliberately smoothed. The
mean is the useful figure for walking straight: about 6°.

### Defects found and fixed during this verification

1. **Cattle moved one `move_speed` unit per tick, not per second.** `1.75 m` per tick at 18 ticks/s is
   `31.5 m/s`; the animal also overshot every target and regularly entered blocked cells. Movement now
   divides by `clock.frequency`, matching `SettlementWorker`.
2. **Retargeting every three ticks.** `move_cooldown` decremented by 5 per tick from 15, so cattle changed
   direction about 20 times per second. It now holds a target for 45 ticks (2.5 s) and decrements by 1.
3. **Permanent freeze in a blocked cell.** A cow standing on a non-traversable cell could never step out,
   because even its own cell was rejected. Stepping within the current cell is now always allowed.
4. **Frozen outside the pasture leash.** The "return to pasture" rule rejected every candidate beyond
   24 m, so an animal outside the fence stopped moving forever. Animals outside now walk to the pasture
   gate, with a greedy detour along the fence when blocked.
5. **Shelter approach overridden.** `returning_to_shelter` set a target that the same function replaced
   on the next tick, so cattle never reached the Goth. Sheltering animals now keep their target.

Not implemented: dedicated graze or rest animation clips (the CC0 cow has idle/walk/run/jump only);
grazing uses the idle clip with a head-down pitch, resting uses the idle clip with a lowered body. A
proper grazing clip belongs with the ART-01D/animal replacement work.

## 2. Colour and material defects

| Defect | Evidence | Fix |
|---|---|---|
| Saplings, deadwood and litter rendered pure white | Close crop of `cattle-0990-shelter.png` showed a white sapling; the GLB carried `COLOR_0` with a green mean of (0.111, 0.150, 0.043) | `ValleyWoodlandDetail` now applies an explicit vertex-colour material to each MultiMesh batch; the same sapling crops green/brown after the fix (`white-fixed.png` in the working log) |
| Reeds read pale against the water | Measured crop pixels: median (0.58, 0.65, 0.47) sRGB, top 5% (0.61, 0.70, 0.51), against authored `#7a854e` | Not a colour-space defect — hue was preserved and vertex colours are correct linear values. Palette toned to `#67713f`/`#727b46`/`#5d6637`, per-blade lightening reduced, tip blend darkened. Values are re-measured in the regenerated `riverbank.png` |

No double sRGB conversion remains: `_triangle`/`_quad` convert once, and the GLB payloads store linear
`COLOR_0` (verified by parsing the binary buffers).

## 3. Audio

`gameplay-audio.wav` is a 40.96 s capture of the master bus during live gameplay with the new ambience
mix, recorded by the capture fixture.

| Metric | Value |
|---|---|
| Integrated loudness | -26.5 LUFS |
| Loudness range | 1.0 LU |
| Sample peak | -2.8 dBFS (L: -3.4, R: -2.8) |
| RMS | -30.6 dB |
| Clipping | none (peak count 2, flat factor 0.000) |
| DC offset | -0.0006 |

Loop-seam analysis (decode to PCM, compare the wrap discontinuity and the 5 ms step across the loop
point):

| Clip | Length | Sample jump | 5 ms step | Verdict |
|---|---|---|---|---|
| `river_field_loop.wav` | 29.00 s | 0.0057 | 0.0002 | clean |
| `wind_loop.ogg` | 4.00 s | 0.0013 | 0.0009 | clean |
| `birds_loop.ogg` | 3.50 s | 0.0001 | 0.0001 | clean |
| `rain_loop.ogg` | 3.50 s | **0.0305** | **0.0125** | audible wrap tick |
| `insects_loop.ogg` | 2.95 s | 0.0005 | 0.0000 | clean |
| `rain_loop.ogg` after fix | 3.44 s | 0.0031 | 0.0136 | discontinuity removed; residual step is broadband noise |

The rain loop was rebuilt with a 60 ms overlap crossfade at the seam (original preserved at
`.local/rain_loop_original.ogg`).

**What this does not establish.** Loudness and seam measurements show the mix is quiet-but-clean, not
that it sounds good. I cannot listen to the game, so balance between river, wind, birds, insects,
footsteps, cattle and UI clicks, and the subjective quality of the loop transitions, remain unverified.
A supervised listening pass is still required.

## 4. Performance isolation

The 250 / 75 case was previously reported as 27 ms p95 at 4x. It was not assumed to be simulation-bound;
it was measured against diagnostic switches that are only read from command-line arguments
(`--diag-no-cover`, `--diag-no-detail`, `--diag-simple-cattle`, `--diag-no-shadows`, `--diag-no-audio`).

On the diagnostic build (250 / 75, pan, 4x), each run against its own baseline:

| Configuration | p95 ms | GPU ms |
|---|---|---|
| Baseline | 19.43 | 6.18 |
| Ground cover disabled | 19.57 | 4.65 |
| Woodland detail disabled | 19.52 | 5.96 |
| Skinned cattle replaced by capsules | 16.17 | 6.33 |
| Sun shadows disabled | 17.21 | 5.37 |

Conclusions: decorative ground cover costs about 1.5 ms of GPU time but does not move the p95 at all;
woodland detail is free at this scale; **skinned cattle and simulation tick bursts** are what move the
tail. The simulation alone reports 20.9 ms average per tick with 242 ms maxima at 4x and 250 villagers.

Straightforward fixes applied: distance animation LOD (mixers pause beyond 58 m) and the corrected cattle
locomotion. The remaining 4x tail is simulation work and is deliberately deferred to P07 rather than
papered over with art cuts.

## 5. Final regression and benchmark matrix

All suites, exit code 0:

| Suite | Result |
|---|---|
| `p02_world_test` | 264 checks, 0 failures |
| `p02_presentation_test` | 9 passed, 0 failures |
| `p03_construction_test` | 78 checks, 0 failures |
| `p04_simulation_test` | 39 checks, 0 failures |
| `p05_agriculture_livestock_test` | 34 checks, 0 failures |
| `p05_1_systems_audit_test` | 43 checks, 0 failures |
| `p05_1_sustainability_test` | 12/4, 50/15, 100/30 all `sustainable=true`, `err=0` |
| `p06_ui_progression_test` | 27 checks, 0 failures |
| `art01_ab_validation_test` | 20 checks, 0 failures |
| `art01c_visual_test` | 69 checks, 0 failures |

Benchmarks on `.local/art01c-ship6/Dewabhumi.exe`, native 1080p, 10 s samples after warm-up:

| People / cattle | Camera | p95 1x | p95 4x | GPU ms | max tick ms |
|---|---|---|---|---|---|
| 12 / 4 | stationary | 6.49 | 6.31 | 5.70 | 138 |
| 12 / 4 | pan | 6.49 | 6.36 | 5.68 | 154 |
| 50 / 15 | stationary | 6.64 | 6.52 | 5.79 | 240 |
| 50 / 15 | pan | 6.59 | 6.53 | 5.75 | 247 |
| 100 / 30 | stationary | 6.83 | 9.40 | 5.86 | 354 |
| 100 / 30 | pan | 6.84 | 10.32 | 5.82 | 348 |
| 250 / 75 | stationary | 11.84 | 28.18 | 6.25 | 249 |
| 250 / 75 | pan | 9.70 | 25.92 | 6.14 | 235 |

The accepted 100 / 30 configuration holds 6.8 ms at 1x and 9.4-10.3 ms at 4x, inside the 16.67 ms
target with margin. The exploratory 250 / 75 configuration still exceeds the target at 4x; repeated runs
varied between 19.3 and 28.2 ms p95, so a single number overstates precision. At 1x it is inside the
target.

The earlier 27 ms figure was measured before the cattle locomotion fix; the same configuration now
measures 19.3-28.2 ms depending on run, and the tail matches simulation tick bursts rather than rendering.

## 6. Reproduction

```
# release build
.local/godot/Godot_v4.6.3-stable_win64_console.exe --headless --path . \
  --export-release "Windows Lab" .local/art01c-ship6/Dewabhumi.exe
cp .local/windows_release_x86_64_console.exe .local/art01c-ship6/Dewabhumi.console.exe

# cattle observation (writes to an absolute path; res:// is read-only in an export)
.local/art01c-ship6/Dewabhumi.console.exe --resolution 1920x1080 --audio-driver Dummy -- \
  --observe-cattle "F:/Game-Development/Dewabhumi-Godot/docs/evidence/ART-01C/cattle-observation-release"

# isolation diagnostics
.local/art01c-ship6/Dewabhumi.console.exe --resolution 1920x1080 --audio-driver Dummy -- \
  --benchmark-p05-1 --population=250 --cattle=75 --pan-art01c --diag-no-cover
```
