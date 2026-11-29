# P02 RTX 3060 Windows release benchmark

Godot 4.6.3 stable, Forward+ using Vulkan 1.4.357, RTX 3060 12 GiB with driver 621.14, Intel Core i9-10900K. Native internal render resolution 1920 × 1080. Seed 14791 with the documented default settings. The existing daylight and nearest-presentation settings are used. The uncapped cases each warmed up for 30 seconds and sampled for 120 seconds. VSync samples ten seconds of static rendering after its short warm-up.

| Case | Average FPS | Median ms | p95 ms | p99 ms | Draw calls | GPU memory MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Static, uncapped | 269 | 3.73 | 3.78 | 3.81 | 1,261 | 253.9 |
| Pan and zoom, uncapped | 268 | 3.72 | 4.70 | 4.74 | 1,270 | 253.9 |
| Static, VSync | 60 | 16.68 | 16.78 | 16.92 | 1,261 | 253.9 |

Generation took **1.180 s** including UI yields. Import and planting took **2.565 s**. Startup measured **3.756 s** from scene entry to the ready state. The world had 2,825 resource records and 3,882 vegetation records. Windows sampled the game process every three seconds. The uncapped run reached a sampled peak working set of **581.70 MiB** and peak private memory of **1,196.14 MiB**. GPU memory and draws are Godot end-of-sample counters.

P01.2 recorded 4.52 ms p95 and 4.68 ms p99. P02 increased pan-and-zoom p95 by **0.18 ms**, leaving **11.97 ms** of the 16.67 ms frame budget. The world sizes, scene populations and zoom spans differ. The result measures the generated valley and static demonstration assets. Active gameplay remains untested.

[Uncapped log](p02-benchmark.log) · [VSync log](p02-vsync.log) · [Process memory samples](p02-memory.csv) · [P01.2 baseline](../P01.2/benchmark.log)
