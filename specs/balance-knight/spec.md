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
- **BK2 Tipping.** WHEN an ability swears Grave or Blood, THEN the scale moves 2 steps that way, or 4 when it leans the other way. Bone vows count as Grave. Barrow Cleave never tips the scale: it is the only attack without a cooldown, so Blood would be out of reach if it did **[Guess]**.
- **BK3 What it does.** Each Grave step: less damage taken, and weaker healing from your own abilities. Each Blood step: lifesteal on all your damage, and a little more damage taken. Level: more damage.
- **BK4 Spenders.** GIVEN a spender, THEN it costs 40 Grit, does its special effect for the side you are on, and doesn't move the scale. Grave gives the normal Knight's "3 Bone" effect with one Bone vow's worth of soaking, level "3 Grave" and Blood "3 Blood" (spenders spec SP20 to SP22). Each one also deals its Grave damage once.
- **BK5 The spine.** THEN a backbone lies above the action bar, with ten vertebrae on each side of the middle one. Towards Blood they get bloody one by one and drip. Towards Grave rotting flesh grows on them, and flies come from 6 steps **[Guess]**. It breathes slowly and squirms when the scale moves. Small words under it say the side and the exact step, so nothing depends on colour alone. Out of a fight, and level, it fades back. What each spender does on each side is in its tooltip. The marks on the sword show the side and roughly how far. After dying, and some time after a fight (BK14), the scale is level.
- **BK6 Turn the Scale.** WHEN you press it, THEN the scale flips to the same step on the other side. It has a 20 second cooldown, and it is refused while the scale is at 0. It borrows Rot Field's button, or the last flex button without Rot Field. The saved loadout doesn't change.
- **BK7 Turn bonus.** GIVEN a turn in the last 5 seconds, THEN the next spender also gets its old "one of each" bonus.
- **BK8 The Crown.** WHILE Crown of the Barrow King is up, THEN you have the full benefit of both sides and neither price, and every spender does all three effects.
- **BK9 Free vows.** GIVEN a vow from something other than an attack (a Hungry Glyph, a Clean Cut kill, Grave pit), THEN it tips the scale too: Grave and Bone toward Grave, Blood toward Blood.
- **BK10 The switch.** GIVEN a Barrow Knight at the Balance Stone in the Training Yard, WHEN they press E, THEN the yard reloads with the trial Knight, or with the normal one again. The choice lasts until the game closes, also in dungeons, and is never saved. Other classes are told that only the Knight has a trial.
- **BK11 The normal Knight is untouched.** THEN no number, tooltip, loadout or build code of the normal Knight changes, whether the trial was used or not.
- **BK12 The circle.** THEN a ring of vow marks lies on the ground around the Knight. Ten marks light up on the left for Grave and ten on the right for Blood, starting nearest the camera and whichever way you look. It is under every red warning, shows only in a fight or while the scale leans, and only on your own screen **[Guess]**.
- **BK13 Building and spending.** GIVEN any fight, THEN Grit comes mostly from your own attacks: Marrow Rend, Leeching Strike and Barrow Lantern give the most, Barrow Cleave a little less. Being hit gives half of what the normal Knight gets. So two or three attacks pay for a spender, alone or in a party, whether anyone hits you or not. Spenders hit harder than the normal Knight's, so spending feels better than building. Leeching Strike comes back as often as Marrow Rend, so Blood is as quick to reach as Grave. Every tooltip states the real Grit.
- **BK14 Between pulls.** WHEN a fight ends, THEN the scale and your Grit stay for 30 seconds, so the next pull starts from the last one. After that the scale goes level and Grit drains as before.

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

## Numbers

On Dec 27 Gabriel said the Knight is "in a good spot with the new balance system", and asked to adjust only how building and spending feel, for balance. Before that, the time between spenders depended on how often you were hit. Alone, it took about four attacks to pay for one.

A scripted Knight at Best in slot fights one dummy for 3 minutes in the real game. A pretend healer steps in below 55% health. Crits are off, and nobody dodges. Run it with `--autotest=balance_knight --compare`. Party means three players.

| Fight | How it is played | Damage per second | Healer per second | Lowest health | Spenders per minute | Before the change |
| --- | --- | --- | --- | --- | --- | --- |
| Party, many small hits | Normal Knight | 475 | 400 | 49% | 8.3 |  |
|  | Level | 586 | 716 | 48% | 15.7 | 15.7 |
|  | Grave | 530 | 366 | 49% | 13.3 | 10.7 |
|  | Blood | 460 | 300 | 49% | 15.0 | 15.7 |
|  | Turning | 501 | 250 | 51% | 15.0 | 14.0 |
| Party, big slams | Normal Knight | 514 | 250 | 25% | 9.0 |  |
|  | Level | 588 | 500 | 12% | 15.0 | 13.3 |
|  | Grave | 524 | 233 | 21% | 12.7 | 9.7 |
|  | Blood | 457 | 200 | 51% | 14.3 | 13.7 |
|  | Turning | 498 | 100 | 38% | 14.0 | 12.3 |
| Alone, one enemy | Normal Knight | 1031 | 0 | 93% | 9.7 |  |
|  | Level | 1091 | 33 | 52% | 13.0 | 9.7 |
|  | Grave | 991 | 0 | 79% | 11.7 | 8.0 |
|  | Blood | 844 | 0 | 92% | 12.3 | 9.7 |
|  | Turning | 935 | 0 | 92% | 13.0 | 9.7 |
| Alone, never hit | Normal Knight | 1031 | 0 | 100% | 9.7 |  |
|  | Level | 1092 | 0 | 100% | 12.3 | 7.7 |
|  | Grave | 991 | 0 | 100% | 11.7 | 7.7 |
|  | Blood | 836 | 0 | 100% | 11.7 | 7.7 |
|  | Turning | 921 | 0 | 100% | 12.3 | 8.7 |

- A spender now comes about every 4 to 5 seconds in every fight. Before, it was every 4 to 8.
- In a party, the Grave side needs almost the healing the normal Knight needs, and Blood about a quarter less. Before the change, either side needed about a third less.
- Turning at the right moment still needs the least healing. That is the reward for playing well.
- **To watch:** level deals 14% to 23% more damage than the normal Knight in a party, and needs far more healing.

## Tasks

- [x] **BKT1** The scale and its unit test. (BK1, BK2)
- [x] **BKT2** The trial class, spenders, Turn the Scale and the Crown. (BK3, BK4, BK6 to BK9)
- [x] **BKT3** The spine and the circle, and Bone worked into Grave. (BK2 to BK5, BK9, BK12)
- [x] **BKT4** The Balance Stone. (BK10, BK11)
- [x] **BKT7** Even Grit, stronger spenders, a longer memory between pulls, and weaker sides. (BK3, BK4, BK13, BK14)
- [ ] **BKT5** Gabriel plays it with the new look and decides: keep, change or drop. So far they say it is "in a good spot".
- [ ] **BKT6** If kept: replace the Knight's vow slots, update the identity card, tutorial, saved loadouts and build codes.

## Open questions

- [ ] Should friends see the circle at the Knight's feet too?
- [ ] Is the middle a damage stance, or only a place you pass through?
- [ ] Should the far end of one side fully lock the other, as the Rune-keeper does?
- [ ] Should a spender pull the scale back toward level?
- [ ] The name. "The Weighing" is a suggestion.
