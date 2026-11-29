# Application Architecture & Player Experience

- **Entry Point (F5)**: `scenes/app/dewabhumi_app.tscn` (`DewabhumiApp`)
- **Screens**: Main Menu (`Continue`, `New Settlement`, `Load Settlement`, `Settings`, `Credits`, `Exit`), New Settlement Configuration, Loading/World Generation Screen, Active Settlement Gameplay (`GameplayHUD`), Pause Menu, Save/Load Slot Manager (`SaveSlotManager` with `.meta.json` sidecars & corrupt-save rejection), Settings (`SettingsManager` persisted in `user://settings.cfg`, `AudioRouter` buses), Help/Tutorial, Credits.
- **Preserved Dev Entry Points**: `scenes/lab/visual_lab.tscn`, `scenes/recovery/settlement.tscn`, `scenes/art_direction/art_direction.tscn`, `scenes/world/world_demo.tscn`, `scenes/construction/construction_demo.tscn`, `scenes/simulation/settlement_demo.tscn`.
