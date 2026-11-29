# Known Issues & Limitations (P05.1)

1. **Art & Animation**: Crops, cattle, and villagers reuse P01.1/P01.2 temporary GLBs without skeletal animations; production models and animations remain on the parallel ART track.
2. **Release Static Memory Metric**: `OS.get_static_memory_usage()` returns `0.0` in non-debug Windows release exports (Godot engine limitation); GPU VRAM is measured (`261.1–279.0 MiB`).
3. **250-Villager 4× Stress Ceiling**: At `250` villagers / `75` cattle at `4×` speed, p99 reaches `18.282 ms` (above `16.67 ms`), while the `100`-villager target meets `16.67 ms` at p95 (`7.078 ms`), p99 (`9.977 ms`), and max frame (`14.139 ms`).
4. **Calendar Simplification**: Uses 4 configurable seasons instead of Nepal's traditional 6 *Ritu* seasons.
5. **No Lethal Starvation**: Villagers experience hunger/thirst penalties without irreversible mortality while P06 progression is pending.
6. **Fertility Overlay Capture**: In `13-fertility-overlay.png`, `overlay_select.select(3)` selected `Biomes` instead of `Fertility` (`4`); `WorldOverlays` Fertility logic is verified in code and `world_overlays.gd`.
