# Weekly goals and gear progression spec

Draft, 2026-12-20. Written from Gabriel's ask for "a reason to log in weekly": weekly goals with a guaranteed reward (like WoW's Great Vault or Destiny 2's pinnacle drops), a gear score you can watch go up, all tied to Wyrd luck. **[Guess]** marks a call made without Gabriel. Every number lives in `data/progression/progression.tres`.

## Overview

Today the game has loot, but nothing you wear: your power comes from the F7 testing key. This spec closes the loop:

1. **Run the dungeon.** Bosses drop gear into your bag (already built).
2. **Get stronger.** Equip the gear. Your **gear score** (the average item level of what you wear) sets your health and damage.
3. **Unlock the next tier.** A higher gear score makes Hard (later: the Mark ladder) doable, and harder runs drop higher item levels.
4. **Come back next week.** Each week has 3 **weekly goals** with rewards, and every clear fills the **Wyrd Cache**, a chest that opens after the weekly reset with a guaranteed upgrade you pick from up to 3 choices.

**Terms**

- **Item level**: a number on every gear piece. Higher is stronger. Starter gear is 95. Drops go from 95 (White) to 115 (Cyan) by rarity, and Marks add more (gearing spec R17).
- **Gear score**: the average item level of your 8 worn slots (7 armour slots plus the weapon).
- **Weekly reset**: the moment a new week starts. Same moment for everyone.
- **Wyrd**: the luck system from the gearing spec (R15). It builds with clears and feats and favours your weakest slot.

**In scope:** worn gear and equipping from the bag, gear score and the power it gives, a starter set, the weekly reset, weekly goals, the Wyrd Cache, a Weekly Board to see it all, and a gear track that tells you what to do next.

**Out of scope:** enchants, vows and stats on gear (gearing spec) and salvage (enchanting workshop, hub town thread), Mark tiers (difficulty ladder thread), currency, multiplayer rules for the cache (each player has their own anyway), a character sheet with stats.

## Requirements

### Gear you wear

**WG1 Starter set.** As a new player, I start wearing something, so there is always a slot to upgrade.

- WG1.1 GIVEN a save with no worn gear, WHEN the game loads, THEN all 8 slots hold the White "Wanderer's" starter set at item level 95. **[Guess: name and level]**

**WG2 Equip from the bag.** As a player, I want to put on gear I looted.

- WG2.1 GIVEN the bag is open (B), WHEN I click a gear piece, THEN I wear it, and what I wore in that slot goes into the bag in its place.
- WG2.2 GIVEN the piece I take off is starter gear with no enchant or vows, WHEN I swap, THEN it is thrown away instead of taking a bag slot. **[Guess]**
- WG2.3 GIVEN a gear piece in my bag or in a loot window has a higher item level than what I wear in its slot, WHEN I look at it, THEN it is marked as an upgrade with the difference (for example "▲ +5").
- WG2.4 GIVEN I equip something, WHEN I log out and back in, THEN I still wear it.
- WG2.5 GIVEN the bag is open, WHEN it holds more than fits on the screen, THEN it stays on the screen and scrolls with the mouse wheel. Esc closes it, like every other window.
- WG2.6 GIVEN a loot window is up, THEN it stays above the Tally and the action bar and covers neither. The end-of-run screen is its own window now (`specs/results-screen/spec.md`, RS11 and RS12).

**WG3 Gear score.** As a player, I want one number that says how strong my gear is.

- WG3.1 GIVEN I wear gear, WHEN I open the bag or look at the HUD, THEN I see my gear score (average item level of the 8 slots, one decimal).
- WG3.2 GIVEN my gear score changes, WHEN I am in the world, THEN my health and damage change right away. Power follows a curve in data: 95 = 50%, 100 = 60%, 105 = 75%, 110 = 90%, 115 = 100%, 130 = 115%, straight lines in between. **[Guess]** The old F7 tiers used the same numbers, so balance does not move.
- WG3.3 On Normal, item level alone stops near 90% power (item level 110). Stats, enchants and vows add the rest (gearing spec R18 to R21). Marks go higher. **[Guess]**

**WG4 Testing keys still work.** As the developer, I want F7 to keep forcing a gear level.

- WG4.1 GIVEN I press F7, WHEN it cycles, THEN it goes Worn gear, White, Green, Blue, Purple, Best in slot, then back to Worn gear. Worn gear is the default. A forced level ignores worn stats, enchants and vows (gearing spec R18.5). **[Guess]** Autotests start at Best in slot, as before.

### The week

**WG5 Weekly reset.** As a player, I want the week to roll over at a fixed time.

- WG5.1 GIVEN the clock passes Tuesday 00:00 UTC, WHEN I am playing or next log in, THEN a new week starts: new goals, progress at zero, and last week's Wyrd Cache becomes ready. **[Guess: time; shared with the difficulty ladder's weekly affixes]**
- WG5.2 GIVEN I press F8 (testing key), WHEN it fires, THEN the game pretends a week has passed, so the reset can be tested without waiting.

**WG6 Weekly goals.** As a player, I want a short list of things to do this week, each with a reward.

- WG6.1 GIVEN a new week, WHEN goals are picked, THEN 3 goals come from the goal pool, picked by the week number, so every player (and every friend) sees the same 3. **[Guess: 3]**
- WG6.2 GIVEN I do something a goal counts (a clear, a Hard clear, a boss kill, a feat, a clear with no deaths), WHEN it happens, THEN its progress goes up and the HUD log says so.
- WG6.3 GIVEN a goal reaches its target, WHEN it completes, THEN I get its reward at once: materials into the bag and Wyrd luck (below). A goal pays out once per week.
- WG6.4 GIVEN I used testing keys in a run, WHEN it counts for goals, THEN it still counts, so the system can be tested. **[Guess]**

**WG7 Wyrd from goals.** As a player, I want weekly goals to feed my luck.

- WG7.1 GIVEN I complete a weekly goal, WHEN its reward is paid, THEN my super rare recipe luck goes up by +0.25 points for good (the same as 5 clears), following the gearing spec rule: it only counts for super rare recipes I have not won yet. **[Guess: 0.25]**

**WG8 Wyrd Cache.** As a player, I want a guaranteed upgrade every week I play, chosen by me.

- WG8.1 GIVEN I clear the dungeon this week, WHEN I reach 1, 3 and 6 clears, THEN the cache unlocks 1, 2 and 3 choices for next week. **[Guess: 1 / 3 / 6]**
- WG8.2 GIVEN the week resets and I earned at least 1 choice, WHEN I open the cache at the Weekly Board, THEN each choice shows one gear piece for my class, and I pick exactly one. The others are gone.
- WG8.3 Choice 1 is always for my **lowest item level slot** ("Wyrd's pick"), so the cache fixes my weakest spot. Choices 2 and 3 are random other slots, never the same slot twice. **[Guess]**
- WG8.4 The item level of choice N comes from my Nth best clear that week: a Hard clear gives 110 (Purple), a Normal clear gives 105 (Blue). So 1 Hard clear plus 2 Normal clears gives one 110 choice and two 105 choices. **[Guess: drops +5]**
- WG8.5 GIVEN the choices were shown once, WHEN I close and reopen the board or restart the game, THEN they are the same (no rerolling).
- WG8.6 GIVEN I never opened last week's cache, WHEN another week resets and I earned a new cache, THEN the old one is replaced. If I earned nothing new, the old one waits. **[Guess]**
- WG8.7 GIVEN my bag is full, WHEN I pick a choice, THEN I am told and nothing is spent.

**WG9 Weekly Board.** As a player, I want one place to see the week.

- WG9.1 GIVEN I stand at the Weekly Board and press E, WHEN the board opens, THEN I see: time until reset, the 3 goals with progress and rewards, this week's clears toward the cache, the cache I can open now (if any), my gear score with the gear track, and my Wyrd luck.
- WG9.2 The board stands in the Training Yard until the hub town exists; the hub then hosts it. E, Esc or walking away closes it.

**WG10 Gear track.** As a player, I want to know what to do next to get stronger.

- WG10.1 GIVEN I open the board, WHEN it shows the gear track, THEN I see milestones (Starter 95, Normal geared 100, Ready for Hard 105, Hard geared 110, Best in slot 115), which one I reached, the next one, and my lowest slot with a tip (for example "Feet is your weakest slot: Wyrd's pick in the cache targets it"). **[Guess: milestone names and scores]**

## Design

### Data model

| Thing | Fields | Notes |
| --- | --- | --- |
| `ProgressionTuning` (`data/progression/progression.tres`) | starter set, power curve, gear track, reset day and hour, goals per week, goal pool, cache thresholds, cache item level and rarity by tier, Wyrd per goal | Every number in this spec. |
| `Equipment` (`scripts/items/equipment.gd`) | `slots: Dictionary` slot name to gear Dictionary | Same gear Dictionaries the Bag uses. Other systems may add keys (for example `enchant`, `runes`) and Equipment keeps them. |
| `WeeklyGoals` (`scripts/progression/weekly_goals.gd`) | `week`, `clears`, `run_tiers[]`, `progress{goal id: n}`, `paid[]`, `cache{from_week, tiers[], options[], claimed}` | Pure logic, no scene nodes. The caller passes the time in. |
| Goal (pool entry) | `id`, `title`, `stat`, `target`, `materials{name: count}`, `weight` | `stat` is what it counts: `clears`, `hard_clears`, `bosses`, `feats`, `clean_clears`. |

### Flow

- `Game` owns one `Equipment` and one `WeeklyGoals` and saves both.
- `Game.gear_power()` reads F7: Worn gear uses the curve on `gear_score()`, the fixed tiers use `combat_tuning.tres` as before. `Player.gear_power()` calls it.
- The dungeon calls `Game.weekly.record_boss()` on each boss kill and `Game.weekly.record_run({...})` on a clear, with the run's tier (0 Normal, 1 Hard), feats done and deaths. When the difficulty ladder lands, tier becomes the Mark.
- `WeeklyGoals.refresh(unix)` runs before every read or write and handles the reset. The week number is whole weeks since the first Tuesday 00:00 UTC after 1970-01-01 (the same rule as the ladder's `MarkLadder.week_index`).
- Cache choices are rolled the first time the board shows them, with a seed from the week, and saved.

### Hub hand-off

The hub town shows the board. Its API: `Game.weekly.goals()` returns `[{id, title, progress, target, reward, done}]`, `Game.weekly.vault_options()` returns the cache choices, `Game.weekly.claim_vault(i)`, `Game.weekly.week_id()`. `Game.weekly_changed` fires on every change. The panel itself is `WeeklyPanel` (`scripts/ui/weekly_panel.gd`), reusable anywhere.

## Tasks

- [x] WGT1 `ProgressionTuning` data, `Equipment`, gear score, power curve, starter set, F7 change (WG1, WG3, WG4)
- [x] WGT2 Equip from the bag with upgrade marks (WG2)
- [x] WGT3 `WeeklyGoals`: reset, goals, rewards, Wyrd (WG5, WG6, WG7)
- [x] WGT4 Wyrd Cache (WG8)
- [x] WGT5 Weekly Board and `WeeklyPanel` in the Training Yard, gear track (WG9, WG10)
- [x] WGT6 Unit tests for every requirement above that is pure logic
- [ ] WGT7 Move the board into the hub town (hub thread)
- [ ] WGT8 Switch tiers to Marks and the week to `MarkLadder.week_index` once the difficulty ladder merges
- [ ] WGT9 Gearing spec R15.1 and R15.3 (Wyrd streak and hidden weighting toward the lowest slot in normal drops) now that worn gear exists

## Open questions

1. Should the cache be the main way to get top gear (like WoW), or a safety net next to drops (like Destiny pinnacles)? This draft makes it a safety net that is always a bit better than a drop.
2. Should weekly goals also give a cosmetic or a title for a streak of full weeks?
3. With friends: should a group clear count for the cache of every member? (This draft: yes, each player counts their own clears.)
