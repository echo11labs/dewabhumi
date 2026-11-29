# ART-01AB Known Issues & Next Steps

1. **Kenney 403 Without Browser Session**: `kenney.nl/download-link/*` returned HTTP 403 for automated PowerShell requests, so we generated 19 CC0-original `.ogg` audio files via `tools/generate_art01_audio.py`; these can be swapped for hand-recorded or browser-downloaded CC0 clips at any time without code changes.
2. **Audio Capture in Headless/Dummy Mode**: Benchmarks and automated captures run with `--audio-driver Dummy` for deterministic timing; audible playback was verified in `AudioManager` pool/bus checks and is active in normal Windows `Dewabhumi.exe` runs.
3. **Next Batches**: ART-01C (trees, vegetation, crops), ART-01D (Nepalese architecture & props), ART-01E (rigged villagers & cattle), and P07 remain paused pending owner approval.
