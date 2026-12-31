# How we build: tools, checks and rules

This page explains the toolkit around the game. The rules themselves are in `CLAUDE.md`.

## Choose tools for the work

Follow [current decisions](decisions.md) and [the reuse guide](tool-reuse.md). The repo includes a [workflow](../.claude/skills/wyrdmark-workflow/SKILL.md), [verification guide](../.claude/skills/verify-wyrdmark/SKILL.md) and [reuse process](../.agents/skills/wyrdmark-reuse/SKILL.md). Read them directly when automatic discovery is unavailable. Use [pstack](https://github.com/cursor/plugins/tree/main/pstack) and [gstack](https://github.com/garrytan/gstack) as optional engineering and review aids when available. Keep conclusions in the repo.

## Checks

`bash tests/check.sh` runs everything: unit tests, the self-playing tests and online co-op. GitHub runs the same file on every pull request.

## What enforces each rule

A rule that nothing checks gets broken sooner or later. When the same mistake happens twice, move its rule up this table.

| Rule | What enforces it |
| --- | --- |
| Tests must pass before merging | GitHub check **Checks** on the candidate commit |
| A script error fails the test, even if the test finishes | `tests/check.sh` and `tests/run_tests.gd` |
| A picture, model or sound that is missing fails the test | `tests/check.sh` ("Resource file not found") |
| Every unit test runs | Found by name in `tests/unit_tests.gd`, no list to forget |
| Boss numbers live in data files | Unit test: scripts and boss files must match. It can't spot a new number typed into a script, so look for those in review |
| Facts about a class live in its data file | One owner: `ClassData` |
| Saves survive crashes, tests never touch them | One owner: `SaveFile`, with unit tests (SF1 to SF4) |
| No old words (rune, Runewick, Norse names) on screen | Unit test `test_hc1_no_old_words_on_screen` |
| Items keep their saved name when renamed | One owner: `ShownNames`, with unit tests (HC3, HC4) |
| Each assumption has its own number | Unit test on `docs/ASSUMPTIONS.md` |
| Numbers live in data files (everything else) | Review only |
| Typed GDScript | Review only, for now (see below) |
| Relevant spec and acceptance checks in the review | Review only |
| Class identity rules I1 to I13 | Review only, a judgment call |

## Follow-ups

Keep branch protection under owner control. Prefer typed GDScript in touched code. Split large scripts where the feature benefits. Reuse the shared-object approach in rule 10 of `specs/online-coop/spec.md` for online bosses.
