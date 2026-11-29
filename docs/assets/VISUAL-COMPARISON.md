# ART-00 Visual Comparison Report

Evaluated in `scenes/lab/art00_comparison.tscn` (`--capture-art00`) on RTX 3060 under identical orthographic framing (`yaw 45°`, `pitch -35.264°`, muted `#637C46` ground, directional sun).

- [comparison-closeup.png](comparison-closeup.png) (16 m orthographic span)
- [comparison-wide.png](comparison-wide.png) (34 m orthographic span)

## Assessment

1. **Current Dewabhumi Assets**: `jhupro_aged`, `goth_dark`, `granary_dark`, `chhapro_aged`, `tree0`, `worker0`, `cattle`, and crops (`seedling`, `millet`, `gold_crop`, `stubble`) share a cohesive muted natural palette and crisp silhouette at gameplay zoom.
2. **Candidate `boulder_01_norm.glb` vs `bank_stone.glb`**: `boulder_01_1k.blend` normalized cleanly in scale and ground origin, **but** its external texture (`boulder_01_rough.png`) was unpacked in the source `.blend`, causing `boulder_01_norm.glb` to render untextured bright white. **Decision**: Do **not** integrate into production until textures are packed and toned to Dewabhumi's `#82837A` stone palette.
