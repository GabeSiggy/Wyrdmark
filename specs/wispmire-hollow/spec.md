# Dungeon 2 spec: Wispmire Hollow

Draft, 2026-12-18. Merged 2026-12-19, and Gabriel asked to start building it (WT1 first) before Saltgrave's hand playtest. \[Guess\] marks a call made without Gabriel. Gabriel picked this concept over a fire forge and a frozen hall on 2026-12-18.

**Status, 2026-12-26:** the enemies, the Lost Wake and all three boss fights are built (WT3 to WT8), for 1 to 5 players. What the build decided where this spec was silent is under "How it was built". Feats, the Orange and Cyan items and the enchants (WT9) are not built. Nobody has played it by hand yet (WT10).

**Proposal, 2027-01-02:** an open map with any boss first, in place of the one straight route, and new bosses. A rough version can be walked: [layout.md](layout.md), [bosses.md](bosses.md). This page still describes the dungeon behind the portal.

## Overview

Wispmire Hollow is a Celtic fairy mound (a *sídhe*, the hills where the fair folk live in Irish myth) that sank into a peat bog. It is foggy, dark and full of false lights. 3 bosses, about 25 minutes per clear \[Guess\], built for 1 to 5 players, Normal and Hard, like Saltgrave.

**Pitch.** The Hollow Court once traded light for names: lost travellers got a wisp to guide them home, and the Court kept their names in Ogham on the mound's stones. When the Court's queen broke a bargain, the bog swallowed the hill. Now the wisps lead travellers into the mire on purpose, the drowned come back as peat-tanned bog bodies, and the queen sits under the hill weaving glamours (fairy illusions) out of stolen names. Players follow the one true light down through the fog to her court.

**Why this dungeon exists: it flips Saltgrave.** Saltgrave rewards the ranged lightning caster who pulls enemies into water. Wispmire rewards players who fight up close and read the ground.

| Who | In Saltgrave | In Wispmire |
| --- | --- | --- |
| Ranged and aimed builds | Free to shoot from anywhere | Fog hides anything past 15m, and some enemies punish long-range hits |
| Melee and hybrid loadouts | Fine | Shine: everything happens up close |
| Stormcaller lightning | Chains through Soaked enemies everywhere | Peat grounds lightning; chains only work on stone |
| Earth, Ogham Seer stones | Normal | Stones planted on peat take root and last longer |
| Barrow Knight | Normal | Rot Field on peat lingers longer; melee range is the safest place to be |
| Fire (Phoenix rune, future fire classes) | Doused by water | Burns away fog, but sets peat smouldering under your feet |

**Goals**

- Make the melee and hybrid loadouts (classes spec, "Ability loadouts", PR #2) feel like a real choice, not a curiosity.
- Some classes shine here and some struggle, and that is the point (class identity spec, I12). Every class can still clear it solo, maybe slower.
- Reuse Saltgrave's systems (party-size variants, feats, Wyrd luck, loot rules) so this is mostly new content, not new code.

**In scope:** one route, Normal and Hard, 4 enemy families, 3 bosses, one optional event, 8 feats, a full themed loot table.

**Out of scope:** alternate routes by party size, a fire class (this spec only prepares the hooks for one).

## Setting and route

A sunken path from the bog's edge, down through the mound's broken halls, to the queen's court at the heart of the hill. Celtic flavour throughout: Ogham stones, bog bodies, torcs (twisted metal neck rings), hawthorn and fairy rings. At the bog's edge lies a ruined ferry landing. The court's ferrymen once rowed lost travellers to the mound from here, and they drowned under their own boats \[Guess\].

1. **The Mirefoot (entrance).** Open bog with peat banks, black pools and stone causeways. 2 packs teach fog and grounding. Fog: Light.
2. **Old Lanthorn the Wisp-Herder (boss 1).** A ring of standing stones half-sunk in the mire.
3. **The Turf-Cutters' Trench.** A deep cut through peat, lined with half-dug bog bodies. 3 packs. Fog: Heavy.
4. **The Fairy Ring (optional event).** A ring of mushrooms and hawthorn in a clearing where the fog parts. See The Lost Wake below.
5. **Fiachra the Peat King (boss 2).** A drowned sacrifice-king, raised from the peat in his own burial pool.
6. **The Glamoured Halls.** The mound's inside: corridors that look longer or shorter than they are. 2 packs. Fog: Heavy, with glamour.
7. **Síofra, Queen of the Hollow (boss 3).** The court under the hill. Three phases, ending when the mound cracks open and the fog finally lifts.

After the final boss, a hub portal and the cosmetic loot chest appear, as in Saltgrave.

## The bog: fog, peat and wisps

Wispmire's signature is three rules that run in every area. They replace Saltgrave's tide.

**Fog**

- Areas have a fog level: Light (sight 25m), Heavy (sight 15m) or Glamour (15m, and some enemies look like something else) \[Guess\].
- Tab target and reticle lock only work on enemies inside sight range. Aimed projectiles still fly past it, but you cannot see what is out there.
- Enemies outside sight range show only a faint glow if they carry light (wisps, lanterns). Everything else is invisible.
- **Clear patches:** standing stones, lit braziers and the true wisp's light push the fog back in a small circle. Fighting inside a clear patch is safer for ranged players.

**Peat**

- The floor is peat (soft, dark ground), bog pools (water) or stone (causeways, standing stones, the mound's floor).
- **Grounded:** anything standing on peat is Grounded. Lightning that hits a Grounded target does not arc or chain from it, and does not arc or chain to it. Lightning still deals its normal damage. On stone, lightning works exactly as in Saltgrave.
- **Bog pools** Soak like Saltgrave's water (2s to gain Soaked). A Soaked enemy standing in a pool sitting in peat is still Grounded \[Guess\], so the Stormcaller's best move is to pull enemies onto stone, then Drench them.
- **Taking root:** an Ogham Seer stone planted on peat lasts 4s longer \[Guess\]. A Barrow Knight Rot Field on peat lasts 3s longer \[Guess\]. Earth damage against Grounded targets is +10% \[Guess\].
- **Mire Grip:** a player who stands still on peat for 4s starts sinking: -30% movement speed until they move 3m \[Guess\]. Healers and turret casters must keep shuffling.

**Fire (for the Phoenix rune now and fire classes later)**

- Fire damage burns away fog in a 6m circle around the target for 8s, making a temporary clear patch.
- If the target stands on peat, the peat starts **Smouldering** for 8s: a 4m patch that burns anyone standing in it, players and enemies alike \[Guess\]. Smouldering peat also adds Burning stacks to players standing in it, which a Phoenix build can use on purpose.
- Bog pools douse fire, as in Saltgrave (D25): becoming Soaked still removes Burning.

**Wisps**

- Glowing lights drift through the fog. Most are **false wisps**: following or touching one pulls the player toward the nearest deep pool. One **true wisp** per area leads the safe way forward, and it is slightly warmer in colour \[Guess: colour cue plus a soft chime for colour-blind players\].

**Party-size scaling** works exactly like Saltgrave (same table, same lock-in rules, same Lone Path class buffs), so no new code. The bog adds one group rule: players more than 15m apart lose sight of each other's name plates in Heavy fog, so groups naturally stay together \[Guess\].

| Party size | Enemy health | Enemy damage | Trash pack size | Notes |
| --- | --- | --- | --- | --- |
| 1 | 100% | 100% | 2 to 3 | Solo boss variants |
| 2 | 175% \[Guess\] | 110% \[Guess\] | 3 to 4 | Duo variants |
| 3 | 250% \[Guess\] | 120% \[Guess\] | 4 to 5 | Trio variants |
| 4 | As Saltgrave | As Saltgrave | 5 to 6 \[Guess\] | Trio variants, a little wider |
| 5 | As Saltgrave | As Saltgrave | 6 to 7 \[Guess\] | The largest variants |

**Hard mode** follows Saltgrave: +40% enemy health, +25% enemy damage, +5 item level, rarity one step up, Cyan only on Hard, Hard clears count toward the lowest-slot streak. Wispmire's Hard extra: fog is one step thicker everywhere (Light becomes Heavy, Heavy sight drops to 10m) \[Guess\].

## Trash packs

Four families, 9 enemy types, 7 packs (2 + 3 + 2, as the route says). Every trash kill keeps the gearing spec's very strong enchant recipe chance.

| Enemy | Family | Where | Role | Key ability | What players do |
| --- | --- | --- | --- | --- | --- |
| Peat Thrall | Bog dead (peat-tanned drowned) | Mirefoot, Trench | Melee | Drag Under: grabs a player and roots them in Mire Grip for 3s | Kill it fast; allies hitting it frees the target |
| Bog Keener | Bog dead | Trench | Caster | Drowning Wail (interruptible): everyone within 10m is pulled 5m toward the nearest pool | Interrupt it, or fight away from pools |
| Turf-Cutter | Bog dead | Trench | Elite | Slean Swing: cuts a trench line in front; the line becomes a bog pool for 20s | Don't stand in the line; Stormcaller can use the new pool |
| Will-o'-Wisp | Wisps | Mirefoot, Halls | Lure | False Light: a player who touches it is pulled 8m toward deep water | Only visible as a glow; kill it with an aimed ability before it reaches you |
| Wisp Swarm | Wisps | Mirefoot | Swarm | Dazzle: blinds players in a cone (sight drops to 5m for 3s) | AoE them; face away from the swarm when it flares |
| Hollow Courtier | Hollow Court (fair folk) | Halls | Caster | Glamour (interruptible): makes one enemy look like an ally for 6s | Interrupt; a glamoured enemy flickers when hit |
| Thornknight | Hollow Court | Trench, Halls | Elite | Briar Ward: reflects 50% of damage dealt from more than 8m away \[Guess\] | Fight it in melee; ranged players switch targets |
| Changeling | Hollow Court | Halls | Mimic | Takes the shape of the last player who hit it and copies their last-used ability | Hit it with weak abilities; save spenders |
| Drowned Ferryman \[Guess\] (id `drowned_rower`) | Ferrymen of the Hollow Court, drowned | Mirefoot | Ranged | Oar Throw: knockback into peat | Stand with your back to stone, not pools |

**The Lost Wake (optional event, the Fairy Ring).** A funeral wake for the bog's lost. A true wisp appears and drifts across the clearing; false wisps copy it. Follow the true wisp for 30s while bog dead climb out to stop you. Touching a false wisp spawns an extra Peat Thrall; a second mistake ends the event (same rule as Stonecircle). Success grants **Lanternlight** for boss 3: +5m sight range and Glamour shows the real Síofra \[Guess\]. Solo: 1 true wisp. Duo: 2 true wisps at once, one per player. Trio: 2 true wisps, and the third player escorts a lantern-bearer who must not take 3 hits. Four players: like a trio. Five: 3 true wisps and the lantern-bearer \[Guess\]. Lanternlight survives a wipe.

## Bosses

Target kill times on Normal at BiS: 2.5, 3 and 5 minutes solo \[Guess\], matching Saltgrave.

### Boss 1: Old Lanthorn the Wisp-Herder

A tall, stilt-legged fairy shepherd with a lantern for a head, who herds wisps the way a shepherd herds sheep. He teaches fog, false lights and Grounded. His ring of standing stones is half stone, half peat.

| Ability | Timing | What it does | Counter |
| --- | --- | --- | --- |
| Crook Sweep | Every 12s | Frontal sweep that knocks players onto the nearest peat | Tank faces him toward stone; others stand behind |
| Snuff | Every 30s | Puts out his lantern head: the whole arena goes to 5m sight for 6s, and he steps into the fog | Stay near the standing stones (clear patches); melee players can follow his footsteps |
| False Lights | After each Snuff | 3 lanterns glow in the fog; only one is him. Hitting a false one makes it burst and Dazzle | Find the real one: it casts a shadow, false ones don't \[Guess\] |
| Herd | Every 25s | Sends 4 wisps drifting across the ring; each one that touches a player pulls them toward a pool | Kill them with aimed abilities or sidestep |
| Mire Ring | Below 30% | The stones sink one by one (one every 10s); fewer stones means fewer clear patches and less stone for lightning | Burn him before the stones are gone |

| Party size | Variant |
| --- | --- |
| 1 | 3 False Lights. 4 stones at the start. |
| 2 | **Lantern Leash**: after Snuff, one player gets his lantern-light on them and is the only clear patch. The other must stay within 6m of them for 6s or be Dazzled. |
| 3 | Lantern Leash, plus 4 False Lights, and the false ones must each be hit once by an aimed ability within 6s or they explode \[Guess\]. |
| 4 | Like a trio, with 5 False Lights and 5 herded wisps. The leash is 7m \[Guess\]. |
| 5 | Like a trio, with 5 False Lights and 6 herded wisps. The leash is 8m \[Guess\]. |

### Boss 2: Fiachra the Peat King

A king sacrificed to the bog centuries ago, his skin tanned dark by the peat, a twisted gold torc still around his neck. In the old stories, bog kings were killed three ways at once, and Fiachra brings that back as his main mechanic. He is fully Grounded, so lightning does not chain off him, and he punishes players who stand still.

| Ability | Timing | What it does | Counter |
| --- | --- | --- | --- |
| Turf Slam | Every 15s | Heavy hit on his target; the ground around them becomes peat if it wasn't already | Tank defensives; solo, sidestep the telegraph |
| Torc Throw | Every 20s | Throws his torc in a line; it returns along the same line 2s later | Dodge it twice |
| Threefold Death | Every 35s | Marks a player with three curses at once, each cleared a different way within 8s: **Cord** (strangling: dash or be freed by an ally's hit on the cord), **Blow** (a heavy hit: use a defensive or shield), **Drowning** (step out of the bog pool that forms under you) | Clear all three. Any curse left when the timer ends deals heavy damage |
| Bog Rise | 70% and 40% | 2 Peat Thralls climb from his pool | Tank picks them up; AoE them down |
| Burial Pool | Below 25% | His pool spreads: more of the arena becomes bog pool, so Soaked comes easily, but most of it sits on peat | Pull him onto the stone stair at the arena edge for a last burst (he takes 15% more damage there \[Guess\]) |

**The stone stair.** One edge of the arena is a stone stair. If the tank holds Fiachra on it, he is not Grounded and lightning chains again, but his Turf Slam hits 25% harder there \[Guess\]. This is the fight's main choice: safer on peat, faster on stone.

| Party size | Variant |
| --- | --- |
| 1 | Threefold Death gives Cord and Drowning only; Blow is added on Hard. |
| 2 | All three curses. **Shared Fate**: every other Threefold Death splits the curses between both players, who must each clear their part. |
| 3 | All three curses on one player, and the other two must free the Cord. Bog Rise brings 3 bog dead, one of them a Turf-Cutter. |
| 4 | Like a trio, and a second player gets a Cord at the same time \[Guess\]. |
| 5 | Two players get all three curses, and Bog Rise brings 3 Thralls and a Turf-Cutter \[Guess\]. |

### Boss 3: Síofra, Queen of the Hollow

The fairy queen whose broken bargain sank the hill. She fights with glamour, stolen names and copies of the players themselves. The fight gets darker, then breaks open: phase 3 lifts the fog, so ranged players finally get their moment.

**Fair Bargain (all phases).** Every 45s \[Guess\] she offers each player a bargain (a prompt with Accept and Refuse). Accept: +30% damage for 15s, but she takes one of your slotted abilities, chosen at random, and it is locked for 15s. Refuse: nothing happens. This tests how well a player knows their own loadout: which abilities can they live without?

**Phase 1, The Court (100% to 65%).**

- **Glamour Step** (every 20s): she blinks to a new spot and leaves a glamoured copy that casts fake spells. The copy flickers when hit.
- **Name Thief** (every 25s): steals a player's name plate. For 8s allies cannot target that player with targeted heals; aimed heals still work \[Guess\].
- **Thorn Court** (at 85%): 2 Thornknights join. They reflect damage from range, so ranged players switch to the queen.

**Phase 2, Under the Hill (65% to 30%).**

- The court sinks. Fog closes to 8m sight. The only clear patches come from wisp lanterns that players carry (run over one to pick it up, 20s, then it burns out).
- **Changelings** (every 30s): one Changeling per player steps out of the fog, each wearing that player's shape and using that player's slotted abilities \[Guess: up to 4 of them\]. Killing yours is easiest for you, because you know what it will do.
- Lanterns drop onto peat, so the floor keeps shifting from safe to Mire Grip.

**Phase 3, The Mound Breaks (30% to 0%).**

- The hill cracks open and moonlight floods in. All fog is gone; sight is unlimited and every floor tile turns to stone, so lightning chains freely.
- Síofra stops hiding and burns her stolen names: every 10s a **Name Burst** circle she must be interrupted out of, or the group takes heavy damage.
- **Broken Bargain** soft enrage: if she is not dead 90s after phase 3 starts \[Guess\], every Fair Bargain is forced on and costs two abilities instead of one, until she dies or the party wipes.

| Party size | Variant |
| --- | --- |
| 1 | One Changeling (you). Name Thief is off (no allies to heal you). Name Burst is a telegraphed circle you can step out of instead of interrupting. |
| 2 | Two Changelings, each copying the other player instead of their owner \[Guess\], so you fight your friend's kit. Name Thief on. |
| 3 | Three Changelings, plus a fourth copying the tank, every second wave. Name Burst must be interrupted twice in a row by two different players. |
| 4 and 5 | Like a trio, with one Changeling per player and more lanterns \[Guess\]. |

On death the fog drains out of the mound, and the Ogham stones show the names she stole. Her defeat line \[Guess\]: "Take them, then. They were never mine."

## Feats

Same rules as Saltgrave: +1.25 points per feat this run (8 feats = +10), +0.05 points per clear forever, only on super rare recipes not yet won, never on the Orange chase item.

| Feat | Where | Goal | Hardest at |
| --- | --- | --- | --- |
| True Light | Whole dungeon | Never touch a false wisp (trash, event or boss) | Trio (more wisps) |
| Steady Light | Old Lanthorn | Never hit a False Light | Trio |
| Unsunk | Old Lanthorn | Kill him before Mire Ring sinks a second stone | Solo (least damage) |
| Lost Wake Found | Fairy Ring | Finish the Lost Wake with no mistakes | Trio |
| Threefold Spared | Fiachra | Clear every curse of every Threefold Death | Trio (one player gets all three) |
| Stone Stair | Fiachra | Kill him while he stands on the stone stair | Any (he hits harder there) |
| No Bargains | Síofra | Refuse every Fair Bargain | Any (the fight is slower) |
| Know Thyself | Síofra | Every player kills their own Changeling first, every wave | Duo and trio |

## Loot table

Same rules as Saltgrave: personal loot (gear 70%, materials 20%, both 10%), one rare best-in-slot recipe per class per boss on a 5% group roll, drops filtered to your class. Slots are split differently from Saltgrave so the two dungeons feel different to farm \[Guess\].

| Boss | Slots | Items | Rarity odds on Normal |
| --- | --- | --- | --- |
| Old Lanthorn | Shoulders, Hands, Feet | Wisplight Mantle, Lanthorn Grips, Mirestrider Boots | Green 50%, Blue 50% \[Guess\] |
| Fiachra | Waist, Legs, Weapon | Torc-Bound Girdle, Peat-Tanned Leggings, Bog King's Weapon (greatsword, sling or staff by class) | Blue 70%, Purple 30% \[Guess\] |
| Síofra | Head, Chest, Weapon | Glamour-Veil Circlet, Hollow Court Hauberk, Queen's Bargain Weapon | Blue 50%, Purple 48%, Orange 2% |
| Trash | Any slot | Unnamed bog and fair-folk gear | White 70%, Green 30%; 5% chance per pack \[Guess\] |

**Chase item (Orange): the Changeling's Mantle.** Chest slot, from Síofra only, 2% of her gear drops. Every 30s \[Guess\], a shadow copy of you appears for 1s and repeats your next ability at 40% power. It works with every class and every loadout, so it is a chase for everyone, not only in Wispmire.

**Cyan, class-specific (Hard only, 0.1% of Síofra's gear drops).** Each one takes a bit of the bog's rules home with you.

| Class | Item | Effect |
| --- | --- | --- |
| Barrow Knight | Fiachra's Torc-Blade | A Triad of Grave Verdict drags every enemy within 8m 4m toward you, as if they sank into peat |
| Ogham Seer | The Rootbound Sling | Every Ogham Stone you raise takes root as if planted on peat (+4s), in any dungeon |
| Stormcaller | Will-o'-the-Storm | Every 5th Lightning Bolt releases a storm wisp that orbits you for 10s and zaps the nearest enemy, chaining as if the target were Soaked |

**Rare best-in-slot enchant recipes (group roll)** \[Guess on all names\]

| Boss | Barrow Knight | Ogham Seer | Stormcaller |
| --- | --- | --- | --- |
| Old Lanthorn | Enchant Shoulders: Herder's Crook | Enchant Feet: Mirestride | Enchant Hands: Wispcatcher |
| Fiachra | Enchant Legs: Threefold Ward | Enchant Waist: Peat-Root | Enchant Weapon: Unearthed Spark |
| Síofra | Enchant Chest: Bargain-Breaker | Enchant Head: True Name | Enchant Chest: Moonbreak |

**Enchant set: Mirelight** (vendor and trash recipes, any 4 slots \[Guess\]). 2 pieces: +5% damage and healing to targets within 10m. 4 pieces: standing still for 2s makes you Rooted, -10% damage taken until you move, and you are immune to Mire Grip. This set helps the close-range builds Wispmire rewards, and a little everywhere else.

**Dungeon material: Wisp-Amber**, glowing resin preserved in the peat. Wispmire's enchants need it, plus the shared materials, per the "each dungeon has its own material" decision.

**Rune stones.** Bosses favour two rune types each: Lanthorn Haste and Crit, Fiachra Earth and Stamina, Síofra Mastery and Fire \[Guess\]. Fire runes come mostly from here, so fire builds have a home dungeon.

## Requirements

IDs start with W (Wispmire) to stay apart from Saltgrave (D), gearing (R) and classes (C).

**Bog rules**

- **W1 Fog sight.** GIVEN an area with fog level Light, Heavy or Glamour, WHEN a player tries to tab target or reticle lock an enemy, THEN it only locks if the enemy is inside that fog level's sight range (25m, 15m, 15m).
- **W2 Clear patches.** GIVEN a standing stone, lit brazier, true wisp or carried lantern, WHEN a player is inside its radius, THEN fog does not limit their sight.
- **W3 Grounded.** GIVEN a player or enemy standing on peat, WHEN lightning hits it or hits a target near it, THEN no arc or chain starts from it or jumps to it; the hit itself deals normal damage.
- **W4 Taking root.** GIVEN an Ogham Stone or Rot Field placed on peat, WHEN it is created, THEN its duration gets the data file's peat bonus.
- **W5 Mire Grip.** GIVEN a player stands still on peat for 4s, WHEN the check runs, THEN they are slowed until they move 3m.
- **W6 Fire burns fog.** GIVEN fire damage hits a target, WHEN it lands, THEN fog clears around the target for 8s; if the target is on peat, a Smouldering patch appears that damages and adds Burning to anyone in it.
- **W7 False wisps.** GIVEN a player touches a false wisp, WHEN it happens, THEN they are pulled toward the nearest deep pool.

**Bosses**

- **W8 False Lights.** GIVEN Old Lanthorn casts Snuff, WHEN it ends, THEN he hides among N lanterns (variant) and hitting a false one makes it burst and Dazzle.
- **W9 Lantern Leash.** GIVEN a party of 2 or more, WHEN Snuff ends, THEN one player carries the only clear patch and allies who stay farther away than the leash are Dazzled.
- **W10 Threefold Death.** GIVEN a player marked with Threefold Death, WHEN 8s pass, THEN each curse not cleared by its own counter (dash or ally hit for Cord, defensive for Blow, leaving the pool for Drowning) deals its damage.
- **W11 Stone stair.** GIVEN Fiachra stands on the stone stair, WHEN anything checks Grounded, THEN he is not Grounded and his Turf Slam uses the stair damage bonus.
- **W12 Fair Bargain.** GIVEN Síofra offers a bargain, WHEN a player accepts, THEN they gain the damage buff and one random slotted ability is locked for the same time; WHEN they refuse, nothing changes.
- **W13 Changelings.** GIVEN phase 2, WHEN a Changeling wave spawns, THEN each Changeling copies the variant's chosen player's look and slotted abilities.
- **W14 The mound breaks.** GIVEN Síofra reaches 30%, WHEN phase 3 starts, THEN all fog is removed and every floor tile in the arena counts as stone.
- **W15 Solo safety.** GIVEN a solo player, WHEN a Fair Bargain locks an ability, THEN it never locks their movement ability (they need it to step out of Name Burst), and a death reversed by a life-saving proc never fails the encounter.

**Event, feats and loot**

- **W16 The Lost Wake.** GIVEN the event is running, WHEN players follow the true wisp(s) for 30s with at most one mistake, THEN everyone gains Lanternlight for Síofra; it survives a wipe.
- **W17 Feats.** GIVEN any of the 8 feats, WHEN it is completed or broken, THEN it follows Saltgrave's D15 and D16 rules.
- **W18 Loot.** GIVEN a Wispmire boss dies, WHEN loot rolls, THEN it uses this spec's slots, odds, Orange, Cyan, recipes, Wisp-Amber and rune stone weighting, through the same loot roller as Saltgrave (D17 to D19).

## How it was built (2026-12-26)

Everything here was decided while building, so all of it is \[Guess\], except the boss warnings.

**Boss warnings.** Gabriel's rule (2026-12-26): a boss attack only gets a shape on the ground where that makes sense, so players have to learn the boss. Cast bars stay. Gabriel picked the list below on the same day: a swing from the boss's own body, with a clear wind-up, has no shape. One that lands on a random player or far away keeps it.

| Boss | No shape on the ground | Keeps its shape |
| --- | --- | --- |
| Old Lanthorn | Crook Sweep | none |
| Fiachra | none | Turf Slam, Torc Throw and its way back |
| Síofra | Name Burst (solo) | none |

To change one, edit the `hidden_warnings` list in that boss's file in `data/dungeons/wispmire/bosses/`. Trash enemies keep their shapes.

**Old Lanthorn**

- You are Dazzled after 2s in total outside the leash, not the moment you step out.

**Fiachra**

- Any shield or defensive clears the Blow.
- One or two players can dash out of their own Cord. With three or more, a friend has to cut it.
- He takes 15% more damage on the stair in the whole fight, not only during Burial Pool. The stair never turns to peat.

**Síofra**

- You accept a bargain with the interact key and refuse it with the rest key. An offer you ignore for 8s counts as refused.
- During Broken Bargain a forced bargain comes every 20s.
- Changelings don't run the class bot. They turn the abilities on your bar into enemy moves, because an enemy can't cast player spells fairly.

**Not in yet**

- Fire burning away fog and Smouldering peat (WT2, W6).
- Feats, the Changeling's Mantle, the three Cyan items and the Mirelight enchants (WT9). Bosses drop their normal gear, Wisp-Amber and one recipe each.
- The lantern-bearer in the Lost Wake has a plain stand-in body.
- The hub portal opens the Normal dungeon. There is no portal for Wispmire at a Mark (the harder levels) yet.

## Design and data model (Godot)

Wispmire should need very little new code. It reuses Saltgrave's DungeonRun, Pack, EncounterDirector, BossAbility, Interactable, FeatTracker and LootRoller. What is new:

| Part | Job |
| --- | --- |
| BogController | Replaces TideController here: fog level per area, peat, pool and stone floor tags, Grounded checks, Mire Grip, wisps |
| FogArea | Limits sight and target lock per area; clear patches subtract from it. Uses Godot's built-in volumetric fog off, simple distance fog on, to stay laptop friendly. (Named FogArea because Godot already has a node called FogVolume.) |
| Ground tag | Each floor mesh is tagged peat, pool or stone, so Grounded is one lookup |
| Changeling | An enemy that wears a player's look and turns the abilities on that player's bar into enemy moves (`MirrorMove`) |

The Grounded check goes into the Stormcaller's existing arc and chain code as one more condition, so Saltgrave keeps working unchanged.

**Data files:** `data/dungeons/wispmire/dungeon.tres` (areas, fog levels, scaling, Hard extras), `enemies/*.tres`, `packs/*.tres`, `bosses/<boss>.tres` with `variants` by party size, `feats.tres`, `loot.tres`, and `bog.tres` for every bog number (sight ranges, peat bonuses, Mire Grip timing, Smouldering damage).

## Tasks

Gabriel asked to start on 2026-12-19, before Saltgrave's hand playtest. Order:

1. **WT1** BogController, ground tags and FogArea in a test room; Grounded in the lightning code. (W1 to W5) *Built: the Bog Yard, `scripts/dungeon/bog/`, `data/dungeons/wispmire/bog.tres`.*
2. **WT2** Fire burning fog and Smouldering peat, tested with the Phoenix rune's Burning. (W6)
3. **WT3** Greybox the Mirefoot and Old Lanthorn; wisps and Will-o'-Wisps; Lanthorn solo. (W7, W8) *Built.*
4. **WT4** Lanthorn duo and trio. (W9) *Built.*
5. **WT5** Trench, Fairy Ring and the Lost Wake; bog dead and Thornknight. (W16) *Built.*
6. **WT6** Fiachra with Threefold Death, the stone stair and all variants. (W10, W11) *Built.*
7. **WT7** Glamoured Halls; Courtier, Changeling enemy. (W13) *Built.*
8. **WT8** Síofra's three phases, Fair Bargain, all variants. (W12 to W15) *Built.*
9. **WT9** Feats and loot data. (W17, W18)
10. **WT10** Playtests solo with each class, then duo and trio; tune `bog.tres` and the \[Guess\] values.

**Scenery (Dec 25, 2026):** the route is `scenes/wispmire_hollow.tscn` (environment-art spec, E15). The fights stand in it since 2026-12-26.

## Open questions

- [ ] Does fog limiting target lock feel fun, or just annoying? A playtest of WT1 should answer this before anything else is built.
- [ ] Fog never got its hand playtest before the fights were built. Does it feel right in a real fight?
- [ ] Is Fair Bargain locking a random ability too punishing? Option: the player picks which ability to give up.
- [ ] Should Changelings in a duo copy your friend (current guess) or yourself?
- [ ] Grounded: should a Soaked enemy in a bog pool still be Grounded (current guess), or should pools conduct?
- [ ] Name check: Wispmire Hollow, Old Lanthorn, Fiachra, Síofra, Wisp-Amber, Mirelight. Keep or rename?
- [ ] Does this dungeon come second, or should a fire class arrive first so the Smouldering peat has a real user?
