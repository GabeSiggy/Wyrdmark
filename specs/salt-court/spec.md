# The Salt Court: Saltgrave as a mega dungeon

> Draft of 2026-12-26. All rooms, sizes and maps: [layout.md](layout.md). What can be played today is under "First playable version" below. When a part is built, it replaces the matching text in `specs/saltgrave-barrow/spec.md`. Until then that file holds for the game you can play.
>
> **[Guess]** marks a call made without Gabriel.

## What Gabriel asked for

- The straight line felt rigid, "with clear cut entry and exit". It needs length, sections, height, depth and more open ways (2026-12-26).
- Layout C, the city with the well below, but with the "ability to get lost" of layout B (2026-12-26).
- Then: "3 or 4 more bosses and using all 3". Start in the undercity for the first 2 or 3 bosses, "progress up to the streets of alleyways and a living city of drowned", then "the dam breaks and you have to retreat to higher ground to fight the final 2 bosses". Longer sessions, "more meaningful dungeons and much less linear progression", like WoW's mega dungeons.

## The run in one picture

| Part | Where | Bosses | You get lost because | It feels like |
| --- | --- | --- | --- | --- |
| 1. The Undercity | Drains under the city, on two levels | 2, in either order | Tunnels, dead ends, two levels | Dread. No sky, one glimpse of the king's well |
| 2. The Drowned City | Alleys, harbour, choir, toll yard | 3, in any order | A maze of streets | A place that is alive, and shouldn't be |
| 3. The Dam Breaks | Rooftops, then the bell court | 2, in order | The streets you learned are gone | A chase, then a last stand |

The way up from part 1 to part 2 is the king's well: you climb its stair from the drains to the middle of the city. So the first daylight you see is the king's island, with the whole city around it.

**Story [Guess].** Corran swore that the gates would stay shut while he was king. He broke the vow, and the city has drowned every night since. By day the court goes on as if it hadn't, and the bell calls the next night. So when the dam breaks in your run, you live through that night. The sea wall still stands, but only because three of his court hold it: Brannoc the harbour, the Nine the song, the Tollman the toll. Kill all three and it gives way, whether you stay or not. This borrows the shape of the Breton legend of Ys, a city below the sea whose gates were opened.

## Bosses

Three we have, four new. The new ones have one idea each. Gabriel said yes to the four ideas on 2026-12-26. Their ability designs are in [new-bosses.md](new-bosses.md), still [Guess].

| # | Boss | Where | The one idea | Status |
| --- | --- | --- | --- | --- |
| 1 | **Senan the Drainwarden** | The great sluice, upper drains | He opens and shuts sluice gates. Each gate you turn floods one half of the room and dries the other, so you choose where the water is | New |
| 1 | **Morrigh** | Her larder, lower drains | She eats what you cast | Has a fight, moves here |
| 2 | **Brannoc the Wreck-Warden** | The harbour | Whole ships are your cover until he tears them apart | New fight in a shipyard, `brannoc.md` |
| 2 | **The Nine** | The choir | Three kinds of voice roam the hall: one puts you to sleep, one calls you to her, one paralyses you if you look. Which do you silence first? | New |
| 2 | **Oran the Tollman** | The toll yard | The townsfolk are in the room. He weighs every one you hurt, and turns some of them on you again and again | New |
| 3 | **Dahan, who opened the gates** | The rooftops | The fight moves from roof to roof as each one goes under | New |
| 3 | **Corran the Unsworn** | The bell court | His whole fight, on the last dry place, with the sea rising each phase | Has a fight, moves here |

Class identity rule I12, on purpose: Senan is wet and suits lightning. Brannoc rains debris and suits quick feet. The Nine suit whoever can interrupt. The Tollman punishes careless area damage. Dahan suits long range and quick feet. Corran's court starts dry and ends wet.

**Other ideas, if Gabriel doesn't like one of the four [Guess]:**

- **The Sluice-Keeper**, chained to the gate wheel. A different take on Senan.
- **The Bell-Ringer**, who rang for a feast when it should have been the flood. Rings of sound, and townsfolk who dance to them.
- **Corran's daughter**, who holds the key. The gates open when she falls, so your own win breaks the dam. She could take Dahan's place.

## The living city

Two kinds of drowned live in the streets, and they must look different from far away (Gabriel asked on 2026-12-26 whether they are the same; the split is [Guess]).

- **The enemies** are the king's guard, the toll collectors and the things that came in with the sea. They stand in packs, block the ways through, and always fight you. The boss doors need some of them cleared (SC5), so nobody walks through part 2 without a fight.
- **The townsfolk** sweep, carry, haggle and pray between the packs. They have no weapons and never start a fight. Tab targeting skips them, and chain lightning doesn't jump to them.

Two things turn townsfolk into enemies: hurting them, or the bell. The first hit from an area attack only frightens them, and they run. A second one turns those in sight. After each boss in part 2 the bell tolls once, and the townsfolk of one more quarter turn on you. So the city gets more dangerous in the order you choose.

## Why you are here: the six starts

Gabriel, 2026-12-26: the starting zones need "some sort of story or lore on why we are there, and how we progress from the start down to the dungeon entrance", with "a short cinematic that is skippable", and a narrator who still tells "where you are, what your goal is, and how we will use it to move to the city" if you skip it. Also: "please only use sections you think are useful ... do not force them all into the game".

**One question ties them together [Guess]:** a bell rings under the sea every night, and nobody who goes to look comes back. Each start is one more person's reason to go and look. All of it is a first draft.

| Party | Start | Why you are here | How you get down | The narrator, if you skip |
| --- | --- | --- | --- | --- |
| 1 or 2 | **Shingle Landing** | You heard the bell yourself, and the lowest tide of the year has bared the shore | The tide has uncovered the mouth of an old drain, beside the fallen bell | "The tide is out further than it has ever been. Beside the fallen bell, an old drain lies open. The city is under your feet. Go down." |
| 1 or 2 | **Smugglers' Cave** | A smuggler in Hawmoor dug a tunnel to rob the drowned city. The partner who went in never came out | Through the back of the cave, straight into the cistern | "Smugglers dug this way in to rob the dead. One is still down there. Follow the tunnel to the old cistern, and find out who is ringing the bell." |
| 3 or 4 | **Breaker Reef** | Your boat steered for the bell in the fog and broke on the reef | Over the reef to the cove and its drain | "Your boat is gone, and the sea will be back. Cross the reef to the cove. There is one way off this shore, and it leads down." |
| 3 or 4 | **Watcher's Headland** | Hawmoor keeps a watch on the lights under the water. Tonight the watch stopped answering | Down the watchers' path to the cove | "The watch fire is out. From up here you can see the city's lights under the waves. Take the path to the cove, and go where the watchers went." |
| 5 | **The Drowned Ship** | Long ago a crew sailed to shut the city's gates. They are still trying, and they need your hands | Ring the ship's bell to drop the plank, then over the reef to the cove | "They came to shut the gates, and drowned at it. Ring their bell and cross the reef. Someone has to finish the job." |
| 5 | **Wreckers' Camp** | Wreckers light false fires and sell the shipwrecked to the city's Tollman | Free the captives. They know the drain, because they were to be taken down it | "They sell the living to the drowned. Break the cages. The captives know the way down." |

**The opening.** About 15 seconds: the camera flies over the real place, from the start to the way down, and ends behind your character. It uses the game's own scenery, so it costs little to make and always matches the level.

**What we use and what we leave out [Guess]:**

- Used: a reason, a way down, a skippable opening and a narrator line for every start.
- Changed: the opening plays the first time you see a start. After that you only get the narrator line, because the same film every run gets old. A menu entry can play it again.
- Changed: six starts share two ways into the drains (the beach drain and the cave tunnel), not six. They already differ on top.
- Left out for now: a recorded voice. The narrator is text on screen until the words are settled. The vision lists voice acting and cinematics as out of scope, so that line changes with this spec.

## The people who will deal with you

Gabriel, 2026-12-26: a fence you slowly become friends with until he does it for free, and maybe merchants who are "hard to find but make sense in the lore", with "cool and unique loot or toys or appearances or titles". Names and details are [Guess].

**Fintan, the fence.** He is the smuggler's partner from the Smugglers' Cave start, the one who never came out. In Irish myth Fintan is the man who lived through the flood.

| Friendship | How you get there | What changes |
| --- | --- | --- |
| Stranger | You first wipe in the streets, or meet him there | Full fee. He doesn't trust you |
| Customer | A few parts cleared | A smaller fee, and hints about the bosses |
| Partner | 5 full clears of a part | He offers to sneak you past that part (SC3) |
| Friend | Many clears, and one errand | Free. He asks you to find out what happened to him. He drowned years ago and doesn't know it |

**Hidden merchants.** One or two are there in each run.

| Who | How you find them | What they sell |
| --- | --- | --- |
| The Lamplighter | Undercity: a violet lamp that goes out as you come near | A lantern for your back or hip that gives real light, and glowing looks. Its flame changes colour near a hidden merchant |
| The Saltwife | A cellar in the streets. Shut if you hurt a townsperson this run | A jar that makes you look drowned: a sneak toy (SC30) |
| The Ticket Seller | A dock in the streets, with places on a boat that never leaves | A toy boat, the title *Passenger* |
| The Raftman | On a floating door, only during the flood | Looks fished out of the water, the title *High and Dry*. Save him and he helps (SC31) |

## Requirements

- **SC1 Three parts.** GIVEN a run of the Salt Court, WHEN every boss of a part is dead, THEN the way to the next part opens.
- **SC2 Any order inside a part.** GIVEN part 1 or 2, THEN its bosses can be fought in any order, and each can be reached by at least two ways.
- **SC3 Starting further in.** GIVEN you have fully cleared a part 5 times (all its bosses, on your account [Guess]), WHEN you start a run, THEN the fence waits at your starting spot and offers to sneak you past it (5 clears: Gabriel, 2026-12-26; the fence: [Guess]). You still see your start and its story. One player with the unlock can bring the whole party [Guess].
- **SC4 One part is a session.** GIVEN any part, THEN it takes about 20 to 25 minutes on Normal, and you can leave safely at its end. [Guess]
- **SC5 Not every pack.** GIVEN a part, THEN a tally fills as you clear. Its bosses' doors don't ask for every pack. [Guess]
- **SC6 Lost, not stuck.** GIVEN a fork in the drains, THEN blue lamps lead on to the bosses and the well, and violet lamps lead to side rooms. GIVEN a dead end, THEN there is something in it.
- **SC7 The townsfolk.** GIVEN a calm townsperson, WHEN you walk past, THEN nothing happens. WHEN an area attack hits one once, THEN they run. WHEN you hurt them again, THEN those in sight turn on you. Tab targeting and chains skip calm townsfolk. Enemy packs are separate and always hostile.
- **SC8 The bell.** GIVEN part 2, WHEN one of its bosses dies, THEN the bell tolls and one more quarter turns.
- **SC9 The dam breaks.** GIVEN part 2, WHEN its third boss dies, THEN the sea wall cracks in plain sight and a boat waits. WHEN the party leaves or stays, THEN the wall breaks. From every street there is a way up to a roof in less time than the water needs. The time is a number in data.
- **SC10 Falling in.** GIVEN the flood, WHEN a player falls in between fights, THEN they are carried to the last dry roof and lose a little health, and they don't die. GIVEN Dahan's or Corran's fight, WHEN a player falls in, THEN they lose 35% of max health, and drown if they had 35% or less. (The 35% and drowning: Gabriel, 2026-12-26, for Dahan. Using it for Corran, and the softer rule elsewhere: [Guess])
- **SC11 The streets are gone.** GIVEN the dam has broken, THEN the streets are under water until the run ends, and the ways between places are roofs, planks and bridges.
- **SC12 The last stand.** GIVEN Corran's fight, WHEN a phase starts, THEN the sea is one step higher and the dry floor smaller.
- **SC13 All sizes.** GIVEN 1 to 5 players, THEN every part can be cleared. Solo keeps the rule that a death reversed by a life-saving proc never fails the fight.
- **SC14 The six starts stay.** GIVEN the starting spots of `specs/saltgrave-barrow` (D40 to D48), THEN each leads to the drains: the Smugglers' Cave straight into the cistern, the others by way of Wreckers' Cove and its drain.
- **SC15 A reason to be here.** GIVEN any start, WHEN the run begins, THEN the player learns where they are, what they want and how to get down, from the opening or from the narrator.
- **SC16 The opening.** GIVEN a start this character hasn't seen, WHEN the run begins, THEN an opening of about 15 seconds plays. Nothing can hurt the party until it ends. GIVEN a start they have seen, THEN only the narrator line shows.
- **SC17 Skipping.** WHEN a player skips the opening, THEN it ends for them at once and the narrator line shows on their screen while they play. In a party, each player skips only their own [Guess].
- **SC18 Leaving safely.** GIVEN every boss of a part is dead, THEN a way out opens there (the well mouth, a boat, the hub portal). WHEN you take it, THEN you keep all the gold and materials you carry. (Gabriel, 2026-12-26)
- **SC19 The dam breaks either way.** WHEN the party leaves after part 2, THEN they ride the boat out ahead of the wave, in a short ending they can skip. WHEN they stay, THEN they run for the roofs. (Gabriel, 2026-12-26)
- **SC20 Wiping.** GIVEN the whole party is down, THEN each player can try again or retreat. WHEN you retreat, THEN you keep a share of the gold and materials you carry equal to the share of the dungeon you have cleared, and never less than half of what finished parts paid. (Gabriel, 2026-12-26)
- **SC21 Trying again costs a little.** WHEN the party tries again, THEN everyone loses 10% of the gold and materials they carry. (Agreed by Gabriel, 2026-12-26) It never cuts into the protected half of finished parts, and coming back after a lost connection isn't a new try. [Guess, from ChatGPT's review]
- **SC22 Gear is always yours.** Gear and tokens are never lost by a wipe, a retreat or a lost connection. (Gear: Gabriel. Tokens: [Guess])
- **SC23 A reason to stay.** GIVEN you go on without leaving, THEN gold and materials pay 25% more in part 2 and 50% more in part 3. Starting at a later part starts this over at zero. (Agreed by Gabriel, 2026-12-26)
- **SC24 Two loot tables.** GIVEN a boss dies, THEN each player always gets gold and materials, and has a 20% chance of that boss's own gear (Blue or Purple) and a 30% chance of gear from the pool all seven share (mostly Green), never both. (Two tables and no promised gear: Gabriel. The chances: agreed by Gabriel as a start)
- **SC25 Tokens.** GIVEN your first ever kill of a boss, THEN you get one token of that boss. After that each kill has a low chance of one (Gabriel; 15% [Guess]). Ten tokens buy one piece of your choice from that boss. A token can also be bought with Drowned Salt at a high price (Gabriel; about three full runs of salt [Guess]).
- **SC26 Ways out after a wipe.** GIVEN the whole party was down in a part, THEN that part's way to retreat appears at its spawn, and never before (Gabriel, 2026-12-26). Part 1: a rope ladder down a shaft. Part 2: a fence with a tunnel, who takes a fee out of what you carry, so nobody is stuck. Part 3: a flying ship that lowers its anchor on a rope (Gabriel asked for a boat or a flying machine; the ship seen in the sky is from old Irish annals [Guess]).
- **SC27 The fence remembers.** GIVEN Fintan, THEN his friendship is kept on your account, never goes down, and changes his fee and what he says. (Gabriel; the steps are [Guess])
- **SC28 Hidden merchants.** GIVEN a run, THEN one or two hidden merchants are in it and no map or marker shows them. (Gabriel asked whether we should; which and how many: [Guess])
- **SC29 Never power.** Hidden merchants sell looks, toys and titles for Drowned Salt, and nothing that makes you stronger, so nobody needs a guide to keep up. [Guess]
- **SC30 The jar is a sneak toy.** GIVEN the Saltwife's jar, WHEN you use it (once per run), THEN townsfolk who have turned take you for one of their own for about 20 seconds. It ends if you attack, and it doesn't fool bosses. The tally (SC5) still asks for some packs. (Gabriel asked for the sneaking; the limits are [Guess])
- **SC31 The Raftman helps.** GIVEN the flood, WHEN you throw the Raftman a rope in time, THEN in the last two fights he brings back players who drown, a limited number of times. On his last rope he yells "I am all out of rope!" (Gabriel). How many: 1 to 3 by party size, counted afresh for each fight. In Corran's fight he also brings his raft in once as dry ground. He deals no damage. [Guess]

## Leaving, and loot: the sums

Draft, 2026-12-26. Every number goes in data.

- Today a boss gives gear on 80% of kills. With seven bosses, a solo player fills all 8 slots in about 4 runs. That is why the chances drop.
- With SC24: about 7 runs to fill every slot with anything. One run in 128 gives no gear at all. (20,000 simulated solo runs, 3 own pieces per boss for your class.)
- One piece you want from one boss: about 11 runs on average with SC25, and 27 with the worst luck. Without buying tokens, the worst case was over 80 runs. (6,000 simulated players.)
- This changes the gearing spec: R1.1 (70/20/10) and D17 (3 slots per boss). Both change with task SCT12, not before.
- Someone who drops out of an online run counts as retreating, so pulling the plug is never better than wiping. [Guess]

**What the enchant and vow systems need first** (checked in the code, 2026-12-26):

- Enchants, vows and gear's extra stats don't change fights yet. Only item level does, and rarity doesn't change item level. Gearing task T13 comes before SCT12, or a boss's own gear is worth no more than the shared pool's.
- Materials on every kill and seven bosses mean about 8 times more vow stones per run (0.7 to 5.3) and Drowned Salt (1.8 to 14). Drops go down and costs go up with SCT12. A boss enchant costs only 2 salt today.
- The boss enchants have no effects yet, and four new bosses need theirs for each class. Enchants that add a builder slot (Gabriel's idea of 2026-12-25) could live here. [Guess]

## What else has to change

- **Difficulty clock.** The Mark ladder's par time assumes one 25-minute run. Each part needs its own [Guess].
- **Loot.** Seven bosses would more than double what a run gives. Loot per boss has to go down, or the new bosses get their own tables. To be decided with the gearing spec.
- **"Short dungeons".** CLAUDE.md and the vision say dungeons are short. Proposed wording: dungeons are short, and a mega dungeon is a rare big one made of short parts.
- **Warnings and floors.** Ground warnings ignore height today. With drains under streets they must not (new task, see below).

## Tasks

Each task is one pull request, tested, and leaves today's Saltgrave playable until its part is ready.

1. **SCT1** Rough shape of all three parts, walked by a test player and by real enemies. (SC2, SC9, SC11)
2. **SCT2** Ground warnings and zones only reach people on the same floor.
3. **SCT3** `DungeonRun` works with areas in any order, parts, and a kept checkpoint. (SC1, SC3, SC5)
4. **SCT4** Part 1: the drains with real packs, Morrigh moved in. (SC2, SC6, SC14)
5. **SCT5** The openings and narrator lines for the starts. (SC15 to SC17) **SCT5b** Senan the Drainwarden.
6. **SCT6** Part 2: the streets, the townsfolk, the bell, Brannoc moved in. (SC7, SC8)
7. **SCT7** The Nine. **SCT8** Oran the Tollman.
8. **SCT9** The flood. (SC9, SC10, SC11)
9. **SCT10** Dahan. **SCT11** Corran at the bell court. (SC12)
10. **SCT12** Marks, loot and feats for seven bosses. (SC4, SC13, SC24, SC25) **SCT13** Leaving, retreating and the pay for staying. (SC18 to SC23, SC26) **SCT14** Fintan and the hidden merchants. (SC27 to SC31)

Part 1 can be played by friends before parts 2 and 3 exist.

## Open questions

- [ ] Should one player's unlock let the whole party skip a part?
- [x] Do the four new bosses sound right? Yes (Gabriel, 2026-12-26). Their abilities are waiting for Gabriel's view.

## First playable version (what is in, what is guessed)

`scenes/salt_court.tscn` has all seven bosses in one city, for playtests. Reach it by the great bell at the end of Hawmoor's street, or by its portal in the Training Yard. Loot for the new bosses, tokens, leaving early, the fence, merchants and films are not in it. The Raftman always helps.

All **[Guess]**, in `scripts/levels/salt_court.gd` and `scripts/dungeon/salt_court/salt_court_run.gd`:

- You save at the first step into each part and at every boss's door.
- Senan's sluice lies outside the sea wall, under the sea, at the end of a long drain.
- The sea comes in 40s after the last of Oran, Brannoc and the Nine dies, wherever you are. The enemies in the streets are washed away. Deep water Soaks, slows and takes 4% of full health a second (`deep_water_share`).
- Dahan and the Raftman are only there once the sea is in.
- Corran fights among the bells and can only be reached over the roofs.
- The admin panel (`specs/admin-panel`) takes you to any boss. Going to Dahan lets the sea in at once.
- In a party, a fight shuts its doors when the first of you walks in. Whoever is still outside is brought in after a second and a half, on their own screen.
- All six starts (SC14) join the cove. The portal, and the admin panel, open a window to pick one, and to pick for how many players the enemy groups are made (`Game.pretend_party`). Playing alone, only the number of enemies changes: their health and damage, and the bosses, stay those of your real party. The Smugglers' Cave has its own tunnel into the cistern (LY4).

