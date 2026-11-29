# P02 validation

Godot 4.6.3, Windows, November 28, 2026. The fixed-seed suite ran after the signed-seed and channel fixes.

```powershell
$godot = (Resolve-Path .local/godot/Godot_v4.6.3-stable_win64_console.exe).Path
& $godot --headless --path . --script res://tests/p02_world_test.gd --quit-after 300
```

**264 checks, zero failures, 11 fixed seeds.** Each fixed seed generates twice. The suite compares the full foundation hash for repeated runs and compares the height field itself between different seeds. It checks world and chunk boundaries, height continuity across logical chunks, resource and vegetation indexing, the linked downhill watershed, crossing cells, inland traversal, starting sites and resource availability. The validator checks data shape, flood-fill water connectivity, unique IDs and tree exclusion rules on every generation.

| Seed | Start cell | Resources | Vegetation |
| ---: | --- | ---: | ---: |
| 14791 | (203, 234) | 2825 | 3882 |
| 0 | (291, 205) | 2928 | 3996 |
| 1 | (153, 205) | 3026 | 4047 |
| 2 | (302, 89) | 2952 | 4051 |
| 17 | (224, 147) | 2993 | 4039 |
| 42 | (285, 263) | 3023 | 4068 |
| 12345 | (221, 292) | 2791 | 3906 |
| -901 | (278, 205) | 3121 | 4123 |
| 20261128 | (277, 234) | 3017 | 4109 |
| 2147483647 | (294, 292) | 2810 | 3789 |
| -1 | (229, 118) | 3035 | 4102 |

The suite also rejects invalid dimensions and nonfinite values, verifies cancellation discards in-progress data, and verifies the zero-forest setting. An initial test detected a signed-noise alias between seeds -1 and 2147483647, which now produce distinct height fields. Earlier channel tests found overlong bends and a missing crossing in one seed. The final watershed uses bounded steps and the least-span crossing fallback.

The persistence test places a Jhupro, switches to an alternate GLB, modifies ground and a timber deposit, saves twice to exercise creation of a backup, and reloads the exact foundation and edits. The footprint, logical definition, entity ID and rules survive the visual replacement. An unsupported schema fails explicitly. Test data uses separate files under Godot's user data directory.

The P01, P01.1 and P01.2 scenes were smoke-tested with the pinned editor executable. Headless import, packaged P02 startup, and 3D capture also ran. The camera sequence includes 84 actual Godot frames. Maximum measured plane snap deviation was 0.000244 pixels.

[Fixed-seed and save/load log](fixed-seed-tests.log) · [Godot capture log](capture.log)

The separate native-presentation test passed all nine checks. It verified the imported sample height and confirmed that harvesting removes exactly one Terrain3DInstancer transform, regrowth restores it, and the stable plant and resource link survives. Run it with `--headless --path . --script res://tests/p02_presentation_test.gd --quit-after 250`. [Native-presentation log](native-presentation-test.log)
