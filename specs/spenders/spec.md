# Spenders spec: 4 or 5 ways to use your runes

Dec 25, 2026 · asked for by Gabriel Sigman (2026-12-25)

## Overview

A **builder** carves a rune on your Rune Slate. A **spender** reads the runes and clears the Slate. Until now each class had one spender. Gabriel asked for 3 to 5 per class, with at least one that breaks the class's usual style (a melee button for a caster, a ranged button for a knight), "so the class doesn't feel super one-dimensional".

This spec adds 10 spenders. The Stormcaller now has 5, the Barrow Knight 4 and the Ogham Seer 4.

**Who enjoys it?** Players who like choosing. The same three runes now do something different depending on which spender you press.

**Smallest fun version.** Put two spenders on your bar. Fill the Slate, look at the fight, and pick one.

**Not in this spec.** More than 3 rune slots. That is Gabriel's future idea, kept in [`docs/rune-slate-growth.md`](../../docs/rune-slate-growth.md). These spenders are built so it can be added later (SP4).

## What other games do

| Game | How its spenders work | What we took |
| --- | --- | --- |
| [Fellowship, Tariq](https://www.method.gg/fellowship/heroes/tariq/playstyle-and-rotation) | One bar, three spenders: a finisher below 30% health, an area hit for 3 or more enemies, a single-target hit. | Each spender has a "use me when" you can say in one sentence. |
| [Fellowship, Rime](https://www.method.gg/fellowship/heroes/rime/playstyle-and-rotation) | Orbs go into a single-target blast or an area comet. | One enemy or many is the first question. |
| [Guild Wars 2, Virtuoso](https://wiki.guildwars2.com/wiki/Bladesong) | The same stored blades pay for damage, conditions, a daze, or a dodge. | One fuel can buy attack, control or defence (Storm Mantle). |
| [WoW, Holy Power](https://warcraft.wiki.gg/wiki/Holy_Power) | Many spenders, all with the same price. | Every spender costs "the Slate", so they are easy to compare. |
| [WoW, Enhancement Shaman](https://maxroll.gg/wow/class-guides/enhancement-shaman-mythic-plus-guide) | A melee class whose spenders are spells. | Mixing ranges inside one class feels good. |
| [WoW, Blood Death Knight](https://www.icy-veins.com/wow/blood-death-knight-pve-tank-spell-summary) | Its ranged spender (Death Coil) is so weak that guides say to rarely press it. | The off-style spender must be good, not a spare. |
| [Elder Scrolls Online, Arcanist](https://content1.uesp.net/wiki/Online:Crux) | Up to 3 Crux pay for a beam, a heal or a shield. | Three points is enough for real variety. |
| [Final Fantasy XIV, Monk](https://ffxiv.consolegameswiki.com/wiki/Masterful_Blitz) and [Samurai](https://www.icy-veins.com/ffxiv/samurai-guide) | How many *different* marks you hold (Monk), or how many marks (Samurai), picks the attack. | Our Triad and Weave work like this already. More runes can change the kind of effect, not only its size. |
| [WildStar, Medic](https://www.tentonhammer.com/guides/medic-class-guide) | A close-range healer whose one fuel pays for damage, heals and shields. | Thornquake. |
| [Magicka](https://www.gameskinny.com/tips/complete-magicka-2-master-spell-combination-guide/) | Up to 5 elements; the mix decides the spell, and wet enemies take double lightning. | The model for a bigger Slate. |
| [A WoW designer on Warlocks](https://gamedesignskills.com/game-design/post-mortem/class-design-warlock-mop-overhaul-new-resource-system/) | A choice needs different answers, a time when each is right, and freedom in when to press. | The "use it when" column below. |

These come from summaries of the pages, and guides change with patches. A second research pass by a sibling thread added the Tariq example and the Lean rule in the growth notes.

## The spenders

"Use it when" is the reason each one exists. The numbers are first guesses and live in data.

### Stormcaller

| Spender | Range | Use it when |
| --- | --- | --- |
| Call the Thunderhead | Ranged | The pack is **Soaked**, or you want a puddle on the floor. (The original.) |
| **Hammerfall** | **Melee** | You dare to stand next to **one** enemy. The hardest single hit. |
| **Skyspear** | Aimed line | Enemies are **lined up**, or dry, or on peat where arcs don't work. |
| **Storm Mantle** | Close | You must keep **moving**, or need a **shield**. |
| **Hanging Storm** | Ranged | The fight will last 10 more seconds. Put the cloud up, then use another spender. |

| Spender | Each Spark | Each Tide | 3 Spark | 3 Tide | Mixed |
| --- | --- | --- | --- | --- | --- |
| Hammerfall | Heavy blow | 4% shield | **Shockfront:** hits everything within 5m | **Breakwater:** Soaks and throws trash back | **Slipstream:** movement ability 5s sooner |
| Skyspear | Lightning on the whole line | Water that Soaks the line | **Returning Bolt:** flies back, hits again | **Tidal Bore:** carries trash to the far end | **Live Line:** the ground shocks for 4s |
| Storm Mantle | Zaps the nearest enemy each second | 5% shield | **Thundercoat:** zaps everyone near | **High Tide:** heals 8%, no knockbacks | **Seacoat:** zaps Soak, lasts 4s longer |
| Hanging Storm | A bolt every 2s | Soaks and slows the target | **Forked Storm:** strikes a second enemy too | **Deluge:** Soaks and slows everything under it | **Roaming Storm:** finds a new target when the first dies |

### Barrow Knight

| Spender | Range | Use it when |
| --- | --- | --- |
| Barrow Verdict | Melee | You want burst in front of you, or the biggest shield and heal. (The original.) |
| **Grave Volley** | **Ranged** | The enemies are over there. Hurt, taunt or **drag them in** from 30m. |
| **Bonewhirl** | Melee, all around | You are **surrounded**, or need to keep walking. |
| **Headsman's Due** | Melee | One enemy is **below 35% health**, or is casting something you must stop. |

| Spender | Each Grave | Each Bone | Each Blood | 3 Grave | 3 Bone | 3 Blood | One of each |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Grave Volley | Heavy spear | Hurts, 15% slow | Hurts, heals 3% | **Spear Rain:** hits the group | **Pinned:** roots trash | **Red Tether:** drags the group to you | **Challenge:** taunts the group |
| Bonewhirl | Hurts all within 6m, 4 times | 5% less damage taken | Heals per enemy hit | **Wide Swing:** 9m | **Shrapnel:** bursts at the end | **Blood Mist:** enemies deal 10% less | **Battle Rhythm:** 5 Grit each second |
| Headsman's Due | Heavy chop | Target deals 4% less | Heals 4% | **Clean Cut:** a kill gives back 2 Graves | **Broken Guard:** target takes 10% more from you | **Last Breath:** heals 8% more | **Dread Sentence:** interrupts, 15 Grit |

### Ogham Seer

| Spender | Range | Use it when |
| --- | --- | --- |
| Raise Ogham Stone | Placed | People will **stand still**. The most healing in total. (The original.) |
| **Thornquake** | **Melee** | The group is hurt **right now** and you are in the middle of it. |
| **Menhir Shot** | Aimed | **One** ally is about to die, or one enemy should. |
| **Walking Grove** | Moves with you | The fight keeps **moving**. |

| Spender | Each Birch | Each Rowan | Each Hawthorn | 3 Birch | 3 Rowan | 3 Hawthorn | One of each |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Thornquake | Heals allies within 12m | 4% shield for them | Hurts enemies within 6m | **Overgrowth:** heals again over 6s | **Canopy:** shields 50% bigger | **Brambles:** bleed | **Deep Roots:** 3 Pebbles and 1 Dust back |
| Menhir Shot, on an ally | Big heal | 6% shield | Hurts enemies near them | **Lifestone:** leaves a Seed Pebble | **Stoneskin:** Rowan 50% stronger | **Shatterstone:** hits all enemies near | **Skipping Stone:** bounces to one more |
| Menhir Shot, on an enemy | Heals you | It deals 4% less | Heavy hit | the same | the same | the same | the same |
| Walking Grove | Heals inside | You take 4% less | Hurts inside | **Last Bloom:** big heal at the end | **Unbending:** 6% shield, no knockbacks | **Briar Cloak:** 40% slow | **Wildwood Stride:** 20% faster |

## Requirements

### Shared rules

- **SP1 Three to five.** GIVEN any class, THEN its pool holds 3 to 5 spenders.
- **SP2 One that breaks the style.** GIVEN any class, THEN at least one spender is melee and at least one works from range or while moving.
- **SP3 You can see what you'll get.** GIVEN a full Slate with a pattern, THEN the text above the Slate lists, for each spender on the bar, its key and the name of the pattern it would do. Each tooltip explains every rune and every pattern.
- **SP4 Runes are counted.** GIVEN a spender, WHEN it reads the Slate, THEN each rune's effect is multiplied by how many of that rune there are. No spender assumes there are exactly 3.
- **SP5 A miss doesn't waste runes.** GIVEN Skyspear or Menhir Shot with nothing to hit, WHEN it is pressed, THEN it is refused with a message and the Slate stays. Both stop at walls.
- **SP6 Things that follow, and shields.** GIVEN a spender that leaves something following you or an enemy, THEN only one of each is up at a time, a new one replaces the old, and dying ends it. Shields from new spenders add up to at most 20% of max health **[Guess]**.
- **SP7 The Crown helps every spender.** GIVEN Crown of the Barrow King is up, WHEN any Knight spender is used, THEN it counts as a full Triad of the most common rune, or gets all three Triad bonuses from one of each. Bone Armor also stacks from Bone runes in any spender. "Open the wound" stays with Barrow Verdict only.
- **SP8 No best button.** GIVEN the comparison table below, THEN no spender beats the others of its class for one enemy, for a pack, and for safety all at once.
- **SP9 Old builds are safe.** GIVEN a save or build code from before, THEN it loads the same build. Defaults keep their first spender on 6. New files are at the end of each pool.

### Each spender

The effect tables above are the requirement text. IDs for tests and commits:

- **SP10** Hammerfall, **SP11** Skyspear, **SP12** Storm Mantle, **SP13** Hanging Storm.
- **SP20** Grave Volley, **SP21** Bonewhirl, **SP22** Headsman's Due.
- **SP30** Thornquake, **SP31** Menhir Shot, **SP32** Walking Grove.

### Look and sound

- **SP40 Each one looks like itself.** GIVEN any spender, WHEN it is used, THEN its effect shows what it does: lightning and shockwaves, a wave, flying spears, a falling axe (red when it executes), thorns, a thrown stone. Each has its own sound. Effects stay cheap: at most 4 flashes of light at once and no custom shaders.
- **SP41 Friends see it.** GIVEN a friend's storm, spinning bones or grove follows them or an enemy, THEN you see it on your screen, and it ends when theirs does.

### Starting builds

- **SP42 Two spenders from the start.** GIVEN a new character, THEN key 6 holds the class's everyday spender and key 5 the one that breaks its style: Hammerfall, Grave Volley or Thornquake. The tutorial teaches the one on key 6. Bars that players already saved stay as they are.

Bosses can't be thrown, dragged or rooted, the same as every other ability (A201). They can be slowed, weakened, taunted and interrupted where the boss allows it.

## Design

- **Data:** one `.tres` per spender in `data/abilities/<class>/`. Numbers that don't fit there are in `data/tuning/spender_tuning.tres`. `AbilityData.pattern_names` holds the name of each pattern.
- **Shared tools** in `ClassCombat`: `read_slate()` spends the Slate, `start_follow_zone()` makes a circle that walks with you or an enemy, `add_shield()` and `weaken()` do what they say. `BarrowKnightCombat.spend_slate()` adds the Crown and Bone Armor.
- **`GroundZone`** can now follow something. That one piece makes the Mantle, the cloud, Bonewhirl and the Grove.
- **Co-op:** hits, slows, pulls, shields and taunts already travel to the host. Friends see the effects, and since SP41 the storm, bones or grove that follows you. The co-op version went up, because older copies don't know these abilities (N6).

### Class identity (I1 to I13)

No new class or party buff. The cards change like this (I13):

- **Barrow Knight:** the weakness "short range" is now a choice. A Grave Volley build tanks from range with weaker shields and heals.
- **Stormcaller:** still fragile. Standing in melee for Hammerfall is a real risk.
- **Ogham Seer:** still the lowest damage. Its new spenders add ways to heal, not a damage role.
- **Dungeons (I12):** Skyspear, Storm Mantle and Hanging Storm don't need arcs, so they are the Stormcaller's answer to Wispmire's peat. Saltgrave's water still favours Thunderhead.

## Comparison (SP8)

Measured on 2026-12-25 with `--autotest=spenders --compare`: the Training Yard pack, best gear, solo, no crits, over 13 seconds. "One" is the damage to the main target. "All" is everyone together. Each row uses 3 of the class's damage rune.

| Stormcaller, 3 Spark | One (Soaked) | All (Soaked) | One (dry) | All (dry) |
| --- | --- | --- | --- | --- |
| Call the Thunderhead | 6,240 | **23,520** | 3,600 | 5,520 |
| Hammerfall | **7,440** | 10,080 | **6,199** | 8,400 |
| Skyspear (only 1 enemy on the line) | 4,800 | 4,800 | 3,999 | 3,999 |
| Storm Mantle | 4,608 | 13,824 | 3,840 | **11,520** |
| Hanging Storm | 6,120 | 12,240 | 5,100 | 10,200 |

| Barrow Knight, 3 Grave | One | All |
| --- | --- | --- |
| Barrow Verdict | **4,275** | 12,825 |
| Grave Volley | 3,534 | 10,602 |
| Bonewhirl | 3,648 | **18,240** |
| Headsman's Due | 3,990 (6,384 below 35% health) | 3,990 |

| Ogham Seer, 3 Hawthorn | One | All |
| --- | --- | --- |
| Raise Ogham Stone | 1,732 | **8,662** |
| Thornquake | **2,873** | 3,027 |
| Menhir Shot | 2,394 | 4,788 |
| Walking Grove | 1,890 | 1,890 |

What it says:

- Each class has a different winner for one enemy and for a pack.
- Storm Mantle wins on a dry pack, so it is good before you have Soaked anything. Once enemies are Soaked, Thunderhead is far ahead.
- Thornquake and Walking Grove look low on "All" because the dummies stand far apart. They hit everyone in reach.
- A test bot also cleared the first five Saltgrave packs twice with each spender. No spender was far ahead or behind, but the bot doesn't dodge and dies a lot, so its times jump around too much to rank them. A person has to play this (SPT7).

## Design review

Reviewed on 2026-12-25 with the checklists of three open-source design agents: [Claude Code Game Studios](https://github.com/Donchitos/Claude-Code-Game-Studios) (design review, balance check), [GameStudio](https://github.com/bullish0x/GameStudio) (combat) and [agency-agents](https://github.com/msitarzewski/agency-agents) (game designer). Nothing from this project was sent to them.

| Question | Answer |
| --- | --- |
| Does one option beat all others? | No, see the table above. Hanging Storm is the closest to weak: it pays out slowly, so it needs a fight that lasts. |
| Can defence make you unkillable? | New shields stop at 20% of max health (SP6) and last a few seconds. |
| Is there an endless loop? | Clean Cut gives back 2 runes per kill, so you still need a builder each time. It is a reward for finishing trash, not a loop. |
| What if the target dies halfway? | Found and fixed: Spear Rain stopped throwing at the rest of the group when the first target died. |
| Can a weak effect be stretched? | Found and fixed by another thread's review: a small weakening used to renew a big one, so it could stay on a boss all fight. |
| Can you hit what you can't see? | Found and fixed by the same review: Skyspear went through walls into the next room. |
| Does it work for a friend in co-op? | Found and fixed: Clean Cut never saw the kill on a friend's machine, because the host decides it a moment later. |
| Will a new player find these? | Yes, since SP42: every new character starts with two. |

## Tasks

- [x] **SPT1** Slot rules that allow several spenders. Built in the ability screen spec (U1 to U4).
- [x] **SPT2** `pattern_names`, the Slate text, following zones, shields and weakening. (SP3, SP4, SP6)
- [x] **SPT3** Stormcaller spenders. (SP10 to SP13)
- [x] **SPT4** Barrow Knight spenders and the Crown. (SP7, SP20 to SP22)
- [x] **SPT5** Ogham Seer spenders. (SP30 to SP32)
- [x] **SPT6** `--autotest=spenders` for every effect, and a comparison mode. (SP8)
- [ ] **SPT7** Hand playtest: which spender never gets pressed? Change or drop it.
- [x] **SPT8** Effects, sounds, and the following storm, bones and grove on friends' screens. (SP40, SP41)
- [x] **SPT9** A second spender in every starting build. (SP42)

## Open questions

- [x] Should the default builds hold a second spender? Yes (Gabriel, 2026-12-25), see SP42.
- [x] Is Dread Sentence fine as a second interrupt? Yes (Gabriel, 2026-12-25).
- [x] Do any names feel wrong? Not for now (Gabriel, 2026-12-25).
- [ ] Is a 2 and 1 mix with no pattern still fine for the Knight and Seer?
- [ ] Is 4 or 5 per class right, or would you cut one?
- [ ] Should some spenders be earned later (levels, challenges) instead of open from the start?
