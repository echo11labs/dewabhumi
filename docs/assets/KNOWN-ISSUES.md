# ART-00 Known Issues & Recommendations

1. **Unpacked Textures in External `.blend` Files**: `boulder_01_1k.blend` omitted external image maps on GLB export; future Poly Haven imports should download the `.gltf` + `textures/` bundle or pack images before running `normalize_art00_candidate.py`.
2. **No Audio Files in Repo Yet**: `AudioRouter` buses are active, but `.ogg`/`.wav` clips still need to be downloaded from verified CC0 sources (Kenney / Freesound), cleaned in Audacity, and added to `assets/audio/`.
3. **Static Characters & Cattle**: `worker0`–`worker4` and `cattle.glb` remain unrigged static meshes; skeletal rigging and in-place animations belong to the ART-01 production pass.
4. **Construction Stage Meshes**: `foundation`, `frame`, and `walls` stages use procedural geometry rather than dedicated Blender exports.
