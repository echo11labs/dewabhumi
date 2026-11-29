# Job Scheduler & Navigation Audit

Verified via `tests/p05_1_systems_audit_test.gd`:

- **Gate Closure & Localized Invalidation**: Closing a gate mid-route invalidates the cached route (`navigation.refresh_cells` + selective `paths` erasure) and blocks passage (`g_cell not in path_closed`).
- **Dynamic Edits**: Road placement during active travel and demolition of active construction sites cancel targeting jobs and release reservations (`0` orphan jobs).
- **Full Storage Recovery**: Filling `CAMP` capacity causes zero inventory loss or duplication (`conservation()` deltas remain `0`), and workers resume cleanly once capacity is restored.
- **Diagnostic Metrics** (during audit run): `nav_requests=54`, `cache_hits=26`, `cache_misses=54`, `cache_evictions=0`, `fallback_queries=0`, `route_retries=0`, `bounded_backoffs=0`, `abandoned_jobs=0`.
