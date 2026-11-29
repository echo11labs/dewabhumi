# Windows Release Performance Verification (P05.1)

Executed on `.local/p05-1-build/Dewabhumi.exe` (Godot 4.6.3 Forward+, Vulkan 1.4.357, Intel i9-10900K, NVIDIA RTX 3060, native `1920×1080`, VSync disabled, `seed=14791`). Each window placed 3 crop fields, 1 pasture, and 12 buildings, warmed up for 1.50 s, and sampled for **10.00 s** with `max_tick_usec` reset after warmup.

| People | Cattle | Speed | Avg FPS | p50 ms | p95 ms | p99 ms | Max Frame ms | Sim ms/tick | Max Tick ms | Nav Req | Retries | Abandoned | Crops | GPU ms | GPU MiB | Conserved |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| 12 | 4 | 1× | 218.02 | 3.739 | 7.092 | 7.261 | 7.742 | 0.608 | 2.488 | 6 | 0 | 0 | 156 | 3.876 | 261.1 | true |
| 12 | 4 | 4× | 220.46 | 3.729 | 6.936 | 7.036 | 7.145 | 0.692 | 3.615 | 24 | 0 | 0 | 0 | 3.870 | 261.4 | true |
| 50 | 15 | 1× | 213.64 | 3.784 | 7.079 | 8.437 | 9.131 | 1.529 | 4.861 | 22 | 0 | 0 | 156 | 3.972 | 264.0 | true |
| 50 | 15 | 4× | 212.72 | 3.832 | 7.129 | 7.386 | 12.443 | 1.648 | 7.698 | 106 | 0 | 0 | 0 | 3.934 | 264.5 | true |
| 100 | 30 | 1× | 205.72 | 3.998 | 7.105 | 7.389 | 10.543 | 2.298 | 5.789 | 22 | 7 | 0 | 156 | 4.090 | 267.7 | true |
| 100 | 30 | 4× | 203.16 | 3.905 | 7.078 | 9.977 | 14.139 | 3.266 | 9.332 | 148 | 9 | 0 | 104 | 3.973 | 268.2 | true |
| 250 | 75 | 1× | 183.74 | 4.805 | 7.106 | 10.536 | 17.120 | 4.797 | 9.964 | 50 | 33 | 0 | 156 | 4.394 | 278.2 | true |
| 250 | 75 | 4× | 166.83 | 4.799 | 12.809 | 18.282 | 23.814 | 7.349 | 18.303 | 189 | 32 | 0 | 52 | 4.219 | 279.0 | true |

- **60 FPS Budget (`16.67 ms`)**: Met at both `1×` and `4×` for `12/4`, `50/15`, and `100/30` at p95 (`7.08–7.13 ms`), p99 (`7.04–9.98 ms`), and max frame time (`7.15–14.14 ms`).
- **Spike Investigation**: At `250/75` `4×`, `max_tick` (`18.303 ms`) occurs when 4 simulation ticks run in a single frame alongside `189` A* route queries and `75` active animal updates.
- **Memory Note**: `OS.get_static_memory_usage()` reports `0.0` in non-debug Godot release exports; GPU memory remained `261.1–279.0 MiB`.
