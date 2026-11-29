# ART-01AB Windows Release Performance (RTX 3060 / i9-10900K, 1080p)

Executed on `.local/art01ab-build/Dewabhumi.exe` with MultiMesh-batched `river_stone`, `medium_rock`, `woodland_boulder`, and `timber_debris` active alongside `AudioManager` and `GameplayHUD`.

| People | Cattle | Speed | Avg FPS | p50 ms | p95 ms | p99 ms | Max Frame ms | Sim ms/tick | Max Tick ms | GPU ms | GPU MiB | Conserved |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| 12 | 4 | 1× | 256.67 | 3.757 | 4.484 | 4.608 | 5.757 | 0.647 | 3.218 | 3.373 | 332.8 | true |
| 12 | 4 | 4× | 255.98 | 3.763 | 4.444 | 4.572 | 6.146 | 0.667 | 3.914 | 3.398 | 333.0 | true |
| 50 | 15 | 1× | 252.19 | 3.824 | 4.464 | 5.238 | 9.931 | 1.746 | 5.660 | 3.427 | 335.7 | true |
| 50 | 15 | 4× | 251.23 | 3.803 | 4.514 | 5.951 | 14.160 | 1.647 | 9.106 | 3.427 | 336.2 | true |
| 100 | 30 | 1× | 245.81 | 3.879 | 4.631 | 5.821 | 13.722 | 2.668 | 9.294 | 3.510 | 339.3 | true |
| 100 | 30 | 4× | 236.26 | 3.873 | 5.959 | 9.659 | 17.758 | 3.032 | 12.723 | 3.469 | 339.9 | true |
| 250 | 75 | 1× | 212.53 | 4.376 | 6.514 | 10.474 | 18.281 | 5.647 | 13.809 | 3.725 | 350.2 | true |
| 250 | 75 | 4× | 192.88 | 4.264 | 11.386 | 17.788 | 25.458 | 7.180 | 18.998 | 3.636 | 350.7 | true |

- All 12/50/100 scenarios remain well within the `16.67 ms` p95 target (`4.44–5.96 ms`).
- GPU VRAM increased by ~`64 MiB` (`275.8 -> 339.9 MiB` at `100/30`) from the embedded 1K PBR textures on the 4 nature GLBs.
- `250/75` at `4×` p99 (`17.788 ms`) remains deferred to P07 as previously noted.
