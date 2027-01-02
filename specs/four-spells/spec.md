# Four spells and a movement ability

> 2027-01-02. The owner wants the game to move to "a 4 spell version with a movement ability". They remembered pages about this, but none exist in any branch, so this page starts it.
> **[Owner]** = the owner said it. Everything marked **[Guess]** is ours until they have played it.

## What the player gets

You hold left click to fight with your weapon. Right click is a hard hit that stops a cast. Four spells sit on 1 to 4. Shift moves you. That is the whole bar, so you look at the enemy and not at twelve buttons.

## Try it

- **On Windows:** run `Play Four Spells.cmd`, and pick a class.
- **In the game:** go to the Training Yard and use the stone called **Four Spells (trial)**, to the right of where you arrive. Use it again to go back. Press P to swap spells.

It is for playing alone. It is never saved: a restart is always the normal game, and your saved builds aren't touched.

## Rules

- **FS1 A trial.** GIVEN the trial is off, THEN nothing in the game is different. GIVEN you use the stone, THEN the yard reloads with the other bar.
- **FS2 The bar.** GIVEN the trial is on, THEN there are four spells on 1 to 4 and one movement ability on Shift. **[Owner]** Movement abilities only fit on Shift, and nothing else fits there. The two passives stay. One Ultimate at most. **[Guess]**
- **FS3 Any four.** No kind of spell is required. The ability screen still warns when a build has no guard. **[Guess]**
- **FS4 The weapon builds.** Today two or three buttons exist only to build power for a fourth. WHEN the third hit of the weapon's string lands, THEN the weapon builds instead **[Guess]**:
  - Stormcaller: it puts 1 charge on the enemy, of the kind your last spell made (FS7).
  - Ogham Seer: it grows a sapling (FS15).
  - Barrow Knight: it swears the vow your last spell swore. So one kind of spell leads to a Triad, and mixing them to a Weave.
  - Wreck Captain: loads 1 Shot, and calls a sailor if you have none.
  - Grief Binder: curses the enemy, or adds 1 Grief to the curse.
  - Spells that build still do. This replaces AX4's "basics never carve" in the trial only.
- **FS5 Fewer buttons, bigger buttons.** Cooldowns are 40% shorter. The Knight's spells hit 70% harder and the Seer's 5% harder. Numbers: `data/tuning/four_spells.tres`. **[Guess]**
- **FS6 First builds.** Each class starts with something for damage, something for a pack or for staying alive, and something to spend on. The Stormcaller and the Seer have two spenders, because charges and saplings are there to try. The others still carry a spell that stops a cast; with FS13 you can swap it out. **[Guess]**

| Class | 1 | 2 | 3 | 4 | Shift |
| --- | --- | --- | --- | --- | --- |
| Stormcaller | Lightning Bolt | Tidal Surge | Call the Thunderhead | Skyspear | Riptide |
| Barrow Knight | Leeching Strike | Rot Field | Barrow Verdict | Hollow Bash | Deathless Charge |
| Ogham Seer | Thorn Cone | Flower Circle | Shatter | Oathtree | Bound |
| Wreck Captain | Powder Run | Black Broadside | Batten Down | Chain Shot | Slip the Line |
| Grief Binder | Black Needle | Kindly Hex | Toll the Bell | Hush | Widow's Step |

### The Stormcaller's charges

These replace the three vow slots, in the trial only. The wishes are the owner's, from `specs/class-mechanics/spec.md`. The numbers are ours **[Guess]** and live in `data/tuning/storm_charges.tres`.

- **FS7 Two kinds, six in total.** **[Owner]** Water spells put water charges on an enemy, lightning spells put lightning charges, and 6 together is the most. You see them circle above the enemy (drops and stars) and above your bar. An enemy with water on it is Soaked. Building on a full enemy fills Static, also on a single boss. They fade after 15 seconds. **[Guess]**
- **FS8 Spend when you like.** **[Owner]** No minimum: each charge of a spender's own kind adds the same damage, and none at all still hits like a normal spell. Six do something extra:

| Spender | Its own kind | With six |
| --- | --- | --- |
| Call the Thunderhead | lightning | strikes everyone within 8 m |
| Skyspear | what there is most of | lightning: it flies back. Water: it carries small enemies along |
| Hammerfall | what there is most of | stuns small enemies |
| Storm Mantle | both | nothing can knock you back |

- **FS9 The other kind makes you faster.** **[Owner]** Each water charge in a lightning spender gives move speed. Each lightning charge in a water spender gives casting speed. 5% each, for 6 seconds. **[Guess]**
- **FS10 After a kill.** **[Owner]** Up to 3 charges come back and circle you. Each next spell puts one of them on what it hits.
- **FS11 Spreading moves half.** **[Owner]** Hammerfall up close, Hanging Storm from far away. Hanging Storm no longer spends.
- **FS12 Storm Mantle.** **[Owner]** It takes up to 6 charges from enemies within 15 m. Water makes the shield bigger. Each lightning answers one hit on you with lightning on everyone near.

What the other spells add follows `specs/class-mechanics/ability-ideas.md`. Not done from that page: Undertow pulling harder and Squall Hex slowing more with more water, and a new water spender (Skyspear does that job for now). Friends can't see your charges yet, because the trial is for one player.

### The Seer's saplings

These replace the Seer's three vow slots and the pebbles, in the trial only. The wishes are the owner's, from `specs/class-mechanics/spec.md` and `ability-ideas.md`. The numbers and everything marked **[Guess]** are ours. They live in `data/tuning/saplings.tres`.

- **FS14 Little trees that walk with you.** **[Owner]** You always have one Birch, one Rowan and one Hawthorn. Others last 15 seconds. Five is the most, and a sixth replaces the oldest that isn't one of your three. Used ones of your three grow back one at a time, every 4 seconds, in any order. Enemies can't target them. The row above your bar shows them from old to young. A ring shows the time left, and a dot that it sits on somebody.
- **FS15 Spells grow them.** **[Owner]** The third weapon hit grows a Birch or a Hawthorn, whichever you have fewer of **[Guess]**. Thorn Cone and Antler Rush grow a Hawthorn on the enemy, Flower Circle a Birch, Stone Pillar, Petal Cone and Rowan Ward a Rowan, Forest Wall and Spring Stomp a Willow on the nearest enemy.
- **FS16 What each one does when it goes off.** The oldest goes first. **[Owner]**

| Sapling | What it does |
| --- | --- |
| Birch | heals the friend who is hurt the most |
| Rowan | shields the friend it sits on, or who is hurt the most |
| Hawthorn | scratches while it sits on an enemy. Then wraps it: roots a small enemy and makes it bleed |
| Willow | stops a cast and makes the enemy hit softer. You plan it ahead: Stone's Silence uses it where you aim |

- **FS17 Raise and break.** **[Owner]** Flower Circle heals, Stone Pillar blocks and hurts, Forest Wall slows, Grove Circle is the big one. Three can stand, and a fourth replaces the oldest. Shatter breaks the one you aim at, and every sapling within 8 m of it goes off, also those on a friend or enemy there. Shatter stops no cast without a Willow.
- **FS18 Other ways to use them.** Menhir Shot: the 2 oldest ride on the stone. Oathtree: 5 saplings become a treant for 14 seconds that heals who is hurt the most, makes the weakest enemy bleed, and stops one cast every 3 seconds. **[Owner]**
- **FS19 Hooves and antlers.** **[Owner]** Thornquake is a stomp that sets off up to 3 near you, and what you raised nearby answers without breaking. Spring Stomp heals and slows. Antler Rush pushes the first enemy ahead of you: into a pillar or wall it is stunned, and its saplings go off. A boss isn't pushed or stunned, it takes more damage.
- **FS20 The rest of the pool.** **[Guess]** Graft makes one strong sapling of the two oldest. Wayfinder steps to what you raised last. Sacred Grove makes used saplings grow back at once. Passives: seven weaker saplings, faster growing back, a fourth raised thing, or breaking two at once.

The looks are rough stand-ins made by script. Friends can't see them yet, because the trial is for one player.

### Stopping a cast

- **FS13 The hard hit.** GIVEN the trial is on and you are aiming, WHEN you right click an enemy within reach of your weapon, THEN it stops their cast. Every class has it. It comes back after 9 seconds, works while you cast, and costs nothing when you miss. The small button to the right of your spells lights up when it would stop something. With the cursor free (V), right click still turns the camera. Numbers: `data/tuning/hard_hit.tres`. This is our pick for question 1. **[Guess]**

A sixth, rough class exists only in this trial: a sniper with his own rules for left and right click. See `specs/stephens-reiver/spec.md`.

## First measurements

One run each, a simple bot, 40 seconds on a dummy that doesn't hit back, no critical hits. The same bot played both bars: it holds the weapon and presses whatever is ready, from left to right. It isn't a good player, so this only shows that no class fell apart.

| Damage a second | Twelve keys | Four spells |
| --- | --- | --- |
| Stormcaller | 441 (the bot repeats Drench, a person does better) | 838 with charges, spending at 6 (712 with the Tally) |
| Barrow Knight | 921 | 754 |
| Ogham Seer | 915 | 892 with saplings (883 with the Tally) |
| Wreck Captain | 774 | 840 |
| Grief Binder | 1,022 | 1,022 |

Repeat it with `--autotest=four_spells --compare --class=stormcaller`, with and without `--four-spells`.

## Questions for the owner

1. **Stopping a cast.** It takes one of your four spells now. Should it, or should every class get it for free? (Our pick is in the trial now: the hard hit on right click, FS13. To feel the other way, don't right click and put Thunderclap on a key.)
2. **The Ultimate.** Is it one of the four, as in SMITE, or extra? (Our pick: one of the four.)
3. **Your weapon and your spells.** The Stormcaller's weapons already change how you fight (`specs/gearing/storm-weapons.md` in #189). Should the weapon choose one of the four spells? (Our pick: the weapon changes left click only, and you choose all four.)
4. **The Tally.** You wanted the three vow slots gone from every class (`specs/class-mechanics/spec.md`). With four spells that gets easier. Do it in the same step? (Our pick: yes, one class at a time. The Stormcaller in the trial shows it, FS7 to FS12.)

## The way from twelve to four

- [x] FT1 A trial behind a switch, all five classes (FS1 to FS6).
- [ ] FT2 The owner plays it and answers the questions.
- [x] FT3a The Stormcaller's water and lightning charges, in the trial (FS7 to FS12), and the hard hit for every class (FS13).
- [x] FT3c The Seer's walking saplings, in the trial (FS14 to FS20).
- [ ] FT3b The Stormcaller for real, after the owner has played it: about ten spells worth choosing from. Merge the rest into those or make them passives. Never remove an entry from `pool` in `data/classes/`: saved builds and build codes count places in it.
- [ ] FT4 The other four classes, one pull request each.
- [ ] FT5 Look again at enemies and bosses: how many casts must be stopped, how hard hits are without a guard.
- [ ] FT6 Switch over: saves, build codes (a new version letter), the tutorial, party bots, controller, online play. Then remove the twelve-key bar.

## Not in the trial

Controllers (the hard hit has no button there yet), online play, the tutorial (it teaches twelve keys, so it is hidden), and party bots. Ability texts that mention seconds still show the old number; the line above them shows the right one. With the trial Knight of the Balance Stone it hasn't been tested.

## Where it is

Rules: `scripts/combat/four_spells.gd`. Charges: `storm_charges.gd` (counting) and `storm_charges_combat.gd` (spells) next to it, `charge_ring.gd` and `scripts/ui/charge_meter.gd` (what you see). Saplings: `saplings.gd` (counting), `saplings_seer_combat.gd` (spells), `treant.gd`, `scripts/models/sapling_walker.gd` and `scripts/ui/sapling_meter.gd` (what you see). Hard hit: `hard_hit()` in `basic_attack.gd`. Weapon: `weapon_string_done()` in `class_combat.gd`, `wreck_captain_combat.gd` and `grief_binder_combat.gd`. Stone: `scripts/levels/four_spells_stone.gd`. Tests: `four-storm`, `four-knight`, `four-seer`, `four-captain`, `four-binder` in `tests/check.sh`, and FS checks in `tests/unit_tests.gd`.
