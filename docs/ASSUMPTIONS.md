# Assumptions log (prototype v0, built overnight 2026-12-16)

Every call below was made without you so the demo could be built overnight. Each has an ID so you can reply with things like "A12: no, make it 20s". Where the value is a number, it lives in a data file and can be changed without code; the **Where** column says which.

Legend: **Spec** = the spec already said this as a [Guess], I just used it. **New** = I invented it to fill a gap.

## Tech and project setup

| ID | Assumption | Where | Kind |
| --- | --- | --- | --- |
| A1 | Godot **4.8** (latest stable today), typed GDScript, Forward+ renderer. On the laptop, switch to Compatibility (see README). | `project.godot` | New |
| A2 | Specs were copied from the Claude Docs into `docs/` and `specs/`, and **the repo copy is now the source of truth**. The Docs are left as they were. | `specs/`, `docs/` | New |
| A3 | I didn't install GitHub Spec Kit yet. The plain markdown layout matches the SDD guide's "start simple" advice; Spec Kit can be added later. `CLAUDE.md` acts as the constitution. | `CLAUDE.md` | New |
| A4 | Levels, the HUD and enemies are built in code from simple shapes (no art, no hand-made scene files) so everything is readable in one place. Later we can move pieces into editor scenes. | `scripts/levels/` | New |
| A5 | Key bindings are set in code, not in the Godot Input Map. | `scripts/core/input_setup.gd` | New |
| A6 | Solo only. Party size is fixed at 1, but every scaling table and boss variant already reads `Game.party_size`. | `scripts/core/game.gd` | New |
| A7 | Progress (clear count, won recipes) is saved on your PC in Godot's user folder (`wyrdmark_save.cfg`). | `scripts/core/game.gd` | New |

## Controls and camera

| ID | Assumption | Kind |
| --- | --- | --- |
| A8 | Your character always faces where the camera looks (action-MMO style); A and D strafe rather than turn. | New |
| A9 | Hold right mouse to look around (WoW style); **V** toggles a permanent action camera (ESO style). | New |
| A10 | Default targeting is "reticle first": an enemy near the screen centre beats your tab target. **T** flips it. | Spec says a setting picks; the default is New |
| A11 | Tab picks the nearest enemy in front of you and cycles by distance. | Spec |
| A12 | Ability keys: 1-6 for the rotation and Maelstrom, Q interrupt, E dash, Z shield, X defensive, F use. | New |
| A13 | You can't use other abilities while casting Lightning Bolt (no queueing yet; spec C1 allows "queued or refused"). | New |

## Stormcaller numbers (all in `data/abilities/stormcaller/*.tres` and `data/tuning/combat_tuning.tres`)

| ID | Assumption | Kind |
| --- | --- | --- |
| A14 | Player: 1000 health, 200 mana, 5 mana per second. | New |
| A15 | Out of combat you heal 8% of max health per second, so the demo doesn't stall between pulls. | New |
| A16 | Damage: Drench 40, Lightning Bolt 150 (2s cast), Static Arc 90, Tidal Surge 60, Thunderhead Spark strike 120, Thunderstorm 160, Electrified Water 30 per second. | New |
| A17 | Mana: Bolt 12, Static Arc 10, Surge 10, Thunderhead 15, Drench gives 6 back. | New |
| A18 | Static Arc chains once through Soaked enemies (spec only says Soaked lightning chains). Thunderhead Spark strikes chain twice. | New |
| A19 | Crit: 10% chance for 150% damage. Haste starts at 0. | New |
| A20 | Call the Thunderhead reads runes **in carve order**, so Tide first spreads Soaked before the Sparks land. | New (spec hints at it) |
| A21 | Tide Barrier lasts 20s and absorbs 15% max health (+50% solo). Rain Ward heals 1%/s while standing still. | Spec numbers, duration New |
| A22 | Maelstrom is off the global cooldown. Thunderclap knocks back trash but not bosses. | New |
| A23 | Riptide dashes about 10m the way you're moving and Soaks enemies within 3m of the path. | New |
| A24 | Soaked: +20% lightning damage, 15s, arcs within 6m (A81), 2s in water to get Soaked. | Spec |
| A25 | Lone Path solo: +20% damage reduction and +50% self-heal and absorb. | Spec |
| A26 | Not built yet from the class kit: Downpour, Ball Lightning, Static/Overload, Brine Lance, Undertow, Waterspout, Fog Bank, Thunderbird Form and the 5 combos. | Scope |

## Training Yard

| ID | Assumption | Kind |
| --- | --- | --- |
| A27 | The yard has a pack of 5 dummies close together, one lone dummy out of chain range, and 2 "Drenched Dummies" standing in a tide pool that are always Soaked. Dummies have 100,000 health and refill when emptied. | New |
| A28 | The game starts in the Training Yard; two portals lead to Saltgrave Barrow Normal and Hard. **Hard is unlocked from the start** for testing (spec says after one Normal clear). | New / differs from spec |

## Saltgrave Barrow: layout and run flow

| ID | Assumption | Kind |
| --- | --- | --- |
| A29 | The route is one straight line of 7 areas, about 350m long, built as boxes. | New |
| A30 | Checkpoints: the start, after Brannoc, after Morrigh. On death you come back after 3s; whatever was fighting you resets to full health. Cleared packs stay dead. | Spec (D3), timing New |
| A31 | Water: the Cove has shallow water on the left; Brannoc's arena floods at 30%; the Drowning Stair water rises 0.12m after each pack (3 packs); the Hall has a central channel; the Causeway path is dry with water on both sides; the tomb floods in phase 2. | Spec ideas, layout New |
| A32 | Causeway waves: every 12s a 2s warning line crosses the path where you are, then knocks you sideways into the water (40 damage, Soaked). | Spec says 12s; the rest New |
| A33 | Wipe recovery doesn't reset the Stonecircle or Seer's Blessing. | New |
| A34 | Leaving a boss arena by more than 30m resets the boss. | New |
| A35 | F9, F10, F11 testing keys exist, and using them turns off the Low Tide feat. | New |

## Trash (numbers in `data/enemies/*.tres`)

| ID | Assumption | Kind |
| --- | --- | --- |
| A36 | Solo pack makeup: Cove 1 Raider + Tidecaller; Cove 2 Raider + Harpooner; Stair 1 Wight + Raider; Stair 2 Sentinel + Tidecaller; Stair 3 Wight + Harpooner + Raider; Hall 1 Keener + Wight; Hall 2 Sentinel + Tidecaller; Causeway 1 two Crabs + Kelp Strangler; Causeway 2 Hatchling + Wight. Extras for 2 and 3 players are listed but unused while solo. | New |
| A37 | Health: Raider 1200, Harpooner 1000, Tidecaller 900, Wight 1400, Keener 900, Sentinel 3000, Crab 600, Kelp 800, Hatchling 2500. Pulls take about 10 to 20 seconds. | New |
| A38 | Auto attacks were lowered after a first balance run (a simple bot with no dodging survived most pulls but not all). | New |
| A39 | Abilities: Boarding Axe is a 1.3s red cone; Harpoon is a 1.3s red line that pulls you in; Brine Bolt is a 2s interruptible lightning cast; Grave Chill stacks a 10% slow up to 5; Keen is a 2.5s interruptible fear (2s stun) within 10m; Shell Up is 80% damage reduction for 4s every 9s; Strangle roots you for 3s only if you stand in water; Spray is a cone that Soaks. | Spec abilities, numbers New |
| A40 | Runeward Sentinel's Ward Glyph makes its packmates take 75% less damage until you hit the Sentinel with an aimed ability (Tidal Surge); it comes back 20s later. | Spec idea, numbers New |
| A41 | Enemies chase in straight lines (no pathfinding yet) and the whole pack pulls together. Aggro range 14m. | New |
| A42 | Stonecircle (solo, 3 stones): starts when you walk within 9m; stones glow one at a time; a wrong touch replays the sequence and fails the Seer's Path feat. Wights interrupting you is not built. Seer's Blessing makes Devour's rebound 25% weaker. | Spec, simplified |

## Bosses (numbers in `data/dungeons/saltgrave/bosses/*.tres`)

| ID | Assumption | Kind |
| --- | --- | --- |
| A43 | Health: Brannoc 18,000, Morrigh 22,000, Hrafnkel 36,000, aiming at roughly 2 to 5 minute kills for a solo Stormcaller. | New |
| A44 | **Brannoc**: Hullsmash 350 damage (1.8s cone), Wreck Toss 200 (2s circle, leaves a new pile), Harpoon Volley 450 unless a pile is between you and him within 5m (that pile then breaks), Undertow pulls you up to 10m toward him and Soaks you. Melee 50 every 2s. Starts with 2 piles. Sinking Cove at 30% floods the arena and floats a pile away every 10s. | Spec timings, damage New |
| A45 | **Morrigh**: Devour every 25s (3s, can't interrupt) eats your last hit from the last 10s and 1s later throws it back at you for its damage +25% (solo). A spender's several strikes count as one meal. Rune-Hex auto attack 35 every 2.5s. Hungry Glyphs: 3 every 30s, each gives a random Spark or Tide rune. Gorge from 50%, every 30s, heals 3% per glyph left. Blood Scrawl: a bleed of 1.2% health per second for 8s, every 12s. | Spec, numbers partly New |
| A46 | **Hrafnkel**: Unwritten Blade 300 (1.6s cone, every 12s), Stormbrand 220 lightning in a 3m circle at your feet (1.5s warning; twice in phase 2), Bindrune Seal every 20s (step on any grave within 6s or be rooted and silenced 4s), Call the Hunt every 40s, ghosts every 3s while you carry a rune (150 health, 10s life), 1 Drowned Huscarl at 85%. | Spec, damage New |
| A47 | Hrafnkel phase 2 (70%): the tomb floods except 3 raised stones, he is Soaked the whole phase, Tidal Crown every 25s (2.5s warning) knocks you back for 120 unless you are on a stone, Judgment of the Dead every 30s is a 2s circle at your feet (400). Inner graves are flooded and can't take the Hunt Rune; the 3 graves on the stones can. | Spec, numbers New |
| A48 | Hrafnkel phase 3 (35%): water drains, 3 Name Runes appear (one is the shattered Hunt Rune if you carried it), carving is "stand at the runestone, press F, stay still 2s". Each carved rune lowers his damage 10%; all 3 = Named, +50% damage taken. Unwriting at 75s: carved runes reset, he deals +50%, and new Name Runes appear so the fight stays winnable. | Spec, the respawn is New |
| A49 | Built 2026-12-25 for groups only: Chained Harpoon, Feast, Soul Urn, hand graves with health and Rise, Restless No More feat (details A270 to A281). | Scope |

## Feats, luck and loot (numbers in `data/dungeons/saltgrave/loot.tres` and `dungeon.tres`)

| ID | Assumption | Kind |
| --- | --- | --- |
| A50 | 7 of 8 feats work solo; Restless No More needs a group. Unbroken Hunt needs you to pick the Hunt Rune up at least once. Grounded solo = no Stormbrand ever hits you while Soaked. | Spec, details New |
| A51 | The loot window shows one personal roll per boss: gear (70%), materials (20%) or both (10%); gear has 2 random secondary stats of about +40; item level 100 (105 on Hard). Loot is shown, not kept: there is no inventory yet. | Spec split, the rest New |
| A52 | The rare recipe roll is your Stormcaller recipe from that boss at 5% + 1.25 points per feat done + 0.05 points per lifetime clear, only while you don't own it. Won recipes are saved. | Spec |
| A53 | Item names for the Stormcaller's weapon: "Witchbone Staff" and "Unwritten Staff". | New |
| A54 | Materials: 2 to 5 Barrow Dust, 0 to 2 Salt Shards, 50% for 1 to 2 rune stones (the boss's two favoured types are 3× as likely), 15% for Polishing Grit. | Spec rates, names New |
| A55 | After Hrafnkel a portal home opens and the clear time shows; the clear counts toward Wyrd. | Spec |

## Barrow Knight and Ogham Seer (added 2026-12-17)

Ability numbers are in `data/abilities/barrow_knight/` and `data/abilities/ogham_seer/`; class numbers in `data/tuning/barrow_knight_tuning.tres` and `data/tuning/ogham_seer_tuning.tres`. **Role damage (Gabriel, 2026-12-17):** DPS does the most damage, the tank a little more than the healer, the healer the least (unless gear is built for damage). Like WoW group content, a tank deals about **30%** and a healer about **20%** of a DPS class's damage in a group. The tank catches up in big AoE pulls and adds a damage debuff. **Solo pace by role (Gabriel picked 2026-12-17):** solo kill times stay proportionate to the role. The Knight clears about **1.5x** slower than the Stormcaller but dies less; the Seer clears about **2x** slower and rarely dies. **Lone Path** sets this: Knight +90% damage and 45% damage reduction solo (+40% and 20% duo); Seer +110% damage solo (+50% duo) **[Guess for the duo values]**. Test bot at best in slot: in a trio on one dummy, Stormcaller about 1,630 damage per second, Knight about 515 (31%), Seer about 305 (19%). Solo through all 9 trash packs: Stormcaller 14 to 28s per pack and 4 deaths, Knight 14 to 43s and 2 deaths, Seer 29 to 46s and 0 deaths.

| ID | Assumption | Kind |
| --- | --- | --- |
| A56 | **Switching class:** three class stones in Runewick (press E; they stood in the Training Yard until 2026-12-25). Your pick is saved. | Confirmed for playtesting |
| A57 | **Keys** stay the same for every class: 1-6 rotation, R interrupt, Shift movement, T shield or taunt, F defensive. Knight: T is Grave Call (taunt). Seer: T is Rowan Ward. | New |
| A58 | **Knight health:** 20% more max health than other classes (12,000 at best in slot). | Confirmed by Gabriel |
| A59 | **Knight damage:** Barrow Cleave 520 to up to 3 enemies in a 120° cone, 5m. Marrow Rend 270 + 70 per second bleed for 12s (6s cooldown); while it bleeds the target takes **5% more damage from everyone** (Rended, the tank's group contribution). Leeching Strike 660 (8s cooldown), heals half. Rot Field 150 per second for 10s, 6m. Melee range 5 to 6m. | New, Rended asked for by Gabriel |
| A60 | **Barrow Verdict:** each Grave rune is a 750 hit; Bone is a shield of 5% max health (lasts 15s, stacks); Blood heals 6%. Triad of Grave hits everything in a 120° cone, 8m. Triad of Bone: +20% damage reduction for 4s. Triad of Blood: another 6% over 6s. Weave (one of each) refunds 20 Grit. A Slate with two of one rune and one other has **no** pattern for the Knight and Seer (the Stormcaller's "any mix" rule stays). | Spec, numbers New |
| A61 | **Grit:** 0 to 100, drains 2 per second out of combat, counts damage after mitigation and shields. Death's Toll is on the global cooldown. | Spec, details New |
| A62 | **Unquiet Rest** is passive (no key). It triggers on any killing blow when off cooldown (3 min). The HUD shows its timer. Dying again while a shade is impossible; ending below 30% kills you. | Spec, details New |
| A63 | **Barrow Chains** drags trash to you; bosses can't be moved, so it drags you to them. Off the global cooldown. | New |
| A64 | **Grave Call** solo just pulls the enemy into the fight (threat isn't built until groups). | New |
| A65 | **Seer Sap:** 100, regrows 2 per second. Stone costs 20, Rowan Ward 15. A stone every 6s drains you in about 75s, like the Stormcaller's mana. | New |
| A66 | **Pebble Shot** is instant and hits along a flat line straight ahead, the first ally or enemy within 1m of the line, up to 30m. It does not fly over time yet. A Pebble that hits an enemy also heals you for 40% of its heal **[Guess]** (Gabriel: an enemy hit should heal the Seer, an ally hit heals the ally). Damage 480, heal 3,000. | New |
| A67 | **Dust Scatter:** 330 damage and 2,400 healing in a 90° cone, 15m. | New |
| A68 | **Ogham Stone:** placed under the crosshair, up to 30m. Pulses every 2s for 12s within 8m: Birch heals 300 per rune, Rowan cuts damage 5% per rune, Hawthorn deals 55 per rune. Triad of Birch removes one of: Blood Scrawl, Grave Chill, Strangled, Soaked per pulse. A third stone removes the oldest. | Spec, numbers New |
| A69 | **Grove Circle:** heals 6% max health per second for 8s within 8m of where you stood. **Return from the Mound:** once per fight, within 30m. **Rowan Ward:** shield of 12% max health for 12s on the first ally straight ahead, or you. | New |
| A70 | **Aimed camera:** the Seer's Pebble Shot, Dust Scatter and Stone's Silence turn on the action camera like Tidal Surge. Barrow Cleave doesn't (melee already swings where you face). | Confirmed by Gabriel |
| A71 | **Hungry Glyphs** (Morrigh) give a random rune of your own class. | Spec |
| A72 | **Training Yard:** two sparring dummies hit back for 450 every 2s while you're close and attacking them (for Grit practice). A sparring partner loses 8% health every 1.5s and can die, for heal and resurrect practice. | New |
| A73 | **Test bot result to watch:** a solo Seer never dropped low in the bot run, because Living Stone (30% of damage as healing) is strong solo. The Knight died twice in the same run and the Stormcaller four times. Playtest before changing it. | Observation |
| A74 | Not built yet: every class's "more abilities" table and combos, threat tables and taunt in groups, Gravel Storm and the Ley Line. | Scope |
| A80 | **One-shot testing mode:** pressing F10 cycles damage normal, then ×5, then one-shot (every hit from you kills any enemy or boss outright, skipping its later phases), then normal again. Like the other testing keys it turns off Low Tide. `scripts/core/game.gd` (`cycle_debug_damage`), `scripts/enemies/enemy_base.gd` (`take_hit`). | New (Gabriel asked) |
| A81 | **Arcs (C8, tightened after playtest):** arcs reach Soaked enemies within 6m of the target (was 10m), only enemies already fighting, and Maelstrom lands up to 4 arcs per hit instead of every Soaked enemy. Thunderstorm also skips idle enemies. `data/tuning/combat_tuning.tres` (`chain_radius`, `maelstrom_max_arcs`), `scripts/combat/stormcaller_combat.gd`, `scripts/combat/chain_logic.gd` (`can_arc_to`). | New |
| A82 | **Dashes (C25):** Riptide and Willow Step cover their distance in 0.25s and stop. Before, they launched you and slid for about 3x the distance. `dash_seconds` in each ability's `.tres`, `scripts/player/player.gd` (`dash`). | New |
| A83 | **Boss doorway walls (D38):** walls are 5m tall, the gap's width plus 1m. The room's length along the route (`arena_z_range`) keeps you inside. Positions in `scripts/levels/saltgrave_barrow.gd`, logic in `scripts/bosses/boss_base.gd`. | New |
| A84 | **F11 past a boss (D39):** the boss is removed from the run with no loot, not killed. `BossBase.skip_boss()`. | New |
| A90 | **Models are built from simple shapes in code** (boxes, balls, rods, rings), chunky and low-poly, like the levels (A4). No imported art yet. Bosses first; trash and classes follow (models spec VT2, VT3). `scripts/models/`. IDs A81 to A89 are left free for the bug-fix work running at the same time. | New |
| A91 | **Devour pulls you in slowly** (Gabriel asked: very slow, never interrupts casting). 1.5m per second during the 3s cast, stopping 3m from her; you can walk against it and it doesn't count as moving, so casts keep going. The speed and stop distance are **[Guess]**, `devour_pull_speed` and `devour_pull_stop_distance` in `morrigh.tres`. Code: `Player.drift_toward()`. | Gabriel asked, numbers New |
| A92 | **Tells are the same on Normal and Hard**, including Brannoc's orange harpoon aim line. | New |
| A93 | **Jumps are WoW-style:** no steering in the air (`air_control` 0 in `combat_tuning.tres`). Gabriel asked for "like WoW" and confirmed none at all (2026-12-20). | Confirmed by Gabriel |
| A94 | **Game feel numbers:** hit stop 0.05s (0.1s on crits and spenders), 6% pop, small shake on big hits, shake for losing health capped at 0.25m. All in `data/tuning/feel_tuning.tres`. | New |
| A95 | **Placeholder sounds are made in code** (`tools/make_sounds.py`), no downloaded audio, so there are no licences to track. Gabriel: use these for now (2026-12-20). | Confirmed by Gabriel |
| A170 | **Cosmetics rule: everything is earned, nothing is sold or gives power.** Every cosmetic lists a source in the game (starter, boss loot, feat, clears, Hard clears or a boss kill) and no cosmetic has a stat. Tested by K14 and K15 in `tests/run_tests.gd`. | Gabriel's lead-designer list, wording New |
| A171 | **Creation choices:** name 3 to 16 letters with at most one space, ' or -; Build (Slim, Standard, Broad), Height (Short, Average, Tall, looks only, hit box unchanged), 8 skin tones, 5 woad face markings, 6 hair styles, 8 hair colours, 4 beards. All lists and widths in `data/cosmetics/creation.tres`. No body-type choice yet (open question). | New |
| A172 | **The creation screen opens on first launch** from whatever scene the game started in, and after Begin you go to the hub when it exists, otherwise the Training Yard. `Cosmetics._open_creation_first()`, `Cosmetics.go_home()`. Autotests skip it and play a character called Tester. | New |
| A173 | **The Mirror** (Runewick's square and the Training Yard, E) reopens the creation screen for free. It changes looks and the name, not the class. `scripts/levels/mirror.gd`. | New |
| A174 | **Wardrobe slots:** head, outfit and weapon, plus a main and a trim dye, saved per class. Title is shared by all classes. Opened with **U**. `scripts/ui/wardrobe_panel.gd`. | New |
| A175 | **Dyes are unlocks, not consumables:** once earned, use them as often as you like (GW2 style). 7 starter dyes, 5 earned. | New |
| A176 | **Transmog looks unlock when the item first drops for you**, even if your bag is full, and are shared by every class that can wear them. Staffs are Seer and Stormcaller only; the two greatswords are Knight only. | New |
| A177 | **What unlocks what** (all in `data/cosmetics/catalog.tres`, written by `tools/make_cosmetics_files.py`): one title per Saltgrave feat; titles at 1, 10, 50 and 100 clears and 1 Hard clear; Rune Circlet at 1 clear; Brine Silver at 5 clears; Tide-Forged Greatsword and Saltgrave Black on the first Hard clear; Drowned Teal, Rune-Eater Violet and Barrow King Gold for the first kill of each boss, plus Wreck-Warden's Cleaver for Brannoc. Names are **[Guess]**. | New |
| A178 | **Feat titles unlock the moment the feat completes**, even if the run fails later. Clear counts include Hard clears. Unlocks are never taken away. | New |
| A179 | **Saves:** your character and unlocks live in `user://wyrdmark_character.cfg`, separate from `wyrdmark_save.cfg`. Autotests never write it. Only your own nameplate shows for now; other players' looks come with multiplayer. | New |

## Loadouts, rune fusions and build codes (added 2026-12-20, `specs/build-discovery/spec.md`)

| ID | Assumption | Where | Kind |
| --- | --- | --- | --- |
| A160 | **Bar keys follow the loadout spec:** 1 2 Core, 3 4 5 Flex, 6 Spender, **Q Ultimate**, R Interrupt, Shift Movement, T F Guard, **G Role**. Some abilities moved: Maelstrom and the other ultimates go from 6 or 4 to Q, Call the Thunderhead from 5 to 6, the Knight's Death's Toll from 6 to T, Grave Call from T to G, the Seer's Return from the Mound from 6 to G. | `scripts/combat/loadout.gd`, `scripts/core/input_setup.gd` | Spec |
| A161 | **Unquiet Rest is now an Ultimate pick.** The spec's default Knight loadout has Crown of the Barrow King, so a fresh Knight no longer cheats death. Slot Unquiet Rest on Q (press P) for the old safety. | `data/classes/barrow_knight.tres` | Spec |
| A162 | **Build codes** look like `WM1-SC-12B4356789A0-CD-C`: version, class, one character per slot, then the passives and a check letter. They hold the loadout only (no gear or runes). Old codes keep working because new abilities only ever go at the end of a class's pool. | `scripts/combat/loadout.gd` | New |
| A163 | **Carving bench in the Training Yard** (east of the start, E to use). It moves to the hub when there is one. **F4** gives a test gear piece, 4 random rune stone pairs and 2 Polishing Grit, so you can try fusions without farming. | `scripts/levels/carving_bench.gd`, `scripts/core/game.gd` | New |
| A164 | **Runes don't change combat numbers yet.** Carving, fusing, the ??? previews, discovery and polishing all work, but rune stats and twists (Phoenix Burning, Rebirth) wait for the stat system (gearing T13 and T14). | `scripts/items/rune_fusion.gd` | New |
| A165 | **A 10th rune, Might** (the main stat rune from the gearing spec), now drops in Saltgrave too. The 54 fusion family names other than Phoenix are guesses (Magma, Blizzard, Thunderstone, Berserker, Sage...). Rename any in `data/runes/rune_table.tres`. Pure (same rune twice) = 150% of one rune. | `data/runes/rune_table.tres`, `scripts/dungeon/loot_table.gd` | Spec numbers, New names |
| A166 | **Fused values:** each of the two runes rolls between the tier's low and high share of its own best value (Plain 40 to 80%, Twisted 60 to 100%, higher tiers 100%). | `data/runes/rune_table.tres` | Spec |
| A167 | **New ability numbers are first guesses**, all in data: Thunder Fist 700 damage for 6 mana, Breaker 400, Squall Step 500, Grave Javelin 600, Barrow Lantern 160 a second, Blackthorn Staff 420, Root Sweep 380 plus a 250/s heal for 6s, Seed Pebble 6,000 heal (900 damage if it hits an enemy), Gravel Storm half a Pebble Shot per stone and no rune. Passive numbers are in `loadout_tuning.tres`. Wayfinder Stone (Seer movement, 30s) was added early so the Seer has two movement picks. | `data/abilities/**`, `data/tuning/loadout_tuning.tres` | Spec says the effect, numbers New |
| A168 | **Two passives are partial:** Bloodsworn's "Grave runes make 20% less threat" waits for threat tables (only the +25% Blood healing works). Stonehide's "+15% armor" is 15% less damage taken while an enemy is within 5m. | `scripts/combat/barrow_knight_combat.gd`, `ogham_seer_combat.gd` | New |
| A169 | **Loadout screen rules:** a change goes on the bar the moment the loadout is valid, and is saved. You can open the screen in combat to look, but not change anything. Autotests always use the default loadout and never save loadouts or fusion discoveries. | `scripts/ui/loadout_screen.gd`, `scripts/core/game.gd` | New |

## Group roles (added 2026-12-20, spec `specs/group-roles/spec.md`)

Numbers are in `data/tuning/group_roles.tres` and `data/party/*.tres`. The Knight's 5x threat and 3s taunt stay in `barrow_knight_tuning.tres`.

| ID | Assumption | Kind |
| --- | --- | --- |
| A140 | **Threat:** 1 threat per point of damage, Barrow Knight 5x. Healing makes 0.5 threat per point healed, split across every enemy in combat. Code: `ThreatTable`, `EnemyBase._add_damage_threat()`, `EnemyBase.add_heal_threat()`. | Guess |
| A141 | **Switching targets:** someone must beat the current target's threat by 10% to take it over. One rule for melee and range (WoW uses 110% and 130%). `switch_margin`. | Guess |
| A142 | **Taunt:** Grave Call puts the Knight 10% above the top threat and forces the enemy onto the Knight for 3s. Bosses can be taunted. `taunt_bonus`, `BarrowKnightCombat` `grave_call`. | Guess |
| A143 | **Party buffs and curses** (identity over symmetry, Gabriel 2026-12-21): Knight Grave Warcry (+5% physical) or Curse of the Grave (enemies deal 6% less); Seer Sap Blessing (+15% Mana and Sap regen), Birch Blessing (0.4% health per second) or Hawthorn Hex (enemies take 4% more); Stormcaller only Squall Hex (enemies move and cast 15% slower). They also apply to you solo (Gabriel). `data/party_buffs/`, `GroupBuffs`. | Guess (numbers and picks) |
| A149 | **Picking your option:** party buffs and curses are passives in the loadout pool (Gabriel's call 2026-12-21); slotting one uses one of your 2 passive slots. Until PR 16 merges nothing slots them in play; bots and autotests use `debug_party_buff_ids`. `Player.party_buff_ids()`. | Confirmed by Gabriel (passives), Guess (numbers) |
| A144 | **Party bots** stand in for friends: Shieldbearer (tank, 490 damage per second at 5x threat, taunts every 8s, takes 30% less damage), Mender (heals the lowest member for 900 every 1.5s), Striker (1,600 damage per second). Their damage matches the class bots' trio numbers. `scripts/party/party_bot.gd`. | Guess |
| A145 | **Group Drill** stone on the east side of the Training Yard: E starts it (bots for the roles your class doesn't fill, party size 3, a respawning pack of a Huscarl, a Harpooner and a Skeleton). E again ends it. Bots don't go into the dungeon yet. `scripts/levels/group_drill.gd`. | New |
| A146 | **HUD:** party frames under your own frame; the target frame says who the enemy is attacking, and a non-tank sees "THREAT 90%" when close to pulling it. `hud.gd` `_update_party()`, `_threat_text()`. | New |
| A147 | **Enemy hits in groups:** trash cones, sprays, harpoons, fears and strangles hit every party member standing in them, not just the target. Boss mechanics still aim at you; co-op will widen them. `enemy.gd`. | Guess |
| A148 | **Healing matters (first check):** a Knight tanking Brannoc in a trio with a Striker died 10 times in 5 minutes without a healer and once with the Mender (bot plays without dodging). Boss numbers are not retuned yet: that waits for a hand playtest. `--autotest=group_boss`. | Measured |

## Online co-op (added 2026-12-20, spec `specs/online-coop/spec.md`)

| ID | Assumption | Where | Kind |
| --- | --- | --- | --- |
| A100 | The host listens on **UDP port 24680**. On one home network, friends join with the host's local address (the Party panel shows it). Over the internet the host must forward that port on their router, or everyone joins a free virtual LAN such as Tailscale or ZeroTier. Steam lobbies (later) remove this step. | `scripts/net/net.gd` `DEFAULT_PORT` | New |
| A101 | Each player's own game runs their own character (movement, abilities, damage maths); the host runs the world (enemies, bosses, the run, feats). This trusts friends: there is no anti-cheat. A dedicated server can take the host's job later. | `scripts/net/` | New |
| A102 | Friends can only join while the host is in town (Training Yard or hub), never mid-dungeon. | `NetCodec.refuse_reason` | Spec [Guess] N5 |
| A103 | A dead party member stays dead while others fight (no battle resurrection yet), then stands up at the checkpoint once no enemy has been fighting for 3s. If everyone dies it is a wipe, exactly like solo. | `DungeonRun._tick_party_deaths` | Spec [Guess] N19 |
| A104 | Until threat exists, enemies attack the nearest living party member. The group roles work replaces this. | `EnemyBase.attack_target` | New |
| A105 | You see your own damage numbers only, not your friends'. Everyone sees everyone's spell effects and every red ground warning. | `EnemyBase.take_hit`, `Fx`, `Telegraph` | New |
| A106 | For now boss mechanics (Hungry Glyphs, Devour, Hunt and Name Runes, graves, wreckage) and the Stonecircle work for the host only, and friends can't use those objects. Making them work for everyone is the next task (N-T8). | `Interactable.host_only`, `BossBase.player()` | New |
| A107 | When the host leaves, the party ends and friends go back to the Training Yard solo. When a friend leaves, enemies already spawned keep their health. | `Net.leave` | Spec [Guess] N7 |
| A108 | Your party name starts as your character's name; change it in the Party panel (O). It isn't saved yet. | `Net.player_name` | New |
| A109 | State is sent 20 times a second and friends are drawn smoothly about 100 ms behind. A warning that follows a boss, or one cancelled by the boss dying, shows on friends' screens as a still warning that runs to the end. | `Net.SEND_INTERVAL`, `Net._rpc_telegraph` | New |

## Wispmire Hollow bog rules, WT1 (added 2026-12-19)

Numbers are in `data/dungeons/wispmire/bog.tres`. Code is in `scripts/dungeon/bog/`. Try it in the Bog Yard (green portal in the Training Yard).

| ID | Assumption | Kind |
| --- | --- | --- |
| A75 | **Fog drops your lock:** a locked enemy that moves out of your sight range is un-targeted, so you must Tab again when it comes back. The spec only says you can't lock past sight range. Code: `target_selector.gd` `can_see()`. | New |
| A76 | **Bog pools ground lightning** (the spec's open question): a Soaked enemy in a bog pool still counts as on peat. A stone causeway over peat counts as stone. Code: `bog_rules.gd`. | Spec guess |
| A77 | **Mire Grip** counts any movement, including knockbacks, pulls and dashes, toward the 3m that frees you. While gripped you see "Mire Grip" on your buff line. | New |
| A78 | **Fog look:** plain distance fog that thickens or thins over about a second when you walk between areas. Inside a clear patch you see out to 60m. The fog colour comes from the level's sky. | New |
| A79 | Not built yet in WT1: enemies that glow through fog, Mire Grip on enemies, the +10% Earth damage on Grounded targets (no ability deals Earth damage yet), and Glamour's "enemies look like something else". | Scope |

## Weekly goals and gear progression (added 2026-12-20, `specs/weekly-progression`, numbers in `data/progression/progression.tres`)

| ID | Assumption | Where | Kind |
| --- | --- | --- | --- |
| A120 | The week resets Tuesday 00:00 UTC, the same moment as the difficulty ladder's weekly affixes. | `reset_weekday`, `reset_hour_utc` | New |
| A121 | 3 weekly goals a week, picked from a pool of 5 by the week number, so friends share them. Each pays materials plus +0.25 points of super rare recipe luck (the same as 5 clears). Testing keys don't stop goals counting. | `goal_pool`, `wyrd_points_per_goal` | New |
| A122 | Wyrd Cache: 1 / 3 / 6 clears in a week unlock 1 / 2 / 3 choices for next week. Choice N uses your Nth best clear: Hard = item level 110 Purple, Normal = 105 Blue (5 above a drop). | `cache_thresholds`, `cache_item_level_by_tier` | New |
| A123 | Choice 1 is always for your lowest item level slot ("Wyrd's pick"); the others are random different slots, named after Saltgrave items for that slot. An unopened cache waits through an empty week but is replaced by a newer one. | `scripts/progression/weekly_goals.gd` | New |
| A124 | Everyone starts in a White "Wanderer's" set at item level 95. Gear score = average item level of 8 slots. Power curve 95 = 50%, 100 = 60%, 105 = 75%, 110 = 90%, 115 = 100% (the old F7 tier numbers). Item level alone tops out at 90%; enchants and runes are meant to fill the rest. | `starter_*`, `power_curve_*` | New |
| A125 | **Worn gear is now the default power source**, so a fresh save plays at 50% power (White). F7 still forces White to Best in slot, then back to Worn gear. Autotests start at Best in slot. | `scripts/core/game.gd` | New |
| A126 | F8 (testing key) pretends a week has passed, so you can open the cache without waiting. | `scripts/core/input_setup.gd` | New |
| A127 | Names: Weekly Board, Wyrd Cache, Wanderer's gear. Milestones: Starter 95, Normal geared 100, Ready for Hard 105, Hard geared 110, Best in slot 115. | `track_names` | New |
| A128 | Click gear in the bag (B) to wear it; the old piece takes its bag slot, and starter gear is thrown away. Upgrades show a green "▲ +N" in the bag, loot window and cache. | `scripts/items/equipment.gd`, `scripts/ui/hud.gd` | New |

## Runewick hub town (added 2026-12-20, `specs/hub-town`)

| ID | Assumption | Where | Kind |
| --- | --- | --- | --- |
| A110 | The hub is called **Runewick** (*rune* for the world's magic, *wick* from Norse *vík*, a bay). A harbour at dusk: quay south, Rune Square centre, Portal Circle north, Market Row east, Carver's Workshop west, Dummy Yard north-west. | `scripts/levels/runewick.gd` | New |
| A111 | Runewick is where every character arrives (the first scene is now character select). Dungeon exit portals and a new Training Yard portal bring you back there. The Training Yard stays for the tide pool and sparring. | `project.godot`, `scripts/dungeon/dungeon_run.gd`, `scripts/levels/training_yard.gd` | New |
| A112 | **Gold** comes only from selling gear (White 2 up to Cyan 200) and spare recipes (10) to vendors. Vendors don't buy materials. A new save starts with 0 gold. | `data/hub/runewick.tres` | New |
| A113 | **Vendor stock:** Ingrid sells Rune Dust (5 for 25 gold), Sigil Shards (40) and Polishing Grit (120). Old Cathal sells four Tidebound recipes (Chest, Legs, Hands, Feet) at 50 gold each, the gearing spec's vendor price. | `data/hub/runewick.tres` | New |
| A114 | **Enchant recipes:** each Tidebound piece gives +40 of one secondary stat and counts toward the set; it costs 5 Rune Dust (gearing spec). Boss recipes cost the gearing spec's boss cost plus 2 Drowned Salt (Saltgrave's own material); their effects aren't designed yet. Unknown recipes cost 10 Rune Dust and 2 Sigil Shards. | `data/hub/runewick.tres` | Spec + New |
| A115 | **Enchants are stored on the gear** (an `enchant` key) and shown everywhere, but they don't change combat numbers yet, because combat still uses the F7 test gear level. | `scripts/hub/workshop.gd` | Scope |
| A116 | A boss recipe you win is learned at once (as before), so the recipe item in your bag is a spare to sell. A bought recipe is learned at the workshop with **Learn**. | `scripts/hub/workshop.gd` | New |
| A117 | **Dummy trial:** press E at the meter board, and your next hit starts a 60s trial. The best trial is saved per class and gear level. The board lists the last 5 fights. Fights end after the usual out-of-combat time. | `data/hub/runewick.tres` | New |
| A118 | The Portal Circle shows **Wispmire Hollow** and **Cairnmoor** portals that stay dark until their scene files exist, then open by themselves. | `scripts/hub/hub_portal.gd` | New |
| A119 | Autotests other than `hub` start in the Training Yard (as they used to) unless they name a scene, so old test commands still work. | `scripts/core/game.gd` | New |

## Settings, controls and the tutorial (added 2026-12-20, spec `specs/settings-onboarding/spec.md`)

| ID | Guess | Where | Status |
| --- | --- | --- | --- |
| A150 | **Esc opens the menu** when you have no target and no action camera (Esc still clears those first, like WoW). Start opens it on a controller. | `scripts/player/player.gd`, `scripts/core/settings.gd` | New |
| A151 | **Solo pauses** while the menu is open; a group game won't pause. | `scripts/core/settings.gd` (`open_menu`) | New |
| A152 | **Controller layout:** A jump, B dash, X/Y slots 1-2, RB/LB slots 3-4, RT/LT slots 5-6, L3 ultimate, D-pad up/right/left slots 8/10/11, D-pad down interact, R3 target, Back rest, Start menu. The 12-slot bar needs more buttons than a controller has, so Role and the bag start unset; bind them in Esc > Controls. | `scripts/core/input_setup.gd` (`PAD`) | New |
| A153 | **One key and one controller input per action.** Binding a key another action uses swaps the two. Esc and F7 to F12 can't be bound. | `scripts/core/input_setup.gd` | New |
| A154 | **UI scale 75% to 130%.** At 150% the HUD's fixed layout overlaps on a 1600x900 window, so the cap is 130% until the HUD is re-laid out. | `data/ui/settings_tuning.tres` | New |
| A155 | **Tooltip sizes** Small 13, Normal 16 (default, was 14), Large 20. | `data/ui/settings_tuning.tres` | New |
| A156 | **Telegraph kinds** from the old colours: red Danger, yellow Spread (Stormbrand), white Mark (Judgment), blue Hazard (waves). The colour-blind palette is Okabe-Ito (vermilion, yellow, pink-purple, blue), checked by a unit test under simulated protanopia, deuteranopia and tritanopia. Symbols `!`, `< >`, `v`, `~`. | `scripts/core/telegraph.gd`, `data/ui/settings_tuning.tres` | New |
| A157 | **Tutorial lives in the Training Yard**, 15 steps, starts the first time you enter, skippable and restartable from the menu. Practice telegraphs and the Casting Dummy never deal damage. | `data/ui/tutorial.tres`, `scripts/levels/training_tutorial.gd` | New |
| A158 | **Settings file is separate from progress** (`user://wyrdmark_settings.cfg`). Autotests use their own file and skip the tutorial unless they test it. | `scripts/core/settings.gd` | New |
| A159 | Rest at full health ends at once, so the tutorial counts pressing Rest out of combat as done. | `scripts/levels/training_tutorial.gd` | New |

## Cairnmoor open zone (added 2026-12-20, spec `specs/cairnmoor/spec.md`)

| ID | Assumption | Where | Source |
| --- | --- | --- | --- |
| A180 | The zone is called **Cairnmoor**: a heath on the sea cliffs between town and the dungeons. Spots: Hubward Road, the Shieling, Wreck Point, Waystone Ridge, the Open Heath. | `scripts/levels/cairnmoor.gd` | New |
| A181 | Weather loops 90s Clear, then a 30s Squall. In a squall anyone in the open (players and enemies) is Soaked, refreshed every 0.5s for 6s. | `data/zones/cairnmoor/zone.tres` | New |
| A182 | A cairn ring (6m) or the Shieling's roof keeps the rain off. Ground effects (Ogham Stone, Rot Field) placed in a cairn ring last 50% longer. The Knight has no favour of its own beyond that yet. | `zone.tres`, `scripts/zone/zone_director.gd` | New |
| A183 | Zone enemies use their own lighter scaling: health 80% / 140% / 200% and damage 85% / 95% / 105% for 1 / 2 / 3 players. No Hard mode in the zone. | `zone.tres`, `Game.use_scaling()` | New |
| A184 | Events: Raiders at the Shieling (4 waves, hut 20,000 health; success leads to Drive Them to the Sea, failure to Retake the Shieling), Carve the Waystones (3 rings, 12s each solo, 150s limit), The Storm Aurochs (150,000 health, comes with a squall, 180s limit). Timings and health are in each event's `.tres`. | `data/zones/cairnmoor/events/` | New |
| A185 | Each extra player inside an event's radius adds one enemy per wave. Carving goes 50% faster per extra player and pauses while an enemy stands in the ring. | event `.tres` files | New |
| A186 | Rewards: Gold at 60% of the reference score, Silver at 30%, Bronze for any help. The reference is the top score or the event's `full_score`, whichever is higher, so solo players still need to pull their weight. Failure drops one tier. Gold 6 Rune Dust + 1 Sigil Shard, Silver 4, Bronze 2. Score = damage to event enemies + 300 per second on an objective. | `zone.tres`, `scripts/zone/zone_rules.gd` | New |
| A187 | Waystone Stride: +15% move speed out of combat for 10 minutes; it ends when you leave Cairnmoor. | `zone.tres`, `Player.slow_multiplier()` | New |
| A188 | Raiders walk to the hut and hit it with their auto-attack; walking within their aggro range or hitting them pulls them onto you. When you die, event enemies drop combat and go back to the objective. Unfinished events clear their enemies when they end. | `scripts/zone/event_enemy.gd`, `event_site.gd` | New |
| A189 | New enemies: Moor Wolf (2 idle packs), Ebbwalker Raid Captain, Storm Aurochs and Aurochs Calf. Raiders reuse the Ebbwalkers, wights reuse Barrow Wights and Skeletons. | `data/enemies/` | New |

## Answered by Gabriel (2026-12-17)

1. A8: confirmed. The character faces the camera and A/D strafe.
2. A46: ghosts spawn every **5s solo** (3s in groups), so solo players have time to use the Hunt Rune damage boost and try the feats. Set in `hrafnkel.tres` `variants`.
3. A28: Hard stays unlocked from the start while testing.
4. A2: confirmed. The repo specs are the source of truth.
5. A10: **changed.** Targeted spells hit the locked (Tab or clicked) target and fall back to the crosshair; aimed spells go where you face. Y flips it (T is now the shield).
6. A13: **changed.** WoW-style spell queue: press within the last 0.5s of a cast or GCD and it fires next. Off-GCD instants (interrupt, dash, defensives) fire mid-cast. Window in `combat_tuning.tres`.
8. A12: **changed.** R interrupt, Shift dash, T shield, F defensive, E interact, C rest, Y targeting toggle. Players will be able to rebind keys later (not built yet).
7. A15: **changed.** Out-of-combat regen is 2%/s. New **Rest** (C): sit to eat and drink, 10% health and mana per second, out of combat only, broken by moving, casting or damage. A stand-in until fishing, gathering and cooking exist.
9. A43: the boss kill times (about 2.5, 3 and 5 min solo) are the target for **best-in-slot** gear. White gear should be much slower, and feats should need near-perfect play. Until real gear exists, **F7** cycles a test gear level (White 50% power up to BiS 100%, in `combat_tuning.tres`). Boss health may need raising after your first playtest.
10. A45: confirmed. Devour eats the last ability that hit **Morrigh** and throws it back 25% stronger solo. The challenge is finding a hit that's big enough without killing yourself.
11. A48: **changed.** Unwriting is a soft wipe: no new Name Runes, he enrages, and ghost waves grow (1, 2, 3...) every 5s until he dies or you do. `unwriting_wave_interval` in `hrafnkel.tres`.
12. A30: confirmed. A death sends you back to the last checkpoint with cleared packs still dead, so you can change gear and food and pull again.
13. A51: **changed.** A simple bag (30 slots, B to open) keeps boss loot between sessions. Materials stack. When it's full, extra items are left behind.
14. A14, A43 and all damage numbers: **changed to big numbers.** Everything is ×10: 10,000 health at BiS (7,500 in White gear), Lightning Bolt 1,500, Brannoc 180,000 health, and so on. Damage and health numbers written elsewhere in this file are the old ones; multiply by 10.
15. A14 mana: **a mix.** Rotation matters, but gear is a check too. Mana stays at 200 with 5 per second regen. A simple rotation on a dummy drains about 2 mana per second, so a 90s fight ends near empty. In White gear fights last about twice as long, so you run dry unless you gear up, tighten the rotation or pre-position to cut downtime. Check with `--autotest=mana`.
16. Trash: a pack should take 15 to 20s solo at BiS. Players are expected to chain-pull packs and burst them down for faster times, but that should be hard.
17. A51: **changed.** Drops per boss kill: 1 for 1 to 2 players, 2 for 3 players, each with a small chance of one more (10%, **[Guess]**). Each drop still uses the gear 70 / materials 20 / both 10 split. In `loot.tres`.
18. Salvaging gear into materials waits for the enchanting workshop.
19. A9: **changed.** The camera works like WoW (hold right mouse to look and steer). Using an aimed ability (Tidal Surge) turns on the action camera while it casts and for 1s after (**[Guess]**, `aimed_camera_hold_seconds` in `combat_tuning.tres`), then hands the mouse back. V still turns the action camera on for good.
20. A11: confirmed. Tab picks the nearest enemy in front of you and cycles by distance.
21. A20: confirmed. Call the Thunderhead reads runes in carve order, so the order you carve matters.
22. A22: confirmed. Thunderclap knocks back trash, not bosses.
23. A41: **changed.** A pack still pulls together. (Replaced 2026-12-27 by closeness, D58.) New **social aggro**: an idle pack joins when an enemy from a fight is within 12m and in front of it (90° view cone). Both numbers are **[Guess]** in `dungeon.tres`. Pull fights back the way you came to take packs one at a time, or drag a fight toward the next pack to chain-pull on purpose. At 15m or more the Drowning Stair packs (16m apart) always pulled each other, so 12m was chosen.
24. A34: **changed.** Boss arenas lock: when a boss engages, see-through rune walls seal the arena until the boss dies or you die. (2026-12-20: walls now block only the entrance and exit doorways, D38.) The old "run 30m away to reset" is gone.
25. A33: confirmed. A wipe keeps the Stonecircle done and you keep Seer's Blessing.
26. A35: confirmed. Testing keys turn off Low Tide. They won't exist in a real release.
27. A32: **changed.** Waves stay (every 12s, knock you into the water, Soak you). New: 4 driftwood logs on the Causeway path. Stand on one and the wave washes under you, but you fight from a small perch. Idea for later: more debris like this around the dungeon.
28. A23: confirmed. Riptide dashes about 10m.
29. A42: not answered directly; kept as is (a wrong stone replays the order and fails Seer's Path).
30. A55: **changed.** After Hrafnkel an end-of-run screen shows the time, deaths, every feat done or failed this run (with what a failed one needed) and all loot from the run. Esc closes it. A separate lifetime feats screen (like Destiny 2's Triumphs and Collections) is in `docs/ideas.md`.
31. A42: **changed.** A wrong stone replays the order. A second wrong stone ends the Stonecircle for the run: the stones go dark and there's no Seer's Blessing. `stonecircle_max_mistakes` in `dungeon.tres`.
32. A54: **changed.** Materials mix shared and dungeon ones. Shared (gearing spec): Rune Dust 2 to 5, Sigil Shards 0 to 2. Saltgrave's own: **Drowned Salt** 1 to 3, meant for its enchants (the Tidebound set and its boss recipes). Polishing Grit 15%. Counts are **[Guess]**, in `loot.tres`.
33. A19: confirmed. 10% crit for 150% damage.
34. A21: confirmed. Tide Barrier absorbs 15% max health for 20s.
35. A18 and C8: **changed (Gabriel picked it).** lightning hits its target, then each Soaked enemy within 10m of it has a 50% chance (**[Guess]**) to take an arc, up to the spell's arc count (Bolt 2, Static Arc 1). Arcs go TO Soaked enemies, never onward from them. The alternative is Drench as a ground AoE. The old rule stays selectable in `combat_tuning.tres` (`chain_rule`).
36. A40: confirmed, with a rule: only aimed **damage** breaks a Ward Glyph, never an aimed heal. All three v1 classes have an aimed damage ability (Tidal Surge, Barrow Cleave, Pebble Shot), so CC or interrupts aren't needed yet. A later class without one would need them.
37. A1, A3, A4, A7: confirmed. Compatibility renderer on the laptop, no Spec Kit yet, levels built in code, saves on the PC.
38. A53: confirmed, with a naming rule: only a dungeon's own loot, materials and enchants carry its theme. Shared systems, classes and materials get world-wide names, because there will be many classes and dungeons.
39. Not asked one by one (A16, A17, A27, A29, A31, A36, A39, A44, A47, A50): kept as is until the first playtest.
40. Enemies standing in the tide for 2s are Soaked, so the rising water feeds lightning arcs. New D25: water douses fire. Becoming Soaked removes Burning and future fire stacks (list in `combat_tuning.tres` `fire_auras`).

## Mark ladder (added 2026-12-20, `specs/mark-ladder/spec.md`)

Hard mode became a ladder of numbered tiers. All numbers are in `data/difficulty/marks.tres`.

| ID | Assumption | Where | Kind |
| --- | --- | --- | --- |
| A130 | The tiers are called **Marks** (Mark 1 to Mark 10). Normal stays Normal. | `specs/mark-ladder/spec.md` | New |
| A131 | Mark 1 = old Hard (+40% health, +25% damage). Each Mark above adds ×1.10 health and ×1.08 damage, compounding. Cap Mark 10 for v1. | `marks.tres` | New |
| A132 | Par time 25:00 for Saltgrave (any party size), +10s per death. Under 60% / 80% / 100% of par gives +3 / +2 / +1. | `marks.tres` | New |
| A133 | Running out of time does **not** lower your Mark (Mythic+ would lower it by 1). You still get your loot. | `scripts/core/game.gd` `finish_run` | New |
| A134 | Testing keys (F9, F10, F11) make a run untimed, like Low Tide. | `scripts/dungeon/dungeon_run.gd` | New |
| A135 | Affixes: one weekly focus affix at Mark 2+ (Hardened or Crowned), one rotating at Mark 4+, a second at Mark 7+. A 4-week loop that changes on Tuesday 00:00 UTC. | `marks.tres` `schedule` | New |
| A136 | Four rotating affixes: Rallying (trash heals nearby trash 15% on death), Runeburst (4m burst where trash dies, 600 damage after 2.5s), Wyrdfall (3m strike under you every 12s, 800 damage), Downpour (everyone Soaked every 6s). Only pack trash sets off death affixes, never summoned adds; bosses never heal from Rallying. | `marks.tres` `affixes`, `scripts/dungeon/marks/affix_director.gd` | New |
| A137 | Loot: item level +5 at Mark 1 and +2 per Mark after (Mark 10 = item level 123). Rarity step up, Cyan 0.1% and the clear streak start at Mark 1 and don't grow with the Mark. | `marks.tres`, `scripts/dungeon/loot_roller.gd` | New |
| A138 | Mark 1 is open from the start while testing. The Mark Stone next to the red portal in the Training Yard picks the Mark (E steps up, wraps to 1). | `scripts/levels/mark_stone.gd` | New |
| A139 | Hard's per-boss extras (not built yet) move to Mark 3+. Old saves' Hard clears count as Mark clears. | `specs/saltgrave-barrow/spec.md`, `scripts/core/game.gd` | New |

## Putting the 14 pull requests together (2026-12-24)

Fourteen features were built side by side, and some overlapped. These are the choices made while joining them.

| ID | Assumption | Where | Kind |
| --- | --- | --- | --- |
| A190 | The party panel is on **O**. It was P, but P now opens your loadout. | `scripts/core/input_setup.gd` | New |
| A191 | Anything that said "Hard" (weekly goals, the Wyrd Cache, cosmetic unlocks) now means **any Mark**. The Mark sets the reward tier. | `scripts/progression/`, `scripts/cosmetics/` | New |
| A192 | The Mirror (change your look) doesn't open while you are in a party. | `scripts/levels/mirror.gd` | New |
| A193 | The tutorial only runs when you play alone. A first-time player is told in Runewick where to find it. | `scripts/levels/training_tutorial.gd`, `scripts/levels/runewick.gd` | New |
| A194 | In a party, weekly affixes and the Mark come from the host and hit everyone. Boss and trash specials can hit every party member. | `scripts/net/net.gd`, `scripts/dungeon/marks/` | New |
| A195 | In Cairnmoor the host runs the events and weather. Each player gets their own reward. When someone dies in a party, the enemies keep fighting the others; alone, they reset. | `scripts/zone/zone_director.gd`, `scripts/levels/cairnmoor.gd` | New |
| A196 | You reach Cairnmoor from Runewick's Portal Circle, not from the Training Yard. | `scripts/levels/runewick.gd` | New |
| A197 | Selling or salvaging a fused piece asks you to confirm first, like other valuable gear. | `scripts/hub/shop.gd` | New |
| A207 | If a save is damaged, the game loads the save before it and keeps the damaged file as `.broken`. | `scripts/core/save_file.gd` | New |
| A208 | pstack is offered to anyone who opens this repo in Claude Code. gstack is a manual install, because its setup changes settings for all your projects. | `.claude/settings.json`, `docs/engineering.md` | New |

## Mouse movement and exit to hub (2026-12-24)

| ID | Assumption | Where | Kind |
| --- | --- | --- | --- |
| A198 | "Move with left and right click" means the WoW way: hold **both** mouse buttons to run forward and steer. It is not click-the-ground-to-walk. | `scripts/player/player.gd` `move_input` | New |
| A199 | **Exit to hub** asks for a second click when it ends a run or affects a party. The leader takes the whole party; a friend leaves the party. It works in combat too, since Quit game does. | `scripts/ui/settings_menu.gd`, `scripts/core/game.gd` `exit_to_hub` | New |
| A200 | Gabriel: cast sounds were far too loud. Casts are 10 dB quieter (about half as loud to the ear). Hits are 6 dB quieter, because an instant spell plays its cast and hit sounds together. Boss warnings and getting hurt are unchanged. | `data/tuning/feel_tuning.tres` | New |
| A287 | The slow drift back behind you is **on** by default, at 60° a second (WoW uses 180). Holding left while walking lets you look around without changing direction, and a right press turns you to face where you were looking. | `scripts/player/player.gd`, `data/ui/settings_tuning.tres` | New |
| A288 | The cinematic framing is for the action camera on V only. The short switch during aimed abilities, and the normal camera, look the same as before. Numbers and sources: `docs/camera-research.md`. | `data/tuning/camera_tuning.tres` | New |
| A201 | Bosses can't be lifted (Waterspout) or rooted (Wight's Grasp, Rootbind). A lifted boss still takes sure crits from lightning. | `scripts/combat/stormcaller_combat.gd`, `barrow_knight_combat.gd`, `ogham_seer_combat.gd` | New |
| A202 | Brine Lance can strip Frenzy, Warded and Shelled, in that order, one per cast. | `data/tuning/loadout_tuning.tres` (`brine_strip_auras`) | New |
| A267 | "Unique" weapons means looks, motion and sound. No weapon got stronger, faster or longer. | `specs/weapons/spec.md` | New |
| A268 | Weapon hit effects wait for the blade (0.09 to 0.13 s) while the damage number still shows at once, so abilities stay as quick as before. | `scripts/models/weapon_fx.gd`, `data/weapons/*.tres` | New |
| A269 | The triangle limit for a hero went from 20,000 to 23,000 to fit the new weapons. Not measured on a real laptop yet. | `tests/autotest_heroes.gd` | New |
| A266 | The Overload ball stays up for as long as Static is full, and only shows if the Static passive is slotted (it is by default). The staff disappears into the ball with the hands. The ball hits nothing by itself. | `scripts/models/overload_ball.gd`, `scripts/models/class_model.gd` | New |
| A265 | A new Seer starts with a mane and short beard, a new Stormcaller with long white hair and beard. Characters made before keep their choices, so an old Stormcaller may have no beard until you visit the Mirror. | `data/classes/*.tres` (`start_look`) | New |
| A264 | Each class has its own body: the Seer is a stag-folk druid, the Stormcaller a floating wizard whose hands and feet are lightning, the Knight a dragon-helmed lancer with a glaive. The skin tones of the first two are fur colours and ghostly ones. The Knight's model hops on ground-aimed abilities. The knight's glaive counts as the same two-handed sword in the rules. Look only. | `tools/blender/*_body.py`, `data/classes/*.tres` | New |
| A263 | Classes and bosses wear 13 shared surface pictures (metal, wood, cloth and so on), drawn by a script. Players look cleaner than bosses. Look only. | `scripts/models/surfaces.gd`, `tools/make_surfaces.py`, `tools/blender/kit.py` | New |
| A262 | The three Saltgrave bosses are made in Blender. At most 26,000 triangles each. Morrigh wears a crown of thin bones and raven feathers, and Hrafnkel has a crossed-out name on his shield and empty rune beds on his sword. Dead bosses fall and lie there 1.6s. Hullsmash lifts the anchor with one arm, because the other holds the harpoon. Look only. | `tools/blender/brannoc.py`, `morrigh.py`, `hrafnkel.py`, `scripts/models/rigged_boss_model.gd` | New |
| A261 | The three classes are made in Blender too. One file holds one skeleton and every wardrobe part; the game keeps the parts that fit the look. A dressed hero has at most 20,000 triangles. The Seer has young antlers and a leaf mantle, the Stormcaller a wave of cloth over one shoulder, the Knight glowing runes and a skull belt. A dead player now falls over instead of tipping like a plank, so the camera no longer tilts. Look only. | `tools/blender/heroes.py`, `scripts/models/class_model.gd` | New |
| A260 | Trial: the Ebbwalker Raider is made in Blender by a script, in a bright, chunky style that matches the new scenery. Its budget is one mesh, 4 materials and 15,000 triangles. Dead raiders fall over and lie there 0.9s before they vanish. Look only. | `tools/blender/`, `scripts/models/rigged_trash_model.gd`, `data/enemies/ebbwalker_raider.tres` | New |
| A203 | Fog Bank stops enemies choosing or chasing you, but their area attacks and telegraphs still hit you, and your threat is kept for when it ends. | `scripts/enemies/enemy_base.gd` (`is_hidden`), `scripts/bosses/boss_base.gd` | New |
| A204 | Raise Thrall's thrall is a 5,000-health tank bot that lasts 20s and is only in its owner's game in co-op. Raise Thrall is instant (no cast time). | `data/party/barrow_thrall.tres`, `scripts/combat/barrow_knight_combat.gd` | New |
| A205 | Stone storm: each Gravel Storm pebble fired from inside your stone hits what it meets three times (no spread). Sacred Grove also makes Grind free. | `scripts/combat/ogham_seer_combat.gd` | New |
| A206 | Number guesses for the new abilities: Ball Lightning 220 a zap, Brine Lance 700, Thorn Sling 300 plus 180 a second, Hawthorn Hedge 150 a second, Shroud gives 0.02 Grit per point soaked, Walk the line heals 600. | `data/abilities/*/`, `data/tuning/loadout_tuning.tres` | New |
| A320 | The Hollow Courts: the story details, every new word and name except Hawmoor, the shapes of the vow marks and each place's landmark. The words, the letters and Hawmoor are in the game. So is Saltgrave's cove. So is Wispmire's ferry landing, where the fare for the ferry is a name, so name tags hang along the jetty. Also a guess: the Oathtree is 17 metres tall and carries flowers and berries at once, a cracked bronze bell six metres wide lies in the cove under the broken tower it fell from, an island shaped like a sleeping whale lies in the sea to the west, three fairy hills with lit doors stand behind the town, and crooked trees replace the pines around it. | `specs/hollow-courts/spec.md`, `data/names.tres`, `scripts/scenery/court_props.gd` | New |
| A321 | Townsfolk may have up to 300,000 triangles, make a gesture every 9 to 18 seconds, and turn their head to a player within 6.5 metres. Which gestures each one makes is made up too. Nobody has measured the frame rate on a real graphics card yet. | `tools/blender/npc_moves.py`, `scripts/models/npc_model.gd` (H24, H25) | New |
| A340 | In a level with a walk map, a chasing enemy looks for its way again every 0.4 seconds, or when its target has moved 1.5 metres. It fits through gaps 1 metre wide. | `scripts/combat/combat_tuning.gd` `repath_*`, `scripts/core/walk_map.gd` (D57) | New |

## Character select (2026-12-25)

| ID | Assumption | Where | Kind |
| --- | --- | --- | --- |
| A209 | Gold, learned enchant recipes, clears, Marks, weekly goals, the Wyrd Cache and Wyrd luck belong to each character. Unlocked cosmetics, rune discoveries and settings are shared. | `scripts/core/game.gd` `save_progress` | New |
| A210 | You can have up to 10 characters. | `data/cosmetics/creation.tres` (`max_characters`) | New |
| A211 | A deleted character's file is renamed to `.deleted`, not erased, so it can be rescued by hand. | `scripts/core/character_store.gd` `remove` | New |
| A212 | Change character isn't possible in a party: you leave the party first. | `scripts/ui/settings_menu.gd` | New |
| A213 | The class stones stand north-east of Rune Square, behind Market Row. | `scripts/levels/runewick.gd` | New |

## Ability screen (2026-12-25)

These replace the slot parts of A160 and A169.

| ID | Assumption | Where | Kind |
| --- | --- | --- | --- |
| A214 | A build can hold only one Ultimate. Placing a second one takes the first off the bar. | `scripts/combat/loadout.gd` (`SINGLE_KINDS`) | New |
| A215 | A build must have a builder and a spender. Without an interrupt, movement or guard ability it only warns. | `scripts/combat/loadout.gd` (`REQUIRED_KINDS`, `ADVISED_KINDS`) | New |
| A216 | The action bar shows icons without ability names. Names are in the tooltips and on the ability screen. | `scripts/ui/hud.gd` | New |
| A217 | Icon colours follow the school of magic, not each ability's own colour, so yellow always means lightning and blue always means water. | `data/ui/ability_art.tres` | New |
| A218 | The screen groups abilities as Builders, Spenders, Skills, Ultimates and so on. "Core" and "Flex" are gone from what players see. | `scripts/combat/loadout.gd` (`job_of`) | New |
| A219 | Placing an ability plays a quiet stone tap with a rune ringing. It uses the sound volume slider like every other sound. | `data/tuning/feel_tuning.tres` (`ui_volume_db`), `tools/make_sounds.py` | New |
| A330 | Passive icons show their picture a bit smaller (1.3) and spenders slightly smaller (1.08), because their outlines cut off more of the corners. | `data/ui/ability_art.tres` (`picture_fit`) | New |
| A331 | Painted icons keep the job outline and the school-coloured edge, so you can still tell a builder from a guard at a glance. | `scripts/ui/ability_icon.gd` | New |
| A393 | Hawmoor's Portal Circle is now the Crossings: the drowned bell ends the street, the ferry's pond is on the right, Cairnmoor's portal on the left. The bell leads to the Salt Court; the old Saltgrave has a plain portal past the pond, and its stone also offers Normal. Everyone starts on Normal, and the last Mark is remembered while Normal is picked. | `scripts/levels/runewick.gd`, `mark_stone.gd` | New |
| A394 | An entrance has four looks: Normal, Mark 1 to 3, 4 to 6 and 7 to 10. The bell gains skulls and coral thorns, then chains, then drowned hands, and swings harder. The ferry gains skulls, giant ribs, then a stag's skull and hands. Both stay calm until the Salt Court and Wispmire have Marks. | `data/difficulty/marks.tres` `gate_look_marks`, `scripts/scenery/gate_props.gd` | New |

## Environment art (2026-12-25)

| ID | Assumption | Where | Kind |
| --- | --- | --- | --- |
| A240 | ~~Scenery is built from simple shapes, not downloads.~~ Replaced 2026-12-25 by photo scans, see A282. | `scripts/scenery/` | Changed |
| A241 | Runewick is always at dusk with northern lights. | `data/scenery/runewick.tres` | New |
| A242 | The Training Yard is a wooden ring fort in the morning. Its palisade now stops you walking off the edge. | `scripts/levels/training_yard.gd` | New |
| A243 | Saltgrave Barrow is open to the sky, though it is a burial mound, so the camera never hits a roof and warnings stay easy to see. | `scripts/scenery/saltgrave_scenery.gd` | New |
| A244 | Each area of the barrow has its own light: sand, drowned blue, green (Stonecircle), violet (Morrigh), cold blue (Hrafnkel). | `data/scenery/saltgrave_*.tres` | New |
| A245 | Wispmire Hollow is open to walk through without enemies or loot. Sizes are a first try. | `scripts/levels/wispmire_hollow.gd` | New |
| A246 | Training dummies are straw. Dummies and shopkeepers got a simple look, because a bare capsule in a dressed town looks broken. Real character art is still to come. | `scripts/models/dummy_model.gd`, `scripts/hub/trader_figure.gd` | New |
| A247 | Runes on scenery are real Elder Futhark letters. Three that modern hate groups use as symbols (sowilo, tiwaz, othala) are left out. | `scripts/scenery/runes.gd` | New |
| A248 | An **Extra scenery** setting (on by default) hides grass, smoke, mist, birds, lamp glow, light beams and soft corner shading for slow laptops. | `scripts/core/settings_data.gd` | New |
| A249 | Cairnmoor's look: a late-afternoon heath with purple heather, five stacked waystones, a turf-roofed hut with antlers on its gables, a hollow hill in the west, Saltgrave's drowned towers out at sea, and a 17-metre stone with a hole (the Vow Stone) in the north. A squall turns the sky slate blue in 3 seconds. | `scripts/scenery/cairnmoor_scenery.gd`, `data/scenery/cairnmoor.tres`, `cairnmoor_squall.tres` | New |
| A251 | Every area of a dungeon has its own sky, even under the open barrow: gold, night blue, green, violet. Mood beats realism. | `data/scenery/` | New |
| A252 | Copies of the game from before this change can't join a party with it (co-op version 6), because the Wispmire portal leads to a place they don't have. | `scripts/net/net.gd` `VERSION` | New |
| A253 | The bigger the party, the farther out it starts: 1 or 2 at the cove, 3 or 4 one area before it, 5 two areas before it. Which of the two spots you get is rolled each run. | `data/dungeons/saltgrave/dungeon.tres` `starts` | New |
| A254 | All starts lead to the cove and the same three bosses. No start has its own boss yet. | `scripts/levels/saltgrave_starts.gd` | New |
| A255 | Party numbers for 4 and 5: enemy health 325% and 400%, damage 130% and 140%, one more enemy per pack per player, 2 and 3 gear drops, more name runes, glyphs and huscarls. Never tried by real people. | `dungeon.tres`, `bosses/*.tres`, `scripts/dungeon/loot_table.gd` | New |
| A256 | Extra par time: beach and cave 1 minute, reef and headland 3, longship 5.5, war camp 7. | `dungeon.tres` `extra_seconds` | New |
| A257 | Morrigh's door is sealed. Parties of 1 to 3 break one seal (their choice of side room), 4 or 5 break both. | `dungeon.tres` `seals_by_party_size` | New |
| A258 | Locks open by standing next to them for 2 seconds after the guards die, with no key press. | `scripts/dungeon/route_switch.gd` | New |
| A259 | Copies of the game from before this change can't join a party with it (co-op version 7), because the dungeon is laid out differently. | `scripts/net/net.gd` `VERSION` | New |
| A270 | Chained Harpoon comes every 40s and picks one random player and whoever is closest to them. It yanks them together first, so running apart always takes effort. | `data/dungeons/saltgrave/bosses/brannoc.tres` | New |
| A271 | With 3 or more players the others can also cut the chain by breaking its middle link (7,000 health before party scaling). | `brannoc.tres` `chain_can_be_cut`, `data/enemies/harpoon_chain.tres` | New |
| A272 | The first Feast starts 28s into Morrigh's fight, and she never starts Devour within 6s of one. Damage and heals still work while she eats them; she returns a copy. | `data/dungeons/saltgrave/bosses/morrigh.tres` | New |
| A273 | What Feast returns has no cap, so a big burst into it can kill the group. The first second is free, and builders and fillers don't fail Starved. | `morrigh.tres` `feast_grace_seconds` | New |
| A274 | In groups each Blood Scrawl stack is half as strong as the solo one, lasts 14s and caps at 150%. | `morrigh.tres` `blood_scrawl_*` | New |
| A275 | Hands stick out of the hand graves from the start of the fight. They start pulling up a skeleton at 16s, then every 30s. After the skeleton climbs out, that grave is open. No hands in phase 3. | `hrafnkel.tres` `first_rise`, `rise_*`, `data/enemies/grave_hands.tres` | New |
| A276 | The Soul Urn has 9,000 health before party scaling. If he swallows it he heals 5%. | `hrafnkel.tres` `urn_*`, `data/enemies/soul_urn.tres` | New |
| A277 | In groups Judgment can't be dodged, only softened with a defensive or a shield, as the spec's "takes turns" suggests. | `scripts/bosses/hrafnkel.gd` | New |
| A278 | In groups a grave still breaks a Bindrune Seal, as it does solo, on top of an ally's heal, ward or aimed ability. | `scripts/bosses/hrafnkel.gd` | New |
| A279 | Ghosts chase only the rune carrier. | `scripts/bosses/hrafnkel.gd` | New |
| A280 | Only one shield-bearer comes, also with 4 or 5 players. | `hrafnkel.tres` `shieldbearers` | New |
| A281 | Anyone still dead when Hrafnkel falls stands back up. | `scripts/bosses/hrafnkel.gd` | New |
| A295 | The Knight carries the glaive in one hand while standing, so the same stance fits the shorter swords. Attacks still use both hands. | `tools/blender/idles.py` `Knight` | New |
| A296 | Gestures: Knight rolls his shoulders and turns the glaive, or looks over his shoulder. Stormcaller plays with a spark, strokes his beard, or looks at the sky. Seer stands alert like a deer, offers a hand as if to a bird, or paws the ground. First one after 4 to 8 seconds, then every 9 to 18. | `tools/blender/idles.py`, `class_model.gd` `FIRST_FIDGET`, `NEXT_FIDGET` | New |
| A297 | Heads turn at most 60 degrees and give up when the target is far behind. | `scripts/models/head_look.gd` `REACH`, `GIVE_UP` | New |
| A300 | The people of Runewick are Muirne, a strong trader in metal and rune dust with a red braid, Cathal, a thin old scholar who sells recipes, and Goban, the smith of the Carver's Workshop. Names, ages, looks and characters are made up, and so are which vow mark each one wears (Earth, Haste, Fire) and the hawthorn sprig as the token of the town. | `tools/blender/npc_*.py`, `scripts/hub/` | New |
| A250 | The scenery limits (lamps, triangles, meshes) are guesses for a gaming PC. Frame rate has never been measured on a real graphics card. | `tests/scenery_shots.json` (`rules`) | New |
| A282 | Scenery uses free CC0 scans from Poly Haven and ambientCG only. They add about 110 MB to the repo. | `tools/scans.json`, `assets/scans/` | New |
| A283 | Houses, ships and rune stones are still our own shapes wearing scanned wood and stone. Rocks, cliffs, barrels, chests, fallen wood and ferns are scanned models. | `scripts/scenery/props.gd` | New |
| A284 | At most 8 lamps cast shadows at once near the player. | `tests/autotest_scenery.gd` `SHADOW_LAMPS` | New |
| A285 | The reef's corals and weed are muted instead of neon, so runes and warnings stay the brightest things on the ground. | `scripts/scenery/saltgrave_starts_scenery.gd` | New |
| A286 | The Bone Crypt is lit by warm torches and the queen's court by warm lanterns, as a contrast to the cold sky. | `saltgrave_scenery.gd`, `wispmire_scenery.gd` | New |

## Spenders (added 2026-12-25, `specs/spenders/spec.md`)

| # | Assumption | Where | Status |
| --- | --- | --- | --- |
| A226 | The Stormcaller gets 5 spenders, the Knight and Seer 4 each. | `data/classes/*.tres` | New |
| A227 | The new names (Hammerfall, Skyspear, Storm Mantle, Hanging Storm, Grave Volley, Bonewhirl, Headsman's Due, Thornquake, Menhir Shot, Walking Grove) and every pattern name are placeholders you can change. | `data/abilities/` | Kept for now (Gabriel, 2026-12-25) |
| A228 | The starting builds hold two spenders: the everyday one on key 6 and the melee or ranged one on key 5 (Gabriel, 2026-12-25). To make room, Cairn Slam and Gravel Storm leave the starting bar and Downpour moves to G. All three stay on the ability screen. Bars you already saved don't change. **[Guess]**: which abilities make room. | `data/classes/*.tres` `default_loadout` | Partly answered |
| A229 | Hammerfall is the hardest single hit a Stormcaller has, because standing in melee is a risk. | `hammerfall.tres` | New |
| A230 | Skyspear and Menhir Shot keep your runes when there is nothing to hit. | `stormcaller_combat.gd`, `ogham_seer_combat.gd` | New |
| A231 | You can have one of each following effect (mantle, cloud, spin, grove). Using the same spender again replaces its old one. | `class_combat.gd` `start_follow_zone` | New |
| A232 | Shields from the new spenders stop at 20% of max health in total. | `spender_tuning.tres` | New |
| A233 | Crown of the Barrow King and Bone Armor work with every Knight spender, not only Barrow Verdict. | `barrow_knight_combat.gd` `spend_slate` | New |
| A234 | Headsman's Due does 60% more damage below 35% health, and a kill with Clean Cut gives 2 Grave runes back. | `spender_tuning.tres` | New |
| A235 | Dread Sentence (one of each rune) makes Headsman's Due a second interrupt. | `barrow_knight_combat.gd` | Confirmed by Gabriel, 2026-12-25 |
| A236 | Grave Volley's drag and root work on trash only, never on bosses. | `barrow_knight_combat.gd` | New |
| A237 | Menhir Shot heals if it hits an ally and hurts if it hits an enemy. | `ogham_seer_combat.gd` | New |
| A238 | A Slate with a pattern always gives its bonus. A Knight or Seer mix with no pattern still does each rune's effect. | `rune_slate.gd` `pattern` | New |
| A239 | All new spenders are open from the start. None has to be earned. | `data/classes/*.tres` `pool` | New |

## How fights look (2026-12-26, `specs/combat-look/spec.md`)

| ID | Guess | Where | Status |
| --- | --- | --- | --- |
| A332 | Hold a key to see an ability's zone, let go to use it. On from the start, can be turned off. | `scripts/combat/ability_aim.gd` | New |
| A333 | Interrupts, movement, guards and abilities without a cooldown never wait for the key to come up. | `scripts/combat/ability_zone.gd` `can_aim` | New |
| A334 | Only Hullsmash and Unsworn Blade lose their red shape. Attacks on a random player, from the sky, by smaller enemies or by the level keep theirs. | `hidden_warnings` in `data/dungeons/saltgrave/bosses/*.tres` | Confirmed 2026-12-26 |
| A335 | An attack without a red shape cracks the ground where it landed. | `scripts/core/telegraph.gd` | New |
| A336 | Friends see your zones, a little fainter. | `scripts/combat/zone_mark.gd` | New |
| A337 | At most 24 hit effects at once, and one per enemy every 0.12 seconds. | `data/tuning/combat_look.tres` | New |

## Wispmire's enemies and bosses (added 2026-12-26, `specs/wispmire-hollow/spec.md`)

| # | Assumption | Where | Status |
| --- | --- | --- | --- |
| A350 | Every health, damage and timing number in Wispmire is a guess. Only self-playing bots have tested them, never a person. | `data/enemies/`, `data/dungeons/wispmire/` | New |
| A351 | A boss attack from the boss's own body has no shape on the ground. One that lands somewhere else keeps it. | `hidden_warnings` in each boss `.tres` | Confirmed by Gabriel, 2026-12-26 |
| A352 | Four and five players get the trio's boss rules with a little more of everything, and Fiachra marks a second player. | boss `.tres` `variants`, `threefold.gd` | New |
| A353 | With one or two players you can dash out of Fiachra's Cord yourself. With three or more a friend cuts it. | `threefold.gd` | New |
| A354 | Changelings turn your abilities into enemy moves. They don't cast your real spells. | `mirror_move.gd` | New |
| A355 | The interact key accepts Síofra's bargain and the rest key refuses it. Ignoring it refuses it. | `hollow_spells.gd` | New |
| A356 | Wispmire has one recipe per boss for now, and no Orange or Cyan item. | `data/dungeons/wispmire/loot.tres` | New |
| A357 | A Wispmire run at a Mark has 25 minutes on the clock. | `data/difficulty/marks.tres` | New |

## Running smoothly (2026-12-26)

| ID | Assumption | Where | Kind |
| --- | --- | --- | --- |
| A358 | Enemies further than 85 metres from the camera aren't drawn or moved, and their shadows end at 45 metres. | `scripts/models/rigged_trash_model.gd` | New |
| A359 | What Low and Medium give up, and that a new player starts on High unless the graphics are part of the processor. Never tried on a real graphics card. | `data/graphics/*.tres`, `scripts/core/graphics.gd` | New |
| A360 | Lamps cast no shadows of cloth and leaves; the sun does. | `scripts/scenery/scenery.gd` | New |
| A361 | The limits on separate scenery meshes went up (Hawmoor 220 to 240, yard 60 to 90, Saltgrave 900 to 950), because big scenery is now cut into blocks. | `tests/scenery_shots.json` | Changed |

## The Salt Court and the admin panel (2026-12-27)

| ID | Assumption | Where | Kind |
| --- | --- | --- | --- |
| A362 | Playing alone with bigger enemy groups changes only how many enemies there are. Their health and damage, and the bosses, stay those of one player. | `Game.pretend_party`, `scripts/dungeon/pack.gd` | New |
| A363 | F1 opens the admin panel, the old testing keys are gone, and enemies don't notice you while you fly. | `scripts/ui/admin_panel.gd`, `specs/admin-panel/spec.md` | New |
| A364 | An enemy killed from the panel counts as a real win: loot, weekly goals and gates. | `EnemyBase.kill()` | New |

## Gear stats in fights (added 2026-12-26, `specs/gearing/spec.md` R17 to R24)

| # | Assumption | Where | Status |
| --- | --- | --- | --- |
| A370 | Every rarity has its own item level (White 95 to Cyan 115), and a Mark adds +2 per level above Mark 1 instead of +5 and then +2. | `gear_stats.tres`, `marks.tres` | New |
| A371 | How strong 100 points of each stat are, and what Mastery does for each class. Finished Blue gear ends about 20% above the old Best in slot. | `gear_stats.tres` | New |
| A372 | Heals can crit, but only by the Crit your gear gives. | `class_combat.gd` `heal_unit` | New |
| A373 | Element vows are 1.2% to 2.4% (was 2% to 4%), and give half on hits of another element so every class can use them. | `rune_table.tres`, `gear_stats.tres` | New |
| A374 | Water weakens Fire vows to a quarter on Soaked enemies and helps Frost and Storm. Peat helps Earth and Fire. | `gear_stats.tres` | New |
| A375 | The three boss enchants that said "not designed yet" have stand-in stats until the new boss loot is designed. | `data/hub/runewick.tres` | New |
| A376 | Phoenix: any ability on the global cooldown adds Burning, not only fire ones. Blessed gives +0.6% Fire a crit, up to +3%. Rebirth gives +25% crit damage and works once every 15 minutes. | `gear_stats.tres`, `vow_effects.gd` | New |
| A377 | You can enchant and swear vows on gear you wear. | `workshop_bench.gd`, `carving_panel.gd` | New |
| A378 | Old saves: item levels rise to the rarity's level, and element vows shrink by 40% to match the new range. | `gear_item.gd` `bring_up_to_date` | New |
| A379 | Gear power keeps growing past item level 115, up to 115% at 130, so high Marks still reward you. | `progression_tuning.gd` | New |
| A380 | The old straight Saltgrave stays open beside the drowned city, because only it has loot for every boss and Marks. It is renamed Old Saltgrave Barrow and stands off the street (H30). | `portal.gd`, `runewick.gd` | New |

## Playing through Steam (2026-12-27)

| ID | Assumption | Where | Status |
| --- | --- | --- | --- |
| A390 | Until the game has its own Steam app id it uses 480, Valve's sample game, for small tests with friends. Steam shows "Spacewar". | `data/net/steam.tres` | New |
| A391 | Only Steam friends can see and join a party. There is no public list. | `scripts/net/steam_party.gd` `host` | New |
| A392 | The game signs in to Steam as soon as it starts, so an invite can reach you anywhere in the game. | `scripts/net/steam_party.gd` `_ready` | New |
| A395 | The Salt Court is 312 m across inside its wall, with houses of 14 to 29 m and alleys 5.6 m wide. Gabriel asked for massive, not for these numbers. | `prototypes/saltgrave_layouts/layout.gd` `GROW`, `layout_mixes.gd` | New |
| A396 | A pack joins a fight within 10 m on its own floor (4 m up or down) with nothing solid in between. Gabriel asked for the rule, not the numbers. | `scripts/dungeon/dungeon_data.gd` `join_radius`, `join_height` (D58) | New |
| A397 | Senan's Pull the Plug takes 5 s, not 4, so a slowed player at the far wall (24 m) can still get out on foot. | `data/dungeons/salt_court/bosses/senan.tres` `plug_cast` | New |
| A398 | Brannoc in the Salt Court: whole ships, no tide, he tears them apart and the pieces fall by physics (Gabriel). How often, how many pieces, how hard, Over the Shoulder's timing and the 30% phase are ours. | `specs/salt-court/brannoc.md`, `scripts/bosses/harbour_brannoc.gd` | New |
| A399 | His vow: every ship comes home. | `specs/salt-court/brannoc.md` | New |
| A400 | He is 6.2 m tall there, up from 4.6 m, because he pulls ships by hand. | `data/dungeons/salt_court/bosses/brannoc.tres` | New |
| A401 | An enemy notices you if it can see you, you are at most 4 m above or below it, and the walk to you is at most three times its range. | `scripts/combat/combat_tuning.gd` `notice_*` (D59) | New |
| A402 | A pack gives up after 10 s without seeing you or being hit, or 50 m from home. It walks home healed and can't be hurt on the way. | `scripts/combat/combat_tuning.gd` `lose_sight_seconds`, `leash_metres`, `go_home_*` (D61) | New |
| A403 | Enemy health bars show within 40 m, also at full health, and stop shrinking after 12 m. Your own bar turns red below 35% health. | `data/tuning/feel_tuning.tres` `enemy_bar_*`, `low_health_share` (specs/health-bars) | New |
| A404 | "Login screen" means the title you see when the game starts. There are no accounts. | `specs/title-screen/spec.md` | New |
| A405 | The title is a night lake with a giant hawthorn and a door of light, and the line "Every vow has a price". | `scripts/scenery/vow_lake.gd`, `scripts/ui/title_overlay.gd` (T1, T2) | New |
| A406 | The Wreck Captain "gave up the shore to keep their crew" and the Grief Binder "gave up their tears to carry yours". The other three prices are from the Hollow Courts pitch. Each class also has its own vow mark here. | `data/stage/*.tres` (T6) | New |
| A407 | Up to four other characters wait behind the one you picked. | `scripts/ui/character_stage.gd` (T5) | New |
| A408 | The first boss passes by behind the mountains after 40 quiet seconds, the next ones 35 to 75 seconds apart. Old Lanthorn, Síofra, Senan, Brannoc, Fiachra and Morrigh may come. Silent, without a name. | `data/stage/guests.tres` (T11) | New |
