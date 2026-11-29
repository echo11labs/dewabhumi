# P03 construction evidence

Seed 14791, Godot 4.6.3, Windows, Forward+, RTX 3060. Screenshots come from Godot viewports. The harness uses the same tools and transaction methods available in the demo.

| Workflow | Evidence |
| --- | --- |
| P02.1 material and river changes | [Overview](corrective-overview.png), [gameplay](corrective-gameplay.png), boundary zoom [0](corrective-boundary-0.png), [1](corrective-boundary-1.png), [2](corrective-boundary-2.png), [3](corrective-boundary-3.png) |
| Placement and feedback | [Placement](placement.png), [video](placement-recording.mp4), [occupied](invalid-overlap.png), [water](invalid-water.png) |
| Construction stages | [Planned](stage-0.png), [foundation](stage-1.png), [frame](stage-2.png), [walls and roof](stage-3.png), [completed](stage-4.png) |
| Paths, boundaries and plots | [Road and fence](road-and-fence.png), [field](field.png), [enclosure](enclosure.png) |
| Bridge crossing | [Bridge](bridge.png), [15-cell navigation route](bridge-traversal.png) |
| Demolition | [Confirmation](demolition-confirm.png), [result](demolition.png) |
| Asset swaps | [Building before](building-original.png), [after](building-replacement.png), [alternate fence](fence-replacement.png), [vegetation before](vegetation-original.png), [after](vegetation-replacement.png) |
| Persistence and regression | [Construction checks](construction-tests.txt), [fixed seeds](world-regression.txt), [native tests](native-regression.txt), [capture log](capture.txt), [scene smoke tests](scene-smoke.txt) |

[Architecture and limitations](ARCHITECTURE.md) · [Asset replacement](ASSET-REPLACEMENT.md) · [Performance](PERFORMANCE.md)

Replay from the project root with the pinned Godot console executable.

```powershell
$g = (Resolve-Path .local/godot/Godot_v4.6.3-stable_win64_console.exe).Path
& $g --headless --path . --script res://tests/p03_construction_test.gd
& $g --headless --path . --script res://tests/p02_world_test.gd
& $g --headless --path . --script res://tests/p02_presentation_test.gd
& $g --path . res://scenes/construction/construction_demo.tscn --resolution 1920x1080 --audio-driver Dummy -- --capture-p03
```
