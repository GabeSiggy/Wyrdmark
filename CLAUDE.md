# Wyrdmark: rules for every change (the constitution)

Read this before changing anything. It applies to people and AI assistants alike.

**Shared handoffs:** Every helper follows [the GitHub handoff protocol](docs/handover/protocol.md) in addition to the rules below. Check live branches and pull requests before starting; checkpoint on the feature branch throughout work. A handoff never replaces a feature spec or grants permission to merge.

## What the game is

- Wyrdmark is a small-group online action RPG in the spirit of Fellowship: short 1-to-5-player dungeons, a hub, and gear-driven difficulty. Full vision: `docs/vision.md`.
- The world is a dark Celtic fairy tale, "The Hollow Courts": courts under the hills grant power for a vow, and each dungeon is a court whose ruler broke one. Swearing vows (called runes in older specs and code) is the core magic. No Viking shapes, Norse letters or new uses of the word "rune" in anything a player sees. Names, letters and looks: `specs/hollow-courts/spec.md`.
- Class-based combat with an optimal rotation to master. Hybrid targeting: tab target or reticle, plus aimed abilities.
- v1 is one dungeon (Saltgrave Barrow), three classes (Barrow Knight, Ogham Seer, Stormcaller), solo first, then with friends (up to 5 players).
- Naming: there will be many classes and dungeons. Only a dungeon's own loot, materials and enchants carry its theme. Shared systems, classes, abilities and materials get world-wide names.
- Environments favour and hinder builds: each dungeon's terrain and hazards should help some classes, elements and set bonuses and hurt others (Saltgrave's water Soaks targets for lightning and douses fire stacks). Think about this whenever you design a new class, set bonus or dungeon.
- Class and spec identity: every class and every spec has its own reason to exist and its own identity. Classes don't have to be equals, share the same tools or synergize. Group buffs are owned by a class, optional, and may only help some classes (WoW's Battle Shout is useless to a Mage). New classes and specs need an identity card first. Rules: `specs/class-identity/spec.md`.
- Confirmed decisions live in `docs/decisions.md`. Don't re-argue them in code; change the decision first.

## How work happens (Spec Driven Development)

1. **Spec first.** Every feature has a spec under `specs/<feature>/` with requirements (GIVEN / WHEN / THEN, with IDs such as C4 or D12), design and tasks. No feature code without a spec. A spec that adds or changes a class, spec, party buff, set bonus, chase item or dungeon says which class identity rules (I1 to I13) it touches.
2. **One task at a time.** Implement a single task, name the requirement IDs it covers in the commit or PR, write or update tests for them, and stop.
3. **Numbers are data.** Damage, timers, odds and scaling go in `data/*.tres` resources, never hard-coded in scripts. Specs say a number exists; data says what it is.
4. **Guesses are visible.** Anything decided without the owner is marked **[Guess]** in a spec or added to `docs/ASSUMPTIONS.md` with where it lives in the code.
5. **Specs win.** If code and spec disagree, either fix the code or propose a spec change in the same PR. Never let them drift silently.

## Tools

- Follow the `wyrdmark-workflow` skill (`.claude/skills/`): one tool per stage, using pstack's principles and gstack's review questions. This file and the specs win over both.
- Prove changes with the `verify-wyrdmark` skill.
- When the same mistake happens twice, add a check for it and update the rule table in `docs/engineering.md`.

## Code rules

- Engine: Godot 4.8, typed GDScript (`var x: int`, `-> void`). No C#.
- Keep v1 runnable on a weak laptop: simple shapes, few lights, no heavy shaders.
- One script per concept, `class_name` on reusable classes. Pure logic (Rune Slate, cooldowns, chains, loot) stays free of scene nodes so it can be unit tested in `tests/unit_tests.gd` (`tests/run_tests.gd` runs it).
- Enemy and boss numbers scale through `Game.enemy_health_scale()` and `Game.enemy_damage_scale()` (party size and Hard mode). Boss numbers that change by party size go in the boss `.tres` `variants` map.
- Solo safety rule: a death reversed by a life-saving proc never fails a solo encounter.
- A fact about a class (role, colours, hints) goes in `data/classes/*.tres`, read through `ClassData`. No per-class lists in other scripts.
- Save files go through `SaveFile` (`specs/save-files/spec.md`). Tests never touch real saves.
- Before opening a PR: `bash tests/check.sh` must end with `ALL PASSED`. GitHub runs the same file.

## Writing style for docs and PRs

Plain language for a learner. Short sentences, no jargon without a one-line explanation, and say what to click or type.
