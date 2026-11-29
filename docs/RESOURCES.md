# Resource registry and verification

Links are carried forward from the research discussion; they are candidates, not a freshly verified dependency lockfile. Codex must check availability, exact tags, licenses and compatibility before copying code or assets. Record URL, revision, license file, author, download date, supported engine version, modifications and test evidence. Do not install all references.

| Resource | URL | Role |
|---|---|---|
| Godot | https://godotengine.org/download/ | required engine |
| Godot docs | https://docs.godotengine.org/en/stable/ | API authority; match pinned version |
| Terrain3D | https://github.com/TokisanGames/Terrain3D | confirmed terrain |
| Terrain3D docs | https://terrain3d.readthedocs.io/ | terrain setup/instancing |
| Waterways | https://github.com/Arnklit/Waterways | confirmed river candidate; check Godot 4 branch |
| Emil J | https://github.com/emilje/godot-water-shader | confirmed pond candidate |
| Robert-K | https://github.com/Robert-K/godot-3d-pixel-art | pixel camera reference |
| Pixelizer3D | https://github.com/notnilcn/godot-pixelizer-3d | experimental only |
| Pixel art demo | https://github.com/leopeltola/Godot-3d-pixelart-demo | selective shader reference |
| Kenney city builder | https://github.com/KenneyNL/Starter-Kit-City-Builder | construction reference |
| ProtonScatter | https://github.com/HungryProton/scatter | optional editor scattering |
| Isometric terrain | https://github.com/csbrandt/isometric-terrain | generation reference |
| Emberglass | https://github.com/YayaBud/emberglass | automation reference; verify repository |
| Blender | https://www.blender.org/download/ | required asset tool |
| Sapling | https://extensions.blender.org/add-ons/sapling-tree-gen/ | optional tree modeling |
| Material Maker | https://www.materialmaker.org/ | texture generation |
| Poly Haven | https://polyhaven.com/ | source assets; verify license |
| ambientCG | https://ambientcg.com/ | source textures; verify license |
| Pixelorama | https://orama-interactive.itch.io/pixelorama | sprite editing |
| LibreSprite | https://libresprite.github.io/ | optional sprite editing |
| Sky3D | https://github.com/TokisanGames/Sky3D | optional later weather |
| Land & Liege | https://landandliege.com/ | primary visual reference only |
| Empires | https://www.pielabs.dev/products/empires.html | hybrid research |
| Castlefolk | https://peikko-labs.itch.io/castlefolk | Godot strategy research |
| Waterfalls Dream | https://80.lv/articles/this-game-allows-you-to-create-your-own-stylized-waterfalls-with-realistic-behavior | future research, no confirmed source |

Fallbacks: native SubViewport/Camera3D for pixel rendering; simple PlaneMesh/ArrayMesh and scrolling water shader for water; seeded custom scatter and MultiMesh for vegetation; custom grid placement for construction. No dependency should block a runnable visual lab except engine and terrain. Reference games and sample assets are not automatically licensed for reuse.
