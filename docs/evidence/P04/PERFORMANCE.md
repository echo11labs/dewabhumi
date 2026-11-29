# P04 active simulation benchmarks

Godot 4.6.3 Windows release, Forward+ on Vulkan 1.4.357, Intel i9-10900K and NVIDIA RTX 3060. Native 1920 × 1080 internal resolution with VSync disabled and the same seed 14791 for each population. Each process placed 5 to 25 valid construction sites, advanced 115 real simulation ticks to start work, and measured 1× followed by 4×. Each window warmed for 0.85 seconds and sampled approximately 8.50 seconds. The camera was stationary at the starter valley. Workers were actively gathering, hauling, delivering, constructing and satisfying needs. This is a short active-load comparison with a separate long conservation test, rather than a sustained population survival test.

| People | Speed | Average FPS | p95 ms | p99 ms | CPU simulation ms/tick | Mean world GPU ms | GPU memory MiB |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 12 | 1x | 270.28 | 4.005 | 4.475 | 0.311 | 3.214 | 262.0 |
| 12 | 4x | 268.43 | 3.971 | 4.297 | 0.349 | 3.220 | 262.1 |
| 50 | 1x | 266.32 | 4.006 | 4.450 | 1.015 | 3.263 | 264.5 |
| 50 | 4x | 264.67 | 4.025 | 4.547 | 1.029 | 3.260 | 264.7 |
| 100 | 1x | 256.78 | 4.379 | 5.052 | 1.977 | 3.381 | 267.9 |
| 100 | 4x | 255.59 | 4.188 | 5.012 | 1.365 | 3.369 | 268.4 |
| 250 | 1x | 242.58 | 4.815 | 8.340 | 4.684 | 3.489 | 278.8 |
| 250 | 4x | 235.12 | 5.803 | 8.386 | 2.532 | 3.531 | 279.1 |
| 500 | 1x | 176.86 | 6.970 | 13.057 | 6.776 | 3.666 | 299.5 |
| 500 | 4x | 175.49 | 8.863 | 11.734 | 3.363 | 3.613 | 299.8 |

CPU simulation time is measured around a full tick, including synchronous foundation and resource notifications. GPU time is the engine timer for the world viewport. GPU memory is the engine end-of-window estimate. Frame percentiles measure whole frame intervals. The raw max-tick counter includes earlier activity in the same process.

| People | Speed | Route queries | Total route ms | Peak jobs | Completed jobs | Jobs per simulated hour | Retries | Jobs older than 90 sim seconds |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 12 | 1x | 6 | 0.243 | 12 | 14 | 97.67 | 0 | 0 |
| 12 | 4x | 49 | 3.675 | 12 | 42 | 74.12 | 11 | 0 |
| 50 | 1x | 28 | 1.558 | 49 | 29 | 202.33 | 0 | 0 |
| 50 | 4x | 269 | 17.640 | 49 | 130 | 229.41 | 14 | 0 |
| 100 | 1x | 46 | 5.062 | 96 | 62 | 432.56 | 4 | 0 |
| 100 | 4x | 442 | 32.133 | 96 | 154 | 271.76 | 26 | 0 |
| 250 | 1x | 67 | 4.528 | 212 | 109 | 760.47 | 8 | 0 |
| 250 | 4x | 385 | 49.305 | 233 | 264 | 465.88 | 99 | 0 |
| 500 | 1x | 174 | 15.834 | 368 | 111 | 774.42 | 7 | 0 |
| 500 | 4x | 179 | 28.370 | 418 | 555 | 979.41 | 79 | 0 |

A route query count excludes cache hits. Retries were unreachable-target recoveries in these fixtures. They release their claims and the worker can seek replacement work. The old-job count applies the 90 simulated-second threshold at the end of each short sample. Each case also ran the stock reconciliation, which passed in all ten windows.

| People | One-second samples | Peak working set MiB | Peak private memory MiB | Logs |
| ---: | ---: | ---: | ---: | --- |
| 12 | 26 | 630 | 1262 | [Release log](benchmark-12.log) · [Memory samples](memory-12.csv) |
| 50 | 26 | 626.6 | 1263.6 | [Release log](benchmark-50.log) · [Memory samples](memory-50.csv) |
| 100 | 26 | 627.9 | 1264.9 | [Release log](benchmark-100.log) · [Memory samples](memory-100.csv) |
| 250 | 27 | 629.8 | 1268.3 | [Release log](benchmark-250.log) · [Memory samples](memory-250.csv) |
| 500 | 27 | 589.9 | 1236.7 | [Release log](benchmark-500.log) · [Memory samples](memory-500.csv) |

At 100 people, both speeds met the 16.67 ms frame budget at p95 and p99. P03 reported 4.332 ms p95 at native 1080p with 250 buildings and a camera sweep, which provides context for the flat rendered cost. The population fixtures use fewer buildings and exercise real CPU simulation. Occasional tick spikes and high-population tail latency remain relevant even when the average FPS is high.

[P03 benchmark baseline](../P03/PERFORMANCE.md)
