# P02 world generation architecture

## Data and generation

`WorldConfig` is a serializable Resource. `WorldGenerator` snapshots it, runs eight ordered phases and hands a `WorldData` to the presentation layer after validation. Tests run the same generator without constructing a renderer. The startup UI and generated-world captures both use the same pipeline.

| Module | Inputs and outputs |
| --- | --- |
| HydrologyGenerator | A seeded noise and bend stream create a downhill trunk, tributary, widths, raster water mask, distance and surface fields, water access and crossing candidates. The channels share one sampled confluence. |
| TerrainGenerator | Three terrain noise frequencies and the river fields produce a broad valley, foothills, carved channels and slopes. Slope is the magnitude of central finite differences with one-sided differences at the edge. |
| SoilGenerator | River distance, slope, a soil noise stream and the fertility setting produce byte layers for fertility, moisture, drainage, soil class and agricultural suitability. |
| BiomeGenerator | Moisture, slope, a temperature proxy derived from elevation, river distance and seeded woodland and habitat noise produce seven biome IDs. `resources/world/biomes.tres` stores their labels and visual mapping. |
| BuildabilityAnalyzer | Evaluates water, grade, drainage, occupied cells, blocking resources, foundation relief and access around a footprint. It scores several candidate locations before the exclusion zones for resources and vegetation are established. |
| ResourceGenerator and VegetationGenerator | Isolated seeded streams place deposits and plants in compatible cells. A tree's resource and vegetation records share its logical cell and stable link. |
| WorldGrid and ChunkManager | Convert coordinates, locate logically blocked cells and expose chunk bounds and indexed resource and vegetation IDs. Traversal queries use a bounded and weighted AStarGrid2D subset. |
| GenerationValidator | Checks layer sizes and values, stream sample continuity, flood-fill connectivity, start foundations, unique IDs and exclusion rules. Failure discards the pending generation. |

The plant and resource reservation area protects the starting foundation and an east–west lane around it. The lane is an exclusion mask. Paths, bridges, and construction remain for later phases. A dry path route can navigate a bank. Crossing candidates identify potential bridge spans and remain blocked to pedestrians until a crossing is built.

## Coordinates and memory

The playable board is metre cell coordinates `[0,512) × [0,512)` on Godot's X/Z plane, with Y up. Cell conversion floors world coordinates. The four by four metre demo Jhupro occupies sixteen cells. The board contains 262,144 cells, two float32 elevation and slope layers and nine byte layers. Point records remain in arrays and sparse dictionaries, with no individual processing node per cell.

The logical default is 64 chunks of 64 m each. Terrain3D uses a 512 m native region at 1 m vertex spacing. Eight adjacent visual regions fade the playable region into the surrounding terrain and extend the three off-map water ends. These regions contain no gameplay cells or records. The orthographic camera is framed with the existing snap code. A separate non-current camera anchors Terrain3D's clipmap to the focus position instead of the offset viewing camera.

## Persistence

`WorldSerializer` writes a Zstandard-compressed versioned envelope with a magic number, schema number, payload length and SHA-256. It stores the exact generated foundation, complete config and generator revision alongside sparse resource quantity, terrain, occupancy and stable building-record edits. Loading verifies the envelope, layer sizes, record types and start foundation. Full base data prevents a world from changing when the algorithm changes. Unsupported schema or generator revisions require an explicit compatible migration. This is schema 1, the first P02 format.

Publishing uses a temporary file and preserves the previous save as `.bak`. The game uses `user://p02-valley.world`. The validation suite uses different paths.

## Rendering and replacements

The rendering layer loads the P01.2 material and water helpers and existing GLBs. It reads projected height and control images, Waterways curves and painted native instancer transforms. The scene swaps in the new terrain after verifying its region count and a height sample. Generation yields between stages. Cancelling a data-generation operation leaves the previous valley open. The native import stage finishes publishing once it starts.

Building and vegetation gameplay tables are separate from their visual tables in `resources/world`. Simulation records have stable definition IDs, cells, requirements, capacities and interaction/collision metadata. Visual overrides load only through the registry. Terrain3DInstancer rebuilds the affected vegetation model batch when its resource is harvested or restored. A save contains no GLB path or material data.
