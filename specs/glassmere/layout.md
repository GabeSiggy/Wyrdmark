# Glassmere: the layout

The map as it stands in the rough version. All sizes are in metres, and a player is 1.8 m tall. The ideas behind it are in [spec.md](spec.md). Sizes are **[Guess]**.

![The forest](layout/map-1-forest.jpg)

![The forest above](layout/map-2-sky.jpg)

## How it works

- **The empty lake is the middle.** You see it again and again between the trunks, and you can't get down until three bosses are dead. It tells you which way is in.
- **Rings and spokes, all bent.** There is a ring of places near the lake, one further out, and crooked ways between them. 31 places, 52 ways, 3.6 km in all. Nothing is a dead end.
- **No open field.** Between two paths stand earth banks, rock and roots, 4 to 10 m high, with trees on top. The widest places are the boss rooms and the lake.
- **Every way has a feel,** so you can say "we came up the creek".

| Way | Width | What it is like |
| --- | --- | --- |
| Leaf path | 6.5 | Deep leaves, roots across the ground. The easiest to fight on |
| Sunken lane | 5 | Worn 8 m down between banks. You see only a strip of the upper forest |
| Creek bed | 6 | Knee-deep, and the water doesn't move. Your steps are the only ripples. Soaks you and enemies |
| Cave | 5.5 | Dark, about 6.5 m high. No sky, so no map. Lamps hang further apart the deeper you go |
| Thorn lane | 5.5 | Briars on both sides. Touching them hurts until the Hart is dead |
| Ridge | 6 | High and open. The best view, and gusts push you towards the edge until Nessa is dead |
| Lake shore | 5 | Half rings round the lake. The quick way round, and the most open |

## Heights

| Height | What |
| --- | --- |
| +150 | The ground of the forest above |
| +70 to +100 | The tips of its trees. They hang down 47 to 79 m |
| +26 to +44 | The tops of our own trees |
| +10 | The Vane, Nessa's hill |
| 0 | The Arch, most of the north |
| -2 to -5 | Hush, the mill, the creeks |
| -7 to -9 | The eastern caves |
| -9 | The lake floor |

The upper trees are 1.8 times as big as ours. That is what makes the place feel wrong: the reflection is larger than the thing it reflects.

## The places

| Place | Size across | What happens there |
| --- | --- | --- |
| **The Arch** | 22 | Start. Two thorn trunks that lean together. The sleeping queen is in view above the lake |
| Three Stones | 18 | First fork. Three standing stones. The moss grows on the wrong side |
| Bent Mile | 14 | Second fork. Milestones that count up, then down |
| Leaf Drift | 20 | Leaves to the waist. First pack of hounds |
| Thorn Walk | 16 | A tunnel of briars with gaps to slip through |
| **The Rut** | 44 | The Briar Hart. Trampled ground inside a ring of thorns |
| Stag Ford | 16 | Two creeks meet. The bones of other stags |
| Root Hall | 22 | A cave under one huge tree. Its roots are the pillars |
| The Hanging Fall | 22 | A waterfall that stopped in mid-air. You can walk behind it |
| **The Vane** | 42 | Nessa's bare hilltop, 10 m up, with an iron feather that turns |
| Falconer's House | 20 | Stone house, empty perches |
| The Listening Tree | 26 | One trunk, 13 m thick, that grows up into the other forest. A stair winds 46 m up to a platform above the treetops: the one place to study the whole sky map |
| The Split Wall | 16 | An estate wall, broken by a fallen tree that hasn't landed |
| **The Last Orchard** | 46 | The Orchardist. Walled, rows of trees, every apple half fallen |
| Cider House | 20 | Stone house, a press that drips upward |
| Hive Lane | 16 | Bees hang in the air. Walk into them and they wake |
| Burnt Row | 20 | One stone house left of a burnt row |
| **Ember Court** | 42 | The Hollow Kiln, in the charcoal burners' yard |
| Ash Gallery | 22 | Cave. Ash falls and never lands |
| Blind Gallery | 18 | Cave, and the darkest. You find the way by the creek's sound |
| The Understone | 26 | The biggest cave. Four ways meet. A pool still reflects the real lake, with water in it |
| Washing Place | 18 | Creek with flat stones and frozen laundry |
| **Hush** | 40 | The village. Five stone houses. The Stilled stand in the street, and the daughter sits at her table |
| Dry Mill | 20 | Stone house, a wheel stopped in the middle of a turn |
| Seven shores | 12 | Looks over the lake. Four have a jetty that leads down |
| **The Mere** | 92 at the rim, 68 flat | The queen. Cracked lake bed, old boats, and the other forest straight above |

## How far things are

Measured on foot by the game's own path finder, from the Arch, by the shortest way.

| To | Metres |
| --- | --- |
| Hush | 166 |
| The Briar Hart | 185 |
| The lake, once it is open | 252 |
| Nessa | 343 |
| The Hollow Kiln | 370 |
| The Last Orchardist | 423 |

Neighbours in the ring are 160 to 205 m apart. The Hart and the Kiln are furthest from each other, 465 m.

## The houses, and the secret

There are nine stone houses: five in Hush, and the Falconer's House, Cider House, Burnt Row and Dry Mill. One of them hides the Widow's cellar, and it changes every run. The clues are ChatGPT's and need no text:

- Leaves blow in through the windows of every house. In the right one, a single copper leaf hangs still on a thread.
- Every so often, something taps three times under the floor.
- Pull the shuttle of the ruined loom, and the hearthstone slides aside.

The cellar is 26 m across and 8 m high, under the house, with its own short tunnel out. In the rough version the houses are there, and a stand-in light at Burnt Row takes you down into the cellar.

## Walk through it yourself

With Godot 4.8, from the project folder:

    godot --path . res://prototypes/glassmere/glassmere.tscn -- --autotest=glassmere

Add `--at=hush` to start somewhere else. The names are the short ones in `tools/glassmere_map.py`, such as `hart`, `kiln`, `under` or `tree`. The six kinds of enemy fight and the animals live there (`living-forest.md`). The Briar Hart in the Rut is a real fight (`briar-hart.md`): run `Fight the Briar Hart.cmd`, or start with `--at=hart`. So is Nessa of the Gale on the Vane (`nessa.md`): `Fight Nessa of the Gale.cmd`, or `--at=nessa`. And so is the Last Orchardist (`orchardist.md`): `Fight the Last Orchardist.cmd`, or `--at=orchard`. And the Hollow Kiln (`kiln.md`): `Fight the Hollow Kiln.cmd`, or `--at=kiln`. And the Widow in the cellar (`widow.md`): `Fight the Widow.cmd`, or `--at=widow`. Each of the five leaves a glowing hourglass when it falls: take it and that boss counts as dead. After any three the queen looks at you. Then walk down a jetty onto the lake, and her fight begins. And Queen Aerona on the Mere (`queen.md`): `Fight Queen Aerona.cmd`, or `--at=queen`, which starts as if three bosses were beaten.

| | |
| --- | --- |
| ![The Arch](layout/rough-1-arch.jpg) The Arch | ![A sunken lane](layout/rough-2-lane.jpg) A sunken lane |
| ![A creek](layout/rough-5-creek.jpg) A creek bed | ![Hush](layout/rough-4-hush.jpg) Two houses in Hush |
| ![The lake floor](layout/rough-3-look-up.jpg) Looking up from the lake: her reflection | ![The queen](layout/rough-7-queen.jpg) The queen is 20 m tall |

**Change the map:** edit the two lists at the top of `tools/glassmere_map.py` and run `python tools/glassmere_map.py`. It checks GM1 to GM5, draws both maps and updates the rough version. Then walk every path by machine:

    godot --headless --path . res://prototypes/glassmere/glassmere.tscn -- --autotest=glassmere --check

It ends with `glassmere: ALL GOOD`.

## Film the walk

[walkthrough.md](walkthrough.md) tells the whole dungeon place by place, in the order of the film. To film it again after a change:

    godot --path . --fixed-fps 24 --resolution 1280x720 res://prototypes/glassmere/glassmere.tscn -- --autotest=glassmere --film=FOLDER
    python tools/glassmere_film.py FOLDER glassmere-walkthrough.mp4

The first line saves every picture, the second adds names and the small map and needs ffmpeg. The route is the list at the top of `prototypes/glassmere/walk_film.gd`.

## Known rough spots

- Banks are smooth hills with stones, ferns and roots on them. The real level needs proper rock faces.
- The stair on the Listening Tree can be seen but not climbed.
- The cellar is built far below the map and has no way in. The film cuts to it.
- Thorns don't hurt, bees don't wake, and nothing reacts to you yet.
- Frame rate on a real graphics card has not been measured.
