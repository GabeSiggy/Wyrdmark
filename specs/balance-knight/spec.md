# Feature spec: the balance-scale Knight (trial)

Dec 27, 2026 · Gabriel Sigman

## Overview

Gabriel asked for a tank Knight that works like the Rune-keeper in Lord of the Rings Online. Instead of a set number of vow slots, the Knight has a meter like a balance scale. The vows it swears tip the scale to one side, and its abilities follow: more damage absorption on one side, more lifesteal on the other. Gabriel then approved **a trial to play in the Training Yard**. The normal Knight does not change.

On Dec 27 Gabriel said they like the rework, but not the meter's look. From six sketches they chose the spine and the circle at the feet: a realistic backbone that is "almost uneasy to have on your screen", bloody and dripping towards Blood, with rotting flesh towards Grave. They also asked for **two sides only, Blood and Grave, with Bone worked into Grave**.

- **Who enjoys it:** a tank player who wants to choose *how* to survive, and to read the boss before a big hit.
- **Smallest fun version:** the scale, the four spenders and one button that turns the scale over.
- **What it replaces:** nothing yet. If Gabriel keeps it, it replaces the Knight's three vow slots.

Every number and name in this spec is a **[Guess]**. Design doc: "The balance-scale Knight" in the project.

**Class identity (I1 to I13).** Touches I1, I2 and I10: a class may have its own core mechanic, so only the Knight gets the scale. The identity card stays as it is while this is a trial. If Gabriel keeps it, the signature becomes "chooses between soaking and healing by tipping a scale", and slow heavy bosses favour Grave while packs favour Blood.

## Requirements

- **BK1 The scale.** GIVEN the trial Knight, THEN it has a scale with 10 steps toward Grave and 10 toward Blood, and it starts level. From 4 steps out it counts as being on that side. Below that it counts as level.
- **BK2 Tipping.** WHEN an ability swears Grave or Blood, THEN the scale moves 2 steps that way, or 4 when it leans the other way. Bone vows count as Grave. Barrow Cleave never tips the scale: it is the only attack without a cooldown, so Blood would be out of reach if it did **[Guess]**. Marrow Rend and Leeching Strike give 10 Grit.
- **BK3 What it does.** Each Grave step: less damage taken, and weaker healing from your own abilities. Each Blood step: lifesteal on all your damage, and a little more damage taken. Level: more damage.
- **BK4 Spenders.** GIVEN a spender, THEN it costs 40 Grit, does its special effect for the side you are on, and doesn't move the scale. Grave gives the normal Knight's "3 Bone" effect, level "3 Grave" and Blood "3 Blood" (spenders spec SP20 to SP22). Each one also deals its Grave damage once.
- **BK5 The spine.** THEN a backbone lies above the action bar, with ten vertebrae on each side of the middle one. Towards Blood they get bloody one by one and drip. Towards Grave rotting flesh grows on them, and flies come from 6 steps **[Guess]**. It breathes slowly and squirms when the scale moves. Small words under it say the side and the exact step, so nothing depends on colour alone. Out of a fight, and level, it fades back. What each spender does on each side is in its tooltip. The marks on the sword show the side and roughly how far. 10 seconds after a fight, and after dying, the scale is level.
- **BK6 Turn the Scale.** WHEN you press it, THEN the scale flips to the same step on the other side. It has a 20 second cooldown, and it is refused while the scale is at 0. It borrows Rot Field's button, or the last flex button without Rot Field. The saved loadout doesn't change.
- **BK7 Turn bonus.** GIVEN a turn in the last 5 seconds, THEN the next spender also gets its old "one of each" bonus.
- **BK8 The Crown.** WHILE Crown of the Barrow King is up, THEN you have the full benefit of both sides and neither price, and every spender does all three effects.
- **BK9 Free vows.** GIVEN a vow from something other than an attack (a Hungry Glyph, a Clean Cut kill, Grave pit), THEN it tips the scale too: Grave and Bone toward Grave, Blood toward Blood.
- **BK10 The switch.** GIVEN a Barrow Knight at the Balance Stone in the Training Yard, WHEN they press E, THEN the yard reloads with the trial Knight, or with the normal one again. The choice lasts until the game closes, also in dungeons, and is never saved. Other classes are told that only the Knight has a trial.
- **BK11 The normal Knight is untouched.** THEN no number, tooltip, loadout or build code of the normal Knight changes, whether the trial was used or not.
- **BK12 The circle.** THEN a ring of vow marks lies on the ground around the Knight. Ten marks light up on the left for Grave and ten on the right for Blood, starting nearest the camera and whichever way you look. It is under every red warning, shows only in a fight or while the scale leans, and only on your own screen **[Guess]**.

## Design

| Part | File |
| --- | --- |
| The scale's rules, no scene nodes. Takes the place of `RuneSlate` | `scripts/combat/balance_scale.gd` (`BalanceScale`) |
| The trial class. Changes only what the scale changes | `scripts/combat/balance_knight_combat.gd` (`BalanceKnightCombat`) |
| Numbers and trial tooltips | `data/tuning/balance_knight_tuning.tres` |
| The new button | `data/abilities/barrow_knight/turn_the_scale.tres` (not in the class pool, so build codes stay valid) |
| The spine. A shader mixes three pictures: bare, bloody and rotting. Drops and flies are drawn on top | `scripts/ui/spine_meter.gd`, `assets/ui/spine/` |
| Where those pictures come from. The vertebrae sit where `place()` puts them, and the shader's `vertebra()` must match | `tools/blender/spine_meter.py` |
| The circle at the feet | `scripts/combat/vow_circle.gd`, `assets/fx/ground/vow_circle.gdshader` |
| The switch | `scripts/levels/balance_stone.gd`, `Game.class_trial`, `trial_script` in `ClassData` |

**Co-op.** Each player's own game works out their damage and the hits they take, so a trial Knight needs nothing new from friends' games. Friends see the sword's marks as before.

## First numbers

A scripted Knight at Best in slot fights one dummy for 3 minutes in the real game, in a party of 3. A pretend healer steps in below 55% health. Crits are off, and nobody dodges. Run it with `--autotest=balance_knight --compare`.

| Fight | How it is played | Damage per second | Healer per second | Lowest health |
| --- | --- | --- | --- | --- |
| Many small hits | Normal Knight | 475 | 400 | 49% |
| | Level | 562 | 716 | 48% |
| | Grave | 491 | 266 | 50% |
| | Blood | 421 | 250 | 48% |
| | Turning | 464 | 216 | 48% |
| Big slams | Normal Knight | 514 | 250 | 25% |
| | Level | 556 | 500 | 13% |
| | Grave | 483 | 166 | 23% |
| | Blood | 413 | 166 | 43% |
| | Turning | 457 | 100 | 38% |

- Turning at the right moment needs the least healing in both fights.
- Level now deals 8% to 18% more damage than the normal Knight. The first draft dealt 58% more against small hits.
- **To watch:** on either side the trial Knight needs about a third less healing than the normal one. That is fine for a trial, but not for the final class.

## Tasks

- [x] **BKT1** The scale and its unit test. (BK1, BK2)
- [x] **BKT2** The trial class, spenders, Turn the Scale and the Crown. (BK3, BK4, BK6 to BK9)
- [x] **BKT3** The spine and the circle, and Bone worked into Grave. (BK2 to BK5, BK9, BK12)
- [x] **BKT4** The Balance Stone. (BK10, BK11)
- [ ] **BKT5** Gabriel plays it with the new look and decides: keep, change or drop. They like the rework so far.
- [ ] **BKT6** If kept: replace the Knight's vow slots, update the identity card, tutorial, saved loadouts and build codes, and tune it down.

## Open questions

- [ ] Should friends see the circle at the Knight's feet too?
- [ ] Is the middle a damage stance, or only a place you pass through?
- [ ] Should the far end of one side fully lock the other, as the Rune-keeper does?
- [ ] Should a spender pull the scale back toward level?
- [ ] The name. "The Weighing" is a suggestion.
