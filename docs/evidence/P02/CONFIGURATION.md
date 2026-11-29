# P02 generation settings

The editable Resource is `resources/world/valley_config.tres`. The UI takes a settings snapshot when Generate is pressed.

| Setting | Default | Meaning |
| --- | ---: | --- |
| Seed | 14791 | Signed 32-bit input. Independent noise and RNG streams use stable salts. |
| Playable size | 512 m square | 262,144 cells. P02 validates this dimension. |
| Cell and vertex spacing | 1 m | Cell lookup and Terrain3D vertex spacing. |
| Logical chunk size | 64 m | Supports exact divisors of 512 from 16 to 128. |
| Terrain region | 512 m | Installed Terrain3D region size is set after initialization and checked at publish. |
| Terrain roughness | 0.52 | Controls foothill relief and smaller slope variation. Ground heights are clamped to 0–31 m. |
| Water coverage | 0.34 | Controls channel half-width. This is an input slider and does not guarantee a particular wet area fraction. |
| Forest coverage | 0.57 | Controls habitat thresholds. Zero produces a treeless valley with optional ground cover. |
| Fertility | 0.60 | Influences baseline fertility before local moisture, noise and slope adjustments. |

Start candidates are on either bank and sampled over several longitudinal and perpendicular offsets. The grade and drainage limits apply to the 7 × 7 foundation clearing and its larger neighbourhood. The neighbourhood uses 169 sample cells. Scores combine buildable land and expansion (34), freshwater proximity (19), fertility (17), woodland timber potential (9), nearby grazing (8), and traversable terrain (13). A suitable candidate needs a clear foundation, at least 94 buildable samples, a freshwater proximity factor over 0.16 and at least 130 traversable samples. The highest-scoring buildable foundation becomes the fallback when no candidate clears all thresholds.

Further development can refine the fictional Nepal-inspired ecology, seasonality and world settings. Current resource quantities and land-use defaults are provisional gameplay values.
