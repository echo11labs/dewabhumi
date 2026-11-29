# ART-01A & ART-01B — Production Asset Pipeline & Environmental Audio

## Summary

- **Blender-to-Godot Pipeline Repair**: `tools/art01_pipeline.py` imports Poly Haven `.gltf` + `.bin` + `textures/` bundles, validates UVs and image datablocks, applies muted earthy tinting on `Principled BSDF`, merges loose vertices, decimates to triangle budgets, grounds `min_z = 0`, packs all images (`pack_all()`), and exports self-contained `.glb` files. `tools/validate_art01_glb.py` independently validates each `.glb` in a fresh factory-startup Blender without source access.
- **Natural Environment Assets**: Integrated 4 MultiMesh-batched production GLBs (`river_stone.glb`, `medium_rock.glb`, `woodland_boulder.glb`, `timber_debris.glb`) into `WorldPopulationPresentation._install_nature_props()` and extracted 3 CC0 ambientCG 1K-PNG ground material packs (`Ground109`, `Ground106`, `Ground054`) into `assets/production/materials/`.
- **Production Audio (`AudioManager`)**: Added `scenes/app/audio_manager.gd` with 19 CC0-original `.ogg` streams across `Environment` (5 seamless loops: river, wind, birds, rain, insects), `Effects` (9 pooled 3D activity/livestock SFX), and `UI` (5 restrained UI feedback sounds), with bounded `12`-voice 3D + `4`-voice UI pools, distance attenuation, pitch variation, real-time cooldowns (no 4× event spam), and pause silence.

## Evidence

- [asset-showcase.png](asset-showcase.png) (before/after comparison: defective `boulder_01_norm.glb` vs textured `river_stone`, `medium_rock`, `woodland_boulder`, `timber_debris`)
- [gameplay-wide.png](gameplay-wide.png)
- [IMPORT-VALIDATION.md](IMPORT-VALIDATION.md) · [LICENSE-MANIFEST.md](LICENSE-MANIFEST.md) · [AUDIO-EVENT-MAPPING.md](AUDIO-EVENT-MAPPING.md) · [PERFORMANCE.md](PERFORMANCE.md) · [KNOWN-ISSUES.md](KNOWN-ISSUES.md)
