# Handoff: Wispmire, opened up

- **Status:** REVIEW
- **Updated:** 2027-01-02 19:45 UTC
- **Topic and spec / requirements:** [layout](../../../specs/wispmire-hollow/layout.md) (OM1 to OM8), [new bosses](../../../specs/wispmire-hollow/bosses.md), [Dorcha](../../../specs/wispmire-hollow/dorcha.md) (DM1 to DM12)
- **Branch:** `claude/project-thread-vre76h`
- **Base / dependencies:** `main` at 56ab11e. Nothing else.
- **PR:** the draft that links this file
- **Last code/art checkpoint:** the commit that adds this file
- **Prior local state:** CLEAN

## Owner brief and decisions

- Requested outcome: bring the marsh dungeon to the level of the Salt Court and Glassmere.
- Confirmed choices: none yet. The map, the lamps, the sunken hill and the bosses are all [Guess].
- Open questions: is this the direction, and does Dorcha's ride feel good. That she was built first was Claude's choice.

## Completed and verified

- A rough open marsh with 28 places and 48 ways, drawn from one file: `tools/wispmire_map.py` writes `specs/wispmire-hollow/layout/wispmire.json`, `prototypes/wispmire/marsh.gd` builds the land from it.
- Old Lanthorn, Fiachra and Síofra run in their new rooms with their own scripts unchanged.
- Dorcha, the Black Mare, as a rough fight for one player: `Fight Dorcha.cmd`.
- To try it: `Walk the Marsh.cmd`, or the line in layout.md.
- Pictures again: the same scene with `--out=FOLDER`, and `--view=hill` for one. It needs a window.

## Tests

| Check | State (PASS / FAIL / RUNNING / NOT RUN) | Tested SHA / environment / evidence |
| --- | --- | --- |
| `bash tests/check.sh unit marsh dorcha` | PASS | This checkpoint's code, Linux without a window, 2027-01-02 |
| Full `bash tests/check.sh` | NOT RUN locally | GitHub runs it on the PR |
| Played by a person, on Windows, frame rate | NOT RUN | No such machine here |

## In progress, risks or missing files

- Not built: the Washer, the Ferryman, the Lost Wake, loot, more than one player, the living marsh.
- The Wispmire you reach from Hawmoor is not touched.
- Work that must not be touched: loot and Marks for Wispmire are other workers' topics.
- Owner decision needed: the direction.

## Resume here

1. Read the owner's comments in the PR or the project.
2. Change the map in `tools/wispmire_map.py`, run it, and run `bash tests/check.sh marsh`.
3. Build the Washer in her room, where a `StolenLight` stands in now.
