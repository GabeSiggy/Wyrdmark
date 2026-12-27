# Spec: how fights look on the ground and on a hit

2026-12-26. From the owner's picks 12 and 13 on the picking board (`art/proposals/picks.md`). \[Guess\] marks a call made without the owner.

> **Pick 12:** "I want to see B and C in game before I make a decision. I want to see more than just lighting example though please"
>
> **Pick 13:** "I kind of want to go with the way SMITE does it. Give each abilits zone a visual indicator and honesty for bosses if it doesn't make sense to have a visual indicator or telegraph, don't add one. It makes the game harder and requires learning and memorization of the bosses. Keep in spell casts though."

Nothing here changes damage, cooldowns, hit areas or boss timing. It changes what you see, and when a held key casts (CL4).

## Words used here

- **Zone:** the piece of ground an ability covers: a circle, a cone, a line or a wall.
- **Zone mark:** the drawing of that zone on the ground.
- **Ground warning** (also "telegraph"): the red shape that shows where an enemy attack will land.
- **Wind-up** (also "tell"): the movement a boss makes before an attack lands.
- **Kind of magic:** lightning, water, grave, healing, nature, stone or weapon.

## Your own abilities

- **CL1 Every zone shows.** GIVEN an ability that covers ground (a circle, cone, line or wall), WHEN it goes off, THEN its zone mark shows on the ground, and the painted edge is exactly the range in the ability's data. An ability that keeps working on the ground (Rot Field, Downpour, Ogham Stone) keeps its mark until it ends.
- **CL2 One owner.** GIVEN any ability, THEN its zone comes from one place, `ClassCombat.zone_of()`, which reads the ability's data. A ground, cone or line ability without a zone fails a test.
- **CL3 Friend and enemy differ in shape, not only colour.** Your marks have a thin edge, a clear middle and small signs that point inward. Enemy warnings keep a thick solid edge, a filled middle and their symbol. Marks are always drawn under warnings.
- **CL4 Look before you cast.** GIVEN "Hold a key to aim" is on, WHEN you hold the key of an ability with a zone, THEN its mark follows your aim, and the ability is used WHEN you let go. A quick tap works as before. Esc, or pressing another ability, puts it away. \[Guess: on from the start. Settings, General turns it off, and then every key casts at once.\]
- **CL5 Never slows a fight.** Interrupts, movement abilities, guards that need no aiming, and abilities without a cooldown that aren't spenders (Pebble Shot, Barrow Cleave) always fire at the press. \[Guess\]
- **CL6 Signs per magic.** Each kind of magic has its own sign: bolt, drop, bone, blossom, leaf, square stone, blade. WHEN `assets/fx/ground/<ability_id>.png` exists, THEN a circle uses that picture instead, so painted art can come in one file at a time.
- **CL7 Friends see your zones,** a little fainter than their own, so a full party doesn't bury the floor. \[Guess\]

When the vows you hold change what a spender covers (a Whirlpool, a Thunderstorm, a Knight's wider cone), the mark shows that shape. Small extra bursts on top of a hit keep their old rings. \[Guess\]

## Boss attacks

- **CL10 The rule.** A boss attack has **no** ground warning when all three are true:
  1. It starts at the boss's own body: a swing, a cone, a slam around it.
  2. The boss has a wind-up you can see for the whole cast.
  3. It has a cast bar.

  Everything else keeps its warning, because nobody could learn it: hits on a random player, things that land away from the boss or fall from the sky, and hazards of the level.
- **CL11 Cast bars stay.** Hiding a warning never hides a cast bar, a shout or a wind-up.
- **CL12 One switch per attack.** Attacks without a warning are listed in `hidden_warnings` in the boss's `.tres`. Take a name out of the list and its red shape is back. A test fails if a hidden attack has no `<name>_cast` time.
- **CL13 The ground tells you afterwards.** WHEN a hidden attack lands, THEN the ground cracks for a moment exactly where it hit, so you can learn its size. \[Guess\]
- **CL14 Only bosses.** Smaller enemies, Mark affixes and level hazards keep their warnings. \[Guess\]

| Boss | Attack | Ground warning | Why |
| --- | --- | --- | --- |
| Brannoc | Hullsmash | **Removed** | He lifts the anchor over his head for 1.8 seconds, with a cast bar |
| Brannoc | Wreck Toss | Kept | It lands on a random player, far from him |
| Brannoc | Harpoon Volley, Undertow, Chained Harpoon | Never had one | Cast bar, shout or chain |
| Morrigh | Devour, Feast, Vow-Hex, Gorge, Blood Scrawl | Never had one | Cast bars and her wind-ups |
| Corran | Unsworn Blade | **Removed** | The sword rises over his shoulder for 1.6 seconds, with a cast bar |
| Corran | Stormbrand | Kept | Lightning from the sky, on a random player |
| Corran | Judgment of the Dead (solo) | Kept | It falls on you, not from his sword |
| Corran | Tidal Crown | Never had one | The whole room, with a shout |

The owner approved this list on 2026-12-26. New bosses fill in the same table in their own dungeon's spec. For Wispmire Hollow, approved at the same time: **removed** for Old Lanthorn's Crook Sweep and Síofra's Name Burst (solo); **kept** for Fiachra's Turf Slam and Torc Throw, which land on a player or fly far from him.

## Spell hits: two versions to try

- **CL20 Three looks, one switch.** GIVEN the hit look is Today, One flash (B) or Own marks (C), THEN every hit you make uses it. It is saved, and it can be changed at the Hit Trial in the Training Yard or in Settings, General. It starts on Today until the owner picks.
- **CL21 One flash (B).** WHEN a hit lands, THEN there is one sharp flash on the spot and a trace that fades. No loose pieces.
- **CL22 Own marks (C).** WHEN a hit lands, THEN each kind of magic leaves its own mark:

  | Kind | What it leaves |
  | --- | --- |
  | Lightning | A thin bolt, then sparks crawl over the wet ground |
  | Water | A crown of drops and rings on the ground |
  | Grave | Dark flecks sink, a pale wisp leaves the body |
  | Healing | Petals rise around whoever is healed |
  | Nature | Thorns and torn leaves |
  | Stone | Chips and dust, and a cracked spot |
  | Weapon | A cut of light and sparks |

- **CL23 The Hit Trial.** GIVEN the Training Yard, WHEN you stand at the Hit Trial, THEN seven straw figures are hit one after another, one per kind, so any class sees all seven. WHEN you press the interact key there, THEN the look changes.
- **CL24 Calm in a big fight.** At most 24 hit effects at once, and at most one per enemy every 0.12 seconds. \[Guess\]
- **CL25 Your screen, your look.** Friends see your hits in the look they chose themselves.

After the owner picks, the other looks, the switch and the Hit Trial are deleted.

## Design

| Piece | What it does |
| --- | --- |
| `scripts/combat/ability_zone.gd` (`AbilityZone`) | A zone as plain data: shape, size, where it is held. No scene nodes, unit tested. |
| `scripts/combat/zone_mark.gd` (`ZoneMark`) | Draws a zone: aiming, live, a short mark, or cracked ground (CL13). |
| `assets/fx/ground/zone_mark.gdshader` | The one drawing program for all shapes: edge, signs, cracks. |
| `scripts/combat/ability_aim.gd` (`AbilityAim`) | Holding a key: shows the mark, casts on release (CL4, CL5). |
| `scripts/combat/hit_look.gd` (`HitLook`) | The hit looks and the bolts (CL20 to CL25). |
| `scripts/levels/hit_trial.gd` (`HitTrial`) | The row of straw figures in the yard (CL23). |
| `BossData.hidden_warnings` | The switch of CL12. `Telegraph` still times the attack and decides who is hit. |
| `data/tuning/combat_look.tres` | Sizes, times and limits. |
| `tools/make_hit_textures.py` | Draws the stand-in pictures in `assets/fx/`. ChatGPT's paintings replace them, same names. |

Class identity rules touched: none. Every class gets its own signs from the magic it already has.

## Tasks

1. **CT1** Boss rule and switch (CL10 to CL14).
2. **CT2** Zones for every ability, aiming, friends (CL1 to CL7).
3. **CT3** Hit looks and the Hit Trial (CL20 to CL25).
4. **CT4** Painted ground shapes and hits from ChatGPT (`art/requests/combat-look.md`).
5. **CT5** After the owner's pick: delete the looks that lost.

## Open questions

1. Which hit look wins, B or C? Or one for normal hits and the other for big ones?
2. Is "hold to aim, let go to cast" good, or should every key cast at once?
