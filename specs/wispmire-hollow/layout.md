# Wispmire Hollow, opened up

> 2027-01-02. **[Owner]** "I'm thinking we fix up the Marsh Dungeon to be at the level of the other two?" The other two are read as the Salt Court and Glassmere. Everything else on this page is a **[Guess]** until the owner has walked it. The dungeon you reach from Hawmoor is unchanged: this is a rough version beside it.

![The map](layout/map.jpg)

## What was missing

| | The Salt Court | Glassmere | Wispmire today | This proposal |
| --- | --- | --- | --- | --- |
| Shape | A city in three parts, many ways | A forest you can cross any way | One straight walled corridor, about 360 m | A marsh, 28 places, 48 ways, 3.6 km of path |
| Bosses | 7 | 5 and the queen | 3, always in the same order | 4 in any order, a hidden one, and the queen |
| One idea that is only here | The city floods | The forest in the sky is your map | Fog | The lights you light are your map |
| The end | The dam breaks | Three Hours open the lake | The last door | Three great lights raise her hill out of the water |

The three boss fights were already good. They move into the new map without changes.

## The idea: the lights you light are your map

The marsh is dark and the fog hides everything past 25 m. In the turf cuttings and under the bog it is 15 m. Dead lamps stand all over it. Light one and it burns for the rest of the run: it clears the fog round it, you see it from anywhere, and you wake up there after a death. So you draw your own map, one light at a time.

![Lamps you lit, seen through the fog](layout/lights.jpg)

**Not every light is a lamp.** Pale lights drift over the deep water. From far away they look almost the same. A lamp is warm and stands still. Kill the boss of a quarter and its false lights go out, so the marsh gets more honest as you win.

**The hill is in the middle, under water.** At the start only the hawthorn on its top stands out of the black water. Each great lamp lifts it a step. After any three it stands up, and its four doors open.

![The hill has risen](layout/hill.jpg)

**Want to see it all?** Climb the Leaning Tower. Its stair ends above the fog, and every light you lit burns below you.

![The view from the tower](layout/tower.jpg)

## Try it

- **On Windows:** run `Walk the Marsh.cmd`, pick a class and where to begin.
- **Without the script:** `godot --path . res://prototypes/wispmire/marsh.tscn -- --autotest=marsh --first-person --class=barrow_knight`. Add `--at=ring` to begin beside Old Lanthorn, `--at=king` for Fiachra, `--at=gallop` for Dorcha, `--at=tower`, or `--at=hill` with three lights already burning.
- **Use:** the interact key lights a lamp.

## The four quarters

| Quarter | Ground | Who lives there | Boss |
| --- | --- | --- | --- |
| South-west, the Reeds | Timber paths and causeways | Wisps and bog bodies | Old Lanthorn, built |
| North-west, the Turf Cuttings | Deep cuts with walls of peat, and ways under the bog through the roots of a drowned wood | Turf-cutters, keeners | Fiachra, built |
| South-east, the Ford | Knee-deep water, washing lines, an eel weir, a village on posts | Keeners, drowned rowers | The Washer at the Ford, [designed](bosses.md) |
| North-east, the Gallop | Wide shallow water, the bones of a great elk, standing stones | Courtiers, thornknights, rowers | Dorcha, the Black Mare, [built, rough](dorcha.md) |

**Places to remember:** the Last Ferry (you arrive), Liar's Cross (its signposts disagree), the Fairy Ring (safe), the Crannog (a village on posts), the Names (stones with stolen names), the Great Elk, the Leaning Tower, Heron Stand (no enemies).

**Who it helps.** The old rule stays: peat grounds lightning, stone doesn't, and the fog favours close fighters. Now it is a choice. A Stormcaller can plan a way along the pale stone causeways. A Knight can take the cuttings.

## Rules

- **OM1 No only way.** GIVEN any one path is closed, THEN you can still reach every place.
- **OM2 Any boss first.** GIVEN the ferry, WHEN you walk to one of the four bosses, THEN you never have to pass another boss, and each room has at least two ways in.
- **OM3 Ways keep apart.** Two paths that don't meet are far enough apart that you can't step across by accident.
- **OM4 Gentle slopes.** No path is steeper than 30%.
- **OM5 The next lamp is never far.** No path between two places is longer than 115 m.
- **OM6 Lamps.** WHEN you light a dead lamp, THEN it holds the fog back, is seen from anywhere, and is where you wake up after a death. Whoever you were fighting waits again. A boss's great lamp lights only when that boss falls.
- **OM7 The bog takes you.** GIVEN you stand off the path in the deep bog, WHEN 1.4 seconds pass, THEN you are back where you went in and lose 8% of your health.
- **OM8 The hill.** GIVEN any three great lamps burn, THEN the hill stands up and all four doors open. Before that, all four are shut. The hidden boss counts too, as in Glassmere.

Numbers: `prototypes/wispmire/marsh_numbers.tres`. OM1 to OM5 are checked each time the map is drawn (`python3 tools/wispmire_map.py`). The game checks the rest, and walks all the ways: `bash tests/check.sh marsh`.

## A living marsh

Glassmere's rule holds here too: nothing stands in a line waiting for you. **Built:** 13 packs and one patrol, the Queen's Watch, which walks round the black water. **Ideas, not built:**

- **Frogs tell you where it's safe.** They croak round quiet places and fall silent near enemies. You can hear a pack before the fog shows it.
- **Herons** stand only where nobody hunts. When they fly up, something is coming.
- **Packs do something.** Turf-cutters cut, keeners hang up shrouds, rowers drag a boat, courtiers read the stones for a name to steal.
- **Eels** pull at anyone who stands still in the shallows for too long.
- **The Crannog** has people in it, the last who didn't trade their names. They know which lights lie.

## What is rough or missing

- The Washer is not built. A stolen light waits in her room. Take it and it counts as that boss beaten.
- The hidden boss, the Lost Wake, loot, and a way in from Hawmoor are not in this version.
- One player only.
- All shapes are made by script. ChatGPT can replace them. The landmarks are listed in `prototypes/wispmire/marsh_dressing.gd`, one function each.
- **Not checked:** how it feels to walk, whether the dark is too dark on a real screen, and the frame rate on a real graphics card.

## Next steps

1. The owner walks it and says what is wrong.
2. Build the Washer. Dorcha is there: `Fight Dorcha.cmd`.
3. The living marsh, then the hidden boss.
4. Put it behind the portal in Hawmoor in place of the corridor, with loot and up to five players.
