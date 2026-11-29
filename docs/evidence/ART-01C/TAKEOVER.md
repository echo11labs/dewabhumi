# Takeover audit

The working tree has no baseline commit or reviewable Git history. All existing files are present as untracked work. The pre-edit snapshot is `.local/ART-01C-takeover.tar`. Its directory was read back, and the SHA-256 was recorded as `C9B2E8BDD1B8D0E5D00007A8BEBC05A739B60CF1F56ACE20EC34E0F1779ECEFE`. No prior state was reset.

The audit inspected P05.1, P06 and ART-01AB entry points, the world and visual registries, GLB authoring and validation scripts, crop field states, embedded texture requirements, the audio bus graph, and named-slot tests. The 512 counted baseline checks reported no failures. The additional balancing and sustainability scripts were invoked as well. This verifies the current assertions and does not establish how they changed before takeover because the repository has no Git history. Existing tests were preserved.

A freshly exported Windows release ran the installed Godot 4.6.3 Vulkan Forward+ build on the RTX 3060 at 1920×1080. The replayed 100-villager and 30-cattle baseline recorded 4.343 ms p95 at 1× and 5.645 ms at 4×. The previous reported 4.631 and 5.959 ms figures were plausible within the observed run variance. Both samples conserved resources. Normal F5 also launched. Existing Godot and Terrain3D shutdown warnings reproduced before edits.

## Confirmed differences

- The ambientCG packages existed on disk. The live terrain binder loaded the recovery maps. ART-01C now packs and binds the three ambientCG palettes while retaining Terrain3D texture dimensions, format, and packed channels. Field surfaces bind the field palette directly.
- The crop renderer selected one mesh per stage regardless of species. The new cache key includes crop ID and visual stage.
- The white rock in the comparison scene is the explicitly defective ART-00 GLB. Gameplay loads the four production paths and the existing ART-01AB assertions inspect their embedded texture images.
- The 19 OGGs are synthesized assets. The 3D voice pool was attached in the application viewport while the gameplay camera lives in a separate SubViewport. ART-01C adds a listener in the voice pool's viewport and follows the game focus. The audio buses, settings, pool sizes and cooldowns are retained.
- The game-development studio CLI was unavailable on PATH. The installed Godot, Blender and FFmpeg were used directly.

The new-settlement handler also assigned the forest and water controls to names absent from `WorldConfig`. ART-01C routes those controls to the existing `forest_coverage` and `water_coverage` properties. The matched baseline capture applies that same handler correction in the isolated copy so both captures use identical map inputs.

The packaged import initially failed because Godot treated the editable Blend master as a runtime import and the headless editor had no Blender path configured. The master now lives under the ignored source directory. Imported GLB and audio loadability and non-empty audio duration are covered by ART-01C assertions. The field recordings use PCM imports after an earlier container encoding failed playback.
