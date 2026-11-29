# Windows Release Performance (P06)

Executed on `.local/p06-final-build/Dewabhumi.exe` (Godot 4.6.3 Forward+, Vulkan 1.4.357, Intel i9-10900K, NVIDIA RTX 3060, native `1920×1080`, VSync disabled, `seed=14791`, full `GameplayHUD` + minimap + notifications + tutorial + progression active). Each window warmed for 1.50 s and sampled for 10.00 s.

| People | Cattle | Speed | Avg FPS | p50 ms | p95 ms | p99 ms | Max Frame ms | Sim ms/tick | Max Tick ms | Nav Req | Crops | GPU ms | GPU MiB | Conserved |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| 12 | 4 | 1× | 262.07 | 3.710 | 4.324 | 4.462 | 6.094 | 0.614 | 2.883 | 1 | 104 | 3.358 | 268.6 | true |
| 12 | 4 | 4× | 262.99 | 3.691 | 4.318 | 4.473 | 6.606 | 0.646 | 3.532 | 6 | 0 | 3.333 | 268.9 | true |
| 50 | 15 | 1× | 256.06 | 3.795 | 4.427 | 4.607 | 9.516 | 1.619 | 5.543 | 10 | 104 | 3.423 | 271.6 | true |
| 50 | 15 | 4× | 254.30 | 3.796 | 4.473 | 5.383 | 11.571 | 1.578 | 7.998 | 93 | 52 | 3.411 | 272.0 | true |
| 100 | 30 | 1× | 251.62 | 3.840 | 4.521 | 5.446 | 11.083 | 2.417 | 6.993 | 27 | 104 | 3.455 | 275.2 | true |
| 100 | 30 | 4× | 245.81 | 3.830 | 4.905 | 8.461 | 16.741 | 2.895 | 12.486 | 184 | 52 | 3.432 | 275.8 | true |
| 250 | 75 | 1× | 213.59 | 4.321 | 6.634 | 10.399 | 21.398 | 5.709 | 14.771 | 68 | 104 | 3.673 | 286.0 | true |
| 250 | 75 | 4× | 196.81 | 4.229 | 10.854 | 16.955 | 27.901 | 6.976 | 21.591 | 219 | 52 | 3.580 | 286.5 | true |

Target 100 villagers at 1080p: **251.62 FPS** (`4.521 ms` p95) at `1×` and **245.81 FPS** (`4.905 ms` p95) at `4×`, well within the `16.67 ms` 60 FPS frame budget.
