---
name: wyrdmark-workflow
description: How work goes from idea to pull request in the Wyrdmark repo, and which tool (specs, pstack, gstack) to use at each stage. Use before starting any feature, fix, refactor or design change in this repo.
---

# Wyrdmark workflow

`CLAUDE.md` and `specs/` always win. pstack gives the engineering principles and gstack gives the idea and review questions. Neither replaces a Wyrdmark rule.

## One tool per stage

| Stage | Do this | If the plugin is installed |
| --- | --- | --- |
| 1. Idea is vague | Ask who enjoys it, what the smallest fun version is, and what it replaces. Put the answers in the spec's Overview. | gstack `/office-hours` |
| 2. Spec | Write or change `specs/<feature>/spec.md` (rules in `CLAUDE.md`). | None. The spec is ours. |
| 3. Plan a big change (new system, co-op, saves) | Name the data shape first. List what co-op, saves, the 3 classes and party size do to it. | gstack `/plan-eng-review` |
| 4. Build one task | Read [principles.md](principles.md) and use the ones that fit. | pstack `/pstack:poteto-mode` |
| 5. Prove it | Use the `verify-wyrdmark` skill. | None. The checks are ours. |
| 6. Review the diff | Look for broken requirements, co-op differences (host or friend), and numbers in scripts. | gstack `/review` |
| 7. Pull request | Follow `CLAUDE.md`. Say which requirement IDs it covers and what you ran. | None. Don't use `/gstack-ship`: it edits a VERSION file and a changelog we don't have. |
| 8. Same mistake twice | Make it impossible: one owner, then a type, then a check. Write a rule last. Update the table in `docs/engineering.md`. | pstack `/pstack:correct` |

Small fixes start at stage 4. If a fix changes behaviour a spec describes, start at 2.

## Where the toolkits disagree with us

- **Where plans go.** gstack and pstack save plans in their own folders. Copy the decisions into the spec or `docs/decisions.md`, or the next session won't see them.
- **Helpers cost money.** Many skills in both start several AI helpers at once. Work in one session unless the owner asks for more.
- **Asking or deciding.** Decide anything that can be undone, and mark it **[Guess]** or add it to `docs/ASSUMPTIONS.md`. Ask about the game's direction.
- **Plain language** (`CLAUDE.md`) beats either toolkit's writing style.

A plugin may be missing, and always is in cloud sessions. Then do the middle column. Don't install anything to continue.
