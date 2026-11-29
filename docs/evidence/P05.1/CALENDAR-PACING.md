# Calendar & Pacing Audit

## Current Configuration

`SeasonalCalendar` uses `frequency = 5 Hz` (`1×`), `120` ticks/day, `6` days/season, `4` seasons/year (`2,880` ticks/year).

| Simulation Speed | Ticks / Real Second | 1 Game Day | 1 Season (6 Days) | 1 Game Year (24 Days) |
| --- | ---: | ---: | ---: | ---: |
| `0×` (Paused) | 0 | — | — | — |
| `1×` | 5 | 24.0 s | 2 min 24 s (144 s) | 9 min 36 s (576 s) |
| `2×` | 10 | 12.0 s | 1 min 12 s (72 s) | 4 min 48 s (288 s) |
| `4×` | 20 | 6.0 s | 36.0 s | 2 min 24 s (144 s) |

## Pacing Assessment

- At `1×`, a player has **2.4 minutes per season** (~9.6 minutes per year) to designate fields, build shelters, and manage herds, while first harvest arrives in ~50–65 seconds (`247–323` ticks).
- At `4×`, a full year passes in **2.4 minutes**, making multi-year observation comfortable without tedious waiting.
- **Cultural distinction**: Traditional Nepali calendars recognize **six seasons (*Ritu*)**: *Basanta*, *Grishma*, *Barsha*, *Sharad*, *Hemanta*, and *Shishir* (2 months each). The current 4-season model (`Basanta`, `Barkha`, `Sharad`, `Shishir`) is a **configurable gameplay simplification** (`ticks_per_day`, `days_per_season` in `SeasonalCalendar.make_state()`), not a historical claim.
