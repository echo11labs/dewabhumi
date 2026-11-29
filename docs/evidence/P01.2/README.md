# P01.2 art direction and settlement composition

November 28, 2026 · Windows · Godot 4.6.3 · Forward+ · RTX 3060 · seed 14791.

P01.1 received an owner graphical assessment of 69/100. The artistic acceptance target is 85/100. This pass has no self-assigned graphical score.

## Reference reading

The supplied Land & Liege image puts most trees below or around the nearby rooflines. Canopies read as compact silhouettes. Broad cultivated parcels and their enclosing walls occupy a substantial part of the visible land. Buildings sit in usable plots with yards and outbuildings. The main paths connect groups of holdings, and fields and narrow lanes distinguish one property from the next. Woodland and scrub taper into clearings.

Grass has fine, low-contrast detail, with larger material changes tied to land use. Roof tones range from straw to dark weathered values. Cooler greens and moderate shadows retain separation between roofs, walls and ground at normal zoom. P01.2 applies these principles to its fictionalized Nepal-inspired structures. The crops, animals and structures are fictionalized visual fixtures. Their historical appearances are unverified.

## Implementation

- `scenes/art_direction/art_direction.tscn` contains 24 structures, ten individual yards, six fenced household gardens, six large fields, and two cattle pastures. Field polygons cover 1,125.5 m² in plan and the pastures cover 482.25 m². A principal route connects holdings, workshop and granary space, smaller paths, and one crossing.
- Prepared, young green, mature green, golden mature, and harvested fields are represented at once. Two separate grass pastures have open interiors and livestock shelters. Mature crops use instanced clusters, with irregular boundaries, selected hedge edges, and gaps at entries.
- Near the village, young trees and compact shrubs mark edges. Mature trees occupy contiguous woodland clusters. Existing tree models and lower-detail forms are reused. The art scene scales mature trees to roughly three-quarters to nine-tenths of their authored size. Clearances keep crop beds, major approaches, and plots open.
- Six building shapes each have fresh, aged and dark thatch, timber and plaster versions, plus variation in foundation stone. Weathering comes from vertex colour and shares the baseline geometry. Roof thickness and framing come from the retained original building geometry.
- Surface tint and finer detail scale reduce the dry cast. Waterways retains the same shader. The stream uses a longer course, small shoreline deviations, gravel, reeds and gently varied shallow edges. The original bridge remains aligned with the principal route. Cool daylight is the default because the warm preset reads yellower and the neutral preset retains more brown in large grass patches.
- The scene uses the existing snap-to-pixel orthographic camera. At 960 × 540, distant rows and rails still alias more than in 720p or 1080p. Nearest-neighbour presentation preserves discrete pixels and the mipmapped ground tones stay consistent between resolutions. The 120 m view reveals the authored stream limits and a larger simplified backdrop.

## Capture index

| Evidence | Godot capture or comparison |
| --- | --- |
| Reference and prior lab | [Land & Liege comparison](reference-comparison.png) · [P01.1 versus P01.2](before-after.png) |
| Whole settlement | [960 × 540](settlement-540p.png) · [1280 × 720](settlement-720p.png) · [1920 × 1080](settlement-1080p.png) |
| Matched camera | [30 m](zoom-30m.png) · [60 m](zoom-60m.png) · [120 m](zoom-120m.png) · [Pan and zoom](pan-and-zoom.mp4) |
| Lighting controls | [A — P01.1 warmth](lighting-A.png) · [B — neutral](lighting-B.png) · [C — cool](lighting-C.png) |
| Ground and properties | [Baseline ground](ground-baseline.png) · [Refined ground](ground-refined.png) · [Material showcase](terrain-materials.png) · [Fences off](boundaries-open.png) · [Fences on](boundaries-defined.png) |
| Asset controls | [Roof families](building-materials.png) · [Tree scale](tree-scale.png) |
| Agricultural controls | [Sparse](crops-sparse.png) · [Mature density](crops-dense.png) · [Field overview](agriculture.png) · [Pasture and crossing](pasture-and-crossing.png) |

Lighting comparisons keep the geometry and framing fixed. Water continues to animate across capture frames. Ground and fence comparisons hold the camera and lighting fixed while adjusting only the named treatment. The crop preview uses a deterministic subset of the same placements. Building samples use the same Kuti geometry, and the first two tree samples use the same mature mesh at different scales. Captures were rendered directly in Godot. The comparison sheets reproduce these captures with labels and a crop of the supplied reference.

## Review notes

The main route, fence outlines, crop blocks and pasture read more clearly at 60 m than in P01.1. The recovery still has more repeated household pairings and a simpler mix of boundary treatments than the reference. Roof and foliage detail remain coarse at close range, and pasture reads better in the close view than at 120 m. These are artistic observations for owner review. Technical acceptance does not grant approval to begin P02.

[Updated dependency audit](DEPENDENCIES.md) · [Project commands](../../../README.md)

## Technical validation

Godot 4.6.3 Windows release, Vulkan 1.4.357, RTX 3060 12 GiB, NVIDIA driver 621.14, Intel i9-10900K. Internal resolution 1920 × 1080. Uncapped cases each warmed for 30 seconds and sampled for 120 seconds. Draw calls and video memory are end-of-run engine samples. The release static memory counter returned zero, so process RAM use is unavailable.

| Case | FPS | Median ms | p95 ms | p99 ms | Draws | Video memory MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Static | 226 | 4.42 | 4.60 | 4.76 | 1,157 | 221.9 |
| Pan and zoom | 242 | 4.28 | 4.52 | 4.68 | 1,164 | 221.9 |
| Static, VSync | 60 | 16.67 | 17.22 | 17.63 | 1,157 | 221.9 |

Pan-and-zoom p95 rose by 0.59 ms from P01.1 and remains within 16.67 ms. The benchmark covers the visual scene with stationary actors. Economic simulation and active gameplay await later development.

The 108-frame Godot pan-and-zoom sequence had a maximum measured camera-plane snap error of 0.000366 px. It is encoded at 24 fps with discrete zoom changes. The 120 m camera uses more stand-off to keep its lower rays above the ground. The foliage asset range is set to 230 m to keep the authored woodland visible at that zoom. Terrain3D v1.0.2 applies its per-asset visibility ranges to the instanced cells. [Pinned Terrain3D instancer source](https://github.com/TokisanGames/Terrain3D/blob/v1.0.2-stable/src/terrain_3d_instancer.cpp)

Headless import, P01.2 startup, graphical capture, Windows release export and packaged startup exited successfully. Terrain3D emitted its existing compatibility deprecation warning. The packaged art scene starts from the project entry setting because the official Windows release template declines positional scene overrides.

[Uncapped benchmark log](benchmark.log) · [VSync log](vsync.log) · [Capture log](capture.log)
