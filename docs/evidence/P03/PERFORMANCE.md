# P03 Windows release performance

Godot 4.6.3 Forward+ on Vulkan 1.4.357, RTX 3060, native 1920 × 1080 internal resolution, default seed 14791, VSync disabled. Each case warmed up for 2.5 seconds and sampled 12 seconds. The empty case was stationary. Building and infrastructure cases panned and changed zoom while updating a Jhupro placement preview every 15 frames. Counts are committed world records and normal camera culling applies.

| Case | Average FPS | p95 ms | p99 ms | GPU MiB | Draw calls |
| --- | ---: | ---: | ---: | ---: | ---: |
| Empty generated world | 268.8 | 3.839 | 4.199 | 257.0 | 1,326 |
| 50 completed buildings | 280.3 | 3.927 | 4.033 | 258.4 | 1,353 |
| 100 completed buildings | 270.8 | 4.080 | 4.132 | 259.6 | 1,410 |
| 250 completed buildings | 261.0 | 4.328 | 4.384 | 263.0 | 1,513 |
| 250 plus road, fence, field, pasture and bridge | 259.3 | 4.332 | 4.387 | 265.1 | 1,523 |

World generation took 1.193 s. Terrain and presentation publishing took 3.685 s. Scene startup was 4.893 s to ready. The seed yielded 2,825 resource records and 3,882 plants. The Windows process was sampled once per second and reached 622.3 MiB working set and 1,240.4 MiB private memory across 80 samples. GPU memory and draw counts are end-of-case Godot counters.

All 100 construction and demolition cycles succeeded in 416.477 ms wall time. Placement validation took 0.185 ms p95. The occupancy/index update took 0.021 ms p95. A separate 15-cell bridge navigation query took 1.450 ms. Saving took 69.303 ms and loading took 259.233 ms. The reloaded edit dictionary matched exactly.

The heaviest sampled case stayed 12.34 ms below the 16.67 ms budget at p95. P02 reported 4.70 ms p95 using a longer, different pan-and-zoom sweep and P01.2 reported 4.52 ms. The P03 values describe this shorter construction stress fixture. They do not estimate active villagers, jobs, farming or other full-game simulation.

[Raw release log](benchmark.log) · [Process memory](process-memory.csv) · [P02 comparison](../P02/PERFORMANCE.md)
