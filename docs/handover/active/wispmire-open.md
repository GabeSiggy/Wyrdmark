# Handoff: Wispmire, the swamp

- **Status:** REVIEW
- **Updated:** 2027-01-02 20:55 UTC
- **Topic and spec / requirements:** [layout](../../../specs/wispmire-hollow/layout.md) (OM1 to OM9, AM1 to AM6), [new bosses](../../../specs/wispmire-hollow/bosses.md), [Dorcha](../../../specs/wispmire-hollow/dorcha.md) (DM1 to DM12)
- **Branch:** `claude/project-thread-vre76h`
- **Base / dependencies:** `main` at 56ab11e. Nothing else.
- **PR:** the draft that links this file
- **Last code/art checkpoint:** the commit that adds this file
- **Prior local state:** CLEAN

## Owner brief and decisions

- Requested outcome: bring the marsh dungeon to the level of the Salt Court and Glassmere.
- Confirmed choices: no copy of another dungeon's layout. One shallow swamp with trees, roots, marsh plants and fog that blocks far vision. Hidden alligators and fish that you don't see until they attack. Jump scares. Regular enemies as well (2027-01-02, they like the approach).
- [Guess]: the map itself, the lamps, the queen's vows, every number.
- Open questions: do the scares scare, are there too many enemies, and does Dorcha's ride feel good. That she was built first was Claude's choice.

## Completed and verified

- A swamp you can wade anywhere, 16 places, 446 tangles of roots and 600 trees, drawn from one file: `tools/wispmire_map.py` writes `specs/wispmire-hollow/layout/wispmire.json`, `prototypes/wispmire/marsh.gd` builds the land from it.
- Old Lanthorn, Fiachra and Síofra run in their new rooms with their own scripts unchanged.
- Hunters that hide under the water: `scripts/enemies/ambusher.gd`, with `mudjaw`, `blackpike` and `bog_riser` in `data/enemies/`.
- 27 ordinary groups and five wandering bands.
- Every place looked at from eye height and two or more faults fixed in each of five sections (table in layout.md). Same pictures again: `--view=at_ring` and the other `at_` views.
- Dorcha, the Black Mare, as a rough fight for one player: `Fight Dorcha.cmd`.
- To try it: `Walk the Marsh.cmd`, or the line in layout.md.
- Pictures again: the same scene with `--out=FOLDER`, and `--view=hill` for one. It needs a window.

## Tests

| Check | State (PASS / FAIL / RUNNING / NOT RUN) | Tested SHA / environment / evidence |
| --- | --- | --- |
| `bash tests/check.sh unit marsh dorcha hollow bog-moves` | PASS | This checkpoint's code, Linux without a window, 2027-01-02 |
| Full `bash tests/check.sh` | NOT RUN locally | GitHub runs it on the PR |
| Played by a person, on Windows, frame rate | NOT RUN | No such machine here |

## In progress, risks or missing files

- Not built: the Washer, the Ferryman, loot, more than one player, false alarms.
- The Wispmire you reach from Hawmoor is not touched.
- Work that must not be touched: loot and Marks for Wispmire are other workers' topics.
- Owner decision needed: the direction.

## Resume here

1. Read the owner's comments in the PR or the project.
2. Change the map in `tools/wispmire_map.py`, run it, and run `bash tests/check.sh marsh`.
3. Build the Washer in her room, where a `StolenLight` stands in now.
