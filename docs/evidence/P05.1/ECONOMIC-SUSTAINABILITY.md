# Five-Year Economic Sustainability Validation

Executed via `tests/p05_1_sustainability_test.gd` across **5 complete in-game years (14,400 ticks)** per scenario (`seed=14791`, zero developer intervention).

| Metric | 12 Villagers / 4 Cattle | 50 Villagers / 15 Cattle | 100 Villagers / 30 Cattle |
| --- | ---: | ---: | ---: |
| Starting food | 60 | 250 | 500 |
| Starting seeds | 72 | 72 | 72 |
| Time to first harvest (ticks) | 302 | 294 | 294 |
| Total food produced (5 yr) | 1,320 | 2,025 | 5,285 |
| Total food consumed (5 yr) | 441 | 1,848 | 3,691 |
| Total food spoiled (5 yr) | 193 | 88 | 150 |
| Seed consumed | 169 | 241 | 791 |
| Seed replenished | 155 | 263 | 776 |
| Milk produced | 329 | 432 | 608 |
| Manure produced | 35 | 48 | 68 |
| Ending avg soil fertility | 0.79 | 0.67 | 0.69 |
| Ending pasture biomass | 114.0 | 114.0 | 114.0 |
| Ending herd population | 11 | 15 | 30 |
| Ending avg villager hunger | 32.6 | 28.0 | 29.5 |
| Ending avg villager thirst | 37.4 | 24.6 | 39.9 |
| Labor utilization | 66.7% | 50.9% | 59.0% |
| Open jobs at end | 1 | 16 | 63 |
| Resource discrepancies | 0 | 0 | 0 |
| Ending edible food reserves | 746 | 339 | 1,944 |
| **Sustainable?** | **Yes** | **Yes** | **Yes** |

## Findings & Fixes Applied During Validation

1. **River water renewability**: River `water` deposits now replenish in `SettlementSimulation._regrow()` so multi-year settlements do not exhaust freshwater.
2. **Direct riverbank drinking fallback**: Villagers can drink directly from reachable river deposits when `CAMP` is full of grain, preventing thirst lockouts.
3. **Bounded manure collection**: `collect_manure` pauses when stored manure reaches `24` so manure does not crowd out food storage.
4. **Granary capacity**: Raised `granary` capacity to `240` for multi-season grain/seed storage.
