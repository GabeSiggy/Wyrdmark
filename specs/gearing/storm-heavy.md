# Ring Street heavy encounter

Keep the existing pair and ten-enemy trials. Encounter 3 adds two Drowned Bell-Wardens at normal street scaling to the eight Wreckers and two Tidecallers. No forced status changes in the combat replay.
Heavy and boss health should reflect water, thorns, bleeding and hexes independently, including simultaneous effects. Show a separate labelled visual test of states outside the solo Stormcaller kit.

## Playtest

On the Stormcaller Gear launcher choose weapon 1, 2 or 3, then encounter 3. The extra pair spawn in a third rank. The original options and production spawns stay available. Existing 45% street health multiplier applies to all twelve. The Bell-Wardens are elite drowned_huscarl enemies, not the roaming watchman.

Godot 4.8 replay after import, from the project root:

```bash
for w in hammer wand blades; do
  godot --headless --fixed-fps 15 res://prototypes/street_watch/watch.tscn -- \
    --first-person --armory --cast-gestures --class=stormcaller --street-trial \
    --storm-tempo --storm-gear --storm-heavies --autotest=storm_pack --family="$w" --equip="$w"
done
```

Drench starts the timer. The scripted player uses Rain Ward and Maelstrom once enemies close, in addition to the original weapon loop. The blade approach also spends full slates, uses charged Bolt, and retreats with Riptide before closing again. This compares play sequences and survivability, not isolated weapon damage.

## Status art

Run the isolated sampler with `godot --fixed-fps 24 res://tests/health_marks.tscn -- --autotest=health_marks`. It illustrates all four states and their combination. No extra spells or test debuffs are added to the combat runs.
