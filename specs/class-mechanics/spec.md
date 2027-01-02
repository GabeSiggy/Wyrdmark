# One mechanic per class (Stormcaller and Seer)

**Status: direction, not a finished spec.** Since 2027-01-02 the Stormcaller part can be played in the four-spell trial (`specs/four-spells/spec.md`, FS7 to FS12). The Seer part is not built. The owner reviewed the first draft on 2026-12-27 and asked for the changes below. Do not write game code for it until the owner agrees with a second draft.

- First draft the owner commented on: [first-draft.md](first-draft.md). Where it disagrees with this page, this page wins.
- Ideas for every ability in both pools, waiting for the owner's comments: [ability-ideas.md](ability-ideas.md).
- **[Owner]** = the owner's own wish, from their comments. **[Guess]** = a suggestion by Claude that nobody has agreed to.
- Class identity rules this touches: I1, I2 and I10 (`specs/class-identity/spec.md`). The identity cards need an update when a kit is agreed.

## Why

- **[Owner]** Combat feels clunky with few players. The three shared vow slots (the Tally) should go from every class, and be kept for a future class that is only about vows.
- **[Owner]** A minimum number of builders before you may spend is part of what made it clunky.
- **[Owner]** Many testers said water spells felt useless.
- Measured in the game on 2026-12-27: Call the Thunderhead with 3 Spark on a wet target deals 6,240 to that target and 22,080 to the whole pack. So the kit pays for packs, not for single enemies. Static only fills when lightning reaches a second enemy.
- The Knight is separate and further along: `specs/balance-knight/spec.md`. The owner says the Knight is "in a good spot".

---

## Stormcaller: water and lightning charges

### What the owner wants

1. **[Owner] Two kinds of charge.** Water spells put water charges on an enemy, lightning spells put lightning charges. The most is 6.
2. **[Owner] No minimum.** Every charge scales the spender: 1 does X, 2 does more, up to 6. Spending at 6 may add an extra effect.
3. **[Owner] Both builds work.** All water and all lightning must both reach good numbers, and mixing must feel good too.
4. **[Owner] The other element helps you.** The owner calls these a start, to dive into later:
   - A lightning spender gains damage from lightning charges. Each water charge it uses gives move speed or mana regeneration for a while.
   - A water spender gains from water charges. Each lightning charge it uses gives casting speed for a while.
   - Each spender could get its bonus from 3 or more charges of its own element.
5. **[Owner] Overload keeps going.** Building on a full enemy fills Static, also on a single boss. Maybe a critical hit adds an extra charge.
6. **[Owner] After a kill,** at most 3 charges come back and circle the Stormcaller. Each of the next spells puts 1 of them on whatever it hits.
7. **[Owner] No stealing.** Each Stormcaller only spends their own charges.
8. **[Owner] Spreading** moves only half of the charges. A full spread could be a passive, a dungeon set bonus, or a bonus from two rings or two trinkets. It must not need melee: ranged builds need a way to spread too.
9. **[Owner] Storm Mantle** takes in charges. Water makes the shield bigger. Lightning answers attackers: with 4 lightning charges, the next 4 attacks that hit you set off lightning on all enemies around you. Both work together, so 2 water and 4 lightning gives a shield of 2 and 4 bursts.
10. **[Owner] Aiming.** Skyspear, a line you have to aim, is the example to follow.
11. **[Owner] The model** should flow between water and lightning in some way.
12. **[Owner] Friends see your charges** as debuffs on the enemy's health bar. Only the Stormcaller sees them circle above the enemy [Guess]. The health bars are in `specs/health-bars/spec.md`.

### Ways to do the scaling [Guess]

| | How it works | Good | Bad |
| --- | --- | --- | --- |
| A. Even steps | Every charge adds the same amount | Easy to read and balance | 6 feels like 1, only bigger |
| B. Growing steps | Each charge adds more than the last | 6 feels huge | Spending early is wrong again, so a hidden minimum returns |
| **C. Even steps, and an effect at 6** (Claude's pick) | Same as A, but 6 adds an effect instead of extra damage | Every number is fine, and 6 is still exciting | Each spender needs its own effect |

**The trick that keeps C fair:** a spender with 0 charges hits as hard as a normal builder. Then casting it never costs you damage, whatever the number.

Example with made-up numbers: a builder hits for 300, and each charge adds 200.

| Charges of its own element | 1 | 2 | 3 | 4 | 5 | 6 |
| --- | --- | --- | --- | --- | --- | --- |
| Damage | 500 | 700 | 900 | 1,100 | 1,300 | 1,500 and the effect |

With 4 lightning and 2 water, a lightning spender hits for 1,100 and gives 2 steps of move speed or mana.

These belong in `data/tuning/`, never in a script.

### What each spender could do at 6 [Guess]

- **Call the Thunderhead:** lightning also strikes everyone near the target.
- **Skyspear:** the line goes on through everything and comes back.
- **A new water spender (today none of the five is mainly about water):** a wave in a cone. At 6 it also pulls enemies together. This is the ranged way to group a pack.
- **Ranged spreading:** charges jump along a Skyspear line, or drip from Hanging Storm.

### Look [Guess]

Charges circle above the enemy: round drops for water, crackling balls for lightning. They must differ by shape, not only by colour. The Stormcaller's lightning legs and hands turn to flowing water when the last few spells were water, and the two twist together in a mix. The owner likes the robe; keep it.

### Still open

- Is the limit 6 in total, or 6 of each? (Claude's pick: 6 in total, so mixing is a choice.)
- Does Storm Mantle take charges from enemies near you, or from the whole fight? The owner asked. (Claude's pick: enemies within 15 m, so position matters.)
- Move speed or mana from water charges? (Claude's pick: mana on a boss is stronger, so try move speed first.)
- Which of the pool's other abilities build, spend or do neither. Suggestions: [ability-ideas.md](ability-ideas.md).

---

## Seer: a summoner who builds and breaks

### What the owner wants

1. **[Owner] The pebble gun goes.** The Seer becomes a summoner with area abilities, all of them aimed: a flower circle, stone pillars, a forest wall, cones of petals or erupting thorns.
2. **[Owner] The model is Terra in SMITE:** you build things in the world, then break or use them.
3. **[Owner] Abilities grow saplings by themselves.** No separate planting.
4. **[Owner] The saplings:**
   - **Rowan** jumps on someone's back and eats a few attacks, or takes some of their damage. It should pick the tank or the ally with the lowest health in the area.
   - **Hawthorn** attaches to an enemy and scratches it. When you erupt a bush or pillar, or hit it with another damage ability, it wraps around the enemy and makes them bleed.
   - **Willow** attaches to an enemy ahead of time. Spend it to silence or interrupt when you need to.
   - **Birch** heals (first draft; the owner only changed how it is grown).
5. **[Owner] Setting them off:** a sapling acts when it, or the friend or enemy it sits on, is inside the area of the thing you use. Blowing up the healing rock makes every sapling near it act.
6. **[Owner] Order matters.** The game shows the order in which saplings grew. Spenders use the most mature ones first, up to a limit per spender, and the effect depends on the kinds used.
7. **[Owner] Always some with you.** You always have 3, one of each. Others last about 15 seconds. If you spend them all, they return one at a time in a random order, like a Demonology Warlock's imps in WoW.
8. **[Owner] Oathtree** (the owner loves this one): 5 saplings become a treant that fights beside you. It heals the ally with the lowest health, makes the enemy with the lowest health bleed, and interrupts an enemy that is casting. One interrupt every 3 seconds.
9. **[Owner]** Enemies can't target saplings. Saplings walk with you and follow you from pull to pull.
10. **[Owner]** You can have 5 saplings. Growing a sixth replaces the oldest one.
11. **[Owner] Up close, she is a deer.** Every melee ability is a stomp or a rush (the owner says "charge"; this page keeps that word for the Stormcaller). Stomps grow plants and work with the things you built. Ideas: [ability-ideas.md](ability-ideas.md).

### A first set of abilities [Guess]

| Button | Builds or uses | What it does |
| --- | --- | --- |
| Flower circle | builds | Heals friends who stand in it, and grows a Birch |
| Stone pillar | builds | Blocks a path and shots. Grows a Rowan |
| Forest wall | builds | A line that slows enemies. Grows a Willow |
| Thorn cone | builds | Damage in front of you. Grows a Hawthorn, which jumps on the first enemy hit |
| Shatter | uses | Break one thing you built. Every sapling in its area acts |
| Bloom | uses | A petal cone. The 2 most mature saplings in it act |
| Oathtree | uses 5 | The treant |

### Still open

- "3, one of each", but there are four kinds. Which one doesn't come back for free? (Claude's pick: Willow, so an interrupt is always something you planned.)
- Do saplings on enemies come back when the enemy dies? The owner asked. (Claude's pick: yes, if they have time left.)
- How do you interrupt when no Willow is attached? Every class needs one dependable interrupt.
- How many things can stand at once? (Claude's pick: 3, the oldest falls.)
- Online: things other players can see, stand behind or break go through the host. Follow rule 10 in `specs/online-coop/spec.md`.

---

## For every class

- **[Owner]** Action combat approved. See specs/action-combat/spec.md. Use the suggested answers and ability-ideas.md for a first playable trial. Feedback comes after play. Keep six total charges, local Storm Mantle, water speed, returning live saplings, no free Willow and three constructs as trial values. Keep an interrupt available without Willow. These trials are pending.
- **[Owner] yes:** a clean interrupt or a dodged danger zone gives a little build-up.
- **[Owner] asks:** style the red danger zones, so they don't look like giant glowing red boxes. They must stay easy to read. Rules: `specs/combat-look/spec.md`. Drawn by `scripts/combat/` and `assets/fx/ground/`.
- **[Guess]** Dashing into a fight gives a head start, the wait between abilities drops from 1.5 to about 1.25 seconds.
- **[Owner] What you built between pulls depends on the class.** There is no shared timer. Saplings stay for a number of seconds (about 15 was the owner's example). Charges come back to the Stormcaller, 3 at most. The Knight's scale and Grit stay for 30 seconds [Guess] (`specs/balance-knight/spec.md`).

## How to build it

1. Write the second draft with the owner. Settle the open questions.
2. Give the requirements IDs and put the numbers in data files.
3. Build it as a trial that you switch on in the Training Yard, like the balance-scale Knight. The normal class stays as it is. `specs/balance-knight/spec.md` is the example to copy.
4. Compare it with today's class against one enemy, three enemies and a boss: `--autotest=spenders --class=stormcaller --compare` shows how.
5. Making it permanent also touches the tutorial, starting builds, build codes, party bots, class identity cards, and dungeon objects that hand out a free vow.

## The owner's comments, word for word

From 2026-12-27, about [first-draft.md](first-draft.md).

**Scaling and water:** "we need scaling damage or effect numbers per stack.. i know the math on it can be kinda nuts.... maybe we brain storm some possible paths. but i also got tons of feedback on the fact that water spells felt kinda useless... how do you feel about having water and lighting stacks instead of just lighting.. i want someone to be able to play either a water or a lighting build but both mesh well too.. maybe we also add art direction for the model to flow between lighting and water in some way."

**No minimum:** "dont put a min on builders.. this is what made combat feel clunky in the first place as well i think.. just have scaling.. 1 charge does X damage, 2 charge does X etc. all the way to 6, but spenders can have extra effects if spent at 6 stacks. my mind dump would be, water spells add water stacks and lighting do lighting. lightning spenders benefit from 3+ lighting stacks, water benefits from 3+ water spenders.. but going all 1 should scale to good numbers allowing for a full water or full lighting build.. and maybe if you do a lighting spender, and you have a water stack on there, each stack of water will increase move speed or mana regen for a period of time.. and lighting stacks impact the Damage when X stack.. and water spenders spent with lighting stacks will increase your casting speed for a period of time depending on the amount of lighting stacks that were on the target... this could be a start and we deep dive into ideas."

**Static on a single boss:** "love it.. constant stacking overload. maybe crits do an extra stack?"

**Building list:** "this will all need reworked once we discuss the above change to water/lighting stacking.."

**Spending list:** "i am considering swapping all combat to action combat. so your spear spender is awesome!.. encourages aiming and positioning.. but again we will need to rework alot of spells after we rework how stacks work :("

**Charges after a kill:** "maybe not ALL charges.. but lets say a max of 3 come back to the stormkeeper and circle them, and your next spells applies 1 of them so if you have 3 stacks from last combat, your next 3 spells with add 1 stack of whatever is around you."

**Own charges only:** "agreed. no stealing stacks. seems op"

**Spreading in a pack:** "maybe.. this requires Melee.. can range not spread? and i think maybe spread will only spread half of your stacks. not all. we can make the full stack spread a passive or an equipment set bonus from a dungeon.. or maybe even a passive between 2 rings or 2 trinkets or something like that.."

**Storm Mantle:** "does it absorb all charges from enemies in X area? or all charges currently out in combat.. and maybe waters increase shield size, lighting gives a "thorns" type effect where enemies that hit you are shocked and take damage. scaling with how many lighting stacks it absorbs.. and the 2 can mesh.. so absorbing 2 water and 4 lighting makes a 2 stack increase to shield and 4 stack damage on shock/thorns..  ... or maybe!! instead of thorns.. if you absorb 4 lighting, the next 4 attacks that hit you do AoE lighting around you to all enemies.. works nicely for melee there"

**Seer, all at once:** "maybe not all act at once.. we could work with a rotation type play where we visually track the order in which you grew them, the most mature will be used by your spenders. and your spenders will use any saplings with a cap per spender. and its impact are based on the type of saplings it used."

**The pebble gun:** "i kinda want to replace the pebbles gameplay and go almost entirely into a "summoner" and AoE type build.. like your trees are your build and all abilites should be aimed.. a flower circle, your stone pillars, your forest wall etc.. frontal cones with flower petals or thorns eruptions would be cool too. but i want to be inspired by Terra in SMITE where we  build and break / interact with our trees, bushes, stone pilons etc.."

**Birch:** "removing petal. abilities should just "grow" saplings inherently."

**Rowan:** "love this.. how about this tree jumps on someone back and eats a few attacks or redirects damage.. it should a tank or the lowest health dps that is hit with the AoE frontal heal or something??"

**Hawthorn:** "again, grows from an ability instead, and yes this one can attach to an enemy and scratch them. if you erupt a bush or pilon or hit it with another damage ability it will wrap about the target and make them bleed overtime."

**Willow:** "this ones nice! silences and inturrupts.. meaning you need to get a Willow tree onto an enemy before hand then spend to inturupt when needed.."

**The four spenders:** "i think when we transition to all aoes and interactables these can happen when the saplings are within the AoE of the thing you interact with. i.e. if the sapling is attached to a teammate or enemy within AoE of the healing rock. blowing up the rock will cause all saplings to do their action.. or using an ability that causes your rock to trigger all nearby saplings etc.."

**Oathtree:** "i LOVE This one.. a spender that turns 5 saplings into a treant that fights with you and will smart heal the lowest health teammate, bleed the lowest health enemy, and inturrupts 1 casting enemy that casts while the tree is up. on a 3 second cd."

**Enemies can't target saplings:** "love it"

**Saplings follow you:** "love it.. will saplings attached to enemies come back as well? or do we put the saplings on a rolling timer where each sapling lasts 15 or so seconds before disappearing but you always have 3 baseline. 1 of each. but if you spend all of them they come back 1 at a time in a random order.. im thinking of the imps in demonology guilds in world of warcraft where you have 2 imps but a 3rd imp spawns and despawns on a cyclical timer kinda thing."

**Build-up from playing well:** "yes! can we try to style the red AoEs a little bit so they dont look like out of place as giant red glowing boxes? can we styleize them a little?"

**Between pulls** (first draft: 30 seconds instead of 10): "this will be class dependent. saplings stay X seconds, charges come back to caster max of 3 etc.."

**What the other abilities do with charges or saplings:** "need to brain storm this!"

**A sixth sapling replaces the oldest:** "replacing the oldest yeah."

**Saplings walk with you, or stay where you plant them:** "walk with"

**Do friends see a Stormcaller's charges:** "yeah they can see them as debuffs on their health bar"

**Should the Seer keep a melee side:** "seer could have some melee but im thinking all melee abilitiies should be either Stomps, or charges, since she is a deer. and the stomp should grow plants or something and interact with the buildables etc."
