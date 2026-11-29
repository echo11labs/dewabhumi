# Livestock Verification

Verified via `tests/p05_1_systems_audit_test.gd` (**43 checks, 0 failures**):

- **Containment & Traversal**: Cattle remain within assigned pasture bounds; closed pasture fence boundaries block traversal while access gates allow traversal; impassable rivers (`world.water[idx] > 0`) block animal movement.
- **Grazing, Water & Overgrazing**: Cattle consume `grazing_biomass` (`114.0 -> 111.6` under heavy load), pastures regenerate after grazing stops (`111.6 -> 114.0`), overgrazing sets `pasture.overgrazed = true`, and cattle seek/drink water.
- **Shelters**: Stage-0 `goth` cannot house cattle; completed stage-4 `goth` houses cattle within its `8`-animal capacity; demolishing a shelter releases animal assignments.
- **Production & Reproduction**: Lactating adult females produce milk collected by `milk_cattle` jobs; healthy cattle produce manure collected by `collect_manure` jobs; breeding produces persistent unique juvenile `AnimalData` records (`animal-XXXX`) that mature to `adult` after `juvenile_ticks = 480`.
