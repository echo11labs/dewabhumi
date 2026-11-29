# Known boundaries

- Terrain still uses the inherited eight-surface palette and lighting rig. The two-scale tint and the wet
  bank band reduce repetition but do not replace the Material Maker surface set. Distant terrain skirt
  seams remain visible in some wide shots.
- Grass, fern and reed cover reads as low undergrowth at the default camera but not as individual plants at
  the widest zoom. The blades are thin and alias at 165 m and 230 m spans.
- The reed and tuft blades render paler than authored under the current sun-plus-ambient fill. Colour is
  correct at source; the tonal result is a lighting response, not a missing attribute. It needs an art
  judgement in ART-01D.
- Cattle now use a rigged CC0 cow with idle/walk clips, but the herd has no grazing-specific animation, no
  calf proportions beyond a uniform 0.68 scale, and no Nepali zebu silhouette. The pack is a placeholder;
  the owner intends to replace it with own work.
- Villagers remain the inherited simple actors. No rigged villager art was admitted in this pass.
- Crops have five visual stages and three species silhouettes but no irrigation rendering and no
  lodging/damage states.
- Decorative woodland detail and ground cover refresh wholesale when occupancy changes. With roughly 32k
  cover instances this is a bounded but visible cost during rapid construction; it is not per-frame.
- Furrow/row alignment in fields is procedural rather than following the field polygon's long axis.
- Seventeen of the nineteen audio events remain synthesised. Only the river and cattle-call slots use field
  recordings, though gameplay audio now measures -30.6 dB mean instead of -54.4 dB.
- The 250-villager / 75-cattle configuration at 4x misses the 16.67 ms p95 target (27.1-27.7 ms during
  camera pan). The accepted 100 / 30 configuration is inside the target at 7.8-12.6 ms p95.
- A single-run 130-370 ms frame and tick outlier appears in most benchmark samples, including at 12 / 4, and
  was not isolated. Steady-state percentiles above are unaffected.
- Cow facing was corrected from the rig's joint positions (front limbs at -Z), not confirmed by watching
  motion in a recording. The turnaround should be checked in a live session.
