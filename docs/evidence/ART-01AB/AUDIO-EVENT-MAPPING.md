# ART-01AB Audio Event Mapping

Managed by `scenes/app/audio_manager.gd` (`AudioManager`) using `AudioRouter` buses:

- **`Environment` bus (seamless loops)**: `river_loop.ogg`, `wind_loop.ogg`, `birds_loop.ogg`, `rain_loop.ogg` (active during `monsoon`), `insects_loop.ogg` (active in `spring`/`monsoon`/`autumn`).
- **`Effects` bus (12-voice `AudioStreamPlayer3D` pool, `max_distance = 46 m`, real-time cooldowns)**:
  - Villagers: `footstep_dirt.ogg`, `footstep_grass.ogg`, `timber_chop.ogg`, `wood_handle.ogg`, `build_impact.ogg`, `harvest_rustle.ogg`, `water_collect.ogg`.
  - Livestock: `cattle_call.ogg`, `cattle_step.ogg`.
- **`UI` bus (4-voice pool, `80 ms` cooldown)**: `ui_click.ogg`, `ui_place.ogg`, `ui_invalid.ogg`, `ui_complete.ogg`, `ui_notify.ogg`.
- **Speed & Pause Behavior**: Real-time `Time.get_ticks_msec()` cooldowns prevent 4× event spam; `speed == 0` silences 3D gameplay SFX.
