# Progression, Unlocks, Objectives, Tutorial, and Population Growth

- **Stages** (`world/progression/settlement_progression.gd`):
  1. `01 · Founding Camp` (max pop 15; unlocks `jhupro`, `material_yard`, `wood_shelter`, `road`, `field`, `enclosure`, `chhapro`)
  2. `02 · Pastoral Hamlet` (requires 1 housing, 1 field, 1 pasture, 60 food; max pop 24; unlocks `goth`, `granary`, `fence`, `gate`)
  3. `03 · Agricultural Village` (requires 2 housing, 1 granary, 1 harvest, 4 cattle; max pop 42; unlocks `kuti`, `workshop`, `bridge`)
  4. `04 · Established Settlement` (requires 4 housing, 3 harvests, 1 workshop, 4.0 food days; max pop 80)
- **Objectives** (`world/progression/objective_tracker.gd`): 11 gameplay-driven objectives evaluated from authoritative state.
- **Controlled Population Growth** (`world/progression/population_growth.gd`): Spawns 1 persistent settler when spare housing, >= 4.5 food days, and stage population cap allow.
- **Difficulty Presets** (`world/progression/difficulty_config.gd`): `Relaxed`, `Standard` (P05.1 baseline), `Challenging`, `Custom` — all verified to conserve 100% of resources.
- **Tutorial** (`world/progression/tutorial_manager.gd`): 10-step interactive, skippable, replayable onboarding without hidden resource grants.
