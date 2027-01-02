# Ring Street specialists

Stormcaller Gear option 4, offline solo only. Preserve the existing three trials, street health share, heavy UI rules and weapon tuning. Add three specialists to the twelve original enemies. Reuse the Ebbwalker Harpooner's line, show its tether on hit and let players sidestep it. A green Rotbelly swells near its target, then bursts and leaves a short-lived damaging pool. Kill it before release or move out. A bronze Bellringer calls two additional Wreckers per completed interruptible toll, up to two waves. Interrupt or kill it to prevent the wave. Reinforcements count toward the clear and use the same health share. A failed or interrupted cast cannot create a hazard or wave.

For a fixed replay, append --street-specialists to the storm-heavy.md replay command. The player follows the same targeting and attack policy. Use actual combat statuses. Preserve losses in recordings.

## Reproduce

On Windows start Stormcaller Gear.cmd and choose a weapon, then encounter 4. For automated play after importing the project in Godot 4.8, run from the project root.

```bash
for weapon in hammer wand blades; do
  godot --headless --fixed-fps 15 res://prototypes/street_watch/watch.tscn -- \
    --first-person --armory --cast-gestures --class=stormcaller --street-trial \
    --storm-tempo --storm-gear --storm-crowd --storm-heavies --street-specialists \
    --autotest=storm_pack --family="$weapon" --equip="$weapon" --software-capture
done
```

The combat replay reports a loss as a nonzero exit. Use `bash tests/check.sh street-specialists` to check mechanics independently of the replay outcome. The two-wave cap lasts for the life of the trial pack. Surviving reinforcements remain pack members after a disengage.

## Specialist priority comparison

Append `--focus-specialists` to the above command for the second policy. The player aims at the Bellringer before its first toll, uses Thunderclap on a lined-up toll, strafes during the hook windup and pursues Rotbelly and the Harpooner ahead of normal enemies. Body blocking, cooldowns, misses and deaths count. The original replay remains selectable.
