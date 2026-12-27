# How we build: tools, checks and rules

This page explains the toolkit around the game. The rules themselves are in `CLAUDE.md`.

## The three parts

- **Wyrdmark's own rules**: `CLAUDE.md` and `specs/`. They decide what gets built, and they win every disagreement.
- **[pstack](https://github.com/cursor/plugins/tree/main/pstack)** (Lauren Tan, MIT licence): 24 engineering principles. Used while building.
- **[gstack](https://github.com/garrytan/gstack)** (Garry Tan, MIT licence): question lists for ideas, plans and reviews. Used before and after building.

The skill `.claude/skills/wyrdmark-workflow` joins them: one tool per stage, so they don't compete. A **skill** is a page of instructions Claude reads when it fits the task. The skills in this repo work everywhere, including cloud sessions. The two plugins are extras for your PC.

## Set up your PC (optional)

1. Open Claude Code in the repo folder and choose to trust the folder.
2. **pstack:** type `/plugin marketplace add cursor/plugins`, then `/plugin install pstack@cursor-plugins`. Its skills then start with `/pstack:`.
3. **gstack:** type `/plugin marketplace add garrytan/gstack`, then `/plugin install gstack@gstack`, then `/gstack:gstack-setup`. It needs Git and [Bun](https://bun.sh). It isn't turned on in this repo because its setup changes Claude Code's settings for **all** your projects.

These commands come from each project's own instructions. They haven't been tried with this repo yet.

**Cost.** Many skills in both start several AI helpers at once, which uses up your plan faster. Start with one skill, such as `/office-hours` for a new idea, and see if it helps. gstack's own notes say today's version hasn't been measured, and that older versions mostly tied with plain Claude.

## Checks

`bash tests/check.sh` runs everything: unit tests, the self-playing tests and online co-op. GitHub runs the same file on every pull request.

## What enforces each rule

A rule that nothing checks gets broken sooner or later. When the same mistake happens twice, move its rule up this table.

| Rule | What enforces it |
| --- | --- |
| Tests must pass before merging | GitHub check **Checks** (it can't block a merge until you turn on branch protection, see below) |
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
| Spec first, requirement IDs in commits | Review only |
| Class identity rules I1 to I13 | Review only, a judgment call |

## Suggested next steps

1. **Set `main` as the default branch.** GitHub, Settings, General, Default branch. It still points to an old version of the game, so fresh downloads get that one.
2. **Block merges when checks fail.** GitHub, Settings, Branches, add a rule for `main`, tick "Require status checks to pass" and pick `checks`. Do this after the first pull request with this check has run.
3. **Let Godot enforce typed code.** Set `debug/gdscript/warnings/untyped_declaration` to Error. About 110 lines need a type first, nearly all loop variables. Do it when no other pull requests are open, because it touches many files.
4. **Split the biggest files** when you next work in them, not as a project of its own.
5. **Copy the shared-object pattern for new bosses.** Saltgrave's bosses now work for every player online. Rule 10 in `specs/online-coop/spec.md` says how.
