# SC • ACTIVE • Knight lower drain

Gabe requested the whole Sunken City in first person. This recording-only follow-up to #147 uses the joint branch including #148 and #149 at 2a9e40834d1c3a8a0c2f0c4d3267231e67ced8a1. [Reproduction](../../../specs/lockkeeper/knight-city.md). The shared route harness, campaign geometry and player systems remain unchanged from that base.

The [reuse audit](https://github.com/GabeSiggy/Wyrdmark/blob/d1f55eb8837aa4b7f43fff437d3897dd001934a5/docs/reuse-audit-2026-12-30.md) showed a partial path on the upper street. Reuse the authored shingle waypoints from prototypes/saltgrave_layouts/layout.gd. Jump if the player is walking outside a boss fight but gains under 0.38 m over 90 ticks. Re-test on changing layouts. No engine or default movement changes.

An exploratory pass with seed 756952655 recorded seven kills in 36,789 driving ticks at 60 Hz and zero door assists. Two normal jumps on the approach to Corran. First-person Barrow Knight, 70° FOV, assisted targeting, protected, 5× damage, solo headless Godot 4.8. This is route evidence only. Low aim also passed three strikes on the FP9 parent. The separate co-op teardown errors are [reported to the player owner](https://github.com/GabeSiggy/Wyrdmark/pull/148#issuecomment-8213506562).

Original #147 run 52699388591 reached its 100-minute cap after 360 usable frames. Later encounters use separate door starts. The software-rendered excerpts are not a continuous clear or a performance measurement. Chapter and lower-drain checks running.
