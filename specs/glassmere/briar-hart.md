# The Briar Hart, a rough fight you can play

> 2027-01-02. **[Owner]** "The deer one interests me the most." So this is the first Glassmere boss that is more than an hourglass. The idea is from [bosses.md](bosses.md), number 11. Every rule and number here is a **[Guess]** until the owner has played it.

## What the player gets

A white stag as tall as a house door and a half, with a young tree growing out of its broken antler. Its charges grow thorn walls, so your own steps draw the maze. First the walls are in your way. Then they are the only thing that stuns it. At the end they are the only thing between you and its roar.

## Try it

- **On Windows:** run `Fight the Briar Hart.cmd` and pick a class. You start just outside its clearing, with the four-spell bar.
- **Without the script:** `godot --path . res://prototypes/glassmere/glassmere.tscn -- --autotest=glassmere --at=hart --four-spells --first-person --class=ogham_seer`. Leave out `--four-spells` for the twelve keys.

If you die, you stand up outside after 3 seconds and it grazes again.

## Rules

- **BH1 The start.** GIVEN it grazes in the Rut, WHEN you come near, THEN it looks up, and a ring of thorns grows round the clearing until one of you falls.
- **BH2 The charge.** WHEN it lowers its head, THEN leaves jump along the line it will run. It follows you until the last half second. Step aside late. Where it ran, a wall grows, but never on top of you.
- **BH3 Walls.** They block the way and your sight. You can aim at them and break them, one piece at a time. Fire does three times the damage. Six runs is the most, and then the oldest withers.
- **BH4 Thorns.** Hiding against a wall is safe. Being thrown into one hurts.
- **BH5 The sweep.** Its antlers swing in front of it. Its head goes to one side first.
- **BH6 The kick.** Stay behind it for 3 seconds and it kicks you away.
- **BH7 Lost in the briars (65 to 30%).** It vanishes into the ring. You can't aim at it. You hear its hooves and see leaves shake where it walks. At least four walls stand when this starts.
- **BH8 The ambush.** The leaves boil in one place, two eyes light up, and it comes straight at you. GIVEN a wall stands in its way, THEN it breaks the wall, is stunned for 4 seconds and takes 30% more damage. Otherwise step aside. After that it fights in the open for a while, and hides again.
- **BH9 The ring closes.** Once, at 45%, the thorns come 5 m closer.
- **BH10 The last part (30 to 0%).** It comes back, and every wall blooms white and dries out. No new ones grow.
- **BH11 The Stags' Roar.** It rears up for 3 seconds. Stand behind a wall: the wall breaks and you are safe. In the open it takes about half your health. The line under its name counts the walls you have left.
- **BH12 It turns round.** In the last part it runs back along the same line. Don't step back into it.
- **BH13 Its Hour.** When it falls it leaves an hourglass. Take it, and it counts as one of the three bosses that open the lake (LF27).
- **BH14 After a death** everything is as it was: full health, no walls, and you stand outside.
- **Feat, Good Hedges:** win with five walls still standing. It only says so for now.

Numbers: `data/dungeons/glassmere/bosses/briar_hart.tres`.

## What is different from bosses.md

| There | Here, and why |
| --- | --- |
| 190,000 health | 130,000. One player with 190,000 took far too long |
| It walks behind the walls | It walks in the outer ring, where a 3 m stag can really hide |
| Gaps you burn are your windows | Left out. A wall between you and it is enough to plan with |

## First measurements

A test player that steps aside, hides and uses a simple rotation, with the twelve keys and the best gear. It isn't a person, so this only shows that the fight can be won.

| Class | Won after | Deaths before that |
| --- | --- | --- |
| Barrow Knight | 3:57 | 0 |
| Stormcaller | 2:50 | 1 |
| Ogham Seer | 8:13 | 0. Too long, and partly the test player: it walks round walls slowly |
| Wreck Captain, Grief Binder | not measured | the test player can't play them |

Not checked: starting gear, and whether you can read its moves at a real frame rate.

## Still rough

- One player only. The rules know parties (the ambush picks whoever stands alone), but friends' machines don't see the walls yet.
- The stag is the forest's own stag, painted white and dressed by script. ChatGPT can replace it: `scripts/models/hart_model.gd` lists every move it needs.
- No music and no loot.

## Where it is

The fight: `scripts/bosses/briar_hart.gd`. A wall: `scripts/dungeon/glassmere/briar_wall.gd`. Its body: `scripts/models/hart_model.gd`. Its place in the forest: `prototypes/glassmere/fights.gd`. Sounds, all our own: `tools/audio/hart_sounds.py`. Tests: `briar-hart` and `glassmere-life` in `tests/check.sh`. To watch a test player fight: `--autotest=briar_hart --fight --class=barrow_knight` in `tests/boss_room.tscn`.
