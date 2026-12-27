# The four new bosses of the Salt Court: ability designs

Second draft, 2026-12-26, with Gabriel's changes to Senan, the Nine and Oran and two of ChatGPT's. Lines marked **(Gabriel)** are Gabriel's. Everything else, names and numbers included, is **[Guess]**. Numbers will live in each boss's `.tres` file.

Rules every fight follows:

- Every class can win solo, maybe slower (class identity I3 and I12).
- A red shape shows only when an attack lands away from the boss. A swing from the boss's own body has a wind-up and a cast bar instead (combat look CL10).
- **Timers vary (Gabriel).** A cast always takes the same time, but when it starts changes every pull. "Every 25 to 35s" means a new random gap each time. Nasty overlaps may happen. Then you use a defensive or trust your healer.
- A death reversed by a life-saving proc never fails a solo fight.
- Rooms are the same size for every party. What grows with the party is how many things there are, and their health.

## Sizes, for the art

A player is about 1.8 m tall. Heights are to the top of the head, in the pose they fight in. Plans to scale: `boss-rooms.png`.

| | Senan | The Nine | Oran | Dahan |
| --- | --- | --- | --- | --- |
| **How big** | 9 m, hunched. Our colossus | Low 2.4 m and wide. Middle 2.2 m. High 3 m and thin | 3 m, thin, robed. A tall man | 5 m, lean and long-limbed |
| **What makes it huge** | He does | The hall, and nine voices | The scales behind him: 16 m high, 26 m wide | The drop, the sea and the jump |
| **Room** | 44 x 36 m hall, two halves with a 4 m channel between | Round, 40 m across, galleries above | Round yard, 36 m to fight in, 48 m to the walls | Four flat roof decks, 20 x 14 m each, 8 m gaps |
| **Free height** | 18 m | 22 m | Open sky | Open sky |
| **Speed** | Slow, 2.5 m/s | Low 3, middle 3.5, high 4 m/s | Slow, 2.5 m/s | Fast, 6 m/s, and he leaps 10 m |
| **Reach** | Key swing: 12 m in front | Low: 3 m. Middle and high: sing from 12 to 18 m | Book: 7 m in front | Hook: a line 24 m long. Chain: a ring from 5 to 10 m |
| **Others in the room** | Up to 4 drain-dwellers, 1.6 m | 6 to 9 singers | Up to 16 townsfolk and 2 collectors, 1.8 m | None |

What the art must leave room for:

- **The floor.** Fight floors are flat and calm, so warnings can be read. Steps, ridges and rubble go round the edge. Dahan's roofs need a flat deck between their ridges.
- **The camera.** It sits a few metres behind the player. Next to Senan you see his legs and the key, so his wind-up must read from his feet and the key alone.
- **Hitting them.** Melee has to reach every boss. High singers never float higher than 1.5 m. Senan can be hit on his feet and hands.

## Senan the Drainwarden (part 1, about 3 minutes)

**The idea: you decide where the water is.** The hall has two halves, with a wheel for each. One half is flooded and the other is dry, and staying too long in either one hurts.

| Ability | Timing | What it does | What you do | Warning |
| --- | --- | --- | --- | --- |
| **The Water** | Always | The flooded half Soaks everyone in it, Senan too, and slows you by 20% | Fight him in the water if you use lightning. Fight him in the dry if you need to move | The water itself |
| **Foul Air** | Always, in the dry half | Drain gas builds up. After 20s it hurts more every second. Lightning sets it off: one hit to everyone in that half, and the air is clean | Flood it out, or set it off on purpose while nobody is there | A green haze that thickens |
| **The wheels** | You, 2s to turn, then 20s until it turns again | The water changes sides in 5s. Iron teeth lift on the side it is about to fill (ChatGPT) | One turns while another holds the plate, see below | The iron teeth |
| **Sluice Key** | Every 12 to 18s | He swings the great iron key in front of him | Step behind him, or use a defensive | Wind-up and cast bar |
| **Pull the Plug** | Every 30 to 42s, 5s cast | The flooded half drains at once and drags everyone in it to the grate for a heavy hit | Leave the water. Or change the water during the cast while he stands in it: he is the one it drags, and he is stunned for 5s | The grate glows |
| **Both Gates** | At 35% health | Both halves start to fill. Each wheel turned holds one back for 15s | Keep turning wheels while you finish him | Water rises on both sides |

**The pressure plate (Gabriel).** A wheel only turns while its plate is held down. One player stands on the plate, another turns. The plate is not pointed out: a wheel without it moves a hand's width, clanks and slips back. Players should work it out over their first runs.

- **Where:** each plate is about 15 m from its own wheel, across the half, out of the way of the usual fighting spots.
- **The clues, all easy to miss:** one worn flagstone, a little lower than the rest. Water runs into its edges. A chain in a groove goes from it to the wheel. It gives a dull click when stepped on, and the wheel's chain twitches.
- **The secret trick:** Senan is heavy enough. Lure him onto a plate and he holds it down himself.

| Party | Change |
| --- | --- |
| 1 | A plate stays down for 8s after you step off, so you can run to the wheel. Foul Air takes 30s. In Both Gates only one half rises |
| 2 | One on the plate, one on the wheel |
| 3 or more | Two drain-dwellers crawl out of the grate after each Pull the Plug, three with 4 players and four with 5 |

- **Suits:** lightning, and players who think ahead. **Struggles:** builds that must stand still.
- **Feat, Own Medicine:** stun him with his own plug three times.

## The Nine (part 2, the choir, about 4 minutes)

**The idea: three kinds of voice, and you choose which to silence first (Gabriel).** The singers walk and float around the hall and mix. Every voice does something different to you, and they can overlap. Each singer has her own health.

| Voice | How she fights | Her song | What you do |
| --- | --- | --- | --- |
| **Low** | Melee. Goes for the tank and follows. Heavy slaps, 3 m reach | **Lullaby**, 10s cast. While you stand still you get sleepier and slower, up to 40%. If you stood still for 4s or more in total, you sleep for 4s when it ends. Walking, strafing or jumping keeps you awake | Keep moving, or interrupt her |
| **Middle** | Ranged. Keeps 12 m away | **Serenade**, 6s cast. If it finishes, the whole party walks slowly towards her for 4s, looking at her. Reaching her is a heavy hit. The walk is too slow to keep you awake in a Lullaby | Interrupt or kill her. You can't outrun it |
| **High** | Ranged. Drifts round the edge, often behind another singer | **Shriek**, 8s cast. It fills up only while you look at her. After 3s of looking you are paralysed by the sound for 3s. Look away and it drains | Turn your camera away, put a pillar between you, or interrupt her |

**Finer points**

- **Looking** means she is near the middle of your screen and nothing is in the way. You can keep a singer targeted with Tab and look elsewhere.
- **Sleepiness is never shown as a number (Gabriel).** You feel it: the edges of the screen darken, sounds go dull, your steps get heavy.
- **Paralysed players can't fall asleep.** Time you can't move doesn't count for the Lullaby. Time you spend walking to a siren does (Gabriel), so that is the overlap to fear.
- Nobody turns to stone (Gabriel).
- Two singers of the same voice never sing at the same time. A voice sings every 20 to 32s, and 2s sooner if three of her kind are alive.
- When the last singer of a voice falls, that song is gone. The others then sing a little sooner. So the order you choose is the fight.

**Her warning, for the high voice.** The face is the meter: the longer you look, the wider her eyes get, her hair spreads out as if under water, and her voice climbs. At full, her hair is a ring 2 m across. A thin ring over her head, seen only by the player who is looking, shows the same thing, and can be turned off in Settings.

**Telling them apart from 20 m**

| | Low | Middle | High |
| --- | --- | --- | --- |
| Outline | Wide and bent, heavy skirts dragging | Upright, one arm held out to you | Tall and thin, hair and veil trailing up |
| Movement | Walks, both feet on the floor | Glides a hand above the floor | Floats 1 to 1.5 m up |
| Light | Deep blue, from the chest | Warm gold, from the hand | Cold white, from the eyes |
| Sound | A hum you feel | A clear tune | A thin note that climbs |

| Party | Singers who fight (at least 2 of each voice, random which has 3) |
| --- | --- |
| 1 | 6. At most two songs at once, and you are paralysed for 1.5s, not 3s |
| 2 | 6 or 7 |
| 3 | 7 or 8 |
| 4 | 8 or 9 |
| 5 | 9, three of each |

There are always nine in the hall. Those who don't fight stand veiled and silent on the gallery, so the name fits every party.

- **Suits:** interrupts, and players who can cast on the move. **Struggles:** long casts from one spot.
- **Feat, Perfect Pitch:** no Serenade ever finishes.

## Oran the Tollman (part 2, the toll yard, about 3 minutes)

**The idea: mind the crowd.** Townsfolk walk through his yard. He weighs every hit you land on them, and he makes some of them attack you.

| Ability | Timing | What it does | What you do | Warning |
| --- | --- | --- | --- | --- |
| **The Scales** | Always | Each townsperson you hurt, calm or turned, drops a weight in the pan. Each weight means 5% more damage from him until the end, and one more in the next All Debts Due | Aim carefully | The pan sinks |
| **Ledger Slam** | Every 10 to 16s | He brings the iron book down in front of him | Step aside, or use a defensive | Wind-up and cast bar |
| **All Debts Due (Gabriel)** | First after 20 to 30s, then every 40 to 55s | He rings the yard's bell and townsfolk turn on you for 20s. The first cast always turns some, even if you hurt nobody. After 20s they calm down again | Don't kill them. Root, stun, slow or push them, or outrun them. Hurting them makes the next cast worse. Control doesn't count as hurting unless it also does damage | The bell, then the turned ones' eyes go orange |
| **The Collector's Walk** (ChatGPT) | Every 30 to 40s | A collector carries a weight across the yard to the scales. If it arrives, it counts as one hurt townsperson | Stop the collector. This one is an enemy, so hit as hard as you like, but the crowd is in the way | The path lights up |
| **Pay the Toll** | Every 28 to 38s, on one player | You have 8s. Stand on the toll plate and lose a quarter of your health, or refuse, and he sends a collector after you | Choose by how the fight is going | The plate glows and shows the price |
| **Stand Between** | Every 35 to 50s | Three calm townsfolk step in front of him. He takes half damage from the front while they stand there | Get behind him | They walk over first |

Loose Change, the thrown coins, is gone. ChatGPT pointed out that coins hurting townsfolk looks like your mistake, and we agree.

Tab targeting skips calm townsfolk, and chain lightning jumps to no townsfolk in this yard. Everything you aim yourself hits whoever is there (Gabriel).

| Party | Calm townsfolk in the yard | Who turns on the first All Debts Due |
| --- | --- | --- |
| 1 | 8 | 2 |
| 2 | 10 | 3 |
| 3 | 12 | 4 |
| 4 | 14 | 5 |
| 5 | 16 | 6 |

Each hurt townsperson since the last cast adds one more. Half the yard is the most that can turn.

- **Suits:** single-target damage and crowd control. **Struggles:** wide area damage.
- **Feat, Exact Change:** win without hurting a single townsperson.

## Dahan, who opened the gates (part 3, the rooftops, about 3 minutes)

**The idea: the ground runs out.** Four roofs, joined by planks. He leaps, you follow, and the roof behind you goes under. He opened the gates for the one he loved, and has been trying to shut them ever since. He thinks you came to stop him.

| Ability | Timing | What it does | What you do | Warning |
| --- | --- | --- | --- | --- |
| **Gate Hook** | Every 12 to 18s | He throws the gate's hook in a long line and drags back the first person it hits | Step sideways. Or let it take you on purpose: it's a free ride across | Red line, 24 m long |
| **Chain Sweep** | Every 15 to 22s | He swings the chain round himself | Run in close: only the ring from 5 to 10 m hurts | Wind-up and cast bar |
| **Leap** | At 80%, 55% and 30% health | He jumps to the next roof. The one you're on sinks in 15s | Cross a plank. There are always two | Loose slates lift, from the low side to the high side (ChatGPT) |
| **Cut the Plank** | Once on each roof | He chops at one plank for 4s | Hit him out of it with an interrupt, or take the other one | His hook catches on that plank first (ChatGPT) |
| **Swell (Gabriel)** | Every 20 to 30s on roofs 2 to 4, 3s warning | A wave rushes over the whole roof and pushes everyone 8 m the way the water runs. It comes from a different side each time | Get to the side it comes from, so there is roof behind you. Movement abilities also bring you back | The water piles up on one side, and foam lines on the roof show the way it will run |
| **Shut It** | On the last roof, below 30% | He stops fighting and pulls at the gate chain behind a wall of water. If he finishes, the sea throws him back and everyone takes a heavy hit | Break the water wall in time. He is open to double damage for 6s | The wall of water |

**Falling in (Gabriel).** The water takes 35% of your max health. If you have more than that, you climb back onto the nearest roof. If you have 35% or less, you drown. Shields and defensives don't lower it [Guess]. The party only wipes when nobody is left alive.

**The Raftman's ropes (Gabriel).** If the party saved him during the flood, he pulls drowned players out and brings them back at 50% health. He only has so many ropes. When he throws the last one he yells "I am all out of rope!", and after that a drowned player stays dead until an ally revives them. If the party never saved him, there are no ropes.

| Party | 1 | 2 | 3 | 4 | 5 |
| --- | --- | --- | --- | --- | --- |
| Ropes in this fight | 1 | 2 | 2 | 3 | 3 |

His raft keeps to the outer side of the roofs, where players can see how many coils of rope hang on it.

| Party | Change |
| --- | --- |
| 1 | Roofs sink in 20s. Cut the Plank is slower |
| 2 | As written |
| 3 or more | On each Leap he takes one player along with the hook. They hold him alone until the others cross |

- **Suits:** range and quick feet. **Struggles:** slow melee, so Dahan always stops within reach after a Leap.
- **Feat, Dry Socks:** nobody touches the water in the whole fight.

## What the design leans on

- **Interrupts:** the Serenade is the only cast that must be stopped. Solo, a Serenade that finishes costs a heavy hit, not the fight.
- **Crowd control** now matters with Oran. Each class needs one tool that stops somebody without hurting them. That needs a check before he is built.
- The rough map has smaller rooms than the table above: the sluice hall, the choir and the rooftops all need to grow (tasks SCT5b, SCT7 and SCT10).
- Class identity rules touched: I3 and I12.

## As built (first playable version)

Senan is NB10 to NB19 and the Nine are NB30 to NB39 in the code. Finished art goes in through `art-slots.md`. What the design left open, all **[Guess]**:

- **Senan:** foul air also reaches the grate, and Pull the Plug hits anyone standing on it, so the middle is no safe spot. Lightning only sets off air that has passed the safe time. A plate counts within 1.5 m. A wheel turns when you stand next to it, with no key to press.
- **Senan alone:** in Both Gates the water swaps back 15s after you turn a wheel.
- **The Nine:** the room closes behind you with a wall of water until the fight ends.
- All numbers: `data/dungeons/salt_court/bosses/senan.tres` and `nine.tres`.
