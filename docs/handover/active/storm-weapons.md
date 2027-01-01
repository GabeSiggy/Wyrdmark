# Stormcaller weapons

REVIEW • 2027-01-01 22:15 UTC • [PR #189](https://github.com/GabeSiggy/Wyrdmark/pull/189)
on chatgpt/storm-weapons, stacked on chatgpt/storm-gear (#188 at
d4396c48a73374ddc886fab579659b78627fc2b3). Started clean.
Gameplay checkpoint 3ac48dbc, extra tests and notes 97c08ac8.

## Brief and decisions

The owner chose three distinct Stormcaller weapon families. Keep the four
staves and armor mixing. [Rules and replay](../../../specs/gearing/storm-weapons.md).
Tuning is provisional. Solo first-person gear trial only. The starting
selector in Stormcaller Gear.cmd equips before the eye rig binds. Combat
lives in storm_style.gd and stormcaller_combat.gd, the meshes and poses in
storm_arms.gd and eye_weapon.gd. Weapon profiles are in storm_gear.tres.

## Verification

Godot 4.8 stable on Linux, gameplay at 3ac48dbc with the additional
storm-gear test in 97c08ac8. All seven passed with
`bash tests/check.sh unit gear-keys storm-gear spark-tempo storm-tempo action-storm storm-book`.

Ring Street pair, automated input at 15 fps. All three captures passed.
Timing includes travel after Drench. The hammer clip selected through the
bag before the starting selector was finalized. Headless selector replay
matched its clear time. Private clips omitted from GitHub.

| Weapon | Seconds | Observed |
| --- | ---: | --- |
| Codex | 3.87 | 9 wand hits and 3 Bolt casts |
| Thunderwake | 7.93 | 5 connected slams |
| Forked Skies | 5.60 | 12 cuts and 2 Arc casts |

## Next

Play by hand on Windows and test a dense pack where the hammer can cleave.
Check the support hand at wider fields of view. Full CI, multiplayer and
hardware frame rate were not verified locally. Captures use software
rendering with reduced shadows, view distance and internal resolution.
Leave the draft stacked for owner feedback.
