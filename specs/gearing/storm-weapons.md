# Stormcaller weapon families

Owner request: add wand and spellbook, two-handed stormhammer and dual
lightning blades with different ways to play. Keep the current seven armor
slots, four staves and previous comparisons. Solo gear trial only.
[Guess] Store charges for Bolt, commit to a delayed area hit, or keep a
short melee streak alive to empower Arc. Use reticle, combat damage pipeline,
two arm rigs and ordinary controls. Verify the differences on Ring Street.

## Playtest rules

Open Stormcaller Gear.cmd with Godot 4.8 stable. Select 1, 2 or 3 for
the new weapons, 4 for the staff comparison. Use [ for weapons and ] for
armor between fights. Each pairing occupies one weapon slot. Armor stays
independent. No persistent unlocks, multiplayer or default class changes.

- The Tidemark Codex • 34 m, 0.38 s. Aim and hold primary. Bank three
  hits, then use Lightning Bolt (2) for a free instant cast with an extra
  strike. The echo can stack with Static if the target survives.
- Thunderwake • 4 m, 1.38 s. Open with Drench (1), then line up the pack.
  Primary commits to a slam. The camera direction and line of sight at
  0.58 s determine which enemies take damage within 51 degrees either
  side of center. Soaked enemies take 65% extra and are interrupted.
- Forked Skies • 3.2 m, 0.30 s. Hold primary in reach. Four alternating
  cuts refresh Static Arc (3). Keep hitting or spend within 1.65 s of
  the last hit for 3.25 times base Arc damage. Switching weapons clears
  stored progress and pending impacts.

## Repeat the street comparison

After import, run this from the project root in Bash. Each pass walks,
aims and attacks the same pair. Time starts at Drench and includes
closing distance. Add --software-capture after the separator only for
low-cost movie rendering. All tuning remains provisional.

```bash
for w in wand hammer blades; do
  godot --headless --fixed-fps 15 res://prototypes/street_watch/watch.tscn -- \
    --first-person --armory --cast-gestures --class=stormcaller --street-trial \
    --storm-tempo --storm-gear --autotest=storm_weapons --family="$w" --equip="$w"
done
```
