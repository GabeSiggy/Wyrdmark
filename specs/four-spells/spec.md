# Four spells and a movement ability

> 2027-01-02. The owner wants the game to move to "a 4 spell version with a movement ability". They remembered pages about this, but none exist in any branch, so this page starts it.
> **[Owner]** = the owner said it. Everything marked **[Guess]** is ours until they have played it.

## What the player gets

You hold left click to fight with your weapon. Four spells sit on 1 to 4. Shift moves you. That is the whole bar, so you look at the enemy and not at twelve buttons.

## Try it

- **On Windows:** run `Play Four Spells.cmd`, and pick a class.
- **In the game:** go to the Training Yard and use the stone called **Four Spells (trial)**, to the right of where you arrive. Use it again to go back. Press P to swap spells.

It is for playing alone. It is never saved: a restart is always the normal game, and your saved builds aren't touched.

## Rules

- **FS1 A trial.** GIVEN the trial is off, THEN nothing in the game is different. GIVEN you use the stone, THEN the yard reloads with the other bar.
- **FS2 The bar.** GIVEN the trial is on, THEN there are four spells on 1 to 4 and one movement ability on Shift. **[Owner]** Movement abilities only fit on Shift, and nothing else fits there. The two passives stay. One Ultimate at most. **[Guess]**
- **FS3 Any four.** No kind of spell is required. The ability screen still warns when a build can't stop a cast or has no guard. **[Guess]**
- **FS4 The weapon builds.** Today two or three buttons exist only to build power for a fourth. WHEN the third hit of the weapon's string lands, THEN the weapon builds instead **[Guess]**:
  - Stormcaller, Barrow Knight, Ogham Seer: it swears the vow your last spell swore. So one kind of spell leads to a Triad, and mixing them to a Weave.
  - Wreck Captain: loads 1 Shot, and calls a sailor if you have none.
  - Grief Binder: curses the enemy, or adds 1 Grief to the curse.
  - Spells that build still do. This replaces AX4's "basics never carve" in the trial only.
- **FS5 Fewer buttons, bigger buttons.** Cooldowns are 40% shorter. The Knight's spells hit 70% harder and the Seer's 30% harder. Numbers: `data/tuning/four_spells.tres`. **[Guess]**
- **FS6 First builds.** Each class starts with something for damage, something for a pack or for staying alive, something to spend on, and a way to stop a cast. **[Guess]**

| Class | 1 | 2 | 3 | 4 | Shift |
| --- | --- | --- | --- | --- | --- |
| Stormcaller | Lightning Bolt | Tidal Surge | Call the Thunderhead | Thunderclap | Riptide |
| Barrow Knight | Leeching Strike | Rot Field | Barrow Verdict | Hollow Bash | Deathless Charge |
| Ogham Seer | Seed Pebble | Dust Scatter | Raise Ogham Stone | Stone's Silence | Willow Step |
| Wreck Captain | Powder Run | Black Broadside | Batten Down | Chain Shot | Slip the Line |
| Grief Binder | Black Needle | Kindly Hex | Toll the Bell | Hush | Widow's Step |

## First measurements

One run each, a simple bot, 40 seconds on a dummy that doesn't hit back, no critical hits. The same bot played both bars: it holds the weapon and presses whatever is ready, from left to right. It isn't a good player, so this only shows that no class fell apart.

| Damage a second | Twelve keys | Four spells |
| --- | --- | --- |
| Stormcaller | 441 (the bot repeats Drench, a person does better) | 712 |
| Barrow Knight | 921 | 754 |
| Ogham Seer | 915 | 883 |
| Wreck Captain | 774 | 840 |
| Grief Binder | 1,022 | 1,022 |

Repeat it with `--autotest=four_spells --compare --class=stormcaller`, with and without `--four-spells`.

## Questions for the owner

1. **Stopping a cast.** It takes one of your four spells now. Should it, or should every class get it for free? (Our pick: a hard weapon hit, on right click, stops a cast.)
2. **The Ultimate.** Is it one of the four, as in SMITE, or extra? (Our pick: one of the four.)
3. **Your weapon and your spells.** The Stormcaller's weapons already change how you fight (`specs/gearing/storm-weapons.md` in #189). Should the weapon choose one of the four spells? (Our pick: the weapon changes left click only, and you choose all four.)
4. **The Tally.** You wanted the three vow slots gone from every class (`specs/class-mechanics/spec.md`). With four spells that gets easier. Do it in the same step? (Our pick: yes, one class at a time, Stormcaller first.)

## The way from twelve to four

- [x] FT1 A trial behind a switch, all five classes (FS1 to FS6).
- [ ] FT2 The owner plays it and answers the questions.
- [ ] FT3 One class for real, Stormcaller first: water and lightning charges instead of the Tally, and about ten spells worth choosing from. Merge the rest into those or make them passives. Never remove an entry from `pool` in `data/classes/`: saved builds and build codes count places in it.
- [ ] FT4 The other four classes, one pull request each.
- [ ] FT5 Look again at enemies and bosses: how many casts must be stopped, how hard hits are without a guard.
- [ ] FT6 Switch over: saves, build codes (a new version letter), the tutorial, party bots, controller, online play. Then remove the twelve-key bar.

## Not in the trial

Online play, the tutorial (it teaches twelve keys, so it is hidden), and party bots. Ability texts that mention seconds still show the old number; the line above them shows the right one. With the trial Knight of the Balance Stone it hasn't been tested.

## Where it is

Rules: `scripts/combat/four_spells.gd`. Weapon: `weapon_string_done()` in `class_combat.gd`, `wreck_captain_combat.gd` and `grief_binder_combat.gd`. Stone: `scripts/levels/four_spells_stone.gd`. Tests: `four-storm`, `four-knight`, `four-seer`, `four-captain`, `four-binder` in `tests/check.sh`, and FS checks in `tests/unit_tests.gd`.
