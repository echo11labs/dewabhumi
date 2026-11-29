# Map boundary and downloaded broadleaf trees

The procedural map has a depth-based, world-space haze beyond its playable bounds. It blends the exterior apron and the Waterways extension into the background over 30 m. It runs in the 3D viewport before app HUD composition.

Eight broadleaf entries now use adapted local downloads from the shared F: asset library. The five mature variants and three saplings retain existing vegetation definition IDs, placements, yields and harvesting records. Mature source variants use the packs' LOD2 geometry at 1,394–3,356 triangles. Saplings use the packs' LOD0 geometry at 159–189 triangles. The working scene still uses Terrain3DInstancer. [Asset attribution](ATTRIBUTION.md)

Godot 4.6.3 Forward+ on RTX 3060. The native capture ran on seed 14791 with the same map and camera positions for both versions. The supported orthographic spans are 45, 95, 165 and 230 m. The native capture and headless regression each exited 0. The latter passed 9 checks including synchronized harvest and regrowth. A Terrain3D interpolation deprecation warning appeared. Release frame times and other map seeds were outside this verification run.

- [Far boundary before](edge-before.png) and [after](edge-3-after.png)
- Fade at [45 m](edge-0-after.png), [95 m](edge-1-after.png), and [165 m](edge-2-after.png)
- [Trees before](trees-before.png) and [after](trees-after.png)

From the repository root, run with the pinned executable:

```powershell
& .local/godot/Godot_v4.6.3-stable_win64_console.exe --path . --script res://tools/capture_landscape_comparison.gd
& .local/godot/Godot_v4.6.3-stable_win64_console.exe --headless --path . --script res://tests/p02_presentation_test.gd
```
