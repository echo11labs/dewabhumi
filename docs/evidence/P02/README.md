# P02 — Procedural world generation

P01.2 is accepted as the development baseline. P02 generates a fictionalized Nepal-inspired valley. The P01, P01.1 and P01.2 reference scenes remain available. P03 is waiting for the owner's review.

## Evidence

| Item | Evidence |
| --- | --- |
| Three generated valleys | [14791](seed-14791.png) · [42](seed-42.png) · [20261128](seed-20261128.png) |
| Starting location | [Foundation and river access](starting-location.png) · [Candidate scoring overlay](overlay-starting-sites.png) |
| Terrain and ecology | [Elevation](overlay-elevation.png) · [Biomes](overlay-biomes.png) · [Fertility](overlay-fertility.png) · [Moisture](overlay-moisture.png) · [Farm suitability](overlay-farm-suitability.png) |
| Construction and resources | [Buildability](overlay-buildability.png) · [Resource locations](overlay-resources.png) · [Traversal and crossing candidates](overlay-traversal.png) |
| Replacement and persistence | [Original Jhupro](jhupro-before.png) · [Replacement Jhupro](jhupro-after.png) · [Save and reload results](fixed-seed-tests.log) |
| Camera | [Godot pan and zoom sequence](camera-pan.mp4) · [Capture log](capture.log) |
| Implementation | [Architecture](ARCHITECTURE.md) · [Generation settings](CONFIGURATION.md) · [Dependencies](DEPENDENCIES.md) · [Model replacement workflow](ASSET-REPLACEMENT.md) |
| Validation | [Fixed seed tests](TESTS.md) · [Windows release performance](PERFORMANCE.md) |

The game preview shows a 512 m square board. Rendered river branches extend into decorative padding that sits outside the logical world. At the widest view, a few thin Terrain3D seams can still appear near the decorative boundary. Some distant shoreline pixels alias. Rivers are connected in the generated data and verified through a raster flood-fill. A small starter Jhupro is a visual demonstration and a saved logical building record.

World edits are compact overlays on the saved base. Soil and resource placement are generated once and remain fixed until edited or regenerated. The phase provides bounded path queries, footprint suitability, and crossing candidates. Bridge placement, economic simulation, advancing regrowth time, and construction stages belong to later phases. Movement, economy, production art and larger worlds remain outside this benchmark.
