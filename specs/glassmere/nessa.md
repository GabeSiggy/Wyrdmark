# Nessa of the Gale, a rough fight you can play

> 2027-01-02. **[Owner]** "Hell yes. Let's continue", after the Briar Hart. That Nessa came next was Claude's choice. The idea is from [bosses.md](bosses.md), number 12. Every rule and number here is a **[Guess]** until the owner has played it.

## What the player gets

A tall falconer, sewn into a cloak of leaves and blind under a falcon's hood, on a bare hilltop. The wind is the fight. It pushes you to the edge, rolls her gale and carries her birds. In the middle an iron feather shows where the wind blows to, and you can hit it to turn the wind. At the right moment that throws her out of the sky.

**One rule explains most of it:** behind a stone, out of the wind, you are safe.

## Try it

- **On Windows:** run `Fight Nessa of the Gale.cmd` and pick a class. You start on a ridge below her hill, with the four-spell bar.
- **Without the script:** `godot --path . res://prototypes/glassmere/glassmere.tscn -- --autotest=glassmere --at=nessa --four-spells --first-person --class=ogham_seer`. Leave out `--four-spells` for the twelve keys.

If you die, you stand up on the ridge after 3 seconds and she waits again.

## Rules

- **NG1 The hill.** It is 40 m across, with the feather in the middle and three stones round it. GIVEN the fight has begun, WHEN you go over the edge, THEN it costs 30% of your health and you are back on top.
- **NG2 The wind.** It pushes you one way, harder from phase 2 on. Every 15 to 20 seconds it turns. The feather swings 2 seconds before.
- **NG3 The feather.** WHEN you aim at it and hit it, THEN it turns a quarter, clockwise seen from above, and the wind turns with it. After that it needs 18 seconds. The line under her name counts them.
- **NG4 Shelter.** Up to 5 m behind a stone, seen from the wind, it is calm.
- **NG5 Talon darts.** Slow shots every 2 seconds. She reckons with the wind but not with your feet, so walking is enough. Up close she uses her claws instead.
- **NG6 Razor gale (phases 1 and 2).** A sheet of leaves as wide as the hill rolls with the wind. A stone splits it.
- **NG7 The falcon (phase 1).** It circles over you, hangs in the air with a flash, and dives with the wind, up to three times. Step aside, or stand behind a stone: then it hits the stone. Nessa stops for it for 4.5 seconds and takes 20% more damage.
- **NG8 Riding (70 to 35%).** Her cloak opens and she circles in the air. WHEN a quarter turn would blow into her face, THEN the feather shines brightly. Hit it then and she falls: 6 seconds on the ground, 30% more damage.
- **NG9 Downdraft.** She drops on the spot you stand on. The circle shows it. Then she stays down for 4 seconds, so a sword gets its turn.
- **NG10 The eye (35 to 0%).** A storm closes round the hill. Only a circle 12 m wide is calm, and it goes with the wind, so the feather steers it. Outside you lose 4% health a second. She comes down for good and comes to you.
- **NG11 Two falcons.** One dives with the wind and the next one across it.
- **NG12 After a death** everything is as it was.
- **NG13 In the forest.** The land falls away round the Vane, so it is a real hill. Walking off it without a fight costs nothing: the wind carries you back up. Whirling leaves close the three ridges during the fight.
- **NG14 Her Hour.** When she falls she leaves an hourglass. It counts as one of the three bosses that open the lake (LF27).
- **Feat, Weathercock:** throw her out of the air three times. It only says so for now.

Numbers: `data/dungeons/glassmere/bosses/nessa.tres`.

## What is different from bosses.md

| There | Here, and why |
| --- | --- |
| Your shots bend with the wind | Only hers do. Most of your attacks arrive at once, so nothing would bend |
| The gale keeps coming in phase 3 | Left out. In the eye it is calm, and the stones are outside |
| The falcon dives once | Up to three times, or it would be too easy to step aside |
| Riding 6 m up, downdraft every 15 to 20 s | 5 m, every 11 to 14 s, or a Knight would mostly wait |
| The edge of the hill | The three ridges are closed by leaves, and the same rule counts there |

## First measurements

A test player that hides, steps aside and hits the feather, with the twelve keys and the best gear. It isn't a person, so this only shows that the fight can be won.

| Class | Won after | Deaths | Lowest health |
| --- | --- | --- | --- |
| Stormcaller | 2:14 | 0 | 69% |
| Barrow Knight | 3:35 | 0 | 47% |
| Ogham Seer | 5:14 | 0 | 38% |

The Wreck Captain and the Grief Binder are not measured: the test player can't play them.

Not checked: starting gear, and whether the wind feels good or only annoying.

## Still rough

- One player only. Friends' machines don't feel the wind yet.
- Her body and her falcon are made by script. ChatGPT can replace them: `scripts/models/nessa_model.gd` lists every move she needs.
- No music and no loot.

## Where it is

The fight: `scripts/bosses/nessa_of_the_gale.gd`. The feather, the wind and the gale: `scripts/dungeon/glassmere/` (`iron_feather.gd`, `gale_air.gd`, `gale_sheet.gd`). Her body and bird: `scripts/models/nessa_model.gd`, `nessa_falcon.gd`. Her place in the forest: `prototypes/glassmere/fights.gd`. Sounds, all our own: `tools/audio/nessa_sounds.py`. Tests: `nessa` and `glassmere-life` in `tests/check.sh`.
