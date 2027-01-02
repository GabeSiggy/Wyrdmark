# Stormcaller crowd test

REVIEW • 2027-01-02 01:45 UTC • [PR #191](https://github.com/GabeSiggy/Wyrdmark/pull/191)
chatgpt/storm-impact-pack on #189 chatgpt/storm-weapons at 346ed5ed07c4c3ec3fa3ea145c5065488b71b804.
Clean starting checkout. The separate storm-impact branch holds older effects work. Last implementation f0f4a28e.

## Decisions

Owner requested heavy hammer feedback, survivability through blade attacks, a precision reward for wand play and fewer health bars. [Test plan and controls](../../../specs/gearing/storm-impact-pack.md) and [health rules](../../../specs/health-bars/spec.md).
Uses elite role as heavy. No health UI on ordinary enemies. Boss frame tracks the engaged boss independently of aim. Keep target cast warnings, friendly names and practice dummies. HUD is shared. Weapon changes and ten-enemy encounter are disposable solo trial features.

## Verification

Linux Godot 4.8 stable on f0f4a28e. All three storm_pack replays passed at 15 fixed fps with real damage and AI. Private software captures at the preceding implementation checkpoint gave the same clear times and remaining health. Final follow-up moved the impact trigger onto a signal and the feel constants into tuning. The hammer replay checks one signal per landed swing.

| Weapon | Seconds after Drench | HP at clear | Observed |
| --- | ---: | ---: | --- |
| Thunderwake | 7.93 | 7260 / 8855 | 8, 8, 4, 2, 2 targets |
| Tidemark Codex | 12.73 | 6302 / 8750 | 3 precision bonuses |
| Forked Skies | 15.20 | 5101 / 8750 | 3937.5 restored by cuts, Rain Ward and Maelstrom also active |

- PASS on f0f4a28e with bash tests/check.sh unit gear-keys gear-crowd storm-gear health-bars boss-strip. 2480 unit checks. Boss strip tested with Brannoc at 68%, look away and reset.
- PASS during implementation for storm-tempo, thrall_focus and thralls_wake. The latter two use Salt Court trial with --room=senan --lockkeeper --channel-keeper --counter-melee --class=wreck_captain at 15 fps.
- Default Compatibility rendering reports unsupported dual paraboloid shadows in Saltgrave. Check the top strip with normal hardware rendering. No Windows, multiplayer, full CI or manual balance signoff. No private media in GitHub.

## Next

Play both launcher choices by hand. Review camera comfort, elite classification and blade healing in sustained combat. Keep draft stacked for owner review.
