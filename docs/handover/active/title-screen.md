# Handoff: title screen and character screen

- **Status:** REVIEW
- **Updated:** 2027-01-02
- **Topic and spec / requirements:** [title screen](../../../specs/title-screen/spec.md) T1 to T10, [character select](../../../specs/character-select/spec.md) CH1, CH4, CH10 to CH12
- **Branch:** `claude/project-thread-bu9mxo`
- **Base / dependencies:** `main` at 56ab11e, no other pull request needed
- **Prior local state:** CLEAN

## Owner brief and decisions

- Requested outcome: the character selection and login screens should feel "truly INSANELY EPIC".
- [Guess] items: A404 to A407 in `docs/ASSUMPTIONS.md`.

## Completed

- Title, flight, character select and creation are one place with one menu style. Each class has its own colours, air, mark, line and moves.
- New art and sound come from scripts in this repo, see `assets/stage/SOURCES.md`. Pictures: `art/title-screen/`.
- Look at it: start the game, or `tests/autotest_title_pictures.gd` for pictures and film frames (commands at its top).

## Tests

| Check | State | Evidence |
| --- | --- | --- |
| `bash tests/check.sh title characters cosmetics unit` | PASS | Linux, without a window |
| Full `bash tests/check.sh` | see the pull request's checks | GitHub |
| Frame rate on a real graphics card | NOT RUN | only a software renderer was available |
| How the music sounds | NOT RUN | made and measured by script, nobody has listened |

## In progress, risks or missing files

- The lake mirror draws the far scenery a second time. If it is too heavy, Graphics on Low turns it off (T10).
- `data/scenery/character_stage.tres` is no longer used. It was left in place.
- The older music request (prompt 10) may bring a music system. `scripts/ui/title_music.gd` is small and can be replaced by it.
- New character models drop in by themselves. Check their feet and hats against the picture positions.

## Resume here

1. Play the opening on a real graphics card with sound.
2. Adjust numbers in `data/scenery/vow_lake.tres` and `data/stage/`.
