> Copied from the Claude Doc https://claude.ai/artifact/XP1amQDumrB5zmk9JfZonx on 2026-12-16. From now on this file in the repo is the source of truth: change it here (or in a pull request) and code follows it.

# v1 dungeon spec: Saltgrave Barrow

> The story, names and look are changing to the Salt Court, a drowned city (`specs/hollow-courts/spec.md`). The rules, route and numbers here still hold. This text changes when the dungeon does.

Dec 16, 2026 · Gabriel Sigman

## Overview

Saltgrave Barrow is the one v1 dungeon: a flooding sea-cliff tomb with 3 bosses, about 25 minutes per clear \[Guess\], built for 1 to 5 players (3 until 2026-12-25). It is the third feature spec under the Game vision spec, next to the Gearing and runes spec and the Classes and combat spec, and follows the SDD layout: requirements, design, tasks. \[Guess\] marks a call made without Gabriel's input.

**Pitch.** The first great rune-carver, Jarl Hrafnkel, was buried in a barrow on the sea cliffs with his name scratched off his own runestone so he could never rest. Sea raiders broke the seals hunting his runes, and now the tide pours in. Players fight down through the wreck-choked cove, a flooded hall of standing stones and a raider witch's lair, to the drowned king himself.

**Goals**

- Every boss tests the core combat ideas: the Rune Slate, Soaked and chaining, aimed heals, Grit.
- One dungeon that plays well solo and gets bigger and richer with more players, up to 5, through mechanic changes, not only health scaling.
- A loot table worth farming: personal gear, rare enchant recipes, rune stones, the Orange chase item and a sliver of Cyan.
- Feats that give skilled or daring runs a better shot at rare recipes.

**In scope for v1:** one dungeon with 6 starting spots (added 2026-12-25), 1 to 5 players, Normal and the Mark ladder (replaces Hard, see `specs/mark-ladder/spec.md`), 4 trash families, 3 bosses, 8 feats, the full loot table.

**Out of scope for v1:** a leaderboard, the solo Tower challenge, voiced story.

## Setting and route

The dungeon runs in a straight line from the cove to the king's tomb, with the tide rising the deeper you go. Norse sea-raider flavor dominates the entrance; Celtic stonework and Ogham carvings take over below.

**Lore in three lines.** Hrafnkel carved the first runes that held power, and his rivals scratched his name off his runestone at burial so he would wander forever, unwritten. The Ebbwalkers, sea raiders who drown themselves to serve the tide, broke the barrow's seals to steal his runes. Their witch Morrigh learned to eat carved runes, and her feeding woke the king.

0. **The way in.** One of six starting spots, picked by party size. See "Starting spots".
1. **Wreckers' Cove.** A shingle beach full of broken longships. 2 trash packs of Ebbwalkers teach Soaked and interrupts. Tide: Low.
2. **Brannoc the Wreck-Warden (boss 1).** The cove's mouth, a ring of wreckage at the waterline.
3. **The Drowning Stair.** A spiral cut into the cliff with tide gates. 3 packs, including the first barrow wights and a Runeward Sentinel. Tide: Rising.
4. **Hall of Standing Stones.** A flooded hall where Ogham stones glow, with two side rooms that hold the seals on Morrigh's gate (see "The sealed gate"). 2 packs plus an optional Stonecircle event (see Trash packs) that grants a buff for boss 2. Tide: Rising.
5. **Morrigh the Rune-Eater (boss 2).** Her lair, the barrow's carving room, walls covered in half-eaten runes.
6. **The Unwritten Causeway.** A narrow stone path over drowned graves. 2 packs of wights and crabs; the tide washes over the path in waves. Tide: High.
7. **Hrafnkel the Unwritten (boss 3).** The tomb, a round chamber around his defaced runestone, which floods each phase.

After the final boss, a hub portal and a loot chest appear \[Guess: the chest is cosmetic, all loot is personal per R1\].

## Starting spots

Added 2026-12-25. Gabriel: "expand out the 1st dungeon to his full size ... I want 2 possible starting spots for each of the following comps. Solo and Duo, Trio and Quad, and 5. Take inspiration from Brackenhide Hollow, Hullbreaker Isle and Maw of Souls." The vision always wanted this ("different paths, routes or starting spots"); the first version of this spec had left it out of v1.

**The idea \[Guess\]: the bigger the party, the farther out it starts.** Every way in ends in Wreckers' Cove, and from there all parties fight the same three bosses. The run picks one of the two spots for your party size at random, so two runs in a row can open differently.

| Party | Spot | What it is | Leads through | Helps / hinders (rule I12) |
| --- | --- | --- | --- | --- |
| 1 or 2 | **Shingle Landing** | The beach itself, straight into the cove. The start the dungeon always had. | Cove | Even: beach and shallows |
| 1 or 2 | **Smugglers' Cave** | A sea cave with a fallen roof, east of the cove. A crab nest around a blowhole pool. Comes out behind the first cove pack, so you may skip it. | Cave, then the far end of the cove | Tight and wet: area damage, stuns and lightning. Hard for ranged kiting |
| 3 or 4 | **Breaker Reef** | A black reef at low tide. Blowholes erupt under your feet. | Reef, cove | Very wet: lightning and chains shine, fire is doused |
| 3 or 4 | **Watcher's Headland** | The clifftop above the cove, held by raiders on lookout. A path leads down to the beach. | Headland, cove | Dry and open: fire and long range shine, nothing gets Soaked for free |
| 5 | **The Drowned Longship** | A giant wreck stuck on the reef, its crew still aboard. Fight down one side of the deck or the other, then ring the bell to drop the gangplank. | Ship, reef, cove | Dry deck, then very wet |
| 5 | **Raiders' War Camp** | A camp on the headland. Free 3 of 4 captives, in any order you like, and they open the gate. | Camp, headland, cove | Dry and open, fights from several sides |

**What we borrowed.** Maw of Souls: a ghost ship whose lower deck splits in two sides, and you clear either ([guide](https://www.icy-veins.com/wow/maw-of-souls-mythic-guide)). Brackenhide Hollow: free captives from guarded cages in the order you choose ([guide](https://www.icy-veins.com/wow/brackenhide-hollow-dungeon-guide)). Hullbreaker Isle: geysers and a wreck-strewn shore ([wiki](https://ffxiv.consolegameswiki.com/wiki/Hullbreaker_Isle)).

**Blowholes.** A ring of blue shows on the rock for 1.8s, then the sea bursts out: damage, a knock away from the hole, and Soaked. Enemies caught in it are Soaked too, so a good party fights next to one on purpose \[Guess\].

**The sealed gate \[Guess\].** The doorway from the Hall of Standing Stones to Morrigh is shut by glowing seals. The west side room (the **Bone Crypt**, dry) and the east one (the **Drowned Chapel**, flooded) each hold one seal behind a pack. Parties of 1 to 3 break one seal and choose which. Parties of 4 or 5 break both.

**Standing at a lock.** Captives' cages, the ship's bell and seals all work the same way: kill the guards, then one living player stands next to it for 2 seconds. No key press, so it works the same for the host and for friends.

## Rising tide and party-size scaling

The tide is the dungeon's signature mechanic: water Soaks enemies and players alike, so the Stormcaller's best tool is also the dungeon's main threat.

**Tide rules**

- The floor has dry ground and water. Water depth follows the tide stage of each area: Low, Rising or High.
- Anything standing in water for 2s gains **Soaked** (the Stormcaller's debuff, 15s, refreshed while standing in water). Enemies and players both get it.
- Soaked enemies take the Stormcaller's lightning bonus and chain it, exactly as in the classes spec.
- Soaked players take +20% damage from enemy lightning, and enemy lightning chains between Soaked players within 10m \[Guess\]. A player's own lightning never chains to allies.
- Waves (High tide areas and boss 3) wash across a lane every 12s \[Guess\], knocking players back unless something stops knockbacks (the Seer's Triad of Rowan stone does).
- Rising areas raise the water a step when a pack dies, so fast clears fight on drier ground.

Players choose between pulling enemies into the water (more Stormcaller damage) and staying dry (safer against enemy lightning). Solo, the Stormcaller can farm Soaked freely; in a group, the party must spread when Soaked.

**Party-size scaling.** Enemy health and damage scale with party size; each class's Lone Path buff covers the rest. Mechanics change on top of that, as listed per boss.

| Party size | Enemy health | Enemy damage | Trash pack size | Notes |
| --- | --- | --- | --- | --- |
| 1 | 100% | 100% | 2 to 3 | Bosses use their solo variant |
| 2 | 175% \[Guess\] | 110% \[Guess\] | 3 to 4 | Duo variant |
| 3 | 250% \[Guess\] | 120% \[Guess\] | 4 to 5 | Trio variant |
| 4 | 325% \[Guess\] | 130% \[Guess\] | 5 to 6 | Trio variant with more adds and runes |
| 5 | 400% \[Guess\] | 140% \[Guess\] | 6 to 7 | The biggest version |

**Trash health.** Trash pack enemies get +40% health on top of the table above and Hard mode (`trash_health_multiplier` in `dungeon.tres`) \[Guess\]. Bosses and boss adds don't. Added 2026-12-17, picked by Gabriel: the loadout test showed solo pulls dying in 8 to 15s at best gear, too fast for spenders and combos. With +40% they last about 13 to 22s.

Pack size and boss variant lock in when combat starts. If someone leaves mid-run, the next pull uses the new size \[Guess\].

**Hard mode (replaced 2026-12-20).** Hard is now Mark 1 of the Mark ladder (`specs/mark-ladder/spec.md`), which adds higher Marks, a par timer and weekly affixes. Wherever this spec says "Hard", read "Mark 1 or higher". The boss extras below move to Mark 3+ \[Guess\]. The table is kept for reference.

| Change on Hard | Value |
| --- | --- |
| Enemy health | +40% on top of party-size scaling \[Guess\] |
| Enemy damage | +25% \[Guess\] |
| Item level | rarity odds move one step up, and a better rarity has a higher item level (see Loot table) |
| Cyan | 0.1% of Hrafnkel's gear drops, class-specific |
| Clear streak | Hard clears count toward the gearing spec's lowest-slot streak |
| Brannoc extra | Wreckage piles take 2 harpoon volleys to break, but Undertow also pulls piles toward him \[Guess\] |
| Morrigh extra | Devour rebound gains +25% more, and Hungry Glyphs left on the floor explode when she Gorges \[Guess\] |
| Hrafnkel extra | One more hand grave, and ghosts spawn every 2s instead of 3s on the Hunt Rune carrier \[Guess\] |

Mark 1 is open from the start while testing; higher Marks unlock by beating the par timer (mark ladder spec L2).

## Trash packs

Four enemy families, 9 enemy types, 9 packs on the route. Each pack mixes roles so every class has something to interrupt, dodge or prioritize. Every trash kill has the 0.5% very strong enchant recipe chance from the gearing spec.

| Enemy | Family | Where | Role | Key ability | What players do |
| --- | --- | --- | --- | --- | --- |
| Ebbwalker Raider | Ebbwalkers (drowned sea raiders) | Cove, Stair | Melee | Boarding Axe: frontal cleave | Tank faces it away; others stay behind |
| Ebbwalker Harpooner | Ebbwalkers | Cove, Stair | Ranged | Harpoon: pulls a player into the water | Break line of sight or dodge the aimed shot |
| Ebbwalker Tidecaller | Ebbwalkers | Cove, Hall | Caster | Brine Bolt (interruptible): lightning that chains through Soaked players | Interrupt it, or stand dry |
| Barrow Wight | Barrow dead | Stair, Causeway | Melee | Grave Chill: stacking slow | Kill first when solo, kite with movement abilities |
| Wight Keener | Barrow dead | Hall, Causeway | Caster | Keen (interruptible): fear in 8m | Interrupt it |
| Runeward Sentinel | Rune constructs | Stair, Hall | Elite | Ward Glyph: shields allies until its glowing rune is hit by an aimed ability | Aimed abilities break the glyph (Pebble, Dust Scatter, Tidal Surge, Barrow Cleave) |
| Skerry Crab | Tide beasts | Causeway | Swarm | Shell Up: 80% damage reduction for 4s | AoE them down, chain lightning shines here |
| Kelp Strangler | Tide beasts | Causeway | Control | Strangle: roots a player in water | Allies free them by damaging the kelp |
| Saltwyrm Hatchling | Tide beasts | Causeway | Elite | Spray: cone that Soaks everyone hit | Spread out after a Spray |

**Stonecircle event (optional, Hall of Standing Stones).** Five Ogham stones stand in the hall. Touching them in the order shown by their glow, while wights try to interrupt, grants **Seer's Blessing** for boss 2: Morrigh's Feast is 1s shorter and her Devour weaker \[Guess\]. Solo: 3 stones. Duo: 4. Trio: 5, and two must be touched at the same time.

**Pack sizes.** Each pack has a fixed core (for example 1 Raider, 1 Tidecaller) plus extra members added for each player beyond the first, from that pack's list \[Guess\].

### Pull pressure: enemy threats and the Hard curse

Added 2026-12-17, picked by Gabriel. Big pulls must be earned. Pulling a whole area should take planned interrupts, defensives, dodges and kill order, as in WoW Mythic+, and better gear should make it feel easier. Each trash family brings one **threat** that stacks for each enemy in the fight. On Hard mode, a **pull-size curse** adds even more pressure.

**Shared threat types** (world-wide names, so later dungeons reuse them):

| Threat | What it does | Counter |
| --- | --- | --- |
| Bleed | Stacking damage over time. Each stack deals damage every second and the stacks refresh on each new hit. | Kill the source first, use defensives, heal through it |
| Rot | Stacking healing reduction on the player. | Kill the source first, avoid long fights |
| Sunder | Stacking armor shred: you take more damage from everything. | Kite the source, or burst it before stacks build |
| Frenzy | The enemy enrages at low health: more damage and faster attacks. | Don't AoE a pack evenly to low health; finish frenzied enemies fast |
| Silence | An interruptible cast. If it lands, it stops your cast and locks your spells for a few seconds. | Interrupt it |
| Stun / Fear | Existing control (Keen, Strangle, Harpoon) now counts as CC for CC immunity below. | Interrupt, dodge, or free yourself |

**Per family in Saltgrave Barrow** \[Guess on every number\]. Each enemy file in `data/enemies/` names its threat; the shared numbers live in `combat_tuning.tres`.

| Family | Threat | Where it comes from | Numbers |
| --- | --- | --- | --- |
| Ebbwalkers | Bleed: **Salt Wound** | Raider auto-attacks | 20 damage per second per stack, up to 8 stacks, 8s |
| Ebbwalkers | Silence: **Drowning Hush** | Tidecaller, 2.5s interruptible cast every 14s | Silenced for 3s |
| Barrow dead | Rot: **Barrow Rot** | Skeleton, Wight and Huscarl auto-attacks | -4% healing taken per stack, up to 6 stacks (-24%), 8s |
| Rune constructs | Sunder: **Rune Sunder** | Runeward Sentinel auto-attacks | +4% damage taken per stack, up to 5 stacks (+20%), 10s |
| Tide beasts | Frenzy | Skerry Crab, Saltwyrm Hatchling, Kelp Strangler | Below 30% health: +50% damage, attacks 30% faster |

**CC immunity.** After a stun, fear, root or silence from trash ends, the player is immune to trash CC for 6s (boss mechanics ignore it) \[Guess\] (`cc_immunity_seconds` in `combat_tuning.tres`). A big pull can't chain-lock you forever.

**Hard mode curse: Warband** (Hard only, world-wide name) \[Guess\]

- **Pack Fury:** every enemy deals +6% damage for each enemy in combat with you beyond the first 3, up to +36%.
- **Death Throes:** each trash enemy that dies deals 150 damage per second for 4s to every player within 10m. Stacks with itself, so killing a whole pull at once hurts.
- Numbers live in `dungeon.tres` (`pack_fury_*`, `death_throes_*`).

**Run-to-run variety** (added 2026-12-17, Gabriel's idea) \[Guess on every number, in `dungeon.tres` and `combat_tuning.tres`\]

- **Rolled packs:** each trash member has a 35% chance to swap for another enemy of its family: Raider ↔ Harpooner, Barrow Wight ↔ Barrow Skeleton, Skerry Crab ↔ Kelp Strangler. Casters and elites stay, so each pack keeps its job but a melee pack can turn ranged.
- **Spawn wiggle:** each trash enemy spawns up to 2m from its usual spot and turned up to 45 degrees.
- **Enemy crits:** trash hits crit 5% of the time for 1.5x damage, like players.
- **Patrols:** each area has one patrol of 2 enemies walking a loop at 2m/s, starting at a random point. It joins any fight it walks close to (D58), so big pulls also mean timing the patrol. Patrols don't block an area's gate. Cove: Raider and Harpooner across the beach. Stair: Skeleton and Wight up and down the right side. Hall: Skeleton and Keener across the hall. Causeway: two Skerry Crabs along the causeway.

**What "earned" means (test targets with the bot at best gear, solo)**

| Pull | Normal | Hard |
| --- | --- | --- |
| One pack | Survives with a basic rotation and defensives | Survives if it also interrupts |
| Two packs chained | Needs interrupts, defensives and kill order; dies sometimes | Needs every cooldown; dies often |
| A whole area (3 packs) | Only with every cooldown, dodges and kill order | Not expected to survive |

## Bosses

Three bosses, each built around one idea: Brannoc tests positioning, Morrigh tests what you cast and when, Hrafnkel tests everything plus the tide. Target kill times on Normal are 2.5, 3 and 5 minutes \[Guess\].

### Boss 1: Brannoc the Wreck-Warden

A giant stitched together from shipwrecks, barnacles and rope, guarding the cove's mouth. He teaches dodging aimed attacks and using cover.

| Ability | Timing | What it does | Counter |
| --- | --- | --- | --- |
| Hullsmash | Every 15s \[Guess\] | Heavy frontal hit on his target | Tank defensives (Bone runes, Death's Toll); solo, watch the anchor go up and sidestep the swing (no red shape, `specs/combat-look/spec.md` CL10) |
| Wreck Toss | Every 25s | Hurls a hull plank at a spot; the impact hurts, then leaves a Wreckage pile | Move out of the circle |
| Harpoon Volley | Every 30s, 3s cast | A spray of harpoons across the whole cove | Stand behind a Wreckage pile; each pile blocks one volley, then breaks |
| Undertow | Every 40s | Drags every player 10m toward him through the water and Soaks them | Movement abilities to get back out; avoid standing between him and the water |
| Sinking Cove | Below 30% health | The cove floods to High tide; Wreckage piles start floating away (one every 10s) | Burn him before the cover is gone |

| Party size | Variant |
| --- | --- |
| 1 | No tethers. 2 Wreckage piles at the start. |
| 2 | **Chained Harpoon**: two players are tethered; they must move 15m apart within 6s to snap the chain, or both are pulled to Brannoc and stunned 2s. |
| 3 | Chained Harpoon on two players; the third can also cut the chain by hitting it. Harpoon Volley fires two waves 2s apart, so each volley costs two piles. |

### Boss 2: Morrigh the Rune-Eater

The Ebbwalker witch who learned to eat carved runes, and every spell in this world is a carved rune. She swallows what you throw at her and spits it back at the whole group, so the fight is about choosing what she gets to eat. Healers deal damage for most of the fight, then pour out heals during her Feast, when attacking is a bad idea.

| Ability | Timing | What it does | Counter |
| --- | --- | --- | --- |
| Devour | Every 25s \[Guess\], 3s cast, not interruptible | When the cast ends she eats the last ability that hit her, then 1s later sends it back at the whole group as an empowered version | Make your last hit before the cast ends a small one (a builder or filler). Never land a spender or big cooldown as the cast finishes |
| Feast (groups only) | Every 45s \[Guess\], 5s channel | She eats every ability any player uses during the channel, then releases all of them at the whole group. Damage comes back empowered; heals come back as group-wide heals at a reduced amount | Damage dealers stop attacking or use defensives; healers pump heals, which return as extra group healing |
| Hungry Glyphs | Every 30s | 3 glowing runes appear on the floor | Step on one to gain a free rune of your class; the ones left start Gorge |
| Gorge | 50% health, then every 30s | She eats the glyphs still on the floor, healing 3% per glyph | Grab glyphs before she gets them |
| Blood Scrawl | Every 12s | A small group-wide bleed that stacks until Feast ends | Healing, self-heals; Feast heals clear it |

Seer's Blessing from the Stonecircle event shortens Feast to 4s and makes Devour's rebound 25% weaker.

| Party size | Variant |
| --- | --- |
| 1 | Devour only, rebound at +25% \[Guess\]. No Feast. Blood Scrawl does not stack. |
| 2 | Devour rebound at +50%. Feast is on: damage returns at +25%, heals return at 50% to both players \[Guess\]. |
| 3 | Devour rebound at +50%. Feast every 35s: damage returns at +50%, heals return at 40% to all three \[Guess\]. The healer's Feast output is the main group healing of the fight. |

### Boss 3: Hrafnkel the Unwritten, Barrow King

The drowned jarl, reborn as a demon queller in Norse form: the leader of the Wild Hunt, a king who hunts and binds restless spirits, and now hunts you. He wields a rune-carved greatsword and the storm that buried him. The floor of his tomb is a field of graves, most of them empty, a few with skeleton hands reaching out. Three phases, each one higher tide, ending in a race to carve his name back onto his runestone.

**The Hunt Rune (phases 1 and 2).** A juggling mechanic: carrying the rune makes the boss easier to kill but makes you the Hunt's prey.

- When the fight starts, a glowing Hunt Rune appears in the arena. Run over it to pick it up.
- While anyone carries it, Hrafnkel takes +20% damage from the whole party \[Guess\].
- The carrier is hunted: a spectral hound or raven spawns on them every 3s \[Guess\] and attacks only them. Ghosts fade after 10s, or all at once when the rune is set down.
- Run over an empty grave to set the rune down in it. The ghosts fade, and anyone can run over that grave to pick it back up.
- **Call the Hunt** (every 40s \[Guess\]): if no Hunt Rune is in play, a new one drops somewhere in the arena. If one is carried, 2 extra ghosts spawn on the carrier.
- **Hand graves, solo:** a few random graves have skeleton hands reaching out. Run over one while carrying the rune and the hands snatch it; it is gone until the next Call the Hunt.
- **Hand graves, groups:** the hands have a health bar and cast a slow **Rise** (10s \[Guess\]). A hand grave only takes the rune once its hands are killed. If Rise finishes, a Barrow Skeleton climbs out and attacks the group.
- When phase 3 starts, the Hunt Rune shatters and becomes the first Name Rune, already in the carrier's hands.

**Bindrune Seal (every 20s, all phases).** He stamps a glowing bind-rune talisman on one player. After 6s they are Bound (rooted and silenced for 4s) unless the seal is broken first. Groups: any ally's heal or aimed ability on the sealed player breaks it. Solo: step onto any grave to break it, which is risky near hand graves while carrying the Hunt Rune.

**Soul Urn (groups only, all phases).** When a player dies, their spirit is trapped in a barrow urn where they fell. Allies smash the urn (it has a health bar) within 15s to revive them at 30% health. If the timer runs out, Hrafnkel draws the urn in and swallows the spirit, healing 5% \[Guess\], and that player stays dead until a combat resurrect or a wipe.

**Judgment of the Dead (every 30s, phases 2 and 3).** He judges whoever dealt the most damage in the last 10s, marks them for 2s, then smites them for a heavy hit. Groups take turns topping the damage or the judged player uses a defensive. Solo it is always you: the smite is a telegraphed strike you can dodge or soak with a defensive.

**Phase 1, Low tide (100% to 70%).**

- **Unwritten Blade** (every 12s): frontal cleave on his target.
- **Stormbrand** (every 18s): a lightning strike on a random player that chains through every Soaked player within 10m.
- **Drowned Huscarls** (at 85%): armored adds that walk out of the water. They must die before phase 2 or they gain Waterlogged Fury.
- The Hunt Rune appears and Bindrune Seal starts.

**Phase 2, High tide (70% to 35%).**

- The chamber floods. Only 3 raised stones stay dry, and waves sweep a lane every 12s. Graves on the raised stones and the chamber's edge stay usable; flooded graves cannot take the Hunt Rune.
- Hrafnkel is Soaked for the whole phase: player lightning hits him harder and chains to adds.
- **Tidal Crown** (every 25s): he calls a wave that knocks back everyone not on a stone.
- Stormbrand now hits twice, so groups spread across different stones.
- Judgment of the Dead starts.

**Phase 3, The Unwritten Name (35% to 0%).**

- The tide drains. His runestone shows the empty grooves of his name, and glowing **Name Runes** appear around the room (the first one is the shattered Hunt Rune).
- A player picks up a Name Rune by running over it (they can still fight, but cannot use their Slate spender while carrying it) and carves it into the stone with a 2s channel. Name Rune carriers are hunted by ghosts just like the Hunt Rune carrier.
- Each carved rune lowers his damage by 10%. When the whole name is carved he is **Named**: he takes 50% more damage until he dies.
- **Unwriting** soft wipe (decided 2026-12-17): if the name is not finished 75s after phase 3 starts \[Guess\], he scratches it off for good. Carved runes are lost, no new Name Runes appear, he deals 50% more damage, and the Wild Hunt rises in growing waves every 5s (1 ghost, then 2, then 3...) until he dies or the party wipes.

| Party size | Variant |
| --- | --- |
| 1 | Hand graves snatch the Hunt Rune. No Soul Urn. Judgment always targets you, as a dodgeable strike. 3 Name Runes, carried one at a time; the carve channel cannot be interrupted by damage. Huscarls: 1. |
| 2 | Hand graves have health and a 10s Rise; kill the hands to use the grave. Soul Urn on. Stormbrand always targets a rune carrier, so the other player must be dry or far away. 4 Name Runes. Huscarls: 2. |
| 3 | Hand graves Rise in 8s and two start rising at once \[Guess\]. Soul Urn on. 5 Name Runes; the last two must be carved at the same time on opposite faces of the stone. Huscarls: 3, one of them a shield-bearer that blocks aimed abilities from the front. |

Parties of 4 and 5 play the party of 3 version with more Name Runes and huscarls \[Guess\].

**How the group moves are built** \[Guess\]: details the text above left open are in `docs/ASSUMPTIONS.md` A270 to A281. Class identity rules touched: I12 (the environment and the fights suit some builds more than others). Movement tools help the Chained Harpoon, healers matter most in Feast, and the shield-bearer favours tab-target abilities, but no class is required.

On death, Hrafnkel's name glows whole on the stone and the barrow drains. His defeat line \[Guess\]: "Written... at last."

## Feats

Eight optional challenges, in the spirit of Destiny 2's triumphs. Feats raise this dungeon's super rare enchant recipe chance for the run, and every clear adds a tiny permanent bonus that never caps, so a player with terrible luck keeps climbing. Neither bonus touches the Orange chase item's 2%. The first completion of each also unlocks a title or cosmetic \[Guess\].

**Luck math.** Two bonuses add to the 5% base, in plain percentage points, never multiplied, so nothing grows exponentially.

| Bonus | Size | Lasts | Cap |
| --- | --- | --- | --- |
| Feat bonus | +1.25 points per feat completed this run; all 8 feats = +10 points | This run only, on every boss killed after the feat (Hrafnkel's roll counts feats finished during his fight) | +10 points |
| Clear bonus | +0.05 points per clear, added linearly | Saved forever, per player and dungeon | None |

Both bonuses apply only to super rare recipes the player has not won yet. A won recipe drops back to the 5% base for that player: duplicates can still drop, never boosted. The dungeon's other super rares keep the full bonus.

| Example on Hrafnkel | Chance |
| --- | --- |
| First clear, no feats | 5% |
| First clear, all 8 feats | 15% |
| 100th clear, no feats | 10% |
| 100th clear, all 8 feats | 20% |
| 200th clear, all 8 feats | 25% |

| Feat | Where | Goal | Hardest at |
| --- | --- | --- | --- |
| Shipshape | Brannoc | Kill him before Sinking Cove floats away any Wreckage pile | Solo (least damage) |
| Seer's Path | Hall of Standing Stones | Finish the Stonecircle event without touching a wrong stone | Trio (paired touches) |
| Starved | Morrigh | Every Devour eats only a builder or filler, and no damage ability is cast into a Feast | Trio (more Feasts) |
| Unbroken Hunt | Hrafnkel | Once first picked up, the Hunt Rune is never set down or snatched before phase 3 | Solo (constant ghosts) |
| Restless No More | Hrafnkel (groups) | No Barrow Skeleton ever climbs out of a hand grave | Trio (two hand graves at once) |
| Grounded | Hrafnkel | No Stormbrand chains to a second player, or no Stormbrand hits a Soaked player when solo | Duo and trio |
| Written in Time | Hrafnkel | Carve his whole name within 30s of phase 3 starting | Trio (5 runes) |
| Low Tide | Whole dungeon | Full clear in under 20 minutes \[Guess\] with no deaths | Any |

Feat progress shows in a small tracker on screen once a feat is in reach, and a failed feat greys out so players know it is gone for this run.

## Loot table

Each boss drops 3 of the 8 slots, so one full clear can fill any slot, and the gearing spec's personal loot (gear 70%, materials 20%, both 10%) applies to every kill. Each item comes in a version per class \[Guess: plate for the Knight, leather for the Seer, mail for the Stormcaller\], and drops are filtered to your class.

**Gear by boss**

| Boss | Slots | Items | Rarity odds on Normal |
| --- | --- | --- | --- |
| Brannoc | Hands, Feet, Waist | Barnacle-Grip Gauntlets, Wreckwalker Boots, Hawser Belt | Green 50%, Blue 50% \[Guess\] |
| Morrigh | Shoulders, Legs, Weapon | Rune-Gnawed Mantle, Ebbwalker Leggings, Witchbone Weapon (greatsword, sling or staff by class) | Blue 70%, Purple 30% \[Guess\] |
| Hrafnkel | Head, Chest, Weapon | Drowned Jarl's Helm, Barrow King's Hauberk, Unwritten Weapon | Blue 50%, Purple 48%, Orange 2% (the chase item) |
| Trash | Any slot | Unnamed Ebbwalker and barrow gear | White 70%, Green 30%; 5% chance per pack \[Guess\] |

Mark 1 and higher move every rarity odds row one step up (Green becomes Blue, Blue becomes Purple), and each Mark above 1 adds +2 item levels (mark ladder spec L15) \[Guess\].

**Chase item (Orange): Crown of the Unwritten.** Head slot, from Hrafnkel only, 2% of his gear drops. Unique effect: when your Slate spender reads a Triad, an echo of it fires again 1s later at 50% power. 20s internal cooldown \[Guess\]. It suits all three classes because all three use the Slate.

**Cyan, class-specific (Hard only).** From Hrafnkel on Hard, 0.1% of gear drops, a weapon for your class:

| Class | Item | Effect |
| --- | --- | --- |
| Barrow Knight | Gravewake, Blade of the First Barrow | A Triad of Grave Verdict raises a Drowned Huscarl to fight beside you for 8s |
| Ogham Seer | The First Ogham (sling) | Pebbles fired through your own Ogham Stone carve that stone's rune onto your Slate |
| Stormcaller | Stormbrand, the King's Focus | Lightning chains between Soaked enemies have no jump limit, and every 20s your next Lightning Bolt calls a Stormbrand |

**Rare best-in-slot enchant recipes (group roll).** 5% per boss kill, one roll for the party, as in the gearing spec. Each boss has one recipe per class, so all three classes have a reason to run every boss.

| Boss | Barrow Knight | Ogham Seer | Stormcaller |
| --- | --- | --- | --- |
| Brannoc | Enchant Hands: Wreckbreaker | Enchant Feet: Tidewalker | Enchant Waist: Undertow Coil |
| Morrigh | Enchant Shoulders: Runeproof | Enchant Legs: Unwritten Script | Enchant Weapon: Rune-Eater's Hunger |
| Hrafnkel | Enchant Weapon: Barrow King's Oath | Enchant Chest: Name-Carver | Enchant Head: Stormbrand Crown |

The v1 enchant set, **Tidebound**, is a vendor and trash recipe set on any 4 slots \[Guess\]: 2 pieces, +5% damage and healing against Soaked targets; 4 pieces, standing in water heals 1% max health per second instead of nothing.

**Materials from these bosses.** Rune stones drop only from bosses (50%, 1 to 2 stones). Each boss favors two rune types: Brannoc Earth and Stamina, Morrigh Haste and Mastery, Hrafnkel Storm and Frost; the other runes still drop at a lower weight \[Guess\]. Polish items: 15% of materials drops. Salvage materials follow the gearing spec.

## Requirements

Each requirement is a testable GIVEN / WHEN / THEN statement. IDs start with D to stay apart from the gearing spec (R) and the classes spec (C).

**Run flow**

- **D1 Entering.** GIVEN a party of 1 to 5 players in the hub, WHEN the leader picks Saltgrave Barrow and a difficulty, THEN everyone loads into the same starting spot (D40) together.
- **D2 Party size lock.** GIVEN a pull starts, WHEN enemies enter combat, THEN their health, damage, pack members and boss variant use the current party size, and keep it until combat ends.
- **D3 Wipes.** GIVEN everyone is dead with no resurrect (gearing R14, classes C12), WHEN the wipe resolves, THEN players respawn at the last checkpoint (dungeon start, after each boss) and the boss resets to full health.
- **D4 Clear.** GIVEN Hrafnkel dies, WHEN the fight ends, THEN the run is marked cleared, the clear time shows, and a hub portal appears.

**Starting spots, locks and the full-size route** (2026-12-25)

- **D40 Two starts per bracket.** GIVEN a party of 1 or 2, 3 or 4, or 5 players, WHEN the dungeon loads, THEN one of that bracket's two starting spots is picked from the run's seed, both can come up, and every machine in the party picks the same one.
- **D41 All ways lead to the cove.** GIVEN any starting spot, WHEN its locks are open, THEN a player can walk from it to Wreckers' Cove and on to Morrigh's gate.
- **D42 Checkpoints on the way in.** GIVEN a start with areas before the cove, WHEN the leader enters the next area (reef, headland or cove), THEN it becomes the checkpoint.
- **D43 Locks.** GIVEN a lock with guards, WHEN all its guard packs are dead (for the bell: either side's pack) and a living party member stands within reach for 2s, THEN it counts as done. WHILE a guard lives, THEN nothing happens. WHEN enough locks of a gate are done, THEN the gate opens for everyone and stays open, also after a wipe.
- **D44 Enough.** GIVEN the war camp, THEN 3 of 4 captives open the gate. GIVEN the longship, THEN 1 bell opens the gangplank. GIVEN Morrigh's gate, THEN parties of 1 to 3 need 1 seal and parties of 4 or 5 need 2.
- **D45 Blowholes.** GIVEN a blowhole with a living player within 24m, WHEN its timer ends, THEN a hazard ring shows for 1.8s and then every player inside takes damage, is knocked away and gets Soaked, and every enemy inside gets Soaked.
- **D46 Four and five players.** GIVEN a party of 4 or 5, THEN enemies use the 4 or 5 player health and damage, packs add one more member per player, and each boss uses its variant for that size.
- **D47 Fair clocks.** GIVEN a start that adds areas, THEN its extra seconds are added to the Mark par time and to the Low Tide limit.
- **D48 Testing the starts.** GIVEN the F5 testing key in Saltgrave (leader only), THEN the dungeon loads again at the next of the six spots, whatever the party size, and the run counts as assisted.

- **D49 Out of the room.** GIVEN a pack in a room with walls (side rooms, cave, the ship's lanes), WHEN it fights a player on the other side of a wall, THEN its enemies walk through a doorway and reach the player instead of pushing at the wall. WHEN it wants to walk but gets nowhere for half a second, THEN it is lifted a hair off the floor, which frees it from a wall's edge.

**Tide**

- **D5 Soaked from water.** GIVEN any player or enemy stands in water for 2s, WHEN the check runs, THEN it gains Soaked for 15s, refreshed while it stays in water. Enemies standing in the rising tide count as Soaked for lightning arcs.
- **D25 Water douses fire** (Gabriel, 2026-12-17). GIVEN a player or enemy with Burning or other fire stacks, WHEN it becomes Soaked, THEN all of them are removed. So lightning classes shine in watery dungeons and fire builds (such as the Phoenix rune) struggle there. In play since the Phoenix bargain works (gearing spec R21.1).
- **D38 Doorway walls** (Gabriel, 2026-12-20). GIVEN a boss engages, THEN see-through rune walls seal only the room's doorways (entrance and exit; Hrafnkel's tomb has only an entrance), not a ring around the boss. WHEN the boss dies or the party wipes, THEN the walls come down. A player outside the room when the fight starts is moved just inside.
- **D39 Developer skip past a boss.** GIVEN the F11 testing skip is used in a boss room, WHEN the player is moved to the next section, THEN that boss leaves the run with no kill and no loot: its walls, adds and pulls stop, and nothing drags the player back.
- **D26 Trash health.** GIVEN a trash pack enemy with base health H, WHEN it spawns, THEN its health is H × party-size scale × Hard bonus × `trash_health_multiplier` (1.4). GIVEN a boss or a boss add, THEN the trash multiplier does not apply.
- **D27 Stacking threats.** GIVEN a player hit by an enemy whose data has an on-hit threat (Bleed, Rot or Sunder), WHEN the hit lands, THEN one stack is added up to that threat's cap and all stacks refresh to the full duration. Stacks from different enemies add together.
- **D28 Threat effects.** GIVEN N Bleed stacks, THEN the player takes N × bleed damage each second. GIVEN N Rot stacks, THEN healing the player receives is reduced by N × the Rot value. GIVEN N Sunder stacks, THEN damage the player takes is raised by N × the Sunder value.
- **D29 Frenzy.** GIVEN an enemy with Frenzy, WHEN its health drops below 30%, THEN it deals 50% more damage and attacks 30% faster until it dies.
- **D30 Silence.** GIVEN a Tidecaller finishing Drowning Hush, THEN the player's current cast stops and they can't use on-GCD abilities for 3s. WHEN the cast is interrupted, THEN nothing happens.
- **D31 CC immunity.** GIVEN a stun, fear, root or silence from trash on the player ends, WHEN more trash CC hits within 6s, THEN it has no effect.
- **D32 Pack Fury (Hard).** GIVEN Hard mode and N enemies in combat with the player, THEN each enemy's damage is multiplied by 1 + 0.06 × max(0, N − 3), capped at +36%. On Normal it does nothing.
- **D33 Death Throes (Hard).** GIVEN Hard mode, WHEN a trash enemy dies, THEN every player within 10m takes 150 damage per second for 4s, stacking per death. Bosses and boss adds don't trigger it.
- **D34 Rolled packs.** GIVEN a trash pack spawning, WHEN each member rolls under `member_swap_chance` and has a swap list, THEN it becomes one of the enemies on that list; otherwise it stays as written.
- **D35 Spawn wiggle.** GIVEN a trash enemy spawning, THEN its position is within `spawn_jitter_metres` of its usual spot on each axis and it faces within `spawn_jitter_degrees` of the usual way.
- **D36 Enemy crits.** GIVEN a trash enemy dealing damage, THEN it has `enemy_crit_chance` (5%) to deal `enemy_crit_multiplier` (1.5x).
- **D37 Patrols.** GIVEN an idle patrol pack, THEN it walks its loop from a random starting point. WHEN it walks close to a fight (D58), THEN it joins. GIVEN it resets, THEN it goes back to where it was on its path.
- **D6 Enemy lightning on Soaked players.** GIVEN two Soaked players within 10m, WHEN enemy lightning hits one, THEN it chains to the other. A player's own lightning never chains to allies.
- **D7 Tide stages.** GIVEN a Rising area, WHEN a pack in it dies, THEN the water rises one step.

**Bosses**

- **D8 Brannoc's cover.** GIVEN a player stands behind a Wreckage pile, WHEN Harpoon Volley fires, THEN that player takes no damage and the pile breaks.
- **D9 Chained Harpoon.** GIVEN a party of 2 or more, WHEN two players are tethered and are 15m apart within 6s, THEN the chain snaps with no penalty; otherwise both are pulled in and stunned 2s.
- **D10 Devour.** GIVEN Morrigh finishes Devour, WHEN the cast ends, THEN she eats the last ability that hit her and 1s later casts it at every player with the variant's empowerment.
- **D11 Feast.** GIVEN a party of 2 or more, WHEN players use abilities during Feast's 5s channel, THEN every one is eaten; when the channel ends, damage abilities hit every player empowered and heals heal every player at the variant's reduced amount.
- **D50 Boss moves reach everyone.** GIVEN a party of 2 or more, WHEN a boss move covers an area, THEN every living member inside is hit, and moves aimed at one player can pick any living member.
- **D51 Two waves.** GIVEN a party of 3 or more, WHEN Harpoon Volley fires, THEN a second volley follows 2s later, and a pile that stopped the first is broken and gives no cover from the second.
- **D52 Blood Scrawl in groups.** GIVEN a party of 2 or more, WHEN Blood Scrawl lands again on a player, THEN it stacks up to its cap. WHEN Feast ends, THEN every stack is gone.
- **D12 Name Runes.** GIVEN phase 3, WHEN a player carves a Name Rune into the stone (2s channel), THEN Hrafnkel's damage drops 10%; when all are carved he is Named and takes 50% more damage.
- **D13 Unwriting.** GIVEN the name is unfinished 75s into phase 3, WHEN the timer ends, THEN carved runes reset, no more Name Runes can be carved, he deals 50% more damage, and every 5s a wave of N ghosts spawns where N goes up by 1 each wave.
- **D14 Solo safety.** GIVEN a solo player carving a Name Rune, WHEN they take damage, THEN the channel is not interrupted.

**Hrafnkel's demon-queller kit**

- **D20 Hunt Rune.** GIVEN a Hunt Rune on the floor or in an empty grave, WHEN a player runs over it, THEN they carry it, Hrafnkel takes +20% damage from the party, and a ghost spawns on the carrier every 3s until it is set down in an empty grave.
- **D21 Hand graves.** GIVEN a carrier runs over a hand grave, WHEN solo, THEN the hands snatch the rune until the next Call the Hunt; WHEN in a group, THEN the grave takes the rune only if its hands are dead, and a finished Rise spawns a Barrow Skeleton.
- **D22 Bindrune Seal.** GIVEN a sealed player, WHEN 6s pass without the seal broken (ally heal or aimed ability in groups, stepping onto a grave solo), THEN they are rooted and silenced for 4s.
- **D23 Soul Urn.** GIVEN a party of 2 or more, WHEN a player dies in this fight, THEN an urn holds their spirit; smashing it within 15s revives them at 30% health, otherwise Hrafnkel swallows it and heals.
- **D24 Judgment.** GIVEN phase 2 or 3, WHEN Judgment of the Dead fires, THEN the player with the most damage dealt in the last 10s is marked for 2s and then smitten.
- **D54 A dropped rune is never lost.** GIVEN a carrier dies or leaves the game, THEN the rune lies where they fell and anyone can pick it up. GIVEN a Name Rune goes missing any other way, THEN a new one appears by the runestone. GIVEN the boss clears the Hunt Rune away as phase 3 starts, THEN nobody can pick it up any more, not even in that same moment.
- **D55 The last two names.** GIVEN a party of 3 or more with two Name Runes left, WHEN two players carve on opposite faces of the stone at the same time, THEN both runes are carved together. WHILE only one player carves, THEN the carving waits for the second.
- **D56 Shield-bearer.** GIVEN a party of 3 or more, WHEN the huscarls rise, THEN one is a shield-bearer. WHEN an aimed ability hits it from the front, THEN it does no damage. Tab-target abilities, and aimed ones from the side or behind, hit as usual.
- **D57 Enemies find their way.** GIVEN a level with a walk map (a drawing of where enemies can walk, made from its floors and walls), WHEN an enemy or boss chases a player who is round a corner, up a stair or on another floor, THEN it takes a way that leads there and reaches the player. GIVEN a level without one, THEN it walks as before (D49). Today's Saltgrave has none; the bigger one needs it, whichever layout Gabriel picks. Class identity rules touched: none.
- **D58 Only a fight close by calls a pack.** GIVEN an idle pack or patrol, WHEN an enemy from another pack is fighting within `join_radius` of any of its members, on the same floor (`join_height`) and with nothing solid in between, THEN the whole pack joins, whichever way it looks. GIVEN a fight further off, THEN it stays out, even in plain sight. WHEN the leader jumps the party to a boss with the admin window, THEN packs that were chasing them go home. Gabriel, 2026-12-27. **[Guess: 10 m, 4 m]**
- **D59 Enemies need to see you to notice you.** GIVEN an idle enemy, WHEN a player comes within its `aggro_radius`, THEN it notices them only if no wall, floor, stone or tree hides them, they are at most `notice_height` above or below it, and in a level with a walk map the walk to them is at most `notice_walk` times that radius. A low crate hides nobody. Being hit always starts the fight. Gabriel, 2026-12-27. **[Guess: 4 m, 3 times]**
- **D60 Nothing goes through walls.** GIVEN a fighting trash enemy that can't see its target, THEN it doesn't hit, shoot or start a cast, and walks to where it can. GIVEN a spell or area that ends while something solid is between the enemy and a player, THEN that player isn't hit. Bosses keep their own rules.
- **D61 Packs give up.** GIVEN a fighting pack, WHEN nobody in it has seen its target or been hit for `lose_sight_seconds`, or a member is more than `leash_metres` from where it stood, THEN the whole pack stops, walks home, is healed, and can't be hurt or pulled on the way. At home it notices players again. **[Guess: 10 s, 50 m]**
- Class identity rules touched by D58 to D61: none.

**Feats and loot**

- **D15 Feat tracking.** GIVEN a feat's condition is met, WHEN the check passes, THEN the feat shows as completed and the player gains +1.25 points on the super rare recipe roll of every later boss in this run (up to +10 points), and each clear adds a permanent +0.05 points with no cap; both apply only to super rare recipes they have not won yet.
- **D16 Feat failure.** GIVEN a feat's condition is broken, WHEN it happens, THEN the feat greys out for the rest of the run.
- **D17 Boss loot tables.** GIVEN a boss dies, WHEN personal loot rolls gear, THEN the item comes from that boss's 3 slots at that difficulty's rarity odds.
- **D18 Orange and Cyan.** GIVEN Hrafnkel dies, WHEN a gear drop is picked, THEN it is Orange (Crown of the Unwritten) 2% of the time, and on Hard it is Cyan for the player's class 0.1% of the time.
- **D19 Rune stone weighting.** GIVEN a boss materials drop includes rune stones, WHEN the type is picked, THEN that boss's two favored types are more likely.

## Design and data model (Godot)

The dungeon is one Godot scene split into area sub-scenes, and every encounter is driven by data files (Godot Resources, .tres), matching the classes spec. The server owns encounter state and loot once multiplayer is added; v1 solo runs the same code locally.

**Scene parts**

| Part | Job |
| --- | --- |
| DungeonRun | Run state: difficulty, party size, checkpoints, clear timer, feats in progress |
| TideController | Tide stage per area, water volumes, Soaked-from-water checks, waves |
| Pack | A spawn point that builds a trash pack from its core plus per-player extras |
| EncounterDirector | One per boss: health thresholds, phase changes, ability timers, picks the variant for the party size |
| BossAbility | One node per boss ability, reading its .tres (timer, telegraph, effect, variant overrides) |
| Interactable | Wreckage piles, Ogham stones, the Hunt Rune, graves and hand graves, Soul Urns, Name Runes, the runestone: things players touch, stand behind or carve |
| FeatTracker | Listens to run events and marks feats completed or failed |
| LootRoller | Calls the gearing spec's personal loot with this boss's table and the run's feat bonus |

**Data files**

- `dungeons/saltgrave/dungeon.tres`: areas in route order, checkpoints, party-size scaling table, difficulty modifiers.
- `dungeons/saltgrave/enemies/*.tres`: one per enemy type (health, damage, abilities, family).
- `dungeons/saltgrave/packs/*.tres`: core members and per-player extras for each of the 9 packs.
- `dungeons/saltgrave/bosses/<boss>.tres`: phases, abilities, timers, and a `variants` map keyed by party size (1 to 5) that overrides numbers or toggles abilities.
- `dungeons/saltgrave/feats.tres`: feat id, name, event it listens for, pass and fail rules, bonus.
- `dungeons/saltgrave/loot.tres`: per boss slots, items, rarity odds by difficulty, rare recipe list, favored rune types; plus Orange and Cyan entries.

**How variants stay simple.** Each boss ability has base numbers and an optional override per party size, for example Feast `{heal_return: 0.5}` with `{3: {heal_return: 0.4}}`. New mechanics that only exist in groups (Chained Harpoon, Feast) are abilities with `min_party_size: 2` or `3`. One fight file covers every size.

**Events.** Encounters emit events (`wreckage_lost`, `ability_devoured`, `stormbrand_chain`, `name_rune_carved`, `player_died`) that FeatTracker and the UI listen to, so feats need no special code inside the fights.

## Tasks

Build order assumes the classes spec's tasks T1 to T7 exist (movement, combat components, Stormcaller, basic enemy AI). The first goal is one trash pack and Brannoc playable solo with the Stormcaller.

1. **DT1** Greybox Wreckers' Cove and Brannoc's arena: floor, water volumes, one checkpoint. (D1, D3)
2. **DT2** TideController: water volumes apply Soaked to players and enemies; enemy lightning chains through Soaked players. (D5, D6)
3. **DT3** Pack spawner with party-size extras and the scaling table; the 3 Ebbwalker enemies. (D2)
4. **DT4** EncounterDirector, BossAbility .tres format and variant overrides; Brannoc solo with Wreckage cover. (D8)
5. **DT5** Brannoc group variants with Chained Harpoon. (D9, D50, D51) Done.
6. **DT6** Drowning Stair and Hall greybox; tide stages; barrow wight, Keener and Runeward Sentinel; Stonecircle event. (D7)
7. **DT7** Morrigh: Devour tracking the last ability that hit her and replaying it empowered at the group; Feast recording every ability in the channel and replaying damage and heals; glyphs and Gorge. (D10, D11, D52) Done.
8. **DT8** Causeway greybox with waves; tide beast enemies.
9. **DT9** Hrafnkel phases 1 to 3: Hunt Rune and graves, Bindrune Seal, Soul Urn, Judgment, Name Runes, Unwriting enrage, all variants. (D12, D13, D14, D20 to D24, D54 to D56) Done.
10. **DT10** FeatTracker and the on-screen tracker for all 6 feats. (D15, D16)
11. **DT11** Loot tables per boss, Orange and Cyan rolls, rune stone weighting, wired into the gearing spec's loot roller. (D17, D18, D19)
12. **DT12** Run flow: enter from hub, wipes and checkpoints, clear timer, exit portal. (D1, D3, D4)
13. **DT14** Shared threat system: Bleed, Rot, Sunder stacks on the player, Frenzy on enemies, CC immunity; data fields on `EnemyData`. Unit tests. (D27, D28, D29, D31)
14. **DT15** Saltgrave threats in enemy data, plus the Tidecaller's Drowning Hush. (D27 to D30)
15. **DT16** Hard curse Warband: Pack Fury and Death Throes. (D32, D33)
16. **DT18** Run-to-run variety: rolled packs, spawn wiggle, enemy crits, patrols. (D34 to D37)
17. **DT17** Smarter test bot: interrupts, kill order, dodging telegraphs, movement and ultimates; chain-pull test against the "earned" targets.
17. **DT13** Playtests: solo with each class, then a duo and a trio; tune .tres numbers and the \[Guess\] values.
18. **DT14** Start picker, start data and the testing key. (D40, D47, D48)
19. **DT15** Locks and gates; the sealed gate with its two side rooms. (D43, D44)
20. **DT16** The six ways in: layout, packs, checkpoints, blowholes, and their scenery (environment-art E18). (D41, D42, D45)
21. **DT17** Parties of 4 and 5: scaling tables, boss variants, co-op cap. (D46, online co-op N3, N4)

## Open questions

- [ ] Does the setting and the three boss concepts feel right, or should any boss be swapped?
- [ ] Should the feat bonus count only feats done on repeat clears, or also the very first clear?
- [ ] Are the Hard mode extras per boss the right kind of difficulty, or should Hard only raise numbers?
- [ ] Should players' own Soaked status help them in any way (for example the Seer's heals stronger on Soaked allies), or stay purely a risk?
- [ ] Item versions per class (plate, leather, mail), or one shared item that rolls the right main stat?
- [ ] Is a 75s timer for carving Hrafnkel's name right for solo, or should solo get longer?
- [ ] Name check: Saltgrave Barrow, Hrafnkel, Morrigh, Brannoc, Ebbwalkers. Keep or rename?
