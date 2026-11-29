# Persistence & Save Migration

Verified via `tests/p05_1_systems_audit_test.gd` against genuine saved fixtures in `user://`:

| Fixture | Schema | Result | Post-Migration Conservation |
| --- | --- | --- | --- |
| `user://p02-validation.world` | Schema 1 (P02) | Migrated & loaded cleanly | 0 discrepancies |
| `user://p03-validation.world` | Schema 2 (P03) | Migrated & loaded cleanly | 0 discrepancies |
| `user://p04-evidence.world` | Schema 3 (P04) | Migrated & loaded cleanly | 0 discrepancies |
| `user://p05-evidence.world` | Schema 4 (P05) | Loaded cleanly | 0 discrepancies |

- **Mid-Activity Save/Reload**: Saving at tick `150` during active farming, grazing, and hauling and reloading produced an exact match (`reloaded.simulation == world.simulation`) with zero duplication of food, seeds, milk, manure, animals, or completed jobs.
