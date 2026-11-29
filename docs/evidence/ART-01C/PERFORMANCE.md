# ART-01C performance

Packaged Windows release (`.local/art01c-ship2/Dewabhumi.exe`), Godot 4.6.3 Vulkan Forward+,
RTX 3060 12 GB, i9-10900K, native 1920 x 1080, VSync off, 10 s sample after a 1.5 s warm-up.
Command shape:

```
Dewabhumi.console.exe --resolution 1920x1080 --audio-driver Dummy -- \
  --benchmark-p05-1 --population=<n> --cattle=<m> [--pan-art01c]
```

`--pan-art01c` orbits the camera ±21 m / ±13 m during the sample. Each run reports two samples
(1x and 4x). Raw logs are the `art01c-bm-*.log` files beside this document.

| People / cattle | Camera | Speed | FPS | p50 ms | p95 ms | p99 ms | max ms | sim ms/tick | max tick ms | GPU ms |
|---|---|---|---|---|---|---|---|---|---|---|
| 12 / 4 | stationary | 1x | 151.44 | 6.279 | 7.280 | 7.564 | 142.3 | 3.48 | 138.7 | 6.02 |
| 12 / 4 | stationary | 4x | 145.71 | 6.320 | 7.396 | 8.091 | 154.2 | 3.00 | 149.4 | 6.05 |
| 12 / 4 | pan | 1x | 150.30 | 6.296 | 7.403 | 7.691 | 152.5 | 3.70 | 148.3 | 6.06 |
| 12 / 4 | pan | 4x | 146.08 | 6.366 | 7.310 | 7.740 | 137.3 | 2.65 | 133.2 | 6.07 |
| 50 / 15 | stationary | 1x | 148.15 | 6.384 | 7.441 | 8.411 | 149.8 | 4.63 | 145.1 | 6.13 |
| 50 / 15 | stationary | 4x | 115.09 | 6.368 | 7.522 | 135.8 | 175.4 | 13.43 | 167.4 | 6.07 |
| 50 / 15 | pan | 1x | 148.74 | 6.397 | 7.405 | 8.013 | 163.0 | 4.89 | 156.8 | 6.09 |
| 50 / 15 | pan | 4x | 111.50 | 6.418 | 7.642 | 144.9 | 184.8 | 14.80 | 178.4 | 6.09 |
| 100 / 30 | stationary | 1x | 143.76 | 6.576 | 7.763 | 9.739 | 169.7 | 6.09 | 163.7 | 6.23 |
| 100 / 30 | stationary | 4x | 93.79 | 6.614 | 11.935 | 143.0 | 367.5 | 20.43 | 361.5 | 6.14 |
| 100 / 30 | pan | 1x | 144.44 | 6.557 | 7.767 | 9.956 | 160.3 | 5.81 | 154.6 | 6.20 |
| 100 / 30 | pan | 4x | 91.65 | 6.811 | 12.590 | 146.9 | 325.5 | 20.60 | 318.5 | 6.10 |
| 250 / 75 | stationary | 1x | 118.60 | 7.892 | 10.754 | 15.08 | 158.3 | 7.78 | 148.9 | 6.37 |
| 250 / 75 | stationary | 4x | 64.04 | 8.251 | 27.098 | 163.8 | 310.6 | 25.32 | 299.1 | 6.25 |
| 250 / 75 | pan | 1x | 123.93 | 7.497 | 11.081 | 15.35 | 143.9 | 7.37 | 134.7 | 6.28 |
| 250 / 75 | pan | 4x | 65.62 | 7.834 | 27.709 | 159.0 | 290.1 | 24.12 | 280.6 | 6.16 |

Resource conservation reported `conserved=true` in all sixteen samples; `abandoned=0` in all.

## Assessment

- The established 100-villager / 30-cattle case stays inside the 16.67 ms p95 target at both
  speeds and both camera workloads. The worst measured p95 there is 12.59 ms (4x pan).
- The exploratory 250 / 75 case meets the target at 1x (10.75 / 11.08 ms) but misses it at 4x
  (27.10 / 27.71 ms). That configuration is the stated stretch goal, not the acceptance target.
- GPU time rose from about 3.9 ms (pre-takeover) to about 6.0-6.4 ms. The added cost is the
  denser ground cover (~32k MultiMesh instances), the authored woodland detail scatter, and
  rendering authored full-detail canopies (Terrain3D still reduces them by distance through
  `lod0_range` 46 m and `lod1_range` 104 m).
- Every configuration shows occasional 130-370 ms outliers in `max_frame` and `p99`, and
  `max_tick` in the same range, including at 12 / 4. These are simulation-tick and
  first-use hitches rather than a steady-state frame cost; the p95 figures above exclude them.
- `cpu_mib` reports 0.0 because `OS.get_static_memory_usage()` is not populated in this build;
  that metric is unavailable rather than zero.

## Reproduction

```
.local/godot/Godot_v4.6.3-stable_win64_console.exe --headless --path . \
  --export-release "Windows Lab" .local/art01c-ship2/Dewabhumi.exe
cp .local/windows_release_x86_64_console.exe .local/art01c-ship2/Dewabhumi.console.exe
bash .local/art01c-bench.sh
```

Keep the window unobscured and avoid other GPU work during sampling. Run each configuration
separately; a single invocation of the full matrix exceeds a five-minute wait window.
