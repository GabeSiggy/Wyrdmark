> Copied from the Claude Doc https://claude.ai/artifact/Cpob8LgHZr6ZdvKEgkXwXJ on 2026-12-16. From now on this file in the repo is the source of truth: change it here (or in a pull request) and code follows it.

# v1 classes and combat spec

Dec 16, 2026 · Gabriel Sigman

## Overview

v1 ships three classes, one per role: the **Barrow Knight** tank, the **Ogham Seer** healer and the **Stormcaller** DPS. Each can clear the v1 dungeon solo, and any mix of 1 to 3 players can clear it together.

This is a feature spec in the SDD layout: overview, requirements, design, tasks, open questions. Numbers live in tuning tables and are first guesses, marked \[Guess\], to be tuned in playtests.

**Goals**

- Each class has a clear optimal rotation that rewards practice, in the Fellowship and WoW Retail tradition.
- Each class has enough self-sustain to solo, without making group play feel redundant.
- Combat expresses the world's core magic: carving runes.
- Class kits leave hooks for the rune fusions in the gearing spec (for example Phoenix rewards a caster who casts often).

**Decided so far**

| Role | Class | Fantasy | Signature |
| --- | --- | --- | --- |
| Tank | Barrow Knight | Grave-cursed knight bound to an ancient barrow, two-handed weapon | Turns damage taken into Grit, spends it on lifesteal strikes |
| Healer | Ogham Seer | Celtic tree-script druid of standing stones | Aimed stone-shot heals (Pebbles, Dust) plus planted heal stones |
| DPS | Stormcaller | Sea-storm caster of lightning and water | Drench soaks enemies; lightning hits harder and chains through soaked targets |

**Out of scope for v1:** specs beyond one per class, talent trees, PvP, spell ranks and Mage Tower-style unlocks (planned later), more than three classes.

**Assumptions until confirmed:** a 1.5s global cooldown. One class per character (new class means a new character) and hybrid targeting (tab or reticle, plus aimed abilities) are decided.

## Core combat rules

All three classes share one combat frame: tab-target with free movement, a global cooldown, and a 3-slot Rune Slate that turns builders into a spender.

**Targeting and timing**

- Hybrid targeting with WASD movement, in the style of ESO and WoW's Evoker. Players can tab-target, or simply aim the reticle: a targeted ability hits whatever enemy or ally is under the reticle, and falls back to the tab target when nothing is. A setting picks which one wins by default.
- Every ability has a targeting type: **Targeted** (tab or reticle target), **Aimed** (fires where you face or point, such as cones, lines and projectiles: Dust Scatter, Tidal Surge, Gravel Storm, Barrow Cleave), **Ground** (placed at the reticle: Rot Field, Ogham Stone, Downpour) or **Self**. Aimed abilities ignore the tab target, so positioning matters for every class.
- Global cooldown (GCD) 1.5s \[Guess\], lowered by Haste to a floor of 0.75s. Defensives, interrupts and taunts are off the GCD.
- Casts can be interrupted by moving, unless the ability says it can be cast while moving.

**Rune Slate (shared by the v1 classes)**

The three v1 classes share the Slate. Future classes do not have to use it and may have their own unrelated mechanic (class identity spec, I10).

1. Builders carve one rune into the next empty slot of the Slate (3 slots). Each class has 2 or 3 rune types.
2. The class spender reads every carved rune, applies one effect per rune, then clears the Slate.
3. Patterns add a bonus: **Triad** (3 of the same rune) gives a strong focused bonus; **Weave** (all different, or a mix the class defines) gives a utility bonus.
4. Carving onto a full Slate pushes out the oldest rune. Runes fade 10s after leaving combat.

The optimal rotation is about which runes to carve, in what order, and when to spend, given what the fight needs right now.

**Resources:** each class has one class resource (Grit, Sap and stone ammo, or Mana) next to the Slate. Details are in each class section.

**Shared kit rules:** every v1 class has one interrupt, one movement ability, at least one major defensive, and a self-heal or absorb it can use without a healer. The tank has a taunt; the healer has one combat resurrect per encounter. This is a floor for solo play, not a template: how strong each tool is can differ a lot between classes, and a future class or spec may trade one away for something that defines it (class identity spec, I9).

**Identity:** every class and spec has an identity card and does not have to match the others in tools, buffs or synergy. The v1 cards are in `specs/class-identity/spec.md`.

**Threat:** the tank deals 5x threat \[Guess\]. In solo play threat does nothing.

**Party size scaling (solo sustain)**

A passive **Lone Path** buff scales each class by party size, so solo play is viable without making groups feel weaker.

| Party size | Barrow Knight | Ogham Seer | Stormcaller |
| --- | --- | --- | --- |
| 1 (solo) | +90% damage dealt, 45% damage reduction \[Guess\] | +110% damage dealt, damage heals self \[Guess\] | +20% damage reduction, +50% self-heal and absorb \[Guess\] |
| 2 | +40% damage dealt, 20% damage reduction \[Guess\] | +50% damage dealt \[Guess\] | +10% damage reduction |
| 3 | None | None | None |

**Role damage (decided by Gabriel, 2026-12-17).** At base, DPS classes deal the most damage, the tank a little more than the healer, and the healer the least, unless their gear is built for damage instead of mana, cast speed or healing power. Tanks get competitive in large AoE pulls; on single targets they fall behind but add a damage buff for teammates or a damage-taken debuff on the enemy (the Knight's Marrow Rend makes its target take 5% more damage from everyone \[Guess\]). Like WoW group content, in a group a tank deals about 30% and a healer about 20% of a DPS class's damage (Gabriel, 2026-12-17). Solo, kill times stay proportionate to the role (Gabriel, 2026-12-17): a tank clears about 1.5x slower than a DPS class but dies less, and a healer clears about 2x slower but rarely dies. Lone Path is tuned for that.

**Death and failure:** as in the gearing spec, an encounter fails only when everyone is dead with no resurrect left. In solo content, a death reversed by a life-saving proc (Phoenix Rebirth, the Knight's Unquiet Rest) never fails the encounter.

**Stats:** classes use the stats defined in the gearing spec. Main stats belong to families of classes, not to every class, so a main-stat buff or rune can be useless to some classes (class identity spec, I8). Each class lists the secondary stats it values most so loot filtering and rune choices make sense.

## Barrow Knight (tank)

The Barrow Knight is a two-handed tank who gets stronger the more it is hit: damage taken becomes Grit, and Grit becomes lifesteal. Fantasy: a knight bound to an ancient burial mound, kept alive by grave magic.

- **Class resource:** Grit, 0 to 100. Gains 1 Grit per 1% of max health lost and +10 from Barrow Cleave \[Guess\]. Decays 2 per second out of combat.
- **Slate runes:** Grave (threat and damage), Bone (absorb), Blood (healing).
- **Values:** Mastery-style stat that boosts Grit healing, then Haste, then Versatility \[Guess, match to gearing spec stat names\].

| Ability | Type | Cost / cooldown | Effect |
| --- | --- | --- | --- |
| Barrow Cleave | Builder | GCD | Strike up to 3 enemies in front. Carves **Grave**. +10 Grit. |
| Marrow Rend | Builder | 6s CD | Bleed for 12s; while it bleeds, the target takes 5% more damage from everyone \[Guess\]. Carves **Bone**. |
| Leeching Strike | Builder | 8s CD | Strike and heal for 50% of damage dealt. Carves **Blood**. |
| Barrow Verdict | Slate spender | GCD | Per Grave: heavy hit with high threat. Per Bone: absorb shield 5% max HP. Per Blood: heal 6% max HP. |
| Death's Toll | Grit spender | 40 Grit | Heal for 25% of damage taken in the last 5s (minimum 8% max HP). The core survival button. |
| Rot Field | AoE | 15s CD | Cursed ground for 10s. Enemies inside take damage; each enemy hit gives 2 Grit. |
| Grave Call | Taunt | 8s CD, off GCD | Taunt the target. |
| Hollow Bash | Interrupt | 15s CD, off GCD | Interrupt a cast. |
| Barrow Chains | Movement | 20s CD | Pull an enemy to you, or yourself to a far enemy. |
| Bone Wall | Defensive | 90s CD | 30% damage reduction for 8s. |
| Unquiet Rest | Cheat death | 3 min CD | When killed, become a shade for 6s: you can't die, and healing taken is doubled. If not back above 30% HP at the end, you die. |

**Slate patterns**

- Triad of Grave: Verdict hits every enemy in front of you.
- Triad of Bone: also grants 20% damage reduction for 4s.
- Triad of Blood: also heals over 6s for another 6% max HP.
- Weave (one of each): refunds 20 Grit.

**Rotation (priority)**

1. Keep Rot Field down when 2 or more enemies are close.
2. Use Death's Toll right after a big hit, never sitting at 100 Grit.
3. Fill the Slate with what the fight needs: Grave to hold threat on a pull, Bone before a known big hit, Blood when health is low.
4. Spend with Barrow Verdict at 3 runes.
5. Fill gaps with Barrow Cleave.

**Solo sustain:** Leeching Strike, Blood runes and Death's Toll keep the Knight alive; Lone Path adds damage so solo kills don't drag.

### Barrow Knight: more abilities

| Ability | Type | Cost / cooldown | Effect |
| --- | --- | --- | --- |
| Cairn Slam | Builder, AoE | 10s CD | Slam the ground; enemies within 8m get Grave Mark (take 10% more damage from you for 10s). Carves **Grave**. |
| Wight's Grasp | Control | 30s CD | Skeletal hands root enemies within 10m for 3s. +5 Grit per enemy rooted. |
| Bone Armor | Passive |  | Each Bone rune spent adds a stack of 3% damage reduction (max 5). A hit over 10% max HP removes one stack. |
| Grave Bargain | Grit generator | 20s CD, off GCD | Spend 20% of current health for 30 Grit. |
| Hungering Blade | Offensive cooldown | 45s CD | For 10s, Leeching Strike has no cooldown and Blood runes heal double. |
| Shroud of the Barrow | Magic defensive | 60s CD | Absorb magic damage equal to 20% max HP for 5s; absorbed damage becomes Grit. |
| Raise Thrall | Summon | 2 min CD | A skeletal thrall fights for 20s and taunts adds off you. Mostly a solo tool. |
| Chill of the Mound | Aura, toggle |  | Enemies within 8m move 20% slower. |
| Crown of the Barrow King | Major cooldown | 3 min CD | For 15s: +20% max health, and every Barrow Verdict counts as a full Triad of whichever rune it holds most of. |

**Combos**

- **Open the wound:** each Grave rune in Barrow Verdict consumes Marrow Rend's bleed and deals its remaining damage at once.
- **Feast in the rot:** Death's Toll used inside your Rot Field heals an extra 2% max HP per enemy in the field.
- **Blood price:** health paid to Grave Bargain counts as damage taken for Death's Toll, so Bargain then Toll heals you back for more than you paid.
- **Grave pit:** Wight's Grasp on enemies inside Rot Field also carves a free Grave rune.
- **King's verdict:** a Weave Verdict during Crown of the Barrow King gets all three Triad bonuses.

## Ogham Seer (healer)

The Ogham Seer heals by aiming: a sling fires Pebbles at single targets and scatters Dust in cones, while carved standing stones heal whole areas. Fantasy: a druid who writes in Ogham, the old Celtic tree-script, on stone.

- **Aimed heals:** Pebble and Dust abilities fire where the reticle points, not at the tab target. A Pebble heals the first ally it hits and damages the first enemy. Dust is a cone that heals every ally and hurts every enemy inside. This gives the action feel of WildStar's healer guns inside a tab-target game.
- **Class resources:** Sap (mana, regenerates) for stones and cooldowns, plus a **Stone Pouch**: up to 8 Pebbles (1 regrows every 1.5s \[Guess\]) and 3 Dust. Grind turns 2 Pebbles into 1 Dust, so the Seer manages ammo between single-target and AoE.
- **Slate runes (Ogham trees):** Birch (renewal, heal over time), Rowan (protection, damage reduction), Hawthorn (thorns, damage).
- **Values:** Haste (more shots), then Crit, then Mastery \[Guess\].

| Ability | Type | Cost / cooldown | Effect |
| --- | --- | --- | --- |
| Pebble Shot | Builder, aimed | 1 Pebble, GCD | Fast projectile. Ally: heal. Enemy: damage, and the Seer heals a little (decided 2026-12-17). Carves **Birch** on an ally hit, **Hawthorn** on an enemy hit. |
| Dust Scatter | Builder, aimed | 1 Dust, GCD | 90 degree cone, 15m. Heals allies, damages enemies. Carves **Rowan**. |
| Grind | Utility | Off GCD, 1s | Turn 2 Pebbles into 1 Dust. |
| Raise Ogham Stone | Slate spender | 20 Sap | Plant a stone at the reticle for 12s; it pulses every 2s within 8m. Per Birch: heal pulse. Per Rowan: 5% damage reduction aura. Per Hawthorn: damage pulse to enemies. Up to 2 stones. |
| Living Stone | Passive |  | 30% of damage the Seer deals heals the lowest-health ally (the Seer when solo). |
| Grove Circle | Major cooldown | 2 min CD | Raise a ring of stones; heals everyone inside heavily for 8s. |
| Return from the Mound | Combat resurrect | Once per encounter | Bring a dead ally back at 50% health. |
| Stone's Silence | Interrupt | 15s CD, aimed | A pebble that interrupts the first enemy it hits. |
| Willow Step | Movement | 15s CD | Short dash; the next Pebble Shot costs no ammo. |
| Barkskin Ward | Defensive | 90s CD | 40% damage reduction for 8s, usable while casting. |

**Slate patterns**

- Triad of Birch: the stone also removes one harmful effect per pulse.
- Triad of Rowan: the stone's aura also stops knockbacks.
- Triad of Hawthorn: the stone roots nearby enemies for 2s when raised.
- Weave (one of each): the stone lasts 18s.

**Rotation (priority)**

1. Keep one Ogham Stone down where the group (or you, solo) will stand.
2. Pebble Shot the ally who needs it; in quiet moments, shoot enemies to build Hawthorn and heal through Living Stone.
3. Dust Scatter when 2 or more allies are hurt and stacked, or for packs of enemies when solo.
4. Grind during downtime so Dust is ready for big group damage.
5. Grove Circle for planned big hits.

**Solo sustain:** a solo Seer is a battle mage: Pebbles and Dust on enemies deal damage, Living Stone turns that damage into self-healing, and Lone Path adds 50% damage.

### Ogham Seer: more abilities

| Ability | Type | Cost / cooldown | Effect |
| --- | --- | --- | --- |
| Seed Pebble | Builder, aimed | 1 Pebble, 6s CD | Lodges a seed in an ally that blooms after 4s for a big heal. Carves **Birch**. |
| Gravel Storm | Channel, aimed | 1 Pebble per 0.3s | Hold to fire a rapid stream of Pebbles for up to 3s, healing or damaging whatever the reticle sweeps over. The full WildStar healer-gun moment. |
| Rowan Ward | Absorb | 15 Sap, 10s CD | Shield an ally for 12% of their max HP. Carves **Rowan**. |
| Thorn Sling | Builder, aimed | 1 Pebble, 8s CD | Barbed stone that bleeds an enemy for 10s. Carves **Hawthorn**. |
| Ley Line | Passive |  | When two of your stones stand within 25m, a glowing line joins them. Allies on the line heal over time; enemies crossing it take damage. |
| Cairn Burst | Utility | Off GCD, 12s CD | Shatter one of your stones early; all its remaining pulses happen at once. |
| Rootbind | Control, aimed | 20s CD | Roots the first enemy hit for 4s. |
| Hawthorn Hedge | Control | 45s CD | Raise a 10m wall of thorns that blocks enemy movement for 6s and damages anything that touches it. |
| Wayfinder Stone | Movement | 30s CD | Teleport to one of your Ogham Stones. |
| Sacred Grove | Major cooldown | 3 min CD | For 15s, take on a tree-spirit form: Pebbles cost nothing, every Pebble Shot is a Seed Pebble, and Grind makes Amber Dust. |

**Combos**

- **Burst of bloom:** Dust Scatter on an ally holding a Seed Pebble makes it bloom at once for 50% more.
- **Walk the line:** Willow Step along a Ley Line goes twice as far and heals allies you pass.
- **Amber Dust:** Dust ground during Sacred Grove also removes a harmful effect from each ally it hits.
- **Stone storm:** Gravel Storm fired through your own Ogham Stone splits each Pebble into three.
- **Thicket:** a Triad of Hawthorn stone placed next to Hawthorn Hedge makes the hedge last until the stone ends.

## Stormcaller (DPS)

The Stormcaller soaks enemies with water, then strikes them with lightning that hits harder and jumps between soaked targets, because water conducts. Fantasy: a sea-storm caller from the northern coasts.

- **Class resource:** Mana. Lightning costs Mana; water spells are cheap and restore a little.
- **Key debuff, Soaked:** lasts 15s. Lightning deals +20% damage to a Soaked target \[Guess\], and lightning that hits a Soaked target chains to other Soaked enemies within 10m.
- **Slate runes:** Tide (water) and Spark (lightning). Only two types, so the order and mix carry the choice.
- **Values:** Haste (more casts, more chains), then Crit, then Mastery that boosts chain damage \[Guess\].

| Ability | Type | Cost / cooldown | Effect |
| --- | --- | --- | --- |
| Drench | Builder | Instant, GCD | Apply Soaked to the target. Carves **Tide**. |
| Tidal Surge | Builder, AoE | 12s CD | Wave in a cone; applies Soaked to every enemy hit. Carves **Tide**. |
| Lightning Bolt | Builder | 2s cast | Single-target lightning. On a Soaked target, chains to up to 2 more Soaked enemies. Carves **Spark**. |
| Static Arc | Builder | Instant, 6s CD | Quick lightning that can be cast while moving. Carves **Spark**. |
| Call the Thunderhead | Slate spender | GCD | Per Spark: a lightning strike on the target that chains through Soaked enemies. Per Tide: spreads Soaked to every enemy within 8m and refreshes it. |
| Maelstrom | Major cooldown | 2 min CD | For 12s, every lightning hit chains to all Soaked enemies. |
| Thunderclap | Interrupt | 15s CD | Interrupt a cast and knock the target back. |
| Riptide | Movement | 15s CD | Dash forward, leaving a water trail that Soaks enemies it touches. |
| Tide Barrier | Defensive / sustain | 30s CD | Water shield absorbing 15% max HP. Each Drench while it holds restores 2% of it. |
| Rain Ward | Defensive | 90s CD | 30% damage reduction for 8s; heals 1% max HP per second while standing still. |

**Slate patterns**

- Triad of Spark: Thunderstorm, strikes every Soaked enemy in range at once.
- Triad of Tide: Whirlpool, pulls enemies near the target together for 3s.
- Weave (any mix of Tide and Spark): Electrified Water, a ground puddle that shocks enemies standing in it for 8s.

**Rotation (priority)**

1. Keep Soaked on the target, and on the pack with Tidal Surge.
2. Use Maelstrom when 3 or more enemies are Soaked.
3. Single target: carve Spark, Spark, Spark for Thunderstorm. Packs: Tide first to spread, then Sparks.
4. Lightning Bolt as the filler; Static Arc while moving.
5. Keep Tide Barrier up while solo.

**Solo sustain:** Tide Barrier refreshed by Drench, Rain Ward, and Lone Path's extra damage reduction. Whirlpool groups enemies so a solo Stormcaller can burst them down.

**Gearing hooks:** the Stormcaller casts often, which suits the Phoenix fusion (every cast stacks Burning). Storm and Frost runes from the gearing spec boost its lightning and water directly.

### Stormcaller: more abilities

| Ability | Type | Cost / cooldown | Effect |
| --- | --- | --- | --- |
| Downpour | Builder, ground | 20s CD | Rain over a 10m area for 10s; enemies inside stay Soaked. Carves **Tide**. |
| Ball Lightning | Summon | 25s CD | A slow orb drifts toward the target, zapping every Soaked enemy within 6m each second for 8s. Carves **Spark**. |
| Static | Passive |  | Each lightning chain jump gives 1 Static (max 10). At 10, your next Lightning Bolt is instant and Overloads, hitting twice. |
| Brine Lance | Builder | 10s CD | High-pressure water jet that removes one buff from the target and Soaks it. Carves **Tide**. |
| Undertow | Control | 30s CD | Pull Soaked enemies within 15m toward the target and slow them 30% for 4s. |
| Waterspout | Control | 45s CD | Lifts an enemy for 3s; lightning on a lifted target crits. |
| Fog Bank | Defensive | 2 min CD | Vanish into sea fog for 4s: enemies lose track of you and you move 30% faster. |
| Thunderbird Form | Major cooldown | 3 min CD | For 15s, become the storm's thunderbird: you can cast every spell while moving, and each lightning cast adds a Spark to the Slate for free. |

**Combos**

- **Live wire:** Static Arc on your Riptide trail electrifies it for 6s, shocking every enemy standing in it.
- **Storm cell:** Ball Lightning drifting through Downpour zaps every enemy in the rain, Soaked or not.
- **Grounded:** Lightning Bolt on an enemy in Electrified Water (the Weave puddle) chains to every enemy in the puddle, with no jump limit.
- **Eye of the storm:** Maelstrom plus an Overloaded Lightning Bolt makes every chain hit twice.
- **Riptide reset:** each enemy pulled by Undertow into Downpour refunds 2s of Downpour's cooldown.

## Requirements

Each requirement is a testable GIVEN / WHEN / THEN statement. IDs start at C1 to stay apart from the gearing spec's R1 to R14.

- **C1 Global cooldown.** GIVEN a player used an on-GCD ability, WHEN they press another on-GCD ability within 1.5s divided by (1 + Haste), THEN it is queued or refused, with a 0.75s floor. Off-GCD abilities always fire.
- **C2 Tab-target.** GIVEN enemies in view, WHEN the player presses Tab, THEN the target cycles to the nearest enemy in front not already targeted. WHEN a Targeted ability is used with a valid target under the reticle, THEN it hits that target instead of the tab target (or the reverse, per the player's setting).
- **C3 Aimed shots.** GIVEN the Seer uses Pebble Shot, WHEN the projectile meets an ally first, THEN it heals that ally; WHEN it meets an enemy first, THEN it damages that enemy and heals the Seer for part of its heal; it carves Birch or Hawthorn to match.
- **C4 Carving.** GIVEN a Slate with fewer than 3 runes, WHEN a builder lands, THEN its rune fills the next empty slot. GIVEN a full Slate, THEN the oldest rune is pushed out.
- **C5 Spending.** GIVEN a Slate with at least 1 rune, WHEN the class spender lands, THEN each rune applies its effect once, any Triad or Weave bonus applies, and the Slate empties.
- **C6 Grit.** GIVEN a Barrow Knight in combat, WHEN it loses X% of max health, THEN it gains X Grit, capped at 100.
- **C7 Death's Toll.** GIVEN 40 Grit, WHEN Death's Toll is used, THEN the Knight heals for the larger of 25% of damage taken in the last 5s or 8% max health.
- **C8 Soaked arcs** (changed 2026-12-17, picked by Gabriel). GIVEN 2 Soaked enemies within 10m of the target, WHEN Lightning Bolt hits the target (Soaked or not), THEN each of them has a chance ([Guess] 50%) to take an arc of the same lightning, up to the spell's arc count, nearest first. Arcs go TO Soaked enemies and never onward from them. Soaked enemies still take the Soaked bonus. The old rule (lightning on a Soaked enemy hops through Soaked enemies) stays as a playtest option in `combat_tuning.tres` `chain_rule`.
- **C9 Stone ammo.** GIVEN a Seer with 2 or more Pebbles and fewer than 3 Dust, WHEN Grind is used, THEN 2 Pebbles become 1 Dust.
- **C10 Lone Path.** GIVEN a party of N players (1 to 3), WHEN combat starts, THEN each member gets the Lone Path bonus for their class at size N, updated if the party size changes.
- **C11 Solo cheat death.** GIVEN a solo player, WHEN Unquiet Rest or a rune proc saves them from death, THEN the encounter does not fail.
- **C12 Encounter fail.** GIVEN a party, WHEN every member is dead and no combat resurrect is available, THEN the encounter fails and resets.
- **C13 Threat.** GIVEN a group with a Barrow Knight, WHEN all players deal equal damage, THEN enemies attack the Knight.
- **C14 Interrupts.** GIVEN an enemy casting an interruptible spell, WHEN any class interrupt lands, THEN the cast stops and that spell school is locked for 3s.
- **C15 Data-driven.** GIVEN a designer edits an ability's numbers in its data file, WHEN the game restarts, THEN the new numbers apply with no code change.

## Design and data model (Godot)

Combat is built from small Godot nodes on each character, and every ability is a data file (a Godot Resource, `.tres`), so numbers can be tuned without code. The server owns all combat results once multiplayer is added; v1 solo runs the same code locally.

**Components on every combat character**

| Component | Job |
| --- | --- |
| `CombatStats` | Health, primary and secondary stats from gear, enchants and runes. |
| `ResourcePool` | One per resource (Grit, Sap, Mana, Pebbles, Dust): current, max, regen, decay. |
| `RuneSlate` | 3 slots, carve, spend, pattern check (Triad, Weave). |
| `AbilityCaster` | GCD, cooldowns, cast bars, movement interrupts, queueing. |
| `AuraHandler` | Buffs and debuffs (Soaked, Bone Wall, Lone Path), stacks, durations, ticks. |
| `TargetSelector` | Tab-target for most abilities; reticle aim for the Seer's shots. |
| `ThreatTable` | On enemies only: who they attack. |

**Ability data (one `.tres` per ability)**

- `id`, `name`, `class`, `icon`
- `cost` (resource + amount), `cooldown`, `cast_time`, `on_gcd`, `castable_while_moving`
- `targeting`: `tab_target`, `self`, `ground`, `aimed_projectile`, `aimed_cone`
- `carves_rune` (rune id or a rule like "Birch on ally, Hawthorn on enemy")
- `effects`: a list of effect entries (damage, heal, absorb, apply aura, gain resource, spread aura, chain)
- `slate_spender`: per-rune effects plus Triad and Weave bonus effects

**Data tables**

- `classes/*.tres`: class, role, resources, rune types, starting abilities, stat priorities.
- `abilities/<class>/*.tres`: one per ability above.
- `tuning/lone_path.tres`: bonuses by class and party size.
- `tuning/combat_globals.tres`: base GCD, GCD floor, threat multiplier, out-of-combat rune fade.

**As built (2026-12-17).** Shared rules live in `scripts/combat/class_combat.gd` (`ClassCombat`); each class extends it (`StormcallerCombat`, `BarrowKnightCombat`, `OghamSeerCombat`). Each class has a `data/classes/<class>.tres` file whose `bar` lists the 10 abilities in slot order, so a later loadout system (pick some abilities from a bigger pool) only changes that list. Class-wide numbers (Grit rules, Ogham Stone pulses, Lone Path) are in `data/tuning/<class>_tuning.tres`. Threat tables, the taunt's group effect and party members are not built (solo only); the Training Yard has a sparring partner to practise healing on.

**Flow of one ability press:** input → `AbilityCaster` checks GCD, cooldown and cost → `TargetSelector` picks or aims → cast or instant → effects apply through `AuraHandler` and `CombatStats` → `RuneSlate` carves or spends → UI updates.

## Tasks

Build order runs from the shared frame to one playable class, then the other two. The Stormcaller comes first because a ranged DPS is the simplest to test solo against a target dummy.

- [ ] **T1** Godot project skeleton: player controller with WASD movement, camera, a target dummy. (C2)
- [ ] **T2** `CombatStats`, `ResourcePool`, `AuraHandler` with unit tests. (C6, C10)
- [ ] **T3** `AbilityCaster`: GCD, cooldowns, cast bars, queueing, movement interrupts. (C1)
- [ ] **T4** Ability `.tres` format and loader; first ability works from data. (C15)
- [ ] **T5** `RuneSlate`: carve, spend, Triad and Weave. (C4, C5)
- [ ] **T6** Stormcaller full kit, Soaked and chaining, against 3 dummies. (C8)
- [ ] **T7** Basic enemy AI with `ThreatTable`, interrupts and an interruptible cast. (C13, C14)
- [x] **T8** Barrow Knight base kit (the 11 abilities in the main table), Grit, Death's Toll, Unquiet Rest. (C6, C7, C11) Built 2026-12-17; the "more abilities" table and combos are not built yet.
- [x] **T9** Aimed shots and Ogham Seer base kit (the 10 abilities in the main table), Stone Pouch and Grind. (C3, C9) Built 2026-12-17; the "more abilities" table and combos are not built yet.
- [ ] **T10** Lone Path party scaling and encounter fail/reset rules. (C10, C11, C12)
- [ ] **T11** Combat UI: action bar, Slate display, resource bars, target frame, cast bar.
- [ ] **T12** Solo playtest of each class on one trash pack and one boss; tune `.tres` numbers.

## Open questions

- [x] Combat style: decided, hybrid tab or reticle targeting with aimed abilities for every class (ESO and Evoker style).
- [x] Gear sharing between alts: decided. Gear up to Blue rarity can be shared with alts; Purple, Orange and Cyan cannot (rarity order White, Green, Blue, Purple, Orange, Cyan). Rune discoveries are already account-wide.
- [ ] Does the shared Rune Slate idea feel right, or should each class have its own unrelated mechanic?
- [ ] Seer ammo names: keep Pebbles and Dust, or something more Celtic (for example Sling Stones and Cairn Dust)?
- [ ] Should the Stormcaller have a fire interaction (steam when fire meets Soaked) for the Phoenix fusion, or stay pure storm and water?
- [ ] One spec per class in v1, or a second spec each (for example a melee Barrow Knight DPS)?
- [ ] Which secondary stats from the gearing spec map to each class priority? Needs the final stat list.
- [ ] Main stat families: physical (Barrow Knight) and spell (Ogham Seer, Stormcaller) \[Guess\], or more? See the class identity spec.
- [ ] Later: brainstorm the 200+ rare rune procs now that classes are set.
