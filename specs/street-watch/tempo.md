# Ring Street combat comparison

The owner wants shorter solo pulls, a reworked Stormcaller and a playable control.
Both trials start in the same street with Blue gear and a fixed layout seed.
[Guess] Aim for 8–16 seconds on an ordinary pair with aimed spells. A
sentinel should outlast a raider. Keep incoming damage, the Warden, boss
health and multiplayer intact. Scale only ordinary Salt Court packs in
the solo trial. Preserve normal launches, saved loadouts and both cameras.

[Guess] Let Spark prime a target with water on the third hit. Drench
spreads water in a tight group. Bolt can fire on the move and reliably
arc to Soaked neighbours. Keep Static and Overload. Test both versions
with the same route, gear and input policy using real targets and cooldowns.

## Play on Windows

Run Play Street Watch.cmd. Choose 7 for the original, 8 for the full
trial or 9 to isolate health changes. All three use disposable saves.
Hold left click on one foe for three hits, or use 1 to Soak a close
group. Cast 2 before they scatter. At three Static, Bolt hits twice
without a cast bar. F7 still cycles the gear tiers.

Trial values live in data/tuning/street_tempo.tres. [Guess] Keep 45%
of current pack health after scaling. Spark deals 300/350/550 before
modifiers. Bolt casts in 0.65s with no movement penalty from Gale Runner.
Global recovery is 0.95s. The smaller Static threshold makes Overload
possible in small pulls. The rest of the bar, mana and the Tally stay.

## Reproduce the pair

Run from the project folder after a Godot 4.8 import.

```sh
godot --headless --fixed-fps 15 res://prototypes/street_watch/watch.tscn -- --first-person --armory --cast-gestures --class=stormcaller --autotest=storm_tempo --street-trial --storm-tempo
```

Replace --storm-tempo with --short-packs or remove it for the control.
The bot walks to the fight and uses Drench and Bolt through the reticle.
It stands its ground and uses no defensive spells. A control death records
the result. The revised run must clear with an arc within 18 seconds.
Times start at the first accepted cast. Compare multiple play styles
before promoting the trial.
