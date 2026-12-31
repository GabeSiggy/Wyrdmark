# Wyrdmark project guidance

Use the latest owner direction and [current decisions](docs/decisions.md) to resolve stale project instructions. Read [AGENTS.md](AGENTS.md) for branch, review and asset rules.

**Shared handoffs:** Every helper follows [the GitHub handoff protocol](docs/handover/protocol.md) in addition to the rules below. Check live branches and pull requests before starting; checkpoint on the feature branch throughout work. A handoff never replaces a feature spec or grants permission to merge.

## What the game is

- Wyrdmark is a first-person class action game with a hub, hand-built dungeons, gear progression and one to five players. The original [vision](docs/vision.md) is historical.
- The world is a dark Celtic fairy tale, "The Hollow Courts": courts under the hills grant power for a vow, and each dungeon is a court whose ruler broke one. Swearing vows (called runes in older specs and code) is the core magic. No Viking shapes, Norse letters or new uses of the word "rune" in anything a player sees. Names, letters and looks: `specs/hollow-courts/spec.md`.
- Class identity comes from play style. Encourage defensive, support and damage builds without mandatory party roles. Test ranged weapons and abilities against large bosses, meaningful melee openings and crowd control. Preserve existing saves, comparison controls and third-person support.
- The original three classes and single dungeon describe an earlier milestone. Inspect the actual class data and scenes in the target branch. Keep new experiments opt-in until reviewed.
- Naming: there will be many classes and dungeons. Only a dungeon's own loot, materials and enchants carry its theme. Shared systems, classes, abilities and materials get world-wide names.
- Environments favour and hinder builds: each dungeon's terrain and hazards should help some classes, elements and set bonuses and hurt others (Saltgrave's water Soaks targets for lightning and douses fire stacks). Think about this whenever you design a new class, set bonus or dungeon.
- Class and spec identity: every class and every spec has its own reason to exist and its own identity. Classes don't have to be equals, share the same tools or synergize. Group buffs are owned by a class, optional, and may only help some classes (WoW's Battle Shout is useless to a Mage). New classes and specs need an identity card first. Rules: `specs/class-identity/spec.md`.
- Record new owner decisions in `docs/decisions.md`. If an older rule conflicts, identify the affected feature and update the rule or spec, preserving its history.

## How work happens (Spec Driven Development)

1. Scale planning to risk. For new mechanics write a brief player outcome, acceptance test and assumptions in the relevant spec. A fix or small art addition can extend an existing requirement. Prototypes can gather evidence before a design is final. Preserve class identity and document changes to shared systems.
2. Continue through related implementation, tests, iteration and handoff. Cite existing requirement IDs where applicable. Use separate review branches for independent changes. A checkpoint does not end an assignment.
3. **Numbers are data.** Damage, timers, odds and scaling go in `data/*.tres` resources, never hard-coded in scripts. Specs say a number exists; data says what it is.
4. **Guesses are visible.** Anything decided without the owner is marked **[Guess]** in a spec or added to `docs/ASSUMPTIONS.md` with where it lives in the code.
5. **Specs win.** If code and spec disagree, either fix the code or propose a spec change in the same PR. Never let them drift silently.

## Tools

- Use [workflow](.claude/skills/wyrdmark-workflow/SKILL.md) and the [reuse guide](docs/tool-reuse.md). Select relevant tools by capability. Record the comparison and result in the PR.
- Prove changes with the `verify-wyrdmark` skill.
- When the same mistake happens twice, add a check for it and update the rule table in `docs/engineering.md`.

## Code rules

- Engine: Godot 4.8, typed GDScript (`var x: int`, `-> void`). No C#.
- Target a gaming PC. Measure frame time, draws, memory and visual clarity on representative hardware. Preserve quality with culling, caching and LOD where evidence warrants it.
- One script per concept, `class_name` on reusable classes. Pure logic (Rune Slate, cooldowns, chains, loot) stays free of scene nodes so it can be unit tested in `tests/unit_tests.gd` (`tests/run_tests.gd` runs it).
- Enemy and boss numbers scale through `Game.enemy_health_scale()` and `Game.enemy_damage_scale()` (party size and Hard mode). Boss numbers that change by party size go in the boss `.tres` `variants` map.
- Solo safety rule: a death reversed by a life-saving proc never fails a solo encounter.
- A fact about a class (role, colours, hints) goes in `data/classes/*.tres`, read through `ClassData`. No per-class lists in other scripts.
- Save files go through `SaveFile` (`specs/save-files/spec.md`). Tests never touch real saves.
- Run targeted checks while working. Open a draft at the first meaningful checkpoint, including pending work. Require the full `bash tests/check.sh` pass locally or in CI on the candidate before merging. Record untested platforms and any manual review still needed. The owner controls merges.

## Writing style for docs and PRs

Plain language for a learner. Short sentences, no jargon without a one-line explanation, and say what to click or type.
