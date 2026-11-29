# Acceptance and evidence protocol

## Visual gate
Compare identical scene/camera screenshots for both render adapters at 640×360, 960×540 and native 1080p. Include zoomed crops, pan sequence, four rotations if supported, building overlap and slope contact. Score 0–10 for reference resemblance (30%), readability (20%), consistency (15%), performance (15%), camera stability (10%), production simplicity (10%). Weighted score = sum(score × weight / 10). Target 85/100 plus owner approval. No score until actual evidence exists. Primary reference wins over generated UI. Reject cinematic scene, overly dense trees, excessive cliffs, large buildings, giant pixels, texture repetition, floating assets, visible seams, flicker, unreadable workers or inconsistent shadows.

## Performance
Target desktop: Windows, i9-10900K, RTX 3060 12 GB, 32 GB RAM. Export release build; record Godot version, driver, resolution, renderer, viewport scale, settings and scenario seed. Disable VSync for throughput measurement; test enabled separately. Warm up 30 s; capture 120 s each for static camera, pan/zoom, construction, and active simulation. Record median/p95/p99 frame time, FPS, RAM/VRAM where available, draw calls and profiler bottlenecks. Target median ≤16.67 ms, p95 ≤20 ms, p99 ≤33.3 ms initially; report misses, not just average FPS. Test lab then 512 m map with 50 workers, separate 100-worker stress test. Compare sprite alpha overdraw versus mesh cost. Do not extrapolate performance from another GPU.

## Functional checks
- Fresh import and exported game start without parse errors or missing assets.
- Deterministic world generation for same seed/version; different seeds vary.
- Camera pan/zoom and UI input work at multiple window sizes; minimap matches world.
- Placement validates bounds, slope, rotated footprint, overlap, resource availability; cancellation restores reservations.
- Construction stages update correctly; completed housing capacity increases once.
- Workers navigate around obstacles, release blocked jobs, never duplicate stock or produce negative inventory.
- Fields progress through four stages; harvest adds stock once; livestock respect pen capacity.
- Pause stops simulation; speed changes preserve tick order; no frame-rate-dependent economy.
- Save/load round trip preserves IDs, stock, clock, jobs, occupancy; corrupt file fails safely.
- UI text readable, no clipped panels; no missing tooltips for invalid actions.
- Every distributed asset/dependency has provenance and license.

## Evidence template
Phase / commit / date / machine / versions / commands / exit codes / screenshot paths / metrics / test cases passed and failed / known issues / decision / next action. Store screenshots in docs/evidence or link to local paths. Never mark unexecuted tests passed. If blocked, report what is needed to reproduce locally.

## P01.2 acceptance

Use the owner’s 85/100 graphical target for the standalone art-direction scene. Record reference resemblance and artistic review separately from measured frame times and camera validation. Compare 960×540, 1280×720, and 1920×1080 plus 30 m, 60 m, and 120 m zoom. Use fixed scene framing for each lighting preset. P02 requires explicit owner approval.
