# Wyrdmark spender design: 3 to 5 spenders for every class

Research and design report, 2026-12-25. Nothing here is built. Every new number is a **[Guess]** for playtests.

**Words used**

- **Builder:** an ability that carves a rune. **Spender:** an ability that reads the runes and clears the Slate.
- **Triad:** 3 of the same rune. **Weave:** a mix (any mix for the Stormcaller, one of each for the Knight and Seer).
- **Trash:** normal enemies, not bosses. **GCD:** global cooldown, the 1.5s wait between abilities.
- **Anchor:** an ability good enough to build a whole loadout around.

## 1. Short version

- Each class goes from 1 spender to **4**: the current one, unchanged, plus 3 new ones.
- Two of the three are the main set. The third is marked **stretch**: build it last, or drop it.
- The off-range anchors are **Skybreaker** (Stormcaller, melee), **Wraithspear** (Knight, ranged) and **Thornheart Strike** (Seer, melee).
- Each spender answers a different question: how far away, how many enemies, are they Soaked, is my group hurt now or later.

| Class | Current | New | New | Stretch |
| --- | --- | --- | --- | --- |
| Stormcaller | Call the Thunderhead: ranged, Soaked pack | **Skybreaker**: melee, one target, shield | **Rogue Wave**: cone, dry pack, control | **Squall Mantle**: a storm that follows you |
| Barrow Knight | Barrow Verdict: melee, front | **Wraithspear**: ranged | **Wake the Mound**: all around you, better with more enemies | **Barrow Oath**: pure defence |
| Ogham Seer | Raise Ogham Stone: placed, heals over time | **Thornheart Strike**: melee, smart heal | **Menhir Shot**: aimed, instant burst | **Call the Grove**: fires all your stones |

## 2. What other games teach

"Read" means I read a summary of that page made by the fetch tool, not the full page word for word. Guides change with patches.

| Game | What it does | Lesson for us |
| --- | --- | --- |
| Fellowship, Tariq ([guide](https://www.method.gg/fellowship/heroes/tariq/playstyle-and-rotation)) | One Fury bar, three spenders. Culling Strike below 30% health, Hammer Storm at 3+ targets, Skull Crusher at 1 or 2. | Three spenders work when each has a condition you can say in one sentence. |
| Fellowship, Tariq's Schism build (same page) | In that build Skull Crusher is always right, whatever the target count. | A talent can quietly delete a choice. Check gear and passives for this. |
| Fellowship, Rime ([guide](https://www.method.gg/fellowship/heroes/rime/playstyle-and-rotation)) | 5 orbs. Glacial Blast for one target, Ice Comet for many. Spend at 4 or 5 orbs, or in a burst window. | *When* to spend can matter as much as *what* you press. |
| WoW Devastation Evoker ([guide](https://method.gg/guides/devastation-evoker/playstyle-and-rotation)) | Disintegrate at 1 to 3 enemies, Pyre at 4+ stacked. The Scalecommander version mostly prefers one spender. | Target count is clear, but on its own it is a lookup, not a decision. |
| WoW Holy Paladin ([guide](https://www.method.gg/guides/holy-paladin/playstyle-and-rotation)) | Eternal Flame by default, Light of Dawn when single heals would be wasted, Shield of the Righteous for damage (and some mana back) when nobody needs healing. | Best model for the Seer: a healer's damage spender gives a resource back. |
| WoW Holy Power ([wiki](https://warcraft.wiki.gg/wiki/Holy_Power)) | Many spenders share one 3-point price. | A shared price makes spenders easy to compare. |
| WoW Enhancement Shaman ([guide](https://www.method.gg/guides/enhancement-shaman/playstyle-and-rotation)) | 5 stacks is enough to spend, 10 is better. Lightning Bolt becomes Chain Lightning at 2+ targets. | Early spending should work; full spending should be better. |
| WoW Rogue ([2010 column](https://www.engadget.com/2010/08/25/encrypted-text-the-rotation-system/)) | Slice and Dice always up, plus damage and utility finishers such as Kidney Shot. | An upkeep finisher gives rhythm, but "always keep it up" is a chore, not a choice. |
| WoW Deeper Stratagem ([wiki](https://warcraft.wiki.gg/wiki/Deeper_Stratagem)) | +1 maximum combo point, and finishers deal 5% more damage. That bonus was cut from 10% to 5% in 7.1.5. | Direct precedent for extra slots: the side bonus is the easy part to overtune. |
| WoW forum, 7 combo points ([thread](https://us.forums.blizzard.com/en/wow/t/2x-deeper-stratagem/1367695)) | Kidney Shot is said to use only 5 points. Players argue about damage balanced around the bigger maximum. | Control effects need a cap. Do not balance the class around the player who has every extra slot. |
| Blood Death Knight ([guide](https://method.gg/guides/blood-death-knight/playstyle-and-rotation)) | Death Strike: use it to stop a death, or above 75 power so none is wasted. | A tank spender has two good moments: danger and overflow. |
| Final Fantasy XIV Ninja ([wiki](https://ffxiv.consolegameswiki.com/wiki/Ninjutsu)) | The number of signs and the *last* sign choose the spell. | A recipe rule short enough to remember beats a big table. |
| Final Fantasy XIV Samurai ([official guide](https://na.finalfantasyxiv.com/jobguide/samurai/)) | 1, 2 or 3 Sen give a damage-over-time cut, an area cut or a big single hit. | More points can change the *kind* of effect, not only its size. |
| Guild Wars 2 Weaver ([wiki](https://wiki.guildwars2.com/wiki/Dual_Attack), [forum](https://en-forum.guildwars2.com/topic/143118-weaver-great-idea-bad-execution)) | Two elements make a dual attack and order does not matter. Players in the thread complained of slow access and weak, ordinary payoffs. | Six pairs are learnable. A mix has to pay enough for the work. |
| WildStar Esper ([guide](https://www.tentonhammer.com/guides/wildstar-esper-class-guide.amp)) | 1 to 5 points; finishers for burst, a 7s storm, a snare, group heals, and a heal with defence. | One point pool can serve damage and healing. |
| Lost Ark Bard ([guide](https://maxroll.gg/lost-ark/build-guides/support-bard-raid-guide)) | Two songs share a gauge. Damage song usually at 2 bars, healing song at 1. | Different spenders can want different amounts of fuel. |
| Diablo 4 Rogue ([wiki](https://diablo4.wiki.fextralife.com/Combo+Points)) | Points add damage *and* a flavour: arrows, knockdown or movement speed. | Each rune should change something you can see. |
| Elder Scrolls Online Nightblade ([skills](https://eso-hub.com/en/skills/nightblade)) | Stacks are spent on a spectral arrow that heals you if you are in melee range. | Paying players for standing close is a clean way to make a hybrid. |
| Wizard101 ([forum](https://www.wizard101.com/forum/karamelle/new-spells-decreasing-damage-per-pip-by-upgrading-8ad6a4257646c86e0176710816365711)) | Players compare damage per pip and are puzzled when an upgrade lowers it. | Show numbers per rune, and never let an extra slot lower them. |
| Design article ([Game Developer](https://gamedeveloper.com/design/fewer-options-more-meaningful-choices)) | Limiting options makes each choice matter more. | Three or four spenders with limited bar space beats ten. |

**What makes the choice interesting**

1. The answer changes during the fight: distance, count, Soaked, health, stones already standing.
2. The *builders* you press depend on the spender you plan to use. This is Wyrdmark's strength, because the runes have types.
3. Some spenders pay now, some pay later.
4. Not every spender can be on the bar at once.

**Usual mistakes, and our guard against each**

| Mistake | Guard |
| --- | --- |
| One spender is best in every case. | Every spender loses to another by at least 15% in a common case (tables below). |
| Two spenders are the same button with a different colour. | Each has one job sentence. If two sentences match, cut one. |
| The mix payoff is weaker than pure damage. | Weave gives an effect that Triad cannot. |
| An upkeep spender becomes a chore. | Only one upkeep-style spender per class, and it is a stretch. |
| Off-range spender is a weak spare. | It gets a real premium for its risk, or real safety for its lower damage. |

**Not verified.** I found nothing I could rely on about New World, SWTOR, Rift or Neverwinter in this pass, so I make no claims about them. The Wizard101 developer post on spell balance would not load. The PC Gamer article on Diablo 4 criticised long finisher cooldowns, not builder and spender combat as a whole.

## 3. How players get to use them

Today the Spender slot is fixed (`Loadout.FIXED_KINDS`). Suggested rule **[Guess]**:

- The Spender slot takes **any spender of your class** and may never be empty.
- **Flex slots also accept spenders.** A second spender costs you a Flex ability. That is the price of flexibility.
- Defaults do not change, so old saves and build codes keep working. New files go at the **end** of each `pool`. The code alphabet holds 35 entries; pools become 30, 32 and 32.

**Rules shared by all spenders**

- All use the GCD, all are instant, and all can be used with 1 or 2 runes (weaker, no pattern).
- Per-rune numbers are the same at any Slate size.
- A targeted spender keeps its runes if it has no target; the existing checks already do this. Aimed spenders need a new check so a miss does not waste the Slate.

## 4. The measuring stick

Base damage from the code, with no gear, crits or Lone Path. Soaked adds 20% to lightning.

| Current spender | One target | Four enemies close together |
| --- | --- | --- |
| Thunderhead, 3 Spark, all Soaked | 3 x 1200 x 1.2 + 1600 x 1.2 = **6240** | 4320 on the target + about 4320 from arcs + 7680 Thunderstorm = **16320** |
| Thunderhead, 3 Spark, all dry | **3600** (Thunderstorm finds nobody Soaked) | **3600** |
| Thunderhead, 2 Spark 1 Tide, Soaked | 2880 + puddle 8 x 300 x 1.2 = **5760** over 8s | about 2880 + 2880 arcs + 11520 = **17280** over 8s |
| Barrow Verdict, 3 Grave | **2250** | **9000** if all are in front |
| Ogham Stone, 3 Hawthorn | 6 pulses x 165 = **990** over 12s | **3960** over 12s |
| Ogham Stone, 3 Birch | 5400 healing to each ally who stays 12s | |

Single target compares as 6240 / 2250 / 990, or 100% / 36% / 16%. That fits the role rule (DPS most, then tank at about 30%, healer at about 20%). New spenders stay near those shares.

## 5. Stormcaller

### 5.1 Call the Thunderhead (unchanged)

Job: hit a **Soaked pack from range**, or drop a puddle where enemies will stay.

### 5.2 Skybreaker, `skybreaker` (melee anchor)

*"Bring the storm down through your fist."* Job: **one target, close up**, with a shield so you can stay there.

- Targeting `SLATE_SPENDER`, range 5m, area 5m, 10 mana, no cooldown, `range_style` melee, school lightning.
- **Per Spark:** 1500 lightning to the target. It does not arc by itself, though Maelstrom still makes it arc.
- **Per Tide:** 400 water and Soaked to every enemy within 5m of you, plus a shield of 2% max health.
- **Triad of Spark, Thunderbreak:** 1800 more to the target.
- **Triad of Tide, Breakwater:** 4% more shield, and trash within 5m is knocked back.
- **Weave, Shorebreak:** 1000 lightning to every enemy within 5m.
- **Numbers:** 3 Spark on a Soaked target is 5400 + 2160 = **7560**, 21% above Thunderhead. On a pack of four it is still about 7560, less than half of Thunderhead.
- **Reuse:** `lightning_hit(target, dmg, 0, ...)`, `enemies_within`, `apply_soaked`, `knockback`, the `tide_barrier` aura, `Fx.burst`, `Fx.lightning`. Add to the shield already there, cap this spender's share at 15% max health, and never shorten the time left.
- **Pairs with:** Thunder Fist, Squall Step, Stormcharged Skin, Breaker.

### 5.3 Rogue Wave, `rogue_wave` (hybrid, control)

Job: **open on a dry pack**, or push enemies off you. It is the only Stormcaller spender where water does real damage. It also helps on Wispmire's peat, where arcs are grounded.

- Targeting `AIMED_CONE`, 12m, 90 degrees, 20 mana, no cooldown, `spends_slate = true`, `range_style` any, school water.
- **Per Tide:** 900 water to every enemy in the cone, and Soaked.
- **Per Spark:** 600 lightning to every enemy in the cone. No arcs. Runes resolve in the order carved, so Tide first makes the Sparks stronger.
- **Triad of Tide, Breakers:** trash is knocked back.
- **Triad of Spark, Arc Flash:** interrupts everything in the cone and stuns trash for 1s.
- **Weave, Crosscurrent:** slows by 30% for 4s.
- **Numbers:** Tide, Tide, Spark on four dry enemies is 4 x 2520 = **10080** at once. Thunderhead with 3 Spark on the same dry pack is 3600. Once the pack is Soaked, Thunderhead wins (16320 against at most 10800). On one Soaked target the wave's best is 2700.
- **Reuse:** the cone code in `_tidal_surge`, `Fx.cone`, `deal_damage(..., is_aimed = true)` (so it breaks Ward Glyphs), `apply_soaked`, `knockback`, `interrupt`, auras `slowed` and `stunned`.

### 5.4 Squall Mantle, `squall_mantle` (stretch)

Job: **damage while moving**. A storm circle walks with you.

- Targeting `SELF`, area 8m, lasts 8s, 20 mana, no cooldown, `spends_slate = true`. Recasting replaces it, so it never stacks.
- **Per Spark:** 120 lightning each second to every enemy inside.
- **Per Tide:** you take 4% less damage while it lasts.
- **Triad of Spark:** lasts 10s. **Triad of Tide:** also heals 1% max health each second. **Weave:** each pulse Soaks enemies inside.
- **Numbers:** 3 Spark Soaked is 4320 on one target over 10s (69% of Thunderhead), and 17280 on four, but only if all four stay within 8m for all 10s.
- **Reuse:** a `GroundZone` added as a **child of the player** so it follows. End it on death and respawn. Pass `null` as the ability in `deal_damage`, as the puddle does, so each tick counts as a small hit for Morrigh's Devour.

## 6. Barrow Knight

Give Bone Armor its stacks from Bone runes in **every** spender: move those lines out of `_barrow_verdict` into a small shared function. Keep "Open the wound" and Crown of the Barrow King on **Barrow Verdict only**. That protects Verdict's reason to exist.

### 6.1 Barrow Verdict (unchanged)

Job: **the enemies in front of you**, and burst with Marrow Rend or the Crown.

### 6.2 Wraithspear, `wraithspear` (ranged anchor)

Job: **tank from range**, or gather loose enemies.

- Targeting `AIMED_LINE`, 25m, width 1.2m, free, no cooldown, `spends_slate = true`, `range_style` ranged, school shadow.
- **Per Grave:** 600 to the first enemy hit and 300 to others within 4m of it.
- **Per Bone:** shield of 3% max health, and the target is slowed 10% for 4s.
- **Per Blood:** 200 damage to the target and heal 4% max health.
- **Triad of Grave, Reel In:** the target and trash within 6m of it are dragged to you. If the target is a boss, gain 10 Grit instead.
- **Triad of Bone:** roots trash within 4m of the target for 2s.
- **Triad of Blood:** heal another 6% over 6s.
- **Weave, Marked by the Dead:** taunts the target for 3s and resets Grave Javelin's cooldown.
- **Numbers:** 3 Grave is **1800**, 80% of Verdict. Bone and Blood are about two thirds of Verdict's. You pay for the safety of range.
- **Reuse:** `targeting.first_on_line` as in `_grave_javelin`, `enemies_within`, `pull_toward` as in `_barrow_chains`, `engage`, `taunt_by`, auras `slowed`, `rooted`, `bone_shield`, `blood_mend`, `cooldowns.clear`, `Fx.streak`.
- **Pairs with:** Grave Javelin, Barrow Lantern, Long Shackle.

### 6.3 Wake the Mound, `wake_the_mound` (melee, packs)

Job: **the more enemies, the better you live**. This is the Knight's identity as a big-pull tank.

- Targeting `SELF`, area 8m around you, free, no cooldown, `spends_slate = true`, `range_style` melee, school shadow.
- **Per Grave:** 500 to every enemy inside.
- **Per Bone:** shield of 3% max health, plus 1% for each enemy inside (counts up to 5).
- **Per Blood:** heal 2% max health, plus 1.5% for each enemy inside (counts up to 5).
- **Triad of Grave:** Grave Mark on everyone hit, and trash is stunned for 1s.
- **Triad of Bone:** 20% less damage taken for 4s (same as Verdict's).
- **Triad of Blood:** heal another 1.5% per enemy (up to 5) over 6s.
- **Weave, All Eyes:** taunts every enemy inside for 3s.
- **Numbers, one of each rune:** with 1 enemy it gives 500 damage, 4% shield, 3.5% heal. Verdict gives 750, 5%, 6% and 20 Grit, so Verdict wins. With 4 enemies it gives 2000 damage, 7%, 8%, so Wake wins. The switch is at 2 to 3 enemies. With 3 Grave on four enemies in front, Verdict still wins, 9000 to 6000.
- **Reuse:** `enemies_within` and `Fx.disc` as in Cairn Slam, `grave_mark`, `stunned`, `bone_shield`, `bone_ward`, `blood_mend`, `taunt_by`, `heal_unit`.

### 6.4 Barrow Oath, `barrow_oath` (stretch)

Job: **get ready for a big hit**. No damage and no damage threat.

- Targeting `SELF`, free, **12s cooldown**, `spends_slate = true`, school none.
- **Per Grave:** 15 Grit. **Per Bone:** shield of 8% max health. **Per Blood:** heal 8% max health over 6s.
- **Triad of Grave:** 15 more Grit. **Triad of Bone:** knockbacks do nothing to you for 6s. **Triad of Blood:** also 6% at once. **Weave:** 20% less damage taken for 4s.
- Three Grave gives 60 Grit, enough for Death's Toll. That lets a Grave-heavy Slate still save you.
- **Reuse:** `gain_grit`, `bone_shield`, `blood_mend`, `bone_ward`, the `ignores_knockback()` hook. Cap the Knight's total `bone_shield` at 30% max health.

## 7. Ogham Seer

### 7.1 Raise Ogham Stone (unchanged)

Job: **heal a place over time**. Best value when people stand still.

### 7.2 Thornheart Strike, `thornheart_strike` (melee anchor)

Job: **heal by fighting in melee**. No aiming at allies; it finds the most hurt.

- Targeting `SLATE_SPENDER`, range 5m, 10 Sap, no cooldown, `range_style` melee, school nature.
- **Per Birch:** heals the 2 most hurt allies within 15m (you included) for 1600 each.
- **Per Rowan:** a shield of 4% of their max health on you and the most hurt other ally within 15m.
- **Per Hawthorn:** 350 nature damage to the target. Living Stone turns part of it into healing as usual.
- **Triad of Birch:** allies within 10m heal 250 per second for 6s.
- **Triad of Rowan:** every ally within 10m gets the shield, not only one.
- **Triad of Hawthorn:** 350 to every enemy within 5m, including the target.
- **Weave, Staff and Stone:** regrow 2 Pebbles and 1 Dust. This feeds the sling, so melee and ranged work together.
- **Numbers:** 3 Hawthorn is **1400** on one target: 22% of the Stormcaller's 6240 and 62% of the Knight's 2250. 3 Birch is 9600 healing at once (4800 to each of two allies) plus 1500 each over 6s. A stone gives 5400 to *each* ally but takes 12s.
- **Reuse:** the most-hurt sorting in `_blackthorn_staff`, `heal_unit`, `_shield` (add up all Rowan runes first and call it once, because it keeps the larger shield instead of adding), `hots`, `enemies_within`, `Fx.streak`.
- **Pairs with:** Blackthorn Staff, Root Sweep, Stonehide.

### 7.3 Menhir Shot, `menhir_shot` (ranged, instant)

Job: **someone is about to die right now**, or the group moves too much for a stone.

- Targeting `AIMED_LINE`, 30m, 25 Sap, no cooldown, `spends_slate = true`, `range_style` ranged, school nature. It bursts 4m around the first ally or enemy it hits.
- **Per Birch:** 2000 healing to each ally in the burst. **Per Rowan:** shield of 5% max health on each. **Per Hawthorn:** 300 damage to each enemy in it.
- **Triad of Birch:** those allies heal 500 per second for 6s. **Triad of Rowan:** removes one harmful effect from each. **Triad of Hawthorn:** interrupts every enemy in the burst.
- **Weave:** the burst is 8m instead of 4m.
- **Numbers:** 3 Birch is 6000 at once, twice a Pebble Shot, then 3000 more. More Sap than a stone, and you must aim. 3 Hawthorn is 900 each.
- If nothing is on the line, do not fire and do not spend the runes ("No one in front of you").
- Solo, you cannot shoot yourself. If an enemy is hit, include the Seer in the Birch and Rowan effects at half strength, wherever the Seer stands. **[Guess]**
- **Reuse:** `first_on_line`, `friendly_units`, `heal_unit`, `_shield`, `hots`, `_cleanse_one`, `interrupt`, `Fx.streak`, `Fx.burst`.

### 7.4 Call the Grove, `call_the_grove` (stretch)

Job: **your stones are already up and your Slate is full**. Today a new stone would just replace the oldest one.

- Targeting `SELF`, 20 Sap, no cooldown, `spends_slate = true`. Needs a standing stone. Every one of your stones, and you, burst for 8m. Bursts add up where they overlap.
- **Per Birch:** 700 healing per burst. **Per Rowan:** 2% max health shield per burst. **Per Hawthorn:** 130 damage per burst.
- **Triad of Birch:** each burst removes one harmful effect. **Triad of Rowan:** shields are half again as big. **Triad of Hawthorn:** roots trash for 1.5s. **Weave:** your stones last 4s longer (at most twice per stone).
- **Numbers:** 3 Birch in one burst is 2100, in two is 4200, in three is 6300. Standing between two stones pays off; one lonely stone does not.
- **Reuse:** the `stones` list, `GroundZone.contains`, `GroundZone.time_left`, `enemies_within`, `heal_unit`, `_shield` (add up all bursts first), `_cleanse_one`, `rooted`, `Fx.disc`.

## 8. When to press what

| Situation | Stormcaller | Barrow Knight | Ogham Seer |
| --- | --- | --- | --- |
| One enemy, close | Skybreaker | Barrow Verdict | Thornheart Strike |
| One enemy, far | Thunderhead | Wraithspear | Menhir Shot |
| Pack, far | Thunderhead if Soaked | Wraithspear, 3 Grave, to pull | Stone |
| Pack, close | Rogue Wave if dry, or Mantle | Wake the Mound | Stone |
| Enemies on top of you | Rogue Wave, 3 Tide | Wake the Mound, Weave | Thornheart, 3 Rowan |
| Moving fight | Squall Mantle | Wraithspear | Menhir Shot |
| Big hit coming | Skybreaker, 3 Tide | Barrow Oath | Stone, Rowan |
| Someone nearly dead | none | own healing only | Menhir Shot, 3 Birch |

The new spenders touch class identity rules I2 (not equals), I4 (contributions are owned), I9 (the shared kit is a floor) and I13 (update the cards). The Stormcaller stays fragile, the Knight stays low on single-target damage, and the Seer stays lowest. The Knight's "short range" weakness gets softer, so its card needs an edit.

## 9. Building it: things to watch

- `pattern_hint()` describes only today's spenders. With several slotted, the hint should name the pattern only ("Triad of Grave") and each tooltip should say what it does.
- `tests/class_bot.gd` presses the current spenders by id. The bots stay valid with default loadouts, but they do not test the new spenders. Add one autotest per spender, plus a unit test that each has the `spender` kind and `is_spender()` returns true.
- The tutorial's `spender_slot()` finds the first spender on the bar. With one in Flex it may point there, which still works.
- Put numbers in data: base numbers in each ability `.tres`, the rest in tuning files.
- Co-op: `pull_toward`, `knockback`, `interrupt`, `apply_soaked`, `taunt_by` and enemy auras (such as `stunned`) already forward to the host. Raise the co-op version, as the last ability change did.
- Bosses must ignore `stunned`, `rooted` and pulls. The code checks `is_boss` at each use, so each new use needs the same check.
- Stuns with no cooldown can chain. Even at 1s, use a shared "recently stunned" timer (for example 6s) on trash. **[Guess]**

## 10. Future idea: more than 3 rune slots (NOT to build now)

**Owner's idea:** set pieces, runes or enchants could add slots, and the *mix* should then matter. His examples for 5 slots: 3 Tide 2 Spark is today's puddle, 1 Tide 4 Spark is a smaller puddle with much stronger lightning, and 4 Tide 1 Spark pulls enemies in with a small zap that interrupts.

### 10.1 One rule for 3, 4 and 5 slots

Count the runes. The most common one is the **lead** rune.

| Pattern | Rule | 3 runes | 4 runes | 5 runes |
| --- | --- | --- | --- | --- |
| **Pure** (today's Triad) | All the same | 3-0 | 4-0 | 5-0 |
| **Lean** (new) | Lead is 75% or more, with one odd rune | not possible | 3-1 | 4-1 |
| **Weave** | Lead is under 75%. Knight and Seer also need all three types | 2-1, or 1-1-1 | 2-2, or 2-1-1 | 3-2, or 3-1-1, or 2-2-1 |
| **None** | Knight and Seer with only two types, not Lean | 2-1 | 2-2 | 3-2 |

- **Nothing changes at 3 slots.** All today's results stay the same.
- **Lean only exists at 4 and 5 slots.** Extra slots unlock new *recipes*, not only bigger numbers.
- **It matches all three of the owner's examples:** 3-2 is a Weave, both 4-1 mixes are Leans, and the lead rune decides which.
- One sentence to remember: *all one is a Triad, all but one is a Lean, a real mix is a Weave.*
- Order does not choose the pattern. It still decides which rune resolves first.
- **Minimum of 3 runes for a pattern.** Judge the runes you *spent*, not the size of the Slate. A 5-slot player can then spend 3 early and still get a normal Triad, so extra slots never feel like a punishment.

### 10.2 How strong should it be?

Keep every rune's effect the same, and scale the pattern bonus by runes spent divided by 3.

| Slate, 3 Spark style, Soaked | Spender | Builders at about 1500 each | Damage per GCD | Gain |
| --- | --- | --- | --- | --- |
| 3 slots | 6240 | 3 | (4500 + 6240) / 4 = 2685 | base |
| 4 slots | 8320 | 4 | (6000 + 8320) / 5 = 2864 | about +7% |
| 5 slots | 10400 | 5 | (7500 + 10400) / 6 = 2983 | about +11% |

So plain linear scaling **already** gives about 7% and 11% more damage and a 67% bigger burst. **Do not add an extra "bigger is better" bonus.** Treat each slot as a major gear reward, the size of a set bonus.

### 10.3 Example recipes at 5 slots

At 4 slots, use the same names with 3-1 as the Lean.

**Stormcaller, Call the Thunderhead.** Tide sets the *size*, Spark sets the *power*.

| Mix | Pattern | Result |
| --- | --- | --- |
| 5 Spark | Pure | Thunderstorm at 5/3 strength |
| 4 Spark 1 Tide | Lean | **Live Pool:** 2.5m puddle, 500 per second |
| 3 Spark 2 Tide | Weave | 4m puddle, 400 per second |
| 2 Spark 3 Tide | Weave | 4.5m puddle, 300 per second (closest to today's) |
| 1 Spark 4 Tide | Lean | **Jolting Undertow:** pulls enemies within 10m together, 400 lightning to each, interrupts, stuns trash 0.75s |
| 5 Tide | Pure | Bigger Whirlpool: 13m |

**Barrow Knight, Barrow Verdict.** The lead picks the effect, the odd rune adds a twist.

| Mix | Pattern | Result |
| --- | --- | --- |
| 5 of one | Pure | Today's Triad at 5/3 strength |
| 4 Grave 1 Blood | Lean | Hits everything in front and heals 25% of the damage |
| 4 Grave 1 Bone | Lean | Hits everything in front; those enemies deal 5% less damage for 4s |
| 4 Bone 1 Grave | Lean | When the shield breaks or ends, it bursts for 750 around you |
| 4 Bone 1 Blood | Lean | Half of any shield left at the end becomes healing |
| 4 Blood 1 Bone | Lean | Overhealing becomes a shield, up to 10% max health |
| 4 Blood 1 Grave | Lean | The healing also gives 20 Grit |
| 3-1-1 or 2-2-1 | Weave | Refund 33 Grit |
| 3-2 | None | Rune effects only |

**Ogham Seer, Raise Ogham Stone**

| Mix | Pattern | Result |
| --- | --- | --- |
| 5 of one | Pure | Today's Triad effect |
| 4 Birch 1 Rowan | Lean | The first pulse also shields allies for 4% |
| 4 Birch 1 Hawthorn | Lean | Healing pulses also slow enemies inside by 20% |
| 4 Rowan 1 Birch | Lean | Allies who step inside are cleansed once |
| 4 Rowan 1 Hawthorn | Lean | Enemies who hit an ally inside take 55 damage back |
| 4 Hawthorn 1 Birch | Lean | Half the stone's damage heals the most hurt ally inside |
| 4 Hawthorn 1 Rowan | Lean | Enemies inside deal 5% less damage |
| 3-1-1 or 2-2-1 | Weave | The stone lasts 22s |
| 3-2 | None | Rune effects only |

### 10.4 Risks

- **Too many recipes.** With 4 spenders each, full tables would be dozens of results per class. Start with Lean on the *current* spender only.
- **Extra slots become required.** Offer strong rivals for the same gear slot, and stop at 5.
- **Defence grows too fast.** Five Bone is a 25% shield and five Rowan is 25% less damage in one stone. Cap shields per spender at 20% max health and stone damage reduction at 15 to 20%.
- **Control grows too fast.** Stun, root and interrupt lengths should not scale with slots.
- **Slower first spend.** Five builders is over 7s before the first full spend. The minimum-of-3 rule helps.
- **3-2 feels bad** for the Knight and Seer because it gives no bonus. If playtests agree, give it half of each Triad.
- **Crown of the Barrow King** makes any Slate a Triad. At 5 slots that is very strong, so test it first.
- **Code that assumes 3 today:** `RuneSlate.SIZE`, the Slate boxes in `hud.gd`, `ignores_knockback()` in the Seer, Crown's `[most, most, most]`, and the test bots. When building section 5 to 7, loop over runes and avoid writing the number 3.

## 11. Assumptions and open questions

1. Can a spender go in a Flex slot? I assumed yes.
2. Should Crown of the Barrow King work only on Barrow Verdict? I assumed yes.
3. Should a missed Menhir Shot or Wraithspear keep its runes? I assumed yes.
4. Are 4 spenders per class right, or is 3 cleaner at first? I would build the two main ones per class, play, then decide on the stretch ones.
5. Builder damage in section 10.2 is a round average (1500), not a simulation. All balance here is arithmetic, not a playtest.

## 12. Suggested build order

1. Loadout rule (spender slot choice, spenders in Flex), then tests.
2. The three off-range anchors: Skybreaker, Wraithspear, Thornheart Strike.
3. Rogue Wave, Wake the Mound, Menhir Shot.
4. Playtest. Drop or change anything that never gets pressed.
5. Stretch spenders.
6. Extra slots, much later, with the rule in section 10.
