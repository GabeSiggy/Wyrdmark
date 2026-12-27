# Open zone spec: Cairnmoor

Draft, 2026-12-20. \[Guess\] marks a call made without Gabriel. Requirement IDs start with **Z** (zone) so they stay apart from the other specs (C, D, R, W, V).

## Overview

Cairnmoor is one small open zone between the hub town and the dungeons. It is a windswept heath on the sea cliffs, dotted with old rune cairns (piles of carved stones that mark graves and roads). You cross it to reach Saltgrave Barrow, and while you're there, things happen: wreckers attack a shepherd's hut, the old waystones need carving, and a storm beast walks out of the rain.

**What it borrows and from where**

- **Guild Wars 2 dynamic events.** Events start on their own. Anyone nearby joins just by being there and helping: no invites, no quest giver. An event's ending (success or failure) starts the next event, so the zone tells a little story that changes each visit. Rewards depend on how much you helped (Gold, Silver or Bronze).
- **Fellowship's Adventure mode** (an open zone with boss events for a small group): this is our version of that.

**Goals**

- Something fun to do between dungeon runs, solo or with 1 to 2 friends, in short bites (2 to 5 minutes per event).
- Show off the "environment favours builds" rule in a place where you can choose when and where to fight.
- Reuse what exists (enemies, packs, Soaked, the bag) so it's mostly new content, not new systems.

**In scope:** one zone, 3 events plus one failure branch, a weather cycle, cairn shelters, participation rewards, an event tracker on screen, portals to Saltgrave and back.

**Out of scope:** questing, NPC dialogue, gathering, a map screen, more zones, events that span several zones, world bosses for 10+ players. Online co-op itself is its own feature (another spec); this spec only makes sure events are ready for it.

## The place

About 120m across. The road from the hub comes in from the south. \[Guess: layout\] How it looks: `specs/environment-art/spec.md` E25 and E26, drawn by `scripts/scenery/cairnmoor_scenery.gd`.

| Spot | Where | What's there |
| --- | --- | --- |
| Hubward Road | South edge | Where you arrive. A portal back to the hub town, Runewick. Respawn point. |
| The Shieling | Centre | A shepherd's summer hut with a turf roof. Event 1 happens here. |
| Wreck Point | East cliff edge | The wreckers' beached boat (event 1 success branch) and the Saltgrave Barrow portals (Normal and your picked Mark). |
| Waystone Ridge | West | Three rune cairns on a low ridge (event 2) and a small tarn (a mountain pond). |
| The Open Heath | North | Wide open heather. The Storm Aurochs (event 3) roams here. |

A couple of idle packs of moor wolves sit between spots, so the walk isn't empty.

## Environment: squalls and cairns

The design rule says every place should favour some builds and hinder others. Cairnmoor does it with weather and shelter, and the player chooses where to fight.

**Squalls (weather cycle)**

- The weather loops: **Clear** for 90s, then a **Squall** (driving rain) for 30s \[Guess\].
- During a squall, anyone in the open, players and enemies alike, becomes **Soaked** (the same debuff as standing in Saltgrave's water).
- So: lightning chains everywhere in a squall, Soaked players take more enemy lightning damage, and rain douses fire (D25 from the Saltgrave spec).

**Cairns (shelter and stone)**

- Each rune cairn has a ring around it (6m \[Guess\]). Inside the ring you're sheltered: the squall never Soaks you there. The Shieling's roof shelters the same way.
- Cairns are stone and old graves. A ground effect (Ogham Seer's Ogham Stones, Barrow Knight's Rot Field) placed inside a cairn ring lasts 50% longer \[Guess\].

**Who it favours**

| Build | Clear weather | Squall |
| --- | --- | --- |
| Stormcaller (lightning) | Hindered: almost no water, so few chains unless you drag enemies to the tarn | Favoured: every enemy in the open is Soaked; fight out on the heath |
| Ogham Seer, Barrow Knight (stone, ground effects) | Favoured at cairns: stones and Rot Fields last longer | Still favoured at cairns, and dry there |
| Fire (Phoenix rune, future fire classes) | Favoured: dry heather (hook only, nothing burns yet) | Hindered: rain douses fire stacks |

In a group this makes a fun tug-of-war: the Stormcaller wants to pull out into the rain, the Knight and Seer want to hold the cairn.

## Dynamic events

Every event has a **radius**. You take part by being inside it while it runs. The event's banner shows on screen when you're close. Events never fail because a player died; they fail only by their own rule (a timer running out or the hut burning).

**Event 1: Raiders at the Shieling (defend)**

- Starts on its own a short time after you arrive, then again after a cooldown.
- Ebbwalker raiders from the coast attack the Shieling in waves. Defend the hut (it has its own health) until the waves end.
- Success: starts **Drive Them to the Sea**: their captain waits at the beached longboat at Wreck Point. Kill him.
- Failure (hut burns): starts **Retake the Shieling**: the raiders hold the hut. Kill them all.
- Either branch ends the chain; after a cooldown the raid comes again.

**Event 2: Carve the Waystones (capture)**

- The three cairns on Waystone Ridge have faded. Stand in a cairn's ring to carve it fresh. Barrow wights claw up out of the cairns to stop you.
- Carving fills faster with more players inside and pauses while an enemy is in the ring (it's contested).
- Success: all three carved before the timer. Everyone who helped gets **Waystone Stride**: +15% move speed out of combat while in Cairnmoor for 10 minutes \[Guess\].
- Failure: the timer runs out. Try again after the cooldown.

**Event 3: The Storm Aurochs (champion)**

- When a squall begins and the event is ready, a Storm Aurochs (a huge wild ox crackling with lightning) and two calves stomp onto the Open Heath.
- It hits hard, bellows lightning at you (worse if you're Soaked) and its calves keep it company. Kill it before it wanders off (timer).
- Good place to test the squall: Stormcaller chains through the Soaked calves, Seer and Knight hold a cairn nearby and pull it there.

**Guesses** are listed as A180 to A189 in `docs/ASSUMPTIONS.md`.

**Scaling (built for 1 to 3 players).** Event enemies use the zone's own health and damage table by party size (lighter than a dungeon). Each extra player inside the event radius adds one more enemy to each wave.

**Participation rewards (GW2 style).** Your contribution is the damage you dealt to the event's enemies plus time spent on the objective (defending in the hut ring, carving). When the event ends:

| Tier | Needs | Reward \[Guess\] |
| --- | --- | --- |
| Gold | 60% or more of the top score | 6 Rune Dust, 1 Sigil Shard |
| Silver | 30% or more | 4 Rune Dust |
| Bronze | took part at all | 2 Rune Dust |

On a failure everyone gets one tier lower (Bronze gets nothing). Rewards go straight into your bag. Rune Dust and Sigil Shards are the shared materials from the gearing spec, so the zone is a slow, steady material source for enchanting later. Cairnmoor has no themed loot of its own (naming rule: only dungeons carry themed loot).

## Requirements

**Zone and travel**

- **Z1 Getting there.** GIVEN the player is in the hub (Runewick), WHEN they use the Cairnmoor portal, THEN Cairnmoor loads with them at the Hubward Road.
- **Z2 Portals out.** GIVEN the player is in Cairnmoor, WHEN they use a Saltgrave portal (Normal or your picked Mark) or the hub portal, THEN that place loads.
- **Z3 Death.** GIVEN the player dies in Cairnmoor, WHEN 3s pass, THEN they respawn at the Hubward Road, and any running event keeps running.
- **Z4 Zone scaling.** GIVEN Cairnmoor is loaded, WHEN an enemy spawns, THEN its health and damage use the zone's own table by party size (not the dungeon's, and never a Mark).

**Environment**

- **Z5 Weather cycle.** GIVEN the zone's weather timings, WHEN time passes, THEN the weather loops Clear then Squall, and the screen announces each squall.
- **Z6 Squall soaks the open.** GIVEN a squall, WHEN a player or enemy stands outside every shelter, THEN it becomes Soaked (which also douses fire, D25).
- **Z7 Shelter.** GIVEN a squall, WHEN a player or enemy stands inside a cairn ring or under the Shieling roof, THEN the squall does not Soak it.
- **Z8 Cairn stone.** GIVEN a ground effect (Ogham Stone, Rot Field or any later one) is placed inside a cairn ring, WHEN it appears, THEN its duration is 50% longer.

**Events**

- **Z9 Joining.** GIVEN an event is running, WHEN a player is inside its radius, THEN they are a participant and see the event banner with its objective and progress. No invite or button is needed.
- **Z10 Event chains.** GIVEN an event ends, WHEN it succeeded or failed, THEN its success or failure follow-up starts (if it has one); otherwise it goes on cooldown and starts again later.
- **Z11 Defend.** GIVEN Raiders at the Shieling is running, WHEN all waves are beaten while the hut still stands, THEN it succeeds; WHEN the hut's health hits 0, THEN it fails.
- **Z12 Capture.** GIVEN Carve the Waystones is running, WHEN players stand in a cairn ring with no enemy in it, THEN that cairn's carving fills, faster for each extra player; WHEN an enemy is in the ring, THEN it pauses; WHEN all cairns are carved before the timer, THEN it succeeds, otherwise it fails.
- **Z13 Champion.** GIVEN a squall starts and the Storm Aurochs event is ready, WHEN it starts, THEN the Aurochs and its calves spawn; killing the Aurochs before the timer succeeds, otherwise it leaves and the event fails.
- **Z14 Kill objective.** GIVEN a "kill them all" event (Drive Them to the Sea, Retake the Shieling), WHEN every event enemy is dead, THEN it succeeds; WHEN the timer runs out first, THEN it fails.
- **Z15 Scaling by participants.** GIVEN an event spawns a wave, WHEN more than one player is inside its radius, THEN each extra player adds one enemy to the wave (from the event's extras list).
- **Z16 Participation tiers.** GIVEN an event ends, WHEN rewards are given, THEN each participant gets Gold (60%+ of the top score), Silver (30%+) or Bronze (any), dropped one tier on failure, and the tier's materials go into their bag.
- **Z17 No death failure.** GIVEN a participant dies (including a death reversed by a life-saving proc), WHEN the event is running, THEN the event does not fail because of it.
- **Z18 Waystone Stride.** GIVEN Carve the Waystones succeeds, WHEN a participant is out of combat in Cairnmoor, THEN they move 15% faster for 10 minutes.

## Design (Godot)

All numbers live in data files. Pure logic has no scene nodes so it can be unit tested and, later, run by whoever hosts the co-op session.

| Part | Kind | Job |
| --- | --- | --- |
| `ZoneData` | Resource, `data/zones/cairnmoor/zone.tres` | Weather timings, shelter radius, cairn duration bonus, scaling table by party size, reward tiers, start delays |
| `ZoneEventData` | Resource, `data/zones/cairnmoor/events/*.tres` | One event: title, kind (defend, capture, champion, kill), radius, time limit, waves, enemies, extras, hut health, carve time, follow-ups, cooldown |
| `ZoneWeather` | Pure (RefCounted) | The Clear / Squall loop |
| `ZoneEventLogic` | Pure (RefCounted) | One running event: timer, progress, success or failure, participant scores and tiers |
| `ZoneRules` | Pure (static functions) | Shelter checks, tier picking, reward lists, wave size |
| `ZoneDirector` | Node | Owns the weather and every event site; starts events, applies squall Soaked, stretches ground effects in cairns, hands out rewards |
| `EventSite` | Node | One place in the world: spawns enemies, the hut or the cairn rings, feeds `ZoneEventLogic` |
| `EventTracker` | UI (CanvasLayer) | The banner for the nearest running event: title, objective, progress bar, your tier so far |

`Game` gets two small hooks: `go_to_zone()` and a scaling source so Cairnmoor's table replaces Saltgrave's while you're there (Z4). Portals get a `cairnmoor` destination. `hud.gd` is not changed: the tracker is its own UI layer. `player.gd` gets one 2-line hook: `slow_multiplier()` reads the Waystone Stride aura. Respawn works like the Training Yard.

**Co-op readiness.** Participants are party members within the radius (the co-op `party` group, or just you offline). Scores are keyed by each member's network peer id (1 offline). World logic only runs where `Net.is_authority()` is true (always offline). `ZoneEventLogic` is plain data, so the co-op host owns it and sends its state to friends about once a second (`ZoneDirector.net_state()`). When an event ends, each friend's own game shows the result and hands out their reward.

## Tasks

1. **ZT1** Spec (this file) and data files. (all)
2. **ZT2** `ZoneWeather`, `ZoneRules`, `ZoneEventLogic` with unit tests. (Z5, Z10 to Z18 logic)
3. **ZT3** Greybox Cairnmoor scene, portals, respawn, zone scaling. (Z1 to Z4)
4. **ZT4** `ZoneDirector`: squalls, shelter, cairn stone bonus. (Z5 to Z8)
5. **ZT5** Event sites for all four event kinds, chains, rewards, Waystone Stride, and the tracker UI. (Z9 to Z18)
6. **ZT6** Autotest `--autotest=moor` that plays through every event and checks the chain, rewards and weather.
7. **ZT7** Playtest: solo with each class, then a duo once co-op exists; tune `zone.tres` and the \[Guess\] values.

## Open questions

- [ ] Name check: Cairnmoor, the Shieling, Wreck Point, Waystone Ridge, the Storm Aurochs. Keep or rename?
- [ ] Should events also give a small chance at a rune stone, or stay materials only?
- [ ] Is a 90s clear / 30s squall loop the right rhythm, or should squalls be rarer and longer?
- [ ] Should the Barrow Knight get a zone favour of its own (right now it shares the cairn bonus with the Seer)?
- [ ] Should Waystone Stride later become real fast travel between the cairns (like GW2 waypoints)?
