# Ring Street combat comparison

REVIEW • 2027-01-01 • [draft #187](https://github.com/GabeSiggy/Wyrdmark/pull/187)
on chatgpt/storm-tempo from chatgpt/sandbox a5171534bd86006c4f6e190599d14aa301d2386e.
Fresh checkout. Prior private work unknown. Main 56ab11e has separate
relic cosmetics. No dependency on those assets. See [trial and reproduction](../../../specs/street-watch/tempo.md).

Original, revised and health-only launches are options 7, 8 and 9.
Seed 29 Blue gear. First fixed 15 fps headless run took 13.67s from first
cast to both kills, 6966 of 8750 HP left. Original died with both alive.
Uses the existing Pack, reticle, resource copies and ChainLogic. No
change to save format or network protocol.

At 15 fixed fps the health-only control cleared in 31.33s with 682 HP.
At 60 fixed fps the revised kit cleared in 9.20s with 7153 HP.
Critical rolls, reticle timing and interrupts vary between runs.
Godot 4.8 unit checks (2480), street-watch, action-storm,
eye-action-storm, combos-stormcaller, storm-book and the new Spark
held-mouse check passed. The new replay checks the scaled packs and
unchanged Bell Warden health. No full suite, online or human playtest yet.

At 60 fps the original and health-only runs ended in death at 22.1s and
24.0s respectively. One run per configuration. Code checkpoint 40d318e.
The 15 fps in-engine recording confirmed the revised clear at 13.67s.
Software capture used reduced shadows, render scale and camera range.
These render settings are outside the branch. Next compare all three by
hand in Windows and check additional pairs before changing defaults.
