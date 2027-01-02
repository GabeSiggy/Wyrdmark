# The Last Orchardist, a rough fight you can play

> 2027-01-02. **[Owner]** "move onto the next boss after you are done with that one please! i suggest the orchard boss". The idea is from [bosses.md](bosses.md), number 14. Every rule and number here is a **[Guess]** until the owner has played it.

## What the player gets

A quiet keeper, 3.5 m tall, with a face of pale bark without a mouth, shears as long as a man, and the orchard's clock on their chest. Their blows don't land. They hang in the air, and when the clock chimes they all land at once. They always cut where **you** stand, so you choose where the danger will be.

## Try it

- **On Windows:** run `Fight the Last Orchardist.cmd` and pick a class. You start outside an orchard gate, with the four-spell bar.
- **Without the script:** `godot --path . res://prototypes/glassmere/glassmere.tscn -- --autotest=glassmere --at=orchard --four-spells --first-person --class=ogham_seer`. Leave out `--four-spells` for the twelve keys.

If you die, you stand up outside after 3 seconds and the orchard is as it was.

## Rules

- **LO1 The start.** Eight apple trees in two rows. WHEN you come near, THEN the gates close and the fight begins. Their shears hit in front of them, every 2.4 seconds.
- **LO2 Hanging cuts.** Every 6 to 9 seconds they cut through the spot you stand on. It doesn't hurt. A pale line stays in the air: one time straight ahead (blades over the head), the next time a wide arc (blades out to the side). Three at most in phase 1, four later. In phase 1 the lines stay visible. After that they fade after 3 seconds, and only three pale leaves keep hanging where the blades went.
- **LO3 The Chime.** Every 20 to 26 seconds the bell tolls three times. Then every cut lands, 2,600 each. Be where no line is.
- **LO4 Windfall (from 70%).** With every Chime all the apples fall, 1,500, on anyone without a roof.
- **LO5 A roof.** Two branches are marked with red thread. WHEN you cut one (3,000 health), THEN it hangs over a green ring beside its tree. Nobody in it is hit by apples. It lasts for one Chime. It doesn't stop a hanging cut, so lead them somewhere else first.
- **LO6 Grafting (from 70%).** A vine ties you to the nearest tree for 8 seconds: you can't go further than 6.5 m. Cut the vine to get free.
- **LO7 Pickers.** At 60% and 45% a stilt-walker climbs over the wall.
- **LO8 Stolen seconds (from 35%).** The clock stands still for 4 seconds and the colour goes out of the world. Only the two of you move. They are suddenly somewhere else, three times, and leave a cut each time. The Chime now rings at any time from 13 to 24 seconds.
- **LO9 Twelve strokes (once, at 15%).** Twelve cuts in 10 seconds. They land in the order they were made, one each half second. The next one turns gold. Walk in a circle while they cut, then follow one step behind.
- **LO10 After a death** everything is as it was.
- **LO11 In the forest.** They stand in the Last Orchard. Four wooden gates close during the fight. When they fall they leave an hourglass, which counts as one of the three bosses that open the lake (LF27).
- **Feat, Green Fingers:** no hanging cut ever hits you. It only says so for now.

Numbers: `data/dungeons/glassmere/bosses/orchardist.tres`.

## What is different from bosses.md

| There | Here, and why |
| --- | --- |
| Every cut is a line | Every second one is an arc, so you have two shapes to read and to place |
| A graft shares a tree's damage with you | It ties you to the tree. Alone, nobody else hits the tree, so nothing would happen |
| The Mark: others stand frozen | Alone you are always the marked one. So the boss uses the time to cut three times |
| Two Pickers each time | One when you are alone |
| 2,600 for each of the twelve strokes | 1,700, or two mistakes are the end |

## First measurements

A test player that stands beside the lines, cuts branches and vines, with the twelve keys and the best gear. It remembers every line, which a person won't. So this only shows that the fight can be won.

| Class | Won after | Deaths | Lowest health |
| --- | --- | --- | --- |
| Stormcaller | 3:10 | 0 | 45% |
| Barrow Knight | 4:42 | 0 | 17% |
| Ogham Seer | 4:49 | 0 | 85% |

The Wreck Captain and the Grief Binder are not measured: the test player can't play them. Not checked: starting gear, and how hard it is to remember the lines while you fight. That is the thing to find out by playing.

## Still rough

- One player only. Friends' machines don't see the cuts yet.
- The body, trees and gates are made by script. ChatGPT can replace them: `scripts/models/orchardist_model.gd` lists every move they need.
- No music and no loot.

## Where it is

The fight: `scripts/bosses/last_orchardist.gd`. Cuts, trees, branches and vines: `scripts/dungeon/glassmere/` (`hanging_cut.gd`, `apple_tree.gd`, `orchard_target.gd`). The body: `scripts/models/orchardist_model.gd`. Its place in the forest: `prototypes/glassmere/fights.gd`. Sounds, all our own: `tools/audio/orchard_sounds.py`. Tests: `orchardist` and `glassmere-life` in `tests/check.sh`.
