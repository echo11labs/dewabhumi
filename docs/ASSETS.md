# Asset production guide

Use Blender master assets in metres, Z up; export GLB and validate Godot Y-up conversion. Apply scale/rotation before export; origin at footprint ground centre. Preserve rig and animation names. Use shared materials, no unsupported shader nodes in GLB. Check normals, UVs, alpha, ground contact and silhouette at gameplay zoom. Never judge assets only in close-up renders.

## Initial catalog (proposed dimensions, not historical measurements)
| ID | Description | Footprint m | Stages |
|---|---|---|---|
| jhupro | simple thatched mud/timber dwelling | 3×3 | 4 |
| kuti | small permanent dwelling | 4×4 | 4 |
| chhapro | open-sided shelter | 3×4 | 4 |
| goth | cattle shelter | 4×5 | 4 |
| granary | raised dry storage | 3×3 | 4 |
| stockpile | outdoor material storage | 4×4 | 2 |
| workshop | basic craft shelter | 4×4 | 4 |
| field | polygon crop plot | variable | 4 |
| pen | livestock enclosure | variable | 2 |
| wood_yard | timber collection | 4×4 | 2 |
| crossing | simple wooden bridge | variable | 2 |
| water_point | access to water | 2×2 | 2 |

Use Sal-inspired timber, woven walls, thatch and mud as artistic candidates; verify historical appropriateness. Avoid modern hardware, European churches, decorative flags, elaborate temples and watermills unless separately justified. Construction stages must share anchor and footprint. Props: baskets, pottery, firewood, hay, fences, gates, stones. Tree library: 5 sal-inspired, 3 peepal-inspired, 3 sisau-inspired, 3 bamboo, 5 small broadleaf, 6 shrubs, 3 stumps, 3 logs; species are provisional. Begin with five total variants in lab. Ground textures: grass, dry grass, dirt, soil, forest floor, gravel, wet bank, crop rows. Use seamless 256–512 px starting textures, test at actual zoom; no excessive noise or repeating patterns.

## Blender workflow
1. Open master file, set metric units, check dimensions and origin. Build silhouette with simple geometry, add visible roof/wall detail, UV unwrap and assign palette materials. Save master separately.
2. Create orthographic camera at yaw 45°, elevation 35.264° looking at ground anchor. Set consistent pixels per metre (start 16 px/m; test 8/16/32). Use transparent background, fixed directional light and neutral fill. Set color management consistently; avoid depth of field and bloom.
3. Render four building rotations (0/90/180/270) and eight character directions (45° increments). Keep framing consistent across construction and animation frames. Render at higher resolution only if downsampling produces desired fine pixels; compare nearest and controlled filtering. Separate shadow pass if used; avoid double shadows in Godot.
4. Use Blender Python automation to iterate named collections/actions, set camera/object orientation, render PNG RGBA, calculate ground anchor from camera projection, write metadata. Do not crop without adjusting anchor. Pack atlases with padding; disable unwanted texture filtering and mip bleeding. Export GLB alternative with applied transforms and animations.
5. Metadata per asset: id, source path, license, footprint, dimensions, pixels_per_metre, direction, stage, frame rect, pivot px, fps, shadow mode, mesh path. Validate files exist and all expected orientations/stages present.
6. Characters: idle, walk, carry, gather, farm, build, eat, sleep; animals idle/walk/graze/drink/rest. Inspect existing Mixamo rigs and root motion; bake in-place walks or remove horizontal root motion without breaking foot contact. Start with idle/walk/carry only. Directional animation 6–12 fps starting target, movement interpolation independent. Test feet anchor and no sliding.

## Quality budgets (starting targets, tune by profiler)
Small buildings 500–3000 triangles, trees 300–1500, workers 1000–3000 for mesh route; shared materials ideally 1–2 per asset. Sprite route: start building frames 64–256 px depending on footprint; characters 32–64 px; atlas sizes 1024–2048. These are not hard guarantees. Test alpha overdraw, texture memory, draw calls and visual clarity. Reject assets that look too detailed, too bright, too large or visually unrelated to the primary reference.

## P01.2 asset variants

The art direction scene reuses the P01.1 models and uses separate Blender exports for three building weathering families and mature green and golden crop clusters. The weathering families share the same geometry within each building type, so their showcase isolates material changes. Preserve the earlier asset source and generated outputs for comparison.
