# Independent Crop Balancing

Executed via `tests/p05_1_sustainability_test.gd` on a 52-cell field over 1 full year (`2,880` ticks, 12 villagers, no cattle).

| Crop | Planting Seasons | Growth Duration (ticks) | Moisture Range | Min Fertility | Seed Req (52 cells) | Expected Yield | First Harvest (tick) | Cycles (1 yr) | Actual Yield | Seed Consumed | Seed Replenished | Dup Exploit |
| --- | --- | ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Millet** (`millet`) | Spring, Monsoon | 240 | 0.24–0.85 | 0.20 | 13 | 73 | 270 | 7 | 606 | 104 | 120 | 0 |
| **Rice** (`rice`) | Monsoon, Spring | 300 | 0.44–0.98 | 0.32 | 16 | 96 | 323 | 5 | 591 | 96 | 116 | 0 |
| **Barley** (`barley`) | Autumn, Winter, Spring | 220 | 0.16–0.74 | 0.18 | 13 | 68 | 247 | 9 | 641 | 117 | 122 | 0 |

## Balancing & Anti-Exploit Notes

- Starting seeds were raised to `24` per crop (`millet_seed`, `rice_seed`, `barley_seed`) so a 52-cell Rice field (`16` seeds) can be sown immediately without waiting.
- First harvest occurs at ticks `247–323` (~49–65 sim seconds), well before the initial `60` food (10+ days for 12 villagers) is exhausted.
- `AgricultureManager.complete_harvest()` guards `last_harvest_tick == sim.state.tick` and requires `mature_crop`/`harvesting` state, returning `0` on repeated calls (`dup_exploit=0`).
