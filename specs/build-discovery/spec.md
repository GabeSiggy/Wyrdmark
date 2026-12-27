# Build discovery spec: loadouts, secret rune fusions and build sharing

Dec 20, 2026 · written for Gabriel Sigman

## Overview

Wyrdmark's long game is finding builds: which abilities you slot, which runes you carve into your gear, and what those runes turn into when they fuse. This spec finishes three pieces of that and ties them together:

1. **Loadouts.** The Neverwinter-style bar from the classes spec ("Ability loadouts", C16 to C24) becomes real: a loadout screen, 3 saved loadouts, and the bar reading from the loadout.
2. **Secret rune fusions.** Carving runes into gear and fusing two of them, with every result hidden as **???** until you roll it (gearing spec R8 to R10). Discoveries go into a recipe book.
3. **Build sharing.** A short text code for a loadout that you can copy, paste into Discord and load on another character.

This spec does not repeat the rules already in the classes spec and the gearing spec. It points to them by ID and adds what is new. New IDs start with **B** (requirements) and **BT** (tasks) so they don't clash with other specs.

**In scope:** the loadout system and screen, build codes, rune carving and fusion on gear in your bag, the recipe book, polishing, and the first batch of pool abilities each class needs for its default loadout.

**Out of scope (later):** rune stats changing your combat numbers (that waits for the stat system, gearing T13), fusion twists other than the default template (the 200+ rare procs brainstorm), the material merchant, sharing gear or rune setups in a build code, and key rebinding.

## How it fits together

- **Loadout** is pure logic (no scene nodes), so it can be unit tested: slot layout, slot rules, saves and the build code.
- **Ability pool** is data. Each class file (`data/classes/<class>.tres`) lists its pool and its default loadout. Each ability file says which slot kind it fits.
- **Rune fusion** is pure logic too: a rune table, a fusion table, a tier roll and a recipe book. The carving bench and the book are just windows on top of it.
- **Builds feed each other.** A loadout picks how you fight; runes push the numbers you care about; and a dungeon's environment (Saltgrave's water) decides which build is best there. Sharing a code lets friends try each other's answers.

## Requirements

### Loadouts

The classes spec rules C16 to C24 apply as written. These add what the build needs.

- **B1 Bar layout.** GIVEN any class, WHEN the game starts, THEN the bar has 12 buttons. The default loadouts fill them in this order (since 2026-12-25 any ability can go on any key, see `specs/ability-screen/spec.md` U1): Core 1, Core 2, Flex 3, Flex 4, second Spender 5, Spender 6, Ultimate Q, Interrupt R, Movement Shift, Guard T, Guard F, Role G, plus 2 passive slots with no key. A class with no role ability (the Stormcaller) has a skill there.
- **B2 Bar reads the loadout.** GIVEN a saved loadout, WHEN it becomes active, THEN each key fires the ability in its slot, the action bar shows those abilities, and only slotted passives work.
- **B3 Loadout screen.** GIVEN the player presses **P** out of combat, WHEN the screen opens, THEN it shows the 12 slots and 2 passive slots, the class pool grouped by slot kind with a Melee, Ranged or Any tag, and each ability's tooltip with its "Pairs with" list. Clicking a slot and then an ability puts it there. (The screen was rebuilt on 2026-12-25: `specs/ability-screen/spec.md`, U8 to U20.)
- **B4 Save slots.** GIVEN the loadout screen, WHEN the player picks loadout 1, 2 or 3, THEN that loadout becomes active (C19, C22). Changes save to disk when the screen closes or a slot changes.
- **B5 Per class.** GIVEN the player switches class at a class stone, WHEN the new class loads, THEN it has its own 3 loadouts, kept separately from the other classes'.
- **B6 Unbuilt abilities.** GIVEN an ability that is listed in the classes spec but not built yet, WHEN the loadout screen opens, THEN it does not appear in the pool. Only built abilities can be slotted.

### Build sharing

- **B7 Build code.** GIVEN an active loadout, WHEN the player clicks **Copy build code**, THEN a short code like `WM1-SC-12A4B5C6D7E8F0-KL-Q` is put on the clipboard. It holds the code version, the class, every slot and both passives, and a check letter.
- **B8 Load a code.** GIVEN a valid code for the player's class, WHEN they paste it and click **Load code**, THEN the active loadout becomes that build (still following C19 swap timing).
- **B9 Bad codes.** GIVEN a code with a wrong check letter, an unknown version, a passive on a key, two Ultimates, or no builder or spender (U1 to U3), WHEN it is loaded, THEN it is refused with a plain message and the loadout is unchanged.
- **B10 Wrong class.** GIVEN a code for another class, WHEN it is loaded, THEN it is refused with "This build is for the <class>."
- **B11 Stable codes.** GIVEN a code made today, WHEN new abilities are added to a class pool later, THEN the old code still loads the same build. (New abilities go at the end of the pool list; nothing is ever removed or reordered.)

### Rune carving and secret fusions

Gearing spec R8 (carve), R9 (fuse, with ??? previews), R10 (recipe book), R11 (polish) and R12 (runes persist) apply. These add how v1 shows them.

- **B12 Carving bench.** GIVEN the player is in the Training Yard, WHEN they press E at the carving bench, THEN a window lists the gear they wear and the gear in their bag, the rune stones they hold, and the selected piece's runes.
- **B13 One rune.** GIVEN a piece with no runes, WHEN the player carves a rune stone into it, THEN the rune's value rolls inside its range, the stone is used up, and the piece shows the rune.
- **B14 Preview before fusing.** GIVEN a piece with one rune and a second stone selected, WHEN the preview shows, THEN an undiscovered pair reads "???", a discovered pair shows its family name, each found tier with its chance, every unfound tier as "???", and "X of Y found".
- **B15 Fuse.** GIVEN the player confirms the second carve, WHEN it resolves, THEN a tier is rolled by the pair's chances, the two runes become one fused rune with that tier, the piece is maxed, and a first-time tier gets a discovery flourish and enters the recipe book.
- **B16 Account-wide discovery.** GIVEN a fusion tier was found on any character, WHEN any character (any class) previews that pair, THEN it shows as found. Class-specific fusions are the exception (gearing spec): they show only for the class that found them.
- **B17 Recipe book.** GIVEN the player presses **J**, WHEN the book opens, THEN it lists only discovered pairs and tiers, with a total "X of Y fusions found" line. Nothing undiscovered is named.
- **B18 Polish.** GIVEN a piece with runes and Polishing Grit in the bag, WHEN the player polishes it at the bench and confirms, THEN all runes are removed and one Polishing Grit is used up.
- **B19 Runes stay.** GIVEN a carved piece, WHEN the game is closed and reopened, THEN the piece still has its runes and rolled values (R12).

### Pool abilities

- **B20 Defaults are complete.** GIVEN each class's default loadout from the classes spec (the bold names), WHEN the game loads, THEN every ability in it is built and the loadout passes C16 and C18.
- **B21 Real choice.** GIVEN any class, WHEN the loadout screen opens, THEN Core and Flex together offer more abilities than their 5 slots, Movement offers at least 2, and there are at least 4 passives to pick 2 from. (Second Ultimate and Guard picks for every class come with BT10.)

### The last pool abilities and combos (BT10, 2026-12-24)

Plain words first: these are the abilities from the classes spec's "more abilities" tables that were still missing, and the combos that need them. Numbers live in the ability files (`data/abilities/<class>/`) and in `data/tuning/loadout_tuning.tres`.

Stormcaller

- **B22 Waterspout.** GIVEN a target, WHEN Waterspout lands, THEN it is Lifted for 3s: trash is also stunned, a boss is not **[Guess]** (A201), and every lightning hit on a Lifted enemy is a critical hit.
- **B23 Brine Lance.** GIVEN an enemy with a buff from the strip list (Frenzy, Warded, Shelled **[Guess]**, A202), WHEN Brine Lance hits, THEN the first listed buff is removed and the enemy is Soaked. Carves Tide.
- **B24 Undertow.** GIVEN Soaked enemies within 15m of the target, WHEN Undertow is cast, THEN trash is dragged toward the target and every one is slowed 30% for 4s.
- **B25 Riptide reset.** GIVEN the target stands in your Downpour, WHEN Undertow drags enemies to it, THEN each one takes 2s off Downpour's cooldown.
- **B26 Undertow + Breaker.** GIVEN enemies Undertow dragged in the last 4s, WHEN Breaker hits them, THEN their Soak lasts twice as long.
- **B27 Fog Bank.** GIVEN Fog Bank is up (4s), THEN enemies don't pick you as their target or walk to you, and you move 30% faster. Area attacks and telegraphs still hit you **[Guess]** (A203). Your threat is kept, so they find you again after.
- **B28 Thunderbird Form.** GIVEN Thunderbird Form is up (15s), THEN every spell can be cast while moving, and each lightning ability carves one extra Spark.
- **B29 Eye of the storm.** GIVEN Maelstrom is up, WHEN an Overloaded Lightning Bolt chains, THEN every enemy in the chain is hit twice.
- **B30 Grounded.** GIVEN the Bolt's target stands in Electrified Water, WHEN Lightning Bolt hits, THEN every other enemy in that puddle is hit too, with no jump limit. (Not the same as Wispmire's peat "Grounded", see open questions.)
- **B31 Live wire.** GIVEN a Riptide trail from the last 6s, WHEN Static Arc hits an enemy standing on it, THEN the trail becomes Electrified Water for 6s. Older trails do nothing.
- **B32 Ball Lightning and Storm cell.** GIVEN the orb (8s, drifts toward the target), THEN each second it zaps every Soaked, fighting enemy within 6m. Inside your Downpour it zaps every enemy in the rain, Soaked or not. Carves Spark.

Barrow Knight

- **B33 Grave Bargain and Blood price.** WHEN Grave Bargain is used, THEN you pay 20% of current health (it never kills you), gain 30 Grit, and the payment counts as damage taken for Death's Toll.
- **B34 Shroud of the Barrow.** GIVEN the shroud (5s, 20% max health), THEN it soaks magic damage (any school but physical) before health and other shields, never physical damage, and absorbed damage becomes Grit.
- **B35 Hungering Blade.** GIVEN Hungering Blade is up (10s), THEN Leeching Strike has no cooldown and Blood healing is doubled.
- **B36 Wight's Grasp and Grave pit.** WHEN Wight's Grasp is cast, THEN trash within 10m is rooted for 3s (bosses are not **[Guess]**, A201), you gain 5 Grit per enemy rooted, and if any of them stands in your Rot Field you carve a free Grave rune.
- **B37 Raise Thrall.** WHEN Raise Thrall is cast, THEN a Barrow Thrall party bot (tank role, taunts enemies hitting others) fights for 20s. Only one at a time. It is local to your game in co-op **[Guess]** (A204).
- **B38 Open the wound.** GIVEN the target bleeds from Marrow Rend, WHEN a Barrow Verdict spends a Grave rune, THEN the bleed ends and its remaining damage lands at once.
- **B39 King's verdict.** GIVEN Crown of the Barrow King is up, WHEN the Verdict (or, since `specs/spenders/spec.md` SP7, any Knight spender) is a Weave, THEN it keeps its runes and gets all three Triad bonuses (Grave cone, Bone ward, Blood mend). Other Verdicts still count as a Triad of their most common rune.
- **B40 Feast in the rot.** GIVEN you stand in your Rot Field, WHEN you use Death's Toll, THEN it heals 2% of max health more for each enemy in that field.

Ogham Seer

- **B41 Thorn Sling.** Aimed, 1 Pebble: the first enemy where you face takes a hit and bleeds for 10s. Carves Hawthorn. It is a Core ability.
- **B42 Rootbind.** Aimed: the first enemy where you face is rooted for 4s. Bosses are not **[Guess]** (A201).
- **B43 Hawthorn Hedge and Thicket.** WHEN cast, THEN a 10m wall of thorns stands at the reticle across the way you face for 6s; enemies touching it take damage and trash is pushed back. GIVEN a hedge, WHEN a Triad of Hawthorn stone is raised within 8m of it, THEN the hedge lasts as long as the stone.
- **B44 Cairn Burst.** GIVEN one of your stones stands, WHEN Cairn Burst is used, THEN the newest stone fires every pulse it had left at once and crumbles. Refused with no stone.
- **B45 Sacred Grove.** GIVEN Sacred Grove is up (15s), THEN Pebble costs are free (Grind too), every Pebble Shot also plants a Seed Pebble on what it hits, and each Grind also makes one Amber Dust.
- **B46 Amber Dust.** GIVEN you hold Amber Dust, WHEN Dust Scatter is used, THEN one Amber Dust is spent and each ally it heals, and you, lose one harmful effect.
- **B47 Burst of bloom.** GIVEN an ally holds a seed, WHEN Dust Scatter heals them, THEN the seed blooms now for 50% more.
- **B48 Stone storm.** GIVEN you stand inside your own Ogham Stone, WHEN Gravel Storm fires, THEN each pebble lands three times **[Guess]** (A205: "splits into three" is three hits on what it meets, not a spread).
- **B49 Walk the line.** GIVEN Ley Line is slotted and you stand on the line, WHEN Willow Step is used, THEN it goes twice as far and heals each ally on the path.

Action bar (Gabriel, 2026-12-24)

- **B50 Two stacked bars.** GIVEN any class, THEN the action bar is two rows: the bottom row holds slots 1 to 6, the row above holds Q, R, T, F and G. The movement slot (Shift) is a small icon to the left of the bottom row. Keys, tooltips and cooldowns work the same on every slot.

Class identity (I1 to I13): these abilities add no new class or spec, and no party buff. Fog Bank (Stormcaller only), Raise Thrall (a mostly solo tank tool) and Sacred Grove's cleanse stay owned by one class (I4, I9). Undertow, Brine Lance and Storm cell lean on Soaked water, so Saltgrave's water favours them (I12).

## Design

### Loadout data

- `AbilityData` gains `slot_kind` (core, flex, spender, ultimate, interrupt, movement, guard, role, passive), `range_style` (melee, ranged, any) and `pairs_with` (ability ids).
- `ClassData` gains `pool` (every built ability file for the class, in a fixed order that only grows) and `default_loadout` (12 slot files plus 2 passive files, empty string for none). The old `bar` list is replaced by `default_loadout`.
- `Loadout` (`scripts/combat/loadout.gd`) holds 14 ids and knows the layout: `SLOT_KINDS`, `SLOT_ACTIONS`, `KEY_LABELS`. It checks C16 to C18, moves duplicates (C17), turns itself into a Dictionary for saving, and into and out of a build code.
- `LoadoutBook` keeps 3 loadouts and the active index per class. `Game` saves them under `[loadouts]` in the save file.
- `ClassCombat.abilities` stays an array the bar reads, now always 12 long with `null` in empty slots. `ClassCombat.has_passive(id)` is how class code checks a passive. Cooldowns are kept by ability id, so they survive swaps (C20).
- Swap timing (C19): refused while `Player.in_combat()` is true or any boss is engaged.

### Build code format

`WM1-<class>-<slots>-<passives>-<check>`

- `WM1`: format version 1.
- `<class>`: SC Stormcaller, BK Barrow Knight, OS Ogham Seer.
- `<slots>`: 12 characters, one per slot in bar order. `0` is empty; `1` to `9` then `A` to `Z` are positions 1 to 35 in the class pool.
- `<passives>`: 2 characters, the same way.
- `<check>`: one letter from a simple sum of everything before it, so a typo is caught.

Codes are case-insensitive and ignore spaces. Readable, short enough to type, and nothing secret in them.

### Rune data

- `data/runes/rune_table.tres` (`RuneTable`) lists the 10 v1 runes (6 stats, 4 elements) with their single-rune value ranges, the default tier template, the same-rune (Pure) tiers, and family names for all 55 pairs.
- `RuneFusion` (`scripts/items/rune_fusion.gd`) is pure logic: `pair_key`, `preview`, `carve`, `polish`. It reads and writes the `runes` key on a gear Dictionary, so it works on any gear the Bag or a later Equipment holds.
- A gear piece's runes: `{"runes": [{"rune": "Fire", "value": 3.1}]}` for one rune, or `{"runes": [], "fused": {"pair": "Fire+Haste", "family": "Phoenix", "tier": "twisted", "a": "Fire", "b": "Haste", "values": [..]}}` once fused. A fused piece is maxed.
- `RecipeBook` (`scripts/items/recipe_book.gd`) is account-wide: `{pair_key: [tier ids]}`, saved under `[account]` in the save file so every class shares it. Class-specific pairs are saved under the class id.
- Rune stones are the bag materials already dropped by bosses (`Rune stone: Fire`).

### Windows

- **Loadout screen** (P): `scripts/ui/loadout_screen.gd`.
- **Carving bench** (E at the bench in the Training Yard): `scripts/ui/carving_panel.gd`.
- **Recipe book** (J): `scripts/ui/recipe_book_panel.gd`.
- Opening any of them shows the mouse; closing hands control back. None open in combat.

## Data tables

### Default loadouts (from the classes spec bold names)

| Slot | Stormcaller "Tempest" | Barrow Knight "Barrow Warden" | Ogham Seer "Stone Sling" |
| --- | --- | --- | --- |
| Core 1, 2 | Drench, Lightning Bolt | Barrow Cleave, Leeching Strike | Pebble Shot, Dust Scatter |
| Flex 3, 4 | Static Arc, Tidal Surge | Marrow Rend, Rot Field | Seed Pebble, Grind |
| Second spender 5 (spenders spec SP42) | Hammerfall | Grave Volley | Thornquake |
| Spender 6 | Call the Thunderhead | Barrow Verdict | Raise Ogham Stone |
| Ultimate Q | Maelstrom | Crown of the Barrow King | Grove Circle |
| Interrupt R | Thunderclap | Hollow Bash | Stone's Silence |
| Movement Shift | Riptide | Barrow Chains | Willow Step |
| Guard T, F | Tide Barrier, Rain Ward | Death's Toll, Bone Wall | Barkskin Ward, Rowan Ward |
| Role G | Downpour (no role ability yet) | Grave Call | Return from the Mound |
| Passives | Static, Gale Runner | Bone Armor, Chill of the Mound | Ley Line, Deep Pouch |

### Fusion families

Fire + Haste is **Phoenix** (confirmed). The other 54 names are \[Guess\] and live in `rune_table.tres`, so they can be renamed freely. Same-rune pairs are "Pure <rune>".

## Tasks

Each task names the requirements it covers.

- [x] **BT1** `Loadout` and `LoadoutBook` pure classes with unit tests. (C16, C17, C18, C20, C22, B1)
- [x] **BT2** Data: `slot_kind`, `range_style`, `pairs_with` on every ability; `pool` and `default_loadout` on every class. (C23, B6, B20)
- [x] **BT3** Bar and keys read the loadout; Q and G keys; empty slots; `has_passive`. (B1, B2)
- [x] **BT4** Build codes: encode, decode, check letter, errors. Unit tests. (B7 to B11)
- [x] **BT5** Loadout screen with save slots, copy and load code. (B3, B4, B5, C19, C21)
- [x] **BT6** Rune table data, `RuneFusion` and `RecipeBook` with unit tests (every pair has a family, chances sum to 100%). (B13 to B16, B18, gearing T1, T9, T10)
- [x] **BT7** Carving bench and recipe book windows; a test key to get rune stones and a gear piece. (B12, B14, B15, B17, B18, B19, gearing T11)
- [x] **BT8** Default-loadout abilities: Stormcaller Downpour, Static, Gale Runner; Knight Cairn Slam, Crown of the Barrow King, Bone Armor, Chill of the Mound; Seer Seed Pebble, Gravel Storm, Ley Line, Deep Pouch. (B20)
- [x] **BT9** Playstyle abilities and passives (classes spec T18) so each class has real choices, plus their 4 combos (Javelin + Chains, Lantern + Rot Field, Staff + Seed Pebble, Root Sweep + Ogham Stone). (B21)
- [x] **BT10** The rest of each class's "more abilities" table and the combos, a class at a time. (B22 to B49; tests: `--autotest=bt10 --class=<class>` and `--autotest=pool`)
- [x] **BT11** Two stacked action bars with movement as a small icon. (B50)

## As built (2026-12-20)

- Pools now: Stormcaller 21, Barrow Knight 24, Ogham Seer 24 (passives included). The last six (Grave Warcry, Curse of the Grave, Sap Blessing, Birch Blessing, Hawthorn Hex, Squall Hex) are the party buff and curse passives from the group roles work (PR 13); their effects live there. BT10 (2026-12-24) appended Ball Lightning, Brine Lance, Undertow, Waterspout, Fog Bank, Thunderbird Form to the Stormcaller pool (27); Wight's Grasp, Grave Bargain, Hungering Blade, Shroud of the Barrow, Raise Thrall to the Knight pool (29); Thorn Sling, Cairn Burst, Rootbind, Hawthorn Hedge, Sacred Grove to the Seer pool (29). New code: `ball_lightning.gd`, `hawthorn_hedge.gd`, `data/party/barrow_thrall.tres`, and two class hooks in `ClassCombat` (`_forces_crit`, `absorb_school_damage`).
- Tests: `tests/run_tests.gd` (loadout rules, codes, fusion table, carving, book), `--autotest=builds` (windows, swaps, codes and carving in the real game, with screenshots), `--autotest=pool --class=<class>` (every pool ability fires, every passive runs).
- Guesses are logged as A160 to A169 in `docs/ASSUMPTIONS.md`.

## Open questions

- The combo "Grounded" (Bolt in Electrified Water) shares its name with Wispmire's peat "Grounded" (lightning never arcs). Rename one of them?
- Raise Thrall and Fog Bank in co-op: the thrall only exists in its owner's game, and enemies run by the host only lose track of a friend in Fog Bank once the friend's aura reaches the host.

- Keys Q (ultimate) and G (role) are still the classes spec's guesses. Do they feel right?
- Should a build code also carry rune choices once rune stats affect combat?
- Should the carving bench move to the hub when the hub exists? (Assumed yes.)
