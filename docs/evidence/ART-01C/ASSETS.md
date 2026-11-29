# ART-01C asset manifest

Licence status is recorded even where the owner has approved local use. **Local-only entries are not
cleared for redistribution.** The owner has stated that production will replace all third-party art with
their own assets, so anything marked local-only must be removed before any public build or repo push.

## Author project geometry

| Files or IDs | Source | Licence and treatment |
|---|---|---|
| `sal.glb`, `peepal.glb`, `khair.glb` + `_lod` variants | `tools/make_valley_trees.py`, authored in Blender 5.2.2 LTS | Original project geometry, one shared vertex-palette material. Editable master `assets/source/art01c/valley_trees.blend`. Stable tree IDs remain tree0, tree1, tree2. |
| `sapling.glb`, `dead_tree.glb`, `stump.glb`, `fallen_branch.glb`, `litter.glb`, `grass_tuft.glb`, `bank_reeds.glb` + `_lod` variants | Same script and master | Original project geometry. `grass_tuft` and `bank_reeds` are bound to the existing stable `tuft` and `reeds` vegetation IDs through `resources/world/vegetation_visuals.tres`; no gameplay definition changed. |
| Procedural grass, fern, reed and crop meshes | `scenes/world/valley_plant_mesh.gd` | Original project code geometry. One shared vertex-colour surface per mesh, `srgb_to_linear()` applied once at authoring. |
| Ground109, Ground106, Ground054 | ambientCG 1K packs already in the project | CC0. ART-01C binds Color and NormalGL sources and mutes the sediment/gravel tints. |
| Existing textured stones and bark | Poly Haven boulder_01 and bark_debris_01 via ART-01AB | CC0, see [prior manifest](../ART-01AB/LICENSE-MANIFEST.md). |

## Third-party art admitted for local builds

| Asset | Author | Source | Licence | Status |
|---|---|---|---|---|
| Styloo Animals — `Cow.glb` (4740 tris, rigged, idle/walk/run/jump) | Styloo | https://styloo.itch.io/animals; pack held at `/f/Mac/04_Code_and_Projects/Work_Projects/gopala-assets/animals/styloo-animals__CC0` | CC0 1.0 per the pack's own readme and the holding catalogue | CC0, redistribution allowed. Imported as `assets/production/animals/cow_styloo.glb` (SHA-256 `9108439239f94ab1a57df162e61067928ce207ccb84d96034175810014d83b43`), wrapped by `assets/production/animals/cattle_visual.tscn` (0.7 scale, 180° yaw derived from the rig: front limbs sit at -Z). |

## Surveyed on this machine, available for later passes

The F: drive holds a curated staging library at
`/f/Mac/04_Code_and_Projects/Work_Projects/gopala-assets`, with its own `CATALOG.md`. The takeover audit
read that catalogue and each pack's licence file rather than assuming terms.

| Pack | Contents | Licence | Decision |
|---|---|---|---|
| KayKit Forest Nature 1.0 | 105 meshes: trees, bushes, grass, rocks, plants | CC0 1.0, Kay Lousberg, `License.txt` in pack | Approved for use. **Not integrated in this pass**: the pack uses a shared texture atlas while the valley is vertex-coloured, and mixing the two without an art pass would work against cohesion. Recorded for ART-01D. |
| Highlands Fantasy Buildings | 17 FBX buildings and props | CC0 1.0, VisionsMind | Not used. European medieval; project rules forbid generic European assets in final screenshots, and the holding catalogue says the same. |
| Everything Library Animals 002 | animals, blend + fbx | CC-BY 4.0, volume to confirm | Not used. Attribution unverified. |
| Craftpix medieval houses / people | 131 + 28 FBX | Craftpix free licence: in-game use only, no source redistribution | Not used. Local-only by licence. |
| Unity forest scene parts | conifers, rocks, bushes, terrain textures | Unity Asset Store EULA | Not used. No source redistribution. |
| `vegetation-pack`, `tools-mekmeesk` | one FBX, one GLB + textures | Unknown | Not used. Provenance unresolved. |
| Other locations | `/f/Blender/assets`, `/f/3D Projects/*`, `/f/MakeHuman/MPFB` | Mixed, mostly unrecorded | Inventoried only. Nothing with a clear licence was needed beyond the cattle. |

## Audio

| Event | Source | Licence |
|---|---|---|
| `river` | Nox_Sound field recording, one-second seam crossfade | CC0 — SHA-256 `B25001F39886DEA57875C6AE76378489B3718940C2B0EF2F05982559CAE43198` |
| `cattle_call` | JarredGibb field recording, 16-bit PCM mono | CC0 — SHA-256 `204845D6C81D129FD986240DBBDB7878CD0E63980E3A9846D02C77CEDC64A48B` |
| Other 17 events | Prior project generator, synthesised | Project-authored |

## Species notes

The silhouettes are stylized observations, not botanical specimens. Sal and khair are documented in
Nepal's lowland forests and pipal as a hill fodder tree; the valley combines those cues in a fictional
setting. [FAO Nepal forest report](https://www.fao.org/4/ae154e/ae154e04.htm) ·
[FAO hills species table](https://www.fao.org/4/t0706e/t0706e07.htm) ·
[FAO lowland study](https://www.fao.org/4/AC772E/ac772e0f.htm)

The [Kavex directory](https://github.com/Kavex/GameDev-Resources) is a discovery index. Poly Haven and
ambientCG were reused because the project already held traced compatible assets. Kenney, Poly Pizza,
OpenGameArt and the F-drive packs supplied nothing else admitted in this pass.
