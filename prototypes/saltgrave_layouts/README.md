# Three rough shapes for a bigger Saltgrave

Gabriel, Dec 26, 2026: "lets work on making the dungeon portion itself way more robust. the straight line it is in now just feels super rigid.. lets suggest some changes to the dungeons length, sections, verticality and depth. as well as possible path of way more open." And: "the whole thing felt rigid with clear cut entry and exit and in a straight line.. i think its time we expand and add more."

These are **rough test places, not the game**. You can walk through them. Enemies are grey figures that show size and place only. Gabriel picks one; then the dungeon spec changes (`specs/saltgrave-barrow/spec.md`), and only then the dungeon is rebuilt.

| Layout | Idea | Size | Ways through |
| --- | --- | --- | --- |
| `well`: The Long Fall | A drowned tower. A stair winds down its inside to the sea floor, and Morrigh hangs halfway | 94 m wide, 58 m deep, 770 m on foot | One stair, 2 shortcuts, a loop round the rim, 2 crypts |
| `city`: The Sunken City | A round city below sea level, behind a wall that still holds the sea back. Harbour, market, rooftops, chapel, bell tower | 242 m across, 24 m from street to bell | 9, bosses 1 and 2 in any order |
| `both`: Down Through the City | The city first, then the well under the king's island | 242 m across, 41 m deep | 11, open first, one deep road last |

**Recommended [Guess]:** `both`. An open middle with one clear end gives freedom without getting lost.

## Three ways to get lost in it

Gabriel picked `both` on Dec 26, 2026, with a note: "Let's brainstorm how we can do C and B. I want the idea of C but the ability to get lost that B provides." So these are three changes to `both` (code in `layout_mixes.gd`). Gabriel hasn't chosen one yet.

| Layout | Where you get lost | Weak at |
| --- | --- | --- |
| `under`: C1, The Undercity | A maze of drains under the streets, on two levels, with four extra ways in and two back doors into the well. Blue lamps lead to the king, violet ones to side rooms | No sky down there |
| `crooked`: C2, The Crooked Streets | The city becomes a maze of alleys between tall houses | Tight for five players |
| `tide`: C3, The Turning Tide | The bell raises the sea. Low tide: the streets. High tide (`--tide=high`): roofs and bridges | The most rules, the hardest to build |

**Recommended [Guess]:** `under`. The city stays easy to read, and a wrong turn below still leads somewhere.

Not built: ringing the bell doesn't move the water yet, and deep water doesn't stop you.

## All three in one: the mega dungeon

Gabriel chose to use all three, one after the other, with more bosses (`specs/salt-court/spec.md`). `mega` joins them: down a drain on the beach, through the undercity, up the king's well into the streets, then over the roofs when the dam breaks.

- `--flood` lets the sea in a second after the start. `--tide=high` starts with the streets already under water.
- Figures with blue eyes are townsfolk going about their day. Orange eyes are enemies.
- Rough spots: the alleys are thinner than in `crooked`, because the roofs and boss places need room. The smugglers' tunnel isn't there yet. Deep water doesn't stop you.

## Try them

    godot --path . res://prototypes/saltgrave_layouts/layout.tscn -- --autotest=layouts --layout=both

`--layout=` takes `well`, `city`, `both`, `under`, `crooked`, `tide` or `mega`. `--marks` shows the ways through. Add `--headless --fixed-fps 60` before the two dashes and `--walk` after them to send the real character along every route. It prints which routes work and how long they are. `--chase` instead of `--walk` puts a real enemy at the end of every route and checks that it finds you at the start.

## Rules the layouts follow

- Fights happen on flat floors at least 11 m wide, because ground warnings are drawn flat. Stairs only join them. Exceptions: the fallen spans, the rooftops and the bell tower, which are meant to be narrow.
- The arrival beach, the drowned towers and the bell stay (`specs/hollow-courts/spec.md`).
- A landmark is always in sight: the king's island in the city, the light from above in the well.
- Not every pack must be fought [Guess]: a tally fills as you clear, and the king's door opens when it is full and both other bosses are dead.
- Wet and dry places on every way through, so the choice of route suits some classes more than others (rule I12).

## What the real rebuild has to change

1. `DungeonRun` knows where you are by how far along the line you are. It needs areas in any place and order, and a checkpoint per area.
2. Enemies used to walk straight at you. `WalkMap` (`scripts/core/walk_map.gd`, spec D57) now finds them a way round corners, up stairs and between floors. The rebuilt level has to call `WalkMap.make(...)` once its floors are in place.
3. The game puts a player back who falls below -15 m. That limit can now be set (`Player.rescue_below`). For enemies it follows the walk map's deepest floor.
4. The three bosses know their arena by two doors on the line.
5. Light and sky change along the line (`MoodPath`). Here they change with depth.
6. The six starting spots need new places on the sea wall, in the harbour and on the beach.
