# The Widow Under the Loom, a rough fight you can play

> 2027-01-02. The secret boss. **[Owner]** asked for one in the basement of an abandoned stone house (2026-12-27), and that she counts towards opening the lake. The idea is from [bosses.md](bosses.md), number 15. She was built after the Hollow Kiln as Claude's own pick **[Guess]**. Every rule and number here is a **[Guess]** until the owner has played it.

## What the player gets

A pale spider, 6 m across, in a cellar lit by candles. She was the village weaver, and the daughter's red winter cloak hangs half finished on her back. She races along threads, and each thread she leaves is one more place where you can't walk. Later she climbs into the rafters and you have to look up.

## Try it

- **On Windows:** run `Fight the Widow.cmd` and pick a class. You start at the foot of the cellar stairs, with the four-spell bar.
- **In the forest:** go to Burnt Row and use the blue light, "Go down into the cellar".
- **Without the script:** `godot --path . res://prototypes/glassmere/glassmere.tscn -- --autotest=glassmere --at=widow --four-spells --first-person --class=ogham_seer`. Leave out `--four-spells` for the twelve keys.

If you die, you stand up at the stairs after 3 seconds and she weaves again.

## Rules

- **WU1 The start.** She weaves by her two looms and eight candles. WHEN you come near, THEN the fight begins.
- **WU2 Bite.** Every 2.2 seconds, in front of her. Each bite adds a stack of poison, five at most. It fades when she hasn't bitten you for 5 seconds.
- **WU3 Trip line.** Every 9 to 14 seconds a thread tightens from wall to wall, through the spot you stand on. It hums and dust falls off it. After 1.6 seconds she races along it, 2,800. Step aside.
- **WU4 Her threads stay.** WHEN you touch one, THEN you are slowed for a moment, and she feels it and races again soon. Six at most. You can cut each one at the knot in its middle (1,400 health). Fire does three times the damage to them.
- **WU5 Cut it in time.** WHEN you cut the thread while it still hums, THEN she stumbles and stands still for 3.5 seconds.
- **WU6 The Last Stitch (at 65% and 40%).** She hangs from two silk knots and nothing reaches her. Every 5 seconds she stitches you to the floor if you stay in the circle. WHEN both knots are broken (3,500 health each), THEN she falls, lies there for 6 seconds and takes 30% more damage.
- **WU7 Spiderlings.** While she hangs they come down, two at a time, four at most. Small and weak.
- **WU8 The drop (from 65%).** Every 17 to 22 seconds she climbs up and follows you along the ceiling. Dust falls where she is. Then she stops and drops, 2,400.
- **WU9 Borrowed seconds (from 30%).** The colour goes out of the world and she stands still. Only threads creep over the floor, along four lanes. After 3.2 seconds the lanes snap shut, 3,400. One always goes through the spot where you stood, and there is always room between them.
- **WU10 The last candle (at 10%).** She pulls the cloak apart. Every 5 seconds a candle goes out and the cellar gets darker. After the eighth you die.
- **WU11 After a death** the threads are gone and the candles burn.
- **WU12 In the forest.** She is in the cellar under Burnt Row. You may leave by the stairs, and then the fight starts over next time. When she falls she leaves an hourglass, which counts as one of the three bosses that open the lake (LF27).
- **Feat, Not a Thread:** her silk never held you. It only says so for now.

Numbers: `data/dungeons/glassmere/bosses/widow.tres`.

## What is different from bosses.md

| There | Here, and why |
| --- | --- |
| The house changes every run | Always Burnt Row in the rough version. The clues aren't built yet |
| 4,000 health for a knot | 3,500, because you are alone |
| Phase 2 is the Last Stitch | Between the two times she also drops on you (WU8), so the rafters matter all through the phase |
| The leaf clasp, and the cloak in Hush | Not built |

## First measurements

A test player with the twelve keys and the best gear. It steps out of every red circle and lane, which a person won't always do.

| Class | Won after | Deaths | Lowest health |
| --- | --- | --- | --- |
| Stormcaller | 2:33 | 0 | 78% |
| Barrow Knight | 3:36 | 0 | 43% |
| Ogham Seer | 4:19 | 0 | 67% |

With 4 seconds for each candle the Seer once ran out of light with almost no health left on her, so it is 5 now. The first two rows are from before that change, which only helps the player. The Wreck Captain and the Grief Binder are not measured: the test player can't play them. Not checked: starting gear, and how well you can follow her on the ceiling in first person.

## Still rough

- One player only. Friends' machines don't see the threads yet.
- The body, looms and silk are made by script. ChatGPT can replace them: `scripts/models/widow_model.gd` lists every move they need. The cellar is ChatGPT's (`tools/creative/widow/grove.gd`), and her shape follows its trial.
- No music and no loot.

## Where it is

The fight: `scripts/bosses/widow_under_the_loom.gd`. Threads, knots and spiderlings: `scripts/dungeon/glassmere/` (`silk_thread.gd`, `orchard_target.gd`, `spiderling.gd`). The body: `scripts/models/widow_model.gd`. Its place in the forest: `prototypes/glassmere/fights.gd`. Sounds, all our own: `tools/audio/widow_sounds.py`. Tests: `widow` and `glassmere-life` in `tests/check.sh`.
