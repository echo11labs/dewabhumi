# Next tasks

Ordered, smallest first. Nothing here is authorized until the owner approves it; ART-01D, ART-01E,
ART-02 and P07 must not start without an explicit go-ahead.

## Blocking review

- Owner review of ART-01C evidence: `docs/evidence/ART-01C/README.md`, `PERFORMANCE.md`, `LIMITS.md`, and
  the `before-*` / current `*.png` pairs.

## When ART-01D is authorized

1. Reed and tuft tonal pass — decide whether to darken the authored palette or reduce ambient fill on thin
   geometry (`docs/KNOWN-ISSUES.md` item 1).
2. Decide on KayKit Forest Nature (CC0, 105 meshes) for undergrowth diversity. It uses a texture atlas, so
   adopting it means either an atlas-aware variant set or a deliberate mixed look; record the decision in
   `DECISIONS.md` either way.
3. Replace the placeholder cow with owner-supplied zebu-age cattle; keep the `cattle` registry ID and
   `cattle_visual.tscn` wrapper contract.
4. Imposter billboards for grass and ferns beyond ~110 m to fix widest-zoom aliasing.
5. Terrain skirt seam cleanup in wide shots.

## Housekeeping (safe, no approval needed)

- Create a fresh checkpoint tarball of the current tree; the newest is the pre-ART-01C snapshot.
- Ask the owner whether to initialize Git history.
- Re-check the 250/75 outlier once the 4x tick cost is investigated; do not change art to chase it.
