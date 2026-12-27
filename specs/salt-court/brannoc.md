# Brannoc's Shipyard: the harbour and its warden

Third version. Gabriel, 2026-12-27, about the beach that came before it: "Still feels kind of out of place. But I like the idea of him being in whole ships instead of pieces or wreckage. Maybe we turn that section of the town into a shipyard. And there's no tide at all. All of the ship moving mechanics are from him. He pulls and yanks the boats apart." The rest of that message is quoted at the rules it made.

Lines marked **(Gabriel)** are Gabriel's. Everything else, names and numbers included, is **[Guess]** until Gabriel has played it. Numbers live in `data/dungeons/salt_court/bosses/brannoc.tres`. The old Brannoc stays as he is in Old Saltgrave Barrow (dungeon spec D8, D9).

## Who he is

Brannoc was the harbour's warden and master of its shipyard. **He swore that every ship would come home.** Then the city drowned. He still keeps the vow: he harpoons every ship in the yard and drags it home to him, and he pulls so hard that they come apart. He doesn't look whether anyone is standing there.

He is one of the three who hold the sea wall up.

## The place

A working shipyard in the middle of the town (Gabriel). No beach, no sea and no tide.

| Part | Size | For |
| --- | --- | --- |
| The yard | 49 x 41 m, flat, at street height | The fight. Its middle stays empty |
| Berths | Six: two on each long side, two behind you as you come in | A whole ship stands on each, 9 m long |
| Cranes | One at each long side | They set a new ship on an empty berth |
| The dry dock | 49 x 13 m, 4 m deep, at the back | The great ship, half built, 30 m long |
| Side lanes | 6 m wide, outside the berths | The way past the yard, along the wall street |

## The fight

**The idea: every ship is cover until his harpoon is in it. Then it is a bomb.** Hide behind a ship and it takes the harpoons for you. But he pulls them back, the ship tears apart, and the pieces come down somewhere else.

| ID | Ability | Timing | What it does | What you do | Warning |
| --- | --- | --- | --- | --- | --- |
| BR1 | **Haul Home** | Every 18 to 25s, 3s cast | He harpoons a whole ship on a berth, from any side, and yanks it in to where one of you stands (Gabriel). It hits and throws back everyone in its way and stays there | Step aside. You now have cover there | Red line from the berth to where it stops, and the chain |
| BR2 | **Harpoon Volley** | Every 32 to 42s, 3s cast | A harpoon at each of you. Heavy | Hide behind a whole ship. The harpoons stick in it | He sights you, cast bar |
| BR3 | **Torn Apart (Gabriel)** | 1.2s after a harpoon sticks in a ship | He pulls it back. The ship breaks and its pieces fly the way he pulls: over his back, to land in front of him. Some fall short, near the ship | Watch the ship, not only him. Leave it, and keep out of the falling pieces | The chain goes tight and the ship shakes. A red circle where each piece will land, for as long as it is in the air |
| BR4 | **Hullsmash** | Every 12 to 18s, 1.8s cast | The anchor comes down in front of him. A ship it touches breaks | Step behind him | Wind-up and cast bar |
| BR5 | **Line and Catch** | Every 36 to 48s, 1.5s cast | He hooks one of you, swings you out and reels you in for up to 10s. Reaching him is a heavy hit and a stun | Get a ship between you. The hook catches in it, and that ship is torn apart (BR3) | He sights you, cast bar, the chain |
| BR6 | **Over the Shoulder (Gabriel)** | Every 26 to 36s, 2s cast | He harpoons a ship behind him and rips it over his back at you | Look past him to see which one, then dodge the pieces | The chain to that ship, then red circles |
| BR7 | **Break the Yard** | At 30% health, then every 13 to 18s | He tears at the great ship in the dock. More and bigger rains of pieces over the whole yard | Keep moving, finish him | A call, the chain to the great ship |

**How pieces fly (Gabriel: "They should work with physics though")**

- **BR8** A piece starts at the ship with a speed and falls by gravity, nothing else. Its red circle is worked out from that speed, so it always tells the truth. The pull decides its direction, so where he stands and where the ship is decide where it rains.
- **BR9** After it lands it does no more harm. It bounces, rolls and lies there for a few seconds.
- **BR10** Two ships that meet break too: a hauled ship smashes one lying in its way, and pieces of that one fly on ahead.

**Rules for all of it**

- **BR11** First casts and gaps are random within the times above. Cast times never change (NB2).
- **BR12** An empty berth gets a new ship from the crane after 14s, so he never runs out. Ships that lie in the yard stay until something breaks them.
- **BR13** Solo safety: nothing here ends a solo fight if a life-saving proc brings you back.
- **BR14** After a wipe every berth is full, and two whole ships lie in the yard.
- **BR15** Everything looks and works the same for friends. The host decides, and each game draws ships, chains and pieces from that.

| Party | Pieces from a torn ship | Over the Shoulder | Break the Yard | Other changes |
| --- | --- | --- | --- | --- |
| 1 | 4 | 4 | 6 | |
| 2 | 5 | 5 | 7 | |
| 3 | 6 | 7 | 9 | The volley comes twice. Friends can break a hooked friend's chain |
| 4 | 7 | 8 | 11 | As 3, and he hauls two ships and hooks two of you |
| 5 | 8 | 9 | 12 | As 4 |

- **Suits:** quick feet and instant abilities. **Struggles:** long casts from one spot, and slow, heavy builds. There is no water here any more, so lightning has no edge (class identity I12). Every class can win alone (I3).
- **Feat, Shipshape:** beat him without a single falling piece hitting anyone.

## For the art (ChatGPT)

- **Him:** 6.2 m tall, hunched. Nothing Viking: no horned helm, no fur, no longship planks. A drowned shipwright and harbour warden: a long coat of sailcloth and net, a torc of ship's chain, a lantern in his ribs, bronze name plates of lost ships hanging from him, barnacles and weed. Right hand: harpoon with a chain. Left hand: anchor. Clips: `harpoon_windup`, `harpoon_throw`, `smash_windup`, `smash`, `haul_windup`, `haul`, `rip_windup`, `rip` (back arched, both arms over his shoulder), `reel`.
- **`yard_ship`:** a whole round Celtic ship standing upright, 9 m long, 3.2 m wide, hull 2.4 m high, mast up to 6 m, bow towards -Z. It must hide a player who stands behind it.
- **`yard_piece_1`, `yard_piece_2`, `yard_piece_3`:** torn pieces of that ship, 2.5 to 3.5 m: a side with ribs, the bow, the mast with rags of sail. Middle at the origin, because they tumble round it.
- **`great_ship`:** the half-built ship in the dry dock, 30 m long, along X, keel at y = 0.
- **`yard_crane`:** a timber crane, 11 m, its arm over the berth (towards +X).
