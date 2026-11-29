# P06 Requirement Traceability & Known Issues

- **Main Menu, New Settlement, Loading, Pause, Save/Load, Settings, Help, Credits**: Verified in `scenes/app/dewabhumi_app.gd` & `.tscn` (F5 entry point).
- **Theme, HUD, Time Controls, Toolbar, Inspector, Management Window, Minimap, Overlays, Notifications, Tutorial**: Verified in `scenes/ui/dewabhumi_theme.gd` and `scenes/app/gameplay_hud.gd`.
- **Progression, Unlocks, Objectives, Population Growth, Difficulty, Audio Buses**: Verified in `world/progression/*.gd` and `tests/p06_ui_progression_test.gd` (**27 checks, 0 failures**).
- **Known Issues / Deferred to P07**:
  1. Audio buses (`Master`, `UI`, `Environment`, `Effects`) are wired and persisted, but no `.wav`/`.ogg` audio clips exist in the repository yet.
  2. `250` villagers / `75` cattle at `4×` speed reaches `16.955 ms` p99 (broad scalability optimization deferred to P07).
  3. Production 3D models, character rigs, and Nepali localization strings remain on the parallel ART/P07 tracks.
