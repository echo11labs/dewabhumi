# P04 living settlement evidence

Open the project with Godot 4.6.3 and press F5. Select a storage yard and a Jhupro from their respective categories and place them on dry, clear ground. The default scenario gives workers the initial supplies to begin both buildings. Timber gathering is enabled. Follow a worker in the lower-right inspector or inspect a planned building. No manual construction advancement appears in normal play.

The capture drives normal placement entry points and advances the same fixed simulation ticks used in play. It records actual Godot viewports. It uses a shortened playback cadence for review.

| Evidence | Capture |
| --- | --- |
| New settlement, 12 people and actual stocks | [Starting scene](starting-settlement.png) |
| Live worker details | [Villager inspection](villager-inspection.png) |
| Harvested timber and cargo | [Gathering](gathering.png), [hauling](hauling.png), [gathering and hauling clip](gathering-and-hauling.mp4) |
| Building lifecycle | [Inspection](construction-inspection.png), [planned](construction-stage-0.png), [foundation](construction-stage-1.png), [frame](construction-stage-2.png), [walls](construction-stage-3.png), [complete](construction-stage-4.png), [lifecycle recording](construction-lifecycle.mp4) |
| Save and resume | [Restored session](save-and-resume.png), [capture log](capture.txt) |
| Simulation and conservation | [Long simulation tests](simulation-tests.txt), [P03 regressions](p03-regression.txt), [P02 fixed seeds](p02-world-regression.txt), [P02 native presentation](p02-native-regression.txt) |

[Configuration, economy, jobs and navigation](ARCHITECTURE.md) · [Windows benchmarks](PERFORMANCE.md)

To reproduce the module tests, capture and a release benchmark from the project root.

```powershell
$g = (Resolve-Path .local/godot/Godot_v4.6.3-stable_win64_console.exe).Path
& $g --headless --path . --editor --import --quit
& $g --headless --path . --script res://tests/p04_simulation_test.gd
& $g --path . --resolution 1920x1080 --audio-driver Dummy -- --capture-p04
& .local/p04-final-build/Dewabhumi.console.exe --resolution 1920x1080 --audio-driver Dummy -- --benchmark-p04 --population=100
```
