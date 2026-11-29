# P05 Requirement Traceability Matrix

Statuses: **Verified**, **Implemented but unverified**, **Partially implemented**, **Missing**, **Deferred with justification**.

| P05 Requirement | Implementation File | Relevant Function | Automated Test / Evidence | Status | Known Limitations |
| --- | --- | --- | --- | --- | --- |
| 01. P04 audit & bounded retries | `world/simulation/settlement_navigation.gd`, `settlement_simulation.gd` | `route`, `refresh_cells`, `cancel`, `finish` | `p05_1_systems_audit_test.gd` | Verified | Diagnostics in-memory only |
| 02. Modular architecture | `world/simulation/*.gd` | `AgricultureManager`, `LivestockManager`, etc. | `p05_agriculture_livestock_test.gd` | Verified | Reuses P04 clock/ledger |
| 03. Historical & cultural notes | `docs/evidence/P05.1/HISTORICAL-RESEARCH.md` | — | Credible web sources | Verified | Provisional game rates |
| 04. Field integration | `world/simulation/crop_field.gd`, `agriculture_manager.gd` | `CropField.make`, `sync` | `p05_agriculture_livestock_test.gd` | Verified | Uses P03 polygon cells |
| 05. Crop definitions (3 crops) | `resources/world/crop_definitions.tres`, `crop_definition.gd` | `get_def`, `is_suitable_season` | `p05_1_sustainability_test.gd` | Verified | Wheat deferred |
| 06. Agricultural lifecycle | `crop_field.gd`, `settlement_worker.gd` | `advance`, `complete_harvest` | `p05_agriculture_livestock_test.gd` | Verified | Tending optional |
| 07. Seed economy & protection | `food_storage_system.gd`, `settlement_jobs.gd` | `is_seed`, `assign` | `p05_1_sustainability_test.gd` | Verified | Starting seeds = 24 each |
| 08. Crop growth modifiers | `crop_growth_system.gd` | `update_field`, `compute_expected_yield` | `p05_1_sustainability_test.gd` | Verified | Field-level, not per-plant |
| 09. Crop visuals (MultiMesh) | `scenes/simulation/settlement_actors.gd` | `_sync_crops` | `03`–`06` screenshots | Verified | Reuses P01.1/P01.2 GLBs |
| 10. Soil fertility & overlay | `soil_system.gd`, `scenes/world/world_overlays.gd` | `apply_manure`, `fallow_recover` | `p05_agriculture_livestock_test.gd` | Verified | Sparse cell delta dictionary |
| 11. Water & irrigation | `irrigation_system.gd` | `update_field`, `deliver_irrigation` | `p05_1_sustainability_test.gd` | Verified | Numerical moisture only |
| 12. Seasonal calendar | `seasonal_calendar.gd` | `advance`, `format_date` | `CALENDAR-PACING.md` | Verified | 4-season gameplay model |
| 13–14. Livestock & starting herd | `animal_data.gd`, `livestock_manager.gd` | `spawn_starting_herd` | `p05_1_systems_audit_test.gd` | Verified | 4 adult cattle at start |
| 15. Animal activity & bounds | `animal_needs_system.gd` | `update`, `_cell_allowed` | `p05_1_systems_audit_test.gd` | Verified | Local steering, no A* spam |
| 16–17. Pastures & shelters | `pasture_manager.gd`, `herd_manager.gd` | `sync`, `tick` | `p05_1_systems_audit_test.gd` | Verified | Stage-4 goth/chhapro only |
| 18–20. Herding, milk & manure | `animal_production_system.gd`, `settlement_jobs.gd` | `milk_cattle`, `collect_manure` | `p05_1_systems_audit_test.gd` | Verified | Manure capped at 24 stored |
| 21. Animal reproduction | `breeding_system.gd` | `update`, `_give_birth` | `p05_1_systems_audit_test.gd` | Verified | Capacity-bounded |
| 22–24. Food storage, consumption, sustainability | `food_storage_system.gd`, `food_consumption_system.gd`, `food_sustainability_analyzer.gd` | `tick_spoilage`, `consume_unit`, `analyze` | `p05_1_sustainability_test.gd` | Verified | No lethal starvation yet |
| 25. Player interface | `scenes/simulation/settlement_demo.gd` | `_refresh`, `_click` | `10`–`12` screenshots | Verified | Full UI polish in P06 |
| 26. Asset replacement | `world/asset_registry.gd` | `replace_*_visual` | `p05_1_systems_audit_test.gd` | Verified | Preserves all state/IDs |
| 27. Persistence (Schema 4) | `world_serializer.gd`, `settlement_save.gd` | `save`, `load_world`, `valid` | `p05_1_systems_audit_test.gd` | Verified | Migrates Schemas 1–3 |
| 28–30. Tests, scenarios, benchmarks | `tests/p05*.gd`, `p05_1_evidence.gd` | `measure` | `PERFORMANCE.md` | Verified | 10s steady-state windows |
