# P05 — Agriculture, Livestock, and Food Sustainability

## Overview & Reproduction

Open the project in Godot 4.6.3 and press **F5** (`scenes/simulation/settlement_demo.tscn`). Start with 12 villagers and 4 adult cattle (3 females, 1 male), designate agricultural fields, assign **Millet**, **Rice**, or **Barley**, build fenced pastures and **Goth** / **Chhapro** cattle shelters, and sustain the settlement across Nepal-inspired seasonal cycles.

```powershell
$g = (Resolve-Path .local/godot/Godot_v4.6.3-stable_win64_console.exe).Path
& $g --headless --path . --script res://tests/p02_world_test.gd
& $g --headless --path . --script res://tests/p02_presentation_test.gd
& $g --headless --path . --script res://tests/p03_construction_test.gd
& $g --headless --path . --script res://tests/p04_simulation_test.gd
& $g --headless --path . --script res://tests/p05_agriculture_livestock_test.gd
& $g --headless --path . --script res://tests/p05_balancing_scenarios.gd
& $g --path . --resolution 1920x1080 --audio-driver Dummy -- --capture-p05
```

## Architecture & Modules

All new systems live under `world/simulation/` and reuse P04's fixed-tick `SettlementClock`, `SettlementJobs`, `SettlementInventory`, `SettlementNavigation`, `SettlementWorker`, and `WorldSerializer` (Schema 4, migrating Schemas 1–3):

- **Calendar & Soil**: `SeasonalCalendar`, `SoilSystem`, `IrrigationSystem`
- **Crops & Fields**: `CropDefinition` (`resources/world/crop_definitions.tres`), `CropField`, `CropGrowthSystem`, `AgricultureManager`
- **Livestock & Pastures**: `AnimalDefinition` (`resources/world/animal_definitions.tres`), `AnimalData`, `PastureManager`, `HerdManager`, `AnimalNeedsSystem`, `AnimalProductionSystem`, `BreedingSystem`, `LivestockManager`
- **Food & Sustainability**: `FoodStorageSystem`, `FoodConsumptionSystem`, `FoodSustainabilityAnalyzer`

### P04 Preliminary Maintenance & Navigation Audit

- **Rollback checkpoint**: `.local/P04-checkpoint.tar` (SHA-256 in `.local/P04-checkpoint.sha256`).
- **Findings**: P04 cleared the entire 256-entry route cache on overflow and wiped all worker paths on any local building/terrain edit; `failed_target` was also not cleared on job completion.
- **Fixes**: Expanded route cache to 512 with partial 128-entry eviction, cell-localized cache/path invalidation, bounded exponential retry backoff (`18..144` ticks), `failed_target` reset on `finish()`, and diagnostic counters (`cache_hits`, `cache_misses`, `cache_evictions`, `fallback_queries`, `route_retries`, `bounded_backoffs`, `abandoned_jobs`).

## Historical & Cultural Notes (Provisional Gameplay Design)

- **Distinction**: Dewabhumi's Gopala-era setting is a **fictionalized pastoral-agricultural adaptation** inspired by traditional Nepali narratives of early cattle herders in the Kathmandu Valley and regional Himalayan foothill agriculture. Production rates, yields, gestation durations, and seasonal lengths are **gameplay-balancing parameters**, not established historical measurements.
- **Crop Selection (3 of 4 evaluated)**:
  - **Millet (`millet`, *Kodo*)**: Selected for rain-fed spring/monsoon cultivation on moderate slopes and fertility.
  - **Rice (`rice`, *Dhan*)**: Selected for monsoon/irrigated high-moisture lowland plots with higher labor and yield.
  - **Barley (`barley`, *Jau*)**: Selected for dry autumn/winter/spring rotation and cold tolerance.
  - *Wheat* was evaluated and deferred to keep the initial three-crop rotation distinct and readable.

## Seasonal Calendar & Time Scale

- **Time scale**: 5 ticks/sim-second (`1×`), `120` ticks/day (`24` sim-seconds/day), `6` days/season (`24` days/year = `2,880` ticks/year).
- **Seasons**: `Spring (Basanta)` (rainfall `0.95`, temp `0.72`), `Monsoon (Barkha)` (rainfall `1.50`, temp `0.80`), `Autumn (Sharad)` (rainfall `0.85`, temp `0.62`), `Winter (Shishir)` (rainfall `0.52`, temp `0.38`).

## Balancing Scenarios (Reproducible)

| Scenario | Pop | Cattle | First Harvest (tick) | Final Edible | Protected Seeds | Final Herd | Milk | Millet | Barley | Spoiled | Days Left | Conservation Error |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| A: No farming (1,800 ticks) | 12 | 0 | — | 40 | 44 | 0 | 0 | 0 | 0 | 8 | 10.3 | 0 |
| B: Agriculture (2,400 ticks) | 12 | 0 | 279 | 435 | 53 | 0 | 0 | 394 | 0 | 10 | 111.9 | 0 |
| C: Agri + Cattle (2,400 ticks) | 12 | 4 | 302 | 429 | 59 | 11 | 126 | 364 | 0 | 59 | 110.3 | 0 |
| D: Expanded (2,400 ticks) | 50 | 15 | 299 | 567 | 77 | 15 | 199 | 273 | 170 | 51 | 35.0 | 0 |
| E: Mixed (2,400 ticks) | 100 | 30 | 269 | 1,144 | 73 | 30 | 392 | 486 | 467 | 138 | 35.3 | 0 |

## Windows Release Performance Benchmarks (RTX 3060 / i9-10900K, 1080p)

| People | Cattle | Speed | Avg FPS | p95 ms | p99 ms | Sim ms/tick | Nav queries | Retries | Crops | GPU ms | GPU MiB | Conserved |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| 12 | 4 | 1× | 258.63 | 4.475 | 4.690 | 0.386 | 4 | 0 | 52 | 3.373 | 262.9 | true |
| 12 | 4 | 4× | 259.66 | 4.465 | 4.598 | 0.483 | 30 | 0 | 0 | 3.349 | 263.0 | true |
| 50 | 15 | 1× | 255.07 | 4.514 | 4.630 | 1.375 | 18 | 0 | 52 | 3.411 | 265.7 | true |
| 50 | 15 | 4× | 252.20 | 4.558 | 5.229 | 1.467 | 95 | 0 | 0 | 3.409 | 265.8 | true |
| 100 | 30 | 1× | 248.72 | 4.620 | 5.372 | 2.322 | 37 | 0 | 52 | 3.475 | 269.1 | true |
| 100 | 30 | 4× | 243.05 | 4.768 | 7.872 | 2.368 | 138 | 0 | 52 | 3.482 | 269.5 | true |
| 250 | 75 | 1× | 216.20 | 6.268 | 8.827 | 4.304 | 69 | 13 | 104 | 3.678 | 279.9 | true |
| 250 | 75 | 4× | 192.22 | 8.832 | 13.270 | 4.564 | 355 | 61 | 52 | 3.697 | 280.4 | true |

*Note: `max_tick_ms` (~125–132 ms) reflects the initial startup/construction-placement frame before the steady-state 8.5s sampling window.*

## Captured Evidence

- [Field inspection](field-inspection.png)
- [Soil preparation](crop-soil_preparation.png) · [Sowing](crop-sowing.png) · [Germination](crop-germination.png) · [Vegetative growth](crop-vegetative_growth.png) · [Mature crop](crop-mature_crop.png)
- [Pasture and cattle](pasture-and-cattle.png) · [Cattle and milk](cattle-and-milk.png) · [Manure and fertility](manure-and-fertility.png)
- [Food overview](food-overview.png) · [Save and resume](save-and-resume.png)
- [Agricultural lifecycle recording](agricultural-lifecycle.mp4)

## Known Issues & Limitations

- Crop and cattle visuals reuse existing P01.1/P01.2 temporary GLBs (`seedling.glb`, `millet.glb`, `green_crop.glb`, `gold_crop.glb`, `stubble.glb`, `cattle.glb`); dedicated skeletal animations and production models belong to the parallel ART track.
- Initial `max_tick_ms` includes synchronous terrain/foundation updates on placement; steady-state simulation ticks average 0.39–2.37 ms up to 100 villagers.
- No irreversible villager mortality is enabled yet while food balancing is under owner review.
