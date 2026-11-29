# ART-00 Audio Catalog & Bus Routing

- **Verified Routing**: `AudioRouter.ensure_buses()` configures `Master`, `UI`, `Environment`, and `Effects` buses, persisted via `SettingsManager` (`user://settings.cfg`).
- **Planned CC0 Audio Integration** (to be normalized in Audacity to `-14 LUFS` / `44.1 kHz` `.ogg` loopable):
  - **UI (`UI` bus)**: Kenney `Interface Sounds` (CC0) — button click, panel open/close, placement confirm, invalid placement alert.
  - **Ambience (`Environment` bus)**: Freesound CC0 — gentle river stream loop, rural wind/birds.
  - **Gameplay (`Effects` bus)**: Freesound CC0 — timber axe chop, hammering/construction, cattle moo/grazing, harvest rustle.
