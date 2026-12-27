# Feature spec: the balance-scale Knight (trial)

Dec 27, 2026 · Gabriel Sigman

## Overview

Gabriel asked for a tank Knight that works like the Rune-keeper in Lord of the Rings Online. Instead of a set number of vow slots, the Knight has a meter like a balance scale. The vows it swears tip the scale to one side, and its abilities follow: more damage absorption on one side, more lifesteal on the other. Gabriel then approved **a trial to play in the Training Yard**. The normal Knight does not change.

- **Who enjoys it:** a tank player who wants to choose *how* to survive, and to read the boss before a big hit.
- **Smallest fun version:** the scale, the four spenders and one button that turns the scale over.
- **What it replaces:** nothing yet. If Gabriel keeps it, it replaces the Knight's three vow slots.

Every number and name in this spec is a **[Guess]**. Design doc: "The balance-scale Knight" in the project.

**Class identity (I1 to I13).** Touches I1, I2 and I10: a class may have its own core mechanic, so only the Knight gets the scale. The identity card stays as it is while this is a trial. If Gabriel keeps it, the signature becomes "chooses between soaking and healing by tipping a scale", and slow heavy bosses favour Bone while packs favour Blood.

## Requirements

- **BK1 The scale.** GIVEN the trial Knight, THEN it has a scale with 10 steps toward Bone and 10 toward Blood, and it starts level. From 4 steps out it counts as being on that side. Below that it counts as level.
- **BK2 Tipping.** WHEN an ability swears Bone or Blood, THEN the scale moves 2 steps that way, or 4 when it leans the other way. Grave abilities don't move it. Bone and Blood builders give 10 Grit.
- **BK3 What it does.** Each Bone step: less damage taken, and weaker healing from your own abilities. Each Blood step: lifesteal on all your damage, and a little more damage taken. Level: more damage.
- **BK4 Spenders.** GIVEN a spender, THEN it costs 40 Grit, does its special effect for the side you are on, and doesn't move the scale. Bone gives the old "3 Bone" effect, level "3 Grave" and Blood "3 Blood" (spenders spec SP20 to SP22). Each one also deals its Grave damage once.
- **BK5 You can read it.** THEN a scale above the action bar shows the side, the exact step and what each spender would do now. The side is written in words, not only shown in colour. The marks on the sword show the side and roughly how far. 10 seconds after a fight, and after dying, the scale is level.
- **BK6 Turn the Scale.** WHEN you press it, THEN the scale flips to the same step on the other side. It has a 20 second cooldown, and it is refused while the scale is at 0. It borrows Rot Field's button, or the last flex button without Rot Field. The saved loadout doesn't change.
- **BK7 Turn bonus.** GIVEN a turn in the last 5 seconds, THEN the next spender also gets its old "one of each" bonus.
- **BK8 The Crown.** WHILE Crown of the Barrow King is up, THEN you have the full benefit of both sides and neither price, and every spender does all three effects.
- **BK9 Free vows.** GIVEN a vow from something other than an attack (a Hungry Glyph, a Clean Cut kill, Grave pit), THEN Bone and Blood tip the scale, and Grave gives 10 Grit.
- **BK10 The switch.** GIVEN a Barrow Knight at the Balance Stone in the Training Yard, WHEN they press E, THEN the yard reloads with the trial Knight, or with the normal one again. The choice lasts until the game closes, also in dungeons, and is never saved. Other classes are told that only the Knight has a trial.
- **BK11 The normal Knight is untouched.** THEN no number, tooltip, loadout or build code of the normal Knight changes, whether the trial was used or not.

## Design

| Part | File |
| --- | --- |
| The scale's rules, no scene nodes. Takes the place of `RuneSlate` | `scripts/combat/balance_scale.gd` (`BalanceScale`) |
| The trial class. Changes only what the scale changes | `scripts/combat/balance_knight_combat.gd` (`BalanceKnightCombat`) |
| Numbers and trial tooltips | `data/tuning/balance_knight_tuning.tres` |
| The new button | `data/abilities/barrow_knight/turn_the_scale.tres` (not in the class pool, so build codes stay valid) |
| The meter, a stand-in until there is final art | `scripts/ui/balance_meter.gd` |
| The switch | `scripts/levels/balance_stone.gd`, `Game.class_trial`, `trial_script` in `ClassData` |

**Co-op.** Each player's own game works out their damage and the hits they take, so a trial Knight needs nothing new from friends' games. Friends see the sword's marks as before.

## First numbers

A scripted Knight at Best in slot fights one dummy for 3 minutes in the real game, in a party of 3. A pretend healer steps in below 55% health. Crits are off, and nobody dodges. Run it with `--autotest=balance_knight --compare`.

| Fight | How it is played | Damage per second | Healer per second | Lowest health |
| --- | --- | --- | --- | --- |
| Many small hits | Normal Knight | 475 | 400 | 49% |
| | Level | 562 | 716 | 48% |
| | Bone | 491 | 266 | 50% |
| | Blood | 421 | 250 | 48% |
| | Turning | 464 | 216 | 48% |
| Big slams | Normal Knight | 514 | 250 | 25% |
| | Level | 556 | 500 | 13% |
| | Bone | 483 | 166 | 23% |
| | Blood | 413 | 166 | 43% |
| | Turning | 457 | 100 | 38% |

- Turning at the right moment needs the least healing in both fights.
- Level now deals 8% to 18% more damage than the normal Knight. The first draft dealt 58% more against small hits.
- **To watch:** on either side the trial Knight needs about a third less healing than the normal one. That is fine for a trial, but not for the final class.

## Tasks

- [x] **BKT1** The scale and its unit test. (BK1, BK2)
- [x] **BKT2** The trial class, spenders, Turn the Scale and the Crown. (BK3, BK4, BK6 to BK9)
- [x] **BKT3** The meter. (BK5)
- [x] **BKT4** The Balance Stone. (BK10, BK11)
- [ ] **BKT5** Gabriel plays it and decides: keep, change or drop.
- [ ] **BKT6** If kept: replace the Knight's vow slots, update the identity card, tutorial, saved loadouts and build codes, and tune it down.

## Open questions

- [ ] Is the middle a damage stance, or only a place you pass through?
- [ ] Should the far end of one side fully lock the other, as the Rune-keeper does?
- [ ] Should a spender pull the scale back toward level?
- [ ] The name. "The Weighing" is a suggestion.
