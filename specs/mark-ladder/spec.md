# Spec: the Mark ladder (difficulty tiers, timer and affixes)

Draft, 2026-12-20. Replaces Hard mode. \[Guess\] marks a call made without Gabriel. Every number here lives in `data/difficulty/marks.tres` and can be changed without code.

## Overview

Today Saltgrave Barrow has two settings: Normal and Hard. That gives one step of challenge, and then the dungeon is "done". This spec swaps Hard for a **ladder of numbered tiers**, like Mythic+ in WoW Retail and the difficulty leagues in Fellowship. Each tier is tougher than the last, a **par timer** rewards a clean, fast run with a higher tier, and **affixes** (extra rules that rotate every week) change how the same dungeon plays.

It is the cheapest way to get hundreds of hours out of one dungeon, and it suits a small team.

**Name.** A tier is called a **Mark**: "Saltgrave Barrow, Mark 4". The game is Wyrdmark, and a Mark is the dungeon's fate carved into an oathstone; each step up carves a deeper mark \[Guess\]. Mark is a shared, world-wide system name (naming rule in CLAUDE.md). Normal stays Normal.

**Goals**

- One dungeon stays fresh for many weeks.
- Timed runs reward clean play, not only gear.
- Affixes make builds matter: each affix should favour some classes and hinder others, just like dungeon environments do (design rule in CLAUDE.md).
- Leave clear hooks for the weekly goals work (a weekly cache that reads the hardest Mark cleared).

**In scope for v1:** Mark 1 to Mark 10, a par timer per dungeon, death time penalties, upgrades of +1 to +3, 2 weekly "focus" affixes and 4 rotating affixes, a stone in the Training Yard to pick your Mark, loot that grows with the Mark.

**Out of scope for v1:** Marks above 10 ("Eternal" endless scaling like Fellowship's), keys as items, leaderboards, a Mark for Wispmire Hollow (it gets one when it is built), group key rules.

## How it plays

1. In the Training Yard, walk to the **Mark Stone** next to the Saltgrave portal and press **E**. Each press raises the Mark by 1, up to the highest Mark you have unlocked, then wraps back to Mark 1. The portal's label shows the Mark you picked.
2. Walk into the portal. On entering, a banner shows the Mark, the par time and this week's affixes. The tracker (top right) shows a timer counting toward par.
3. Clear the dungeon. If you beat par, your Mark goes up by 1, 2 or 3 depending on how fast you were, and you unlock that Mark. If you run out of time you still finish and get your loot, but the Mark does not go up.

### Tiers

| Mark | Enemy health | Enemy damage | Affixes |
| --- | --- | --- | --- |
| Normal | party-size scaling only | party-size scaling only | none |
| 1 | +40% (old Hard) | +25% (old Hard) | none |
| 2 to 3 | ×1.10 more per Mark | ×1.08 more per Mark | 1 weekly focus affix |
| 4 to 6 | same growth | same growth | focus + 1 rotating affix |
| 7 to 10 | same growth | same growth | focus + 2 rotating affixes |

All numbers are \[Guess\]. Growth compounds: Mark 5 health is 1.40 × 1.10⁴ ≈ 2.05× Normal. Party-size scaling still applies on top, through `Game.enemy_health_scale()` and `Game.enemy_damage_scale()`.

Mark 1 is unlocked from the start while we are testing (the same rule Hard had). Every Mark above that unlocks by timing the Mark below it (or by an upgrade that jumps past it).

### Par timer

| Dungeon | Par time | Death penalty |
| --- | --- | --- |
| Saltgrave Barrow | 25:00 \[Guess\], plus the extra time of your starting spot (1 to 7 minutes, dungeon spec D47) | +10s per death \[Guess\] |

The par timer starts when the run starts, like the clear timer. Each death adds the penalty to the clock. The Low Tide feat (20 minutes, no deaths) stays as it is: it is a harder, separate goal.

| Finish time (with penalties) | Upgrade |
| --- | --- |
| Under 60% of par (15:00) | +3 |
| Under 80% of par (20:00) | +2 |
| Under par (25:00) | +1 |
| Over par | +0, no change \[Guess: Mythic+ lowers the key by 1; we don't, so friends never lose progress\] |

The admin panel (`specs/admin-panel`: god mode, damage, skipping and more) makes a run **untimed**: it can't upgrade, same as Low Tide.

### Affixes

Affixes are extra rules. Each week has one **focus** affix (Mark 2+) and a pair of **rotating** affixes (one at Mark 4+, both at Mark 7+). The week changes every Tuesday at 00:00 UTC \[Guess, WoW's reset day in the Americas\]. The schedule is a fixed list in the data file that loops.

**Focus affixes** (they alternate week to week)

| Affix | Rule | Who it favours | Who it hurts |
| --- | --- | --- | --- |
| Hardened | Trash has +20% health and deals +30% damage | Boss-focused single-target builds | AoE builds that rely on fast packs, and healers on big pulls |
| Crowned | Bosses have +30% health and deal +15% damage | Pack-clearing AoE builds | Single-target builds, tanks on boss hits |

**Rotating affixes**

| Affix | Rule | Who it favours | Who it hurts |
| --- | --- | --- | --- |
| Rallying | When a trash enemy dies, every other trash enemy within 10m heals 15% of its max health (bosses never heal from it) | Even, spread AoE (Stormcaller arcs, Knight Rot Field) that kills a pack together | Focus-fire one-at-a-time builds |
| Vowburst | When a trash enemy dies, a 4m vow circle appears where it fell and bursts after 2.5s for 600 damage | Ranged builds | Melee (Barrow Knight) who stand on corpses |
| Wyrdfall | Every 12s in combat, a 3m circle appears under a random player and strikes after 2s for 800 damage | Mobile builds with dashes | Long cast times and builds that plant themselves |
| Downpour | Every 6s in combat, every enemy and player is Soaked | Lightning (arcs everywhere) | Fire builds (Soaked douses fire stacks), and players hit by enemy lightning |

Damage numbers are before party-size and Mark scaling (they scale like any enemy hit) \[Guess\].

**Example schedule (loops every 4 weeks)** \[Guess\]

| Week | Focus | Rotating (Mark 4+, Mark 7+) |
| --- | --- | --- |
| 1 | Hardened | Rallying, Wyrdfall |
| 2 | Crowned | Vowburst, Downpour |
| 3 | Hardened | Wyrdfall, Downpour |
| 4 | Crowned | Rallying, Vowburst |

### Loot by Mark

Everything that was "Hard only" now means "Mark 1 or higher".

| Loot rule | Normal | Mark 1 | Each Mark above 1 |
| --- | --- | --- | --- |
| Item level, on top of the rarity's own (gearing spec R17) | +0 | +0, but rarity is a step up | +2 more \[Guess\] |
| Rarity odds | as listed | one step up (as Hard did) | same as Mark 1 |
| Cyan weapon | no | 0.1% of Corran's gear drops | same \[Guess\] |
| Clear streak (gearing spec R15.1) | no | counts | counts |

So a Purple is item level 110 at Mark 1 and 128 at Mark 10.

### Hard mode's boss extras

The Saltgrave spec lists "Hard extras" per boss (Brannoc's Undertow pulls piles, and so on). None are built yet. They move to **Mark 3+** \[Guess\], so the first tiers only raise numbers and the boss changes come in once players know the fights.

## Requirements

- **L1 Pick a Mark.** GIVEN the player is at the Mark Stone in the Training Yard, WHEN they press E, THEN the chosen Mark goes up by 1, wrapping from the highest unlocked Mark back to 1, and the Saltgrave Mark portal shows the chosen Mark. In Hawmoor the stone beside the old Saltgrave Barrow's portal also offers Normal (hub-town H27).
- **L2 Unlocks.** GIVEN a new save, WHEN the player opens the Mark Stone, THEN Mark 1 is available. GIVEN a timed clear of Mark N with an upgrade U, WHEN the run ends, THEN Marks up to min(N + U, max Mark) are unlocked and stay unlocked.
- **L3 Tier scaling.** GIVEN a run at Mark N ≥ 1, WHEN enemies and bosses spawn, THEN their health is multiplied by `mark1_health × health_growth^(N−1)` and their damage by `mark1_damage × damage_growth^(N−1)`, on top of party-size scaling. GIVEN Normal, THEN neither multiplier applies.
- **L4 Par timer.** GIVEN a Mark run, WHEN the tracker updates, THEN it shows the Mark, the time used (including death penalties), the par time and the affixes, and says OVER PAR once over par.
- **L5 Death penalty.** GIVEN a Mark run, WHEN a player dies, THEN the timer gains the death penalty in seconds.
- **L6 Upgrade.** GIVEN the last boss dies on a Mark run with no testing keys used, WHEN the final time is under 60% / 80% / 100% of par, THEN the upgrade is +3 / +2 / +1; otherwise +0.
- **L7 Untimed runs.** GIVEN testing keys were used, WHEN the run ends, THEN it counts as untimed: upgrade +0, nothing unlocks.
- **L8 Weekly schedule.** GIVEN a Unix time, WHEN the week index is computed, THEN it changes at Tuesday 00:00 UTC and picks the schedule row `week_index mod rows`.
- **L9 Affixes by Mark.** GIVEN a Mark N run, WHEN affixes are chosen, THEN the focus affix is on at N ≥ 2, the first rotating affix at N ≥ 4 and the second at N ≥ 7. Normal and Mark 1 have none.
- **L10 Hardened and Crowned.** GIVEN Hardened, THEN trash health and damage gain its bonuses and bosses don't. GIVEN Crowned, THEN boss health and damage gain its bonuses and trash doesn't.
- **L11 Rallying.** GIVEN Rallying, WHEN a trash enemy dies, THEN each other living trash enemy within the radius heals the set share of its max health. Bosses never heal from it, and summoned adds (Hunt ghosts, skeletons) never set it off [Guess].
- **L12 Vowburst.** GIVEN Vowburst, WHEN a trash enemy dies, THEN a circle telegraph appears at its feet and damages any player inside when it bursts. Summoned adds never set it off [Guess].
- **L13 Wyrdfall.** GIVEN Wyrdfall and a player in combat, WHEN the interval passes, THEN a circle telegraph appears under that player and damages them if they are still inside when it strikes.
- **L14 Downpour.** GIVEN Downpour and a player in combat, WHEN the interval passes, THEN every living enemy near the player and the player are Soaked.
- **L15 Loot by Mark.** GIVEN a boss dies at Mark N ≥ 1, WHEN gear rolls, THEN the item level is the rarity's level + 2 × (N − 1), rarity moves one step up, and Corran can drop the Cyan weapon. GIVEN Normal, THEN none of that applies.
- **L16 Result hooks.** GIVEN a run ends, WHEN the result is known, THEN `Game.run_finished(dungeon_id, mark, timed, upgrade)` fires, a Mark 1+ clear counts toward the clear streak, and the best timed Mark is saved per dungeon.
- **L17 End screen.** GIVEN a Mark run ends, WHEN the end-of-run screen shows, THEN it lists the Mark, the affixes, the time against par, and the upgrade (or "over time").

## Design and data model (Godot)

| Piece | Kind | Job |
| --- | --- | --- |
| `MarkLadder` (`scripts/dungeon/marks/mark_ladder.gd`) | `Resource` with pure static helpers | Holds every number; scaling for a Mark, upgrade for a time, week index, affixes for a Mark and week, item level bonus. No scene nodes, so `tests/run_tests.gd` can test it. |
| `data/difficulty/marks.tres` | data | The numbers and the weekly schedule. |
| `AffixDirector` (`scripts/dungeon/marks/affix_director.gd`) | `Node` child of `DungeonRun` | Runs the live affixes: listens for trash deaths (Rallying, Vowburst), ticks Wyrdfall and Downpour while the player is in combat. |
| `MarkStone` (`scripts/levels/mark_stone.gd`) | `Interactable` | The picker in the Training Yard. |
| `Game` | autoload | `mark: int` replaces `difficulty`. Scale helpers read it. Saves `unlocked_marks` and `best_timed_marks` per dungeon and `marked_clears` (old `hard_clears` loads into it). Signal `run_finished`. |
| `DungeonRun` | existing | Timer with penalties, upgrade at the end, tracker and end screen lines. |
| `LootRoller` | existing | Takes a Mark (int) instead of `hard: bool`. |

Trash vs boss scaling for Hardened and Crowned is a multiplier from `Game.affix_scale(&"trash_health")` (and so on), read in `Enemy.from_data`, `Enemy.dmg`, `BossBase.setup` and `BossBase.dmg`.

Developer hook: `-- --mark=N` starts a run at Mark N; `-- --affixes=rallying,runeburst` forces a list of affixes (for autotests).

## Tasks

1. **LT1** Spec (this file), data file and `MarkLadder` pure logic with unit tests. (L2, L3, L6, L8, L9, L15)
2. **LT2** Replace Hard: `Game.mark`, saves, scaling, loot, portal and Mark Stone, tracker and end screen. (L1, L3, L4, L5, L7, L10, L15, L16, L17)
3. **LT3** `AffixDirector` with the four rotating affixes and an autotest that forces them. (L11 to L14)
4. **LT4** Hard mode's boss extras at Mark 3+. (Saltgrave spec "Hard mode" table) Not started.
5. **LT5** Wispmire Hollow gets a par time when it is built. Not started.

## Open questions

- [ ] Is "Mark" the right name for a tier?
- [ ] Should running out of time lower your Mark by 1 (Mythic+) or leave it (this draft)?
- [ ] Par 25:00 solo: right for Saltgrave? Should par change by party size?
- [ ] Are the four rotating affixes fun? Which others do you want (examples: enemies explode on death, enemies shielded until a vow is carved, a wandering mini-boss)?
- [ ] Should Mark 10 be the cap for v1, or go endless sooner?
- [ ] Should higher Marks raise the Cyan chance or the recipe luck, not just item level?
