# Wyrdmark: rules for every change (the constitution)

Read this before changing anything. It applies to people and AI assistants alike.

## What the game is

- Wyrdmark is a small-group online action RPG in the spirit of Fellowship: short 1-to-3-player dungeons (v1), a hub, and gear-driven difficulty. Full vision: `docs/vision.md`.
- Carving runes is the world's core magic. Zones borrow Norse and Celtic flavour.
- Class-based combat with an optimal rotation to master. Hybrid targeting: tab target or reticle, plus aimed abilities.
- v1 is one dungeon (Saltgrave Barrow), three classes (Barrow Knight, Ogham Seer, Stormcaller), solo first, then 1 to 2 friends.
- Naming: there will be many classes and dungeons. Only a dungeon's own loot, materials and enchants carry its theme. Shared systems, classes, abilities and materials get world-wide names.
- Environments favour and hinder builds: each dungeon's terrain and hazards should help some classes, elements and set bonuses and hurt others (Saltgrave's water Soaks targets for lightning and douses fire stacks). Think about this whenever you design a new class, set bonus or dungeon.
- Confirmed decisions live in `docs/decisions.md`. Don't re-argue them in code; change the decision first.

## How work happens (Spec Driven Development)

1. **Spec first.** Every feature has a spec under `specs/<feature>/` with requirements (GIVEN / WHEN / THEN, with IDs such as C4 or D12), design and tasks. No feature code without a spec.
2. **One task at a time.** Implement a single task, name the requirement IDs it covers in the commit or PR, write or update tests for them, and stop.
3. **Numbers are data.** Damage, timers, odds and scaling go in `data/*.tres` resources, never hard-coded in scripts. Specs say a number exists; data says what it is.
4. **Guesses are visible.** Anything decided without the owner is marked **[Guess]** in a spec or added to `docs/ASSUMPTIONS.md` with where it lives in the code.
5. **Specs win.** If code and spec disagree, either fix the code or propose a spec change in the same PR. Never let them drift silently.

## Code rules

- Engine: Godot 4.8, typed GDScript (`var x: int`, `-> void`). No C#.
- Keep v1 runnable on a weak laptop: simple shapes, few lights, no heavy shaders.
- One script per concept, `class_name` on reusable classes. Pure logic (Rune Slate, cooldowns, chains, loot) stays free of scene nodes so it can be unit tested in `tests/unit_tests.gd` (`tests/run_tests.gd` runs it).
- Enemy and boss numbers scale through `Game.enemy_health_scale()` and `Game.enemy_damage_scale()` (party size and Hard mode). Boss numbers that change by party size go in the boss `.tres` `variants` map.
- Solo safety rule: a death reversed by a life-saving proc never fails a solo encounter.
- Before opening a PR: run `godot --headless --path . -s tests/run_tests.gd` (must exit 0) and, for dungeon changes, `godot --headless --path . res://scenes/saltgrave_barrow.tscn -- --autotest=dungeon`.

## Writing style for docs and PRs

Plain language for a learner. Short sentences, no jargon without a one-line explanation, and say what to click or type.
