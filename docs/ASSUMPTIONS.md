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
| A24 | Soaked: +20% lightning damage, 15s, chains within 10m, 2s in water to get Soaked. | Spec |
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
| A49 | Not built (groups only): Chained Harpoon, Feast, Soul Urn, hand graves with health and Rise, Restless No More feat. | Scope |

## Feats, luck and loot (numbers in `data/dungeons/saltgrave/loot.tres` and `dungeon.tres`)

| ID | Assumption | Kind |
| --- | --- | --- |
| A50 | 7 of 8 feats work solo; Restless No More shows as "groups only". Unbroken Hunt needs you to pick the Hunt Rune up at least once. Grounded solo = no Stormbrand ever hits you while Soaked. | Spec, details New |
| A51 | The loot window shows one personal roll per boss: gear (70%), materials (20%) or both (10%); gear has 2 random secondary stats of about +40; item level 100 (105 on Hard). Loot is shown, not kept: there is no inventory yet. | Spec split, the rest New |
| A52 | The rare recipe roll is your Stormcaller recipe from that boss at 5% + 1.25 points per feat done + 0.05 points per lifetime clear, only while you don't own it. Won recipes are saved. | Spec |
| A53 | Item names for the Stormcaller's weapon: "Witchbone Staff" and "Unwritten Staff". | New |
| A54 | Materials: 2 to 5 Barrow Dust, 0 to 2 Salt Shards, 50% for 1 to 2 rune stones (the boss's two favoured types are 3× as likely), 15% for Polishing Grit. | Spec rates, names New |
| A55 | After Hrafnkel a portal home opens and the clear time shows; the clear counts toward Wyrd. | Spec |

## Barrow Knight and Ogham Seer (added 2026-12-17)

Ability numbers are in `data/abilities/barrow_knight/` and `data/abilities/ogham_seer/`; class numbers in `data/tuning/barrow_knight_tuning.tres` and `data/tuning/ogham_seer_tuning.tres`. **Role damage (Gabriel, 2026-12-17):** DPS does the most damage, the tank a little more than the healer, the healer the least (unless gear is built for damage). Like WoW group content, a tank deals about **30%** and a healer about **20%** of a DPS class's damage in a group. The tank catches up in big AoE pulls and adds a damage debuff. **Solo pace by role (Gabriel picked 2026-12-17):** solo kill times stay proportionate to the role. The Knight clears about **1.5x** slower than the Stormcaller but dies less; the Seer clears about **2x** slower and rarely dies. **Lone Path** sets this: Knight +90% damage and 45% damage reduction solo (+40% and 20% duo); Seer +110% damage solo (+50% duo) **[Guess for the duo values]**. Test bot at best in slot: in a trio on one dummy, Stormcaller about 1,630 damage per second, Knight about 515 (31%), Seer about 305 (19%). Solo through all 9 trash packs: Stormcaller 14 to 28s per pack and 4 deaths, Knight 14 to 43s and 2 deaths, Seer 29 to 46s and 0 deaths.

| ID | Assumption | Kind |
| --- | --- | --- |
| A56 | **Switching class:** three class stones in the Training Yard (press E). They stand in for a character screen. Your pick is saved. | Confirmed for playtesting |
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
| A90 | **Models are built from simple shapes in code** (boxes, balls, rods, rings), chunky and low-poly, like the levels (A4). No imported art yet. Bosses first; trash and classes follow (models spec VT2, VT3). `scripts/models/`. IDs A81 to A89 are left free for the bug-fix work running at the same time. | New |
| A91 | **Devour pulls you in slowly** (Gabriel asked: very slow, never interrupts casting). 1.5m per second during the 3s cast, stopping 3m from her; you can walk against it and it doesn't count as moving, so casts keep going. The speed and stop distance are **[Guess]**, `devour_pull_speed` and `devour_pull_stop_distance` in `morrigh.tres`. Code: `Player.drift_toward()`. | Gabriel asked, numbers New |
| A92 | **Tells are the same on Normal and Hard**, including Brannoc's orange harpoon aim line. | New |
| A93 | **Jumps are WoW-style:** no steering in the air (`air_control` 0 in `combat_tuning.tres`). Gabriel asked for "like WoW" and confirmed none at all (2026-12-20). | Confirmed by Gabriel |
| A94 | **Game feel numbers:** hit stop 0.05s (0.1s on crits and spenders), 6% pop, small shake on big hits, shake for losing health capped at 0.25m. All in `data/tuning/feel_tuning.tres`. | New |
| A95 | **Placeholder sounds are made in code** (`tools/make_sounds.py`), no downloaded audio, so there are no licences to track. Gabriel: use these for now (2026-12-20). | Confirmed by Gabriel |
| A170 | **Cosmetics rule: everything is earned, nothing is sold or gives power.** Every cosmetic lists a source in the game (starter, boss loot, feat, clears, Hard clears or a boss kill) and no cosmetic has a stat. Tested by K14 and K15 in `tests/run_tests.gd`. | Gabriel's lead-designer list, wording New |
| A171 | **Creation choices:** name 3 to 16 letters with at most one space, ' or -; Build (Slim, Standard, Broad), Height (Short, Average, Tall, looks only, hit box unchanged), 8 skin tones, 5 woad face markings, 6 hair styles, 8 hair colours, 4 beards. All lists and widths in `data/cosmetics/creation.tres`. No body-type choice yet (open question). | New |
| A172 | **The creation screen opens on first launch** from whatever scene the game started in, and after Begin you go to the hub when it exists, otherwise the Training Yard. `Cosmetics._open_creation_first()`, `Cosmetics.go_home()`. Autotests skip it and play a character called Tester. | New |
| A173 | **The Mirror** (Training Yard, west of the class stones, E) reopens the creation screen for free. It changes looks and the name, not the class. `scripts/levels/mirror.gd`. | New |
| A174 | **Wardrobe slots:** head, outfit and weapon, plus a main and a trim dye, saved per class. Title is shared by all classes. Opened with **U**. `scripts/ui/wardrobe_panel.gd`. | New |
| A175 | **Dyes are unlocks, not consumables:** once earned, use them as often as you like (GW2 style). 7 starter dyes, 5 earned. | New |
| A176 | **Transmog looks unlock when the item first drops for you**, even if your bag is full, and are shared by every class that can wear them. Staffs are Seer and Stormcaller only; the two greatswords are Knight only. | New |
| A177 | **What unlocks what** (all in `data/cosmetics/catalog.tres`, written by `tools/make_cosmetics_files.py`): one title per Saltgrave feat; titles at 1, 10, 50 and 100 clears and 1 Hard clear; Rune Circlet at 1 clear; Brine Silver at 5 clears; Tide-Forged Greatsword and Saltgrave Black on the first Hard clear; Drowned Teal, Rune-Eater Violet and Barrow King Gold for the first kill of each boss, plus Wreck-Warden's Cleaver for Brannoc. Names are **[Guess]**. | New |
| A178 | **Feat titles unlock the moment the feat completes**, even if the run fails later. Clear counts include Hard clears. Unlocks are never taken away. | New |
| A179 | **Saves:** your character and unlocks live in `user://wyrdmark_character.cfg`, separate from `wyrdmark_save.cfg`. Autotests never write it. Only your own nameplate shows for now; other players' looks come with multiplayer. | New |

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
23. A41: **changed.** A pack still pulls together. New **social aggro**: an idle pack joins when an enemy from a fight is within 12m and in front of it (90° view cone). Both numbers are **[Guess]** in `dungeon.tres`. Pull fights back the way you came to take packs one at a time, or drag a fight toward the next pack to chain-pull on purpose. At 15m or more the Drowning Stair packs (16m apart) always pulled each other, so 12m was chosen.
24. A34: **changed.** Boss arenas lock: when a boss engages, a see-through rune wall seals the arena until the boss dies or you die. The old "run 30m away to reset" is gone.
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
