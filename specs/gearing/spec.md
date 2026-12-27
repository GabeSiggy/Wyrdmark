> Copied from the Claude Doc https://claude.ai/artifact/4mTQawJ4GFxMzYV7oKMtrC on 2026-12-16. From now on this file in the repo is the source of truth: change it here (or in a pull request) and code follows it.

# Gearing and runes spec (v1)

Dec 16, 2026 · Gabriel Sigman

## Overview

This spec defines, for Wyrdmark, how gear drops, rolls stats, gets salvaged and enchanted, and gets runes carved into it in v1: one dungeon that scales for 1 to 3 players. It is the first feature spec under the [Game vision spec v0.1](https://claude.ai/artifact/KLFfmvGmuVcWjvbZhswgpE) and follows the requirements, design, tasks layout from the [SDD guide](https://claude.ai/artifact/FMvxhXim6eb35UDY6TjFvG).

Power builds in three layers: gear drops carry the early game, enchants carry mid to late game, and runes top it off as the endgame chase. Every number lives in the Data tables section so it can be tuned without touching the rules. **\[Guess\]** marks a call made without Gabriel's input; each one is a question to confirm, change or delete.

**In scope for v1**

- Item stats and random stat rolls, including one chase item.
- Personal loot per boss (gear 70%, materials 20%, both 10%) and group rolls for rare best-in-slot enchant recipes.
- Salvaging gear into materials, learning recipes, enchanting every slot, and enchant set bonuses.
- Runes: carving, 2-rune fusion with hidden outcome tiers, the recipe book, polishing, and persistence.
- Enchants and runes stacking the same stat.

**Out of scope for v1**

- Difficulty leagues and item level upgrades past the one dungeon.
- Weapon-type runes (later rune family), trading Purple or higher gear, an auction house.
- Mage Tower-style challenges and their reward enchants.
- The full list of 200+ rare rune procs. That brainstorm waits until classes and specs are settled.

## Requirements

These say what the player experiences, never how it is coded. Each story has acceptance criteria written as GIVEN / WHEN / THEN so each one can be tested.

### Loot

**R1 Personal loot.** As a player, I want my own drop from every boss, so I never compete with friends for gear.

- R1.1 GIVEN a boss dies with 1 to 3 players in the party, WHEN loot is rolled, THEN each player gets an independent roll: gear 70%, materials only 20%, gear and materials 10%.
- R1.2 GIVEN I get a gear drop, WHEN it is picked, THEN it comes from that boss's loot table and suits my current class. Filtered by class, not spec, so off-spec gear drops too.
- R1.3 GIVEN the party is 1, 2 or 3 players, WHEN a boss dies, THEN the same loot table and chances apply. (Vision: one shared table across party sizes)

**R2 Random stats.** As a player, I want two copies of the same item to roll differently, so a better copy is worth farming.

- R2.1 GIVEN a gear piece drops, WHEN it is created, THEN it has its fixed base stats plus 2 random secondary stats from that slot's weighted pool, each rolled within a range. \[Guess: 2 secondaries\]
- R2.2 GIVEN I hover a piece, WHEN I already wear one in that slot, THEN I see a side-by-side comparison with the stat differences.

**R3 Chase item.** As a player, I want one rare item in the dungeon worth farming for.

- R3.1 GIVEN the final boss dies, WHEN my gear drop is picked, THEN there is a small chance it is the dungeon's chase item, which has a unique effect no other piece has.

**R4 Group roll for rare recipes.** As a party, we want rare best-in-slot enchant recipes to drop once for the group and go to the highest roll.

- R4.1 GIVEN a rare recipe drops, WHEN the roll window opens, THEN each player can choose Main Spec, Off Spec, Greed (take it to sell for gold) or Pass within 30 seconds. Main Spec is only offered if the item suits the spec I am playing in this run. \[Guess: 30 s\]
- R4.2 GIVEN players have chosen, WHEN the window closes, THEN only the highest priority with any takers rolls (Main Spec first, then Off Spec, then Greed); each of them gets a 1 to 100 roll, all rolls are shown, and the highest wins. Ties reroll between the tied players.
- R4.3 GIVEN I am solo, or I am the only player in the top priority, WHEN the recipe drops, THEN I get it without a roll.
- R4.4 GIVEN everyone passes, WHEN the window closes, THEN the recipe is given to one random party member, who can learn it or sell it to a vendor for gold.

**R15 Wyrd (rising luck).** As a player, I want repeat clears and special feats to raise my odds, so farming always moves me forward.

- R15.1 GIVEN I clear the dungeon on a harder difficulty tier, WHEN I clear it again, THEN I gain a small stacking buff to drop rates for my lowest item level slot. It never resets on a timer; it resets only when that slot is upgraded, then starts building on my next lowest slot.
- R15.2 GIVEN the dungeon has feats (special challenges, like Destiny 2's triumphs), WHEN I complete a feat during a run, THEN my chance at that dungeon's super rare enchant recipes goes up.
- R15.3 GIVEN I keep clearing dungeons, WHEN gear drops for me, THEN a hidden weighting favors my lowest item level slot more with each clear. Players are never shown this number.

**R16 Sharing gear.** As a player, I want to pass lower-rarity gear to friends and my alts, while top gear stays earned.

- R16.1 GIVEN a White, Green or Blue piece, WHEN I trade it to a friend or mail it to one of my alts, THEN it moves with its rolled stats, enchant and runes intact.
- R16.2 GIVEN a Purple, Orange or Cyan piece, WHEN I try to trade or mail it, THEN I am told it is bound to this character.
- R16.3 Each character has one class. Alts are separate characters, so sharing gear is how a new alt gets a head start.

### Salvaging and enchanting

**R5 Salvage.** As a player, I want to break unwanted gear into materials.

- R5.1 GIVEN a piece in my bags with no runes, WHEN I salvage it and confirm, THEN it is destroyed and I get materials based on its rarity.
- R5.2 GIVEN the piece has runes or an enchant, WHEN I salvage it, THEN I see a warning that they are lost too, and must confirm again.

**R6 Learn and apply enchants.** As a player, I want to learn enchant recipes and put them on any slot.

- R6.1 GIVEN I own a recipe item, WHEN I use it, THEN the recipe is added to my enchant book for good and the item is consumed.
- R6.2 GIVEN I know a recipe and have its materials, WHEN I enchant a piece in a matching slot, THEN the materials are spent and the enchant applies.
- R6.3 GIVEN the piece already has an enchant, WHEN I apply a new one, THEN I am warned and the old one is replaced. One enchant per piece.

**R7 Enchant set bonuses.** As a player, I want matching enchants across slots to unlock set bonuses, since gear has none.

- R7.1 GIVEN I wear enchants from the same enchant set on 2 or 4 pieces, WHEN I look at my character, THEN the matching set bonus is active and shown. \[Guess: 2 and 4 piece thresholds\]

### Runes

**R8 Carve a rune.** As a player, I want to carve a rune into a piece for extra stats.

- R8.1 GIVEN a piece with no runes and a rune stone in my bags, WHEN I carve it, THEN the rune's stats roll within its range and the stone is consumed.
- R8.2 GIVEN a piece with one rune, WHEN I choose a second rune, THEN I see a fusion preview before I confirm.

**R9 Fuse two runes.** As a player, I want two runes on one piece to fuse into a hybrid with a twist, so carving feels like a gamble worth chasing.

- R9.1 GIVEN I have never fused this pair, WHEN I preview it, THEN the result shows as "???", tinted in the class color if the fusion is class-specific.
- R9.2 GIVEN I have fused this pair before, WHEN I preview it, THEN I see the fusion family and the outcome tiers I have discovered, with their chances. Tiers I have not rolled yet stay "???", and a counter shows how many I have found (for example "2 of 5 found").
- R9.3 GIVEN I confirm the second carve, WHEN it resolves, THEN the two runes become one fused rune, an outcome tier is rolled, its stats roll inside the tier's ranges, and the piece is marked maxed.
- R9.4 GIVEN a piece is maxed, WHEN I try to carve, THEN I am told it must be polished first.

**R10 Recipe book.** As a player, I want a book that records only the fusions I have found.

- R10.1 GIVEN I roll a fusion tier for the first time, WHEN the carve resolves, THEN that pair and tier are added to my recipe book with a discovery flourish.
- R10.2 GIVEN I open the book, WHEN I browse it, THEN I see only discovered pairs and tiers. Nothing undiscovered is listed.

**R11 Polish.** As a player, I want to polish a piece to wipe its runes and start over.

- R11.1 GIVEN a piece with one or more runes and a polish item, WHEN I polish and confirm, THEN all runes are removed, the polish item is consumed, and the enchant stays.
- R11.2 GIVEN I need a polish item, WHEN I visit the material merchant, THEN I can buy one for gold. Bosses can also drop them.

**R12 Runes persist.** As a player, I want runes to stay on a piece wherever it goes.

- R12.1 GIVEN a piece has runes, WHEN I unequip it, bag it, bank it, or log out, THEN its runes and rolled values are unchanged.

### Stacking and safety

**R13 Same-stat stacking.** As a player, I want an enchant and a rune to boost the same stat on one piece.

- R13.1 GIVEN a piece has a Haste enchant and a Haste rune, WHEN I check my stats, THEN both values add to my total.

**R14 Life-saving procs.** As a solo player, I want a rune that saves my life to never count as a wipe.

- R14.1 GIVEN I am solo and a life-saving proc (such as Phoenix Rebirth) reverses my death, WHEN the encounter checks for failure, THEN it does not fail. It only fails if I stay dead.
  - R14.2 GIVEN I am in a group, WHEN players die, THEN the encounter fails only when every party member is dead and nobody has a way to resurrect.

### Stats in fights

Added 2026-12-26. Until then only item level counted, and stats, enchants and vows were text. Every number below is a first guess **\[Guess\]** and lives in `data/progression/gear_stats.tres` unless it says otherwise.

**R17 Item level by rarity.** As a player, I want a Blue to beat a Green, so a better colour is worth farming.

- R17.1 GIVEN a gear piece drops, WHEN it is created, THEN its item level is its rarity's level from the "Slots and rarity" table plus the Mark's bonus.
- R17.2 GIVEN a Mark run, WHEN gear drops, THEN the bonus is +0 at Mark 1 and +2 for each Mark above it, because a Mark also raises rarity one step (`data/difficulty/marks.tres`). A Purple at Mark 10 is item level 128.

**R18 Random stats count.** As a player, I want the stats on my gear to change how I fight.

- R18.1 GIVEN a piece drops, WHEN its stats roll, THEN each is 80% to 120% of the middle roll: 40 points at item level 100, and 2% more or less for each item level above or below it. White rolls 1 stat, everything else 2.
- R18.2 GIVEN a stat rolled 110% or more of the middle, WHEN I look at the piece, THEN that stat is shown in gold.
- R18.3 GIVEN I wear gear, WHEN I fight, THEN my points add up and do what the "What 100 points give" table says.
- R18.4 GIVEN I have Crit from gear, WHEN I heal, THEN the heal can crit by that chance. Without gear Crit, heals never crit, as before.
- R18.5 GIVEN a gear level is forced with F7, WHEN I fight, THEN worn stats, enchants and vows add nothing. Those levels stand for finished gear.

**R19 Element vows.** As a player, I want an element vow to suit some builds and some places better than others.

- R19.1 GIVEN I wear a Fire, Frost, Storm or Earth vow, WHEN I hit with a matching school, THEN I do its full percent more damage. Fire matches fire, Frost matches water and frost, Storm matches lightning, Earth matches nature and stone.
- R19.2 GIVEN the same vow, WHEN I hit with any other school, THEN I get half of it, so no class is locked out of an element.
- R19.3 GIVEN the target is Soaked, WHEN I hit it, THEN Fire vows keep only a quarter, Frost gives 1.1 times and Storm 1.2 times as much. GIVEN it stands on peat, THEN Earth and Fire give 1.25 times as much.

**R20 Enchants hold numbers.** As a player, I want an enchant to do what its text says.

- R20.1 GIVEN I wear an enchanted piece, WHEN I fight, THEN its stats add to mine and its effects are on.
- R20.2 GIVEN I read an enchant, WHEN the game shows what it does, THEN the text is made from the numbers, so the two can't disagree.
- R20.3 An enchant is data in `data/hub/runewick.tres`: `stats`, `effects`, `text` and `set`, all optional. A new kind of effect, such as an extra slot in the Tally, needs a name in `GearStats.EFFECTS` and code that reads it. A test fails on a name the game doesn't know.

**R21 Designed bargains.** As a player, I want Phoenix and Pure vows to do what they promise.

- R21.1 GIVEN I wear a Twisted or Overcharged Phoenix, WHEN I use an ability on the global cooldown, THEN I gain 1 Burning, up to 20. Each stack costs 0.5% of my max health a second. Stacks fade 1 a second while I move and 0.5 while I stand still. Getting Soaked puts it out, and it can't start while I am Soaked (dungeon spec D25).
- R21.2 GIVEN I wear a Blessed Phoenix, WHEN I crit, THEN my Fire vows give +0.6% more, up to +3%, for 8 seconds. Water puts this out too.
- R21.3 GIVEN I wear a Mythic Phoenix, WHEN I use an ability on the global cooldown, THEN there is a 2% chance to open a 20 second window in which my casts set me Burning. If I would die while Burning in it, I rise at full health and mana with +25% crit damage for 10 seconds. This happens at most once every 15 minutes.
- R21.4 GIVEN I wear a drained Pure vow, WHEN my stats add up, THEN one other random secondary stat loses 5%. The piece names it. GIVEN a fluctuating Pure vow, THEN its stat climbs from +10 to +30 and back, 1 point a second.
- R21.5 The other 54 pairs give their stats, and their twist still says "not designed yet". That waits for the rare proc brainstorm.

**R22 See what gear does.** As a player, I want to read what a piece does before I wear it.

- R22.1 GIVEN the bag is open, WHEN I read it, THEN I see the stats, enchant and vows on each piece, my totals, what they do in a fight, and how far each enchant set is.
- R22.2 GIVEN a piece in the bag, WHEN I read it, THEN "If you wear it" lists every stat I would gain or lose.
- R22.3 GIVEN I am at the workshop or the oath bench, WHEN I pick a piece, THEN I can pick one I wear as well as one in my bag, and the change counts at once.

**R23 Old saves.** As a player, I want gear from before this change to keep its worth.

- R23.1 GIVEN a save from before this change, WHEN it loads, THEN each piece's written stats become real ones, its item level rises to its rarity's level but never drops, and its element vows shrink to today's range (times 0.6).

**R24 Together.** As a party, we want everyone's gear to count.

- R24.1 GIVEN a co-op party, WHEN a friend hits, heals or gets hit, THEN their own game does the sums with their own gear and sends the result, so nobody's gear is counted twice or left out.

## Design

The server owns every item, roll and recipe; the client only displays them and sends requests. \[Guess: server-authoritative, as in the party system example\] Every random roll happens on the server so nobody can reroll by reconnecting.

### Item lifecycle

1. A boss dies and the server rolls personal loot for each player (gear, materials, or both).
2. A gear drop picks an item template from the boss table, then rolls its secondary stats.
3. The player equips it, enchants it, and carves up to 2 runes into it.
4. Later the player polishes it to wipe its runes and carve again, or salvages it into materials.

### Data model

| Thing | Fields | Notes |
| --- | --- | --- |
| ItemTemplate | id, name, slot, rarity, itemLevel, baseStats, secondaryPool, uniqueEffect? | Authored data. uniqueEffect only on the chase item. |
| ItemInstance | id, templateId, ownerId, rolledSecondaries\[\], enchant?, runeState, location | One per real item. location = equipped, bag or bank. Purple and above are bound to the character on pickup. |
| RuneState | empty, or single(runeId, rolledValues), or fused(fusionId, tierId, rolledValues, procIds\[\]) | Stored on the ItemInstance, so runes travel with it (R12). fused means maxed. |
| EnchantRecipe | id, slot, statBonus, setId?, matCost, source | source = vendor, trash or boss. |
| RuneTemplate | id, family (stat or element), statRange | One per stat and one per element in v1. |
| FusionRecipe | id, runeA, runeB, familyName, tiers\[\] | Unordered pair: Fire + Haste equals Haste + Fire. |
| FusionTier | id, name, chance, statRanges, twist, isLifeSaving | Twist = drawback, buff or proc. |
| PlayerBook | knownEnchants\[\], discoveredFusions{pair: tierIds\[\]} | Per account. Class-specific fusions are saved per class: they appear only for characters of a class that has found them. |

### Item stats and random rolls

- Every piece has a stat budget set by its item level and slot. Base stats (Stamina plus the class's main stat) take a fixed share; the rest goes to 2 secondary stats.
- Secondaries are drawn without repeats from the slot's weighted pool, then each rolls between 80% and 120% of its share. \[Guess: range\]
- A roll at 110% or more is shown in gold, so good copies stand out. \[Guess\]
- The chase item uses the same budget plus its unique effect, so it is exciting without breaking balance.

### Loot

- Each player's roll is independent, so 3 players can all get gear from one kill.
- Wyrd, a fate meter that builds with clears, sits on top of the base chances (R15). It has three parts: a stacking drop-rate buff from repeat clears on harder tiers, feats that raise the chance of that dungeon's super rare enchant recipes, and a hidden weighting toward the player's lowest item level slot that grows with each clear.
- Rare recipes are rolled once per kill for the whole party, separate from personal loot. When one drops, the Main Spec / Off Spec / Greed window from R4 opens. The server knows each player's spec for the run, so it only offers Main Spec to players it fits.
- Polish items and rune stones are part of the materials drop. Rune stones drop only from bosses and are never sold, which keeps runes the endgame focus.

### Salvaging and enchanting

- Salvage yields depend on rarity; higher rarity adds rarer materials. Materials pay for enchants and polish items.
- Recipes are learned once and kept forever. Applying one costs materials each time.
- An enchant can belong to an enchant set. The set bonus counts matching enchants across worn gear, so swapping gear keeps the bonus only if the enchants come along.
- v1 ships one enchant set to prove the idea. \[Guess\]

### Runes and fusion

- Carving needs a rune stone of that rune type. One rune is predictable: its stats roll inside its range and nothing else happens.
- Carving a second rune runs the fusion: look up the FusionRecipe for the pair, roll a tier by its chance, roll stats inside that tier's ranges, then replace both runes with the fused rune.
- Every pair has a fusion family, even if nobody has designed its twist yet. Undesigned pairs use the default tier template in Data tables, so the full table is always valid while the rare procs are brainstormed later.
- Carving the same rune twice (Fire + Fire) makes a Pure fusion with its own tier table (see Same-rune fusion in Data tables).
- The preview shows "???" for an undiscovered pair. If the pair is class-specific, the "???" shows in that class's color. A discovered pair shows its family name and the tiers found so far, with chances. Undiscovered tiers show as "???" too, which keeps the secret recipe feel. A "X of Y found" counter tells players how many tiers are left to hunt.
- Polishing sets RuneState back to empty and leaves the enchant alone.

### Stacking enchants and runes

Enchants and runes add to the same stat with no special cap. Overall power is held in check by the per-piece budget and by tuning the rune ranges. \[Guess: no diminishing returns in v1\]

### Life-saving procs

A fused rune tier can be flagged isLifeSaving (Mythic Phoenix Rebirth). When one fires, the player is revived and the death is erased from the encounter's failure check in solo content. In group content the encounter fails only when every party member is dead and nobody has a way to resurrect.

### Edge cases

- A disconnect mid-carve: the server either finished the roll or did not; the client shows the stored result on reconnect, so there is no reroll.
- Full bags at loot time: the drop goes to a mailbox in the hub. \[Guess\]
- Salvaging a piece with a fused Mythic rune needs a typed confirmation. \[Guess\]

## Data tables

These become data files in the game (for example `data/gearing/*.json`), so tuning never needs a code change. Every number is a starting point; confirmed numbers have no \[Guess\] tag.

### Slots and rarity

| Slot | Notes |
| --- | --- |
| Head, Shoulders, Chest, Hands, Waist, Legs, Feet | Armor slots |
| Weapon | One slot in v1; rings, neck and off-hands later |

| Rarity | Item level | Secondary stats | Tradeable | Where it drops |
| --- | --- | --- | --- | --- |
| White (Common) | 95 | 1 | Yes | Trash \[Guess\] |
| Green (Uncommon) | 100 | 2 | Yes | Trash, boss 1 \[Guess\] |
| Blue (Rare) | 105 | 2 | Yes | Bosses 1 to 3 \[Guess\] |
| Purple (Epic) | 110 | 2 | No, bound on pickup | Bosses 2 to 3 \[Guess\] |
| Orange (Legendary) | 110 | 2 plus unique effect | No, bound on pickup | Highest dungeon loot and the chase item: final boss only, 2% of gear drops \[Guess\] |
| Cyan (class-specific) | 115 \[Guess\] | 2 plus a class-specific effect | No, bound on pickup | High-tier content only, for one class. Harder dungeon tiers: very low chance, 0.1% of gear drops \[Guess\]. Solo Tower challenge (later): slightly higher, 0.5% \[Guess\] |

### Stats

| Stat | Kind | Secondary pool weight |
| --- | --- | --- |
| Stamina | Base | Fixed share |
| Main stat (per class family) | Base | Fixed share |
| Crit | Secondary | 30 \[Guess\] |
| Haste | Secondary | 30 \[Guess\] |
| Mastery | Secondary | 20 \[Guess\] |
| Versatility | Secondary | 20 \[Guess\] |

Stat names are placeholders until classes are designed. Main stats are shared by families of classes (for example physical and spell \[Guess\]), so a main-stat enchant, rune or buff can be useless to some classes (class identity spec, I8). Secondary roll range: 80% to 120% of its share of the budget. \[Guess\]

### What 100 points give

| Stat | 100 points give |
| --- | --- |
| Crit | +3.5% chance to crit |
| Haste | casts and the global cooldown are 2.2% faster |
| Might (the main stat) | +1.8% damage and healing |
| Versatility | +1.4% damage and healing, and 0.7% less damage taken (never more than 30% less) |
| Stamina | +2.5% health |
| Mastery, Stormcaller | +3% lightning damage to Soaked enemies |
| Mastery, Barrow Knight | +6% healing on yourself |
| Mastery, Ogham Seer | +8% healing, growing as the friend gets more hurt (full only near death) |

A new class needs its own Mastery line (`mastery_per_100` and `mastery_text`).

How much that comes to for a Stormcaller on Soaked enemies, worked out on paper (100% is the old "Best in slot"):

| Every piece is | Item level only | With its random stats | Plus all enchants | Plus a Storm and Haste bargain on all 8 |
| --- | --- | --- | --- | --- |
| Green 100 | 60% | 68% | 79% | 97% |
| Blue 105 | 75% | 87% | 101% | 122% |
| Purple 110 | 90% | 105% | 122% | 149% |

### Loot

| Roll | Chance |
| --- | --- |
| Gear only | 70% |
| Materials only | 20% |
| Gear and materials | 10% |
| Rare BiS recipe (once per kill, group roll) | 5% per boss \[Guess\] |
| Polish item in a materials drop | 15% \[Guess\] |
| Rune stone in a materials drop | Bosses only: 50%, 1 to 2 stones \[Guess chance\] |
| Main Spec / Off Spec / Greed window | 30 s \[Guess\] |

| Wyrd part | Effect |
| --- | --- |
| Completion streak | +0.05% drop chance for your lowest item level slot per clear on a harder tier. Linear and uncapped. Resets only when that slot is upgraded, then moves to the next lowest slot. |
| Feats | All feats in a run add up to at most +10 points on that dungeon's super rare recipe chance (5% base), for that run only. Saltgrave Barrow has 8 feats, so +1.25 each. Feats do not affect the Orange chase item. |
| Hidden slot weighting | +0.05% weight toward the lowest item level slot per repeat clear. Linear and uncapped, so even very bad luck ends eventually. Same reset rule. Never shown to players. |

Super rare recipe luck also builds +0.05 points per clear, permanent and uncapped. Feat and clear bonuses only apply to super rare recipes you have not won yet; once won, that recipe drops back to its base chance. Hard mode is now the Mark ladder (`specs/mark-ladder/spec.md`); the clear streak and Cyan drops live at Mark 1 and higher. See the [Saltgrave Barrow dungeon spec](https://claude.ai/artifact/XP1amQDumrB5zmk9JfZonx).

The math: bonuses add, they never multiply, so growth stays linear. 100 clears without an upgrade adds +5%; 200 clears adds +10%.

Increments stay small on purpose so drops still feel like a lucky roll. Reading of Gabriel's answer: both the streak and the hidden weighting follow the lowest slot and reset only on that slot's upgrade.

### Salvage yields

Material names should read easily without knowing Norse myth.

| Rarity salvaged | Rune Dust | Sigil Shards | Threadlight |
| --- | --- | --- | --- |
| White | 1 to 2 | 0 | 0 |
| Green | 3 to 5 | 0 | 0 |
| Blue | 4 to 6 | 1 to 2 | 0 |
| Purple | 5 to 8 | 2 to 3 | 0 to 1 (25%) |
| Orange | 8 to 10 | 3 to 4 | 1 to 2 |

### Enchant recipe sources

| Source | Drop chance | Power | Cost to apply |
| --- | --- | --- | --- |
| Vendor | Always for sale, 50 gold \[Guess\] | Baseline | 5 Rune Dust \[Guess\] |
| Trash mobs | 0.5% per kill \[Guess\] | Very strong, any class | 10 Dust, 2 Shards \[Guess\] |
| Boss (group roll) | 5% per kill \[Guess\] | BiS for one class and slot | 15 Dust, 3 Shards, 1 Threadlight \[Guess\] |

Enchant set bonus in v1: one set, bonus at 2 and 4 matching enchants. \[Guess\]

| Enchant today | Gives \[Guess\] |
| --- | --- |
| Tidebound: Hands, Feet, Legs, Chest | +40 Crit, Haste, Mastery, Versatility, in that order |
| Undertow Coil (Waist) | +70 Mastery, +40 Haste |
| Rune-Eater's Hunger (Weapon) | +70 Might, +40 Crit |
| Stormbrand Crown (Head) | +70 Haste, +40 Crit |

The last three are stand-ins until the new boss loot replaces them.

### Runes in v1

| Rune | Family | Single-rune roll |
| --- | --- | --- |
| Stamina, Main stat, Crit, Haste, Mastery, Versatility | Stat | 50 to 100 of that stat \[Guess\] |
| Fire, Frost, Storm, Earth | Element | 1.2% to 2.4% bonus damage of that element, half on other hits (R19) \[Guess\] |

10 runes make 55 unordered pairs, counting same-rune pairs. Each pair needs an entry in the fusion table, so the default template below covers any pair not yet designed.

### Fusion tier template

The Fire + Haste (Phoenix) family is the worked example; the percentages are confirmed, tier names are \[Guess\].

| Tier | Chance | Stats | Twist | Phoenix example |
| --- | --- | --- | --- | --- |
| Plain | 60% | 40% to 80% of each rune | None | Fire and haste blended |
| Twisted | 30% | 60% to 100% of each rune | A drawback tied to the pair | Phoenix: each cast adds a Burning stack on you; decays 1 per second moving, 0.5 standing still |
| Overcharged | 6% | Max of each rune | The same drawback | Max stats plus Burning |
| Blessed | 3% | Max of each rune | A buff, no drawback | Max stats plus a stacking fire buff on crit |
| Mythic | 1% | Max of each rune | A unique proc, often life-saving | Rebirth: random proc opens a 20 s window; dying while Burning in it revives you at full health and mana with a 10 s crit damage buff. 15 min cooldown. |

Phoenix numbers, to tune in playtests, are in R21. Rebirth has a 2% chance per ability of any element, not only fire, so every class can use it. \[Guess\]

### Same-rune fusion (Pure)

| Tier | Chance | Result |
| --- | --- | --- |
| Pure | 60% | The rune's stat, boosted, no twist |
| Pure, drained | 30% | Pure, plus a small decrease to one random other secondary stat |
| Pure, fluctuating | 10% | Pure, plus a fluctuating bonus to the stat that climbs 1 per second from +10 to +30, then falls 1 per second back to +10, and repeats |

Open: the boost size for Pure and the size of the drain. \[Guess: Pure = 150% of one rune; drain = 5% of the other stat\]

### Polish

| Source | Price or chance |
| --- | --- |
| Material merchant | 200 gold \[Guess\] |
| Boss materials drop | 15% \[Guess\] |

## Tasks

Each task is small enough to build and test on its own, in this order. The R numbers say which acceptance criteria it must pass. The engine is not chosen yet, so tasks stay engine-neutral.

- [x] T1 Load the data tables from data files and validate them (every rune pair has a fusion entry, tier chances sum to 100%). Covers all tables.
- [x] T2 ItemTemplate and ItemInstance with secondary stat rolls and a tooltip with comparison. R2
- [ ] T3 Personal loot roll per player on boss death, with the 70/20/10 split, class filtering, completion streak, feats and hidden slot weighting. R1, R3, R15
- [ ] T4 Bags, bank and equip slots that keep every ItemInstance field intact. R12
- [ ] T5 Salvage with warnings and rarity-based yields. R5
- [x] T6 Enchant book: learn recipes, apply and replace enchants, pay materials. R6
- [x] T7 Enchant set bonuses counted from worn gear. R7
- [ ] T8 Group Main Spec / Off Spec / Greed roll window for rare recipes, including solo auto-win and ties. R4
- [x] T9 Single rune carving with rune stones. R8
- [x] T10 Fusion: preview with "???", tier roll, fused rune, maxed piece. R9
- [x] T11 Recipe book that records discovered pairs and tiers. R10
- [x] T12 Polish item, material merchant, and polish drops. R11
- [x] T13 Stat totals that add enchants and runes on the same stat. R13
- [x] T14 Phoenix family twists (Burning, crit buff, Rebirth) and the solo life-saving rule. R14
- [ ] T15 A loot simulator that runs 10,000 boss kills and prints drop rates, to check the tables before playtesting. \[Guess: worth it early\]
- [x] T16 Stats, enchants, sets and vows in fights, shown in the bag and at both benches, with old saves brought up to date. R17 to R24
- [ ] T17 The other 54 bargains' twists, after the rare proc brainstorm. R21.5

## Open questions

- Are the sizes in "What 100 points give" right? They need a playtest.

The v1 feats are listed in the Saltgrave Barrow dungeon spec.
